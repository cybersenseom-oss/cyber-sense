"""Allow the blocked scan level and verdict.

Additive check replacement. Existing rows already use the previous values,
so none are rewritten. Downgrade refuses to continue if a blocked row exists.
"""

from alembic import op
import sqlalchemy as sa

revision = "010_scan_blocked_status"
down_revision = "009_gmail_revoke_outbox"
branch_labels = None
depends_on = None

_LEVEL = "level IN ('low', 'caution', 'high', 'unknown', 'blocked')"
_VERDICT = "verdict IN ('Safe', 'Suspicious', 'Malicious', 'Unknown', 'Blocked', 'NO_THREAT', 'SUSPICIOUS')"
_OLD_LEVEL = "level IN ('low', 'caution', 'high', 'unknown')"
_OLD_VERDICT = "verdict IN ('Safe', 'Suspicious', 'Malicious', 'Unknown', 'NO_THREAT', 'SUSPICIOUS')"


def _constraint_exists(name: str) -> bool:
    connection = op.get_bind()
    return connection.execute(sa.text("SELECT 1 FROM pg_constraint WHERE conname = :name"), {"name": name}).first() is not None


def upgrade() -> None:
    if _constraint_exists("ck_scan_level"):
        op.drop_constraint("ck_scan_level", "security_scans", type_="check")
    op.create_check_constraint("ck_scan_level", "security_scans", _LEVEL)
    if _constraint_exists("ck_scan_verdict"):
        op.drop_constraint("ck_scan_verdict", "security_scans", type_="check")
    op.create_check_constraint("ck_scan_verdict", "security_scans", _VERDICT)


def downgrade() -> None:
    connection = op.get_bind()
    blocked = connection.execute(
        sa.text("SELECT count(*) FROM security_scans WHERE level = 'blocked' OR verdict = 'Blocked'")
    ).scalar()
    if blocked:
        raise RuntimeError("Blocked scan rows exist. Downgrade would reject them, so it was not applied.")
    if _constraint_exists("ck_scan_level"):
        op.drop_constraint("ck_scan_level", "security_scans", type_="check")
    op.create_check_constraint("ck_scan_level", "security_scans", _OLD_LEVEL)
    if _constraint_exists("ck_scan_verdict"):
        op.drop_constraint("ck_scan_verdict", "security_scans", type_="check")
    op.create_check_constraint("ck_scan_verdict", "security_scans", _OLD_VERDICT)
