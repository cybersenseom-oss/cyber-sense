"""Admin audit log listing. Uses audit_logs (Phase 9 admin_logs requirement)."""

from __future__ import annotations

from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.api.deps import Current, require
from app.core.database import get_db
from app.models import AuditLog

router = APIRouter()


class AuditPublic(BaseModel):
    id: UUID
    actor_user_id: Optional[UUID] = None
    action: str
    target_type: str
    target_id: str
    metadata: dict
    created_at: object

    model_config = {"from_attributes": True}


@router.get("/audit-logs")
def list_audit_logs(
    q: str = Query(default=""),
    action: str = Query(default=""),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=50, ge=1, le=200),
    limit: int = Query(default=0, ge=0, le=200),
    current: Current = Depends(require("activity.read_all")),
    db: Session = Depends(get_db),
) -> dict:
    del current
    filters: list[object] = []
    needle = (q or "").strip()
    if needle:
        like = f"%{needle.lower()}%"
        filters.append(
            or_(
                func.lower(AuditLog.action).like(like),
                func.lower(AuditLog.target_type).like(like),
                func.lower(AuditLog.target_id).like(like),
            )
        )
    if action.strip():
        filters.append(AuditLog.action == action.strip())
    size = limit if limit else page_size
    offset = 0 if limit else (page - 1) * size
    stmt = select(AuditLog)
    count_stmt = select(func.count()).select_from(AuditLog)
    if filters:
        stmt = stmt.where(*filters)
        count_stmt = count_stmt.where(*filters)
    total = int(db.scalar(count_stmt) or 0)
    rows = list(db.scalars(stmt.order_by(AuditLog.created_at.desc()).offset(offset).limit(size)))
    items = []
    for row in rows:
        items.append(
            {
                "id": str(row.id),
                "actor_user_id": str(row.actor_user_id) if row.actor_user_id else None,
                "action": row.action,
                "target_type": row.target_type,
                "target_id": row.target_id,
                "metadata": row.metadata_json or {},
                "created_at": row.created_at,
            }
        )
    return {"items": items, "total": total, "page": 1 if limit else page, "page_size": size}
