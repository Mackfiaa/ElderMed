import pytest
from pydantic import ValidationError

from app.catalog.models import CreateDrug, UpdateDrug


@pytest.fixture
def payload():
    return {
        "generic_name": " Fixture ",
        "brand": "TEST",
        "strength": "TEST",
        "form": "TEST",
        "active_ingredients": [" TEST "],
        "source": "TEST ONLY",
        "description": "Data sintetis untuk pengujian.",
    }


def test_create_normalizes_content(payload):
    drug = CreateDrug.model_validate(payload)
    assert drug.generic_name == "Fixture" and drug.active_ingredients == ["TEST"]
    assert drug.is_verified is False and drug.benefits == []


@pytest.mark.parametrize(
    "change",
    [
        {"brand": "  "},
        {"active_ingredients": []},
        {"side_effects": [""]},
        {"verified_at": "2026-01-01T00:00:00Z"},
        {"version": 1},
        {"source": ""},
        {"id": "client-generated"},
        {"is_verified": "false"},
        {"tts_script": "invalid\x00text"},
    ],
)
def test_invalid_create(payload, change):
    with pytest.raises(ValidationError):
        CreateDrug.model_validate(payload | change)


@pytest.mark.parametrize(
    "patch",
    [
        {"version": 1},
        {"brand": "TEST"},
        {"version": 0, "brand": "TEST"},
        {"version": 1, "active_ingredients": None},
        {"version": 1, "source": None},
        {"version": 1, "archived_at": None},
        {"version": 1, "benefits": None},
    ],
)
def test_invalid_patch(patch):
    with pytest.raises(ValidationError):
        UpdateDrug.model_validate(patch)


def test_patch_can_clear_optional_fields_and_lists():
    patch = UpdateDrug(version=2, variant=None, benefits=[])
    assert patch.model_dump(exclude_unset=True) == {
        "version": 2,
        "variant": None,
        "benefits": [],
    }
