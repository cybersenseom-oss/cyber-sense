"""Administrator news, external news, and CVE intelligence."""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "003_security_news"
down_revision = "002_news_intel"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "security_news",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("title", sa.Text(), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("created_by", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    op.create_index("ix_security_news_created", "security_news", ["created_at"])
    op.create_table(
        "external_news",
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
        sa.Column("published_at", sa.DateTime(timezone=True)),
        sa.Column("fetched_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.UniqueConstraint("normalized_url", name="uq_external_news_url"),
    )
    op.create_index("ix_external_news_category_published", "external_news", ["category", "published_at"])
    op.create_index("ix_external_news_language_published", "external_news", ["original_language", "published_at"])
    op.create_index("ix_external_news_fingerprint", "external_news", ["fingerprint"])
    op.create_table(
        "security_vulnerabilities",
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
        sa.UniqueConstraint("cve_id", name="uq_security_vulnerabilities_cve"),
    )
    op.create_index("ix_security_vulnerabilities_published", "security_vulnerabilities", ["published_at"])
    op.create_index("ix_security_vulnerabilities_kev", "security_vulnerabilities", ["is_known_exploited"])


def downgrade() -> None:
    op.drop_table("security_vulnerabilities")
    op.drop_table("external_news")
    op.drop_table("security_news")
