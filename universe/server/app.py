"""NEXUS Universe community server. Run behind HTTPS in production."""
import os, re, secrets, sqlite3, json, subprocess, tempfile, urllib.request, urllib.error
from pathlib import Path
from datetime import datetime, timezone
from functools import wraps
from flask import Flask, request, session, redirect, url_for, abort, flash, render_template, send_file, jsonify
from werkzeug.security import generate_password_hash, check_password_hash

app=Flask(__name__)
if os.getenv("NEXUS_HTTPS","1")=="1" and len(os.getenv("NEXUS_SECRET",""))<32:
    raise RuntimeError("Set a stable NEXUS_SECRET of at least 32 characters for HTTPS deployment.")
app.config.update(
    SECRET_KEY=os.environ.get("NEXUS_SECRET") or secrets.token_hex(32),
    MAX_CONTENT_LENGTH=26*1024*1024, SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax", SESSION_COOKIE_SECURE=os.getenv("NEXUS_HTTPS","1")=="1",
)
ROOT=Path(os.environ.get("NEXUS_DATA","./data")).resolve()
ROOT.mkdir(parents=True,exist_ok=True)
MEDIA=ROOT/"media"
MEDIA.mkdir(exist_ok=True)
GENRES=("Tecnologia","Ciencia ficcion","Misterio","Ciencia","Aventura","Humor","Otros")
def conn():
    db=sqlite3.connect(ROOT/"nexus.sqlite3",timeout=10)
    db.row_factory=sqlite3.Row
    db.execute("PRAGMA foreign_keys=ON")
    return db
def init():
    with conn() as d:
        d.executescript("""
        CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, alias TEXT UNIQUE COLLATE NOCASE, password TEXT NOT NULL, admin INTEGER NOT NULL DEFAULT 0, personalized INTEGER NOT NULL DEFAULT 0, genres TEXT NOT NULL DEFAULT '[]');
        CREATE TABLE IF NOT EXISTS posts(id INTEGER PRIMARY KEY, owner INTEGER NOT NULL REFERENCES users(id), title TEXT NOT NULL, body TEXT NOT NULL, genre TEXT NOT NULL, kind TEXT NOT NULL, created TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending', media TEXT);
        CREATE TABLE IF NOT EXISTS reactions(user INTEGER REFERENCES users(id), post INTEGER REFERENCES posts(id), kind TEXT, PRIMARY KEY(user,post,kind));
        CREATE TABLE IF NOT EXISTS reports(user INTEGER REFERENCES users(id), post INTEGER REFERENCES posts(id), reason TEXT NOT NULL, PRIMARY KEY(user,post));
        CREATE TABLE IF NOT EXISTS bookmarks(user INTEGER REFERENCES users(id), post INTEGER REFERENCES posts(id), page INTEGER NOT NULL, PRIMARY KEY(user,post));
        CREATE TABLE IF NOT EXISTS follows(user INTEGER REFERENCES users(id), author INTEGER REFERENCES users(id), PRIMARY KEY(user,author));
        CREATE TABLE IF NOT EXISTS ai_history(user INTEGER PRIMARY KEY REFERENCES users(id), messages TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS quota(user INTEGER, day TEXT, count INTEGER, PRIMARY KEY(user,day));
        CREATE TABLE IF NOT EXISTS login_attempts(key TEXT PRIMARY KEY, day TEXT, count INTEGER);
        CREATE INDEX IF NOT EXISTS post_status ON posts(status,id DESC);
        """)
        alias=os.getenv("NEXUS_ADMIN_ALIAS")
        password=os.getenv("NEXUS_ADMIN_PASSWORD")
        if alias and password and len(password)>=14:
            d.execute("INSERT OR IGNORE INTO users(alias,password,admin) VALUES(?,?,1)",(alias,generate_password_hash(password)))
init()
def day(): return datetime.now(timezone.utc).date().isoformat()
def user():
    if not session.get("uid"): return None
    with conn() as d: return d.execute("SELECT id,alias,admin,personalized,genres FROM users WHERE id=?",(session["uid"],)).fetchone()
def signed(fn):
    @wraps(fn)
    def inner(*args,**kw):
        if not user(): return redirect(url_for("login"))
        return fn(*args,**kw)
    return inner
def admin(fn):
    @wraps(fn)
    def inner(*args,**kw):
        u=user()
        if not u or not u["admin"]: abort(403)
        return fn(*args,**kw)
    return inner
