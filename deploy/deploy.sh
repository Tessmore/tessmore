#!/usr/bin/env bash
# Provision and update the droplet. Safe to re-run after every `git pull`:
#
#   sudo bash deploy/deploy.sh
#
# Serves website/ on tessmore.nl, broekelaar.nl/ on broekelaar.nl, and runs
# Memos behind Caddy as the family live blog on bevalling.broekelaar.nl.
set -euo pipefail

MEMOS_VERSION="26.11.3"
MEMOS_SHA256="971f68a2ecd5ab97a42d058deec8b2e91a52eb43de7d3128b16b7b04fa5b5590"
MEMOS_HOME=/opt/memos
MEMOS_DATA=/var/lib/memos
MEMOS_LOGINS=/root/memos-logins.txt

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

# ------------------------------------------------------------------- memos
step "Memos $MEMOS_VERSION"
id memos >/dev/null 2>&1 \
    || useradd --system --home-dir "$MEMOS_DATA" --shell /usr/sbin/nologin memos
install -d -o memos -g memos -m 750 "$MEMOS_DATA"

if [ "$(cat "$MEMOS_HOME/VERSION" 2>/dev/null || true)" != "$MEMOS_VERSION" ]; then
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/memos.tar.gz" \
        "https://github.com/usememos/memos/releases/download/${MEMOS_VERSION}/memos_${MEMOS_VERSION}_linux_amd64.tar.gz"
    echo "$MEMOS_SHA256  $tmp/memos.tar.gz" | sha256sum -c -
    tar -xzf "$tmp/memos.tar.gz" -C "$tmp"
    systemctl stop memos 2>/dev/null || true
    install -d "$MEMOS_HOME"
    install -m 755 "$tmp/memos" "$MEMOS_HOME/memos"
    echo "$MEMOS_VERSION" > "$MEMOS_HOME/VERSION"
    rm -rf "$tmp"
fi

# Memos applies /etc/memos/config at startup: private instance, no sign-ups,
# and the two accounts. Passwords are only sent when an account is created, so
# changing one in the Memos settings sticks.
install -d -m 755 /etc/memos /etc/memos/config
install -d -o root -g memos -m 750 /etc/memos/secrets
new_logins=0
for account in ouders familie; do
    if [ ! -f "/etc/memos/secrets/$account" ]; then
        (umask 027; openssl rand -hex 8 > "/etc/memos/secrets/$account")
        chgrp memos "/etc/memos/secrets/$account"
        new_logins=1
    fi
done
if [ "$new_logins" -eq 1 ]; then
    (umask 077; {
        echo "url: https://bevalling.broekelaar.nl"
        echo "ouders (writes posts, admin): $(cat /etc/memos/secrets/ouders)"
        echo "familie (shared reader login): $(cat /etc/memos/secrets/familie)"
    } > "$MEMOS_LOGINS")
    echo "Initial logins written to $MEMOS_LOGINS"
fi
# Applied one file at a time: the limits name the familie account, and Memos
# refuses them (and would refuse to start) until that account exists.
systemctl stop memos 2>/dev/null || true
# The reader view for the family login; the config pulls these two files in.
install -d -m 755 /etc/memos/theme
install -m 644 "$DEPLOY_DIR"/memos-theme/reader.css "$DEPLOY_DIR"/memos-theme/reader.js /etc/memos/theme/
for file in 10-base.json 20-limits.json; do
    install -m 644 "$DEPLOY_DIR/memos-config/$file" "/etc/memos/config/$file"
    runuser -u memos -- "$MEMOS_HOME/memos" config apply --data "$MEMOS_DATA" >/dev/null
done

install -m 644 "$DEPLOY_DIR/memos.service" /etc/systemd/system/memos.service
systemctl daemon-reload
systemctl enable -q memos
systemctl restart memos

cat > /etc/cron.daily/memos-backup <<EOF
#!/bin/sh
# Keep a week of consistent database snapshots. Photos live in
# $MEMOS_DATA/assets and are not copied here: that would double their disk use.
set -e
dir=/var/backups/memos
install -d -m 700 "\$dir"
sqlite3 "$MEMOS_DATA/memos_prod.db" ".backup '\$dir/memos-\$(date +%F).db'"
find "\$dir" -name 'memos-*.db' -mtime +7 -delete
EOF
chmod 755 /etc/cron.daily/memos-backup

# ------------------------------------------------------- retire writefreely
# The blog moved from WriteFreely to Memos. Remove the program but leave its
# data in /var/lib/writefreely; delete that by hand once nothing in it matters.
if [ -e /etc/systemd/system/writefreely.service ]; then
    step "Retiring WriteFreely"
    systemctl disable -q --now writefreely 2>/dev/null || true
    rm -rf /etc/systemd/system/writefreely.service /etc/cron.daily/writefreely-backup /opt/writefreely
    systemctl daemon-reload
fi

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
systemctl is-active caddy memos || true
free -m | sed -n '1,3p'
df -h / | sed -n '2p'
