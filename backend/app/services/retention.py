"""Retention dry-run and optional apply deletes behind the kill switch.

Default: RETENTION_KILL_SWITCH=true refuses DELETE. Apply runs only when the
kill switch is false and the caller uses apply_deletes / --apply.
"""

from __future__ import annotations

import logging
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from typing import Optional

from sqlalchemy import delete, func, select, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.models import (
    AuditLog,
    GmailOauthState,
    GmailScan,
    LoginActivity,
    OtpSecurityEvent,
    OtpVerification,
    PasswordReset,
    PrivacyAcceptance,
    SecurityScan,
    User,
    UserSession,
)

logger = logging.getLogger("cybersense.retention")

# Adopted TTLs (ops may enable apply by flipping RETENTION_KILL_SWITCH=false).
ADOPTED_TTL = {
    "user_sessions": timedelta(days=7),
    "gmail_oauth_states": timedelta(hours=24),
    "password_resets": timedelta(days=7),
    "otp_verifications": timedelta(days=7),
    "otp_security_events": timedelta(days=90),
    "login_activities": timedelta(days=90),
    "security_scans": timedelta(days=90),
    "gmail_scans": timedelta(days=90),
    "privacy_acceptances": timedelta(days=365),
}

# Counted in preview only — never deleted by retention apply.
PREVIEW_ONLY = {
    "audit_logs": timedelta(days=365),
    "users_cooling": timedelta(days=30),
}

# Back-compat alias for older imports/tests/docs.
PROPOSED_TTL = {**ADOPTED_TTL, **PREVIEW_ONLY}

ADVISORY_LOCK_KEY = 8244202601  # arbitrary stable key for retention jobs
DELETE_BATCH = 500


@dataclass
class RetentionCandidate:
    table: str
    reason: str
    count: int
    excluded: int = 0
    exclusion_reason: str = ""
    deleted: int = 0
    apply: bool = True


@dataclass
class RetentionReport:
    dry_run: bool
    kill_switch: bool
    applied: bool
    candidates: list[RetentionCandidate] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)


def now() -> datetime:
    return datetime.now(timezone.utc)


def _active_session_filter():
    moment = now()
    return (UserSession.revoked_at.is_(None)) & (UserSession.expires_at > moment)


def _active_otp_filter():
    moment = now()
    return (
        (OtpVerification.status == "active")
        & (OtpVerification.consumed_at.is_(None))
        & (OtpVerification.expires_at > moment)
    )


def _session_candidate_clause(moment: datetime):
    cutoff = moment - ADOPTED_TTL["user_sessions"]
    return (
        ((UserSession.revoked_at.is_not(None)) & (UserSession.revoked_at < cutoff))
        | (UserSession.expires_at < cutoff)
    )


def _oauth_state_clause(moment: datetime):
    cutoff = moment - ADOPTED_TTL["gmail_oauth_states"]
    return (GmailOauthState.expires_at < cutoff) | (
        (GmailOauthState.used_at.is_not(None)) & (GmailOauthState.used_at < cutoff)
    )


def _password_reset_clause(moment: datetime):
    cutoff = moment - ADOPTED_TTL["password_resets"]
    return (PasswordReset.expires_at < cutoff) | (
        (PasswordReset.completed_at.is_not(None)) & (PasswordReset.completed_at < cutoff)
    )


def _otp_inactive_clause(moment: datetime):
    cutoff = moment - ADOPTED_TTL["otp_verifications"]
    return (
        OtpVerification.status.in_(("verified", "expired", "superseded", "locked")),
        OtpVerification.created_at < cutoff,
    )


