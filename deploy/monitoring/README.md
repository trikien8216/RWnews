# Monitoring Setup

## 8.1 Uptime (UptimeRobot / Better Uptime)

1. Tạo monitor **HTTP(s)** → `https://api.rwnews.app/health`
2. Interval: **5 minutes**
3. Alert contacts: Email + Telegram

Expected response contains `"status":"ok"` or `"status":"degraded"`.

## 8.2 Application metrics

- Response time: logged mỗi request (`response_time_ms` trong JSON log)
- Error rate: `GET /api/v1/admin/dashboard` (JWT) → `metrics.error_rate_percent`

```bash
TOKEN=$(curl -s -X POST https://api.rwnews.app/api/v1/auth/token \
  -d "username=admin&password=SECRET" | jq -r .access_token)
curl -H "Authorization: Bearer $TOKEN" https://api.rwnews.app/api/v1/admin/dashboard
```

## 8.3 Crawler alerts

Cron mỗi 10 phút trên VPS:

```cron
*/10 * * * * /opt/rwnews/deploy/scripts/check-alerts.sh >> /var/log/rwnews/alerts.log 2>&1
```

Alerts:
- `crawler_stale` — không chạy > 30 phút
- `no_articles_last_hour` — 0 bài mới trong 1 giờ

## 8.4 Disk & logs

- Logrotate: `deploy/logrotate/rwnews` (đã cài qua `install-app.sh`)
- Disk alert: trong `check-alerts.sh` (threshold 80%)

## GitHub Actions uptime ping

Workflow `.github/workflows/uptime.yml` ping `/health` mỗi 5 phút khi bật secrets `UPTIME_API_URL`.
