# Implementation Approach

**AI-Powered Technical Demo Automation Platform**

Companion document to [`SOLUTION_ARCHITECTURE.md`](SOLUTION_ARCHITECTURE.md), focused on *how* the build proceeds rather than *what* is being built. No completion dates, measured performance, or measured cost figures are stated here — only planned sequencing and relative complexity/dependency relationships.

---

## 1. MVP Scope

One vertical slice, fully automated end-to-end: **"Install Docker on Ubuntu,"** single organization, single LLM provider configured, English-only narration/subtitles, download-only publishing (no public catalog). The MVP must exercise every pipeline stage (research → plan → human approval → execution → recording → narration → documentation → QA → human approval → packaging) — a partial pipeline that skips a stage is not an MVP, it's a prototype of a different, smaller product. Full scope definition: [`../PRD.md`](../PRD.md) §8.

## 2. Implementation Phases

Fourteen phases, detailed ticket-by-ticket in [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md):

0. Project foundation (this pass) — structure, documents, local infra skeleton.
1. Frontend and backend foundation — app skeletons, first migration.
2. Authentication and tutorial management — auth, RBAC, tutorial CRUD + dashboard.
3. Research and planning agents — Research MCP, Research Agent, Planning Agent.
4. Coordinator and LangGraph workflow — graph wiring, human-interrupt checkpoints, event streaming.
5. MCP integrations — Content MCP, Evaluation MCP.
6. Isolated technical execution — Execution MCP (sandbox lifecycle), Execution Agent.
7. Browser automation — Browser MCP (Playwright) — **not required for the Docker-on-Ubuntu MVP slice**, sequenced after Phase 6 proves out.
8. Recording and screenshots — Recording MCP, Recording Agent, preview UI.
9. Narration and subtitles — Media MCP (TTS + subtitles), Narration Agent, preview UI.
10. Documentation generation — document pipeline + preview UI.
11. QA and evaluation — QA Agent, QA report UI, agent evaluation suite.
12. Publishing — final approval gate, packaging, publishing UI.
13. Security, observability, production readiness — tracing, Langfuse, adversarial sandbox tests.

**Dependency-driven priority:** Phases 0→1→2 are strictly sequential (nothing else can start without auth + a persisted tutorial record). Phases 3 and 6 (research/planning, execution) can proceed somewhat in parallel once Phase 1 lands, but Phase 4 (coordinator wiring) is required before either can be exercised end-to-end through the UI. Phase 7 is explicitly deprioritized relative to Phases 8–12 for MVP purposes, since the Docker-on-Ubuntu slice is CLI-only and doesn't need browser automation.

## 3. Frontend and Backend Strategy

- Backend-first for each pipeline stage: implement and test the API/agent/MCP path with direct API calls (e.g., via automated tests or a REST client) before building the corresponding UI screen, so the UI is built against a working contract rather than a guessed one.
- Frontend screens are built in the same order as the workflow stages they expose (per [`../APP_FLOW.md`](../APP_FLOW.md)), so each screen has real backend data to render by the time it's built, rather than long-lived mock data that drifts from the real contract.

## 4. Agent Development Strategy

- Each agent is developed with its MCP dependency already in place and tested in isolation (fixture inputs, no live network dependency in CI) before being wired into the LangGraph coordinator.
- Agent prompts and output schemas are developed together — the schema is written first (in `ai/schemas/`), then the prompt is engineered to reliably produce it, not the reverse.
- Every agent gets at least one evaluation fixture before its ticket is considered done (see [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md) per-ticket testing requirements).

## 5. MCP Development Strategy

- MCP servers are built as independent, independently testable services from day one, even though they currently run as part of the same monorepo — this keeps the agent↔tool boundary honest and prevents agents from accidentally depending on MCP-internal implementation details.
- The Execution MCP server (Phase 6) is the highest-risk, highest-priority MCP server after Research/Planning (Phase 3), since it is the component that makes the product's core "actually verified" claim possible at all.

## 6. Sandbox Implementation

- Docker-based disposable containers, one per workflow execution, destroyed after artifact extraction. Isolation controls (network, filesystem, CPU/memory, timeout) are implemented as part of the Execution MCP server's initial build, not retrofitted later — see [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md) §11–15 and `TICKET-0601`.
- A dedicated adversarial test (a fixture plan step that attempts to reach the internal network) is written alongside the sandbox itself, not deferred to a separate "security pass" ticket for the core isolation guarantee — though a broader security review remains Phase 13.

## 7. Recording and Narration

- Recording: screenshots are the MVP-minimum capture (lower complexity, directly satisfies "evidence per step"); full screen/terminal video recording is a stretch goal within Phase 8, added if time allows without blocking the MVP's core verification loop.
- Narration: single-voice, single-language (English) TTS integration for MVP; the `language`/`voice_id` columns already exist in the schema ([`../BACKEND_SCHEMA.md`](../BACKEND_SCHEMA.md)) so multi-language is additive later, not a schema migration blocker.

