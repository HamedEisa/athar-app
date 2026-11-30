from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session
from ..db import get_db
from ..security import current_user, rate_limit
from ..models import *
from ..schemas import *
from ..common import notify, audit, party_view, reveal_ok, is_blocked

router = APIRouter()

def _req(db, rid, u, lock=False):
    r = db.get(ItemRequest, rid, with_for_update=lock)
    if not r: raise HTTPException(404)
    item = db.get(Item, r.item_id, with_for_update=lock)
    if u.id not in (r.requester_id, item.owner_id): raise HTTPException(404)  # no existence leak
    return r, item

def _view(db, r, item, u):
    return {"id": r.id, "item_id": r.item_id, "item_title": item.title, "status": r.status, "message": r.message,
            "role": "owner" if u.id == item.owner_id else "requester",
            "other": party_view(db, r, u), "identity_revealed": reveal_ok(r),
            "my_start": r.owner_start if u.id == item.owner_id else r.requester_start,
            "my_done": r.owner_done if u.id == item.owner_id else r.requester_done,
            "my_phone_ok": r.owner_phone_ok if u.id == item.owner_id else r.requester_phone_ok,
            "cancel_reason": r.cancel_reason, "created_at": r.created_at.isoformat()}

@router.post("/items/{item_id}/requests", status_code=201)
def request_item(item_id: str, body: RequestIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    item = db.get(Item, item_id)
    if not item or item.status != "available": raise HTTPException(404, "item not available")
    if item.owner_id == u.id: raise HTTPException(409, "cannot request your own item")
    dup = db.scalar(select(ItemRequest).where(ItemRequest.item_id == item_id, ItemRequest.requester_id == u.id))
    if dup: raise HTTPException(409, "already requested")
    r = ItemRequest(item_id=item_id, requester_id=u.id, message=body.message)
    db.add(r); db.flush()
    notify(db, item.owner_id, "request.new", f"طلب جديد على: {item.title}", r.id)
    db.commit(); return _view(db, r, item, u)

@router.get("/items/{item_id}/requests")
def item_requests(item_id: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    item = db.get(Item, item_id)
    if not item or item.owner_id != u.id: raise HTTPException(404)
    rs = db.scalars(select(ItemRequest).where(ItemRequest.item_id == item_id).order_by(ItemRequest.created_at))
    return [_view(db, r, item, u) for r in rs]

@router.get("/requests")
def my_requests(u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    rs = db.scalars(select(ItemRequest).join(Item, Item.id == ItemRequest.item_id).where(
        (ItemRequest.requester_id == u.id) | (Item.owner_id == u.id)).order_by(ItemRequest.created_at.desc()))
    return [_view(db, r, db.get(Item, r.item_id), u) for r in rs]

@router.get("/requests/{rid}")
def get_request(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    r, item = _req(db, rid, u); return _view(db, r, item, u)

@router.post("/requests/{rid}/accept")
def accept(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    r, item = _req(db, rid, u, lock=True)
    if item.owner_id != u.id: raise HTTPException(403, "owner only")
    if r.status != "pending": raise HTTPException(409, "request not pending")
    if item.status != "available": raise HTTPException(409, "item already reserved")  # one reservation at a time
    r.status, item.status = "accepted", "reserved"
    notify(db, r.requester_id, "request.accepted", f"تم قبول طلبك: {item.title}", r.id)
    for o in db.scalars(select(ItemRequest).where(ItemRequest.item_id == item.id, ItemRequest.id != r.id, ItemRequest.status == "pending")):
        o.status = "rejected"; notify(db, o.requester_id, "request.rejected", f"تم اختيار شخص آخر: {item.title}", o.id)
    audit(db, u.id, "request.accept", r.id); db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/reject")
def reject(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    r, item = _req(db, rid, u, lock=True)
    if item.owner_id != u.id: raise HTTPException(403, "owner only")
    if r.status != "pending": raise HTTPException(409, "request not pending")
    r.status = "rejected"; notify(db, r.requester_id, "request.rejected", f"تم رفض طلبك: {item.title}", r.id)
    db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/cancel")
def cancel(rid: str, body: CancelIn, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    r, item = _req(db, rid, u, lock=True)
    if r.status not in ("pending", "accepted"): raise HTTPException(409, "cannot cancel")
    was = r.status
    r.status, r.cancel_reason, r.cancelled_by = "cancelled", body.reason, u.id
    if was == "accepted" and item.status == "reserved": item.status = "available"
    other = r.requester_id if u.id == item.owner_id else item.owner_id
    notify(db, other, "request.cancelled", f"تم الإلغاء: {item.title}", r.id)
    audit(db, u.id, "request.cancel", r.id, reason=body.reason); db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/handover/start")
def start(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    """Each side consents to reveal identity. Real name and phone show only when both did."""
    r, item = _req(db, rid, u, lock=True)
    if r.status != "accepted": raise HTTPException(409, "request not accepted")
    if u.id == item.owner_id: r.owner_start = True
    else: r.requester_start = True
    other = r.requester_id if u.id == item.owner_id else item.owner_id
    notify(db, other, "handover.start", "الطرف الآخر وافق على بدء التسليم", r.id)
    db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/handover/confirm")
def confirm(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    r, item = _req(db, rid, u, lock=True)
    if r.status != "accepted" or not reveal_ok(r): raise HTTPException(409, "handover not started by both")
    if u.id == item.owner_id: r.owner_done = True
    else: r.requester_done = True
    if r.owner_done and r.requester_done:
        r.status, item.status = "completed", "completed"
        notify(db, item.owner_id, "handover.done", f"تم التسليم: {item.title}", r.id)
        notify(db, r.requester_id, "handover.done", f"تم التسليم: {item.title}", r.id)
    db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/phone/share")
def share_phone(rid: str, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    """Separate consent: the phone is shown only when BOTH chose to share it, after identity reveal."""
    r, item = _req(db, rid, u, lock=True)
    if r.status not in ("accepted", "completed") or not reveal_ok(r): raise HTTPException(409, "identity not revealed yet")
    if u.id == item.owner_id: r.owner_phone_ok = True
    else: r.requester_phone_ok = True
    other = r.requester_id if u.id == item.owner_id else item.owner_id
    notify(db, other, "phone.share", "الطرف الآخر وافق على مشاركة رقم الموبايل", r.id)
    db.commit(); return _view(db, r, item, u)

@router.post("/requests/{rid}/dispute", status_code=201)
def dispute(rid: str, body: DisputeIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    r, item = _req(db, rid, u)
    if r.status != "accepted": raise HTTPException(409, "no open handover")
    rep = Report(reporter_id=u.id, target_type="handover", target_id=rid, reason=body.reason); db.add(rep)
    audit(db, u.id, "handover.dispute", rid); db.commit(); return {"id": rep.id}

@router.post("/blocks", status_code=201)
def block_user(body: BlockIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    o = db.scalar(select(Profile).where(Profile.anon_code == body.anon_code))
    if not o or o.id == u.id: raise HTTPException(404)
    if not db.get(Block, (u.id, o.id)): db.add(Block(blocker_id=u.id, blocked_id=o.id)); audit(db, u.id, "user.block", o.id)
    db.commit(); return {"ok": True}

# ---- chat (REST polling; WebSocket can be layered on later) ----
@router.get("/requests/{rid}/messages")
def messages(rid: str, after: str | None = None, u: Profile = Depends(current_user), db: Session = Depends(get_db)):
    from datetime import datetime, timezone
    r, item = _req(db, rid, u)
    rows = list(db.scalars(select(Message).where(Message.request_id == rid).order_by(Message.created_at)))
    seen = False
    for m in rows:
        if m.sender_id != u.id and m.read_at is None: m.read_at = datetime.now(timezone.utc); seen = True
    if seen: db.commit()
    other = r.requester_id if u.id == item.owner_id else item.owner_id
    return {"blocked": is_blocked(db, u.id, other), "messages": [{"id": m.id, "mine": m.sender_id == u.id, "body": m.body, "image": m.image_path,
            "read": m.read_at is not None, "created_at": m.created_at.isoformat()} for m in rows]}

@router.post("/requests/{rid}/messages", status_code=201)
def send(rid: str, body: MessageIn, u: Profile = Depends(current_user), db: Session = Depends(get_db), _=Depends(rate_limit)):
    r, item = _req(db, rid, u)
    if r.status not in ("accepted", "completed"): raise HTTPException(409, "chat opens after acceptance")
    if not body.body.strip() and not body.image_path: raise HTTPException(422, "empty message")
    if body.image_path and not body.image_path.startswith(f"{u.id}/"): raise HTTPException(422, "image path not yours")
    other = r.requester_id if u.id == item.owner_id else item.owner_id
    if is_blocked(db, u.id, other): raise HTTPException(403, "blocked")
    m = Message(request_id=rid, sender_id=u.id, body=body.body.strip(), image_path=body.image_path); db.add(m)
    notify(db, other, "message.new", "رسالة جديدة", rid); db.commit()
    return {"id": m.id}
