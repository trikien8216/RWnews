#!/usr/bin/env bash
# Daily PostgreSQL backup — upload to S3/B2 with rclone (configure separately)
set -euo pipefail

source /opt/rwnews/.env

BACKUP_DIR="${BACKUP_DIR:-/var/backups/rwnews}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
FILE="$BACKUP_DIR/rwnews_${TIMESTAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"

PGPASSWORD="${POSTGRES_PASSWORD}" pg_dump \
  -h 127.0.0.1 \
  -U "${POSTGRES_USER:-rwnews}" \
  -d "${POSTGRES_DB:-rwnews}" \
  | gzip > "$FILE"

find "$BACKUP_DIR" -name 'rwnews_*.sql.gz' -mtime +"$RETENTION_DAYS" -delete

# Optional: upload to object storage
# rclone copy "$FILE" b2:rwnews-backups/

echo "Backup saved: $FILE"
