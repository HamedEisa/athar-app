from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from .config import get_settings
from .db import Base, engine, SessionLocal
from .models import Category, Village, CATEGORIES_SEED
from .routers import core, requests, admin, gateway

CAT_AR = {"clothes": "ملابس", "furniture": "أثاث", "books": "كتب", "toys": "ألعاب", "kitchen": "أدوات مطبخ",
          "electronics": "إلكترونيات", "school": "مستلزمات مدرسية", "other": "أخرى"}

def seed(db):
    if not db.scalar(select(Category)):
        for s in CATEGORIES_SEED: db.add(Category(slug=s, name_en=s.title(), name_ar=CAT_AR[s]))
    if not db.scalar(select(Village)):
        db.add(Village(name_ar="كنيسة دمشيت", name_en="Kaniset Damshiet", governorate="Gharbia"))
    db.commit()

def create_app() -> FastAPI:
    app = FastAPI(title="ATHAR API", version="0.1.0")
    s = get_settings()
    if s.cors_origins:
        app.add_middleware(CORSMiddleware, allow_origins=s.cors_origins.split(","), allow_methods=["*"], allow_headers=["*"])
    Base.metadata.create_all(engine)  # in production Supabase migrations own the schema
    with SessionLocal() as db: seed(db)
    for r in (core.router, requests.router, admin.router, gateway.router): app.include_router(r, prefix="/api")
    return app

app = create_app()