@app.before_request
def csrf():
    # Native API uses bearer authorization, not session-cookie authorization.
    if request.blueprint=="native": return None
    if "csrf" not in session: session["csrf"]=secrets.token_urlsafe(32)
    if request.method=="POST":
        if not secrets.compare_digest(str(request.form.get("csrf","")),session["csrf"]): abort(403)
@app.after_request
def headers(r):
    r.headers["X-Content-Type-Options"]="nosniff"
    r.headers["Referrer-Policy"]="no-referrer"
    r.headers["X-Frame-Options"]="DENY"
    r.headers["Content-Security-Policy"]="default-src 'self'; style-src 'self' 'unsafe-inline'; media-src 'self'; img-src 'self'; script-src 'self'; frame-ancestors 'none'; form-action 'self'; base-uri 'none'"
    r.headers["Cache-Control"]="no-store"
    return r
def page(view,**kw):
    return render_template("index.html",view=view,u=user(),genres=GENRES,csrf=session["csrf"],**kw)
def allowed_text(text):
    return not re.search(r"https?://|www\.|[\w.+-]+@[\w.-]+\.[a-z]{2,}|(?:\+?\d[\s.-]?){9,}",text,re.I)
def attempt(alias):
    # Bound per-alias and global signup/login attempts; no raw IP retained.
    key="alias:"+alias.casefold()[:32]
    with conn() as d:
        d.execute("BEGIN IMMEDIATE")
        d.execute("DELETE FROM login_attempts WHERE day<>?",(day(),))
        for k,lim in ((key,15),("global",500)):
            row=d.execute("SELECT count FROM login_attempts WHERE key=?",(k,)).fetchone()
            if row and row[0]>=lim: return False
            d.execute("INSERT INTO login_attempts VALUES(?,?,1) ON CONFLICT(key) DO UPDATE SET count=count+1",(k,day()))
    return True
@app.route("/health")
def health(): return jsonify(status="ok",schema=1,service="nexus-universe",ai=bool(os.getenv("OPENAI_API_KEY") and os.getenv("NEXUS_AI_MODEL")))
@app.route("/login",methods=["GET","POST"])
def login():
    if request.method=="POST":
        alias=request.form.get("alias","").strip()
        pw=request.form.get("password","")
        if len(pw)>128 or not attempt(alias): abort(429)
        with conn() as d: row=d.execute("SELECT * FROM users WHERE alias=?",(alias,)).fetchone()
        if row and check_password_hash(row["password"],pw):
            session.clear();session["uid"]=row["id"]
            return redirect(url_for("feed"))
        flash("Credenciales incorrectas.")
    return page("login")
@app.route("/signup",methods=["GET","POST"])
def signup():
    if request.method=="POST":
        alias=request.form.get("alias","").strip()
        pw=request.form.get("password","")
        invite=os.getenv("NEXUS_INVITE_CODE","")
        if not invite or not secrets.compare_digest(request.form.get("invite",""),invite):
            flash("El registro requiere invitación válida.");return page("signup")
        if not re.fullmatch(r"[A-Za-z0-9_-]{3,24}",alias) or not 12<=len(pw)<=128 or request.form.get("rules")!="yes":
            flash("Usa un alias sin datos personales y una contraseña de 12 a 128 caracteres; acepta las normas.");return page("signup")
        if not attempt(alias): abort(429)
        try:
            with conn() as d:
                cursor=d.execute("INSERT INTO users(alias,password) VALUES(?,?)",(alias,generate_password_hash(pw)))
                uid=cursor.lastrowid
            session.clear();session["uid"]=uid
            return redirect(url_for("feed"))
        except sqlite3.IntegrityError: flash("Alias no disponible.")
    return page("signup")
@app.post("/logout")
def logout(): session.clear();return redirect(url_for("feed"))
def published(pid):
    with conn() as d:
        return d.execute("SELECT p.*,u.alias FROM posts p JOIN users u ON u.id=p.owner WHERE p.id=? AND p.status='approved'",(pid,)).fetchone()
