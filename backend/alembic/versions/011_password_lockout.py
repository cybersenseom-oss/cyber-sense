"""Persist password-failure timestamps and the account lock expiry.

Additive only. Existing user rows keep a null lock, and no password is stored.
Downgrade removes the new lockout state.
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "011_password_lockout"
down_revision = "010_scan_blocked_status"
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
    if not _column_exists("users", "password_locked_until"):
        op.add_column("users", sa.Column("password_locked_until", sa.DateTime(timezone=True), nullable=True))
    if not _table_exists("password_login_failures"):
        op.create_table(
            "password_login_failures",
            sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
            sa.Column("user_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        )
    if not _index_exists("ix_password_login_failures_user_created"):
        op.create_index(
            "ix_password_login_failures_user_created",
            "password_login_failures",
            ["user_id", "created_at"],
        )
    # The API signs in as cybersense_app. A new table is not covered by older grants.
    bind = op.get_bind()
    app_role = bind.execute(sa.text("SELECT 1 FROM pg_roles WHERE rolname = 'cybersense_app'")).first()
    if app_role is not None:
        op.execute(
            "GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE password_login_failures TO cybersense_app"
        )


def downgrade() -> None:
    if _index_exists("ix_password_login_failures_user_created"):
        op.drop_index("ix_password_login_failures_user_created", table_name="password_login_failures")
    if _table_exists("password_login_failures"):
        op.drop_table("password_login_failures")
    if _column_exists("users", "password_locked_until"):
        op.drop_column("users", "password_locked_until")
