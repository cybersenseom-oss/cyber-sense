"""Allow security_news.created_by to be cleared when an author is removed.

Depends on 007_fk_lookup_indexes. Makes created_by nullable and replaces
ON DELETE RESTRICT with ON DELETE SET NULL. Does not rewrite existing
authors. Downgrade refuses to continue when any created_by is NULL so
rows are neither deleted nor given a substitute author.
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa

revision = "008_news_author_set_null"
down_revision = "007_fk_lookup_indexes"
branch_labels = None
depends_on = None

_FK_NAME = "security_news_created_by_fkey"


def upgrade() -> None:
    op.alter_column(
        "security_news",
        "created_by",
        existing_type=sa.UUID(),
        nullable=True,
    )
    op.drop_constraint(_FK_NAME, "security_news", type_="foreignkey")
    op.create_foreign_key(
        _FK_NAME,
        "security_news",
        "users",
        ["created_by"],
        ["id"],
        ondelete="SET NULL",
    )


def downgrade() -> None:
    connection = op.get_bind()
    nulls = connection.execute(sa.text("SELECT count(*) FROM security_news WHERE created_by IS NULL")).scalar()
    if nulls:
        raise RuntimeError(
            f"Cannot restore NOT NULL / RESTRICT on security_news.created_by: "
            f"{nulls} row(s) have a NULL author. Clear or assign authors first; "
            "this downgrade will not delete news or invent authors."
        )
    op.drop_constraint(_FK_NAME, "security_news", type_="foreignkey")
    op.alter_column(
        "security_news",
        "created_by",
        existing_type=sa.UUID(),
        nullable=False,
    )
    op.create_foreign_key(
        _FK_NAME,
        "security_news",
        "users",
        ["created_by"],
        ["id"],
        ondelete="RESTRICT",
    )
