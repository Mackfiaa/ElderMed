from datetime import datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, StrictBool, field_validator, model_validator

from app.catalog.models import Text

Severity = Literal["SAFE", "CAUTION", "DANGEROUS", "UNKNOWN"]


class Rule(BaseModel):
    id: UUID
    drug_a_id: UUID
    drug_b_id: UUID
    severity: Severity
    rationale: str
    source: str
    reviewed_at: datetime | None
    drug_a_name: str
    drug_b_name: str
    recommendation: str | None


class CreateRule(BaseModel):
    model_config = ConfigDict(extra="forbid")
    drug_a_id: UUID
    drug_b_id: UUID
    severity: Severity
    rationale: Text
    source: Text
    recommendation: Text | None = None
    is_reviewed: StrictBool = False


class UpdateRule(BaseModel):
    model_config = ConfigDict(extra="forbid")
    drug_a_id: UUID | None = None
    drug_b_id: UUID | None = None
    severity: Severity | None = None
    rationale: Text | None = None
    source: Text | None = None
    recommendation: Text | None = None
    is_reviewed: StrictBool | None = None

    @model_validator(mode="after")
    def valid_patch(self) -> Self:
        if not self.model_fields_set or any(
            getattr(self, key) is None
            for key in self.model_fields_set - {"recommendation"}
        ):
            raise ValueError("Perubahan aturan tidak valid.")
        return self


class CheckInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    patient_id: UUID
    medicine_ids: list[str]

    @field_validator("medicine_ids")
    @classmethod
    def normalize_ids(cls, values: list[str]) -> list[str]:
        ids = []
        for value in values:
            value = value.strip()
            try:
                value = str(UUID(value))
            except ValueError:
                pass  # Unresolved medicines still count toward pair coverage.
            ids.append(value)
        return list(dict.fromkeys(ids))


class CheckResult(CheckInput):
    status: Severity
    summary_message: str
    rules: list[Rule]
    references: list[str]
    doctor_alert_triggered: bool = False
    checked_at: datetime