def preview(db: Session, *, dry_run: Optional[bool] = None) -> RetentionReport:
    """Count candidates using adopted TTLs. Never deletes."""
    use_dry = settings.retention_dry_run_default if dry_run is None else dry_run
    kill = bool(settings.retention_kill_switch)
    report = RetentionReport(dry_run=True if kill else use_dry, kill_switch=kill, applied=False)
    report.notes.append("TTLs are adopted operational policy; apply still requires kill switch OFF.")
    if kill:
        report.notes.append("Kill switch is ON — apply mode is refused.")

    moment = now()

    total_old = db.scalar(select(func.count()).select_from(UserSession).where(_session_candidate_clause(moment))) or 0
    active_excluded = db.scalar(select(func.count()).select_from(UserSession).where(_active_session_filter())) or 0
    report.candidates.append(
        RetentionCandidate(
            table="user_sessions",
            reason="revoked or expired older than 7 days",
            count=int(total_old),
            excluded=int(active_excluded),
            exclusion_reason="active sessions never candidates",
        )
    )

    states = db.scalar(select(func.count()).select_from(GmailOauthState).where(_oauth_state_clause(moment))) or 0
    report.candidates.append(RetentionCandidate("gmail_oauth_states", "expired/used older than 24h", int(states)))

    resets = db.scalar(select(func.count()).select_from(PasswordReset).where(_password_reset_clause(moment))) or 0
    report.candidates.append(RetentionCandidate("password_resets", "expired/completed older than 7 days", int(resets)))

    otp_clause = _otp_inactive_clause(moment)
    otp_total = db.scalar(select(func.count()).select_from(OtpVerification).where(*otp_clause)) or 0
    otp_active = db.scalar(select(func.count()).select_from(OtpVerification).where(_active_otp_filter())) or 0
    report.candidates.append(
        RetentionCandidate(
            "otp_verifications",
            "inactive challenges older than 7 days (never by phone alone)",
            int(otp_total),
            excluded=int(otp_active),
            exclusion_reason="active OTP challenges never candidates",
        )
    )

    event_cutoff = moment - ADOPTED_TTL["otp_security_events"]
    events = db.scalar(select(func.count()).select_from(OtpSecurityEvent).where(OtpSecurityEvent.created_at < event_cutoff)) or 0
    report.candidates.append(
        RetentionCandidate(
            "otp_security_events",
            "created_at older than 90 days (age-only; never filtered by phone ownership)",
            int(events),
        )
    )

    login_cutoff = moment - ADOPTED_TTL["login_activities"]
    logins = db.scalar(select(func.count()).select_from(LoginActivity).where(LoginActivity.created_at < login_cutoff)) or 0
    report.candidates.append(RetentionCandidate("login_activities", "older than 90 days", int(logins)))

    scan_cutoff = moment - ADOPTED_TTL["security_scans"]
    scans = db.scalar(select(func.count()).select_from(SecurityScan).where(SecurityScan.created_at < scan_cutoff)) or 0
    report.candidates.append(RetentionCandidate("security_scans", "older than 90 days", int(scans)))

    gscan_cutoff = moment - ADOPTED_TTL["gmail_scans"]
    gscans = db.scalar(select(func.count()).select_from(GmailScan).where(GmailScan.scanned_at < gscan_cutoff)) or 0
    report.candidates.append(RetentionCandidate("gmail_scans", "older than 90 days", int(gscans)))

    privacy_cutoff = moment - ADOPTED_TTL["privacy_acceptances"]
    privacy = db.scalar(
        select(func.count()).select_from(PrivacyAcceptance).where(PrivacyAcceptance.accepted_at < privacy_cutoff)
    ) or 0
    report.candidates.append(RetentionCandidate("privacy_acceptances", "older than 12 months", int(privacy)))

    audit_cutoff = moment - PREVIEW_ONLY["audit_logs"]
    audits = db.scalar(select(func.count()).select_from(AuditLog).where(AuditLog.created_at < audit_cutoff)) or 0
    report.candidates.append(
        RetentionCandidate(
            "audit_logs",
            "older than 12 months (preview only — never auto-deleted)",
            int(audits),
            apply=False,
        )
    )

    cool_cutoff = moment - PREVIEW_ONLY["users_cooling"]
    cooled = db.scalar(
        select(func.count()).select_from(User).where(
            User.erasure_started_at.is_not(None),
            User.erasure_started_at < cool_cutoff,
            User.anonymized_at.is_(None),
        )
    ) or 0
    report.candidates.append(
        RetentionCandidate(
            "users",
            "erasure cooling preview only (erase path already anonymizes in-txn)",
            int(cooled),
            apply=False,
        )
    )

    logger.info(
        "retention_preview dry_run=%s kill_switch=%s tables=%s",
        report.dry_run,
        report.kill_switch,
        len(report.candidates),
    )
    return report


