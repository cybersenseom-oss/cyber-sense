"""News articles, vulnerabilities, and sync status."""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "002_news_intel"
down_revision = "001_initial"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "news_articles",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("title", sa.Text(), nullable=False),
        sa.Column("description", sa.Text(), nullable=False, server_default=""),
        sa.Column("original_language", sa.String(8), nullable=False),
        sa.Column("translated_title", sa.Text()),
        sa.Column("translated_summary", sa.Text()),
        sa.Column("source_name", sa.String(80), nullable=False),
        sa.Column("source_url", sa.String(500), nullable=False, server_default=""),
        sa.Column("article_url", sa.String(1000), nullable=False),
        sa.Column("normalized_url", sa.String(1000), nullable=False),
        sa.Column("fingerprint", sa.String(64), nullable=False),
        sa.Column("image_url", sa.String(1000)),
        sa.Column("category", sa.String(40), nullable=False),
        sa.Column("severity", sa.String(16), nullable=False, server_default="info"),
        sa.Column("source_kind", sa.String(16), nullable=False, server_default="cyber"),
        sa.Column("published_at", sa.DateTime(timezone=True)),
        sa.Column("fetched_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.UniqueConstraint("normalized_url", name="uq_news_normalized_url"),
    )
    op.create_index("ix_news_category_published", "news_articles", ["category", "published_at"])
    op.create_index("ix_news_language_published", "news_articles", ["original_language", "published_at"])
    op.create_index("ix_news_source_published", "news_articles", ["source_name", "published_at"])
    op.create_index("ix_news_fingerprint", "news_articles", ["fingerprint"])
    op.create_table(
        "vulnerabilities",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("cve_id", sa.String(20), nullable=False),
        sa.Column("description", sa.Text(), nullable=False, server_default=""),
        sa.Column("cvss_score", sa.Float()),
        sa.Column("cvss_severity", sa.String(16), nullable=False, server_default=""),
        sa.Column("epss_score", sa.Float()),
        sa.Column("epss_percentile", sa.Float()),
        sa.Column("epss_updated_at", sa.DateTime(timezone=True)),
        sa.Column("is_known_exploited", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("ransomware_use", sa.String(40), nullable=False, server_default=""),
        sa.Column("vendor", sa.String(200), nullable=False, server_default=""),
        sa.Column("product", sa.String(200), nullable=False, server_default=""),
        sa.Column("published_at", sa.DateTime(timezone=True)),
        sa.Column("last_modified", sa.DateTime(timezone=True)),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.UniqueConstraint("cve_id", name="uq_vulnerabilities_cve_id"),
    )
    op.create_index("ix_vulnerabilities_published", "vulnerabilities", ["published_at"])
    op.create_index("ix_vulnerabilities_severity", "vulnerabilities", ["cvss_severity"])
    op.create_index("ix_vulnerabilities_kev", "vulnerabilities", ["is_known_exploited"])
    op.create_table(
        "intel_syncs",
        sa.Column("source", sa.String(40), primary_key=True),
        sa.Column("last_success_at", sa.DateTime(timezone=True)),
        sa.Column("last_attempt_at", sa.DateTime(timezone=True)),
        sa.Column("status", sa.String(24), nullable=False, server_default="never"),
        sa.Column("detail", sa.String(300), nullable=False, server_default=""),
    )


def downgrade() -> None:
    op.drop_table("intel_syncs")
    op.drop_table("vulnerabilities")
    op.drop_table("news_articles")
