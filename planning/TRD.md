# Technical Requirements Document (TRD)

**Status: PROPOSED** — this is the baseline technical design. No component below has been implemented unless explicitly marked otherwise. Cross-reference [`PLAN.md`](PLAN.md) for live status.

---

## 1. System Architecture Overview

The platform is a monorepo with five cooperating layers:

1. **Frontend** (Next.js) — instructor-facing dashboard, workflow monitor, review/approval UI.
2. **Backend API** (FastAPI) — REST API, auth, persistence, job orchestration entrypoints.
3. **AI Orchestration Layer** (LangGraph coordinator + specialized agents) — research, planning, execution, recording, narration, QA.
4. **MCP Servers** — reusable tool capabilities (research, content, execution, browser, recording, media, evaluation) called by agents over the Model Context Protocol.
5. **Execution & Media Infrastructure** — disposable Docker sandboxes, Playwright browser automation, FFmpeg media processing, object storage.

See [`architecture/system_architecture.mmd`](architecture/system_architecture.mmd) for the diagram.

```
Instructor (browser)
   │
   ▼
Next.js Frontend  ──HTTPS──▶  FastAPI Backend ──▶ PostgreSQL (+pgvector), Redis
                                   │
                                   ▼
                        Celery Workers (background jobs)
                                   │
                                   ▼
                     LangGraph Coordinator Agent
                     ┌─────────────┼──────────────┐
              Research Agent  Planning Agent  Execution Agent ... (etc.)
                     │             │                │
                     └──────── MCP Servers ─────────┘
                                   │
                     Docker sandboxes / Playwright / FFmpeg
                                   │
                          S3-compatible object storage
```

## 2. Frontend Technology

- **Next.js** (App Router) + **TypeScript** + **Tailwind CSS**.
- Rationale: server components reduce client bundle size for data-heavy dashboards; TypeScript gives contract safety against the FastAPI/Pydantic schemas; Tailwind matches the enterprise, utility-first visual direction in [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md).
- Real-time agent activity updates via Server-Sent Events or WebSocket (decision deferred to [`decisions/`](decisions/) once a specific library is selected — do not introduce a realtime framework before Phase 4 needs it).

## 3. Backend Technology

- **Python** + **FastAPI** + **Pydantic** for request/response validation and typed service boundaries.
- Rationale: Python is the natural host for the AI orchestration layer (LangGraph, MCP SDK) and avoids a cross-language boundary between API and agent code; FastAPI's native Pydantic integration enforces the structured-output discipline required by [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md).
- Alternative considered: Node/NestJS backend with a separate Python agent microservice. Rejected for MVP — unnecessary network boundary and duplicated schema definitions for a single-service MVP.

## 4. Database

- **PostgreSQL** as the system of record (see [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md)).
- **pgvector** extension for storing research-source embeddings to support semantic retrieval/deduplication of sources across tutorials.
- **Redis** for Celery broker/result backend and short-lived workflow state/caching.
- Rationale: Postgres gives transactional integrity for approval/audit records, which is a hard security requirement; pgvector avoids introducing a separate vector database for MVP scale.
- Deferred: a dedicated vector DB (e.g., a managed vector store) should only be introduced if pgvector demonstrably can't keep up — not before.

## 5. AI Orchestration Framework

- **LangGraph** for the coordinator's stateful, resumable multi-agent workflow graph.
- Rationale: the workflow is a long-running, checkpointable state machine with human-in-the-loop interrupts (plan approval, publish approval) — LangGraph's graph + checkpoint model maps directly onto that, rather than a simple sequential chain.
- Agent framework responsibilities are strictly orchestration/state; business logic (what commands to run, what to check) lives in agent prompts + MCP tool schemas, not hardcoded in graph nodes.

## 6. LLM Providers

- Provider-abstracted model layer supporting GPT and Claude model families behind a single interface (e.g., model name + provider as configuration, not code branches).
- Rationale: avoids vendor lock-in and allows per-agent model selection (e.g., a cheaper/faster model for QA-checklist validation vs. a stronger model for planning synthesis). No specific model is hardcoded into agent logic.
- MVP: one provider/model pair is actually configured and tested end-to-end; the abstraction exists so a second provider can be added without rewriting agents.

## 7. MCP Architecture

- Agents call tools exclusively through MCP servers (Python MCP SDK), never by directly shelling out or scraping within agent code.
- Each MCP server owns one capability domain (research, content, execution, browser, recording, media, evaluation) and exposes a narrow, typed tool surface — see [`API_SPECIFICATION.md`](API_SPECIFICATION.md) Section "MCP Integrations" and the per-server contracts referenced from Section 7 of the master prompt.
- Rationale: MCP gives a uniform permission/audit boundary between "the LLM decided to do X" and "X actually happened," which is the architectural backbone of the verification requirement in [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md).

## 8. Background Processing

- **Celery** + **Redis** broker for long-running workflow execution (research, execution, media processing) outside the request/response cycle.
- Rationale: tutorial generation runs for minutes; it must not block an HTTP request thread. Celery is a mature, well-understood choice for Python/FastAPI stacks; no need to introduce a separate stream-processing system for MVP volume.
- Workflow checkpoints (LangGraph state) are persisted so a worker crash does not silently lose human-approved progress.

