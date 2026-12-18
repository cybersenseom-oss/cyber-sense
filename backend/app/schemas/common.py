from datetime import datetime
from typing import Literal, Optional
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field, field_validator

from app.core.validation import (
    require_country_code,
    require_device_name,
    require_otp_code,
    require_phone_national,
    require_scan_target,
)


class UserPublic(BaseModel):
    id: UUID
    full_name: str
    email: EmailStr
    country_code: str
    phone_national: str
    phone_e164: str
    role: str
    is_active: bool
    is_banned: bool
    is_verified: bool
    privacy_accepted: bool = False
    created_at: datetime
    last_login_at: Optional[datetime] = None


class ChallengeResponse(BaseModel):
    challenge_id: UUID
    masked_phone: str
    purpose: str
    expires_in: int
    resend_in: int
    attempts_left: int
    dev_code: Optional[str] = None
    code: str = "OTP_SENT"
    remaining_attempts: int = 3
    remaining_resends: int = 3
    otp_expires_in_seconds: int = 60
    remaining_resend_cooldown_seconds: int = 60
    remaining_lockout_seconds: int = 0


class TokenResponse(BaseModel):
    access_token: Optional[str] = None
    refresh_token: Optional[str] = None
    token_type: str = "bearer"
    expires_in: Optional[int] = None
    reset_token: Optional[str] = None
    user: Optional[UserPublic] = None


class RegisterRequest(BaseModel):
    full_name: str = Field(min_length=2, max_length=80)
    email: EmailStr
    country_code: str = Field(min_length=1, max_length=8)
    phone: str = Field(min_length=4, max_length=20)
    password: str = Field(min_length=1, max_length=128)
    device_name: str = Field(default="Unknown device", max_length=80)

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: str) -> str:
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return require_phone_national(value)

    @field_validator("device_name")
    @classmethod
    def _device(cls, value: str) -> str:
        return require_device_name(value)


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)
    device_name: str = Field(default="Unknown device", max_length=80)

    @field_validator("device_name")
    @classmethod
    def _device(cls, value: str) -> str:
        return require_device_name(value)


class AdminPanelLoginRequest(BaseModel):
    """Control panel sign-in. The phone replaces the password; WhatsApp still carries the code."""

    email: EmailStr
    country_code: str = Field(min_length=1, max_length=8)
    phone: str = Field(min_length=4, max_length=20)
    device_name: str = Field(default="Cyber Sense CP", max_length=80)

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: str) -> str:
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return require_phone_national(value)

    @field_validator("device_name")
    @classmethod
    def _device(cls, value: str) -> str:
        return require_device_name(value)


class VerifyOtpRequest(BaseModel):
    challenge_id: UUID
    code: str = Field(min_length=6, max_length=6)
    device_name: str = Field(default="Unknown device", max_length=80)

    @field_validator("code")
    @classmethod
    def _code(cls, value: str) -> str:
        return require_otp_code(value)

    @field_validator("device_name")
    @classmethod
    def _device(cls, value: str) -> str:
        return require_device_name(value)


class ResendOtpRequest(BaseModel):
    challenge_id: UUID


class ForgotPasswordRequest(BaseModel):
    country_code: str = Field(min_length=1, max_length=8)
    phone: str = Field(min_length=4, max_length=20)
    device_name: str = Field(default="Unknown device", max_length=80)

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: str) -> str:
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return require_phone_national(value)

    @field_validator("device_name")
    @classmethod
    def _device(cls, value: str) -> str:
        return require_device_name(value)


class ResetPasswordRequest(BaseModel):
    reset_token: str = Field(min_length=10, max_length=2048)
    new_password: str = Field(min_length=1, max_length=128)


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=10, max_length=4096)


class BiometricEnableResponse(BaseModel):
    refresh_token: str
    session_id: UUID


class BiometricDisableRequest(BaseModel):
    session_id: UUID


class ProfileUpdate(BaseModel):
    full_name: str = Field(min_length=2, max_length=80)
    country_code: str = Field(min_length=1, max_length=8)
    phone: str = Field(min_length=4, max_length=20)

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: str) -> str:
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return require_phone_national(value)


class PasswordChange(BaseModel):
    current_password: str = Field(min_length=1, max_length=128)
    new_password: str = Field(min_length=1, max_length=128)


class UserUpdate(BaseModel):
    role: Optional[Literal["user", "admin"]] = None
    is_active: Optional[bool] = None
    is_banned: Optional[bool] = None
    deleted: bool = False
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=80)
    email: Optional[EmailStr] = None
    country_code: Optional[str] = Field(default=None, min_length=1, max_length=8)
    phone: Optional[str] = Field(default=None, min_length=4, max_length=20)
    is_verified: Optional[bool] = None

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        return require_phone_national(value)


class AdminUserCreate(BaseModel):
    full_name: str = Field(min_length=2, max_length=80)
    email: EmailStr
    country_code: str = Field(min_length=1, max_length=8)
    phone: str = Field(min_length=4, max_length=20)
    password: str = Field(min_length=1, max_length=128)

    @field_validator("country_code")
    @classmethod
    def _country(cls, value: str) -> str:
        return require_country_code(value)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return require_phone_national(value)


class AdminPasswordReset(BaseModel):
    new_password: str = Field(min_length=1, max_length=128)


class UserStats(BaseModel):
    total: int
    active: int
    banned: int
    inactive: int
    verified: int = 0
    unverified: int = 0
    new_7d: int = 0


class UserList(BaseModel):
    items: list[UserPublic]
    total: int
    page: int = 1
    page_size: int = 100


class ActivityPublic(BaseModel):
    id: UUID
    user_name: Optional[str] = None
    email: str
    success: bool
    device_name: str
    ip_address: str
    failure_reason: Optional[str] = None
    created_at: datetime


class ActivityList(BaseModel):
    items: list[ActivityPublic]


class SessionPublic(BaseModel):
    id: UUID
    device_name: str
    ip_address: str
    created_at: datetime
    last_used_at: datetime
    current: bool


class SessionList(BaseModel):
    items: list[SessionPublic]


class ScanPublic(BaseModel):
    id: UUID
    kind: str
    preview: str
    level: str
    verdict: str
    risk_score: Optional[int] = None
    confidence: str = "None"
    findings: list[str]
    providers: list[dict]
    summary: str
    created_at: datetime
    user_id: Optional[UUID] = None
    user_name: Optional[str] = None
    user_email: Optional[str] = None


class ScanList(BaseModel):
    items: list[ScanPublic]


class ScanRequest(BaseModel):
    content: str = Field(min_length=1, max_length=8000)
    share_with_providers: bool = False

    @field_validator("content")
    @classmethod
    def _content(cls, value: str) -> str:
        text = value.strip()
        if not text:
            raise ValueError("Content is required")
        # Email bodies may mention schemes; only hard-reject pure dangerous URLs.
        lowered = text.lower()
        if lowered.startswith(("javascript:", "data:", "file:", "vbscript:")):
            raise ValueError("Unsupported URL scheme")
        return text


class ThreatRequest(BaseModel):
    target: str = Field(min_length=1, max_length=2048)

    @field_validator("target")
    @classmethod
    def _target(cls, value: str) -> str:
        return require_scan_target(value)