@app.get("/")
@app.get("/feed")
def feed():
    u=user();kind=request.args.get("kind","all")
    q=request.args.get("q","").strip()[:100]
    with conn() as d:
        rows=d.execute("SELECT p.*,u.alias FROM posts p JOIN users u ON u.id=p.owner WHERE p.status='approved' ORDER BY p.id DESC LIMIT 300").fetchall()
        liked=set(); following=set(); counts={}
        if u:
            liked={x[0] for x in d.execute("SELECT post FROM reactions WHERE user=? AND kind='like'",(u["id"],))}
            following={x[0] for x in d.execute("SELECT author FROM follows WHERE user=?",(u["id"],))}
        if kind=="trending":
            counts={x[0]:x[1] for x in d.execute("SELECT post,count(*) FROM reactions WHERE kind='like' GROUP BY post")}
    if kind in ("short","book","video","pdf"): rows=[p for p in rows if p["kind"]==kind]
    if kind=="following": rows=[p for p in rows if p["owner"] in following]
    if q:
        if q.isdigit(): rows=[p for p in rows if p["id"]==int(q)]
        else:
            m=re.fullmatch(r"(\d{4}-\d{2}-\d{2})\s+(\d+)",q)
            if m: rows=[p for p in rows if p["created"]==m[1] and p["id"]==int(m[2])]
            else: rows=[p for p in rows if q.casefold() in " ".join((p["title"],p["genre"],p["alias"],p["created"])).casefold()]
    if kind=="trending" and not q:
        rows.sort(key=lambda p:(counts.get(p["id"],0),p["id"]),reverse=True)
    elif u and u["personalized"] and not q:
        interests=set(json.loads(u["genres"]))
        weights={g:sum(1 for p in rows if p["id"] in liked and p["genre"]==g) for g in GENRES}
        rows.sort(key=lambda p:(int(p["genre"] in interests)*4+min(weights[p["genre"]],3),p["id"]),reverse=True)
    try: idx=max(0,min(max(len(rows)-1,0),int(request.args.get("i","0"))))
    except ValueError: idx=0
    return page("feed",p=rows[idx] if rows else None,idx=idx,total=len(rows),kind=kind,q=q,liked=liked,following=following)
@app.get("/read/<int:pid>")
def read(pid):
    p=published(pid)
    if not p: abort(404)
    body=p["body"];parts=[body[i:i+1800] for i in range(0,len(body),1800)] or [""]
    u=user(); start=0
    if u:
        with conn() as d:
            row=d.execute("SELECT page FROM bookmarks WHERE user=? AND post=?",(u["id"],pid)).fetchone()
            if row: start=row[0]
    try: idx=max(0,min(len(parts)-1,int(request.args.get("i",str(start)))))
    except ValueError: idx=0
    return page("read",p=p,part=parts[idx],idx=idx,total=len(parts))
@app.route("/write",methods=["GET","POST"])
@signed
def write():
    if request.method=="POST":
        u=user();title=request.form.get("title","").strip()
        body=request.form.get("body","").strip();kind=request.form.get("kind","")
        genre=request.form.get("genre","")
        f=request.files.get("file")
        if f and f.filename and kind!="video":
            if not f.filename.lower().endswith(".txt"): abort(400)
            try: body=f.read(800001).decode("utf-8-sig").strip()
            except UnicodeError: abort(400)
        if not title or len(title)>100 or genre not in GENRES or kind not in ("short","book","video") or not 1<=len(body)<=({"short":1500,"book":200000,"video":1500}.get(kind,0)) or request.form.get("original")!="yes" or not allowed_text(title+" "+body):
            flash("Revisa título, texto, autoría y ausencia de datos personales.");return page("write")
        with conn() as d:
            n=d.execute("SELECT count(*) FROM posts WHERE owner=? AND created=?",(u["id"],day())).fetchone()[0]
        if n>=5: abort(429)
        media=None
        if kind=="video":
            if not f or not f.filename.lower().endswith(".mp4"): flash("Sube un MP4 vertical.");return page("write")
            media=secrets.token_hex(16)+".mp4"
            out=MEDIA/media
            try:
                with tempfile.TemporaryDirectory(dir=ROOT) as t:
                    raw=Path(t)/"input.mp4";f.save(raw)
                    if raw.stat().st_size>25*1024*1024: raise ValueError()
                    probe=subprocess.run(["ffprobe","-v","error","-protocol_whitelist","file,pipe","-f","mov","-show_streams","-show_format","-of","json",str(raw)],capture_output=True,timeout=12,check=True)
                    info=json.loads(probe.stdout)
                    v=next(s for s in info["streams"] if s["codec_type"]=="video")
                    w,h=int(v["width"]),int(v["height"]);dur=float(info["format"]["duration"])
                    if not(0<dur<=60 and 0<w<=2160 and 0<h<=3840 and abs(w/h-9/16)<.04): raise ValueError()
                    subprocess.run(["ffmpeg","-v","error","-nostdin","-protocol_whitelist","file,pipe","-f","mov","-i",str(raw),"-map","0:v:0","-map","0:a:0?","-map_metadata","-1","-map_chapters","-1","-t","60","-vf","scale=540:960","-c:v","libx264","-pix_fmt","yuv420p","-preset","fast","-crf","25","-c:a","aac","-b:a","96k","-movflags","+faststart","-fs","25000000",str(out)],capture_output=True,timeout=90,check=True)
                    if not out.exists() or out.stat().st_size==0: raise ValueError()
            except Exception:
                out.unlink(missing_ok=True);flash("Vídeo rechazado: MP4 9:16 de hasta 60 segundos y 25 MB; procesador de vídeo necesario.");return page("write")
        try:
            with conn() as d:
                d.execute("INSERT INTO posts(owner,title,body,genre,kind,created,status,media) VALUES(?,?,?,?,?,?,'pending',?)",(u["id"],title,body,genre,kind,day(),media))
        except Exception:
            if media: (MEDIA/media).unlink(missing_ok=True)
            raise
        flash("Enviado a revisión humana. Todavía no es público.")
        return redirect(url_for("mine"))
    return page("write")
