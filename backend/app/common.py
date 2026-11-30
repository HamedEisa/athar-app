from sqlalchemy.orm import Session
from .models import Notification, AuditLog, Profile, Item, ItemRequest, Block
from sqlalchemy import select

def notify(db: Session, user_id: str, kind: str, text: str, ref_id: str | None = None):
    db.add(Notification(user_id=user_id, kind=kind, text=text, ref_id=ref_id))
    # Optional FCM push: skipped silently when not configured. In-app center is the fallback.

def audit(db: Session, actor: str | None, action: str, target: str | None = None, **detail):
    db.add(AuditLog(actor_id=actor, action=action, target=target, detail=detail))

def reveal_ok(r: ItemRequest) -> bool:
    return r.status in ("accepted", "completed") and r.owner_start and r.requester_start

def party_view(db: Session, r: ItemRequest, viewer: Profile) -> dict:
    """The other side of a request. Real identity only after BOTH consented."""
    item = db.get(Item, r.item_id)
    other_id = r.requester_id if viewer.id == item.owner_id else item.owner_id
    o = db.get(Profile, other_id)
    out = {"anon_code": o.anon_code, "area": o.area, "revealed": False}
    if reveal_ok(r):
        out.update(revealed=True, full_name=o.full_name)  # phone and email stay private unless separately consented
        if r.owner_phone_ok and r.requester_phone_ok:
            out["phone"] = o.phone
    return out

def is_blocked(db: Session, a: str, b: str) -> bool:
    return db.scalar(select(Block).where(((Block.blocker_id == a) & (Block.blocked_id == b)) | ((Block.blocker_id == b) & (Block.blocked_id == a)))) is not None
