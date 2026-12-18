from datetime import datetime, timedelta, timezone
from typing import Optional
from uuid import UUID

from sqlalchemy import delete, func, or_, select
from sqlalchemy.orm import Session, object_session

from app.core.config import settings
from app.core.errors import AppError
from app.core.logging import log_security_event
from app.core.security import (
    access_token,
    generate_otp,
    hash_otp,
    hash_password,
    hash_token,
    mask_phone,
    new_token,
    normalize_phone,
    otp_matches,
    validate_password,
    verify_password,
)
from app.models import AuditLog, LoginActivity, OtpSecurityEvent, OtpVerification, PasswordLoginFailure, PasswordReset, Permission, PrivacyAcceptance, PrivacyPolicy, Role, RolePermission, SystemSetting, User, UserRole, UserSession
from app.schemas.common import (
    ActivityPublic,
    ChallengeResponse,
    SessionPublic,
    TokenResponse,
    UserPublic,
    UserStats,
)
from app.services.otp_provider import MockOtpSender, OtpSender
from app.services.policy import active_version, has_consent

USER_PERMISSIONS = ["dashboard.view", "profile.read", "profile.update", "activity.read", "sessions.manage"]
ADMIN_PERMISSIONS = USER_PERMISSIONS + ["activity.read_all", "users.read", "users.update", "users.erase"]


def now() -> datetime:
    return datetime.now(timezone.utc)


def _utc(value: datetime) -> datetime:
    if value.tzinfo is None or value.tzinfo.utcoffset(value) is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def _whole_seconds(delta: timedelta) -> int:
    remaining = delta.total_seconds()
    if remaining <= 0:
        return 0
    return int(remaining + 0.999)


def role_name(user: User) -> str:
    names = {role.name for role in user.roles}
    if "admin" in names:
        return "admin"
    session = object_session(user)
    if session is not None and getattr(user, "id", None) is not None:
        linked = session.scalar(
            select(Role.name)
            .join(UserRole, UserRole.role_id == Role.id)
            .where(UserRole.user_id == user.id, Role.name == "admin")
            .limit(1)
        )
        if linked == "admin":
            return "admin"
    return "user"


def has_permission(user: User, code: str) -> bool:
    if any(permission.code == code for role in user.roles for permission in role.permissions):
        return True
    session = object_session(user)
    if session is None or getattr(user, "id", None) is None:
        return False
    found = session.scalar(
        select(Permission.id)
        .join(RolePermission, RolePermission.permission_id == Permission.id)
        .join(Role, Role.id == RolePermission.role_id)
        .join(UserRole, UserRole.role_id == Role.id)
        .where(UserRole.user_id == user.id, Permission.code == code)
        .limit(1)
    )
    return found is not None


def to_public(user: User, privacy_accepted: bool) -> UserPublic:
    return UserPublic(
        id=user.id,
        full_name=user.full_name,
        email=user.email,
        country_code=user.country_code,
        phone_national=user.phone_national,
        phone_e164=user.phone_e164,
        role=role_name(user),
        is_active=user.is_active,
        is_banned=user.is_banned,
        is_verified=user.is_verified,
        privacy_accepted=privacy_accepted,
        created_at=user.created_at,
        last_login_at=user.last_login_at,
    )


