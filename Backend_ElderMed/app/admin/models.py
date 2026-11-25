from datetime import datetime
from typing import Annotated, Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StrictBool,
    field_validator,
    model_validator,
)

from app.auth.models import Registration, Role
from app.catalog.models import Text

Email = Annotated[
    str, Field(max_length=254, pattern=r"^[^\s@\x00]+@[^\s@\x00]+\.[^\s@\x00]+$")
]
Phone = Annotated[str, Field(pattern=r"^(?:08|(?:\+?62)8)[0-9]{8,13}$")]
Number = Annotated[Text, Field(min_length=6, max_length=100)]


class Input(BaseModel):
    model_config = ConfigDict(
        extra="forbid", str_strip_whitespace=True, allow_inf_nan=False
    )


class UserFields(Input):
    role: Role | None = None
    name: Text | None = Field(default=None, max_length=200)
    email: Email | None = None
    phone: Phone | None = None
    timezone: Text | None = None
    is_active: StrictBool | None = None
    family_relation: Text | None = None
    str_number: Number | None = None
    sip_number: Number | None = None
    hospital: Text | None = None
    partner_hospital_id: UUID | None = None
    specialization: Text | None = None

    @field_validator("timezone")
    @classmethod
    def zone(cls, value):
        return Registration.valid_zone(value) if value is not None else None


class CreateUser(UserFields):
    role: Role
    name: Text = Field(max_length=200)
    email: Email
    phone: Phone
    timezone: Text = "Asia/Jakarta"
    is_active: StrictBool = True


class UpdateUser(UserFields):
    @model_validator(mode="after")
    def check_patch(self) -> Self:
        require_changes(
            self,
            {
                "family_relation",
                "str_number",
                "sip_number",
                "hospital",
                "partner_hospital_id",
                "specialization",
            },
        )
        return self


def require_changes(model: BaseModel, nullable: set[str]) -> None:
    if not model.model_fields_set or any(
        getattr(model, key) is None for key in model.model_fields_set - nullable
    ):
        raise ValueError("Perubahan kosong atau nilai null tidak valid.")


class HospitalFields(Input):
    name: Text | None = None
    type: Text | None = None
    address: Text | None = None
    city: Text | None = None
    phone: Text | None = None
    emergency_phone: Text | None = None
    specialties: list[Text] | None = None
    description: Text | None = None
    bpjs_supported: StrictBool | None = None
    geriatric_clinic_available: StrictBool | None = None
    distance_km: float | None = Field(default=None, ge=0)
    is_verified_partner: StrictBool | None = None
    operating_hours: Text | None = None


class CreateHospital(HospitalFields):
    name: Text
    type: Text
    address: Text
    city: Text
    phone: Text
    specialties: list[Text] = Field(default_factory=list)
    bpjs_supported: StrictBool = False
    geriatric_clinic_available: StrictBool = False
    is_verified_partner: StrictBool = False
    operating_hours: Text


class UpdateHospital(HospitalFields):
    @model_validator(mode="after")
    def check_patch(self) -> Self:
        require_changes(self, {"emergency_phone", "description", "distance_km"})
        return self


class Hospital(BaseModel):
    id: UUID
    name: str
    type: str
    address: str
    city: str
    phone: str
    emergency_phone: str | None
    specialties: list[str]
    description: str | None
    bpjs_supported: bool
    geriatric_clinic_available: bool
    distance_km: float | None
    is_verified_partner: bool
    operating_hours: str


class AuditLog(BaseModel):
    id: UUID
    actor_id: UUID
    actor_name: str | None
    actor_role: Role | None
    action: str
    entity: str
    entity_id: UUID
    timestamp: datetime
    details: str | None
