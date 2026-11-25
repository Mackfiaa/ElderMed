from datetime import UTC, datetime
from itertools import combinations
from uuid import uuid4

import pytest

from app.interactions.engine import evaluate
from app.interactions.models import CheckInput, Rule


@pytest.mark.parametrize(
    ("severities", "expected"),
    [
        ([], "UNKNOWN"),
        (["SAFE"], "UNKNOWN"),
        (["SAFE", "SAFE", "SAFE"], "SAFE"),
        (["SAFE", "SAFE", "UNKNOWN"], "UNKNOWN"),
        (["CAUTION"], "CAUTION"),
        (["SAFE", "CAUTION", "DANGEROUS"], "DANGEROUS"),
    ],
)
def test_pair_coverage(severities, expected):
    ids = [uuid4() for _ in range(3)]
    request = CheckInput(patient_id=uuid4(), medicine_ids=[str(v) for v in ids])
    rules = [
        Rule(
            id=uuid4(),
            drug_a_id=a,
            drug_b_id=b,
            severity=severity,
            rationale="TEST ONLY",
            source="TEST ONLY",
            reviewed_at=datetime.now(UTC),
            drug_a_name="TEST ONLY A",
            drug_b_name="TEST ONLY B",
            recommendation=None,
        )
        for (a, b), severity in zip(combinations(ids, 2), severities, strict=False)
    ]
    result = evaluate(request, rules)
    assert result.status == expected
    assert result.references == (["TEST ONLY"] if rules else [])
    assert not result.doctor_alert_triggered and result.checked_at.tzinfo is not None
    if missing := 3 - sum(s != "UNKNOWN" for s in severities):
        assert f"{missing} dari 3" in result.summary_message


def test_ids_are_normalized_without_dropping_unresolved_medicines():
    drug = uuid4()
    request = CheckInput(
        patient_id=uuid4(),
        medicine_ids=[
            " " + drug.hex.upper() + " ",
            str(drug),
            "manual-1",
            "",
            "manual-1",
        ],
    )
    assert request.medicine_ids == [str(drug), "manual-1", ""]
