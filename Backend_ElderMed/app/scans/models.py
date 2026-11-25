from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

ScanStatus = Literal[
    "PENDING_CONFIRMATION", "RETAKE_REQUIRED", "FALLBACK_CATALOG", "CONFIRMED"
]


class Candidate(BaseModel):
    drug_id: UUID
    generic_name: str
    brand: str
    variant: str | None
    strength: str
    confidence: float = Field(ge=0, le=1)


class Outcome(BaseModel):
    status: ScanStatus
    ocr_text: str = ""
    candidate_drugs: list[Candidate] = Field(default_factory=list)
    confidence: float = Field(default=0, ge=0, le=1)
    package_count_detected: int = 0
    image_quality_ok: bool = True
    quality_message: str | None = None


class Scan(Outcome):
    scan_id: UUID
    actor_id: UUID
    patient_id: UUID
    image_path: str | None = None
    needs_confirmation: bool
    created_at: datetime


class Confirmation(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    patient_id: UUID
    drug_id: UUID
    strength: str = Field(min_length=1, pattern=r"^[^\x00]*$")
