"""Mark which sessions may be resumed with a biometric credential.

Additive only. Existing sessions stay interactive. No biometric data is stored.
Downgrade removes the marker.
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa


revision = "012_biometric_session_kind"
down_revision = "011_password_lockout"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "user_sessions",
        sa.Column("session_kind", sa.String(length=16), nullable=False, server_default="interactive"),
    )
    op.create_check_constraint(
        "ck_user_sessions_kind",
        "user_sessions",
        "session_kind IN ('interactive', 'biometric')",
    )


def downgrade() -> None:
    op.drop_constraint("ck_user_sessions_kind", "user_sessions", type_="check")
    op.drop_column("user_sessions", "session_kind")
