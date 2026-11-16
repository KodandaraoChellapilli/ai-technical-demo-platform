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

## 6. LLM Providers and AI Model Recommendations

- Provider-abstracted model layer supporting GPT and Claude model families behind a single interface (e.g., model name + provider as configuration, not code branches).
- Rationale: avoids vendor lock-in and allows per-agent model selection (e.g., a cheaper/faster model for QA-checklist validation vs. a stronger model for planning synthesis). No specific model is hardcoded into agent logic.
- MVP: one provider/model pair is actually configured and tested end-to-end; the abstraction exists so a second provider can be added without rewriting agents.

### 6a. Recommended Models by Task Category

**Status for every row below: Recommended (proposed), not Implemented.** No model listed here has an API key configured in this repository or has been tested end-to-end; see [`.env.example`](../.env.example) and [`PLAN.md`](PLAN.md) §28 for what is actually wired up (currently: nothing — the abstraction exists, one provider/model pair is the MVP target to configure first). Where a specific vendor model ID is named, it reflects the vendor's lineup as of this document's writing and should be re-confirmed against that vendor's current offering at implementation time rather than assumed frozen.

| Task category | Used by | Recommended model(s) | Responsibility | Why suitable |
|---|---|---|---|---|
| Main reasoning & orchestration | Coordinator (graph-level decisions), Planning Agent | Claude Sonnet 5.5 (default); Claude Opus 5.5 for harder/ambiguous domains; GPT-5-series flagship as the second abstracted provider | Synthesizing research into a structured plan; coordinator-level judgment calls (e.g., when to retry vs. escalate to human) | Strong instruction-following and structured-output reliability are the limiting factor for plan quality and for the coordinator never silently papering over a failure — these are exactly the general-reasoning strengths of frontier Claude/GPT models, not a specialized-model problem |
| Technical research | Research Agent | Claude Sonnet 5.5 or GPT-5-series flagship, called with tool-use (Research MCP) rather than the model's own unretrieved knowledge | Querying the Research MCP server, synthesizing returned documentation into structured sources/prerequisites/versions | The research step's accuracy depends on tool-calling discipline and faithfully grounding claims in *retrieved* content (per [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §7), which is a property of the main reasoning models already selected above — no separate "research model" product is being proposed, only a specific calling pattern (mandatory tool use, no un-sourced answers) |
| Code and command generation | Planning Agent (drafting commands), Execution Agent (any command rewriting on retry) | Same Claude/GPT model family as above, called at low/zero temperature for this specific task | Producing the literal shell commands that will later be executed in the sandbox | Command correctness matters more than creative variation here; this is a *calling-configuration* difference (deterministic decoding) on the same approved model family, not a reason to introduce a third model provider and the operational overhead that comes with it |
| Instructional script generation | Planning Agent (step explanations), Narration Agent (narration script text fed to TTS) | Same Claude/GPT model family as above, prompted for the instructional-writing style defined in this project's prompts | Writing the explanation/expected-output text per step, and the narration transcript derived from it | Consistency of voice across plan text and narration text matters for a coherent tutorial; using one already-selected model family avoids a second prompt-engineering surface to maintain |
| Image and screenshot understanding | Quality Assurance Agent (verifying a captured screenshot actually shows the expected UI/terminal state) | The multimodal/vision input mode of the same Claude or GPT model already selected above (e.g., Claude Sonnet 5.5 with image input) | Comparing a captured screenshot against the step's expected outcome as a QA cross-check, in addition to the execution exit-code/stdout check | Current frontier Claude and GPT models accept image input natively, so no separate specialized vision-only model is needed for this project's scale; this is a new QA capability this document did not previously call out, not yet reflected in [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 11 — see note below |
| Text-to-speech (narration) | Media MCP server, used by the Narration Agent | ElevenLabs (recommended primary — strong naturalness for instructional narration) or OpenAI's TTS API (recommended lower-cost/simpler-integration alternative) | Converting the narration script into audio per step | Narration quality is a user-facing differentiator for a *tutorial* product specifically (unlike a generic chatbot), which favors a TTS-specialized provider over a general LLM's audio output; provider selection remains an open ADR (see [`PLAN.md`](PLAN.md) §30), not yet decided |
| Speech-to-text (transcription) | Quality Assurance Agent (new recommended use, see note below) | OpenAI Whisper (`whisper-1` or current equivalent) | Transcribing the *generated* narration audio back to text and diffing it against the source transcript, to catch TTS mispronunciation/generation drift before a tutorial is approved | This project's defining principle is verifying claims rather than asserting them (see [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §8); applying that same principle to narration audio — not just to executed commands — was a gap this document did not previously cover, closed here as a recommendation, not yet a ticket |
| Embeddings & RAG retrieval | Research MCP server / Research Agent, backing `research_sources.embedding` | OpenAI's `text-embedding-3-small` (1536 dimensions) as the default; Voyage AI's embedding models as a Claude-aligned alternative | Producing the vector representation stored in `research_sources.embedding` ([`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md)) for semantic dedup/retrieval of sources across tutorials within an organization | `text-embedding-3-small` is named specifically because it is the common provider whose default output dimension (1536) matches the `vector(1536)` column already defined in the schema; if a different embedding model is chosen instead, that column's dimension must be updated to match — this is flagged explicitly rather than left as an unstated assumption |

**Two follow-ups this review surfaced, not yet actioned:** (1) image/screenshot understanding as a QA capability is not yet reflected as its own line item in [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) TICKET-1101 (QA Agent) — it should be added as acceptance-criteria scope when that ticket is picked up, not assumed already covered by the ticket's existing "expected vs. actual" text-only framing. (2) the same applies to narration-audio-fidelity checking via speech-to-text — currently TICKET-0902 (Narration Agent) only covers generation/regeneration, not this verification step.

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
