# AI-Powered Technical Demo Automation Platform

> **Status: Engineering foundation.** This repository currently contains the complete planning, architecture, and documentation foundation for the platform. **No application code has been implemented yet.** See [`planning/PLAN.md`](planning/PLAN.md) for exactly what exists vs. what is planned.

![Status](https://img.shields.io/badge/status-planning_foundation-F59E0B)
![Python](https://img.shields.io/badge/Python-FastAPI-009688?logo=fastapi&logoColor=white)
![Next.js](https://img.shields.io/badge/Next.js-TypeScript-000000?logo=nextdotjs&logoColor=white)
![LangGraph](https://img.shields.io/badge/LangGraph-agents-7C3AED)
![License](https://img.shields.io/badge/license-MIT-blue)

## What exists today

| Area | State |
|---|---|
| Product and technical design | 11 documents in `planning/`: PRD, TRD, app flow, UI/UX brief, backend schema, API spec, security, AI guardrails, tickets, runbook, master plan |
| Architecture | 5 Mermaid diagrams (system, agent workflow, tutorial lifecycle, database ERD, deployment) and 2 accepted ADRs |
| Local infrastructure | `docker-compose.yml` defines Postgres, Redis and MinIO only. The app services are not defined yet |
| Application code | **None yet.** `frontend/`, `backend/`, `ai/` and `mcp_servers/` contain placeholder folders |

## Project Description

This platform turns a technical learning objective (e.g., "Install Docker on Ubuntu") into a verified, human-approved technical tutorial: a research-grounded instructional plan, real execution evidence from an isolated sandbox, screen recordings/screenshots, generated voice narration and subtitles, written documentation, and an automated QA report — all gated by explicit human approval before anything is published.

The core design principle is **verification over generation**: the system is architected to never claim a step succeeded without actual execution evidence backing that claim.

## Features

**Planned (see [`planning/PRD.md`](planning/PRD.md) for full scope):**
- Research agent that grounds instructional content in authoritative documentation sources.
- Human-reviewable, editable instructional plan before anything executes.
- Isolated, disposable Docker sandbox execution with full audit trail.
- Screenshot/recording capture tied to each executed step.
- AI-generated narration and synchronized subtitles.
- Automated QA pass comparing expected vs. actual results, with blocking/non-blocking findings.
- Two mandatory human approval gates (plan approval, final publish approval).
- Packaged tutorial bundle (video, docs, subtitles, QA report) for download.

## Architecture

Five cooperating layers — see [`planning/TRD.md`](planning/TRD.md) for full detail:

1. **Frontend** — Next.js/TypeScript/Tailwind instructor dashboard and review UI.
2. **Backend API** — FastAPI/Pydantic REST API, auth, persistence.
3. **AI Orchestration** — LangGraph coordinator + six specialized agents (Research, Planning, Execution, Recording, Narration, QA).
4. **MCP Servers** — seven reusable tool-capability servers (Research, Content, Execution, Browser, Recording, Media, Evaluation).
5. **Execution & Media Infrastructure** — disposable Docker sandboxes, Playwright, FFmpeg, S3-compatible object storage.

## Architecture Diagram

See [`planning/architecture/system_architecture.mmd`](planning/architecture/system_architecture.mmd) for the full Mermaid diagram. Summary:

```
Instructor UI → API → Auth → Coordinator → Specialized Agents → MCP Servers
   → External Services & Isolated Execution Environments
   → Workflow Storage & Object Storage → QA → Human Approval → Publishing
```

Additional diagrams: [`agent_workflow.mmd`](planning/architecture/agent_workflow.mmd), [`tutorial_lifecycle.mmd`](planning/architecture/tutorial_lifecycle.mmd), [`database_erd.mmd`](planning/architecture/database_erd.mmd), [`deployment_architecture.mmd`](planning/architecture/deployment_architecture.mmd).

## Quick Start

> These commands reflect the **planned** setup once the corresponding implementation tickets ([`planning/FEATURE_TICKETS.md`](planning/FEATURE_TICKETS.md) Phase 0–1) are complete. They are not yet runnable end-to-end — the application code does not exist yet.

```bash
git clone <repo-url>
cd ai-technical-demo-platform
cp .env.example .env            # fill in real local values; never commit .env
docker-compose up -d postgres redis object-storage
cd backend && alembic upgrade head && uvicorn app.main:app --reload
cd ../frontend && npm install && npm run dev
```

Full planned/verified procedures: [`planning/DEPLOYMENT_TESTING_RUNBOOK.md`](planning/DEPLOYMENT_TESTING_RUNBOOK.md).

## Prerequisites

- Docker Desktop or Docker Engine + Compose plugin
- Node.js 20+
- Python 3.11+
- An LLM provider API key (Anthropic and/or OpenAI) for any agent-related work

## Environment Variables

See [`.env.example`](.env.example) for the full list with placeholder values. Summary:

| Variable | Purpose | Required? | Example | Used by |
|---|---|---|---|---|
| `DATABASE_URL` | PostgreSQL connection string | Required | `postgresql://user:pass@localhost:5432/demo_platform` | Backend |
| `REDIS_URL` | Redis connection string | Required | `redis://localhost:6379/0` | Backend, Celery workers |
| `JWT_SECRET_KEY` | Signing key for access/refresh tokens | Required | `replace-with-a-long-random-value` | Backend |
| `ANTHROPIC_API_KEY` | Claude model access | Required for AI features | `sk-ant-REPLACE_ME` | AI agents |
| `OPENAI_API_KEY` | GPT model access | Optional (second provider) | `sk-REPLACE_ME` | AI agents |
| `S3_ENDPOINT_URL` | Object storage endpoint | Required | `http://localhost:9000` | Backend, MCP media/recording servers |
| `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | Object storage credentials | Required | `REPLACE_ME` | Backend, MCP media/recording servers |
| `TTS_PROVIDER_API_KEY` | Narration voice generation | Required for narration | `REPLACE_ME` | Media MCP server |
| `RESEARCH_PROVIDER_API_KEY` | Documentation/search lookup | Required for research | `REPLACE_ME` | Research MCP server |
| `LANGFUSE_PUBLIC_KEY` / `LANGFUSE_SECRET_KEY` | Agent observability | Optional | `REPLACE_ME` | AI orchestration layer |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | Tracing collector endpoint | Optional | `http://localhost:4317` | Backend, workers |
| `NEXT_PUBLIC_API_BASE_URL` | Frontend → backend API base URL | Required | `http://localhost:8000/api/v1` | Frontend |

No real credentials are present anywhere in this repository.

## Project Structure

```
frontend/        Next.js app (app/, components/, features/, hooks/, lib/, types/, public/, tests/)
backend/         FastAPI app (app/{api,core,db,models,schemas,repositories,services,workers}/, tests/, alembic/)
ai/              Coordinator, agents, workflows, prompts, schemas, evaluation
mcp_servers/     research, content, execution, browser, recording, media, evaluation, shared
planning/        All engineering docs, architecture diagrams, ADRs, assignment proposal
infrastructure/  docker, compose, database, monitoring, deployment configs
tests/           unit, integration, e2e, security, agent_evaluations
scripts/         setup, development, database scripts
artifacts/       output tutorials/recordings/screenshots/narrations/documents/reports (gitignored)
```

## Technology Stack

Frontend: Next.js, TypeScript, Tailwind CSS. Backend: Python, FastAPI, Pydantic. AI: LangGraph, provider-abstracted Claude/GPT. Data: PostgreSQL, pgvector, Redis. Automation: Playwright, Docker, FFmpeg. Integration: Python MCP SDK. Background processing: Celery + Redis. Testing: Pytest, Playwright, agent evaluations. Observability: OpenTelemetry, Langfuse. Storage: S3-compatible object storage. Full justification: [`planning/TRD.md`](planning/TRD.md). Specific model recommendations per task (reasoning, research, code/command generation, instructional scripts, screenshot understanding, text-to-speech, speech-to-text, embeddings) — all explicitly marked Recommended, not Implemented — are in [`planning/TRD.md`](planning/TRD.md) §6a.

## AI Agents

Coordinator, Research, Planning, Execution, Recording, Narration, Quality Assurance — see [`planning/PLAN.md`](planning/PLAN.md) §11 for responsibilities and tool access, and [`planning/AI_GUARDRAILS.md`](planning/AI_GUARDRAILS.md) for the mandatory behavioral rules every agent must follow.

## MCP Servers

Research, Content, Execution, Browser, Recording, Media, Evaluation — see [`planning/TRD.md`](planning/TRD.md) §7 and [`planning/SECURITY_ACCESS.md`](planning/SECURITY_ACCESS.md) §10 for permission boundaries.

## Workflow

```
Objective → Research → Plan → [HUMAN APPROVAL] → Execute → Record → Narrate
  → Document → QA → [HUMAN APPROVAL] → Package → Publish/Download
```
Full per-screen flow: [`planning/APP_FLOW.md`](planning/APP_FLOW.md).

## Development Setup

See [`planning/DEPLOYMENT_TESTING_RUNBOOK.md`](planning/DEPLOYMENT_TESTING_RUNBOOK.md) for the full (currently Planned, not yet Verified) setup procedure.

## Testing

Unit (Pytest/Jest), integration, end-to-end (Playwright), agent evaluations, and security/sandbox-isolation tests. See [`planning/DEPLOYMENT_TESTING_RUNBOOK.md`](planning/DEPLOYMENT_TESTING_RUNBOOK.md) §9–17.

## Roadmap

Fourteen implementation phases, Phase 0 (foundation, this commit) through Phase 13 (production readiness). Priority: a working Docker-on-Ubuntu MVP before expanding to additional technical domains. Full backlog: [`planning/FEATURE_TICKETS.md`](planning/FEATURE_TICKETS.md).

## Documentation

All engineering documents live in [`planning/`](planning/):

- [`PRD.md`](planning/PRD.md), [`TRD.md`](planning/TRD.md), [`APP_FLOW.md`](planning/APP_FLOW.md), [`UI_UX_DESIGN_BRIEF.md`](planning/UI_UX_DESIGN_BRIEF.md)
- [`BACKEND_SCHEMA.md`](planning/BACKEND_SCHEMA.md), [`API_SPECIFICATION.md`](planning/API_SPECIFICATION.md)
- [`SECURITY_ACCESS.md`](planning/SECURITY_ACCESS.md), [`AI_GUARDRAILS.md`](planning/AI_GUARDRAILS.md)
- [`FEATURE_TICKETS.md`](planning/FEATURE_TICKETS.md), [`DEPLOYMENT_TESTING_RUNBOOK.md`](planning/DEPLOYMENT_TESTING_RUNBOOK.md)
- [`PLAN.md`](planning/PLAN.md) — master project plan and current status

Root [`AGENTS.md`](AGENTS.md) defines the rules any AI coding assistant must follow when working in this repository.

## Contributing

Before making any change: read [`AGENTS.md`](AGENTS.md), [`planning/PLAN.md`](planning/PLAN.md), [`planning/FEATURE_TICKETS.md`](planning/FEATURE_TICKETS.md), and [`planning/AI_GUARDRAILS.md`](planning/AI_GUARDRAILS.md). Implement one ticket's scope at a time; update the relevant planning document in the same change if architecture decisions shift.

## License

MIT — see [`LICENSE`](LICENSE).
