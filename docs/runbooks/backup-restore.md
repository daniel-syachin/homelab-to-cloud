# Backup & restore: Proxmox host

Restic → S3 `<bucket>` (eu-north-1), path `/pve01`.

## Files

- `/etc/restic/.restic.env`: repo URL, AWS keys, region (0600)
- `/etc/restic/password`: repo key (0400), copy in password manager
- `/etc/systemd/system/restic-backup.{service,timer}`: daily 03:30, backup + forget (7d/4w/6m)
- `/etc/systemd/system/restic-check.{service,timer}`: Sundays 05:00
- `/var/backups/pve-config.db`: copy of `/var/lib/pve-cluster/config.db` (source of `/etc/pve`)
- `/var/backups/pkg-manual.txt`: `apt-mark showmanual`

Backed up: `/etc`, `/root`, `/usr/local`, `/var/spool/cron/crontabs`, the two files above.

## Commands

```bash
set -a; . /etc/restic/.restic.env; set +a
restic snapshots
systemctl list-timers 'restic*'
journalctl -u restic-backup -e
restic restore latest --target /tmp/restore --include /etc/hostname
```

## Full rebuild

1. Install Proxmox from ISO, same hostname. `apt install restic`.
2. Recreate `.restic.env` and `password`.
3. Load the env (first line under Commands), then `restic restore latest --target /tmp/restore`
4. `systemctl stop pve-cluster`, copy `pve-config.db` to `/var/lib/pve-cluster/config.db`, `systemctl start pve-cluster`.
5. Copy needed files from `/tmp/restore/etc`. Don't overwrite all of `/etc`.
6. `xargs -a /tmp/restore/var/backups/pkg-manual.txt apt install -y`
7. Restore the systemd units, `daemon-reload`, enable both timers.

## Restore tests

- 2026-11-29: `/etc/hostname` from snapshot 8e7497cb, OK
