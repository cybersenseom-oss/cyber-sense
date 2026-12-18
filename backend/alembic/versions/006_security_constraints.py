"""Add the checks and guest keys the live rows already satisfy.

This revision does not rename or drop an existing table, and it does not
update or delete existing rows. It refuses to continue when a current row
would violate a new check. Downgrade removes only the objects this revision
added. Dropping security_tips removes that empty catalog; it does not touch
users, scans, sessions, or OTP history.
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "006_security_constraints"
down_revision = "005_otp_security"
branch_labels = None
depends_on = None


_PREFLIGHT = (
    ("otp attempts", "SELECT count(*) FROM otp_verifications WHERE attempts < 0 OR max_attempts < 1"),
    ("otp hash", "SELECT count(*) FROM otp_verifications WHERE code_hash IS NULL OR char_length(code_hash) <> 64"),
    ("otp purpose", "SELECT count(*) FROM otp_verifications WHERE purpose NOT IN ('signup', 'login', 'reset')"),
    ("otp status", "SELECT count(*) FROM otp_verifications WHERE status NOT IN ('active', 'verified', 'locked', 'superseded', 'expired')"),
    ("otp event purpose", "SELECT count(*) FROM otp_security_events WHERE purpose NOT IN ('signup', 'login', 'reset')"),
    (
        "otp event kind",
        "SELECT count(*) FROM otp_security_events WHERE kind NOT IN "
        "('issued', 'resent', 'failed', 'verified', 'locked', 'delivery_failed', 'expired', 'resend_limited')",
    ),
    ("guest status", "SELECT count(*) FROM guest_sessions WHERE status NOT IN ('pending', 'active', 'declined', 'revoked', 'expired')"),
    ("consent source", "SELECT count(*) FROM privacy_acceptances WHERE consent_source NOT IN ('app', 'account', 'guest')"),
    ("scan kind", "SELECT count(*) FROM security_scans WHERE kind NOT IN ('link', 'email')"),
    ("scan level", "SELECT count(*) FROM security_scans WHERE level NOT IN ('low', 'caution', 'high', 'unknown')"),
    (
        "scan verdict",
        "SELECT count(*) FROM security_scans WHERE verdict NOT IN "
        "('Safe', 'Suspicious', 'Malicious', 'Unknown', 'NO_THREAT', 'SUSPICIOUS')",
    ),
    ("scan score", "SELECT count(*) FROM security_scans WHERE risk_score IS NOT NULL AND (risk_score < 0 OR risk_score > 100)"),
    ("scan confidence", "SELECT count(*) FROM security_scans WHERE confidence NOT IN ('None', 'Low', 'Medium', 'High')"),
    ("gmail verdict", "SELECT count(*) FROM gmail_scans WHERE verdict NOT IN ('SAFE', 'SUSPICIOUS', 'MALICIOUS', 'UNKNOWN')"),
    ("gmail score", "SELECT count(*) FROM gmail_scans WHERE risk_score IS NOT NULL AND (risk_score < 0 OR risk_score > 100)"),
    ("password hash", "SELECT count(*) FROM users WHERE password_hash NOT LIKE '$argon2id$%'"),
    (
        "scan guest orphan",
        "SELECT count(*) FROM security_scans s LEFT JOIN guest_sessions g ON g.id = s.guest_session_id "
        "WHERE s.guest_session_id IS NOT NULL AND g.id IS NULL",
    ),
    (
        "privacy guest orphan",
        "SELECT count(*) FROM privacy_acceptances p LEFT JOIN guest_sessions g ON g.id = p.guest_session_id "
        "WHERE p.guest_session_id IS NOT NULL AND g.id IS NULL",
    ),
)

_CHECKS = (
    ("ck_users_argon2id", "users", "password_hash LIKE '$argon2id$%'"),
    ("ck_otp_attempts", "otp_verifications", "attempts >= 0 AND max_attempts >= 1"),
    ("ck_otp_code_hash", "otp_verifications", "char_length(code_hash) = 64"),
    ("ck_otp_purpose", "otp_verifications", "purpose IN ('signup', 'login', 'reset')"),
    ("ck_otp_status", "otp_verifications", "status IN ('active', 'verified', 'locked', 'superseded', 'expired')"),
    ("ck_otp_event_purpose", "otp_security_events", "purpose IN ('signup', 'login', 'reset')"),
    (
        "ck_otp_event_kind",
        "otp_security_events",
        "kind IN ('issued', 'resent', 'failed', 'verified', 'locked', 'delivery_failed', 'expired', 'resend_limited')",
    ),
    ("ck_guest_status", "guest_sessions", "status IN ('pending', 'active', 'declined', 'revoked', 'expired')"),
    ("ck_privacy_consent_source", "privacy_acceptances", "consent_source IN ('app', 'account', 'guest')"),
    ("ck_scan_kind", "security_scans", "kind IN ('link', 'email')"),
    ("ck_scan_level", "security_scans", "level IN ('low', 'caution', 'high', 'unknown')"),
    (
        "ck_scan_verdict",
        "security_scans",
        "verdict IN ('Safe', 'Suspicious', 'Malicious', 'Unknown', 'NO_THREAT', 'SUSPICIOUS')",
    ),
    ("ck_scan_score", "security_scans", "risk_score IS NULL OR (risk_score >= 0 AND risk_score <= 100)"),
    ("ck_scan_confidence", "security_scans", "confidence IN ('None', 'Low', 'Medium', 'High')"),
    ("ck_gmail_scan_verdict", "gmail_scans", "verdict IN ('SAFE', 'SUSPICIOUS', 'MALICIOUS', 'UNKNOWN')"),
    ("ck_gmail_scan_score", "gmail_scans", "risk_score IS NULL OR (risk_score >= 0 AND risk_score <= 100)"),
    ("ck_security_tips_language", "security_tips", "language IN ('en', 'ar')"),
)

_GUEST_KEYS = (
    ("security_scans_guest_session_id_fkey", "security_scans"),
    ("privacy_acceptances_guest_session_id_fkey", "privacy_acceptances"),
)


def _constraint_exists(name: str) -> bool:
    connection = op.get_bind()
    return connection.execute(sa.text("SELECT 1 FROM pg_constraint WHERE conname = :name"), {"name": name}).first() is not None


def _table_exists(name: str) -> bool:
    connection = op.get_bind()
    return (
        connection.execute(
            sa.text("SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = :name"),
            {"name": name},
        ).first()
        is not None
    )


def upgrade() -> None:
    connection = op.get_bind()
    blocked = []
    for label, sql in _PREFLIGHT:
        if connection.execute(sa.text(sql)).scalar():
            blocked.append(label)
    if blocked:
        raise RuntimeError("Existing rows would violate the new checks: " + ", ".join(blocked))

    if not _table_exists("security_tips"):
        op.create_table(
            "security_tips",
            sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
            sa.Column("title", sa.String(160), nullable=False),
            sa.Column("body", sa.Text(), nullable=False),
            sa.Column("language", sa.String(8), nullable=False, server_default="en"),
            sa.Column("created_by", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="SET NULL"), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        )
        op.create_index("ix_security_tips_language", "security_tips", ["language", "created_at"])

    for name, table, expression in _CHECKS:
        if not _constraint_exists(name):
            op.create_check_constraint(name, table, expression)

    for name, table in _GUEST_KEYS:
        if not _constraint_exists(name):
            op.create_foreign_key(name, table, "guest_sessions", ["guest_session_id"], ["id"], ondelete="CASCADE")


def downgrade() -> None:
    for name, table in reversed(_GUEST_KEYS):
        if _constraint_exists(name):
            op.drop_constraint(name, table, type_="foreignkey")
    for name, table, _expression in reversed(_CHECKS):
        if name == "ck_security_tips_language":
            continue
        if _constraint_exists(name):
            op.drop_constraint(name, table, type_="check")
    if _table_exists("security_tips"):
        op.drop_index("ix_security_tips_language", table_name="security_tips")
        op.drop_table("security_tips")
