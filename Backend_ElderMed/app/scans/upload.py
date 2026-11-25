from dataclasses import dataclass
from uuid import UUID

from fastapi import HTTPException, Request
from starlette.datastructures import UploadFile
from starlette.formparsers import MultiPartException, MultiPartParser

from .ocr import MAX_BYTES


@dataclass
class Photo:
    data: bytes
    mime: str
    patient_id: UUID | None


async def read_photo(request: Request) -> Photo:
    if (
        request.headers.get("content-type", "").split(";")[0].lower()
        != "multipart/form-data"
    ):
        raise HTTPException(415, "Gunakan multipart/form-data.")

    async def limited_stream():
        total = 0
        async for chunk in request.stream():
            total += len(chunk)
            if total > MAX_BYTES + 16_384:
                raise HTTPException(413, "Ukuran unggahan melebihi batas.")
            yield chunk

    try:
        form = await MultiPartParser(
            request.headers,
            limited_stream(),
            max_files=1,
            max_fields=1,
            max_part_size=256,
        ).parse()
    except MultiPartException:
        raise HTTPException(422, "Kirim satu file dan patient_id opsional.") from None
    try:
        file = form.get("file")
        if not isinstance(file, UploadFile) or set(form) - {"file", "patient_id"}:
            raise HTTPException(422, "Kirim satu file dan patient_id opsional.")
        raw_id = form.get("patient_id")
        try:
            patient_id = UUID(str(raw_id)) if raw_id is not None else None
        except ValueError:
            raise HTTPException(422, "patient_id tidak valid.") from None
        if file.size is not None and file.size > MAX_BYTES:
            raise HTTPException(413, "Ukuran gambar melebihi 8 MB.")
        return Photo(
            await file.read(MAX_BYTES + 1), file.content_type or "", patient_id
        )
    finally:
        await form.close()
