import json
import logging
from datetime import UTC, datetime
from time import perf_counter
from uuid import uuid4

from fastapi import Request, Response
from starlette.middleware.base import RequestResponseEndpoint

from .responses import error_response

logger = logging.getLogger("eldermed.requests")


def configure_request_logging() -> None:
    if not logger.handlers:
        logger.addHandler(logging.StreamHandler())
    logger.setLevel(logging.INFO)
    logger.propagate = False


async def track_request(
    request: Request, call_next: RequestResponseEndpoint
) -> Response:
    request_id = uuid4().hex
    request.state.request_id = request_id
    start = perf_counter()
    error_type = None
    try:
        response = await call_next(request)
    except Exception as exc:
        error_type = type(exc).__name__
        response = error_response(request, 500, "Terjadi kesalahan pada layanan.")

    response.headers["X-Request-ID"] = request_id
    event = {
        "timestamp": datetime.now(UTC).isoformat(),
        "event": "http_request",
        "request_id": request_id,
        "method": request.method,
        "route": getattr(request.scope.get("route"), "path", None),
        "status": response.status_code,
        "duration_ms": round((perf_counter() - start) * 1000, 2),
    }
    if error_type:
        event["error_type"] = error_type
    level = logging.ERROR if response.status_code >= 500 else logging.INFO
    logger.log(level, json.dumps(event))
    return response
