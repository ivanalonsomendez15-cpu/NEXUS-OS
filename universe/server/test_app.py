import os, tempfile, unittest, re, io, subprocess
from pathlib import Path
TEMP=tempfile.TemporaryDirectory()
os.environ.update(NEXUS_DATA=TEMP.name,NEXUS_HTTPS="0",NEXUS_ADMIN_ALIAS="reviewer",NEXUS_ADMIN_PASSWORD="test-only-reviewer-password",NEXUS_INVITE_CODE="test-invite",NEXUS_SECRET="test-only-not-production")
from app import app, conn
app.config["TESTING"]=True
def csrf(c,path="/"):
    res=c.get(path)
    with c.session_transaction() as s: return s["csrf"]
def submit(c,path,data,**kw):
    return c.post(path,data={**data,"csrf":csrf(c)},**kw)
class UniverseTests(unittest.TestCase):
    def test_workflow(self):
        reader=app.test_client(); author=app.test_client(); moderator=app.test_client()
        self.assertEqual(reader.get("/health").json["status"],"ok")
        self.assertEqual(reader.get("/write").status_code,302)
        self.assertEqual(reader.get("/moderation").status_code,403)
        self.assertEqual(author.post("/signup",data={}).status_code,403)
        submit(author,"/signup",dict(alias="writer_test",password="test-only-writer-password",invite="test-invite",rules="yes"))
        self.assertIn(b"writer_test",author.get("/mine").data)
        submit(author,"/write",dict(title="Original test story",body="A harmless story about a garden.",genre="Ciencia",kind="short",original="yes"))
        with conn() as d: pid=d.execute("SELECT id FROM posts WHERE title=?",("Original test story",)).fetchone()[0]
        self.assertNotIn(b"Original test story",reader.get("/").data)
        self.assertEqual(reader.get("/read/"+str(pid)).status_code,404)
        self.assertEqual(author.get("/moderation").status_code,403)
        submit(moderator,"/login",dict(alias="reviewer",password="test-only-reviewer-password"))
        self.assertIn(b"Original test story",moderator.get("/moderation").data)
        self.assertEqual(submit(moderator,"/moderation/"+str(pid),dict(action="approve")).status_code,302)
        self.assertIn(b"Original test story",reader.get("/").data)
        self.assertIn(b"Original test story",reader.get("/?q="+str(pid)).data)
        submit(author,"/reaction/"+str(pid),dict(kind="save"))
        self.assertIn(b"Original test story",author.get("/saved").data)
        submit(author,"/report/"+str(pid),dict(reason="Otro"))
        self.assertIn(b"Denuncias",moderator.get("/moderation").data)
        submit(moderator,"/moderation/"+str(pid),dict(action="remove"))
        self.assertEqual(reader.get("/read/"+str(pid)).status_code,404)
        self.assertNotIn(b"Original test story",author.get("/saved").data)
    def test_video(self):
        author=app.test_client(); moderator=app.test_client(); visitor=app.test_client()
        submit(author,"/signup",dict(alias="video_test",password="test-only-video-password",invite="test-invite",rules="yes"))
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/"test.mp4"
            subprocess.run(["ffmpeg","-v","error","-f","lavfi","-i","color=c=green:s=90x160:r=10","-t","1","-c:v","libx264","-pix_fmt","yuv420p",str(p)],check=True)
            data=dict(title="Vertical test",body="A synthetic green frame.",genre="Tecnologia",kind="video",original="yes",file=(io.BytesIO(p.read_bytes()),"test.mp4"))
            res=submit(author,"/write",data,content_type="multipart/form-data")
            self.assertEqual(res.status_code,302)
        with conn() as d: pid=d.execute("SELECT id FROM posts WHERE title='Vertical test'").fetchone()[0]
        self.assertEqual(visitor.get("/media/"+str(pid)).status_code,404)
        submit(moderator,"/login",dict(alias="reviewer",password="test-only-reviewer-password"))
        submit(moderator,"/moderation/"+str(pid),dict(action="approve"))
        response=visitor.get("/media/"+str(pid))
        self.assertEqual(response.status_code,200)
        self.assertEqual(response.mimetype,"video/mp4")
        response.close()
if __name__=="__main__": unittest.main()
