from fastapi import APIRouter

from app.responses import ApiResponse

from .adherence import router as adherence_router
from .admin import directory as hospital_directory
from .admin import router as admin_router
from .auth import router as auth_router
from .drugs import router as drug_router
from .interactions import router as interaction_router
from .links import router as link_router
from .notifications import router as notification_router
from .scans import router as scan_router
from .schedules import router as schedule_router

router = APIRouter(
    prefix="/api/v1",
    responses={
        422: {"model": ApiResponse[None], "description": "Permintaan tidak valid."}
    },
)
router.include_router(admin_router)
router.include_router(hospital_directory)
router.include_router(auth_router)
router.include_router(drug_router)
router.include_router(scan_router)
router.include_router(interaction_router)
router.include_router(link_router)
router.include_router(schedule_router)
router.include_router(adherence_router)
router.include_router(notification_router)
