-- Tạo user app với quyền tối thiểu (không dùng superuser)
-- Chạy: psql -U postgres -f create-db-user.sql

CREATE USER rwnews_app WITH PASSWORD 'CHANGE_ME_STRONG_PASSWORD';

GRANT CONNECT ON DATABASE rwnews TO rwnews_app;
GRANT USAGE ON SCHEMA public TO rwnews_app;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rwnews_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO rwnews_app;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO rwnews_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO rwnews_app;

-- DATABASE_URL production:
-- postgresql+asyncpg://rwnews_app:PASSWORD@127.0.0.1:5432/rwnews
