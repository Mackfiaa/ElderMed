from typing import Annotated
from uuid import UUID

import psycopg
from fastapi import APIRouter, Depends, Query, Request, Response

from app.auth.profiles import current_profile, profile_db, require_role
from app.catalog import drugs
from app.catalog.models import CreateDrug, Drug, UpdateDrug
from app.responses import ApiResponse

router = APIRouter(tags=["Drug Catalog"])
CatalogDB = Annotated[psycopg.Connection, Depends(profile_db, scope="function")]
reader = Depends(current_profile)
admin = Depends(require_role("admin"))


@router.get("/drugs", dependencies=[reader])
def list_catalog(
    request: Request,
    db: CatalogDB,
    query: Annotated[str, Query(pattern=r"^[^\x00]*$")] = "",
) -> ApiResponse[list[Drug]]:
    return ApiResponse(
        code=200,
        message="OK",
        data=drugs.list_drugs(db, query),
        request_id=request.state.request_id,
    )


@router.get("/drugs/{id}", dependencies=[reader])
def drug_detail(id: UUID, request: Request, db: CatalogDB) -> ApiResponse[Drug]:
    return ApiResponse(
        code=200,
        message="OK",
        data=drugs.get_drug(db, id),
        request_id=request.state.request_id,
    )


@router.post("/admin/drugs", status_code=201, dependencies=[admin])
def create(data: CreateDrug, request: Request, db: CatalogDB) -> ApiResponse[Drug]:
    return ApiResponse(
        code=201,
        message="Obat ditambahkan.",
        data=drugs.create_drug(db, data),
        request_id=request.state.request_id,
    )


@router.patch("/admin/drugs/{id}", dependencies=[admin])
def update(
    id: UUID, data: UpdateDrug, request: Request, db: CatalogDB
) -> ApiResponse[Drug]:
    return ApiResponse(
        code=200,
        message="Obat diperbarui.",
        data=drugs.update_drug(db, id, data),
        request_id=request.state.request_id,
    )


@router.delete("/admin/drugs/{id}", status_code=204, dependencies=[admin])
def archive(id: UUID, db: CatalogDB) -> Response:
    drugs.archive_drug(db, id)
    return Response(status_code=204)
