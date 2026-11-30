import os, time
os.environ["DATABASE_URL"] = "sqlite:///./test.db"
os.environ["SUPABASE_JWT_SECRET"] = "test-secret-test-secret-test-secret-1234"
import jwt, pytest
from fastapi.testclient import TestClient
from app.main import app
from app.db import SessionLocal
from app.models import Profile

c = TestClient(app)
def tok(sub, email):
    return {"Authorization": "Bearer " + jwt.encode({"sub": sub, "email": email, "aud": "authenticated", "exp": time.time()+600}, os.environ["SUPABASE_JWT_SECRET"], algorithm="HS256")}
A, B, C, ADM = tok("a", "a@x.com"), tok("b", "b@x.com"), tok("c", "c@x.com"), tok("adm", "adm@x.com")

@pytest.fixture(scope="module", autouse=True)
def setup():
    for h, n, p in ((A, "Ahmed Owner", "+201000000001"), (B, "Bassem Taker", "+201000000002"), (C, "Carim Other", "+201000000003"), (ADM, "Admin", "+201000000009")):
        assert c.post("/api/profile", json={"full_name": n, "phone": p, "area": "Center"}, headers=h).status_code == 201
    with SessionLocal() as db:
        db.get(Profile, "adm").role = "admin"; db.commit()   # admin is provisioned only in the database

def mk(cat):
    return c.post("/api/items", headers=A, json={"title": "Winter coat", "category_id": cat, "condition": "good", "area": "Center"})

def test_full_flow():
    cat = c.get("/api/categories").json()[0]["id"]
    assert mk(cat).status_code == 201
    r = c.post("/api/items", headers=A, json={"title": "Winter coat", "category_id": cat, "condition": "good", "price": 5})
    assert r.status_code == 422                                  # no selling
    item = c.get("/api/items").json()[0]
    assert item["price_label"] == "FREE – 0 EGP"
    assert "full_name" not in str(item) and "phone" not in str(item)
    rb = c.post(f"/api/items/{item['id']}/requests", headers=B, json={"message": "please"}).json()
    rc = c.post(f"/api/items/{item['id']}/requests", headers=C, json={}).json()
    assert c.post(f"/api/items/{item['id']}/requests", headers=B, json={}).status_code == 409   # duplicate
    assert c.post(f"/api/requests/{rb['id']}/accept", headers=B).status_code == 403           # owner only
    assert c.post(f"/api/requests/{rb['id']}/accept", headers=A).status_code == 200
    assert c.get("/api/items").json() == []                                                    # reserved is hidden
    assert c.get(f"/api/requests/{rc['id']}", headers=C).json()["status"] == "rejected"
    assert c.post(f"/api/requests/{rb['id']}/messages", headers=B, json={"body": "hi"}).status_code == 201
    v = c.get(f"/api/requests/{rb['id']}", headers=B).json()
    assert not v["identity_revealed"] and "full_name" not in v["other"]
    c.post(f"/api/requests/{rb['id']}/handover/start", headers=A)
    assert not c.get(f"/api/requests/{rb['id']}", headers=B).json()["identity_revealed"]      # one side only
    c.post(f"/api/requests/{rb['id']}/handover/start", headers=B)
    v = c.get(f"/api/requests/{rb['id']}", headers=B).json()
    assert v["other"]["full_name"] == "Ahmed Owner" and "email" not in v["other"] and "phone" not in v["other"]
    assert c.get(f"/api/requests/{rb['id']}", headers=C).status_code == 404                    # outsiders
    c.post(f"/api/requests/{rb['id']}/phone/share", headers=A)
    assert "phone" not in c.get(f"/api/requests/{rb['id']}", headers=B).json()["other"]       # one-sided consent
    c.post(f"/api/requests/{rb['id']}/phone/share", headers=B)
    assert c.get(f"/api/requests/{rb['id']}", headers=B).json()["other"]["phone"] == "+201000000001"
    assert c.post(f"/api/requests/{rb['id']}/dispute", headers=B, json={"reason": "no show"}).status_code == 201
    c.post(f"/api/requests/{rb['id']}/handover/confirm", headers=A)
    assert c.post(f"/api/requests/{rb['id']}/handover/confirm", headers=B).json()["status"] == "completed"
    assert c.get(f"/api/items/{item['id']}").json()["status"] == "completed"

def test_cancel_returns_item():
    cat = c.get("/api/categories").json()[0]["id"]
    i = mk(cat).json()
    r = c.post(f"/api/items/{i['id']}/requests", headers=B, json={}).json()
    c.post(f"/api/requests/{r['id']}/accept", headers=A)
    assert c.post(f"/api/requests/{r['id']}/cancel", headers=B, json={"reason": ""}).status_code == 422
    assert c.post(f"/api/requests/{r['id']}/cancel", headers=B, json={"reason": "changed my mind"}).status_code == 200
    assert c.get(f"/api/items/{i['id']}").json()["status"] == "available"

def test_admin_rbac_and_no_self_promotion():
    assert c.get("/api/admin/stats", headers=A).status_code == 403
    assert c.get("/api/admin/stats", headers=ADM).status_code == 200
    assert c.patch("/api/me", headers=A, json={"role": "admin"}).status_code == 422
    assert c.get("/api/me").status_code == 401
    bad = {"Authorization": "Bearer junk"}
    assert c.get("/api/me", headers=bad).status_code == 401

def test_suspend_and_delete():
    assert c.post("/api/admin/users/c/suspend", headers=ADM).status_code == 200
    assert c.get("/api/me", headers=C).status_code == 403
    assert c.delete("/api/me", headers=B).status_code == 200
    assert c.get("/api/me", headers=B).status_code == 403

def test_upload_rules():
    assert c.post("/api/uploads/check", headers=A, json={"content_type": "application/pdf", "size": 100}).status_code == 422
    assert c.post("/api/uploads/check", headers=A, json={"content_type": "image/png", "size": 100}).status_code == 200

def test_gateway_rules():
    assert c.post("/api/auth/login", json={"email": "a@x.com", "password": "short"}).status_code == 422   # min length
    assert c.get("/api/photos/../../etc/passwd").status_code in (404, 422)
    assert c.get("/api/photos/not-valid").status_code == 404
    assert c.post("/api/uploads", headers={**A, "Content-Type": "text/html"}, content=b"x").status_code == 422
    assert c.post("/api/uploads", content=b"x", headers={"Content-Type": "image/png"}).status_code in (401, 403)  # needs login
