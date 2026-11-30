import uuid, enum
from datetime import datetime, timezone
from sqlalchemy import String, Text, Integer, Boolean, DateTime, ForeignKey, JSON, UniqueConstraint, Index
from sqlalchemy.orm import Mapped, mapped_column, relationship
from .db import Base

def now(): return datetime.now(timezone.utc)
def uid(): return str(uuid.uuid4())

class Role(str, enum.Enum):
    user = "user"; admin = "admin"
class ItemStatus(str, enum.Enum):
    available = "available"; reserved = "reserved"; completed = "completed"; removed = "removed"; expired = "expired"
class ReqStatus(str, enum.Enum):
    pending = "pending"; accepted = "accepted"; rejected = "rejected"; cancelled = "cancelled"; completed = "completed"

CATEGORIES_SEED = ["clothes", "furniture", "books", "toys", "kitchen", "electronics", "school", "other"]
CONDITIONS = ("new", "like_new", "good", "needs_repair")

class Village(Base):
    __tablename__ = "villages"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    name_ar: Mapped[str] = mapped_column(String(120))
    name_en: Mapped[str] = mapped_column(String(120))
    governorate: Mapped[str] = mapped_column(String(120), default="")
    country: Mapped[str] = mapped_column(String(2), default="EG")
    active: Mapped[bool] = mapped_column(Boolean, default=True)

class Category(Base):
    __tablename__ = "categories"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    slug: Mapped[str] = mapped_column(String(60), unique=True)
    name_ar: Mapped[str] = mapped_column(String(120))
    name_en: Mapped[str] = mapped_column(String(120))
    active: Mapped[bool] = mapped_column(Boolean, default=True)

class Profile(Base):
    """id equals the Supabase auth.users id."""
    __tablename__ = "profiles"
    id: Mapped[str] = mapped_column(String, primary_key=True)
    anon_code: Mapped[str] = mapped_column(String(12), unique=True)
    full_name: Mapped[str] = mapped_column(String(120))
    email: Mapped[str] = mapped_column(String(254))
    phone: Mapped[str] = mapped_column(String(32))
    village_id: Mapped[str | None] = mapped_column(ForeignKey("villages.id"), nullable=True)
    area: Mapped[str] = mapped_column(String(120), default="")
    avatar_path: Mapped[str | None] = mapped_column(String(300), nullable=True)
    role: Mapped[str] = mapped_column(String(10), default=Role.user.value)
    suspended: Mapped[bool] = mapped_column(Boolean, default=False)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    fcm_token: Mapped[str | None] = mapped_column(String(400), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)

class Item(Base):
    __tablename__ = "items"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    owner_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"), index=True)
    title: Mapped[str] = mapped_column(String(120))
    category_id: Mapped[str] = mapped_column(ForeignKey("categories.id"))
    description: Mapped[str] = mapped_column(Text, default="")
    condition: Mapped[str] = mapped_column(String(20))
    village_id: Mapped[str | None] = mapped_column(ForeignKey("villages.id"), nullable=True)
    area: Mapped[str] = mapped_column(String(120), default="")
    pickup_pref: Mapped[str] = mapped_column(String(20), default="pickup")  # pickup | delivery | either
    availability_note: Mapped[str] = mapped_column(String(200), default="")
    photos: Mapped[list] = mapped_column(JSON, default=list)
    status: Mapped[str] = mapped_column(String(12), default=ItemStatus.available.value, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now, onupdate=now)
    # No price column on purpose. Every listing is FREE.

class ItemRequest(Base):
    __tablename__ = "item_requests"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    item_id: Mapped[str] = mapped_column(ForeignKey("items.id"), index=True)
    requester_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"), index=True)
    message: Mapped[str] = mapped_column(String(500), default="")
    status: Mapped[str] = mapped_column(String(12), default=ReqStatus.pending.value)
    cancel_reason: Mapped[str | None] = mapped_column(String(300), nullable=True)
    cancelled_by: Mapped[str | None] = mapped_column(String, nullable=True)
    owner_start: Mapped[bool] = mapped_column(Boolean, default=False)       # consent to reveal identity
    requester_start: Mapped[bool] = mapped_column(Boolean, default=False)
    owner_done: Mapped[bool] = mapped_column(Boolean, default=False)        # handover confirmed
    requester_done: Mapped[bool] = mapped_column(Boolean, default=False)
    owner_phone_ok: Mapped[bool] = mapped_column(Boolean, default=False)      # separate consent to share phone
    requester_phone_ok: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)
    __table_args__ = (UniqueConstraint("item_id", "requester_id", name="uq_request_once"),)

class Message(Base):
    __tablename__ = "messages"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    request_id: Mapped[str] = mapped_column(ForeignKey("item_requests.id"), index=True)
    sender_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"))
    body: Mapped[str] = mapped_column(String(1000), default="")
    image_path: Mapped[str | None] = mapped_column(String, nullable=True)
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now, index=True)

class Block(Base):
    __tablename__ = "blocks"
    blocker_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"), primary_key=True)
    blocked_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)

class Notification(Base):
    __tablename__ = "notifications"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    user_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"), index=True)
    kind: Mapped[str] = mapped_column(String(40))
    ref_id: Mapped[str | None] = mapped_column(String, nullable=True)
    text: Mapped[str] = mapped_column(String(300))
    read: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)

class Report(Base):
    __tablename__ = "reports"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    reporter_id: Mapped[str] = mapped_column(ForeignKey("profiles.id"))
    target_type: Mapped[str] = mapped_column(String(10))  # item | user | handover
    target_id: Mapped[str] = mapped_column(String)
    reason: Mapped[str] = mapped_column(String(500))
    status: Mapped[str] = mapped_column(String(10), default="open")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)

class AuditLog(Base):
    __tablename__ = "audit_logs"
    id: Mapped[str] = mapped_column(String, primary_key=True, default=uid)
    actor_id: Mapped[str | None] = mapped_column(String, nullable=True)
    action: Mapped[str] = mapped_column(String(60))
    target: Mapped[str | None] = mapped_column(String, nullable=True)
    detail: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=now)
