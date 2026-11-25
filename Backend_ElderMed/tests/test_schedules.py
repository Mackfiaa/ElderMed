from uuid import uuid4

import pytest
from pydantic import ValidationError

from app.schedules.models import CreateSchedule, UpdateSchedule


def body():
    return dict(
        patient_id=uuid4(),
        source="MANUAL",
        drug_name="TEST ONLY",
        dose="TEST",
        meal_rule="ANYTIME",
        start_date="2026-11-24T23:40:00+07:00",
        schedule_times=[{"local_time": "00:05"}],
    )


def test_calendar_day_and_default_weekdays():
    schedule = CreateSchedule.model_validate(body())
    assert schedule.start_date.isoformat() == "2026-11-24"
    assert schedule.schedule_times[0].weekday_pattern == [1, 2, 3, 4, 5, 6, 7]


@pytest.mark.parametrize(
    "change",
    [
        {"source": "DOCTOR"},
        {"dose": " "},
        {"end_date": "2026-01-01"},
        {"schedule_times": []},
        {"schedule_times": [{"local_time": "24:00"}]},
        {"schedule_times": [{"local_time": "00:05", "weekday_pattern": [1, 1]}]},
        {"schedule_times": [{"local_time": "00:05", "weekday_pattern": [0]}]},
        {"schedule_times": [{"local_time": "00:05"}] * 2},
    ],
)
def test_invalid_schedule(change):
    with pytest.raises(ValidationError):
        CreateSchedule.model_validate(body() | change)


@pytest.mark.parametrize(
    "change",
    [
        {"source": "MANUAL"},
        {"patient_id": str(uuid4())},
        {"dose": None},
        {"prescription_version": 2},
        {},
    ],
)
def test_immutable_or_empty_patch(change):
    with pytest.raises(ValidationError):
        UpdateSchedule.model_validate(change)
