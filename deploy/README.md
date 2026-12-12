Deploy
======

One DigitalOcean droplet (Ubuntu 26.04, 512 MB, `95.85.52.215`) runs everything
behind Caddy, which handles HTTPS automatically:

| Address                             | Serves                               |
|-------------------------------------|--------------------------------------|
| `https://tessmore.nl`               | the `website/` folder                |
| `https://broekelaar.nl`             | the `broekelaar.nl/` folder          |
| `https://bevalling.broekelaar.nl`   | the family live blog (Memos)         |
| `https://broekelaar.nl/bevalling`   | redirects to the live blog           |
| `www.` of both domains              | redirect to the bare domain          |

## Updating

After pushing changes to this repository:

```
ssh root@95.85.52.215
cd /opt/tessmore && git pull && bash deploy/deploy.sh
```

The script is safe to re-run. To upgrade Memos, change `MEMOS_VERSION` and
`MEMOS_SHA256` at the top of `deploy.sh` (the checksum is in `checksums.txt`
on the Memos release page).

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

| Name        | Type  | Value          |
|-------------|-------|----------------|
| `@`         | A     | `95.85.52.215` |
| `bevalling` | A     | `95.85.52.215` |
| `www`       | CNAME | `@`            |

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

### 4. Live blog

`cat /root/memos-logins.txt` shows the two generated logins:

- **`ouders`** writes the posts and is the administrator.
- **`familie`** is one shared login to hand out to family and friends.

Then, logged in as `ouders` at `https://bevalling.broekelaar.nl`:

1. Change both passwords: your own under Settings, the `familie` one under
   Settings → Members. Pick something for `familie` that is easy to pass on.
2. In your preferences, set the default visibility of new memos to
   "Protected" (signed-in users). Memos are private by default, and `familie`
   only sees protected ones.
3. On your phone, open the site in the browser and add it to the home screen.
   Photos are attached with the attachment button in the composer.

How access works:

- Nobody sees anything without logging in, and nobody can sign up.
- Memos has no read-only role, so `familie` is made read-only with usage
  limits (`deploy/memos-config/20-limits.json`): no uploads, and at most one
  memo of one character. It can still add emoji reactions, and it can change
  its own password and display name; reset those under Settings → Members.
- `familie` gets its own reader view (`deploy/memos-theme/`): it always lands
  on the shared timeline, with no sidebar or composer, an intro text on top
  and the warm colors. The title, intro text and which accounts count as
  readers are at the top of `reader.js`; the colors are at the top of
  `reader.css`. These files depend on how Memos builds its pages, so check
  the reader view after upgrading Memos.
- A Caddy password in front of the site does not work: Memos uses the same
  browser mechanism for its own login.

## What the script sets up

- **Memory:** 1 GB swap file, memory limits on Caddy and Memos, snapd removed
  when unused. A 512 MB droplet without swap freezes when a background job
  runs it out of memory.
- **Updates:** nightly security updates, automatic reboot at 04:30 when one is
  needed, old kernels removed.
- **Weekly reboot:** Sundays at 05:00 (`/etc/cron.d/tessmore-weekly-reboot`).
- **Logs:** system journal capped at 100 MB; Caddy access logging is off.
- **SSH:** key-only, no password logins.
- **Firewall:** ufw allows 22, 80 and 443 only.
- **Backup:** daily snapshot of the Memos database in `/var/backups/memos`,
  kept for a week. Photos are not in it, and it is on the same droplet, so
  enable DigitalOcean backups too.

## Where things live on the droplet

| Path                            | What                                        |
|---------------------------------|---------------------------------------------|
| `/opt/tessmore`                 | this repository                             |
| `/srv/www/`                     | the deployed static sites                   |
| `/etc/caddy/Caddyfile`          | copied from `deploy/Caddyfile`              |
| `/opt/memos`                    | the Memos program                           |
| `/var/lib/memos`                | Memos database and photos (`assets/`)       |
| `/etc/memos/config/`            | copied from `deploy/memos-config/`          |
| `/etc/memos/secrets/`           | the initial passwords of the two accounts   |
| `/root/memos-logins.txt`        | the same initial logins, for reading        |

The files in `deploy/memos-config/` are applied on every deploy. What they set
(private access, no sign-ups, the site title, the usage limits, the two accounts and their
roles) cannot be changed in the Memos settings; change the files instead.
Passwords are the exception: they are only sent when an account is first
created, so a password changed in Memos stays changed.

The blog first ran on WriteFreely. The script removes that program but leaves
its data in `/var/lib/writefreely`; delete the folder once nothing in it
matters.

## Troubleshooting

```
systemctl status caddy memos           # are both running?
journalctl -u caddy -n 50              # certificate problems show up here
journalctl -u memos -n 50
free -m; df -h /                       # memory and disk
du -sh /var/lib/memos/assets           # how much the photos take
journalctl -k -b -1 | grep -i -E "oom|killed"   # after a freeze: was it memory?
```
