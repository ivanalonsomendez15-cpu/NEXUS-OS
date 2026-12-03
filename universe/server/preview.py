"""Free Render preview: curated catalog, no user writes or secret configuration."""
import os, secrets, tempfile, json
from pathlib import Path
os.environ["NEXUS_SECRET"]=secrets.token_hex(32)
os.environ["NEXUS_DATA"]=tempfile.mkdtemp(prefix="nexus-preview-")
os.environ["NEXUS_HTTPS"]="1"
for key in ("NEXUS_NATIVE_UPLOADS","NEXUS_DURABLE_STORAGE","NEXUS_ADMIN_ALIAS","NEXUS_ADMIN_PASSWORD","NEXUS_INVITE_CODE","OPENAI_API_KEY","NEXUS_AI_MODEL"):
    os.environ.pop(key,None)
from app import app, conn
from flask import request, redirect, url_for, jsonify, render_template, session

catalog=Path(__file__).resolve().parents[1]/"catalog.json"
with conn() as d:
    d.execute("INSERT INTO users(id,alias,password) VALUES(1,'Nexus Editorial','not-a-login')")
    for p in json.loads(catalog.read_text(encoding="utf-8"))["items"]:
        d.execute("INSERT INTO posts(id,owner,title,body,genre,kind,created,status) VALUES(?,1,?,?,?,?,?,'approved')",
            (int(p["id"][1:]),p["title"],p["body"],p["genre"],p["kind"],p["date"]))

@app.context_processor
def preview_context():
    return {"preview":True}

@app.before_request
def limit_preview():
    if request.endpoint=="health":
        return jsonify(status="ok",schema=1,service="nexus-universe",ai=False,mode="read-only-preview",persistent_user_storage=False)
    if request.endpoint not in {"feed","read","download","static"} or request.method not in {"GET","HEAD"}:
        return render_template("preview_unavailable.html"), 503
