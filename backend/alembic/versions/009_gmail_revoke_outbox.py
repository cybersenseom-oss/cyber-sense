"""Add gmail_revoke_outbox and additive user erasure markers.

Depends on 008_news_author_set_null. Additive only: new table and nullable
columns. Does not rewrite existing rows or apply erasure.

Upgrade is idempotent so a partially created empty outbox table (for example
from an interrupted apply) can be completed safely.
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "009_gmail_revoke_outbox"
down_revision = "008_news_author_set_null"
branch_labels = None
depends_on = None


def _table_exists(name: str) -> bool:
    bind = op.get_bind()
    return (
        bind.execute(
            sa.text(
                "SELECT 1 FROM information_schema.tables "
                "WHERE table_schema = 'public' AND table_name = :name"
            ),
            {"name": name},
        ).first()
        is not None
    )


def _column_exists(table: str, column: str) -> bool:
    bind = op.get_bind()
    return (
        bind.execute(
            sa.text(
                "SELECT 1 FROM information_schema.columns "
                "WHERE table_schema = 'public' AND table_name = :table AND column_name = :column"
            ),
            {"table": table, "column": column},
        ).first()
        is not None
    )


def _index_exists(name: str) -> bool:
    bind = op.get_bind()
    return bind.execute(sa.text("SELECT 1 FROM pg_class WHERE relname = :name"), {"name": name}).first() is not None


def upgrade() -> None:
    if not _column_exists("users", "erasure_started_at"):
        op.add_column("users", sa.Column("erasure_started_at", sa.DateTime(timezone=True), nullable=True))
    if not _column_exists("users", "anonymized_at"):
        op.add_column("users", sa.Column("anonymized_at", sa.DateTime(timezone=True), nullable=True))

    if not _table_exists("gmail_revoke_outbox"):
        op.create_table(
            "gmail_revoke_outbox",
            sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
            sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
            sa.Column("token_ciphertext", sa.Text(), nullable=False, server_default=""),
            sa.Column("status", sa.String(24), nullable=False, server_default="pending"),
            sa.Column("attempts", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("max_attempts", sa.Integer(), nullable=False, server_default="5"),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
            sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("locked_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("locked_by", sa.String(64), nullable=False, server_default=""),
            sa.Column("last_error_category", sa.String(64), nullable=False, server_default=""),
            sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("next_attempt_at", sa.DateTime(timezone=True), nullable=True),
            sa.CheckConstraint(
                "status IN ('pending', 'in_progress', 'done', 'failed', 'expired')",
                name="ck_gmail_revoke_outbox_status",
            ),
            sa.CheckConstraint("attempts >= 0 AND max_attempts >= 1", name="ck_gmail_revoke_outbox_attempts"),
        )

    if not _index_exists("ix_gmail_revoke_outbox_claim"):
        op.create_index(
            "ix_gmail_revoke_outbox_claim",
            "gmail_revoke_outbox",
            ["status", "expires_at", "next_attempt_at"],
        )
    if not _index_exists("ix_gmail_revoke_outbox_user_id"):
        op.create_index("ix_gmail_revoke_outbox_user_id", "gmail_revoke_outbox", ["user_id"])


def downgrade() -> None:
    if _index_exists("ix_gmail_revoke_outbox_user_id"):
        op.drop_index("ix_gmail_revoke_outbox_user_id", table_name="gmail_revoke_outbox")
    if _index_exists("ix_gmail_revoke_outbox_claim"):
        op.drop_index("ix_gmail_revoke_outbox_claim", table_name="gmail_revoke_outbox")
    if _table_exists("gmail_revoke_outbox"):
        op.drop_table("gmail_revoke_outbox")
    if _column_exists("users", "anonymized_at"):
        op.drop_column("users", "anonymized_at")
    if _column_exists("users", "erasure_started_at"):
        op.drop_column("users", "erasure_started_at")
