Deploy
======

One DigitalOcean droplet (Ubuntu 26.04, 512 MB, `95.85.52.215`) runs everything
behind Caddy, which handles HTTPS automatically:

| Address                          | Serves                                |
|----------------------------------|---------------------------------------|
| `https://tessmore.nl`            | the `website/` folder                 |
| `https://broekelaar.nl`          | the `broekelaar.nl/` folder           |
| `https://broekelaar.nl/bevalling/` | the WriteFreely blog                |
| `www.` of both domains           | redirect to the bare domain           |

WriteFreely cannot run under a sub-path, so it owns the whole of broekelaar.nl
and the blog's alias is `bevalling`. Files that exist in the `broekelaar.nl/`
folder win; every other request goes to WriteFreely.

## Updating

After pushing changes to this repository:

```
ssh root@95.85.52.215
cd /opt/tessmore && git pull && bash deploy/deploy.sh
```

The script is safe to re-run. To upgrade WriteFreely, change `WF_VERSION` and
`WF_SHA256` at the top of `deploy.sh`.

## Setting up from scratch

### 1. DigitalOcean firewall

Inbound: SSH (TCP 22), HTTP (TCP 80) and HTTPS (TCP 443) from all IPv4/IPv6.
Without 80 and 443 Caddy cannot get certificates.

### 2. DNS

**tessmore.nl** (DNS at DigitalOcean, Networking → Domains):

| Name  | Type | Value          |
|-------|------|----------------|
| `@`   | A    | `95.85.52.215` |
| `www` | A    | `95.85.52.215` |

**broekelaar.nl** (DNS at TransIP; keep the TransIP nameservers, the email
forwarding for `fam@broekelaar.nl` depends on them):

| Name  | Type  | Value          |
|-------|-------|----------------|
| `@`   | A     | `95.85.52.215` |
| `www` | CNAME | `@`            |

There must be no `@` AAAA record pointing elsewhere. Leave the MX, SPF,
`_dmarc`, `_domainkey`, `autoconfig` and `autodiscover` records untouched:
those are the email.

### 3. Deploy

The droplet needs your SSH key for root; the script then disables password
logins.

```
ssh root@95.85.52.215
apt-get update && apt-get install -y git
git clone https://github.com/Tessmore/tessmore.git /opt/tessmore
bash /opt/tessmore/deploy/deploy.sh
```

### 4. Blog

1. `cat /root/writefreely-admin.txt` shows the generated admin login.
2. Log in at `https://broekelaar.nl/login`.
3. Open the blog's Customize page and under Publicity choose
   "Password-protected", with a password for family and friends.

Until step 3 the blog is private and shows a 404 to visitors.

WriteFreely does not host photos; posts embed images by URL. Photos placed in
the `broekelaar.nl/` folder are served by Caddy, but are public to anyone who
has the URL.

## What the script sets up

- **Memory:** 1 GB swap file, memory limits on Caddy and WriteFreely, snapd
  removed when unused. A 512 MB droplet without swap freezes when a background
  job runs it out of memory.
- **Updates:** nightly security updates, automatic reboot at 04:30 when one is
  needed, old kernels removed.
- **Weekly reboot:** Sundays at 05:00 (`/etc/cron.d/tessmore-weekly-reboot`).
- **Logs:** system journal capped at 100 MB; Caddy access logging is off.
- **SSH:** key-only, no password logins.
- **Firewall:** ufw allows 22, 80 and 443 only.
- **Backup:** daily WriteFreely database snapshot, keys and config in
  `/var/backups/writefreely`, kept for a week. This is on the same droplet, so
  enable DigitalOcean backups too.

## Where things live on the droplet

| Path                               | What                                     |
|------------------------------------|------------------------------------------|
| `/opt/tessmore`                    | this repository                          |
| `/srv/www/`                        | the deployed static sites                |
| `/etc/caddy/Caddyfile`             | copied from `deploy/Caddyfile`           |
| `/opt/writefreely`                 | WriteFreely program files                |
| `/var/lib/writefreely`             | blog database, keys and `config.ini`     |
| `/root/writefreely-admin.txt`      | admin login                              |

`config.ini` is copied from `deploy/writefreely.ini` only on the first run, so
later edits to that file in the repository do not reach an existing install.

## Troubleshooting

```
systemctl status caddy writefreely     # are both running?
journalctl -u caddy -n 50              # certificate problems show up here
journalctl -u writefreely -n 50
free -m; df -h /                       # memory and disk
journalctl -k -b -1 | grep -i -E "oom|killed"   # after a freeze: was it memory?
```
