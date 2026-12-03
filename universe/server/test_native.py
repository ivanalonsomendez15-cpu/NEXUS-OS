import hashlib, os, tempfile, unittest
TMP=tempfile.TemporaryDirectory()
os.environ.update(NEXUS_DATA=TMP.name,NEXUS_HTTPS="0",NEXUS_ADMIN_ALIAS="reviewer",NEXUS_ADMIN_PASSWORD="test-reviewer-password",NEXUS_INVITE_CODE="test-invite",NEXUS_SECRET="test-only-secret",NEXUS_NATIVE_UPLOADS="1",NEXUS_DURABLE_STORAGE="1")
from app import app, conn
from werkzeug.security import generate_password_hash
app.config["TESTING"]=True
class NativeUploadTests(unittest.TestCase):
    def test_native_flow(self):
        c=app.test_client()
        self.assertEqual(c.get("/api/native/capabilities").json["limits"]["video"],5_000_000_000)
        with conn() as d:
            d.execute("INSERT INTO users(alias,password) VALUES(?,?)",("native_writer",generate_password_hash("test-native-password")))
            d.execute("INSERT INTO users(alias,password) VALUES(?,?)",("native_other",generate_password_hash("test-other-password")))
        def login(alias,pw):
            r=c.post("/api/native/login",json={"alias":alias,"password":pw})
            self.assertEqual(r.status_code,200)
            return {"Authorization":"Bearer "+r.json["token"]}
        h=login("native_writer","test-native-password")
        other=login("native_other","test-other-password")
        sample=b"%PDF-1.7 synthetic test data only"
        p=dict(title="Test PDF",body="Sample",genre="Ciencia",kind="pdf",original=True,size=len(sample),sha256=hashlib.sha256(sample).hexdigest())
        self.assertEqual(c.post("/api/native/uploads",json=p).status_code,401)
        self.assertEqual(c.post("/api/native/uploads",json=dict(p,kind="video",size=5_000_000_001),headers=h).status_code,400)
        r=c.post("/api/native/uploads",json=p,headers=h)
        self.assertEqual(r.status_code,201)
        route="/api/native/uploads/"+r.json["id"]
        def chunk(offset,body,auth=h):
            return c.put(route,data=body,content_type="application/octet-stream",headers={**auth,"X-Offset":str(offset)})
        self.assertEqual(chunk(0,b"xx",other).status_code,404)
        self.assertEqual(c.post(route+"/complete",headers=h).status_code,409)
        self.assertEqual(chunk(0,sample[:8]).json["offset"],8)
        self.assertEqual(chunk(0,sample[:8]).status_code,409)
        resume=c.post("/api/native/uploads",json=p,headers=h)
        self.assertEqual(resume.json["offset"],8)
        self.assertEqual(chunk(8,sample[8:]).json["offset"],len(sample))
        r=c.post(route+"/complete",headers=h)
        self.assertEqual(r.status_code,201)
        self.assertEqual(r.json["status"],"pending")
        pid=r.json["id"]
        self.assertEqual(c.get("/media/"+str(pid)).status_code,404)
        self.assertNotIn(b"Test PDF",c.get("/").data)
        mod=app.test_client();mod.get("/login")
        with mod.session_transaction() as sess: csrf=sess["csrf"]
        mod.post("/login",data=dict(csrf=csrf,alias="reviewer",password="test-reviewer-password"))
        mod.get("/moderation")
        with mod.session_transaction() as sess: csrf=sess["csrf"]
        self.assertEqual(mod.post("/moderation/"+str(pid),data=dict(csrf=csrf,action="approve")).status_code,302)
        r=c.get("/media/"+str(pid))
        self.assertEqual(r.status_code,200)
        self.assertIn("attachment",r.headers["Content-Disposition"])
        self.assertEqual(r.data,sample);r.close()
        self.assertEqual(c.post("/api/native/logout",headers=h).status_code,200)
        self.assertEqual(c.post("/api/native/posts",json=dict(title="Text",body="Sample",genre="Ciencia",kind="short",original=True),headers=h).status_code,401)
if __name__=="__main__": unittest.main()
