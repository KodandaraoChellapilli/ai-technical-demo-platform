# Deployment & Testing Runbook

**Status: PLANNED** — these are the intended procedures for a stack that does not exist yet (see [`PLAN.md`](PLAN.md) for current status). Sections are explicitly labeled **Planned** vs. **Verified**; nothing in this document should be read as "this has been run and confirmed working" unless labeled Verified. As of this writing, every section is Planned.

---

## 1. Prerequisites (Planned)

- Docker Desktop (or Docker Engine + Compose plugin) — required for local Postgres/Redis/sandbox execution.
- Node.js 20+ and npm/pnpm for the frontend.
- Python 3.11+ and Poetry (or pip + venv) for the backend/agents.
- An LLM provider API key (Anthropic and/or OpenAI) for any agent-related work — not required to run the frontend/backend skeleton alone.

## 2. Local Development (Planned)

```bash
git clone <repo-url>
cd ai-technical-demo-platform
cp .env.example .env     # fill in real values locally; never commit .env
```

## 3. Environment Setup (Planned)

- Populate `.env` from `.env.example` (see root [`.env.example`](../.env.example) for the full variable table, also documented in [`README.md`](../README.md)).
- Secrets are local-only for development; staging/production secret storage is **not yet decided** (see [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §4).

## 4. Docker Compose (Planned)

```bash
docker-compose up -d postgres redis object-storage
```
Brings up the data-layer dependencies. The backend/frontend/worker services are added to `docker-compose.yml` as they are implemented (Phase 1 onward per [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md)) — do not assume all services exist in the compose file until those tickets are complete.

## 5. Database Migrations (Planned)

```bash
cd backend
alembic upgrade head
```
Run after `TICKET-0103` (initial migration) exists. Migrations must have both an `upgrade` and a tested `downgrade` path.

## 6. Backend Startup (Planned)

```bash
cd backend
uvicorn app.main:app --reload --port 8000
```

## 7. Frontend Startup (Planned)

```bash
cd frontend
npm install
npm run dev
```

## 8. Worker Startup (Planned)

```bash
cd backend
celery -A app.workers.celery_app worker --loglevel=info
```

## 9. Unit Tests (Planned)

```bash
cd backend
pytest tests/unit
```
```bash
cd frontend
npm run test
```
No unit test suite exists yet. First unit tests land alongside Phase 1 foundation tickets.

## 10. Integration Tests (Planned)

```bash
cd backend
pytest tests/integration
```
Integration tests require a running Postgres/Redis (via Compose) and, for execution-related tests, Docker-in-Docker or Docker socket access for sandbox provisioning.

## 11. End-to-End Tests (Planned)

```bash
cd frontend
npx playwright test
```
The canonical E2E scenario is the full Docker-on-Ubuntu MVP journey: create tutorial → approve plan → execute → review recording/narration/docs → QA → final approval → download bundle (see `TICKET-1202`).

## 12. Agent Evaluations (Planned)

```bash
cd ai
pytest evaluation/
```
Fixture-based evaluations defined in `ai/evaluation/`, including:
- Research Agent grounding check (every claim traces to a real returned source).
- Planning Agent schema-conformance check.
- QA Agent "catches a deliberately planted failing step" check (see `TICKET-1101`) — this is the single most important agent evaluation in the suite, since it directly tests the product's core verification promise.

## 13. MCP Testing (Planned)

Each MCP server under `mcp_servers/` ships its own test suite exercising its tool contracts in isolation (mocked upstream dependencies where appropriate, e.g., a fixture HTML page for the Research MCP server rather than live internet access in CI).

## 14. Sandbox Testing (Planned)

Dedicated isolation tests under `tests/security/` (see `TICKET-1303`) verify: no host filesystem access, no reachability to the internal app network, CPU/memory limits enforced, timeout kills a hung process. These tests must run against a real Docker sandbox, not a mock, since the entire point is verifying the isolation boundary actually holds.

## 15. Recording Testing (Planned)

Verify screenshot/recording artifact counts match executed step counts for a fixture tutorial run (see `TICKET-0801`/`TICKET-0802`).

## 16. Narration Testing (Planned)

Verify subtitle timing alignment against known audio fixture duration (see `TICKET-0901`); verify regeneration failure preserves the prior-good artifact (see `TICKET-0902`).

## 17. QA Testing (Planned)

Covered by Agent Evaluations (§12) and `TICKET-1101`/`TICKET-1102`.

## 18. Staging Deployment (Not Yet Decided)

Target platform for staging is **not yet decided** — no cloud provider, Kubernetes manifests, or managed-service names should be assumed until recorded as an ADR in [`planning/decisions/`](decisions/).

## 19. Production Deployment (Not Yet Decided)

Same caveat as §18. This section will be filled in with concrete, verified steps once a target platform is chosen and a staging deployment has actually succeeded.

## 20. Monitoring (Planned)

- OpenTelemetry traces viewable via whatever backend the eventual deployment target provides (e.g., a self-hosted Jaeger instance in Docker Compose for local/staging).
- Langfuse dashboard for agent-specific observability (self-hosted or managed — decision deferred).

## 21. Backup (Not Yet Decided)

Postgres backup strategy (pg_dump schedule vs. managed-service automated backups) depends on the staging/production deployment decision (§18–19) and is not specified yet.

## 22. Rollback (Not Yet Decided)

Depends on the deployment platform decision. At minimum, Alembic's `downgrade` path must be tested for every migration (see §5), so a schema rollback is always possible independent of the infrastructure decision.

## 23. Troubleshooting (Planned — to grow organically)

This section is intentionally empty of specific entries right now — fabricating troubleshooting steps for a system that doesn't exist yet would be misleading. Populate it with real, encountered issues and their actual fixes as development proceeds.
