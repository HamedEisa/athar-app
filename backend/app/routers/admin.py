from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, func
from sqlalchemy.orm import Session
from ..db import get_db
from ..security import admin_user
from ..models import *
from ..common import audit, notify

router = APIRouter(prefix="/admin")

@router.get("/reports")
def reports(status: str = "open", db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    return [{"id": r.id, "target_type": r.target_type, "target_id": r.target_id, "reason": r.reason, "status": r.status}
            for r in db.scalars(select(Report).where(Report.status == status).order_by(Report.created_at))]

@router.post("/reports/{rid}/resolve")
def resolve(rid: str, db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    r = db.get(Report, rid)
    if not r: raise HTTPException(404)
    r.status = "resolved"; audit(db, a.id, "report.resolve", rid); db.commit(); return {"ok": True}

@router.post("/items/{item_id}/remove")
def remove_item(item_id: str, db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    i = db.get(Item, item_id)
    if not i: raise HTTPException(404)
    i.status = "removed"; notify(db, i.owner_id, "item.removed", "تم حذف إعلانك لمخالفته القواعد", i.id)
    audit(db, a.id, "item.remove", item_id); db.commit(); return {"ok": True}

@router.post("/users/{uid_}/suspend")
def suspend(uid_: str, suspended: bool = True, db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    u = db.get(Profile, uid_)
    if not u: raise HTTPException(404)
    if u.id == a.id: raise HTTPException(409, "cannot suspend yourself")
    u.suspended = suspended; audit(db, a.id, "user.suspend", uid_, suspended=suspended); db.commit(); return {"ok": True}

@router.post("/categories", status_code=201)
def add_category(slug: str, name_ar: str, name_en: str, db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    c = Category(slug=slug, name_ar=name_ar, name_en=name_en); db.add(c)
    audit(db, a.id, "category.add", slug); db.commit(); return {"id": c.id}

@router.post("/villages", status_code=201)
def add_village(name_ar: str, name_en: str, governorate: str = "", db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    v = Village(name_ar=name_ar, name_en=name_en, governorate=governorate); db.add(v)
    audit(db, a.id, "village.add", name_en); db.commit(); return {"id": v.id}

@router.get("/stats")
def stats(db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    c = lambda m, *w: db.scalar(select(func.count()).select_from(m).where(*w))
    return {"users": c(Profile), "items": c(Item), "available": c(Item, Item.status == "available"),
            "handovers": c(Item, Item.status == "completed"), "open_reports": c(Report, Report.status == "open")}

@router.get("/disputes")
def disputes(db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    return [{"id": r.id, "target_id": r.target_id, "reason": r.reason} for r in db.scalars(
        select(Report).where(Report.target_type == "handover", Report.status == "open"))]

@router.get("/audit")
def audit_log(limit: int = 100, db: Session = Depends(get_db), a: Profile = Depends(admin_user)):
    return [{"actor": l.actor_id, "action": l.action, "target": l.target, "detail": l.detail, "at": l.created_at.isoformat()}
            for l in db.scalars(select(AuditLog).order_by(AuditLog.created_at.desc()).limit(min(limit, 500)))]
