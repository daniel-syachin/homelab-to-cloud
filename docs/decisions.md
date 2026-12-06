# Decision log

Small decisions, newest at the bottom. The bigger ones get an ADR in `adr/`.
Each entry: what I decided, why, what I rejected. Where I got something wrong on the way, I kept it.

## D-001 Proxmox host filesystem: ext4 + LVM-thin

2026-11-21, stage 0

One NUC, one SSD, 16 GB RAM, Proxmox VE 9. I wanted something boring and easy to recover after a crash. Checksums for data would be nice, not required.

Decision: ext4 with the installer's default LVM-thin pool for guests.

Why: well known, `fsck` works, lowest RAM and SSD wear. Guests are restored from backup, and real data will live elsewhere later.

Rejected:
- ZFS: ARC eats RAM, copy-on-write wears the SSD more. On one disk it detects corruption but can only repair it with `copies=2`, which halves the space.
- Btrfs: still a technology preview in Proxmox.
- XFS: no gain here, and it can't be shrunk.

What I got wrong first: I thought ZFS on a single disk gives no benefit at all. It does detect corruption, the second disk is only needed to repair it. I also assumed data checksums are an industry default. They are not: ext4, XFS, NTFS and APFS checksum metadata only.

Accepted risk: no detection of silent corruption on the host. Revisit when there is a second node or separate storage.

## D-002 Host address and name

2026-11-21, stage 0. Name superseded by D-008 and D-011.

DHCP reservation on the router for the NUC's MAC, the same IP set statically in Proxmox. Hostname `pve01`: role plus two digits, so `pve02` fits later. `nuc` was rejected because it names the hardware, not the role.

First FQDN was `pve01.fritz.box`, the router's local domain. Problem I noticed later: no trusted TLS certs for that domain. `.local` was never an option because of mDNS.

Known downside: two sources of truth (router and host). A router reset loses the reservation.

## D-003 Host hardening baseline

2026-11-22, stage 0

- no-subscription repos, full upgrade
- separate admin user with 2FA, root only via sudo
- root SSH login disabled, key-only SSH
- SSD SMART: 71.6 TB written of 300 TB rated, so wear is fine

At this point there were no backups at all. A vzdump job existed, but it covers guests, not the host config (`/etc/pve`, `/etc/network`). A backup on the same disk would not count anyway. Fixed in D-007.

## D-004 Product constraints

2026-11-23

The product is there to give the infra something real to run. Constraints:
- no external users, traffic only from my own systems
- nothing exposed to the internet from home
- one core service, a second only if it adds new problems
- a database that would hurt to lose, filled with real data, not synthetic

Rejected: a webhook relay / event hub. One server simply doesn't produce enough events.

## D-005 Product: external uptime monitoring

2026-11-23, see [ADR-0001](adr/0001-product.md)

Probe public HTTP/TLS/DNS endpoints: scheduler, queue, workers, Postgres, alerting. Outbound only. 200 targets every 30 s is about 576k checks a day, enough to make storage and retention real problems. Public endpoints only, low frequency, honest User-Agent.

## D-006 VM distro: Rocky Linux 10

2026-11-23, stage 1

I want the Red Hat stack: dnf, SELinux enforcing, firewalld. Rocky gives about 10 years of support, and I decide when to do major upgrades.

My first pick was Fedora. The problem is the ~13-month lifecycle: a major upgrade every year, and the distro Postgres jumps a major version with it, which means a data migration on someone else's schedule. Regular upgrades are good; forced ones coupled to the database are not.

Rejected: Ubuntu (I prefer the RH stack), Alpine (made for containers, too minimal for VMs).

Stage 1 VMs: `app01` (Go service), `db01` (Postgres, queue with `SKIP LOCKED` to start), `mon01` (Prometheus, Grafana).

## D-007 Offsite backups: restic to S3

2026-11-23

The host is cattle: reinstall Proxmox from ISO, restore config. Guests are covered by vzdump. A daily systemd timer runs restic to S3 with client-side encryption and retention 7 daily / 4 weekly / 6 monthly.

Rejected: full disk images to S3 (offline, full size every time, manual).

Restore testing: one full restore now, one later as an incident drill. Two tests can miss something that breaks in between, so a weekly `restic check` runs too, plus an alert if the last snapshot is older than 36 h once Prometheus exists.

Runbook: [backup-restore](runbooks/backup-restore.md).

## D-008 TLS: own domain and Let's Encrypt DNS-01

2026-11-23

Wildcard `*.lab.syachin.work` from Let's Encrypt via DNS-01, so nothing has to be reachable from the internet. A wildcard also keeps internal hostnames out of Certificate Transparency logs.

The domain is on Cloudflare, so DNS-01 runs against the Cloudflare API. The token is limited to DNS edit on this zone and to my IP. It can't be limited to the subdomain, so a leaked token could change the apex records, mail included. Accepted for now. Moving `lab.` to Route 53 is postponed to the AWS stage.

No public A records with private IPs. Internal names resolve only inside (D-011).

Rejected: self-signed certs, a private CA for now. A private CA may come back for mTLS inside Kubernetes.

## D-009 Backup bucket in eu-north-1

2026-11-29

Moved the bucket from Frankfurt to Stockholm because it is a bit cheaper. Latency doesn't matter for a nightly backup, and the data stays in the EU.

## D-010 Restic password copy

2026-11-29

The repo password lives on the host (root, 0400) and in my password manager. Without the second copy, losing the host would also lose the backup.

Side fix: my first IAM policy put bucket and object actions in one statement. `ListBucket` needs the bucket ARN, `GetObject`/`PutObject` need `bucket/*`, so I split it.

## D-011 Internal DNS: Unbound in an LXC

2026-11-29

Unbound in a Debian 13 container (`dns01`) on pve01 answers for `lab.syachin.work` and forwards everything else to the router. Config: [lab.conf](../hosts/dns01/unbound/lab.conf).

Rejected: the router (can't serve records for my own domain), `/etc/hosts` on each client (doesn't scale).

Clients use dns01 manually first. The router's DHCP will hand it out only after it has run stable for a while, because it becomes a single point of failure for home DNS.

I renamed the host to `pve01.lab.syachin.work` before creating any guests. Renaming a Proxmox node later, especially in a cluster, is painful.

## D-012 Wildcard cert: certbot on pve01

2026-12-06

`*.lab.syachin.work` from Let's Encrypt, DNS-01 via the Cloudflare API. The built-in Proxmox ACME client doesn't accept wildcard names, so I use certbot from Debian with the Cloudflare plugin. A deploy hook ([10-pveproxy.sh](../hosts/pve01/letsencrypt/10-pveproxy.sh)) copies the cert into pveproxy and restarts it. `certbot.timer` renews it. Runbook: [tls-certificate.md](runbooks/tls-certificate.md).

Rejected for now: a separate container that issues the cert and pushes it to Proxmox over the API. Cleaner, but too much for one consumer. I'll revisit it when more hosts need the cert.

The API token is scoped to DNS edit on this zone, but has no IP filter because my home IP changes. If it leaks, someone can change any record in the zone. The real fix is a separate zone for `lab.` with its own credentials, which I'll do when I move DNS work to AWS.

Let's Encrypt no longer sends expiry emails, so I need my own alert. It comes with Prometheus.

Gotcha: certbot 4.0 runs hooks from `renewal-hooks/deploy/` only on `renew`, not on the first `certonly`. I ran the hook by hand once, then checked the full path with `certbot renew --dry-run --run-deploy-hooks`.