class AccountService:
    def __init__(self, db: Session, sender: OtpSender) -> None:
        self.db = db
        self.sender = sender

    def register(self, full_name: str, email: str, country_code: str, phone: str, password: str, ip_address: str = "") -> ChallengeResponse:
        validate_password(password)
        dial, national, e164 = normalize_phone(country_code, phone)
        normalized = email.strip().lower()
        if self._active_user(email=normalized):
            raise AppError("EMAIL_IN_USE", "An account with this email already exists", 409)
        if self._active_user(phone=e164):
            raise AppError("PHONE_IN_USE", "An account with this phone number already exists", 409)
        return self._issue_otp(
            phone=e164,
            purpose="signup",
            ip_address=ip_address,
            pending={
                "full_name": full_name.strip(),
                "email": normalized,
                "country_code": dial,
                "phone_national": national,
                "phone_e164": e164,
                "password_hash": hash_password(password),
            },
        )

    def login(self, email: str, password: str, device_name: str, ip_address: str, user_agent: str) -> ChallengeResponse:
        normalized = email.strip().lower()
        user = self._lock_account(normalized)
        if user is not None:
            self._reject_if_password_locked(user, normalized, device_name, ip_address, user_agent)
            self._release_expired_password_lock(user)
            if verify_password(password, user.password_hash):
                self._clear_password_failures(user)
                self._ensure_can_sign_in(user, device_name, ip_address, user_agent)
                return self._issue_otp(phone=user.phone_e164, purpose="login", user_id=user.id, ip_address=ip_address)
            if self._note_password_failure(user):
                self._activity(email=normalized, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="ACCOUNT_LOCKED")
                self.db.commit()
                raise self._password_lock_error(user)
        self._activity(email=normalized, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="INVALID_CREDENTIALS")
        self.db.commit()
        raise AppError("INVALID_CREDENTIALS", "Email or password is incorrect", 401)

    def admin_panel_login(self, email: str, country_code: str, phone: str, device_name: str, ip_address: str, user_agent: str) -> ChallengeResponse:
        """Email plus the account WhatsApp number. Password is not accepted here."""
        normalized = email.strip().lower()
        _, _, e164 = normalize_phone(country_code, phone)
        user = self._lock_account(normalized)
        if user is not None:
            self._reject_if_password_locked(user, normalized, device_name, ip_address, user_agent)
            self._release_expired_password_lock(user)
        if user is None or user.phone_e164 != e164 or role_name(user) != "admin":
            self._activity(email=normalized, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="INVALID_CREDENTIALS")
            self.db.commit()
            raise AppError("INVALID_CREDENTIALS", "Email or phone is incorrect", 401)
        self._ensure_can_sign_in(user, device_name, ip_address, user_agent)
        return self._issue_otp(phone=user.phone_e164, purpose="login", user_id=user.id, ip_address=ip_address)

    def forgot_password(self, country_code: str, phone: str, ip_address: str = "") -> ChallengeResponse:
        _, _, e164 = normalize_phone(country_code, phone)
        user = self._active_user(phone=e164)
        if user is None:
            raise AppError("PHONE_NOT_FOUND", "No account uses this WhatsApp number", 404)
        if user.is_banned:
            raise AppError("ACCOUNT_BANNED", "This account is banned", 403)
        return self._issue_otp(phone=e164, purpose="reset", user_id=user.id, ip_address=ip_address)

    def resend(self, challenge_id: UUID, ip_address: str = "") -> ChallengeResponse:
        otp = self.db.scalar(select(OtpVerification).where(OtpVerification.id == challenge_id).with_for_update())
        if otp is None:
            raise AppError("OTP_EXPIRED", "This code has expired", 400)
        self._reject_if_locked(otp.phone_e164, otp.purpose)
        if otp.status in {"verified", "superseded"}:
            raise AppError("OTP_EXPIRED", "This code has expired", 400)
        self._reject_ip(ip_address)
        self._reject_cooldown(otp)
        self._reject_resend_limit(otp.phone_e164, otp.purpose)
        return self._replace_code(otp, "resent", "OTP_RESENT", ip_address)

    def verify(self, challenge_id: UUID, code: str, device_name: str, ip_address: str, user_agent: str) -> TokenResponse:
        otp = self.db.scalar(select(OtpVerification).where(OtpVerification.id == challenge_id).with_for_update())
        if otp is None:
            raise AppError("INVALID_OTP", "That code is not correct", 400)
        self._reject_if_locked(otp.phone_e164, otp.purpose)
        if otp.consumed_at is not None or otp.status in {"verified", "superseded", "locked"}:
            raise AppError("INVALID_OTP", "That code is not correct", 400)
        if otp.expires_at <= now():
            otp.status = "expired"
            self._record(otp.phone_e164, otp.purpose, "expired", ip_address, otp.user_id, challenge_id=otp.id)
            self.db.commit()
            raise AppError("OTP_EXPIRED", "This code has expired", 400, self._timer_extra(otp))
        if not otp_matches(code.strip(), otp.code_hash):
            otp.attempts += 1
            if otp.attempts >= otp.max_attempts:
                self._lock(otp, ip_address)
                raise self._locked_error(otp)
            self._record(otp.phone_e164, otp.purpose, "failed", ip_address, otp.user_id, challenge_id=otp.id)
            self.db.commit()
            left = otp.max_attempts - otp.attempts
            raise AppError("INVALID_OTP", "That code is not correct", 400, {**self._timer_extra(otp), "attempts_left": left, "remaining_attempts": left})
        otp.consumed_at = now()
        otp.verified_at = otp.consumed_at
        otp.status = "verified"
        self._record(otp.phone_e164, otp.purpose, "verified", ip_address, otp.user_id, challenge_id=otp.id)
        if otp.purpose == "reset":
            user = self.db.get(User, otp.user_id)
            if user is None:
                raise AppError("PHONE_NOT_FOUND", "No account uses this WhatsApp number", 404)
            raw = new_token()
            self.db.add(
                PasswordReset(
                    user_id=user.id,
                    otp_id=otp.id,
                    token_hash=hash_token(raw),
                    expires_at=now() + timedelta(minutes=30),
                )
            )
            self.db.commit()
            return TokenResponse(reset_token=raw)
        user = self._user_from_otp(otp)
        user.last_login_at = now()
        user.is_verified = True
        token = self._open_session(user, device_name, ip_address, user_agent)
        self._activity(email=user.email, user=user, success=True, device_name=device_name, ip_address=ip_address, user_agent=user_agent)
        if role_name(user) == "admin":
            self._audit(user.id, "admin.login", "user", str(user.id), {"source": "otp", "result": "ok"})
        self.db.commit()
        return token

    def reset_password(self, reset_token: str, new_password: str) -> None:
        validate_password(new_password)
        token = reset_token.strip()
        row = self.db.scalar(select(PasswordReset).where(PasswordReset.token_hash == hash_token(token)))
        if row is not None and row.completed_at is not None:
            raise AppError("RESET_ALREADY_USED", "This password was already updated. Sign in with the new password.", 400)
        if row is None or _utc(row.expires_at) < now():
            raise AppError("OTP_EXPIRED", "This reset link has expired", 400)
        user = self.db.get(User, row.user_id)
        if user is None or user.deleted_at is not None:
            raise AppError("PHONE_NOT_FOUND", "No account uses this WhatsApp number", 404)
        user.password_hash = hash_password(new_password)
        user.updated_at = now()
        row.completed_at = now()
        self._revoke_all(user.id)
        self.db.commit()

    def refresh(self, refresh_token: str, device_name: str, ip_address: str) -> TokenResponse:
        session = self.db.scalar(select(UserSession).where(UserSession.refresh_token_hash == hash_token(refresh_token)))
        if session is None or session.revoked_at is not None or session.expires_at < now():
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        if session.session_kind == "biometric":
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        idle = int(settings.session_idle_minutes or 0)
        if idle > 0 and session.last_used_at is not None and session.last_used_at + timedelta(minutes=idle) < now():
            session.revoked_at = now()
            self.db.commit()
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        user = self.db.get(User, session.user_id)
        if (
            user is None
            or user.deleted_at is not None
            or user.erasure_started_at is not None
            or user.anonymized_at is not None
            or user.is_banned
            or not user.is_active
        ):
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        raw = new_token()
        session.refresh_token_hash = hash_token(raw)
        session.last_used_at = now()
        session.expires_at = now() + timedelta(days=settings.refresh_token_days)
        if device_name:
            session.device_name = device_name[:160]
        if ip_address:
            session.ip_address = ip_address[:64]
        self.db.commit()
        return self._tokens(user, session, raw)

    def logout(self, session_id: UUID) -> None:
        session = self.db.get(UserSession, session_id)
        if session and session.revoked_at is None:
            session.revoked_at = now()
            self.db.commit()

    def enable_biometric(self, user: User, device_name: str, ip_address: str, user_agent: str) -> tuple[str, UUID]:
        """Issue a device-bound refresh token. The caller stores it in the OS biometric vault."""
        self._reject_if_password_locked(user, user.email, device_name, ip_address, user_agent)
        self._ensure_can_sign_in(user, device_name, ip_address, user_agent)
        raw = new_token()
        session = UserSession(
            user_id=user.id,
            refresh_token_hash=hash_token(raw),
            device_name=(device_name or "Biometric login")[:160],
            ip_address=(ip_address or "")[:64],
            user_agent=(user_agent or "")[:255],
            session_kind="biometric",
            last_used_at=now(),
            expires_at=now() + timedelta(days=settings.refresh_token_days),
        )
        self.db.add(session)
        self.db.commit()
        return raw, session.id

    def disable_biometric(self, user: User, session_id: UUID) -> None:
        """Revoke one biometric session. Interactive sessions are left alone."""
        session = self.db.get(UserSession, session_id)
        if session is None or session.user_id != user.id or session.session_kind != "biometric":
            return
        if session.revoked_at is None:
            session.revoked_at = now()
            self.db.commit()

    def biometric_login(self, refresh_token: str, device_name: str, ip_address: str, user_agent: str) -> TokenResponse:
        """Validate the biometric session, then open a normal interactive session.

        The biometric refresh token is not rotated and is not returned.
        """
        session = self.db.scalar(select(UserSession).where(UserSession.refresh_token_hash == hash_token(refresh_token)))
        if session is None or session.session_kind != "biometric" or session.revoked_at is not None or session.expires_at < now():
            raise AppError("SESSION_EXPIRED", "Your session has expired. Please sign in again.", 401)
        idle = int(settings.session_idle_minutes or 0)
        if idle > 0 and session.last_used_at is not None and session.last_used_at + timedelta(minutes=idle) < now():
            session.revoked_at = now()
            self.db.commit()
            raise AppError("SESSION_EXPIRED", "Your session has expired. Please sign in again.", 401)
        user = self.db.get(User, session.user_id)
        if user is None or user.deleted_at is not None or user.erasure_started_at is not None or user.anonymized_at is not None:
            raise AppError("SESSION_EXPIRED", "Your session has expired. Please sign in again.", 401)
        self._reject_if_password_locked(user, user.email, device_name, ip_address, user_agent)
        self._ensure_can_sign_in(user, device_name, ip_address, user_agent)
        session.last_used_at = now()
        opened = self._open_session(user, device_name, ip_address, user_agent)
        self._activity(
            email=user.email,
            user=user,
            success=True,
            device_name=device_name,
            ip_address=ip_address,
            user_agent=user_agent,
            reason="BIOMETRIC_LOGIN",
        )
        self.db.commit()
        return opened

    def update_profile(self, user: User, full_name: str, country_code: str, phone: str) -> UserPublic:
        dial, national, e164 = normalize_phone(country_code, phone)
        existing = self._active_user(phone=e164)
        if existing and existing.id != user.id:
            raise AppError("PHONE_IN_USE", "An account with this phone number already exists", 409)
        user.full_name = full_name.strip()
        user.country_code = dial
        user.phone_national = national
        user.phone_e164 = e164
        user.updated_at = now()
        self.db.commit()
        self.db.refresh(user)
        return self.as_public(user)

    def change_password(self, user: User, current_password: str, new_password: str) -> None:
        validate_password(new_password)
        if not verify_password(current_password, user.password_hash):
            raise AppError("INVALID_CREDENTIALS", "Email or password is incorrect", 401)
        user.password_hash = hash_password(new_password)
        user.updated_at = now()
        self._revoke_biometric(user.id)
        self.db.commit()

    def stats(self) -> UserStats:
        def count(*filters: object) -> int:
            stmt = select(func.count()).select_from(User).where(User.deleted_at.is_(None), *filters)
            return int(self.db.scalar(stmt) or 0)

        week_ago = now() - timedelta(days=7)
        return UserStats(
            total=count(),
            active=count(User.is_active.is_(True), User.is_banned.is_(False)),
            banned=count(User.is_banned.is_(True)),
            inactive=count(User.is_active.is_(False), User.is_banned.is_(False)),
            verified=count(User.is_verified.is_(True)),
            unverified=count(User.is_verified.is_(False)),
            new_7d=count(User.created_at >= week_ago),
        )

    def list_users(
        self,
        query: str,
        status: str,
        page: int = 1,
        page_size: int = 100,
        verified: str = "all",
        sort: str = "newest",
    ) -> tuple[list[UserPublic], int]:
        filters: list[object] = [User.deleted_at.is_(None)]
        if status == "active":
            filters.extend([User.is_active.is_(True), User.is_banned.is_(False)])
        elif status == "banned":
            filters.append(User.is_banned.is_(True))
        elif status == "inactive":
            filters.extend([User.is_active.is_(False), User.is_banned.is_(False)])
        if verified == "verified":
            filters.append(User.is_verified.is_(True))
        elif verified == "unverified":
            filters.append(User.is_verified.is_(False))
        if query.strip():
            like = f"%{query.strip().lower()}%"
            filters.append(
                or_(
                    func.lower(User.full_name).like(like),
                    func.lower(User.email).like(like),
                    User.phone_e164.like(f"%{query.strip()}%"),
                    User.phone_national.like(f"%{query.strip()}%"),
                )
            )
        total = int(self.db.scalar(select(func.count()).select_from(User).where(*filters)) or 0)
        page = max(1, page)
        page_size = min(100, max(1, page_size))
        order = User.created_at.asc() if sort == "oldest" else User.created_at.desc()
        stmt = (
            select(User)
            .where(*filters)
            .order_by(order)
            .offset((page - 1) * page_size)
            .limit(page_size)
        )
        return [self.as_public(user) for user in self.db.scalars(stmt)], total

    def get_user(self, user_id: UUID) -> UserPublic:
        user = self.db.get(User, user_id)
        if user is None or user.deleted_at is not None or user.erasure_started_at is not None:
            raise AppError("UNKNOWN", "Account was not found", 404)
        return self.as_public(user)

    def create_user_admin(
        self,
        actor: User,
        full_name: str,
        email: str,
        country_code: str,
        phone: str,
        password: str,
    ) -> UserPublic:
        """Create a verified user. Role is always `user` — never taken from the request."""
        if not has_permission(actor, "users.update"):
            raise AppError("FORBIDDEN", "You do not have access to this action", 403)
        validate_password(password)
        dial, national, e164 = normalize_phone(country_code, phone)
        normalized = email.strip().lower()
        if self._active_user(email=normalized):
            raise AppError("EMAIL_IN_USE", "An account with this email already exists", 409)
        if self._active_user(phone=e164):
            raise AppError("PHONE_IN_USE", "An account with this phone number already exists", 409)
        user = User(
            full_name=full_name.strip(),
            email=normalized,
            country_code=dial,
            phone_national=national,
            phone_e164=e164,
            password_hash=hash_password(password),
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        self.db.add(user)
        self.db.flush()
        self._set_role(user, "user")
        self._audit(actor.id, "user.create", "user", str(user.id), {"source": "admin_create", "result": "ok"})
        self.db.commit()
        self.db.refresh(user)
        return self.as_public(user)

    def admin_reset_password(self, actor: User, user_id: UUID, new_password: str) -> None:
        if not has_permission(actor, "users.update"):
            raise AppError("FORBIDDEN", "You do not have access to this action", 403)
        validate_password(new_password)
        user = self.db.get(User, user_id)
        if user is None or user.deleted_at is not None or user.erasure_started_at is not None:
            raise AppError("UNKNOWN", "Account was not found", 404)
        if actor.id == user.id:
            raise AppError("FORBIDDEN", "Use your profile to change your own password", 403)
        if role_name(user) == "admin":
            raise AppError("FORBIDDEN", "Administrator passwords cannot be reset by another admin", 403)
        user.password_hash = hash_password(new_password)
        user.updated_at = now()
        self._revoke_all(user.id)
        self._audit(actor.id, "user.password_reset", "user", str(user.id), {"source": "admin_reset", "result": "ok"})
        self.db.commit()

    def update_user(
        self,
        actor: User,
        user_id: UUID,
        role: Optional[str],
        is_active: Optional[bool],
        is_banned: Optional[bool],
        deleted: bool,
        full_name: Optional[str] = None,
        email: Optional[str] = None,
        country_code: Optional[str] = None,
        phone: Optional[str] = None,
        is_verified: Optional[bool] = None,
    ) -> UserPublic:
        """Admin disable/ban/soft-delete only. Never runs account erasure.

        - is_active=false: disable login, revoke sessions, keep all data
        - is_banned=true: ban + disable, revoke sessions, keep all data
        - deleted=true: soft delete (deleted_at + disable + revoke). Does NOT erase
          Gmail, OTP, scans, or identity fields. Use erase_account_admin for erasure.
        """
        user = self.db.get(User, user_id)
        if user is None or user.deleted_at is not None or user.erasure_started_at is not None:
            raise AppError("UNKNOWN", "Account was not found", 404)
        access_change = bool(role or is_active is not None or is_banned is not None or deleted)
        identity_change = any(value is not None for value in (full_name, email, country_code, phone, is_verified))
        if actor.id == user.id and access_change:
            raise AppError("FORBIDDEN", "You cannot change your own access", 403)
        if actor.id == user.id and identity_change:
            raise AppError("FORBIDDEN", "Update your own profile from Settings", 403)

        removing_admin_access = role_name(user) == "admin" and (
            deleted
            or (role == "user")
            or (is_banned is True)
            or (is_active is False)
        )
        if removing_admin_access and self._active_admin_count() <= 1:
            raise AppError("FORBIDDEN", "The last active administrator cannot be removed", 403)

        action = "user.update"
        changed: list[str] = []
        if deleted:
            # Soft disable only — not full erasure.
            user.deleted_at = now()
            user.is_active = False
            self._revoke_all(user.id)
            action = "user.soft_delete"
            changed.append("deleted")
        else:
            if role in {"user", "admin"} and role != role_name(user):
                self._set_role(user, role)
                changed.append("role")
            if is_banned is not None:
                user.is_banned = is_banned
                changed.append("is_banned")
                if is_banned:
                    user.is_active = False
                    self._revoke_all(user.id)
                elif not user.is_active:
                    user.is_active = True
            if is_active is not None and not user.is_banned:
                user.is_active = is_active
                changed.append("is_active")
                if not is_active:
                    self._revoke_all(user.id)
            if full_name is not None:
                user.full_name = full_name.strip()
                changed.append("full_name")
            if email is not None:
                normalized = str(email).strip().lower()
                existing = self._active_user(email=normalized)
                if existing and existing.id != user.id:
                    raise AppError("EMAIL_IN_USE", "An account with this email already exists", 409)
                user.email = normalized
                changed.append("email")
            if country_code is not None or phone is not None:
                dial, national, e164 = normalize_phone(country_code or user.country_code, phone or user.phone_national)
                existing_phone = self._active_user(phone=e164)
                if existing_phone and existing_phone.id != user.id:
                    raise AppError("PHONE_IN_USE", "An account with this phone number already exists", 409)
                user.country_code = dial
                user.phone_national = national
                user.phone_e164 = e164
                changed.append("phone")
            if is_verified is not None:
                user.is_verified = is_verified
                changed.append("is_verified")
                action = "user.verification" if not changed[:-1] else action
        user.updated_at = now()
        metadata = {"source": "admin_update", "result": "ok"}
        if changed:
            metadata["fields"] = ",".join(changed)
        if is_verified is not None:
            metadata["verified"] = is_verified
        self._audit(actor.id, action, "user", str(user.id), metadata)
        self.db.commit()
        self.db.refresh(user)
        return self.as_public(user)

    def activity_for(self, actor: User) -> list[ActivityPublic]:
        stmt = select(LoginActivity, User.full_name).join(User, User.id == LoginActivity.user_id, isouter=True).order_by(LoginActivity.created_at.desc()).limit(50)
        if not has_permission(actor, "activity.read_all"):
            stmt = stmt.where(LoginActivity.user_id == actor.id)
        rows = self.db.execute(stmt).all()
        return [
            ActivityPublic(
                id=activity.id,
                user_name=name,
                email=activity.email,
                success=activity.success,
                device_name=activity.device_name,
                ip_address=activity.ip_address,
                failure_reason=activity.failure_reason,
                created_at=activity.created_at,
            )
            for activity, name in rows
        ]

    def sessions_for(self, user: User, current_session: UUID) -> list[SessionPublic]:
        rows = self.db.scalars(select(UserSession).where(UserSession.user_id == user.id, UserSession.revoked_at.is_(None)).order_by(UserSession.last_used_at.desc()))
        return [
            SessionPublic(
                id=session.id,
                device_name=session.device_name,
                ip_address=session.ip_address,
                created_at=session.created_at,
                last_used_at=session.last_used_at,
                current=session.id == current_session,
            )
            for session in rows
        ]

    def revoke_session(self, user: User, session_id: UUID) -> None:
        session = self.db.get(UserSession, session_id)
        if session is None or session.user_id != user.id:
            raise AppError("UNKNOWN", "Session was not found", 404)
        session.revoked_at = now()
        self.db.commit()

    def revoke_all(self, user_id: UUID) -> None:
        self._revoke_all(user_id)
        self.db.commit()

    def as_public(self, user: User) -> UserPublic:
        try:
            return to_public(user, self.accepted_policy(user))
        except Exception:
            return to_public(user, False)

    def accepted_policy(self, user: User) -> bool:
        return has_consent(self.db, user_id=user.id)

    def accept_privacy(self, user: User) -> UserPublic:
        version = active_version(self.db)
        if not self.accepted_policy(user):
            self.db.add(PrivacyAcceptance(user_id=user.id, policy_version=version, accepted=True, accepted_at=now(), consent_source="account"))
            self._audit(user.id, "privacy.accept", "policy", version, {})
            self.db.commit()
        return self.as_public(user)

    def delete_account(self, user: User) -> None:
        """Self-service full local erasure (not a soft disable)."""
        from app.services.erasure import erase_account

        erase_account(self.db, target_user_id=user.id, actor_user_id=user.id, source="self")

    def erase_account_admin(self, actor: User, user_id: UUID) -> dict:
        """Admin full erasure. Same guarantees as self-delete. Not soft-delete."""
        if not has_permission(actor, "users.erase"):
            raise AppError("FORBIDDEN", "You cannot erase accounts", 403)
        target = self.db.get(User, user_id)
        if target is None:
            raise AppError("UNKNOWN", "Account was not found", 404)
        if actor.id == target.id:
            raise AppError("FORBIDDEN", "You cannot erase your own account through admin erase", 403)
        if role_name(target) == "admin":
            # With only user/admin roles, peers cannot erase another admin.
            raise AppError("FORBIDDEN", "Admin accounts cannot be erased by another admin", 403)
        if target.erasure_started_at is not None and target.anonymized_at is not None:
            raise AppError("ALREADY_ERASED", "Account was already erased", 409)
        from app.services.erasure import erase_account

        return erase_account(self.db, target_user_id=target.id, actor_user_id=actor.id, source="admin")

    def decline_privacy(self, user: User) -> None:
        if self.accepted_policy(user):
            raise AppError("FORBIDDEN", "Privacy was already accepted", 403)
        user.deleted_at = now()
        user.is_active = False
        self._revoke_all(user.id)
        self._audit(user.id, "privacy.decline", "user", str(user.id), {})
        self.db.commit()

    def otp_status(self, challenge_id: UUID) -> dict:
        otp = self.db.get(OtpVerification, challenge_id)
        if otp is None:
            raise AppError("OTP_EXPIRED", "This code has expired", 400)
        locked = self._active_lock(otp.phone_e164, otp.purpose)
        extra = self._timer_extra(otp, locked)
        return {
            "challenge_id": str(otp.id),
            "masked_phone": mask_phone(otp.phone_e164),
            "purpose": otp.purpose,
            "status": "locked" if locked is not None else otp.status,
            **extra,
        }

    def _issue_otp(self, phone: str, purpose: str, user_id: Optional[UUID] = None, pending: Optional[dict] = None, ip_address: str = "") -> ChallengeResponse:
        self._reject_if_locked(phone, purpose)
        self._reject_ip(ip_address)
        latest = self.db.scalar(
            select(OtpVerification)
            .where(OtpVerification.phone_e164 == phone, OtpVerification.purpose == purpose)
            .order_by(OtpVerification.sent_at.desc())
            .limit(1)
            .with_for_update()
        )
        if latest is not None:
            self._reject_cooldown(latest)
        current = self.db.scalars(
            select(OtpVerification)
            .where(OtpVerification.phone_e164 == phone, OtpVerification.purpose == purpose, OtpVerification.consumed_at.is_(None))
            .with_for_update()
        ).all()
        if current:
            self._reject_resend_limit(phone, purpose)
        code = generate_otp()
        moment = now()
        for existing in current:
            existing.status = "superseded"
            existing.consumed_at = moment
        otp = OtpVerification(
            user_id=user_id,
            phone_e164=phone,
            purpose=purpose,
            code_hash=hash_otp(code),
            attempts=0,
            max_attempts=settings.otp_max_attempts,
            pending_payload=pending,
            sent_at=moment,
            expires_at=moment + timedelta(seconds=settings.otp_ttl_seconds),
            status="active",
        )
        self.db.add(otp)
        self.db.flush()
        kind = "resent" if current else "issued"
        response_code = "OTP_RESENT" if current else "OTP_SENT"
        self._send_or_rollback(otp, code, kind, ip_address)
        return self._challenge(otp, code, response_code)

    def _replace_code(self, otp: OtpVerification, kind: str, response_code: str, ip_address: str) -> ChallengeResponse:
        code = generate_otp()
        moment = now()
        otp.code_hash = hash_otp(code)
        otp.attempts = 0
        otp.max_attempts = settings.otp_max_attempts
        otp.sent_at = moment
        otp.expires_at = moment + timedelta(seconds=settings.otp_ttl_seconds)
        otp.status = "active"
        otp.consumed_at = None
        otp.blocked_until = None
        self._send_or_rollback(otp, code, kind, ip_address)
        return self._challenge(otp, code, response_code)

    def _send_or_rollback(self, otp: OtpVerification, code: str, kind: str, ip_address: str) -> None:
        try:
            self._dispatch(otp.phone_e164, code)
        except Exception:
            phone = otp.phone_e164
            purpose = otp.purpose
            user_id = otp.user_id
            self.db.rollback()
            try:
                self._record(phone, purpose, "delivery_failed", ip_address, user_id, challenge_id=None)
                self.db.commit()
            except Exception:
                self.db.rollback()
            # 4xx so Cloudflare does not replace the JSON body with its own 502 page.
            raise AppError("WHATSAPP_DELIVERY_FAILED", "The code could not be sent. Try again.", 424)
        self._record(otp.phone_e164, otp.purpose, kind, ip_address, otp.user_id, challenge_id=otp.id)
        self.db.commit()

    def _dispatch(self, phone: str, code: str) -> None:
        self.sender.send(phone, code)

    def _challenge(self, otp: OtpVerification, code: str, response_code: str = "OTP_SENT") -> ChallengeResponse:
        expose = settings.debug and settings.expose_dev_otp and settings.otp_provider == "mock"
        extra = self._timer_extra(otp)
        return ChallengeResponse(
            challenge_id=otp.id,
            masked_phone=mask_phone(otp.phone_e164),
            purpose=otp.purpose,
            expires_in=extra["otp_expires_in_seconds"],
            resend_in=extra["remaining_resend_cooldown_seconds"],
            attempts_left=extra["remaining_attempts"],
            dev_code=code if expose else None,
            code=response_code,
            remaining_attempts=extra["remaining_attempts"],
            remaining_resends=extra["remaining_resends"],
            otp_expires_in_seconds=extra["otp_expires_in_seconds"],
            remaining_resend_cooldown_seconds=extra["remaining_resend_cooldown_seconds"],
            remaining_lockout_seconds=extra["remaining_lockout_seconds"],
        )

    def _user_from_otp(self, otp: OtpVerification) -> User:
        if otp.purpose == "signup":
            pending = otp.pending_payload or {}
            user = User(
                full_name=pending["full_name"],
                email=pending["email"],
                country_code=pending["country_code"],
                phone_national=pending["phone_national"],
                phone_e164=pending["phone_e164"],
                password_hash=pending["password_hash"],
                is_active=True,
                is_banned=False,
                is_verified=True,
            )
            self.db.add(user)
            self.db.flush()
            self._set_role(user, "user")
            return user
        user = self.db.get(User, otp.user_id)
        if user is None or user.deleted_at is not None:
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        self._ensure_can_sign_in(user, "", "", "")
        return user

    def _open_session(self, user: User, device_name: str, ip_address: str, user_agent: str) -> TokenResponse:
        raw = new_token()
        session = UserSession(
            user_id=user.id,
            refresh_token_hash=hash_token(raw),
            device_name=(device_name or "Unknown device")[:160],
            ip_address=(ip_address or "")[:64],
            user_agent=(user_agent or "")[:255],
            session_kind="interactive",
            last_used_at=now(),
            expires_at=now() + timedelta(days=settings.refresh_token_days),
        )
        self.db.add(session)
        self.db.flush()
        return self._tokens(user, session, raw)

    def _tokens(self, user: User, session: UserSession, refresh: str) -> TokenResponse:
        return TokenResponse(
            access_token=access_token(user.id, session.id, role_name(user)),
            refresh_token=refresh,
            expires_in=settings.access_token_minutes * 60,
            user=self.as_public(user),
        )

    def _ensure_can_sign_in(self, user: User, device_name: str, ip_address: str, user_agent: str) -> None:
        if user.is_banned:
            self._activity(email=user.email, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="ACCOUNT_BANNED")
            self.db.commit()
            raise AppError("ACCOUNT_BANNED", "This account is banned", 403)
        if not user.is_active:
            self._activity(email=user.email, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="ACCOUNT_INACTIVE")
            self.db.commit()
            raise AppError("ACCOUNT_INACTIVE", "This account is inactive", 403)

    def _activity(self, email: str, user: Optional[User], success: bool, device_name: str, ip_address: str, user_agent: str, reason: Optional[str] = None) -> None:
        self.db.add(
            LoginActivity(
                user_id=None if user is None else user.id,
                email=email,
                success=success,
                device_name=(device_name or "")[:160],
                ip_address=(ip_address or "")[:64],
                user_agent=(user_agent or "")[:255],
                failure_reason=reason,
            )
        )
        if not success:
            # Never log email/password. Reason codes and user presence only.
            log_security_event(
                "FAILED_LOGIN",
                "failed_login reason=%s" % (reason or "unknown"),
                failure_reason=reason or "unknown",
                known_account=user is not None,
            )

    def _active_user(self, email: Optional[str] = None, phone: Optional[str] = None) -> Optional[User]:
        stmt = select(User).where(
            User.deleted_at.is_(None),
            User.erasure_started_at.is_(None),
            User.anonymized_at.is_(None),
        )
        if email is not None:
            stmt = stmt.where(func.lower(User.email) == email.lower())
        if phone is not None:
            stmt = stmt.where(User.phone_e164 == phone)
        return self.db.scalar(stmt)

    def _set_role(self, user: User, name: str) -> None:
        role = self.db.scalar(select(Role).where(Role.name == name))
        if role is None:
            raise AppError("UNKNOWN", "Role was not found", 500)
        for link in self.db.scalars(select(UserRole).where(UserRole.user_id == user.id)):
            self.db.delete(link)
        self.db.flush()
        self.db.add(UserRole(user_id=user.id, role_id=role.id))
        self.db.flush()
        self.db.expire(user, ["roles"])

    def _lock_account(self, email: str) -> Optional[User]:
        return self.db.scalar(
            select(User)
            .where(
                User.deleted_at.is_(None),
                User.erasure_started_at.is_(None),
                User.anonymized_at.is_(None),
                func.lower(User.email) == email.lower(),
            )
            .with_for_update()
        )

    def _password_lock_remaining(self, user: User) -> Optional[int]:
        until = user.password_locked_until
        if until is None:
            return None
        remaining = _whole_seconds(_utc(until) - now())
        if remaining <= 0:
            return None
        return remaining

    def _reject_if_password_locked(self, user: User, email: str, device_name: str, ip_address: str, user_agent: str) -> None:
        if self._password_lock_remaining(user) is None:
            return
        self._activity(email=email, user=user, success=False, device_name=device_name, ip_address=ip_address, user_agent=user_agent, reason="ACCOUNT_LOCKED")
        self.db.commit()
        raise self._password_lock_error(user)

    def _release_expired_password_lock(self, user: User) -> None:
        if user.password_locked_until is None:
            return
        if self._password_lock_remaining(user) is not None:
            return
        self._clear_password_failures(user)

    def _clear_password_failures(self, user: User) -> None:
        self.db.execute(delete(PasswordLoginFailure).where(PasswordLoginFailure.user_id == user.id))
        user.password_locked_until = None

    def _note_password_failure(self, user: User) -> bool:
        moment = now()
        cutoff = moment - timedelta(seconds=settings.password_failure_window_seconds)
        self.db.execute(
            delete(PasswordLoginFailure).where(
                PasswordLoginFailure.user_id == user.id,
                PasswordLoginFailure.created_at < cutoff,
            )
        )
        self.db.add(PasswordLoginFailure(user_id=user.id, created_at=moment))
        self.db.flush()
        count = int(
            self.db.scalar(
                select(func.count())
                .select_from(PasswordLoginFailure)
                .where(PasswordLoginFailure.user_id == user.id, PasswordLoginFailure.created_at >= cutoff)
            )
            or 0
        )
        if count >= settings.password_max_failures:
            user.password_locked_until = moment + timedelta(seconds=settings.password_lockout_seconds)
            return True
        return False

    def _password_lock_error(self, user: User) -> AppError:
        remaining = self._password_lock_remaining(user) or 0
        minutes = max(1, (remaining + 59) // 60)
        unit = "minute" if minutes == 1 else "minutes"
        return AppError(
            "ACCOUNT_LOCKED",
            "Your account is temporarily locked due to multiple failed login attempts. "
            f"Please try again later. Time remaining: {minutes} {unit}.",
            429,
            {"remaining_lockout_seconds": remaining, "retry_after": remaining},
        )

    def _reject_if_locked(self, phone: str, purpose: str) -> None:
        otp = self._active_lock(phone, purpose)
        if otp is not None:
            raise self._locked_error(otp)

    def _active_lock(self, phone: str, purpose: str) -> Optional[OtpVerification]:
        otp = self.db.scalar(
            select(OtpVerification)
            .where(OtpVerification.phone_e164 == phone, OtpVerification.purpose == purpose, OtpVerification.blocked_until.is_not(None))
            .order_by(OtpVerification.blocked_until.desc())
        )
        if otp is not None and otp.blocked_until is not None and otp.blocked_until > now():
            return otp
        return None

    def _lock(self, otp: OtpVerification, ip_address: str) -> None:
        otp.status = "locked"
        otp.consumed_at = now()
        otp.blocked_until = now() + timedelta(seconds=settings.otp_lockout_seconds)
        self._record(otp.phone_e164, otp.purpose, "locked", ip_address, otp.user_id, challenge_id=otp.id)
        self.db.commit()

    def _locked_error(self, otp: OtpVerification) -> AppError:
        remaining = 0
        if otp.blocked_until is not None:
            remaining = _whole_seconds(otp.blocked_until - now())
        return AppError(
            "OTP_LOCKED",
            "Too many incorrect codes. Verification is paused for 15 minutes.",
            429,
            {**self._timer_extra(otp), "attempts_left": 0, "remaining_attempts": 0, "remaining_lockout_seconds": remaining, "retry_after": remaining},
        )

    def _reject_cooldown(self, otp: OtpVerification) -> None:
        wait = self._cooldown_left(otp)
        if wait > 0:
            raise AppError(
                "RESEND_COOLDOWN",
                "Please wait before requesting another code",
                429,
                {**self._timer_extra(otp), "remaining_resend_cooldown_seconds": wait, "retry_after": wait},
            )

    def _reject_resend_limit(self, phone: str, purpose: str) -> None:
        left = self._resends_left(phone, purpose)
        if left > 0:
            return
        nxt = self._next_resend_at(phone, purpose)
        wait = _whole_seconds(nxt - now()) if nxt is not None else settings.otp_resend_window_seconds
        self._record(phone, purpose, "resend_limited", "", None, challenge_id=None)
        self.db.commit()
        raise AppError(
            "RESEND_LIMIT_REACHED",
            "You have reached the resend limit. Try again later.",
            429,
            {"remaining_resends": 0, "retry_after": wait, "remaining_resend_cooldown_seconds": wait},
        )

    def _reject_ip(self, ip_address: str) -> None:
        ip = (ip_address or "")[:64]
        if not ip:
            return
        window = now() - timedelta(seconds=settings.otp_resend_window_seconds)
        count = int(
            self.db.scalar(
                select(func.count())
                .select_from(OtpSecurityEvent)
                .where(OtpSecurityEvent.ip_address == ip, OtpSecurityEvent.created_at >= window, OtpSecurityEvent.kind.in_(("issued", "resent")))
            )
            or 0
        )
        if count >= settings.otp_ip_limit:
            raise AppError("TOO_MANY_ATTEMPTS", "Too many requests. Wait and try again.", 429)

    def _resends_left(self, phone: str, purpose: str) -> int:
        window = now() - timedelta(seconds=settings.otp_resend_window_seconds)
        count = int(
            self.db.scalar(
                select(func.count())
                .select_from(OtpSecurityEvent)
                .where(
                    OtpSecurityEvent.phone_e164 == phone,
                    OtpSecurityEvent.purpose == purpose,
                    OtpSecurityEvent.kind == "resent",
                    OtpSecurityEvent.created_at >= window,
                )
            )
            or 0
        )
        return max(0, settings.otp_max_resends - count)

    def _next_resend_at(self, phone: str, purpose: str) -> Optional[datetime]:
        window = now() - timedelta(seconds=settings.otp_resend_window_seconds)
        oldest = self.db.scalar(
            select(OtpSecurityEvent.created_at)
            .where(
                OtpSecurityEvent.phone_e164 == phone,
                OtpSecurityEvent.purpose == purpose,
                OtpSecurityEvent.kind == "resent",
                OtpSecurityEvent.created_at >= window,
            )
            .order_by(OtpSecurityEvent.created_at.asc())
        )
        if oldest is None:
            return None
        return oldest + timedelta(seconds=settings.otp_resend_window_seconds)

    def _cooldown_left(self, otp: OtpVerification) -> int:
        ready = otp.sent_at + timedelta(seconds=settings.otp_resend_seconds)
        return _whole_seconds(ready - now())

    def _timer_extra(self, otp: OtpVerification, locked: Optional[OtpVerification] = None) -> dict:
        expires = _whole_seconds(otp.expires_at - now())
        lock_left = 0
        if locked is not None and locked.blocked_until is not None:
            lock_left = _whole_seconds(locked.blocked_until - now())
        elif otp.blocked_until is not None and otp.blocked_until > now():
            lock_left = _whole_seconds(otp.blocked_until - now())
        return {
            "attempts_left": max(0, otp.max_attempts - otp.attempts),
            "remaining_attempts": max(0, otp.max_attempts - otp.attempts),
            "remaining_resends": self._resends_left(otp.phone_e164, otp.purpose),
            "otp_expires_in_seconds": expires,
            "remaining_resend_cooldown_seconds": self._cooldown_left(otp),
            "remaining_lockout_seconds": lock_left,
        }

    def _record(self, phone: str, purpose: str, kind: str, ip_address: str, user_id: Optional[UUID], challenge_id: Optional[UUID] = None) -> None:
        self.db.add(OtpSecurityEvent(phone_e164=phone, purpose=purpose, kind=kind, ip_address=(ip_address or "")[:64], created_at=now()))
        from app.services.audit_privacy import otp_audit_target

        # Audit target must not be a phone number. OTP security events still store phone for rate limits.
        self._audit(user_id, f"otp.{kind}", "otp", otp_audit_target(challenge_id), {"purpose": purpose})
        if kind in {"failed", "locked"}:
            log_security_event(
                f"OTP_{kind.upper()}",
                "otp_%s purpose=%s" % (kind, purpose),
                purpose=purpose,
                challenge_id=str(challenge_id) if challenge_id else None,
            )

    def _audit(self, actor_id: Optional[UUID], action: str, target_type: str, target_id: str, metadata: dict) -> None:
        from app.services.audit_privacy import sanitize_audit_metadata

        cleaned = sanitize_audit_metadata(metadata)
        self.db.add(
            AuditLog(
                actor_user_id=actor_id,
                action=action,
                target_type=target_type,
                target_id=(target_id or "")[:64],
                metadata_json=cleaned,
            )
        )
        if action.startswith("user.") or action.startswith("account."):
            log_security_event(
                "ADMIN_ACTION",
                "admin_action action=%s" % action,
                action=action,
                target_type=target_type,
                target_id=(target_id or "")[:64],
                actor_present=actor_id is not None,
            )

    def _active_admin_count(self) -> int:
        stmt = (
            select(func.count())
            .select_from(User)
            .join(UserRole, UserRole.user_id == User.id)
            .join(Role, Role.id == UserRole.role_id)
            .where(
                Role.name == "admin",
                User.deleted_at.is_(None),
                User.erasure_started_at.is_(None),
                User.is_active.is_(True),
                User.is_banned.is_(False),
            )
        )
        return int(self.db.scalar(stmt) or 0)

    def _revoke_all(self, user_id: UUID) -> None:
        for session in self.db.scalars(select(UserSession).where(UserSession.user_id == user_id, UserSession.revoked_at.is_(None))):
            session.revoked_at = now()

    def _revoke_biometric(self, user_id: UUID) -> None:
        for session in self.db.scalars(
            select(UserSession).where(
                UserSession.user_id == user_id,
                UserSession.session_kind == "biometric",
                UserSession.revoked_at.is_(None),
            )
        ):
            session.revoked_at = now()


def ensure_erase_permission(db: Session) -> None:
    """Ensure `users.erase` exists and is linked only to the admin role.

    Safe to call repeatedly. Does not grant erase to the user role.
    """
    db.flush()
    permission = db.scalar(select(Permission).where(Permission.code == "users.erase"))
    if permission is None:
        permission = Permission(code="users.erase", description="users.erase")
        db.add(permission)
        db.flush()
    admin = db.scalar(select(Role).where(Role.name == "admin"))
    if admin is None:
        return
    linked = db.scalar(
        select(RolePermission).where(RolePermission.role_id == admin.id, RolePermission.permission_id == permission.id)
    )
    if linked is None:
        db.add(RolePermission(role_id=admin.id, permission_id=permission.id))
        db.flush()
    user_role = db.scalar(select(Role).where(Role.name == "user"))
    if user_role is not None:
        for row in db.scalars(
            select(RolePermission).where(RolePermission.role_id == user_role.id, RolePermission.permission_id == permission.id)
        ):
            db.delete(row)


def seed(db: Session) -> None:
    permissions = {code: Permission(code=code, description=code) for code in ADMIN_PERMISSIONS}
    for code, permission in permissions.items():
        existing = db.scalar(select(Permission).where(Permission.code == code))
        if existing is None:
            db.add(permission)
        else:
            permissions[code] = existing
    db.flush()

    def ensure_role(name: str, codes: list[str]) -> Role:
        role = db.scalar(select(Role).where(Role.name == name))
        if role is None:
            role = Role(name=name, description=f"{name} access")
            db.add(role)
            db.flush()
        current = {item.permission_id for item in db.scalars(select(RolePermission).where(RolePermission.role_id == role.id))}
        for code in codes:
            permission = permissions[code]
            if permission.id not in current:
                db.add(RolePermission(role_id=role.id, permission_id=permission.id))
        return role

    ensure_role("user", USER_PERMISSIONS)
    ensure_role("admin", ADMIN_PERMISSIONS)
    db.flush()
    # Idempotent admin-only grant; safe after flush so it does not duplicate pending inserts.
    ensure_erase_permission(db)
    db.flush()

    service = AccountService(db, sender=MockOtpSender())
    samples = [
        ("Cyber Sense Admin", "admin@cybersense.app", "500000001", "Admin#2026", "admin", True, False),
        ("Lina Haddad", "user@cybersense.app", "500000002", "User#2026", "user", True, False),
        ("Sara Ahmed", "sara@cybersense.app", "500000003", "Demo#2026", "user", True, False),
        ("Omar Hassan", "omar@cybersense.app", "500000004", "Demo#2026", "user", True, True),
        ("Maya Khalid", "maya@cybersense.app", "500000005", "Demo#2026", "user", False, False),
        ("Yusuf Nasser", "yusuf@cybersense.app", "500000006", "Demo#2026", "user", True, False),
        ("Huda Ali", "huda@cybersense.app", "500000007", "Demo#2026", "admin", True, False),
        ("Karim Fadel", "karim@cybersense.app", "500000008", "Demo#2026", "user", True, True),
    ]
    for full_name, email, phone, password, role, active, banned in samples:
        if service._active_user(email=email):
            continue
        validate_password(password)
        user = User(
            full_name=full_name,
            email=email,
            country_code="+971",
            phone_national=phone,
            phone_e164=f"+971{phone}",
            password_hash=hash_password(password),
            is_active=active and not banned,
            is_banned=banned,
            is_verified=True,
        )
        db.add(user)
        db.flush()
        service._set_role(user, role)
    if db.scalar(select(PrivacyPolicy).where(PrivacyPolicy.version == settings.policy_version)) is None:
        db.add(
            PrivacyPolicy(
                version=settings.policy_version,
                language="en",
                content="",
                effective_at=now(),
                is_active=True,
                requires_new_consent=True,
            )
        )
        db.flush()
    marker = "privacy_backfill_2026_1"
    if db.get(SystemSetting, marker) is None:
        for user in db.scalars(select(User)):
            existing = db.scalar(
                select(PrivacyAcceptance).where(
                    PrivacyAcceptance.user_id == user.id,
                    PrivacyAcceptance.policy_version == settings.policy_version,
                )
            )
            if existing is None:
                db.add(PrivacyAcceptance(user_id=user.id, policy_version=settings.policy_version, accepted=True, accepted_at=now()))
        db.add(SystemSetting(key=marker, value={"done": True}, updated_at=now()))
    from app.services.tips import ensure_default_tips

    ensure_default_tips(db)
    db.commit()
