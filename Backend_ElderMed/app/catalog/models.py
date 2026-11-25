from datetime import datetime
from typing import Annotated, Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StrictBool,
    StringConstraints,
    model_validator,
)

Text = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1, pattern=r"^[^\x00]*$")
]
Ingredients = Annotated[list[Text], Field(min_length=1)]


class Drug(BaseModel):
    id: UUID
    generic_name: str
    brand: str
    variant: str | None
    strength: str
    form: str
    active_ingredients: list[str]
    description: str
    benefits: list[str]
    side_effects: list[str]
    usage_notes: str | None
    tts_script: str | None
    source: str
    verified_at: datetime | None
    version: int


class CreateDrug(BaseModel):
    model_config = ConfigDict(extra="forbid")
    generic_name: Text
    brand: Text
    strength: Text
    form: Text
    active_ingredients: Ingredients
    description: Text
    source: Text
    variant: Text | None = None
    benefits: list[Text] = Field(default_factory=list)
    side_effects: list[Text] = Field(default_factory=list)
    usage_notes: Text | None = None
    tts_script: Text | None = None
    is_verified: StrictBool = False


class UpdateDrug(BaseModel):
    model_config = ConfigDict(extra="forbid")
    version: int = Field(ge=1, strict=True)
    generic_name: Text | None = None
    brand: Text | None = None
    strength: Text | None = None
    form: Text | None = None
    active_ingredients: Ingredients | None = None
    description: Text | None = None
    source: Text | None = None
    variant: Text | None = None
    benefits: list[Text] | None = None
    side_effects: list[Text] | None = None
    usage_notes: Text | None = None
    tts_script: Text | None = None
    is_verified: StrictBool | None = None

    @model_validator(mode="after")
    def check_changes(self) -> Self:
        changes = self.model_fields_set - {"version"}
        if not changes:
            raise ValueError("Berikan minimal satu perubahan.")
        for name in changes - {"variant", "usage_notes", "tts_script"}:
            if getattr(self, name) is None:
                raise ValueError(f"{name} tidak boleh null.")
        return self
