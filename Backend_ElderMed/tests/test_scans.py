import json
from io import BytesIO
from uuid import uuid4

import numpy as np
import pytest
from fastapi import HTTPException
from PIL import Image

from app.scans.matching import recognize_blocks
from app.scans.ocr import MAX_BYTES, TextBlock, native, preprocess


def test_nested_numpy_serialization():
    data = {
        "blocks": [
            {
                "box": np.array([[1, 2]], dtype=np.int32),
                "confidence": np.float32(0.75),
                "valid": np.bool_(True),
            }
        ],
        "count": np.int32(1),
    }
    assert json.loads(json.dumps(native(data), allow_nan=False)) == {
        "blocks": [{"box": [[1, 2]], "confidence": 0.75, "valid": True}],
        "count": 1,
    }


def test_invalid_images():
    for data, mime, status in [
        (b"bad", "image/png", 422),
        (b"bad", "text/plain", 415),
        (b"x" * (MAX_BYTES + 1), "image/png", 413),
    ]:
        with pytest.raises(HTTPException) as exc:
            preprocess(data, mime)
        assert exc.value.status_code == status
    stream = BytesIO()
    Image.new("L", (100, 100)).save(stream, "PNG")
    with pytest.raises(HTTPException) as exc:
        preprocess(stream.getvalue(), "image/jpeg")
    assert exc.value.status_code == 415
    image, readable = preprocess(stream.getvalue(), "image/png")
    assert image.mode == "RGB" and not readable
    stream = BytesIO()
    Image.new("1", (5000, 4100)).save(stream, "PNG")
    with pytest.raises(HTTPException) as exc:
        preprocess(stream.getvalue(), "image/png")
    assert exc.value.status_code == 413


def test_match_outcomes():
    products = [
        dict(
            drug_id=uuid4(),
            generic_name="Fixture",
            brand=brand,
            strength=strength,
            variant=None,
        )
        for brand, strength in [
            ("Alpha", "5 mg"),
            ("Alpha", "50 mg"),
            ("Beta", "10 mg"),
        ]
    ]

    def result(text, confidence=0.9):
        return recognize_blocks([TextBlock(text=text, confidence=confidence)], products)

    assert result("Alpha", 0.2).status == "RETAKE_REQUIRED"
    assert result("Alphabeta").status == "FALLBACK_CATALOG"
    multiple = result("Alpha and Beta")
    assert multiple.status == "RETAKE_REQUIRED" and multiple.package_count_detected == 2
    ambiguous = result("ALPHA")
    assert (
        len(ambiguous.candidate_drugs) == 2
        and ambiguous.status == "PENDING_CONFIRMATION"
    )
    assert all(c.confidence == 0.9 for c in ambiguous.candidate_drugs)
    assert [c.strength for c in result("ALPHA 50mg").candidate_drugs] == ["50 mg"]
    assert result("ALPHA 0,5 mg").status == "FALLBACK_CATALOG"
    assert result("ALPHA 5 mg/ml").status == "FALLBACK_CATALOG"


def test_exif_orientation_and_single_frame():
    original = Image.new("RGB", (240, 120))
    exif = original.getexif()
    exif[274] = 6
    stream = BytesIO()
    original.save(stream, "JPEG", exif=exif)
    assert preprocess(stream.getvalue(), "image/jpeg")[0].size == (120, 240)
    stream = BytesIO()
    original.save(
        stream,
        "PNG",
        save_all=True,
        append_images=[Image.new("RGB", original.size, "white")],
    )
    with pytest.raises(HTTPException) as exc:
        preprocess(stream.getvalue(), "image/png")
    assert exc.value.status_code == 422
