import time, collections
import jwt
from fastapi import Depends, HTTPException, Header
from sqlalchemy.orm import Session
from .config import get_settings
from .db import get_db
from .models import Profile, Role

_jwks = {}

def decode_token(token: str) -> dict:
    """Supabase signs with an asymmetric key (ES256/RS256) on new projects: verify via the public JWKS,
    no secret needed. Legacy projects use HS256 with SUPABASE_JWT_SECRET."""
    s = get_settings()
    try:
        alg = jwt.get_unverified_header(token).get("alg")
        if alg == "HS256":
            if not s.jwt_secret:
                raise HTTPException(500, "server auth not configured")
            return jwt.decode(token, s.jwt_secret, algorithms=["HS256"], audience="authenticated")
        if alg in ("ES256", "RS256") and s.supabase_url:
            from jwt import PyJWKClient
            c = _jwks.setdefault(s.supabase_url, PyJWKClient(s.supabase_url.rstrip("/") + "/auth/v1/.well-known/jwks.json", cache_keys=True))
            key = c.get_signing_key_from_jwt(token).key
            return jwt.decode(token, key, algorithms=[alg], audience="authenticated")
    except HTTPException:
        raise
    except Exception:
        pass
    raise HTTPException(401, "invalid token")

def token_claims(authorization: str = Header(default="")) -> dict:
    if not authorization.lower().startswith("bearer "):
        raise HTTPException(401, "missing token")
    return decode_token(authorization[7:])

def current_user(claims: dict = Depends(token_claims), db: Session = Depends(get_db)) -> Profile:
    u = db.get(Profile, claims["sub"])
    if not u or u.deleted_at:
        raise HTTPException(403, "profile required")
    if u.suspended:
        raise HTTPException(403, "account suspended")
    return u

def admin_user(u: Profile = Depends(current_user)) -> Profile:
    # Role lives only in the database. Never trusted from the client or the token.
    if u.role != Role.admin.value:
        raise HTTPException(403, "admin only")
    return u

class RateLimiter:
    """Small in-process limiter. Good for one free-tier instance; use Redis later if scaled."""
    def __init__(self, limit: int, window: int):
        self.limit, self.window, self.hits = limit, window, collections.defaultdict(list)
    def __call__(self, key: str):
        t = time.time(); h = [x for x in self.hits[key] if t - x < self.window]
        if len(h) >= self.limit:
            raise HTTPException(429, "too many requests")
        h.append(t); self.hits[key] = h

write_limiter = RateLimiter(60, 60)
def rate_limit(u: Profile = Depends(current_user)):
    write_limiter(u.id)
