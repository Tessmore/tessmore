#!/usr/bin/env bash
# Provision and update the droplet. Safe to re-run after every `git pull`:
#
#   sudo bash deploy/deploy.sh
#
# Serves website/ on tessmore.nl, broekelaar.nl/ on broekelaar.nl, and runs
# WriteFreely behind Caddy so the blog lives at broekelaar.nl/bevalling/.
set -euo pipefail

WF_VERSION="0.17.3"
WF_SHA256="207d1e4b7f8629c6b45c1da00b37ada910e28f1331ecce60dd82cb2ec78cf8b1"
# WriteFreely gives a user's first blog the username as its address, so this
# name is what puts the blog at broekelaar.nl/bevalling/.
WF_ADMIN_USER="bevalling"
WF_HOME=/opt/writefreely
WF_DATA=/var/lib/writefreely
WF_CREDENTIALS=/root/writefreely-admin.txt

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEPLOY_DIR="$REPO_DIR/deploy"

[ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo bash deploy/deploy.sh" >&2; exit 1; }

step() { printf '\n==> %s\n' "$*"; }

# ---------------------------------------------------------------- packages
step "Packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq --no-install-recommends \
    ca-certificates cron curl gnupg openssl rsync sqlite3 ufw unattended-upgrades

if [ ! -f /etc/apt/sources.list.d/caddy-stable.list ]; then
    # Ubuntu's own caddy package is years behind; use Caddy's official repository.
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
        | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' \
        > /etc/apt/sources.list.d/caddy-stable.list
    chmod o+r /usr/share/keyrings/caddy-stable-archive-keyring.gpg /etc/apt/sources.list.d/caddy-stable.list
    apt-get update -q
fi
apt-get install -yq caddy

# snapd idles at tens of MB and spikes during refreshes; drop it when unused.
if command -v snap >/dev/null && [ "$(snap list 2>/dev/null | wc -l)" -le 1 ]; then
    apt-get purge -yq snapd
fi

# ------------------------------------------------------------------ memory
step "Swap and kernel settings"
if ! swapon --show --noheadings | grep -q .; then
    fallocate -l 1G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile >/dev/null
    swapon /swapfile
fi
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab

cat > /etc/sysctl.d/90-tessmore.conf <<'EOF'
# Prefer RAM, but use swap before the OOM killer has to act.
vm.swappiness = 20
# If the kernel does lock up, reboot after 10s instead of hanging forever.
kernel.panic = 10
kernel.panic_on_oops = 1
EOF
sysctl -q --system

# -------------------------------------------------------------------- logs
step "Log limits"
install -d /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/90-tessmore.conf <<'EOF'
[Journal]
SystemMaxUse=100M
MaxRetentionSec=1month
EOF
systemctl restart systemd-journald

# ----------------------------------------------------------------- updates
step "Automatic security updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
cat > /etc/apt/apt.conf.d/52tessmore-unattended-upgrades <<'EOF'
Unattended-Upgrade::Origins-Pattern:: "site=dl.cloudsmith.io";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:30";
EOF
cat > /etc/cron.d/tessmore-weekly-reboot <<'EOF'
# Blunt safety net against slow leaks: reboot every Sunday at 05:00.
0 5 * * 0 root /usr/sbin/shutdown -r now
EOF

# --------------------------------------------------------------------- ssh
step "SSH"
if [ -s /root/.ssh/authorized_keys ]; then
    # 00- so it wins over cloud-init's 50-cloud-init.conf (first match applies).
    cat > /etc/ssh/sshd_config.d/00-tessmore.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
    sshd -t
    systemctl try-reload-or-restart ssh
else
    echo "WARNING: /root/.ssh/authorized_keys is empty; leaving password login enabled." >&2
fi

# ---------------------------------------------------------------- firewall
step "Firewall"
ufw allow 22/tcp >/dev/null
ufw allow 80/tcp >/dev/null
ufw allow 443/tcp >/dev/null
ufw allow 443/udp >/dev/null
ufw --force enable >/dev/null

# ------------------------------------------------------------- writefreely
step "WriteFreely $WF_VERSION"
id writefreely >/dev/null 2>&1 \
    || useradd --system --home-dir "$WF_DATA" --shell /usr/sbin/nologin writefreely
install -d -o writefreely -g writefreely -m 750 "$WF_DATA" "$WF_DATA/keys"

wf_upgraded=0
if [ "$(cat "$WF_HOME/VERSION" 2>/dev/null || true)" != "$WF_VERSION" ]; then
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/wf.tar.gz" \
        "https://github.com/writefreely/writefreely/releases/download/v${WF_VERSION}/writefreely_${WF_VERSION}_linux_amd64.tar.gz"
    echo "$WF_SHA256  $tmp/wf.tar.gz" | sha256sum -c -
    tar -xzf "$tmp/wf.tar.gz" -C "$tmp"
    systemctl stop writefreely 2>/dev/null || true
    install -d "$WF_HOME"
    rsync -a --delete --no-owner --no-group --exclude keys "$tmp/writefreely/" "$WF_HOME/"
    echo "$WF_VERSION" > "$WF_HOME/VERSION"
    rm -rf "$tmp"
    wf_upgraded=1
fi

# The config is only seeded once, so changes made in the admin panel survive.
[ -f "$WF_DATA/config.ini" ] \
    || install -o writefreely -g writefreely -m 640 "$DEPLOY_DIR/writefreely.ini" "$WF_DATA/config.ini"

wf() {
    (cd "$WF_DATA" && runuser -u writefreely -- "$WF_HOME/writefreely" -c "$WF_DATA/config.ini" "$@")
}

[ -n "$(ls -A "$WF_DATA/keys")" ] || wf keys generate

if [ ! -f "$WF_DATA/writefreely.db" ]; then
    wf db init
    password="$(openssl rand -hex 12)"
    wf user create --admin "$WF_ADMIN_USER:$password"
    (umask 077; printf 'url: https://broekelaar.nl/login\nusername: %s\npassword: %s\n' \
        "$WF_ADMIN_USER" "$password" > "$WF_CREDENTIALS")
    echo "Admin login written to $WF_CREDENTIALS"
elif [ "$wf_upgraded" -eq 1 ]; then
    wf db migrate
fi

install -m 644 "$DEPLOY_DIR/writefreely.service" /etc/systemd/system/writefreely.service
systemctl daemon-reload
systemctl enable -q writefreely
systemctl restart writefreely

cat > /etc/cron.daily/writefreely-backup <<EOF
#!/bin/sh
# Keep a week of consistent database snapshots next to a copy of the keys.
set -e
dir=/var/backups/writefreely
install -d -m 700 "\$dir"
sqlite3 "$WF_DATA/writefreely.db" ".backup '\$dir/writefreely-\$(date +%F).db'"
cp -a "$WF_DATA/keys" "$WF_DATA/config.ini" "\$dir/"
find "\$dir" -name 'writefreely-*.db' -mtime +7 -delete
EOF
chmod 755 /etc/cron.daily/writefreely-backup

# ------------------------------------------------------------------- sites
step "Static sites"
install -d /srv/www/tessmore.nl /srv/www/broekelaar.nl
rsync -a --delete --no-owner --no-group --chmod=D755,F644 --exclude README.md \
    "$REPO_DIR/website/" /srv/www/tessmore.nl/
rsync -a --delete --no-owner --no-group --chmod=D755,F644 \
    "$REPO_DIR/broekelaar.nl/" /srv/www/broekelaar.nl/

# ------------------------------------------------------------------- caddy
step "Caddy"
caddy validate --adapter caddyfile --config "$DEPLOY_DIR/Caddyfile" >/dev/null
install -m 644 "$DEPLOY_DIR/Caddyfile" /etc/caddy/Caddyfile
install -d /etc/systemd/system/caddy.service.d
cat > /etc/systemd/system/caddy.service.d/90-tessmore.conf <<'EOF'
[Service]
Restart=on-failure
RestartSec=5
MemoryHigh=120M
MemoryMax=200M
EOF
systemctl daemon-reload
systemctl enable -q caddy
systemctl reload caddy 2>/dev/null || systemctl restart caddy

# ------------------------------------------------------------------ report
step "Status"
sleep 2
systemctl is-active caddy writefreely || true
free -m | sed -n '1,3p'
df -h / | sed -n '2p'
