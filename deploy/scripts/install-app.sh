#!/usr/bin/env bash
# Install/update RWnews backend on server
# Usage: ./install-app.sh [git_ref]

set -euo pipefail

APP_DIR="${APP_DIR:-/opt/rwnews}"
GIT_REF="${1:-main}"
REPO_URL="${REPO_URL:-git@github.com:YOUR_ORG/RWnews.git}"

cd "$APP_DIR"

if [ ! -d ".git" ]; then
  git clone "$REPO_URL" "$APP_DIR"
fi

git fetch origin
git checkout "$GIT_REF"
git pull origin "$GIT_REF"

cd "$APP_DIR/backend"
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

echo "==> Run migrations"
set -a && source "$APP_DIR/.env" && set +a
alembic upgrade head

echo "==> Install systemd units"
sudo cp "$APP_DIR/deploy/systemd/rwnews-api.service" /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable rwnews-api
sudo systemctl restart rwnews-api

echo "==> Install nginx config"
sudo cp "$APP_DIR/deploy/nginx.conf" /etc/nginx/sites-available/rwnews
sudo ln -sf /etc/nginx/sites-available/rwnews /etc/nginx/sites-enabled/rwnews
sudo nginx -t && sudo systemctl reload nginx

echo "==> Install logrotate"
sudo cp "$APP_DIR/deploy/logrotate/rwnews" /etc/logrotate.d/rwnews

echo "==> Setup daily backup cron (02:00 mỗi ngày)"
CRON_JOB="0 2 * * * /opt/rwnews/deploy/scripts/backup-db.sh >> /var/log/rwnews/backup.log 2>&1"
# Thêm vào crontab của deploy user nếu chưa có
(crontab -l 2>/dev/null | grep -qF "backup-db.sh") \
  || (crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -

echo "Deploy complete."
