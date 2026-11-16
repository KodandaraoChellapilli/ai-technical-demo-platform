# Feature Tickets

**Status: PROPOSED** — implementation backlog derived from [`PLAN.md`](PLAN.md). Ticket status reflects reality as of the last edit to this file; do not mark a ticket `COMPLETED` without the described tests actually passing. Status values: `NOT STARTED`, `IN PROGRESS`, `COMPLETED`, `BLOCKED`.

Priority rule from the master instruction: **get a working Docker-on-Ubuntu MVP (Phases 0–12, Docker domain only) before expanding to additional technical domains.**

---

## Phase 0: Project Foundation

### TICKET-0001 — Monorepo structure and planning documents
- **Objective:** Establish the repository skeleton and the ten required engineering documents.
- **Description:** Create the directory structure under the repo root, the `planning/` document set, root `README.md`, `AGENTS.md`, `.gitignore`, `.env.example`.
- **Dependencies:** None.
- **Implementation requirements:** Match the structure in [`PLAN.md`](PLAN.md) §4 / the master project instruction.
- **Acceptance criteria:** All ten planning documents exist with project-specific (not generic placeholder) content; structure matches target layout.
- **Testing requirements:** N/A (documentation/structure ticket).
- **Expected files/components:** `planning/*.md`, `README.md`, `AGENTS.md`, `.gitignore`, `.env.example`, directory skeleton with `.gitkeep`.
- **Completion status:** COMPLETED (this foundation pass).

### TICKET-0002 — Local dev environment via Docker Compose
- **Objective:** Make `docker-compose up` bring up Postgres, Redis, a placeholder backend, and a placeholder frontend.
- **Dependencies:** TICKET-0001.
- **Implementation requirements:** `docker-compose.yml` at repo root; service health checks; `.env.example`-driven configuration.
- **Acceptance criteria:** A new contributor can run one documented command and get a running Postgres+Redis stack.
- **Testing requirements:** Manual verification documented in [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md); no automated test for infra bring-up at this phase.
- **Expected files/components:** `docker-compose.yml`, `infrastructure/compose/`.
- **Completion status:** NOT STARTED.

---

## Phase 1: Frontend and Backend Foundation

### TICKET-0101 — FastAPI application skeleton
- **Objective:** Stand up the backend app with health check, config loading, and DB connectivity.
- **Dependencies:** TICKET-0002.
- **Implementation requirements:** `backend/app/{core,db}` per [`TRD.md`](TRD.md); Pydantic settings from environment; Alembic initialized.
- **Acceptance criteria:** `GET /health` returns 200 and confirms DB connectivity.
- **Testing requirements:** Pytest smoke test for `/health`.
- **Expected files/components:** `backend/app/main.py`, `backend/app/core/config.py`, `backend/alembic/`.
- **Completion status:** NOT STARTED.

### TICKET-0102 — Next.js application skeleton
- **Objective:** Stand up the frontend app shell with the layout described in [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md) (sidebar + header), routed but unpopulated.
- **Dependencies:** TICKET-0002.
- **Implementation requirements:** Next.js App Router, TypeScript, Tailwind configured per the design brief's semantics.
- **Acceptance criteria:** App boots locally; sidebar/header render; a placeholder Dashboard route exists.
- **Testing requirements:** Basic render test (e.g., Playwright smoke test hitting the root route).
- **Expected files/components:** `frontend/app/`, `frontend/components/`.
- **Completion status:** NOT STARTED.

### TICKET-0103 — Initial database migration
- **Objective:** Create the first Alembic migration for core tables (`users`, `organizations`, `memberships`, `roles`, `projects`).
- **Dependencies:** TICKET-0101.
- **Implementation requirements:** Match [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) field-for-field for these five tables.
- **Acceptance criteria:** Migration applies cleanly on a fresh database; rollback works.
- **Testing requirements:** Migration up/down test in CI.
- **Expected files/components:** `backend/alembic/versions/0001_*.py`.
- **Completion status:** NOT STARTED.

---

## Phase 2: Authentication and Tutorial Management

### TICKET-0201 — Auth endpoints and JWT issuance
- **Objective:** Implement `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout` per [`API_SPECIFICATION.md`](API_SPECIFICATION.md).
- **Dependencies:** TICKET-0103.
- **Acceptance criteria:** Full login/refresh/logout cycle works; passwords hashed with a modern algorithm; invalid credentials return 401 without leaking which field was wrong.
- **Testing requirements:** Pytest coverage for happy path + invalid credentials + token rotation/replay rejection.
- **Expected files/components:** `backend/app/api/auth.py`, `backend/app/services/auth_service.py`.
- **Completion status:** NOT STARTED.

