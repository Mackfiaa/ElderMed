from typing import Literal

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from starlette.exceptions import HTTPException

from .api.v1.router import router as v1_router
from .config import Settings
from .request_logging import configure_request_logging, track_request
from .responses import ApiResponse, http_error, validation_error


class Health(BaseModel):
    status: Literal["ok"] = "ok"


def create_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or Settings()
    configure_request_logging()
    app = FastAPI(title="ElderMed API", version="1.0.0", redoc_url=None)
    app.state.settings = settings
    app.add_exception_handler(HTTPException, http_error)
    app.add_exception_handler(RequestValidationError, validation_error)
    app.middleware("http")(track_request)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=[str(origin).rstrip("/") for origin in settings.cors_origins],
        allow_methods=["GET", "POST", "PATCH", "DELETE"],
        allow_headers=["Authorization", "Content-Type"],
        expose_headers=["X-Request-ID"],
    )

    @app.get("/health", tags=["Operations"], summary="Periksa proses API")
    async def health(request: Request) -> ApiResponse[Health]:
        return ApiResponse[Health](
            code=200, message="OK", data=Health(), request_id=request.state.request_id
        )

    app.include_router(v1_router)
    return app
