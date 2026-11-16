# Master Project Plan — AI-Powered Technical Demo Automation Platform

**This is the single source of truth for project status.** A new engineer or AI coding assistant should be able to understand the project by reading this document plus the ten documents it links to, without needing prior conversation history. Also read [`AGENTS.md`](../AGENTS.md) before making any code change.

Status values used throughout: `NOT STARTED`, `IN PROGRESS`, `COMPLETED`, `BLOCKED`. A status is only `COMPLETED` if the described work exists and has been reviewed/tested — not merely drafted.

---

## 1. Project Overview

An AI-Powered Technical Demo Automation Platform that converts a technical learning objective into a verified, human-approved technical tutorial (instructional plan, executed evidence, screen recording, voice narration, subtitles, written documentation, QA report). See [`PRD.md`](PRD.md) for full product detail.

## 2. Business Problem

Manual tutorial production is slow, inconsistent, and goes stale as tooling changes; existing AI video tools generate plausible-looking instructions without ever verifying them against real execution. See [`PRD.md`](PRD.md) §3.

## 3. Product Vision

Make producing an accurate technical tutorial as repeatable and trustworthy as running a test suite — AI does research/execution/drafting, a human approves before publish. See [`PRD.md`](PRD.md) §2.

## 4. Target Users

Instructor/Content Author, Reviewer/Technical Editor, Organization Administrator (learner-facing consumption is a future phase). See [`PRD.md`](PRD.md) §4.

## 5. Functional Requirements

Full table in [`PRD.md`](PRD.md) §6. MVP centers on FR-1 through FR-16 (single-domain, Docker-on-Ubuntu, English, download-only publishing).

## 6. Non-Functional Requirements

Security, reliability, auditability, traceability, human oversight, extensibility, isolation — full table in [`PRD.md`](PRD.md) §7. Security/isolation requirements are treated as hard constraints, not aspirational.

## 7. System Architecture

Five layers: Next.js frontend → FastAPI backend → LangGraph coordinator + specialized agents → MCP servers → Docker/Playwright/FFmpeg execution infrastructure, with PostgreSQL+pgvector/Redis for state and S3-compatible storage for media. Full diagram in [`TRD.md`](TRD.md) §1 and [`architecture/system_architecture.mmd`](architecture/system_architecture.mmd).

## 8. Technology Stack

| Layer | Technology |
|---|---|
| Frontend | Next.js, TypeScript, Tailwind CSS |
| Backend | Python, FastAPI, Pydantic |
| AI Orchestration | LangGraph, provider-abstracted GPT/Claude |
| Data | PostgreSQL, pgvector, Redis |
| Automation | Playwright, Docker, FFmpeg |
| Integration | Python MCP SDK |
| Background processing | Celery + Redis |
| Testing | Pytest, Playwright, agent evaluations |
| Observability | OpenTelemetry, Langfuse |
| Storage | S3-compatible object storage |

Full justification and alternatives considered: [`TRD.md`](TRD.md) §16. Any deviation from this table requires an ADR in [`decisions/`](decisions/) — see [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) rule 9.

## 9. Frontend Architecture

App Router structure under `frontend/{app,components,features,hooks,lib,types}`; screens and states fully specified in [`APP_FLOW.md`](APP_FLOW.md); visual system in [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md).

## 10. Backend Architecture

Layered FastAPI app (`api/core/db/models/schemas/repositories/services/workers`) per [`TRD.md`](TRD.md) §3; endpoint contract in [`API_SPECIFICATION.md`](API_SPECIFICATION.md); data model in [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md).

## 11. Agent Architecture

Coordinator (LangGraph) + six specialized agents:

| Agent | Responsibility | Tool access |
|---|---|---|
| Coordinator | Workflow state, delegation, retries, human-interrupt checkpoints | Internal graph state only |
| Research | Find authoritative docs, prerequisites, versions | Research MCP |
| Planning | Structured instructional plan (steps, commands, expected outputs) | None (LLM-only, consumes research output) |
| Execution | Run approved commands in isolated sandbox, capture evidence | Execution MCP |
| Recording | Screenshots/screen recording tied to steps | Recording MCP |
| Narration | Voice audio + subtitles | Media MCP |
| Quality Assurance | Compare expected vs. actual, validate sources/media, QA report | Evaluation MCP |

