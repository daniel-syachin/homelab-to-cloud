# homelab-to-cloud

A homelab that grows the way a small company's infra would: one Proxmox box first, then Kubernetes, then AWS.
The workload is a small uptime monitor I run against public endpoints, so there is real data to keep, back up and lose.

Started November 2026. I build and run the infra myself. The Go service is written with AI help, it's not the point here.

## Status

| Stage | What | State |
|---|---|---|
| 0 | Proxmox host, backups, DNS, TLS | in progress |
| 1 | VMs: app, Postgres, monitoring | planned |
| 2 | Kubernetes | planned |
| 3 | AWS | planned |

## Layout

- `docs/adr/` architecture decisions
- `docs/decisions.md` short log of smaller decisions
- `docs/runbooks/` how to restore, rebuild, fix
- `hosts/pve01/` config from the Proxmox host (restic systemd units)
- `hosts/dns01/` Unbound config for internal DNS
- `scripts/` repo tooling (pre-commit checks)

## Constraints

Intel NUC, 16 GB RAM, one SSD. AWS budget 50 EUR/month, everything there is torn down after use. A few hours a week.

Internal addresses and account IDs are replaced with placeholders.