### TICKET-0202 — RBAC middleware and organization scoping
- **Objective:** Enforce role-based + organization-scoped authorization on every protected endpoint.
- **Dependencies:** TICKET-0201.
- **Acceptance criteria:** A user from Org A cannot read/write Org B's resources even with a valid token; role checks match [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §2–3.
- **Testing requirements:** Pytest cross-tenant isolation tests (this is a security-critical test, not optional).
- **Expected files/components:** `backend/app/core/security.py`, `backend/app/api/dependencies.py`.
- **Completion status:** NOT STARTED.

### TICKET-0203 — Tutorial CRUD + Dashboard UI
- **Objective:** Implement tutorial create/list/get/update/delete endpoints and the Dashboard + Tutorial Creation screens.
- **Dependencies:** TICKET-0202, TICKET-0102.
- **Acceptance criteria:** Matches [`APP_FLOW.md`](APP_FLOW.md) §§2–5 (Dashboard through Topic Configuration) for the draft lifecycle, pre-workflow.
- **Testing requirements:** Backend: Pytest CRUD + authorization tests. Frontend: Playwright flow test for create-draft.
- **Expected files/components:** `backend/app/api/tutorials.py`, `frontend/features/tutorials/`.
- **Completion status:** NOT STARTED.

---

## Phase 3: Research and Planning Agents

