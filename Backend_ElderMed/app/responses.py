from collections.abc import Mapping
from typing import Generic, TypeVar

from fastapi import Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from starlette.exceptions import HTTPException

T = TypeVar("T")


class ApiResponse(BaseModel, Generic[T]):
    code: int
    message: str
    data: T
    request_id: str


def error_response(
    request: Request,
    status: int,
    message: str,
    headers: Mapping[str, str] | None = None,
) -> JSONResponse:
    payload = ApiResponse[None](
        code=status, message=message, data=None, request_id=request.state.request_id
    )
    return JSONResponse(payload.model_dump(), status_code=status, headers=headers)


async def http_error(request: Request, exc: HTTPException) -> JSONResponse:
    message = "Permintaan tidak dapat diproses."
    if exc.status_code >= 500:
        message = "Terjadi kesalahan pada layanan."
    elif isinstance(exc.detail, str):
        message = exc.detail
    return error_response(request, exc.status_code, message, exc.headers)


async def validation_error(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    return error_response(request, 422, "Permintaan tidak valid.")
