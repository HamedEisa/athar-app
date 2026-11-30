import os
from dataclasses import dataclass

@dataclass
class Settings:
    database_url: str = os.getenv("DATABASE_URL", "sqlite:///./athar_dev.db")
    jwt_secret: str = os.getenv("SUPABASE_JWT_SECRET", "")
    cors_origins: str = os.getenv("CORS_ORIGINS", "")
    max_images: int = 6
    max_image_bytes: int = 5 * 1024 * 1024
    allowed_image_types: tuple = ("image/jpeg", "image/png", "image/webp")

def get_settings() -> Settings:
    return Settings()