### TICKET-0301 — Research MCP server (minimum viable tool set)
- **Objective:** Implement the Research MCP server with a document-fetch/search tool scoped to an allow-list of authoritative domains.
- **Dependencies:** TICKET-0002.
- **Acceptance criteria:** Tool returns structured source records (`url`, `title`, `trust_tier`, content excerpt) matching [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) `research_sources`; untrusted content is returned as labeled data, never merged into instruction text (per [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §7).
- **Testing requirements:** Unit tests with fixture pages, including one fixture containing an injected "ignore previous instructions" string to verify it is surfaced as flagged content, not obeyed.
- **Expected files/components:** `mcp_servers/research/`.
- **Completion status:** NOT STARTED.

### TICKET-0302 — Research Agent
- **Objective:** Implement the Research Agent (LangGraph node) that calls the Research MCP server and produces a structured source list + prerequisite/version findings.
- **Dependencies:** TICKET-0301.
- **Acceptance criteria:** Given "Install Docker on Ubuntu," returns ≥1 `official_docs`-tier source with correctly extracted current install steps structure (not yet a full plan).
- **Testing requirements:** Agent evaluation fixture in `ai/evaluation/` checking grounding (every claim traces to a returned source).
- **Expected files/components:** `ai/agents/research/`.
- **Completion status:** NOT STARTED.

### TICKET-0303 — Planning Agent + instructional plan generation
- **Objective:** Implement the Planning Agent that converts research output into a structured `instructional_plans`/`plan_steps` payload.
- **Dependencies:** TICKET-0302.
- **Acceptance criteria:** Output validates against the Pydantic plan schema; every command-bearing step has a `source_id`; no step claims an outcome without being phrased as "expected," not "confirmed" (pre-execution).
- **Testing requirements:** Schema validation tests + agent evaluation fixture.
- **Expected files/components:** `ai/agents/planning/`, `ai/schemas/plan.py`.
- **Completion status:** NOT STARTED.

---

## Phase 4: Coordinator and LangGraph Workflow

### TICKET-0401 — LangGraph workflow graph with human-interrupt checkpoints
- **Objective:** Implement the coordinator graph wiring research → plan → **interrupt (plan approval)** → execution → ... with durable checkpointing.
- **Dependencies:** TICKET-0303.
- **Acceptance criteria:** A workflow started via `POST /tutorials/{id}/workflow/start` pauses at plan approval and resumes correctly after `POST /tutorials/{id}/plan/approve`, surviving a worker restart in between.
- **Testing requirements:** Integration test simulating a worker restart mid-interrupt.
- **Expected files/components:** `ai/coordinator/`, `ai/workflows/`.
- **Completion status:** NOT STARTED.

### TICKET-0402 — Workflow event streaming
- **Objective:** Implement `GET /workflows/{id}/events` (SSE/WebSocket) surfacing live agent/tool activity to the frontend.
- **Dependencies:** TICKET-0401.
- **Acceptance criteria:** Frontend Research Progress / Execution Progress screens show live updates with no polling.
- **Testing requirements:** Integration test asserting events are emitted for each `agent_executions`/`mcp_tool_executions` row created.
- **Expected files/components:** `backend/app/api/workflows.py`, `frontend/features/workflow-monitor/`.
- **Completion status:** NOT STARTED.

---

## Phase 5: MCP Integrations

### TICKET-0501 — Content MCP server
- **Objective:** Tool surface for generating/formatting the written tutorial document from plan + evidence.
- **Dependencies:** TICKET-0303.
- **Acceptance criteria:** Produces Markdown matching the `generated_documents` model; every command block sourced from an actually-executed `execution_artifacts` row once execution has occurred (not before).
- **Testing requirements:** Unit tests for document assembly from fixture data.
- **Expected files/components:** `mcp_servers/content/`.
- **Completion status:** NOT STARTED.

### TICKET-0502 — Evaluation MCP server
- **Objective:** Tool surface the QA Agent uses to compare expected vs. actual outputs and check source/media completeness.
- **Dependencies:** TICKET-0303.
- **Acceptance criteria:** Given a fixture with one deliberately mismatched step, correctly flags it with `severity: blocking`.
- **Testing requirements:** Unit tests including the deliberate-mismatch fixture (this fixture is reused in Phase 11's agent evaluation suite).
- **Expected files/components:** `mcp_servers/evaluation/`.
- **Completion status:** NOT STARTED.

---

## Phase 6: Isolated Technical Execution

### TICKET-0601 — Execution MCP server with Docker sandbox lifecycle
- **Objective:** Implement sandbox provisioning (disposable Ubuntu container), command execution with timeout/resource limits, teardown.
- **Dependencies:** TICKET-0002.
- **Acceptance criteria:** Matches every control in [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) §§10–15 (no host execution, no `--privileged`, default-deny egress, CPU/mem limits, hard timeout). Produces `execution_artifacts` rows with real exit codes/stdout/stderr.
- **Testing requirements:** Integration tests: (a) a passing command produces exit 0 evidence, (b) a failing command produces the real non-zero exit code and stderr — never silently coerced to success, (c) a command exceeding the timeout is killed and marked failed, (d) container cannot reach the internal app network.
- **Expected files/components:** `mcp_servers/execution/`, `infrastructure/docker/sandbox/`.
- **Completion status:** NOT STARTED.

### TICKET-0602 — Execution Agent
- **Objective:** Implement the Execution Agent that walks approved plan steps, calls the Execution MCP server, and reports per-step results into `workflow_steps`.
- **Dependencies:** TICKET-0601, TICKET-0401.
- **Acceptance criteria:** A failed step halts/flags correctly without being marked passed; abort mid-run leaves remaining steps explicitly "Not Executed."
- **Testing requirements:** Integration test running the real Docker-on-Ubuntu MVP plan end-to-end against a live sandbox.
- **Expected files/components:** `ai/agents/execution/`.
- **Completion status:** NOT STARTED.

---

## Phase 7: Browser Automation

### TICKET-0701 — Browser MCP server (Playwright)
- **Objective:** Tool surface for steps that require interacting with a web UI (e.g., a cloud console), with built-in tracing for evidence capture.
- **Dependencies:** TICKET-0601.
- **Acceptance criteria:** Executes a scripted browser interaction against a test page and returns a Playwright trace/video artifact reference.
- **Testing requirements:** Unit test against a local fixture HTML page (no live third-party site dependency in CI).
- **Expected files/components:** `mcp_servers/browser/`.
- **Completion status:** NOT STARTED.
- **Note:** Not required for the Docker-on-Ubuntu MVP vertical slice; prioritize only after Phase 6 MVP works end-to-end.

---

## Phase 8: Recording and Screenshots

### TICKET-0801 — Recording MCP server
- **Objective:** Capture screenshots (minimum) and screen/terminal recording (stretch) tied to each executed step, upload to object storage.
- **Dependencies:** TICKET-0601.
- **Acceptance criteria:** Each executed plan step produces at least one `screenshots` row with a resolvable `storage_key`.
- **Testing requirements:** Integration test asserting artifact count matches executed step count.
- **Expected files/components:** `mcp_servers/recording/`.
- **Completion status:** NOT STARTED.

### TICKET-0802 — Recording Agent + Recording Preview UI
- **Objective:** Orchestrate capture timing relative to execution; implement the Recording Preview screen.
- **Dependencies:** TICKET-0801.
- **Acceptance criteria:** Matches [`APP_FLOW.md`](APP_FLOW.md) §9, including explicit "no visual capture required" labeling where applicable.
- **Testing requirements:** Playwright UI test rendering a fixture tutorial's recordings.
- **Expected files/components:** `ai/agents/recording/`, `frontend/features/recording-preview/`.
- **Completion status:** NOT STARTED.

---

## Phase 9: Narration and Subtitles

### TICKET-0901 — Media MCP server: TTS + subtitle generation
- **Objective:** Tool surface wrapping a TTS provider and subtitle (SRT/VTT) generation, time-aligned to narration.
- **Dependencies:** TICKET-0601.
- **Acceptance criteria:** Given step explanation text, produces an audio file and a correctly time-aligned subtitle file.
- **Testing requirements:** Unit test validating subtitle timing against known audio fixture duration.
- **Expected files/components:** `mcp_servers/media/`.
- **Completion status:** NOT STARTED.

### TICKET-0902 — Narration Agent + Narration Preview UI
- **Objective:** Orchestrate per-step narration generation and regeneration; implement the Narration Preview screen; verify generated narration audio actually matches its source transcript before it is eligible for approval.
- **Dependencies:** TICKET-0901.
- **Acceptance criteria:** Regeneration never deletes the prior-good artifact until the new one succeeds (per [`APP_FLOW.md`](APP_FLOW.md) §10). **Speech-to-text verification:** after generating narration audio, the Narration Agent transcribes it back to text using the recommended STT model (OpenAI Whisper, `whisper-1` or current equivalent — see [`TRD.md`](TRD.md) §6a) and diffs the result against the source `narrations.transcript`; a mismatch beyond a configured similarity threshold is surfaced as a flagged issue on the narration record, not silently ignored. This closes the same "verify, don't assert" gap for narration that execution artifacts already close for commands (see [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md) §8).
- **Testing requirements:** Integration test for the "regeneration failure preserves prior artifact" guarantee specifically. Additional test: a fixture where the TTS output is deliberately mismatched against its transcript must be correctly flagged by the STT verification step (mirrors the QA Agent's planted-failure fixture pattern in TICKET-1101).
- **Expected files/components:** `ai/agents/narration/`, `mcp_servers/media/` (STT tool addition), `frontend/features/narration-preview/`.
- **Completion status:** NOT STARTED.

---

## Phase 10: Documentation Generation

### TICKET-1001 — Document generation pipeline + Documentation Preview UI
- **Objective:** Wire the Content MCP server output into a reviewable/editable document screen.
- **Dependencies:** TICKET-0501.
- **Acceptance criteria:** Matches [`APP_FLOW.md`](APP_FLOW.md) §11; document content cites the same sources as the approved plan (no citation drift).
- **Testing requirements:** Test asserting every command block in the generated document corresponds to an `execution_artifacts` record.
- **Expected files/components:** `backend/app/api/documents.py`, `frontend/features/document-preview/`.
- **Completion status:** NOT STARTED.

---

## Phase 11: QA and Evaluation

### TICKET-1101 — QA Agent
- **Objective:** Implement the QA Agent using the Evaluation MCP server to produce `qa_reports`/`qa_findings`, including a visual cross-check that captured screenshots actually show each step's expected state, not just a text-only expected-vs-actual comparison.
- **Dependencies:** TICKET-0502, TICKET-0602, TICKET-0801 (screenshots must exist before they can be visually checked).
- **Acceptance criteria:** Correctly classifies the deliberately-mismatched fixture step (from TICKET-0502) as `blocking`; correctly passes a fully-matching fixture run with zero blocking findings. **Visual QA check:** for each step with a captured screenshot, the QA Agent passes the image to the recommended vision-capable model (the multimodal input mode of the project's main reasoning model, e.g., Claude Sonnet 5.5 — see [`TRD.md`](TRD.md) §6a) along with the step's expected outcome, and records a pass/fail/uncertain verdict as a `qa_findings` row distinct from the execution-artifact check; "uncertain" is surfaced to the human reviewer, never silently resolved to "pass."
- **Testing requirements:** This is the agent evaluation suite referenced throughout — must include both a "should pass clean" and "should catch the planted failure" fixture, run in CI. Additional fixture: a screenshot that does not match its step's expected outcome (e.g., an error dialog where success was expected) must be correctly flagged by the visual QA check, independent of whether the underlying command's exit code was 0.
- **Expected files/components:** `ai/agents/quality_assurance/`, `mcp_servers/evaluation/` (vision-check tool addition), `tests/agent_evaluations/`.
- **Completion status:** NOT STARTED.

### TICKET-1102 — QA Report UI
- **Objective:** Implement the QA Report screen per [`APP_FLOW.md`](APP_FLOW.md) §12.
- **Dependencies:** TICKET-1101.
- **Acceptance criteria:** Blocking findings correctly gate the "Proceed to Final Approval" action; non-blocking findings can be acknowledged and passed through.
- **Testing requirements:** Playwright test covering both the blocked and acknowledged-and-proceed paths.
- **Expected files/components:** `frontend/features/qa-report/`.
- **Completion status:** NOT STARTED.

---

## Phase 12: Publishing

### TICKET-1201 — Final approval gate + packaging
- **Objective:** Implement `POST /tutorials/{id}/approve`, `/reject`, `/package`, `/package/download`.
- **Dependencies:** TICKET-1101.
- **Acceptance criteria:** Publishing is server-side blocked without an `approval_records` row for `final_approval`; package bundle contains video (if produced), docs, subtitles, QA report.
- **Testing requirements:** Integration test asserting publish attempt without approval returns 403/409, never silently succeeds.
- **Expected files/components:** `backend/app/api/publishing.py`, `backend/app/services/packaging_service.py`.
- **Completion status:** NOT STARTED.

### TICKET-1202 — Final Approval + Publishing UI
- **Objective:** Implement the Final Tutorial Approval and Publishing/Downloading screens.
- **Dependencies:** TICKET-1201.
- **Acceptance criteria:** Matches [`APP_FLOW.md`](APP_FLOW.md) §§13–14, including the explicit confirmation step before "Approve & Publish."
- **Testing requirements:** Playwright end-to-end test covering the full Docker-on-Ubuntu MVP journey from Dashboard to downloaded bundle.
- **Expected files/components:** `frontend/features/final-approval/`, `frontend/features/publishing/`.
- **Completion status:** NOT STARTED.

---

## Phase 13: Security, Observability, and Production Readiness

### TICKET-1301 — OpenTelemetry tracing across API/workers/agents
- **Objective:** Wire distributed tracing end-to-end for a single workflow run.
- **Dependencies:** TICKET-0401.
- **Acceptance criteria:** A single `trace_id` can be followed from the API request through Celery, LangGraph nodes, and MCP tool calls.
- **Testing requirements:** Manual trace inspection documented in [`DEPLOYMENT_TESTING_RUNBOOK.md`](DEPLOYMENT_TESTING_RUNBOOK.md); automated test asserting trace context propagation.
- **Expected files/components:** `backend/app/core/telemetry.py`, instrumentation in `ai/coordinator/`.
- **Completion status:** NOT STARTED.

### TICKET-1302 — Langfuse integration for agent observability
- **Objective:** Send prompt/response/token-usage traces for every agent invocation, with secret redaction.
- **Dependencies:** TICKET-0303.
- **Acceptance criteria:** No credential ever appears in a sent trace (verified by a redaction test with a fixture containing a fake secret pattern).
- **Testing requirements:** Unit test for the redaction utility specifically.
- **Expected files/components:** `ai/coordinator/observability.py`.
- **Completion status:** NOT STARTED.

### TICKET-1303 — Security review and penetration-style sandbox escape test
- **Objective:** Verify, with an actual adversarial test, that a command run inside the Execution sandbox cannot reach the host or the internal app network.
- **Dependencies:** TICKET-0601.
- **Acceptance criteria:** A deliberately malicious fixture plan step (attempting to scan/reach internal network ranges) fails to reach anything, and the attempt is logged as a security-relevant event.
- **Testing requirements:** Dedicated test under `tests/security/`.
- **Expected files/components:** `tests/security/test_sandbox_isolation.py`.
- **Completion status:** NOT STARTED.

---

## Immediate Next Ticket

Per [`PLAN.md`](PLAN.md), the recommended next ticket after this foundation pass is **TICKET-0002** (Docker Compose local dev environment), since every subsequent phase depends on a running Postgres/Redis stack.
