#!/usr/bin/env bash
# Restore PostgreSQL from gzipped pg_dump
# Usage: ./restore-db.sh /var/backups/rwnews/rwnews_20240101_020000.sql.gz

set -euo pipefail

BACKUP_FILE="${1:?Usage: restore-db.sh <backup.sql.gz>}"
source /opt/rwnews/.env

echo "WARNING: This will overwrite database ${POSTGRES_DB:-rwnews}"
read -r -p "Continue? [y/N] " confirm
[[ "$confirm" == "y" ]] || exit 1

gunzip -c "$BACKUP_FILE" | PGPASSWORD="${POSTGRES_PASSWORD}" psql \
  -h 127.0.0.1 \
  -U "${POSTGRES_USER:-rwnews}" \
  -d "${POSTGRES_DB:-rwnews}"

echo "Restore complete."
