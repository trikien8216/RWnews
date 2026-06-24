#!/usr/bin/env bash
# Ubuntu 22.04 LTS — initial VPS hardening + dependencies
# Usage: sudo ./setup-server.sh

set -euo pipefail

DEPLOY_USER="${DEPLOY_USER:-rwnews}"

echo "==> apt update & upgrade"
apt-get update && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y

echo "==> Install packages"
apt-get install -y \
  nginx certbot python3-certbot-nginx \
  postgresql-client redis-tools \
  ufw fail2ban git curl \
  python3.11 python3.11-venv python3-pip \
  docker.io docker-compose-plugin

echo "==> Create deploy user"
if ! id "$DEPLOY_USER" &>/dev/null; then
  useradd -m -s /bin/bash "$DEPLOY_USER"
fi

echo "==> Firewall (UFW)"
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "==> Fail2ban SSH"
cat > /etc/fail2ban/jail.local <<'EOF'
[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
bantime = 3600
EOF
systemctl enable fail2ban
systemctl restart fail2ban

echo "==> Log directories"
mkdir -p /var/log/rwnews /opt/rwnews
chown -R "$DEPLOY_USER:$DEPLOY_USER" /var/log/rwnews /opt/rwnews

echo "==> Done. Next steps:"
echo "  1. Add SSH public key to /home/$DEPLOY_USER/.ssh/authorized_keys"
echo "  2. Disable password auth in /etc/ssh/sshd_config (PasswordAuthentication no)"
echo "  3. Point domain A record to this server IP"
echo "  4. Run deploy/scripts/install-app.sh as $DEPLOY_USER"
