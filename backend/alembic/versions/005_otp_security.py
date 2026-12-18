"""OTP challenge status and persistent resend history."""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "005_otp_security"
down_revision = "004_gmail"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("otp_verifications", sa.Column("status", sa.String(16), nullable=False, server_default="active"))
    op.add_column("otp_verifications", sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True))
    op.create_table(
        "otp_security_events",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("phone_e164", sa.String(20), nullable=False),
        sa.Column("purpose", sa.String(32), nullable=False),
        sa.Column("kind", sa.String(32), nullable=False),
        sa.Column("ip_address", sa.String(64), nullable=False, server_default=""),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    op.create_index("ix_otp_events_phone", "otp_security_events", ["phone_e164", "purpose", "kind", "created_at"])
    op.create_index("ix_otp_events_ip", "otp_security_events", ["ip_address", "created_at"])


def downgrade() -> None:
    op.drop_index("ix_otp_events_ip", table_name="otp_security_events")
    op.drop_index("ix_otp_events_phone", table_name="otp_security_events")
    op.drop_table("otp_security_events")
    op.drop_column("otp_verifications", "verified_at")
    op.drop_column("otp_verifications", "status")
