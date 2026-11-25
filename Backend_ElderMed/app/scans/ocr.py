"""Single-package image validation and the starter's English EasyOCR pipeline."""

from functools import lru_cache
from io import BytesIO
from pathlib import Path
from struct import error as StructError
from threading import Lock

import numpy as np
from fastapi import HTTPException
from PIL import Image, ImageOps, ImageStat, UnidentifiedImageError
from pydantic import BaseModel, Field, FiniteFloat

MAX_BYTES = 8_000_000
FORMATS = {"image/jpeg": "JPEG", "image/png": "PNG", "image/webp": "WEBP"}
_inference_lock = Lock()


class TextBlock(BaseModel):
    text: str
    confidence: FiniteFloat = Field(ge=0, le=1)


def native(value):
    if isinstance(value, np.ndarray):
        return native(value.tolist())
    if isinstance(value, np.generic):
        return value.item()
    if isinstance(value, dict):
        return {key: native(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [native(item) for item in value]
    return value


def preprocess(data: bytes, mime: str) -> tuple[Image.Image, bool]:
    if len(data) > MAX_BYTES:
        raise HTTPException(413, "Ukuran gambar melebihi 8 MB.")
    if mime not in FORMATS:
        raise HTTPException(415, "Gunakan JPEG, PNG atau WebP.")
    try:
        with Image.open(BytesIO(data)) as source:
            if source.format != FORMATS[mime]:
                raise HTTPException(415, "Tipe berkas berbeda dari isi gambar.")
            if source.width * source.height > 20_000_000:
                raise HTTPException(413, "Resolusi gambar terlalu besar.")
            if getattr(source, "n_frames", 1) != 1:
                raise HTTPException(422, "Kirim satu gambar diam.")
            source.verify()
        with Image.open(BytesIO(data)) as source:
            image = ImageOps.exif_transpose(source).convert("RGB")
        image.thumbnail((1800, 1800))
    except Image.DecompressionBombError:
        raise HTTPException(413, "Resolusi gambar terlalu besar.") from None
    except (
        UnidentifiedImageError,
        OSError,
        ValueError,
        SyntaxError,
        StructError,
        EOFError,
    ):
        raise HTTPException(422, "Isi gambar tidak dapat dibaca.") from None
    readable = (
        min(image.size) >= 64 and ImageStat.Stat(image.convert("L")).stddev[0] >= 5
    )
    return image, readable


@lru_cache(maxsize=1)
def load_reader(directory: Path):
    import easyocr

    return easyocr.Reader(
        ["en"],
        gpu=False,
        model_storage_directory=str(directory),
        user_network_directory=str(directory / "user_network"),
        download_enabled=False,
        verbose=False,
    )


def extract(image: Image.Image, directory: Path) -> list[TextBlock]:
    if not _inference_lock.acquire(blocking=False):
        raise HTTPException(503, "OCR sedang digunakan.")
    try:
        reader = load_reader(directory)
        raw = reader.readtext(np.asarray(image), detail=1, paragraph=False)
        blocks = []
        for _, text, score in native(raw):
            blocks.append(
                TextBlock(text=text.replace("\x00", "").strip(), confidence=score)
            )
        return blocks
    except Exception as exc:
        raise HTTPException(503, "Mesin OCR tidak tersedia.") from exc
    finally:
        _inference_lock.release()
