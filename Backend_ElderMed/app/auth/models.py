from datetime import UTC, datetime
from typing import Literal, Self
from uuid import UUID
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import (
    AwareDatetime,
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
    model_validator,
)

Role = Literal["orang_tua", "anak", "dokter", "admin"]
DoctorStatus = Literal["PENDING", "VERIFIED", "REJECTED"]


class DoctorCredential(BaseModel):
    user_id: UUID
    str_number: str
    sip_number: str
    hospital: str
    partner_hospital_id: UUID | None
    specialization: str | None
    verification_status: DoctorStatus


class UserProfile(BaseModel):
    id: UUID
    role: Role
    name: str
    email: str
    phone: str
    timezone: str
    created_at: datetime
    consent_accepted_at: datetime | None
    family_relation: str | None
    avatar_url: str | None
    is_active: bool
    doctor_credential: DoctorCredential | None


class Registration(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    role: Literal["orang_tua", "anak", "dokter"]
    name: str = Field(min_length=1, max_length=200)
    phone: str = Field(pattern=r"^(?:08|(?:\+?62)8)[0-9]{8,13}$")
    timezone: str = "Asia/Jakarta"
    consent_accepted_at: AwareDatetime
    family_relation: str | None = Field(None, min_length=1, max_length=120)
    str_number: str | None = Field(None, min_length=6, max_length=100)
    sip_number: str | None = Field(None, min_length=6, max_length=100)
    hospital: str | None = Field(None, min_length=1, max_length=250)
    partner_hospital_id: UUID | None = None
    specialization: str | None = Field(None, min_length=1, max_length=200)

    @field_validator("timezone")
    @classmethod
    def valid_zone(cls, value: str) -> str:
        try:
            ZoneInfo(value)
        except (ValueError, ZoneInfoNotFoundError):
            raise ValueError("Zona waktu tidak dikenali") from None
        return value

    @model_validator(mode="after")
    def validate_role_fields(self) -> Self:
        if self.consent_accepted_at > datetime.now(UTC):
            raise ValueError("Waktu persetujuan belum terjadi")
        if self.family_relation and self.role != "anak":
            raise ValueError("Relasi keluarga khusus role anak")
        required = (self.str_number, self.sip_number, self.hospital)
        if self.role == "dokter":
            if not all(required):
                raise ValueError("STR, SIP dan rumah sakit wajib untuk dokter")
        elif any((*required, self.partner_hospital_id, self.specialization)):
            raise ValueError("Kredensial khusus role dokter")
        return self


class Verification(BaseModel):
    model_config = ConfigDict(extra="forbid")
    verification_status: Literal["VERIFIED", "REJECTED"]
