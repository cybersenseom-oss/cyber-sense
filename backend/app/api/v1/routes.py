from uuid import UUID

from fastapi import APIRouter, Depends, Query, Request, Response
from sqlalchemy.orm import Session

from app.api.deps import Current, client_ip, device_from, get_current, require, require_admin
from app.core.database import get_db
from app.schemas.common import (
    ActivityList,
    AdminPasswordReset,
    AdminUserCreate,
    ChallengeResponse,
    ForgotPasswordRequest,
    AdminPanelLoginRequest,
    LoginRequest,
    PasswordChange,
    ProfileUpdate,
    BiometricDisableRequest,
    BiometricEnableResponse,
    RefreshRequest,
    RegisterRequest,
    ResendOtpRequest,
    ResetPasswordRequest,
    SessionList,
    TokenResponse,
    UserList,
    UserPublic,
    UserStats,
    UserUpdate,
    VerifyOtpRequest,
)
from app.services.accounts import AccountService
from app.services.otp_provider import build_sender

router = APIRouter()


def service(db: Session = Depends(get_db)) -> AccountService:
    return AccountService(db, build_sender())


@router.get("/health")
def health() -> dict:
    return {"status": "ok", "service": "cyber-sense"}


@router.post("/auth/register", response_model=ChallengeResponse)
def register(body: RegisterRequest, request: Request, db_service: AccountService = Depends(service)) -> ChallengeResponse:
    return db_service.register(body.full_name, str(body.email), body.country_code, body.phone, body.password, client_ip(request))


@router.post("/auth/login", response_model=ChallengeResponse)
def login(body: LoginRequest, request: Request, db_service: AccountService = Depends(service)) -> ChallengeResponse:
    return db_service.login(str(body.email), body.password, device_from(request, body.device_name), client_ip(request), request.headers.get("user-agent", ""))


@router.post("/auth/admin-login", response_model=ChallengeResponse)
def admin_panel_login(body: AdminPanelLoginRequest, request: Request, db_service: AccountService = Depends(service)) -> ChallengeResponse:
    return db_service.admin_panel_login(str(body.email), body.country_code, body.phone, device_from(request, body.device_name), client_ip(request), request.headers.get("user-agent", ""))


@router.post("/auth/verify-otp", response_model=TokenResponse)
def verify_otp(body: VerifyOtpRequest, request: Request, db_service: AccountService = Depends(service)) -> TokenResponse:
    return db_service.verify(body.challenge_id, body.code, device_from(request, body.device_name), client_ip(request), request.headers.get("user-agent", ""))


@router.post("/auth/resend-otp", response_model=ChallengeResponse)
def resend_otp(body: ResendOtpRequest, request: Request, db_service: AccountService = Depends(service)) -> ChallengeResponse:
    return db_service.resend(body.challenge_id, client_ip(request))


@router.post("/auth/forgot-password", response_model=ChallengeResponse)
def forgot_password(body: ForgotPasswordRequest, request: Request, db_service: AccountService = Depends(service)) -> ChallengeResponse:
    return db_service.forgot_password(body.country_code, body.phone, client_ip(request))


@router.get("/auth/otp-status/{challenge_id}")
def otp_status(challenge_id: UUID, db_service: AccountService = Depends(service)) -> dict:
    return db_service.otp_status(challenge_id)


@router.post("/auth/reset-password", status_code=204)
def reset_password(body: ResetPasswordRequest, db_service: AccountService = Depends(service)) -> Response:
    db_service.reset_password(body.reset_token, body.new_password)
    return Response(status_code=204)


@router.post("/auth/refresh", response_model=TokenResponse)
def refresh(body: RefreshRequest, request: Request, db_service: AccountService = Depends(service)) -> TokenResponse:
    return db_service.refresh(body.refresh_token, device_from(request, ""), client_ip(request))