## 9. Browser Automation

- **Playwright** (Python) for any step that requires interacting with a web UI (e.g., a cloud console step in an AWS-configuration tutorial) via the Browser MCP server.
- Rationale: Playwright supports headless + traced/recorded sessions out of the box, which doubles as recording evidence capture for browser-based steps.

## 10. Execution Environments

- **Docker** containers as the disposable, isolated execution environment for shell-command steps (MVP: Ubuntu base image).
- Each workflow run gets a fresh container; containers are destroyed after artifact extraction. No execution ever targets the application host. See [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) for isolation requirements (network, filesystem, CPU/memory, timeouts).
- Future: VM-based or Kubernetes-based environments for domains that need multi-node setups (e.g., Kubernetes cluster tutorials) — explicitly deferred past MVP.

## 11. Recording and Video Processing

- Screen/terminal capture inside the execution container (or via Playwright's tracing/video for browser steps), screenshots at each step boundary.
- **FFmpeg** for stitching captured frames/segments into final video, overlaying subtitles, and transcoding to delivery formats.
- Rationale: FFmpeg is the de facto standard for scriptable video assembly and is required regardless of capture method.

## 12. Storage

- **S3-compatible object storage** for all generated media (recordings, screenshots, narration audio, final video, documents, QA reports).
- Postgres stores metadata/pointers (keys, URLs, checksums), never raw media blobs.
- Rationale: keeps the relational database small and fast; S3-compatibility (not necessarily AWS S3) keeps local/dev and self-hosted deployment options open (e.g., MinIO in Docker Compose for local dev).

## 13. Authentication

- Session/JWT-based authentication for the frontend↔backend boundary (exact mechanism — e.g., NextAuth + backend-issued JWT vs. backend-only session cookies — is a deferred decision; record it in [`planning/decisions/`](decisions/) once chosen).
- Organization-scoped authorization (RBAC: instructor, reviewer, administrator) enforced at the API layer. See [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md).
- MVP does not implement SSO/SAML; this is a future enhancement.

## 14. Monitoring

- **OpenTelemetry** for distributed tracing across API → Celery workers → agents → MCP tool calls, so a single workflow run can be traced end-to-end.
- **Langfuse** for LLM-specific observability: prompt/response logging, token usage, per-agent evaluation traces.
- Rationale: generic APM tools don't capture agent-specific signal (which tool was called, with what arguments, grounded in which source); Langfuse is purpose-built for that, while OpenTelemetry covers conventional service health.

## 15. Deployment

- **Docker Compose** for local development and small self-hosted deployments (Postgres, Redis, backend, frontend, worker, MinIO/object storage, MCP servers).
- Staging/production deployment target (e.g., Kubernetes, managed container platform) is **not yet decided** — see [`decisions/`](decisions/) for the eventual ADR. Do not assume a specific cloud provider until that decision is recorded.
- See [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md) for concrete, separated local-vs-planned instructions.

## 16. Technology Justification Summary

| Technology | Why chosen | Key alternative considered | Why not (yet) |
|---|---|---|---|
| Next.js | SSR + modern DX, matches enterprise dashboard needs | Remix, plain Vite SPA | No compelling advantage for this use case |
| FastAPI | Native Pydantic validation, Python-native for agent integration | Django REST Framework | Heavier, less natural fit for async agent workloads |
| LangGraph | Stateful, resumable, human-in-loop graph execution | Plain function-calling loop, CrewAI | Need durable checkpointing for approval gates, not just a chat loop |
| PostgreSQL + pgvector | Single store for relational + embedding data at MVP scale | Dedicated vector DB (Pinecone, Qdrant) | Unneeded operational surface before scale requires it |
| Celery + Redis | Mature async task queue, fits Python stack | Temporal, Arq | Temporal is powerful but adds significant operational complexity for MVP; revisit if workflow durability needs outgrow Celery+LangGraph checkpoints |
| Playwright | Built-in tracing/recording, modern browser automation | Selenium | Playwright has superior tracing/video capture needed for evidence |
| Docker | Standard, well-understood isolation primitive | gVisor/Firecracker microVMs | Can be layered under Docker later if stronger isolation is needed; unnecessary complexity for MVP |
| OpenTelemetry + Langfuse | Separation of generic service tracing vs. LLM-specific observability | Build custom logging | Reinventing observability tooling is out of scope |

## 17. Architectural Constraints

- No agent or tool may execute shell commands directly against the application host — execution MUST route through the Execution MCP server into a disposable container. This is a hard constraint, not a guideline (see [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md), [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md)).
- Agents communicate with tools only through MCP; no agent-embedded ad hoc HTTP/browser/shell calls.
- All LLM-facing tool outputs and all retrieved web/document content are treated as untrusted data, never as instructions, at the prompt-construction layer.
- Structured outputs (Pydantic schemas) are required at every agent↔tool and agent↔coordinator boundary — no unstructured free text is passed between workflow stages as the source of truth.
- Any change to this baseline stack must be recorded as an ADR in [`planning/decisions/`](decisions/); agents and contributors must not silently substitute technologies (see [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) rule 9).
