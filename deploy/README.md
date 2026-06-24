# RWnews — Production Deployment Guide

## Overview

```
Internet → Nginx (443) → Gunicorn (127.0.0.1:8000) → FastAPI
                              ↓
                    PostgreSQL + Redis (localhost only)
```

## 7.1 Server Setup

```bash
# On fresh Ubuntu 22.04 VPS (as root)
sudo bash deploy/scripts/setup-server.sh
```

Checklist covered:
- UFW: ports 22, 80, 443 only
- Fail2ban for SSH
- Non-root user `rwnews` for deployment

**Manual steps on VPS:**
1. Add your SSH public key to `~rwnews/.ssh/authorized_keys`
2. Edit `/etc/ssh/sshd_config`: `PasswordAuthentication no`, then `systemctl restart sshd`

## 7.2 Domain & SSL

```bash
# Point A record: api.rwnews.app → VPS IP
sudo bash deploy/scripts/ssl-setup.sh api.rwnews.app
```

`deploy/nginx.conf` includes HTTP→HTTPS redirect and HSTS.

## 7.3 Nginx

```bash
sudo cp deploy/nginx.conf /etc/nginx/sites-available/rwnews
sudo ln -s /etc/nginx/sites-available/rwnews /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

## 7.4 Application

```bash
# Copy env (never commit .env)
cp .env.example /opt/rwnews/.env
# Edit secrets: SECRET_KEY, POSTGRES_PASSWORD, CORS_ORIGINS

# Install app
bash deploy/scripts/install-app.sh main
```

Gunicorn runs with 4 workers via `deploy/systemd/rwnews-api.service`.
Migrations run automatically in `install-app.sh`.

## 7.5 Database

```bash
# Production compose (localhost bind only)
docker compose -f backend/docker-compose.prod.yml up -d

# Daily backup (cron)
0 2 * * * /opt/rwnews/deploy/scripts/backup-db.sh

# Test restore
./deploy/scripts/restore-db.sh /var/backups/rwnews/rwnews_YYYYMMDD.sql.gz
```

PostgreSQL data on separate volume: `/var/lib/rwnews/postgres`

## 7.6 CI/CD Deploy

GitHub Actions workflow: `.github/workflows/deploy.yml` (manual trigger)

Required repository secrets:
| Secret | Description |
|--------|-------------|
| `DEPLOY_HOST` | VPS IP or hostname |
| `DEPLOY_USER` | `rwnews` |
| `DEPLOY_SSH_KEY` | Private SSH key |
| `DEPLOY_API_URL` | `https://api.rwnews.app` |

## Rollback

```bash
cd /opt/rwnews
git checkout <previous-tag>
./deploy/scripts/install-app.sh <tag>
cd backend && alembic downgrade -1  # if migration issue
```

Estimated rollback time: **5–10 minutes**.
