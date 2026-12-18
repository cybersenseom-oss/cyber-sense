from __future__ import annotations

from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.api.deps import Principal, require, require_consented
from app.api.v1.intel import _limit
from app.core.database import get_db
from app.services.intel.security_feed import create_admin_news, delete_admin_news, feed, update_admin_news

router = APIRouter()


class NewsWrite(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    content: str = Field(min_length=1, max_length=8000)


class NewsPatch(BaseModel):
    title: Optional[str] = Field(default=None, min_length=1, max_length=200)
    content: Optional[str] = Field(default=None, min_length=1, max_length=8000)


class SecurityNewsPublic(BaseModel):
    id: UUID
    title: str
    content: str
    created_by: Optional[UUID] = None
    created_at: object
    updated_at: object

    model_config = {"from_attributes": True}


@router.get("/security-news")
def list_security_news(
    source_type: str = "all",
    category: Optional[str] = None,
    language: Optional[str] = None,
    search: Optional[str] = None,
    page: int = 1,
    limit: int = 20,
    sort: str = "newest",
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> dict:
    _limit(principal)
    items, total = feed(db, source_type=source_type, category=category, language=language, search=search, page=page, limit=limit, sort=sort)
    return {"items": items, "page": page, "limit": limit, "total": total}


@router.post("/security-news", status_code=201)
def post_security_news(
    body: NewsWrite,
    current=Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> dict:
    row = create_admin_news(db, current.user, body.title, body.content)
    return SecurityNewsPublic.model_validate(row).model_dump(mode="json")


@router.patch("/security-news/{news_id}")
def patch_security_news(
    news_id: UUID,
    body: NewsPatch,
    current=Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> dict:
    row = update_admin_news(db, current.user, news_id, body.title, body.content)
    return SecurityNewsPublic.model_validate(row).model_dump(mode="json")


@router.delete("/security-news/{news_id}", status_code=204)
def remove_security_news(
    news_id: UUID,
    current=Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> Response:
    delete_admin_news(db, current.user, news_id)
    return Response(status_code=204)
