"""Opt-in native upload API. Requires durable storage, HTTPS and staffed moderation.
Do not enable on the free read-only preview. Uploads are staged, not automatically published."""
import hashlib, os, re, secrets, shutil, time
from flask import Blueprint, request, jsonify, abort
from werkzeug.security import check_password_hash

CHUNK=4*1024*1024
LIMITS={"video":5_000_000_000,"pdf":100_000_000}
CAP=10_000_000_000
def install(app, conn, root, media, genres, allowed_text, attempt, day):
    bp=Blueprint("native",__name__,url_prefix="/api/native")
    stage=root/"incoming"
    enabled=os.environ.get("NEXUS_NATIVE_UPLOADS")=="1"
    if enabled:
        if os.environ.get("NEXUS_DURABLE_STORAGE")!="1":
            raise RuntimeError("Native uploads require explicitly configured durable storage")
        stage.mkdir(exist_ok=True)
    with conn() as d:
        d.executescript("""
        CREATE TABLE IF NOT EXISTS native_tokens(hash TEXT PRIMARY KEY, uid INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, expires INTEGER NOT NULL);
        CREATE TABLE IF NOT EXISTS native_uploads(id TEXT PRIMARY KEY, uid INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, genre TEXT NOT NULL, size INTEGER NOT NULL, digest TEXT NOT NULL, received INTEGER NOT NULL DEFAULT 0, touched INTEGER NOT NULL);
        """)
    def on():
        if not enabled: abort(503)
    def uid(d):
        h=request.headers.get("Authorization","")
        if not re.fullmatch(r"Bearer [A-Za-z0-9_-]{43}",h): abort(401)
        digest=hashlib.sha256(h[7:].encode()).hexdigest()
        row=d.execute("SELECT uid FROM native_tokens WHERE hash=? AND expires>?",(digest,int(time.time()))).fetchone()
        if not row: abort(401)
        return row[0]
    def data():
        if not request.is_json or not request.content_length or request.content_length>1_000_000: abort(400)
        p=request.get_json()
        if not isinstance(p,dict): abort(400)
        return p
    def string(p,key,maxlen):
        v=p.get(key,"")
        if not isinstance(v,str) or len(v)>maxlen: abort(400)
        return v.strip()
    def metadata(p,kind):
        title=string(p,"title",100);body=string(p,"body",200000 if kind=="book" else 1500);genre=string(p,"genre",40)
        if not title or genre not in genres or p.get("original") is not True or not allowed_text(title+" "+body): abort(400)
        if kind in ("short","book") and not body: abort(400)
        return title,body,genre
    def daily(d,u):
        if d.execute("SELECT count(*) FROM posts WHERE owner=? AND created=?",(u,day())).fetchone()[0]>=5: abort(429)
    def pending(d,u,id):
        if not re.fullmatch(r"[a-f0-9]{32}",id): abort(404)
        p=d.execute("SELECT * FROM native_uploads WHERE id=? AND uid=?",(id,u)).fetchone()
        if not p: abort(404)
        return p
    def stale(d):
        cutoff=int(time.time())-86400
        rows=d.execute("SELECT id FROM native_uploads WHERE touched<?",(cutoff,)).fetchall()
        for row in rows:
            (stage/(row[0]+".part")).unlink(missing_ok=True)
        d.execute("DELETE FROM native_uploads WHERE touched<?",(cutoff,))
    @bp.get("/capabilities")
    def capabilities():
        return jsonify(service="nexus-universe",schema=1,uploads=enabled,limits=LIMITS,chunk=CHUNK,moderation=True)
    @bp.post("/login")
    def login():
        on();p=data()
        alias=string(p,"alias",24);password=p.get("password","")
        if not isinstance(password,str) or not 1<=len(password)<=128: abort(400)
        if not re.fullmatch(r"[A-Za-z0-9_-]{3,24}",alias) or not attempt(alias): abort(429)
        with conn() as d:
            row=d.execute("SELECT id,password FROM users WHERE alias=?",(alias,)).fetchone()
            if not row or not check_password_hash(row["password"],password): abort(401)
            d.execute("DELETE FROM native_tokens WHERE expires<=? OR uid=?",(int(time.time()),row["id"]))
            token=secrets.token_urlsafe(32)
            d.execute("INSERT INTO native_tokens VALUES(?,?,?)",(hashlib.sha256(token.encode()).hexdigest(),row["id"],int(time.time())+86400))
        return jsonify(token=token)
    @bp.post("/posts")
    def textpost():
        on();p=data();kind=p.get("kind")
        if kind not in ("short","book"): abort(400)
        title,body,genre=metadata(p,kind)
        with conn() as d:
            d.execute("BEGIN IMMEDIATE");u=uid(d);daily(d,u)
            cur=d.execute("INSERT INTO posts(owner,title,body,genre,kind,created,status) VALUES(?,?,?,?,?,?,'pending')",(u,title,body,genre,kind,day()))
        return jsonify(id=cur.lastrowid,status="pending"),201
    @bp.post("/uploads")
    def begin():
        on();p=data();kind=p.get("kind")
        if not isinstance(kind,str) or kind not in LIMITS: abort(400)
        title,body,genre=metadata(p,kind);size=p.get("size");digest=p.get("sha256")
        if type(size) is not int or not 1<=size<=LIMITS[kind] or not isinstance(digest,str) or not re.fullmatch(r"[a-f0-9]{64}",digest): abort(400)
        with conn() as d:
            d.execute("BEGIN IMMEDIATE");u=uid(d);daily(d,u);stale(d)
            old=d.execute("SELECT * FROM native_uploads WHERE uid=?",(u,)).fetchone()
            if old:
                if old["digest"]==digest and old["size"]==size and old["kind"]==kind:
                    return jsonify(id=old["id"],offset=old["received"])
                abort(409)
            reserved=d.execute("SELECT coalesce(sum(size),0) FROM native_uploads").fetchone()[0]
            occupied=sum(f.stat().st_size for f in media.iterdir() if f.is_file())
            if reserved+occupied+size>CAP or shutil.disk_usage(root).free<size+100_000_000: abort(507)
            id=secrets.token_hex(16);path=stage/(id+".part")
            with path.open("xb"): pass
            try:
                d.execute("INSERT INTO native_uploads(id,uid,kind,title,body,genre,size,digest,received,touched) VALUES(?,?,?,?,?,?,?,?,0,?)",(id,u,kind,title,body,genre,size,digest,int(time.time())))
            except Exception:
                path.unlink(missing_ok=True);raise
        return jsonify(id=id,offset=0),201
    @bp.put("/uploads/<id>")
    def chunk(id):
        on();n=request.content_length
        if not n or n>CHUNK or request.mimetype!="application/octet-stream": abort(400)
        try: offset=int(request.headers.get("X-Offset",""))
        except ValueError: abort(400)
        if offset<0: abort(400)
        payload=request.get_data(cache=False)
        if len(payload)!=n: abort(400)
        with conn() as d:
            d.execute("BEGIN IMMEDIATE");u=uid(d);p=pending(d,u,id)
            if offset!=p["received"]: return jsonify(offset=p["received"]),409
            if offset+n>p["size"]: abort(400)
            path=stage/(id+".part")
            with path.open("r+b") as f:
                # DB is authoritative after an interrupted request.
                if f.seek(0,2)<offset: abort(409)
                f.truncate(offset);f.seek(offset);f.write(payload);f.flush();os.fsync(f.fileno())
            d.execute("UPDATE native_uploads SET received=?,touched=? WHERE id=?",(offset+n,int(time.time()),id))
        return jsonify(offset=offset+n)
    @bp.delete("/uploads/<id>")
    def cancel(id):
        on()
        with conn() as d:
            d.execute("BEGIN IMMEDIATE");u=uid(d);pending(d,u,id)
            (stage/(id+".part")).unlink(missing_ok=True)
            d.execute("DELETE FROM native_uploads WHERE id=?",(id,))
        return jsonify(status="cancelled")
    @bp.post("/uploads/<id>/complete")
    def complete(id):
        on()
        with conn() as d:
            d.execute("BEGIN IMMEDIATE");u=uid(d);p=pending(d,u,id);daily(d,u)
            if p["received"]!=p["size"]: abort(409)
            path=stage/(id+".part")
            if path.stat().st_size!=p["size"]: abort(409)
            with path.open("rb") as f:
                head=f.read(16);f.seek(0)
                digest=hashlib.file_digest(f,"sha256").hexdigest()
            if digest!=p["digest"]: abort(422)
            if p["kind"]=="pdf":
                if not head.startswith(b"%PDF-"): abort(422)
                ext=".pdf"
            else:
                if len(head)<12 or head[4:8]!=b"ftyp": abort(422)
                ext=".mp4"
            # Basic container signature only; moderator MUST inspect before approval.
            name=id+ext;target=media/name
            if target.exists(): abort(409)
            os.replace(path,target)
            try:
                cur=d.execute("INSERT INTO posts(owner,title,body,genre,kind,created,status,media) VALUES(?,?,?,?,?,?,'pending',?)",(u,p["title"],p["body"],p["genre"],p["kind"],day(),name))
                d.execute("DELETE FROM native_uploads WHERE id=?",(id,))
                d.commit()
            except Exception:
                os.replace(target,path);raise
        return jsonify(id=cur.lastrowid,status="pending"),201
    @bp.post("/logout")
    def logout():
        on()
        with conn() as d:
            uid(d);h=hashlib.sha256(request.headers["Authorization"][7:].encode()).hexdigest()
            d.execute("DELETE FROM native_tokens WHERE hash=?",(h,))
        return jsonify(status="ok")
    app.register_blueprint(bp)
