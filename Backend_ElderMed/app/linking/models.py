from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictBool

from app.catalog.models import Text

Status = Literal["PENDING", "ACTIVE", "REJECTED", "REVOKED"]


class Token(BaseModel):
    id: UUID
    patient_id: UUID
    created_at: datetime
    expires_at: datetime
    used_at: datetime | None
    used_by_user_id: UUID | None
    invalidated_at: datetime | None
    patient_name: str | None
    used_by_user_name: str | None
    is_single_use: bool = True
    display_code: str | None = None
    qr_payload: str | None = None


class PatientLink(BaseModel):
    id: UUID
    patient_id: UUID
    linked_user_id: UUID
    linked_role: Literal["anak", "dokter"]
    relation: str
    consent_status: Status
    created_at: datetime
    can_scan: bool
    can_manage_schedules: bool
    patient_name: str | None
    linked_user_name: str | None
    linked_user_hospital: str | None


class Redeem(BaseModel):
    model_config = ConfigDict(extra="forbid")
    code_or_qr_payload: str = Field(max_length=512)
    relation: Text = Field(max_length=120)


class Decision(BaseModel):
    model_config = ConfigDict(extra="forbid")
    consent_status: Literal["ACTIVE", "REJECTED", "REVOKED"]
    can_scan: StrictBool | None = None
    can_manage_schedules: StrictBool | None = None
