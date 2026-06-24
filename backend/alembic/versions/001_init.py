"""001_init

Revision ID: 001
Revises:
Create Date: 2024-01-01 00:00:00.000000

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "001"
down_revision: Union[str, None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute('CREATE EXTENSION IF NOT EXISTS "uuid-ossp"')

    op.create_table(
        "sources",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("name", sa.String(100), nullable=False, unique=True),
        sa.Column("slug", sa.String(50), nullable=False, unique=True),
        sa.Column("rss_urls", postgresql.ARRAY(sa.Text()), nullable=False),
        sa.Column("base_url", sa.String(255)),
        sa.Column("weight", sa.Float(), server_default="1.0"),
        sa.Column("is_active", sa.Boolean(), server_default="true"),
        sa.Column("crawl_interval_minutes", sa.Integer(), server_default="15"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )

    op.create_table(
        "categories",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("name", sa.String(100), nullable=False, unique=True),
        sa.Column("slug", sa.String(50), nullable=False, unique=True),
        sa.Column("icon", sa.String(50)),
    )

    op.create_table(
        "articles",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("title", sa.Text(), nullable=False),
        sa.Column("summary", sa.Text()),
        sa.Column("source_id", sa.Integer(), sa.ForeignKey("sources.id")),
        sa.Column("url", sa.Text(), nullable=False, unique=True),
        sa.Column("title_hash", sa.String(64)),
        sa.Column("thumbnail_url", sa.Text()),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("is_clustered", sa.Boolean(), server_default="false"),
        sa.Column("keywords", postgresql.ARRAY(sa.Text())),
    )
    op.create_index("idx_articles_published_at", "articles", ["published_at"], postgresql_ops={"published_at": "DESC"})
    op.create_index(
        "idx_articles_is_clustered",
        "articles",
        ["is_clustered"],
        postgresql_where=sa.text("is_clustered = FALSE"),
    )
    op.create_index("idx_articles_source_id", "articles", ["source_id"])
    op.create_index("idx_articles_title_hash", "articles", ["title_hash"])

    op.create_table(
        "events",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("title", sa.Text(), nullable=False),
        sa.Column("summary", sa.Text()),
        sa.Column("category_id", sa.Integer(), sa.ForeignKey("categories.id")),
        sa.Column("importance_score", sa.Float(), server_default="0.0"),
        sa.Column("article_count", sa.Integer(), server_default="0"),
        sa.Column("first_seen_at", sa.DateTime(timezone=True)),
        sa.Column("last_updated_at", sa.DateTime(timezone=True)),
        sa.Column("is_active", sa.Boolean(), server_default="true"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index("idx_events_importance", "events", ["importance_score"], postgresql_ops={"importance_score": "DESC"})
    op.create_index("idx_events_last_updated", "events", ["last_updated_at"], postgresql_ops={"last_updated_at": "DESC"})
    op.create_index("idx_events_category", "events", ["category_id"])
    op.create_index(
        "idx_events_active",
        "events",
        ["is_active"],
        postgresql_where=sa.text("is_active = TRUE"),
    )

    op.create_table(
        "event_articles",
        sa.Column("event_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("events.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("article_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("articles.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("added_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )

    op.create_table(
        "timeline_entries",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("events.id", ondelete="CASCADE"), nullable=False),
        sa.Column("article_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("articles.id")),
        sa.Column("label", sa.Text(), nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index("idx_timeline_event_id", "timeline_entries", ["event_id", "occurred_at"])

    # Seed categories
    op.execute("""
        INSERT INTO categories (name, slug, icon) VALUES
          ('Công nghệ', 'technology', '💻'),
          ('Kinh tế', 'economy', '📈'),
          ('Thể thao', 'sports', '⚽'),
          ('Gaming', 'gaming', '🎮'),
          ('Khoa học', 'science', '🔬'),
          ('Thế giới', 'world', '🌍')
        ON CONFLICT DO NOTHING
    """)

    # Seed sources
    op.execute("""
        INSERT INTO sources (name, slug, rss_urls, base_url, weight, crawl_interval_minutes) VALUES
          ('VNExpress', 'vnexpress', ARRAY['https://vnexpress.net/rss/tin-moi-nhat.rss'], 'https://vnexpress.net', 2.0, 5),
          ('Tuổi Trẻ', 'tuoitre', ARRAY['https://tuoitre.vn/rss/tin-moi-nhat.rss'], 'https://tuoitre.vn', 2.0, 5),
          ('GenK', 'genk', ARRAY['https://genk.vn/feed/'], 'https://genk.vn', 1.5, 15),
          ('Tinhte', 'tinhte', ARRAY['https://tinhte.vn/feed/'], 'https://tinhte.vn', 1.5, 15),
          ('Vietnamnet', 'vietnamnet', ARRAY['https://vietnamnet.vn/rss/home.rss'], 'https://vietnamnet.vn', 1.5, 15),
          ('CafeF', 'cafef', ARRAY['https://cafef.vn/rss/home.rss'], 'https://cafef.vn', 1.5, 30)
        ON CONFLICT DO NOTHING
    """)


def downgrade() -> None:
    op.drop_index("idx_timeline_event_id", table_name="timeline_entries")
    op.drop_table("timeline_entries")
    op.drop_table("event_articles")
    op.drop_index("idx_events_active", table_name="events")
    op.drop_index("idx_events_category", table_name="events")
    op.drop_index("idx_events_last_updated", table_name="events")
    op.drop_index("idx_events_importance", table_name="events")
    op.drop_table("events")
    op.drop_index("idx_articles_title_hash", table_name="articles")
    op.drop_index("idx_articles_source_id", table_name="articles")
    op.drop_index("idx_articles_is_clustered", table_name="articles")
    op.drop_index("idx_articles_published_at", table_name="articles")
    op.drop_table("articles")
    op.drop_table("categories")
    op.drop_table("sources")
