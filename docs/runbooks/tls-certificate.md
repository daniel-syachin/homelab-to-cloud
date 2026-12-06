# TLS certificate: *.lab.syachin.work

Let's Encrypt wildcard via DNS-01 on Cloudflare, issued by certbot on pve01, served by pveproxy (:8006).
Why not the built-in Proxmox ACME: it doesn't take wildcard domains.

## Files

- `/etc/letsencrypt/cloudflare.ini`: Cloudflare API token (0600). Token: Zone > DNS > Edit, this zone only. No IP filter (dynamic home IP), so treat it as a secret that can change all of syachin.work.
- `/etc/letsencrypt/live/lab.syachin.work/`: current cert and key
- `/etc/letsencrypt/renewal/lab.syachin.work.conf`: renewal settings
- `/etc/letsencrypt/renewal-hooks/deploy/10-pveproxy.sh`: copies cert into `/etc/pve/local/pveproxy-ssl.{pem,key}`, restarts pveproxy
- `certbot.timer` (Debian package): runs `certbot renew` twice a day, renews ~30 days before expiry

The first `certonly` does not run the deploy hook (certbot runs that folder only on `renew`), so after a new issue run it by hand, see Rebuild.

All of it is under `/etc`, so it is in the restic backup.

## Check

```bash
systemctl list-timers certbot.timer
certbot certificates
journalctl -u certbot -e
openssl s_client -connect pve01.lab.syachin.work:8006 -servername pve01.lab.syachin.work </dev/null 2>/dev/null \
  | openssl x509 -noout -subject -issuer -enddate
```

## Renewal test

```bash
certbot renew --dry-run --run-deploy-hooks   # staging CA, then runs the hook with the live cert
```

## When renewal fails

Look at `journalctl -u certbot` and `/var/log/letsencrypt/letsencrypt.log`. Usual suspects: token revoked or expired (403), Cloudflare API down, rate limits.
Fix, then `certbot renew`.
Let's Encrypt no longer sends expiry emails, so nothing warns about this until monitoring exists.

## Roll back to the self-signed cert

```bash
pvenode cert delete 1    # removes pveproxy-ssl.*, restarts pveproxy
```

## Rebuild

Restore `/etc/letsencrypt` from restic, `apt install certbot python3-certbot-dns-cloudflare`, run the hook once:

```bash
RENEWED_LINEAGE=/etc/letsencrypt/live/lab.syachin.work /etc/letsencrypt/renewal-hooks/deploy/10-pveproxy.sh
```