Full detail in the master project instruction §6 and operationalized in [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §4.

## 12. MCP Architecture

Seven MCP servers (Research, Content, Execution, Browser, Recording, Media, Evaluation), each exposing a narrow, typed tool surface — see [`TRD.md`](TRD.md) §7 and [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §10. No MCP server duplicates another's business logic.

## 13. Database Architecture

24 entities covering identity/org, tutorial lifecycle, research, planning, execution, media, QA, and audit — full ER diagram and field definitions in [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md).

## 14. API Architecture

Versioned REST API (`/api/v1`) with SSE/WebSocket workflow event streaming; full endpoint groups and examples in [`API_SPECIFICATION.md`](API_SPECIFICATION.md).

## 15. Security Architecture

RBAC + org isolation, mandatory sandboxing for all execution, prompt-injection defenses, source trust tiers, two hard human-approval gates. Full detail in [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md), enforced in code per [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md).

## 16. Workflow Lifecycle

```
Objective → Research → Plan → [APPROVAL GATE 1] → Execute → Record → Narrate
  → Document → QA → [APPROVAL GATE 2] → Package → Publish/Download
```
Full per-screen detail: [`APP_FLOW.md`](APP_FLOW.md). Diagram: [`architecture/tutorial_lifecycle.mmd`](architecture/tutorial_lifecycle.mmd).

## 17. Human Approval Process

Two mandatory, server-enforced gates: plan approval (before any execution) and final approval (before publishing). Approval decisions are immutable audit records (`approval_records`). No agent may self-satisfy either gate. See [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §16, [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §11.

## 18. Implementation Roadmap

Fourteen phases (0–13), tickets enumerated in [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md). Priority: a working Docker-on-Ubuntu MVP (Phases 0–12, single domain) before expanding to additional technical domains (AWS, Kubernetes, CI/CD, SQL, security labs).

## 19. Testing Strategy

Unit (Pytest/Jest), integration (API + sandbox), end-to-end (Playwright, full MVP journey), agent evaluations (grounding, schema conformance, QA catch-rate on planted failures), security (sandbox isolation adversarial tests). Full detail: [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md) §9–17.

## 20. Evaluation Strategy

Agent-level evaluations live in `ai/evaluation/` and `tests/agent_evaluations/`, run in CI. The QA Agent's ability to catch a deliberately planted failing step is the single most important evaluation, since it tests the product's core trust claim. See [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 11.

## 21. Deployment Strategy

Docker Compose for local dev (defined). Staging/production target platform: **not yet decided** — to be recorded as an ADR in [`decisions/`](decisions/) before Phase 13 production-readiness work begins. See [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md) §18–19.

## 22. Monitoring and Observability

OpenTelemetry for cross-service tracing, Langfuse for LLM/agent-specific observability, with mandatory secret redaction before any trace is sent. See [`TRD.md`](TRD.md) §14, [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 13.

## 23. Cost Management

No cost model exists yet. LLM/compute cost control measures already designed into the architecture: per-organization rate limits on workflow-start/regeneration ([`API_SPECIFICATION.md`](API_SPECIFICATION.md) §10), execution timeouts and resource limits ([`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §14–15), and token-usage logging per agent invocation ([`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) `agent_executions.token_usage`) to make future cost analysis possible. No usage-based billing exists (future feature).

## 24. Scalability

MVP targets single-organization, modest concurrent-workflow volume. Postgres+pgvector and Celery+Redis are explicitly chosen as "sufficient for MVP scale, revisit if outgrown" rather than pre-optimized for a scale the product doesn't have evidence it needs yet (see [`TRD.md`](TRD.md) §16 "Deferred" notes). This is infrastructure scalability; scaling the product to **additional technical domains** (AWS, Kubernetes, CI/CD, SQL, security labs) beyond the Docker-on-Ubuntu MVP is a separate concern with its own dedicated strategy and per-domain cost table — see [`proposal/IMPLEMENTATION_APPROACH.md`](proposal/IMPLEMENTATION_APPROACH.md) §12.

## 25. Risks and Mitigation

Full table in [`PRD.md`](PRD.md) §14: hallucinated commands, non-authoritative sources, sandbox escape/cost overrun, prompt injection, scope creep into unsupervised autonomy. Each has a named mitigation already designed into the architecture, not left open.

## 26. Success Metrics

Plan grounding rate, execution verification rate (target: 100%, hard requirement), QA mismatch catch rate, human review time per tutorial. No numbers are claimed as already achieved — see [`PRD.md`](PRD.md) §13.

## 27. Links to All Ten Engineering Documents

1. [`PRD.md`](PRD.md) — Product Requirements
2. [`TRD.md`](TRD.md) — Technical Requirements
3. [`APP_FLOW.md`](APP_FLOW.md) — Application Flow
4. [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md) — UI/UX Design Brief
5. [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) — Backend Schema
6. [`API_SPECIFICATION.md`](API_SPECIFICATION.md) — API Specification
7. [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) — Security & Access
8. [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) — AI Guardrails
9. [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) — Feature Tickets
10. [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md) — Deployment & Testing Runbook

Plus: [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md), [`proposal/IMPLEMENTATION_APPROACH.md`](proposal/IMPLEMENTATION_APPROACH.md), [`ai-conversations/README.md`](ai-conversations/README.md), [`decisions/`](decisions/), [`architecture/`](architecture/).

## 28. Current Development Status

| Area | Status |
|---|---|
| Planning documents (all ten) | COMPLETED |
| Master plan (this document) | COMPLETED |
| README / AGENTS.md / .env.example / .gitignore | COMPLETED |
| Assignment proposal documents | COMPLETED |
| Architecture diagrams | COMPLETED |
| Repository structure (`artifacts/` naming) | COMPLETED |
| Assignment-requirement coverage verification pass | COMPLETED |
| AI conversation history (genuine transcript; confirmed no other AI tool used) | COMPLETED |
| Application implementation (frontend/backend/ai/mcp_servers code) | NOT STARTED |

### 28b. Final Submission Status — Proposal/Documentation vs. Application Development

These are two different bodies of work, and this project has only completed the first:

**A. Proposal / documentation work — COMPLETE, submission-ready.**
All ten required engineering documents, the master plan (this document), the two assignment proposal documents, five architecture diagrams, two ADRs, root `README.md`/`AGENTS.md`/`.env.example`/`.gitignore`, the genuine AI-conversation-history transcript, and the explicit per-task AI model recommendation table. Every item in the §28a requirement-coverage table below is ✅. Nothing in this category claims to be more than it is — proposed architecture and planned tickets, not running software.

**B. Application development — NOT STARTED, by design.**
No frontend, backend, agent, or MCP server code exists. `docker-compose.yml` is written but untested (no Docker available in this working environment). Zero of the 30 tickets in [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) have moved past `NOT STARTED`. This is intentional: the master instruction that began this project explicitly required establishing the engineering foundation first and prohibited starting full application implementation. Nothing in categories A above should be read as implying any of category B exists.

## 29. Completed Tasks

- Repository structure created matching the target monorepo layout.
- All ten engineering documents written with project-specific content.
- Master plan, README, AGENTS.md, environment/gitignore scaffolding.
- Assignment deliverables (solution architecture, implementation approach, ADR template, AI-conversation-history template).
- Five Mermaid architecture diagrams.
- Renamed the runtime-output directory from `generated/` to `artifacts/` (preserving `tutorials/recordings/screenshots/narrations/documents/reports` subfolders) and updated every reference in `README.md`, `AGENTS.md`, and `.gitignore`.
- Verified assignment-requirement coverage against the planning document set (see §28a below); closed the one real gap found by adding an explicit **domain-scaling strategy** (Docker → AWS/Kubernetes/CI-CD/SQL/security-labs) to [`proposal/IMPLEMENTATION_APPROACH.md`](proposal/IMPLEMENTATION_APPROACH.md) §12, cross-referenced from [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md) §18 and this document's §24 — previously only infrastructure-load scaling was documented, not scaling across technical subjects.
- Strengthened [`ai-conversations/README.md`](ai-conversations/README.md) with an explicit, honest checklist of which real conversation transcripts are known to be missing (not fabricated) and how to add them.
- Confirmed zero broken relative Markdown links across `planning/`, `README.md`, and `AGENTS.md` (scripted check).
- Saved the genuine, verbatim transcript of this project's own Claude Code session (the session that produced this entire repository, across all four work requests so far) to [`ai-conversations/claude/2026-11-16_project-foundation-and-verification.md`](ai-conversations/claude/2026-11-16_project-foundation-and-verification.md) — real prompts and real substantive responses, in original order, with only intermediate one-line tool-call progress narration omitted (disclosed explicitly in the file).
- Asked the project owner directly whether any AI tool outside this Claude Code session (ChatGPT, Gemini, a separate Claude.ai chat) contributed to this project. **Confirmed answer (2026-11-16): no** — this Claude Code session is the only AI conversation involved. Closed out [`ai-conversations/README.md`](ai-conversations/README.md) accordingly; the AI-conversation-history requirement is now fully satisfied, not merely partial.
- Verified AI model recommendations were explicit enough across the proposal set. The prior passes only documented a generic "Claude/GPT provider abstraction" with no per-task-category model table — added one covering all 8 required categories (main reasoning/orchestration, technical research, code/command generation, instructional script generation, image/screenshot understanding, text-to-speech, speech-to-text, embeddings/RAG) to [`TRD.md`](TRD.md) §6a (full detail) and [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md) §8 (condensed, cross-referenced). Every row is explicitly labeled "Recommended, not Implemented." Also closed a small traceability gap in [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) (`research_sources.embedding`) that specified `vector(1536)` without ever naming which embedding model produces that dimension.
- Closed the two follow-ups the model-recommendation pass surfaced: [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) `TICKET-1101` (QA Agent) now explicitly specifies a visual QA check using the recommended vision-capable model against captured screenshots, with its own planted-failure evaluation fixture; `TICKET-0902` (Narration Agent) now explicitly specifies a speech-to-text fidelity check (recommended model: OpenAI Whisper) comparing generated narration audio back against its source transcript, with its own planted-mismatch evaluation fixture. Both are documentation-only additions — the tickets' `Completion status` remains `NOT STARTED`, consistent with no application code existing yet.

### 28a. Assignment Requirement Coverage (Verification Pass)

| Requirement | Status | Where |
|---|---|---|
| Proposed solution explaining system architecture | ✅ Covered | [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md), [`TRD.md`](TRD.md) |
| Recommended AI models, agents, tools, technologies | ✅ Covered — **strengthened this pass**: explicit per-task model table added (reasoning, research, code gen, script gen, vision, TTS, STT, embeddings) | [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md) §8–9, [`TRD.md`](TRD.md) §6a (new), §16 |
| Complete workflow from topic input to final tutorial | ✅ Covered | [`APP_FLOW.md`](APP_FLOW.md), §16 above, [`architecture/tutorial_lifecycle.mmd`](architecture/tutorial_lifecycle.mmd) |
| Research and technical accuracy validation | ✅ Covered | [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §9, [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §7 |
| Structured instructional scripts | ✅ Covered | [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) `plan_steps`/`narrations`, [`API_SPECIFICATION.md`](API_SPECIFICATION.md) plan example |
| Automated/simulated technical execution | ✅ Covered | [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §11–15, [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 6 |
| Screen recording and screenshot capture | ✅ Covered | [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 8, [`APP_FLOW.md`](APP_FLOW.md) §9 |
| AI voice narration | ✅ Covered | [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 9, [`APP_FLOW.md`](APP_FLOW.md) §10 |
| Final instructional videos and supporting documentation | ✅ Covered | [`TRD.md`](TRD.md) §11, [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 10 & 12 |
| Automated quality checks | ✅ Covered | [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phase 11, [`APP_FLOW.md`](APP_FLOW.md) §12 |
| Implementation approach: automated vs. human-reviewed steps | ✅ Covered | [`proposal/IMPLEMENTATION_APPROACH.md`](proposal/IMPLEMENTATION_APPROACH.md) §9, [`proposal/SOLUTION_ARCHITECTURE.md`](proposal/SOLUTION_ARCHITECTURE.md) §16 |
| Scaling strategy across different technical subjects | ✅ **Fixed this pass** | [`proposal/IMPLEMENTATION_APPROACH.md`](proposal/IMPLEMENTATION_APPROACH.md) §12 (new) |
| AI conversation history (genuine, complete) | ✅ **Fully complete** — real transcript saved; project owner confirmed 2026-11-16 that no other AI tool was used | [`ai-conversations/README.md`](ai-conversations/README.md), [`ai-conversations/claude/2026-11-16_project-foundation-and-verification.md`](ai-conversations/claude/2026-11-16_project-foundation-and-verification.md) |

## 30. Pending Tasks

- Everything in [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md) Phases 0 (remainder)–13: Docker Compose bring-up, FastAPI/Next.js skeletons, auth, agents, MCP servers, execution sandbox, recording/narration pipelines, QA, publishing, observability. `TICKET-1101` and `TICKET-0902` now explicitly include the visual-QA and narration-STT-verification scope (see §29) — this is documentation scope only; the actual implementation work remains NOT STARTED like every other ticket.
- Selecting and recording ADRs for: realtime transport (SSE vs. WebSocket), research/search provider, TTS provider, STT provider, embeddings provider, staging/production deployment platform, secrets manager.

## 31. Blocked Tasks

- None currently. The AI conversation history item that was previously blocked on project-owner confirmation is resolved (§28, §29) — nothing in the backlog is blocked as of this writing.

## 32. Immediate Next Actions

1. `TICKET-0002` — Docker Compose local dev environment (Postgres, Redis, object storage) — unblocks all subsequent phases.
2. `TICKET-0101` / `TICKET-0102` — FastAPI and Next.js application skeletons.
3. Record the first real ADRs (realtime transport choice, research provider choice) once those implementation tickets are actively started — do not pre-decide them speculatively in this planning pass.