@router.delete("/auth/logout", status_code=204)
def logout(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> Response:
    db_service.logout(current.session_id)
    return Response(status_code=204)


@router.post("/auth/biometric/enable", response_model=BiometricEnableResponse)
def enable_biometric(request: Request, current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> BiometricEnableResponse:
    raw, session_id = db_service.enable_biometric(current.user, device_from(request, ""), client_ip(request), request.headers.get("user-agent", ""))
    return BiometricEnableResponse(refresh_token=raw, session_id=session_id)


@router.post("/auth/biometric/disable", status_code=204)
def disable_biometric(
    body: BiometricDisableRequest,
    current: Current = Depends(get_current),
    db_service: AccountService = Depends(service),
) -> Response:
    db_service.disable_biometric(current.user, body.session_id)
    return Response(status_code=204)


@router.post("/auth/biometric/login", response_model=TokenResponse)
def biometric_login(body: RefreshRequest, request: Request, db_service: AccountService = Depends(service)) -> TokenResponse:
    return db_service.biometric_login(body.refresh_token, device_from(request, ""), client_ip(request), request.headers.get("user-agent", ""))


@router.get("/users/me", response_model=UserPublic)
def me(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> UserPublic:
    return db_service.as_public(current.user)


@router.post("/users/me/privacy", response_model=UserPublic)
def accept_privacy(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> UserPublic:
    return db_service.accept_privacy(current.user)


@router.delete("/users/me", status_code=204)
def delete_me(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> Response:
    db_service.delete_account(current.user)
    return Response(status_code=204)


@router.post("/users/me/privacy/decline")
def decline_privacy(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> dict:
    db_service.decline_privacy(current.user)
    return {"status": "declined"}


@router.patch("/users/me", response_model=UserPublic)
def update_me(body: ProfileUpdate, current: Current = Depends(require("profile.update")), db_service: AccountService = Depends(service)) -> UserPublic:
    return db_service.update_profile(current.user, body.full_name, body.country_code, body.phone)


@router.post("/users/me/password", status_code=204)
def change_password(body: PasswordChange, current: Current = Depends(require("profile.update")), db_service: AccountService = Depends(service)) -> Response:
    db_service.change_password(current.user, body.current_password, body.new_password)
    return Response(status_code=204)


@router.get("/users/stats", response_model=UserStats)
def stats(current: Current = Depends(require("users.read")), db_service: AccountService = Depends(service)) -> UserStats:
    return db_service.stats()


@router.get("/admin/session", response_model=UserPublic)
def admin_session(current: Current = Depends(require_admin), db_service: AccountService = Depends(service)) -> UserPublic:
    """Control-panel probe. Ordinary users receive 403."""
    return db_service.as_public(current.user)


@router.get("/users", response_model=UserList)
def users(
    q: str = "",
    status: str = Query(default="all"),
    verified: str = Query(default="all"),
    sort: str = Query(default="newest"),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=100, ge=1, le=100),
    current: Current = Depends(require("users.read")),
    db_service: AccountService = Depends(service),
) -> UserList:
    order = sort if sort in {"newest", "oldest"} else "newest"
    items, total = db_service.list_users(q, status, page=page, page_size=page_size, verified=verified, sort=order)
    return UserList(items=items, total=total, page=page, page_size=page_size)


@router.post("/users", response_model=UserPublic, status_code=201)
def create_user(
    body: AdminUserCreate,
    current: Current = Depends(require("users.update")),
    db_service: AccountService = Depends(service),
) -> UserPublic:
    """Admin-created account. Always role=user. Password is hashed with Argon2id and never returned."""
    return db_service.create_user_admin(
        current.user,
        body.full_name,
        str(body.email),
        body.country_code,
        body.phone,
        body.password,
    )


@router.get("/users/{user_id}", response_model=UserPublic)
def get_user(
    user_id: UUID,
    current: Current = Depends(require("users.read")),
    db_service: AccountService = Depends(service),
) -> UserPublic:
    return db_service.get_user(user_id)


@router.patch("/users/{user_id}", response_model=UserPublic)
def update_user(
    user_id: UUID,
    body: UserUpdate,
    current: Current = Depends(require("users.update")),
    db_service: AccountService = Depends(service),
) -> UserPublic:
    """Disable, ban, soft-delete, or update identity. Never full erasure. Use POST /users/{id}/erase to erase."""
    return db_service.update_user(
        current.user,
        user_id,
        body.role,
        body.is_active,
        body.is_banned,
        body.deleted,
        full_name=body.full_name,
        email=str(body.email) if body.email is not None else None,
        country_code=body.country_code,
        phone=body.phone,
        is_verified=body.is_verified,
    )


@router.post("/users/{user_id}/reset-password", status_code=204)
def admin_reset_password(
    user_id: UUID,
    body: AdminPasswordReset,
    current: Current = Depends(require("users.update")),
    db_service: AccountService = Depends(service),
) -> Response:
    db_service.admin_reset_password(current.user, user_id, body.new_password)
    return Response(status_code=204)


@router.post("/users/{user_id}/erase", status_code=204)
def erase_user(
    user_id: UUID,
    current: Current = Depends(require("users.erase")),
    db_service: AccountService = Depends(service),
) -> Response:
    """Admin full local erasure. Same guarantees as DELETE /users/me."""
    db_service.erase_account_admin(current.user, user_id)
    return Response(status_code=204)


@router.get("/activity", response_model=ActivityList)
def activity(current: Current = Depends(require("activity.read")), db_service: AccountService = Depends(service)) -> ActivityList:
    return ActivityList(items=db_service.activity_for(current.user))


@router.get("/sessions", response_model=SessionList)
def sessions(current: Current = Depends(get_current), db_service: AccountService = Depends(service)) -> SessionList:
    return SessionList(items=db_service.sessions_for(current.user, current.session_id))


@router.delete("/sessions/{session_id}", status_code=204)
def revoke_session(session_id: UUID, current: Current = Depends(require("sessions.manage")), db_service: AccountService = Depends(service)) -> Response:
    db_service.revoke_session(current.user, session_id)
    return Response(status_code=204)


@router.delete("/sessions", status_code=204)
def revoke_sessions(current: Current = Depends(require("sessions.manage")), db_service: AccountService = Depends(service)) -> Response:
    db_service.revoke_all(current.user.id)
    return Response(status_code=204)
