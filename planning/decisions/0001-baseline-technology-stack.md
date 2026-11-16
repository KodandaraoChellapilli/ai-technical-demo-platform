# ADR-0001: Baseline Technology Stack

## Status

Accepted.

## Context

The project needed a concrete, consistent technology baseline before any implementation could start, covering frontend, backend, AI orchestration, data, automation, integration, background processing, testing, observability, and storage. The master project instruction proposed a specific stack and asked for it to be treated as a baseline, with justification, alternatives, and anything deferrable documented rather than accepted uncritically.

## Decision

Adopt: Next.js + TypeScript + Tailwind (frontend); Python + FastAPI + Pydantic (backend); LangGraph + provider-abstracted Claude/GPT (AI orchestration); PostgreSQL + pgvector + Redis (data); Playwright + Docker + FFmpeg (automation); Python MCP SDK (integration); Celery + Redis (background processing); Pytest + Playwright + agent evaluations (testing); OpenTelemetry + Langfuse (observability); S3-compatible object storage.

## Alternatives Considered

| Option | Pros | Cons | Why not chosen |
|---|---|---|---|
| Node/NestJS backend + separate Python agent service | Single language across backend+frontend | Adds a network boundary and duplicated schemas between API and agent layers for an MVP that doesn't need it | Rejected for MVP; Python-native backend keeps agent integration direct |
| Dedicated vector database (Pinecone/Qdrant) instead of pgvector | Purpose-built vector search at scale | Extra operational surface, unneeded at MVP data volume | Deferred — revisit only if pgvector demonstrably can't keep up |
| Temporal instead of Celery+LangGraph checkpoints | Stronger workflow durability guarantees | Significant operational complexity for an MVP | Deferred — revisit if workflow durability needs outgrow Celery+LangGraph |
| gVisor/Firecracker microVMs instead of plain Docker | Stronger isolation than standard containers | Unneeded operational complexity before a demonstrated need | Deferred — can be layered under Docker later if required |

## Consequences

- All subsequent implementation tickets in [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md) are scoped against this stack.
- Any future change to this baseline requires a new ADR superseding this one, per [`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) rule 9 — no silent substitution.

## Related Documents

[`../TRD.md`](../TRD.md) §1–17, [`../PLAN.md`](../PLAN.md) §8, [`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) §2–3.
