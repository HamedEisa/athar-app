import secrets
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, update, func
from sqlalchemy.orm import Session
from ..db import get_db
from ..security import current_user, token_claims, rate_limit
from ..models import *
from ..schemas import *
from ..common import audit
from ..config import get_settings

router = APIRouter()

def item_public(i: Item, db: Session) -> dict:
    o = db.get(Profile, i.owner_id)
    return {"id": i.id, "title": i.title, "category_id": i.category_id, "description": i.description,
            "condition": i.condition, "area": i.area, "village_id": i.village_id, "pickup_pref": i.pickup_pref,
            "availability_note": i.availability_note, "photos": i.photos, "status": i.status,
            "price_label": "FREE – 0 EGP", "owner_anon": o.anon_code, "created_at": i.created_at.isoformat()}

@router.get("/health")
def health(): return {"ok": True}

@router.get("/villages")
def villages(db: Session = Depends(get_db)):
    return [{"id": v.id, "name_ar": v.name_ar, "name_en": v.name_en} for v in db.scalars(select(Village).where(Village.active))]

@router.get("/categories")
def categories(db: Session = Depends(get_db)):
    return [{"id": c.id, "slug": c.slug, "name_ar": c.name_ar, "name_en": c.name_en} for c in db.scalars(select(Category).where(Category.active))]

# ---- profile ----
@router.post("/profile", status_code=201)
def create_profile(body: ProfileIn, claims: dict = Depends(token_claims), db: Session = Depends(get_db)):
    if db.get(Profile, claims["sub"]): raise HTTPException(409, "profile exists")
    p = Profile(id=claims["sub"], anon_code="U" + secrets.token_hex(4).upper(), email=claims.get("email", ""),
                **body.model_dump())  # role is never taken from input
    db.add(p); audit(db, p.id, "profile.create", p.id); db.commit()
    return {"id": p.id, "anon_code": p.anon_code}

