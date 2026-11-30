from pydantic import BaseModel, Field, field_validator, ConfigDict
from .models import CONDITIONS

class ProfileIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    full_name: str = Field(min_length=2, max_length=120)
    phone: str = Field(pattern=r"^\+?[0-9]{8,15}$")
    village_id: str | None = None
    area: str = Field(default="", max_length=120)

class ProfilePatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    full_name: str | None = Field(default=None, min_length=2, max_length=120)
    phone: str | None = Field(default=None, pattern=r"^\+?[0-9]{8,15}$")
    area: str | None = Field(default=None, max_length=120)
    avatar_path: str | None = None
    fcm_token: str | None = None

class ItemIn(BaseModel):
    # extra=forbid means any "price" field is rejected: no selling.
    model_config = ConfigDict(extra="forbid")
    title: str = Field(min_length=3, max_length=120)
    category_id: str
    description: str = Field(default="", max_length=2000)
    condition: str
    area: str = Field(default="", max_length=120)
    village_id: str | None = None
    pickup_pref: str = "pickup"
    availability_note: str = Field(default="", max_length=200)
    photos: list[str] = Field(default_factory=list, max_length=6)
    @field_validator("condition")
    @classmethod
    def _c(cls, v):
        if v not in CONDITIONS: raise ValueError("bad condition")
        return v
    @field_validator("pickup_pref")
    @classmethod
    def _p(cls, v):
        if v not in ("pickup", "delivery", "either"): raise ValueError("bad pickup_pref")
        return v

class ItemPatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    title: str | None = Field(default=None, min_length=3, max_length=120)
    description: str | None = Field(default=None, max_length=2000)
    condition: str | None = None
    area: str | None = None
    pickup_pref: str | None = None
    availability_note: str | None = None
    photos: list[str] | None = Field(default=None, max_length=6)

class RequestIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    message: str = Field(default="", max_length=500)

class CancelIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    reason: str = Field(min_length=3, max_length=300)  # mandatory

class MessageIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    body: str = Field(default="", max_length=1000)
    image_path: str | None = None

class BlockIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    anon_code: str = Field(min_length=3, max_length=30)

class DisputeIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    reason: str = Field(min_length=3, max_length=500)

class ReportIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    target_type: str = Field(pattern="^(item|user|handover)$")
    target_id: str
    reason: str = Field(min_length=3, max_length=500)

class ImageMeta(BaseModel):
    content_type: str
    size: int
