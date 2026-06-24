#!/usr/bin/env bash
# Kiểm tra health + crawler + disk — gửi alert qua Telegram webhook (optional)
set -euo pipefail

API_URL="${API_URL:-http://127.0.0.1:8000/health}"
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"

send_alert() {
  local msg="$1"
  echo "ALERT: $msg"
  if [[ -n "$TELEGRAM_BOT_TOKEN" && -n "$TELEGRAM_CHAT_ID" ]]; then
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
      -d "chat_id=${TELEGRAM_CHAT_ID}" \
      -d "text=$(printf '%s' "$msg" | sed 's/"/\\"/g')" >/dev/null || true
  fi
}

# Uptime / health
if ! curl -sf "$API_URL" >/tmp/rwnews_health.json; then
  send_alert "RWnews API DOWN: $API_URL"
  exit 1
fi

if grep -q '"status":"error"' /tmp/rwnews_health.json; then
  send_alert "RWnews health ERROR: $(cat /tmp/rwnews_health.json)"
fi

if grep -q '"crawler":"stale"' /tmp/rwnews_health.json; then
  send_alert "RWnews crawler STALE (>30 min): $(cat /tmp/rwnews_health.json)"
fi

# Disk usage
USED=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
if [[ "$USED" -ge "$DISK_THRESHOLD" ]]; then
  send_alert "RWnews disk usage ${USED}% (threshold ${DISK_THRESHOLD}%)"
fi

echo "All checks passed."