@app.get("/mine")
@signed
def mine():
    with conn() as d: rows=d.execute("SELECT * FROM posts WHERE owner=? ORDER BY id DESC LIMIT 100",(user()["id"],)).fetchall()
    return page("mine",rows=rows)
@app.get("/media/<int:pid>")
def media(pid):
    with conn() as d: p=d.execute("SELECT * FROM posts WHERE id=?",(pid,)).fetchone()
    u=user()
    if not p or not p["media"] or (p["status"]!="approved" and not(u and (u["admin"] or u["id"]==p["owner"]))): abort(404)
    if not re.fullmatch(r"[a-f0-9]{32}\.(mp4|pdf)",p["media"]): abort(404)
    if p["kind"]=="pdf" and p["media"].endswith(".pdf"):
        return send_file(MEDIA/p["media"],mimetype="application/pdf",as_attachment=True,download_name="NEXUS-"+str(pid)+".pdf",conditional=True)
    if p["kind"]!="video" or not p["media"].endswith(".mp4"): abort(404)
    return send_file(MEDIA/p["media"],mimetype="video/mp4",conditional=True)
@app.post("/reaction/<int:pid>")
@signed
def reaction(pid):
    if not published(pid): abort(404)
    k=request.form.get("kind")
    if k not in ("like","save"): abort(400)
    uid=user()["id"]
    with conn() as d:
        if d.execute("DELETE FROM reactions WHERE user=? AND post=? AND kind=?",(uid,pid,k)).rowcount==0:
            d.execute("INSERT INTO reactions VALUES(?,?,?)",(uid,pid,k))
    kind=request.form.get("return_kind","all")
    if kind not in ("all","short","book","video","pdf","following","trending"): kind="all"
    return redirect(url_for("feed",kind=kind,q=request.form.get("return_q","")[:100],i=request.form.get("return_i","0")[:8]))
@app.post("/follow/<int:pid>")
@signed
def follow(pid):
    p=published(pid);u=user()
    if not p or p["owner"]==u["id"]: abort(400)
    with conn() as d:
        if d.execute("DELETE FROM follows WHERE user=? AND author=?",(u["id"],p["owner"])).rowcount==0:
            d.execute("INSERT INTO follows VALUES(?,?)",(u["id"],p["owner"]))
    return redirect(url_for("feed",q=pid))