def _delete_batched(db: Session, model, *where_clauses) -> int:
    total = 0
    while True:
        ids = db.scalars(select(model.id).where(*where_clauses).limit(DELETE_BATCH)).all()
        if not ids:
            break
        result = db.execute(delete(model).where(model.id.in_(ids)))
        total += int(result.rowcount or 0)
        db.flush()
    return total


def apply_deletes(db: Session) -> RetentionReport:
    """Delete eligible rows when kill switch is OFF. Never touches preview-only tables."""
    kill = bool(settings.retention_kill_switch)
    if kill:
        report = preview(db, dry_run=False)
        report.notes.append("Kill switch is ON — apply refused. No rows were deleted.")
        report.applied = False
        report.dry_run = True
        return report

    report = preview(db, dry_run=False)
    report.dry_run = False
    moment = now()
    deleted_map: dict[str, int] = {}

    deleted_map["user_sessions"] = _delete_batched(db, UserSession, _session_candidate_clause(moment))
    deleted_map["gmail_oauth_states"] = _delete_batched(db, GmailOauthState, _oauth_state_clause(moment))
    deleted_map["password_resets"] = _delete_batched(db, PasswordReset, _password_reset_clause(moment))
    deleted_map["otp_verifications"] = _delete_batched(db, OtpVerification, *_otp_inactive_clause(moment))
    deleted_map["otp_security_events"] = _delete_batched(
        db, OtpSecurityEvent, OtpSecurityEvent.created_at < (moment - ADOPTED_TTL["otp_security_events"])
    )
    deleted_map["login_activities"] = _delete_batched(
        db, LoginActivity, LoginActivity.created_at < (moment - ADOPTED_TTL["login_activities"])
    )
    deleted_map["security_scans"] = _delete_batched(
        db, SecurityScan, SecurityScan.created_at < (moment - ADOPTED_TTL["security_scans"])
    )
    deleted_map["gmail_scans"] = _delete_batched(
        db, GmailScan, GmailScan.scanned_at < (moment - ADOPTED_TTL["gmail_scans"])
    )
    deleted_map["privacy_acceptances"] = _delete_batched(
        db, PrivacyAcceptance, PrivacyAcceptance.accepted_at < (moment - ADOPTED_TTL["privacy_acceptances"])
    )

    for candidate in report.candidates:
        if not candidate.apply:
            candidate.deleted = 0
            continue
        candidate.deleted = int(deleted_map.get(candidate.table, 0))

    db.commit()
    report.applied = True
    report.notes.append("Apply completed for allowlisted tables; audit_logs and users were not deleted.")
    logger.info(
        "retention_apply kill_switch=%s deleted=%s",
        kill,
        {k: v for k, v in deleted_map.items() if v},
    )
    return report


def with_advisory_lock(db: Session, fn):
    """Prevent overlapping retention jobs via pg_advisory_lock."""
    locked = db.execute(text("SELECT pg_try_advisory_lock(:k)"), {"k": ADVISORY_LOCK_KEY}).scalar()
    if not locked:
        report = RetentionReport(dry_run=True, kill_switch=bool(settings.retention_kill_switch), applied=False)
        report.notes.append("Another retention job holds the advisory lock.")
        return report
    try:
        return fn(db)
    finally:
        db.execute(text("SELECT pg_advisory_unlock(:k)"), {"k": ADVISORY_LOCK_KEY})
