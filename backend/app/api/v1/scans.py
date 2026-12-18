from uuid import UUID

from fastapi import APIRouter, Depends, Response
from sqlalchemy.orm import Session

from app.api.deps import Current, Principal, require_admin, require_consented
from app.core.database import get_db
from app.schemas.common import ScanList, ScanPublic, ScanRequest, ThreatRequest
from app.services.scan_store import ScanService
from app.services.threats.engine import report_from_scan

router = APIRouter()


def scans(db: Session = Depends(get_db)) -> ScanService:
    return ScanService(db)


def _owner(principal: Principal) -> dict:
    if principal.user is not None:
        return {"user_id": principal.user.id, "guest_id": None, "expires_at": None}
    return {"user_id": None, "guest_id": principal.guest.id, "expires_at": principal.guest.expires_at}


@router.post("/scans/email", response_model=ScanPublic)
def scan_email(body: ScanRequest, principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> ScanPublic:
    owner = _owner(principal)
    return service.create(user_id=owner["user_id"], guest_id=owner["guest_id"], kind="email", content=body.content, share_with_providers=body.share_with_providers, expires_at=owner["expires_at"])


@router.post("/threat-intelligence/scan")
def scan_threat(body: ThreatRequest, principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> dict:
    owner = _owner(principal)
    created = service.create(user_id=owner["user_id"], guest_id=owner["guest_id"], kind="link", content=body.target, share_with_providers=True, expires_at=owner["expires_at"])
    return report_from_scan(body.target, created)


@router.post("/scans/link", response_model=ScanPublic)
def scan_link(body: ScanRequest, principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> ScanPublic:
    owner = _owner(principal)
    return service.create(user_id=owner["user_id"], guest_id=owner["guest_id"], kind="link", content=body.content, share_with_providers=True, expires_at=owner["expires_at"])


@router.get("/admin/scans", response_model=ScanList)
def list_admin_scans(_current: Current = Depends(require_admin), service: ScanService = Depends(scans)) -> ScanList:
    """All recent checks for the control panel. Administrators only."""
    return ScanList(items=service.list_recent())


@router.delete("/admin/scans/{scan_id}", status_code=204)
def delete_admin_scan(scan_id: UUID, current: Current = Depends(require_admin), service: ScanService = Depends(scans)) -> Response:
    """Remove one link check from a user's report. Administrators only."""
    service.delete_link(scan_id, actor_id=current.user.id)
    return Response(status_code=204)


@router.get("/scans", response_model=ScanList)
def list_scans(principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> ScanList:
    owner = _owner(principal)
    return ScanList(items=service.list_for(user_id=owner["user_id"], guest_id=owner["guest_id"]))


@router.get("/scans/{scan_id}", response_model=ScanPublic)
def get_scan(scan_id: UUID, principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> ScanPublic:
    owner = _owner(principal)
    return service.get_for(scan_id, user_id=owner["user_id"], guest_id=owner["guest_id"])


@router.delete("/scans/{scan_id}", status_code=204)
def delete_scan(scan_id: UUID, principal: Principal = Depends(require_consented), service: ScanService = Depends(scans)) -> Response:
    owner = _owner(principal)
    service.delete_for(scan_id, user_id=owner["user_id"], guest_id=owner["guest_id"])
    return Response(status_code=204)
