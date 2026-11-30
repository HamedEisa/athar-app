from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, DeclarativeBase
from .config import get_settings

class Base(DeclarativeBase):
    pass

_s = get_settings()
engine = create_engine(_s.database_url, pool_pre_ping=True,
    connect_args={"check_same_thread": False} if _s.database_url.startswith("sqlite") else {})
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
