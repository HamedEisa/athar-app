"""Proxy for networks that cannot reach supabase.co: the phone only talks to this API.
Auth uses the Supabase Auth REST API with the public (anon/publishable) key.
Photos go to Supabase Storage with the USER's own token, so storage RLS still applies."""
import re, time
from collections import defaultdict, deque
import httpx
from fastapi import APIRouter, Depends, HTTPException, Request, Response
from pydantic import BaseModel, Field
from ..config import get_settings
from ..security import current_user
from ..models import Profile

router = APIRouter()
_hits: dict = defaultdict(deque)

def _limit(request: Request, n: int = 12, window: int = 60):
    ip = (request.headers.get("x-forwarded-for") or (request.client.host if request.client else "x")).split(",")[0].strip()
    q = _hits[ip]; now = time.time()
    while q and now - q[0] > window: q.popleft()
    if len(q) >= n: raise HTTPException(429, "too many attempts")
    q.append(now)

class Creds(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=8, max_length=128)

class Refresh(BaseModel):
    refresh_token: str = Field(min_length=10, max_length=2000)

def _sb(path: str, json: dict, params: dict | None = None) -> dict:
    s = get_settings()
    if not s.supabase_url or not s.supabase_anon_key: raise HTTPException(503, "auth not configured")
    try:
        r = httpx.post(f"{s.supabase_url}/auth/v1/{path}", json=json, params=params, timeout=30,
                       headers={"apikey": s.supabase_anon_key, "Content-Type": "application/json"})
    except httpx.HTTPError:
        raise HTTPException(502, "auth service unreachable")
    data = r.json() if r.content else {}
    if r.status_code >= 400:
        msg = str(data.get("msg") or data.get("error_description") or data.get("message") or "auth error")
        raise HTTPException(r.status_code if r.status_code in (400, 401, 422, 429) else 400, msg)
    return data

def _session(d: dict) -> dict:
    if not d.get("access_token"): return {"session": None}
    u = d.get("user") or {}
    return {"access_token": d["access_token"], "refresh_token": d.get("refresh_token", ""), "expires_in": d.get("expires_in", 3600),
            "user": {"id": u.get("id"), "email": u.get("email")}}

@router.post("/auth/signup")
def signup(b: Creds, request: Request):
    _limit(request)
    return _session(_sb("signup", {"email": b.email.strip(), "password": b.password}))

@router.post("/auth/login")
def login(b: Creds, request: Request):
    _limit(request)
    return _session(_sb("token", {"email": b.email.strip(), "password": b.password}, {"grant_type": "password"}))

@router.post("/auth/refresh")
def refresh(b: Refresh, request: Request):
    _limit(request, 30)
    return _session(_sb("token", {"refresh_token": b.refresh_token}, {"grant_type": "refresh_token"}))

EXT = {"image/jpeg": "jpg", "image/png": "png", "image/webp": "webp"}

@router.post("/uploads")
async def upload(request: Request, u: Profile = Depends(current_user)):
    s = get_settings()
    ct = (request.headers.get("content-type") or "").split(";")[0].strip().lower()
    if ct not in s.allowed_image_types: raise HTTPException(422, "image type not allowed")
    declared = int(request.headers.get("content-length") or 0)
    if declared > s.max_image_bytes: raise HTTPException(422, "image too large")
    data = await request.body()
    if not (0 < len(data) <= s.max_image_bytes): raise HTTPException(422, "image type or size not allowed")
    path = f"{u.id}/{int(time.time() * 1000000)}.{EXT[ct]}"
    token = request.headers["authorization"].split(" ", 1)[1]
    try:
        async with httpx.AsyncClient(timeout=60) as cl:
            r = await cl.post(f"{s.supabase_url}/storage/v1/object/item-photos/{path}", content=data,
                              headers={"apikey": s.supabase_anon_key, "Authorization": f"Bearer {token}", "Content-Type": ct})
    except httpx.HTTPError:
        raise HTTPException(502, "storage unreachable")
    if r.status_code >= 400: raise HTTPException(502, "storage rejected the upload")
    return {"path": path}

PHOTO_RE = re.compile(r"^[A-Za-z0-9-]{1,64}/\d{10,20}\.(jpg|png|webp)$")

@router.get("/photos/{path:path}")
async def photo(path: str):
    s = get_settings()
    if not PHOTO_RE.match(path): raise HTTPException(404, "not found")
    try:
        async with httpx.AsyncClient(timeout=30) as cl:
            r = await cl.get(f"{s.supabase_url}/storage/v1/object/public/item-photos/{path}")
    except httpx.HTTPError:
        raise HTTPException(502, "storage unreachable")
    if r.status_code != 200: raise HTTPException(404, "not found")
    return Response(r.content, media_type=r.headers.get("content-type", "image/jpeg"), headers={"Cache-Control": "public, max-age=86400"})
