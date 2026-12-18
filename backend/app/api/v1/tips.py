from __future__ import annotations

from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.api.deps import Current, Principal, require, require_consented
from app.api.v1.intel import _limit
from app.core.database import get_db
from app.services import tips as tips_service

router = APIRouter()


class TipWrite(BaseModel):
    title: str = Field(min_length=1, max_length=160)
    body: str = Field(min_length=1, max_length=8000)
    language: str = Field(default="en", min_length=2, max_length=8)


class TipPatch(BaseModel):
    title: Optional[str] = Field(default=None, min_length=1, max_length=160)
    body: Optional[str] = Field(default=None, min_length=1, max_length=8000)
    language: Optional[str] = Field(default=None, min_length=2, max_length=8)


class TipPublic(BaseModel):
    id: UUID
    title: str
    body: str
    language: str
    created_by: Optional[UUID] = None
    created_at: object
    updated_at: object

    model_config = {"from_attributes": True}


@router.get("/tips")
def list_tips(
    language: Optional[str] = Query(default=None),
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> dict:
    _limit(principal)
    items = tips_service.list_tips(db, language=language)
    return {"items": [TipPublic.model_validate(row).model_dump(mode="json") for row in items]}


@router.post("/tips", status_code=201)
def create_tip(
    body: TipWrite,
    current: Current = Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> dict:
    row = tips_service.create_tip(db, current.user, title=body.title, body=body.body, language=body.language)
    return TipPublic.model_validate(row).model_dump(mode="json")


@router.patch("/tips/{tip_id}")
def patch_tip(
    tip_id: UUID,
    body: TipPatch,
    current: Current = Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> dict:
    row = tips_service.update_tip(
        db,
        current.user,
        tip_id,
        title=body.title,
        body=body.body,
        language=body.language,
    )
    return TipPublic.model_validate(row).model_dump(mode="json")


@router.delete("/tips/{tip_id}", status_code=204)
def remove_tip(
    tip_id: UUID,
    current: Current = Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> Response:
    tips_service.delete_tip(db, current.user, tip_id)
    return Response(status_code=204)
