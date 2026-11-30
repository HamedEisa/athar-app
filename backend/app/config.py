import os
from urllib.parse import quote_plus
from dataclasses import dataclass

@dataclass
class Settings:
    database_url: str = os.getenv("DATABASE_URL") or (
        "postgresql+psycopg://{u}:{p}@{h}:{port}/postgres".format(u=quote_plus(os.environ["DB_USER"]), p=quote_plus(os.environ["DB_PASSWORD"]), h=os.environ["DB_HOST"], port=os.getenv("DB_PORT", "5432"))
        if os.getenv("DB_HOST") else "sqlite:///./athar_dev.db")
    supabase_url: str = os.getenv("SUPABASE_URL", "")
    supabase_anon_key: str = os.getenv("SUPABASE_ANON_KEY", "")
    jwt_secret: str = os.getenv("SUPABASE_JWT_SECRET", "")
    cors_origins: str = os.getenv("CORS_ORIGINS", "")
    max_images: int = 6
    max_image_bytes: int = 5 * 1024 * 1024
    allowed_image_types: tuple = ("image/jpeg", "image/png", "image/webp")

def get_settings() -> Settings:
    return Settings()
