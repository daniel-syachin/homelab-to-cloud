# ADR-0001: Product: external uptime monitoring

Status: accepted, 2026-11-23

## Context

The infra needs something real to run. It should produce real data, have no external users, need no inbound endpoint from home, keep state that hurts to lose, and include a queue. Limits: a few hours a week, one NUC with 16 GB, AWS up to 50 EUR a month.

## Decision

A Go service that probes public endpoints: HTTP status and latency, TLS expiry, DNS.
Pipeline: scheduler, queue, worker pool, Postgres for check history, alerting.

## Alternatives

- Webhook relay / event hub for my own infra. Too few real events from one server.
- Open-data collector. Kept as a possible second service later (batch jobs, freshness SLO).

## Consequences

- Real data, volume I control, outbound traffic only.
- Check history in Postgres makes backups, retention, partitioning and restore tests actual requirements.
- The queue gives me backpressure, retries and something to break on purpose. On AWS, workers can run in several regions.
- Public endpoints only, low frequency, identifiable User-Agent.
- Uptime monitoring is a common product idea. That's fine, the infra is what I'm showing.