@app.post("/bookmark/<int:pid>")
@signed
def bookmark(pid):
    p=published(pid)
    if not p: abort(404)
    try: n=int(request.form.get("page","0"))
    except ValueError: abort(400)
    if n<0 or n>=max(1,(len(p["body"])+1799)//1800): abort(400)
    with conn() as d: d.execute("INSERT INTO bookmarks VALUES(?,?,?) ON CONFLICT(user,post) DO UPDATE SET page=excluded.page",(user()["id"],pid,n))
    flash("Marcador guardado.")
    return redirect(url_for("read",pid=pid,i=n))
@app.get("/download/<int:pid>")
def download(pid):
    from io import BytesIO
    p=published(pid)
    if not p or p["kind"]=="video": abort(404)
    data=(p["title"]+"\n\n"+p["body"]).encode("utf-8")
    return send_file(BytesIO(data),mimetype="text/plain",as_attachment=True,download_name="NEXUS-"+str(pid)+".txt")
@app.post("/withdraw/<int:pid>")
@signed
def withdraw(pid):
    if request.form.get("confirm")!="yes": abort(400)
    with conn() as d:
        p=d.execute("SELECT media FROM posts WHERE id=? AND owner=? AND status IN ('pending','approved','rejected')",(pid,user()["id"])).fetchone()
        if not p: abort(404)
        d.execute("UPDATE posts SET status='removed',body='',title='Retirado por su autor',media=NULL WHERE id=?",(pid,))
    if p["media"] and re.fullmatch(r"[a-f0-9]{32}\.(mp4|pdf)",p["media"]): (MEDIA/p["media"]).unlink(missing_ok=True)
    flash("Publicación retirada.")
    return redirect(url_for("mine"))
@app.get("/saved")
@signed
def saved():
    with conn() as d: rows=d.execute("SELECT p.*,u.alias FROM reactions r JOIN posts p ON p.id=r.post JOIN users u ON u.id=p.owner WHERE r.user=? AND r.kind='save' AND p.status='approved' ORDER BY p.id DESC LIMIT 100",(user()["id"],)).fetchall()
    return page("saved",rows=rows)
@app.route("/privacy",methods=["GET","POST"])
@signed
def privacy():
    u=user()
    if request.method=="POST":
        chosen=[g for g in request.form.getlist("genres") if g in GENRES]
        with conn() as d:
            d.execute("UPDATE users SET personalized=?,genres=? WHERE id=?",(int(request.form.get("personalized")=="yes"),json.dumps(chosen),u["id"]))
            if request.form.get("reset")=="yes":
                d.execute("DELETE FROM reactions WHERE user=?",(u["id"],))
                d.execute("DELETE FROM follows WHERE user=?",(u["id"],))
                d.execute("DELETE FROM bookmarks WHERE user=?",(u["id"],))
                d.execute("UPDATE users SET personalized=0,genres='[]' WHERE id=?",(u["id"],))
        return redirect(url_for("privacy"))
    return page("privacy",chosen=json.loads(u["genres"]))
@app.post("/delete-account")
@signed
def delete_account():
    u=user()
    if u["admin"]: abort(403)
    if request.form.get("confirm")!="BORRAR": abort(400)
    with conn() as d:
        uid=u["id"]
        row=d.execute("SELECT password FROM users WHERE id=?",(uid,)).fetchone()
        if not check_password_hash(row[0],request.form.get("password","")[:128]): abort(403)
        paths=[p[0] for p in d.execute("SELECT media FROM posts WHERE owner=? AND media IS NOT NULL",(uid,))]
        staged=[p[0] for p in d.execute("SELECT id FROM native_uploads WHERE uid=?",(uid,))]
        for table in ("reactions","reports","bookmarks"):
            d.execute("DELETE FROM "+table+" WHERE user=? OR post IN (SELECT id FROM posts WHERE owner=?)",(uid,uid))
        d.execute("DELETE FROM follows WHERE user=? OR author=?",(uid,uid))
        d.execute("DELETE FROM ai_history WHERE user=?",(uid,))
        d.execute("DELETE FROM quota WHERE user=?",(uid,))
        d.execute("DELETE FROM posts WHERE owner=?",(uid,))
        d.execute("DELETE FROM users WHERE id=?",(uid,))
    for sid in staged:
        if re.fullmatch(r"[a-f0-9]{32}",sid): (ROOT/"incoming"/(sid+".part")).unlink(missing_ok=True)
    for name in paths:
        if re.fullmatch(r"[a-f0-9]{32}\.(mp4|pdf)",name): (MEDIA/name).unlink(missing_ok=True)
    session.clear()
    return redirect(url_for("feed"))
@app.post("/report/<int:pid>")
@signed
def report(pid):
    if not published(pid): abort(404)
    reason=request.form.get("reason")
    if reason not in ("Datos personales","Contenido inapropiado","Derechos de autor","Otro"): abort(400)
    with conn() as d: d.execute("INSERT OR IGNORE INTO reports VALUES(?,?,?)",(user()["id"],pid,reason))
    flash("Denuncia registrada.");return redirect(url_for("feed",q=pid))
@app.get("/moderation")
@admin
def moderation():
    with conn() as d:
        rows=d.execute("SELECT p.*,u.alias FROM posts p JOIN users u ON u.id=p.owner WHERE p.status IN ('pending','approved') ORDER BY p.status='pending' DESC,p.id DESC LIMIT 100").fetchall()
        reports=d.execute("SELECT post,reason,count(*) AS total FROM reports GROUP BY post,reason LIMIT 100").fetchall()
    return page("moderation",rows=rows,reports=reports)
@app.post("/moderation/<int:pid>")
@admin
def moderate(pid):
    a=request.form.get("action")
    if a not in ("approve","reject","remove"): abort(400)
    after,before={"approve":("approved","pending"),"reject":("rejected","pending"),"remove":("removed","approved")}[a]
    with conn() as d:
        if d.execute("UPDATE posts SET status=? WHERE id=? AND status=?",(after,pid,before)).rowcount!=1: abort(409)
    return redirect(url_for("moderation"))
@app.route("/ai",methods=["GET","POST"])
@signed
def ai_chat():
    reply=None;prompt="";uid=user()["id"]
    with conn() as d:
        row=d.execute("SELECT messages FROM ai_history WHERE user=?",(uid,)).fetchone()
        messages=json.loads(row[0]) if row else []
    enabled=bool(os.getenv("OPENAI_API_KEY") and os.getenv("NEXUS_AI_MODEL"))
    if request.method=="POST":
        if request.form.get("reset")=="yes":
            with conn() as d: d.execute("DELETE FROM ai_history WHERE user=?",(uid,))
            return redirect(url_for("ai_chat"))
        prompt=request.form.get("prompt","").strip()
        if not enabled: flash("IA no configurada en el servidor.");return page("ai",enabled=enabled,reply=None,prompt=prompt,messages=messages)
        if not 1<=len(prompt)<=3000: abort(400)
        uid=user()["id"]
        with conn() as d:
            d.execute("BEGIN IMMEDIATE")
            for key,limit in ((uid,5),(0,30)):
                row=d.execute("SELECT count FROM quota WHERE user=? AND day=?",(key,day())).fetchone()
                if row and row[0]>=limit: abort(429)
                d.execute("INSERT INTO quota VALUES(?,?,1) ON CONFLICT(user,day) DO UPDATE SET count=count+1",(key,day()))
        payload={"model":os.environ["NEXUS_AI_MODEL"],"input":(messages+[{"role":"user","content":prompt}])[-10:],"instructions":"Responde en español, de forma educativa y apropiada para todas las edades. No pidas datos personales. No facilites daño ni acceso informático no autorizado. Escribe ficción original cuando se solicite.","max_output_tokens":1800,"store":False}
        try:
            req=urllib.request.Request("https://api.openai.com/v1/responses",data=json.dumps(payload).encode(),headers={"Content-Type":"application/json","Authorization":"Bearer "+os.environ["OPENAI_API_KEY"]})
            with urllib.request.urlopen(req,timeout=40) as res: result=json.load(res)
            reply="\n".join(c.get("text",c.get("refusal","")) for o in result.get("output",[]) if o.get("type")=="message" for c in o.get("content",[]) if c.get("type") in ("output_text","refusal"))
            if not reply: flash("La IA no devolvió texto.")
            else:
                messages=(messages+[{"role":"user","content":prompt},{"role":"assistant","content":reply[:16000]}])[-10:]
                with conn() as d: d.execute("INSERT INTO ai_history VALUES(?,?) ON CONFLICT(user) DO UPDATE SET messages=excluded.messages",(uid,json.dumps(messages)))
                return redirect(url_for("ai_chat"))
        except Exception: flash("IA temporalmente no disponible; comprueba configuración y cuota.")
    return page("ai",enabled=enabled,reply=reply,prompt=prompt,messages=messages)
from native_upload import install as install_native_uploads
install_native_uploads(app,conn,ROOT,MEDIA,GENRES,allowed_text,attempt,day)

if __name__=="__main__":
    app.run(host="127.0.0.1",port=8080,debug=False)
