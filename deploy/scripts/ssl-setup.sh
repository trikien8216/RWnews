#!/usr/bin/env bash
# Let's Encrypt + auto-renew test
# Usage: sudo ./ssl-setup.sh api.rwnews.app

set -euo pipefail

DOMAIN="${1:?Usage: ssl-setup.sh <domain>}"

certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos -m admin@"$DOMAIN" --redirect

echo "==> Test auto-renew"
certbot renew --dry-run

echo "SSL configured for $DOMAIN"
