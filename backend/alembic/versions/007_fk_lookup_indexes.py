"""Add lookup indexes for foreign-key delete paths.

Depends on 006_security_constraints. Creates only the five single-column
indexes listed below. No row updates or deletes. Downgrade drops these
indexes only.
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "007_fk_lookup_indexes"
down_revision = "006_security_constraints"
branch_labels = None
depends_on = None


_INDEXES = (
    ("ix_otp_verifications_user_id", "otp_verifications", ("user_id",)),
    ("ix_password_resets_otp_id", "password_resets", ("otp_id",)),
    ("ix_gmail_oauth_states_user_id", "gmail_oauth_states", ("user_id",)),
    ("ix_security_news_created_by", "security_news", ("created_by",)),
    ("ix_security_tips_created_by", "security_tips", ("created_by",)),
)


def _index_state(name: str):
    connection = op.get_bind()
    return connection.execute(
        sa.text(
            """
            SELECT tablename, indexdef
            FROM pg_indexes
            WHERE schemaname = 'public' AND indexname = :name
            """
        ),
        {"name": name},
    ).first()


def _matches(indexdef: str, table: str, columns: tuple[str, ...]) -> bool:
    normalized = " ".join(indexdef.lower().split())
    cols = ", ".join(columns).lower()
    needle = f"on public.{table} using btree ({cols})"
    return needle in normalized and " unique " not in f" {normalized} "


def upgrade() -> None:
    for name, table, columns in _INDEXES:
        existing = _index_state(name)
        if existing is None:
            op.create_index(name, table, list(columns), unique=False)
            continue
        existing_table, existing_def = existing
        if existing_table != table or not _matches(existing_def, table, columns):
            raise RuntimeError(
                f"Index {name} already exists with a different definition: {existing_def}. "
                f"Expected a non-unique btree index on {table}({', '.join(columns)})."
            )


def downgrade() -> None:
    for name, table, columns in reversed(_INDEXES):
        existing = _index_state(name)
        if existing is None:
            continue
        existing_table, existing_def = existing
        if existing_table != table or not _matches(existing_def, table, columns):
            raise RuntimeError(
                f"Refusing to drop index {name}; definition does not match this revision: {existing_def}"
            )
        op.drop_index(name, table_name=table)