## 8. QA Implementation

- The QA Agent's evaluation logic is built and tested against two fixtures from day one: a fully-passing run and a run with one deliberately planted failing step. Both fixtures are required before `TICKET-1101` is considered done — testing only the happy path would not actually validate the product's core claim.

## 9. Human Review Checkpoints

- Both approval gates (plan, final) are implemented as server-side state transitions first (API-level enforcement), with the UI gating built as a second, redundant layer — the UI must never be the only thing preventing an unapproved action, consistent with [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md) §16.

## 10. Testing Strategy

- Unit tests land with the code that needs them (no "write tests later" tickets).
- Integration tests for the Execution MCP server require a real Docker sandbox in CI, not a mock — the isolation guarantees are only meaningful if tested against the real mechanism.
- The full Docker-on-Ubuntu MVP journey gets one comprehensive Playwright end-to-end test (Dashboard → downloaded bundle) as the capstone of Phase 12, serving as the MVP's own acceptance test.

## 11. Scaling Strategy (Infrastructure)

- Postgres+pgvector/Redis/Celery is treated as sufficient until a real measured bottleneck says otherwise. The architecture explicitly reserves the option to introduce a dedicated vector store, a more durable workflow engine, or Kubernetes-based execution environments — but none of these are built speculatively ahead of demonstrated need. See [`../TRD.md`](../TRD.md) §16.

## 12. Scaling Strategy (Across Technical Subjects/Domains)

Infrastructure scaling (§11) is a different question from **domain scaling**: how the platform extends from the Docker-on-Ubuntu MVP to other technical subjects (AWS configuration, Kubernetes clusters, CI/CD pipelines, SQL databases, approved cybersecurity labs) without rearchitecting. The design goal, stated as an explicit non-functional requirement in [`../PRD.md`](../PRD.md) §7 ("Extensibility"), is that **adding a domain should only require new prompts/plan templates and, at most, a scoped MCP tool addition — never a change to the coordinator graph, agent set, MCP server contracts, or database schema.**

| Domain | Reuses unchanged | New per-domain work | New MCP capability needed? |
|---|---|---|---|
| Docker on Ubuntu (MVP) | Full pipeline, all 7 agents, all MCP servers | Base research allow-list, plan prompt template, Ubuntu sandbox image | No — Execution MCP's shell sandbox is already general-purpose |
| AWS cloud configuration | Full pipeline; Browser MCP (Phase 7) for console steps | Domain research allow-list (AWS docs), plan prompt variant, scoped read-only cloud credentials for console automation | Possibly — Browser MCP may need scoped credential handling added |
| Kubernetes cluster setup | Full pipeline | Multi-node topology handling, domain prompt variant | Yes — a Kubernetes-based execution environment type, already flagged as a deferred future option in [`../TRD.md`](../TRD.md) §10, not built for MVP |
| CI/CD pipeline | Full pipeline | Domain prompt variant, Git-hosting interaction steps | Usually no — may need a scoped tool added to an existing MCP server rather than a new server |
| SQL database | Full pipeline | Domain prompt variant, a database engine image inside the sandbox | No |
| Approved cybersecurity lab | Full pipeline | Domain prompt variant, a stricter security review pass given higher-risk content (see [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md)) | No new server, but a higher review bar before any plan in this domain reaches the approval gate |

**What this strategy is not:** none of the domains beyond Docker-on-Ubuntu have actual prompt templates, source allow-lists, or tested sandbox images built yet. This table describes the intended extension mechanism and its cost per domain, not a claim that multi-domain support already works. Per [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md), the explicit priority is proving the mechanism end-to-end on one domain before spending effort on the next.

## 13. Estimated Complexity and Dependencies

| Phase | Relative complexity | Primary dependency risk |
|---|---|---|
| 0–2 | Low–Medium | None beyond standard web app setup |
| 3 (Research/Planning) | Medium–High | Quality of source grounding is prompt/retrieval-design-sensitive, not just engineering |
| 4 (Coordinator) | High | Durable human-interrupt checkpointing is the trickiest state-management problem in the system |
| 5 | Low–Medium | Depends on stable schemas from Phase 3 |
| 6 (Execution sandbox) | High | Security-critical; isolation must be genuinely verified, not assumed |
| 7 (Browser automation) | Medium | Deferred; not on MVP critical path |
| 8–9 (Recording/Narration) | Medium | Dependent on third-party TTS provider selection (ADR pending) |
| 10 (Documentation) | Low–Medium | Straightforward once upstream data exists |
| 11 (QA) | Medium–High | Correctness of the QA Agent is the product's core trust mechanism — treat it as high-stakes despite moderate engineering complexity |
| 12 (Publishing) | Low–Medium | Mostly integration of already-built pieces |
| 13 (Production readiness) | Medium–High | Gated on deployment-platform ADR, which is not yet decided |

No calendar estimates are given — effort depends on team size and is explicitly left for the people doing the work to size per ticket.
