from datetime import date, datetime
from typing import Annotated, Literal, Self
from uuid import UUID

from pydantic import (
    AwareDatetime,
    BaseModel,
    BeforeValidator,
    ConfigDict,
    Field,
    StrictInt,
    field_validator,
    model_validator,
)

from app.catalog.models import Text

Source = Literal["MANUAL", "DOCTOR"]
Meal = Literal["BEFORE_MEAL", "AFTER_MEAL", "WITH_MEAL", "ANYTIME"]
Weekday = Annotated[StrictInt, Field(ge=1, le=7)]


def calendar_day(value):
    if isinstance(value, str) and "T" in value:
        return datetime.fromisoformat(value).date()
    return value


Day = Annotated[date, BeforeValidator(calendar_day)]


class Slot(BaseModel):
    model_config = ConfigDict(extra="forbid")
    local_time: str = Field(pattern=r"^(?:[01][0-9]|2[0-3]):[0-5][0-9]$")
    weekday_pattern: list[Weekday] = Field(
        default_factory=lambda: list(range(1, 8)), min_length=1, max_length=7
    )

    @field_validator("weekday_pattern")
    @classmethod
    def unique_days(cls, days):
        if len(set(days)) != len(days):
            raise ValueError("Hari tidak boleh berulang.")
        return sorted(days)


Slots = Annotated[list[Slot], Field(min_length=1, max_length=1440)]


class ScheduleFields(BaseModel):
    model_config = ConfigDict(extra="forbid")
    drug_id: UUID | None = None
    drug_name: Text | None = None
    dose: Text | None = None
    meal_rule: Meal | None = None
    start_date: Day | None = None
    end_date: Day | None = None
    notes: Text | None = None
    schedule_times: Slots | None = None

    @field_validator("drug_id", mode="before")
    @classmethod
    def manual_reference(cls, value):
        if isinstance(value, str) and value.startswith("manual-"):
            return None
        return value

    @model_validator(mode="after")
    def validate_fields(self) -> Self:
        if self.start_date and self.end_date and self.start_date > self.end_date:
            raise ValueError("Tanggal akhir mendahului tanggal mulai.")
        if self.schedule_times:
            times = [slot.local_time for slot in self.schedule_times]
            if len(times) != len(set(times)):
                raise ValueError("Jam tidak boleh berulang.")
        return self


class CreateSchedule(ScheduleFields):
    patient_id: UUID
    source: Source
    dose: Text
    meal_rule: Meal
    start_date: Day
    schedule_times: Slots

    @model_validator(mode="after")
    def validate_identity(self) -> Self:
        if self.drug_id is None and (self.source == "DOCTOR" or not self.drug_name):
            raise ValueError("Identitas obat diperlukan.")
        return self


class UpdateSchedule(ScheduleFields):
    prescription_version: int | None = Field(default=None, gt=0, strict=True)

    @model_validator(mode="after")
    def validate_patch(self) -> Self:
        if not self.model_fields_set - {"prescription_version"}:
            raise ValueError("Perubahan jadwal diperlukan.")
        for field in self.model_fields_set - {"notes", "end_date", "drug_id"}:
            if getattr(self, field) is None:
                raise ValueError("Nilai kosong tidak valid.")
        return self


class StoredSlot(Slot):
    id: UUID
    schedule_id: UUID


class Schedule(BaseModel):
    id: UUID
    patient_id: UUID
    drug_id: str
    source: Source
    prescription_id: UUID | None
    dose: str
    meal_rule: Meal
    start_date: date
    end_date: date | None
    schedule_times: list[StoredSlot]
    drug_name: str
    drug_strength: str | None
    doctor_id: UUID | None
    doctor_name: str | None
    prescription_version: int | None
    notes: str | None
    active: bool


class Dose(BaseModel):
    id: UUID
    schedule_id: UUID
    due_at: AwareDatetime
    deadline_at: AwareDatetime
    status: Literal["UPCOMING", "DUE", "ON_TIME", "MISSED"]
    taken_at: AwareDatetime | None
    unique_key: str
    patient_id: UUID
    drug_id: str | None
    drug_name: str
    dose: str
    meal_rule: Meal
    source: Source


class Taken(BaseModel):
    model_config = ConfigDict(extra="forbid")
    idempotency_key: Text
    timestamp: AwareDatetime