@router.get("/me")
def me(u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    return {"id": u.id, "anon_code": u.anon_code, "full_name": u.full_name, "email": u.email, "phone": u.phone,
            "area": u.area, "role": u.role, "village_id": u.village_id, **stats(db, u.id)}

def stats(db: Session, uid_: str) -> dict:
    offered = db.scalar(select(func.count()).select_from(Item).where(Item.owner_id == uid_, Item.status != "removed"))
    done = db.scalar(select(func.count()).select_from(Item).where(Item.owner_id == uid_, Item.status == "completed"))
    return {"items_offered": offered, "handovers": done}

@router.patch("/me")
def patch_me(body: ProfilePatch, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    for k, v in body.model_dump(exclude_unset=True).items(): setattr(u, k, v)
    db.commit(); return {"ok": True}

@router.delete("/me")
def delete_me(u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    """Privacy control: anonymise personal data, keep anonymous handover history."""
    u.full_name, u.email, u.phone, u.area, u.avatar_path, u.fcm_token = "deleted", "", "", "", None, None
    from datetime import datetime, timezone
    u.deleted_at = datetime.now(timezone.utc)
    for i in db.scalars(select(Item).where(Item.owner_id == u.id, Item.status.in_(["available", "reserved"]))):
        i.status = "removed"
    audit(db, u.id, "account.delete", u.id); db.commit(); return {"ok": True}

@router.get("/profiles/{anon_code}")
def public_profile(anon_code: str, db: Session = Depends(get_db)):
    p = db.scalar(select(Profile).where(Profile.anon_code == anon_code, Profile.deleted_at.is_(None)))
    if not p: raise HTTPException(404)
    return {"anon_code": p.anon_code, "area": p.area, "member_since": p.created_at.date().isoformat(), **stats(db, p.id)}

# ---- items ----
@router.post("/uploads/check")
def check_upload(m: ImageMeta, u: Profile = Depends(current_user)):
    s = get_settings()
    if m.content_type not in s.allowed_image_types or not (0 < m.size <= s.max_image_bytes):
        raise HTTPException(422, "image type or size not allowed")
    # Client uploads to the Supabase Storage bucket under its own user folder (see storage policies).
    return {"ok": True, "path_prefix": f"{u.id}/"}

@router.post("/items", status_code=201)
def create_item(body: ItemIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    if not db.get(Category, body.category_id): raise HTTPException(422, "unknown category")
    for ph in body.photos:
        if not ph.startswith(f"{u.id}/"): raise HTTPException(422, "photo path not yours")
    data = body.model_dump(); data["village_id"] = data["village_id"] or u.village_id
    i = Item(owner_id=u.id, **data); db.add(i); db.commit(); return item_public(i, db)

@router.get("/items")
def browse(q: str | None = None, category_id: str | None = None, condition: str | None = None,
           village_id: str | None = None, area: str | None = None, limit: int = 30, offset: int = 0,
           db: Session = Depends(get_db)):
    from datetime import datetime, timedelta, timezone
    cutoff = datetime.now(timezone.utc) - timedelta(days=60)
    db.execute(update(Item).where(Item.status == "available", Item.created_at < cutoff).values(status="expired")); db.commit()
    st = select(Item).where(Item.status == "available")
    if q: st = st.where(Item.title.ilike(f"%{q}%"))
    if category_id: st = st.where(Item.category_id == category_id)
    if condition: st = st.where(Item.condition == condition)
    if village_id: st = st.where(Item.village_id == village_id)
    if area: st = st.where(Item.area == area)
    st = st.order_by(Item.created_at.desc()).limit(min(limit, 50)).offset(max(offset, 0))
    return [item_public(i, db) for i in db.scalars(st)]

@router.get("/items/mine")
def my_items(u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    return [item_public(i, db) for i in db.scalars(select(Item).where(Item.owner_id == u.id, Item.status != "removed").order_by(Item.created_at.desc()))]

@router.get("/items/{item_id}")
def get_item(item_id: str, db: Session = Depends(get_db)):
    i = db.get(Item, item_id)
    if not i or i.status == "removed": raise HTTPException(404)
    return item_public(i, db)

@router.patch("/items/{item_id}")
def edit_item(item_id: str, body: ItemPatch, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    i = db.get(Item, item_id)
    if not i or i.owner_id != u.id or i.status == "removed": raise HTTPException(404)
    if i.status in ("reserved", "completed"): raise HTTPException(409, "item is in a handover")
    d = body.model_dump(exclude_unset=True)
    for ph in d.get("photos") or []:
        if not ph.startswith(f"{u.id}/"): raise HTTPException(422, "photo path not yours")
    for k, v in d.items(): setattr(i, k, v)
    db.commit(); return item_public(i, db)

@router.post("/items/{item_id}/renew")
def renew_item(item_id: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    from datetime import datetime, timezone
    i = db.get(Item, item_id)
    if not i or i.owner_id != u.id or i.status != "expired": raise HTTPException(404)
    i.status = "available"; i.created_at = datetime.now(timezone.utc); db.commit(); return item_public(i, db)

@router.delete("/items/{item_id}")
def delete_item(item_id: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    i = db.get(Item, item_id)
    if not i or i.owner_id != u.id or i.status == "removed": raise HTTPException(404)
    if i.status == "reserved": raise HTTPException(409, "cancel the reservation first")
    i.status = "removed"; db.commit(); return {"ok": True}

@router.post("/reports", status_code=201)
def report(body: ReportIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    r = Report(reporter_id=u.id, **body.model_dump()); db.add(r); db.commit(); return {"id": r.id}

# ---- notifications ----
@router.get("/notifications")
def notifications(u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.scalars(select(Notification).where(Notification.user_id == u.id).order_by(Notification.created_at.desc()).limit(100))
    return [{"id": n.id, "kind": n.kind, "ref_id": n.ref_id, "text": n.text, "read": n.read, "created_at": n.created_at.isoformat()} for n in rows]

@router.post("/notifications/{nid}/read")
def read_notification(nid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    n = db.get(Notification, nid)
    if not n or n.user_id != u.id: raise HTTPException(404)
    n.read = True; db.commit(); return {"ok": True}
