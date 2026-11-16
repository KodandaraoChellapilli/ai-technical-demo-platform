# Solution Architecture Proposal

**AI-Powered Technical Demo Automation Platform**

This document is the polished, assignment-facing architecture proposal. It summarizes and cross-references the detailed engineering documents in [`../`](../) rather than duplicating them line-for-line. No performance numbers, cost savings, or completion dates are claimed here beyond what is explicitly marked as planned/proposed.

---

## 1. Executive Summary

The platform automates the production of verified technical tutorials: an instructor submits a learning objective, and a coordinated set of AI agents research authoritative sources, draft an instructional plan, execute it in an isolated sandbox, capture evidence (recordings/screenshots), generate narration and subtitles, and assemble written documentation — all gated by human review before anything is executed or published. The defining architectural commitment is that **no instructional claim is allowed to exist without either a cited authoritative source or actual execution evidence behind it.**

## 2. Business Problem

Manual technical-tutorial production is slow (hours per tutorial), inconsistent across authors, and decays as underlying tools change versions. Generic "AI video generator" tools solve the speed problem but not the accuracy problem — they do not execute the commands they describe. Full detail: [`../PRD.md`](../PRD.md) §3.

## 3. Proposed Solution

A human-in-the-loop, multi-agent pipeline with two hard approval gates (plan approval before execution, final approval before publishing), built on a documented, fixed technology stack (see §9) so that every stage of the pipeline produces a structured, auditable artifact rather than opaque free text.

## 4. Functional Requirements

Summarized in [`../PRD.md`](../PRD.md) §6; MVP scope is a single vertical slice (Docker-on-Ubuntu, English, single organization) exercising the full pipeline end-to-end before any additional technical domain is added.

## 5. High-Level Architecture

```
Instructor UI (Next.js)
        │
        ▼
FastAPI Backend ── Auth/RBAC ── PostgreSQL + pgvector, Redis
        │
        ▼
Celery Worker → LangGraph Coordinator
        │
        ├── Research Agent ──► Research MCP Server
        ├── Planning Agent  ──► (LLM-only; consumes Research output)
        ├── Execution Agent ──► Execution MCP Server ──► Disposable Docker Sandbox
        ├── Recording Agent ──► Recording MCP Server ──► Object Storage
        ├── Narration Agent ──► Media MCP Server (TTS + subtitles) ──► Object Storage
        └── QA Agent         ──► Evaluation MCP Server
        │
        ▼
Human Approval Gates (Plan, Final) ──► Packaging ──► Publishing/Download
```

Full diagram: [`../architecture/system_architecture.mmd`](../architecture/system_architecture.mmd). Full technical detail: [`../TRD.md`](../TRD.md).

## 6. Agent Responsibilities

| Agent | Responsibility |
|---|---|
| Coordinator | Workflow state, delegation, retries, human-interrupt checkpoints |
| Research | Authoritative source discovery, prerequisite/version identification |
| Planning | Structured instructional plan generation from research |
| Execution | Isolated sandbox command execution, evidence capture |
| Recording | Screenshot/video capture tied to steps |
| Narration | Voice + subtitle generation |
| Quality Assurance | Expected-vs-actual validation, source/media completeness checks |

Full detail: [`../PLAN.md`](../PLAN.md) §11, [`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) §4.

## 7. MCP Architecture

Seven MCP servers (Research, Content, Execution, Browser, Recording, Media, Evaluation) provide the only path agents have to affect the outside world, giving a uniform audit/permission boundary between "the model decided to do X" and "X actually happened." Full detail: [`../TRD.md`](../TRD.md) §7, [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md) §10.

## 8. Model Selection

Provider-abstracted model layer supporting Claude and GPT model families; no agent hardcodes a specific model, so model selection is a configuration decision per-agent (e.g., a stronger model for planning synthesis, a cheaper/faster model for structured QA-checklist validation). MVP wires up one provider/model pair end-to-end; the abstraction exists to avoid lock-in, not to claim multi-provider support is already tested.

**All models below are recommendations, not implemented integrations** — none has a configured API key or a tested end-to-end run in this repository. Full rationale per row: [`../TRD.md`](../TRD.md) §6a.

| Task category | Recommended model(s) | Responsibility |
|---|---|---|
| Main reasoning & orchestration | Claude Sonnet 5.5 (default) / Claude Opus 5.5 (harder domains) / GPT-5-series flagship (second provider) | Plan synthesis, coordinator judgment calls |
| Technical research | Same model family, called with mandatory tool-use via the Research MCP server | Grounded source discovery and synthesis — never un-sourced answers |
| Code / command generation | Same model family, low/zero-temperature calling configuration | Drafting the literal shell commands a plan step will execute |
| Instructional script generation | Same model family, project-specific instructional-writing prompts | Step explanations and the narration transcript derived from them |
| Image / screenshot understanding | Multimodal image input on the same Claude/GPT model already selected | QA cross-check: does a captured screenshot show the expected state |
| Text-to-speech (narration) | ElevenLabs (primary) or OpenAI TTS (alternative) — provider ADR pending | Converting narration scripts into per-step audio |
| Speech-to-text (transcription) | OpenAI Whisper | QA verification that generated narration audio matches its source transcript, before approval |
| Embeddings / RAG retrieval | OpenAI `text-embedding-3-small` (1536-dim, matches the schema's `vector(1536)` column) or Voyage AI as a Claude-aligned alternative | Semantic dedup/retrieval of research sources across tutorials |

Two of these (image/screenshot QA checks and narration-audio verification via speech-to-text) are newly identified verification opportunities consistent with this platform's "verify, don't assert" principle ([`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) §8) — they are not yet reflected in the corresponding [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md) tickets (QA Agent, Narration Agent) and should be folded into those tickets' scope when picked up, rather than assumed already planned there.

## 9. Technology Choices

| Layer | Technology | Why |
|---|---|---|
| Frontend | Next.js, TypeScript, Tailwind | Enterprise dashboard needs, strong typing against backend schemas |
| Backend | FastAPI, Pydantic | Native structured-output validation, Python-native for agent integration |
| Orchestration | LangGraph | Stateful, resumable, human-interrupt-capable workflow graph |
| Data | PostgreSQL + pgvector, Redis | Single store for relational + embedding data at MVP scale; mature queue broker |
| Automation | Playwright, Docker, FFmpeg | Tracing/recording-capable browser automation; standard isolation primitive; standard media assembly tool |
| Integration | Python MCP SDK | Uniform tool-call audit/permission boundary |
| Background jobs | Celery + Redis | Mature async task queue fitting the Python stack |
| Observability | OpenTelemetry + Langfuse | Generic service tracing plus LLM-specific prompt/response/cost observability |
| Storage | S3-compatible object storage | Keeps relational DB small; portable across self-hosted/cloud |

Full justification and alternatives considered: [`../TRD.md`](../TRD.md) §16.

## 10. Security Architecture

RBAC with organization-scoped tenant isolation; mandatory disposable-sandbox execution with no host access, default-deny egress, resource limits, and hard timeouts; explicit prompt-injection defenses treating all retrieved content as untrusted data; source trust tiers gating what can be cited in an approved plan; two server-enforced human approval gates. Full detail: [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md).

## 11. Memory and Workflow State

Workflow state is held in LangGraph's checkpoint mechanism (durable, resumable across worker restarts) backed by Postgres/Redis, not in-process memory — a human-interrupt (approval gate) can pause a workflow for an arbitrary amount of real time without losing progress. Research-source embeddings in pgvector support semantic deduplication across tutorials within an organization's tenant boundary.

## 12. Agent Evaluation

Fixture-based evaluations in `ai/evaluation/` and `tests/agent_evaluations/` check: Research Agent grounding (every claim traces to a real source), Planning Agent schema conformance, and — most importantly — the QA Agent's ability to correctly flag a deliberately planted failing step as blocking. This last evaluation directly tests the product's central trust claim and is treated as the most important automated check in the system. Full detail: [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md) Phase 11.

## 13. Observability

OpenTelemetry traces a single workflow run across API → Celery → LangGraph → MCP tool calls; Langfuse captures per-agent prompt/response/token-usage data with mandatory secret redaction before any trace is sent. Full detail: [`../TRD.md`](../TRD.md) §14.

## 14. Cost Management

Architected-in cost controls: per-organization rate limits on workflow-start/regeneration, hard execution timeouts and CPU/memory limits per sandbox, and token-usage logging per agent invocation to make future cost analysis possible. No cost model or measured savings exist yet — this is deliberately not claimed. Full detail: [`../PLAN.md`](../PLAN.md) §23.

## 15. End-to-End Workflow

```
Objective → Research → Plan → [HUMAN APPROVAL GATE] → Execute (isolated sandbox)
  → Record → Narrate → Document → QA → [HUMAN APPROVAL GATE] → Package → Publish/Download
```
Full per-screen flow: [`../APP_FLOW.md`](../APP_FLOW.md). Lifecycle diagram: [`../architecture/tutorial_lifecycle.mmd`](../architecture/tutorial_lifecycle.mmd).

## 16. Automation vs. Human Review

Automation handles research, drafting, execution, and media generation; humans retain two irreducible decision points — approving the plan before anything executes, and approving the finished bundle before it publishes. This is a fixed product requirement, not a configurable convenience, specifically because an AI system that can silently publish unverified technical instructions is the exact failure mode this platform exists to prevent. Full detail: [`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) §1, §11.

## 17. Implementation Roadmap

Fourteen phases (Phase 0 foundation through Phase 13 production readiness), with an explicit priority: get one technical domain (Docker-on-Ubuntu) working end-to-end before expanding to additional domains (AWS, Kubernetes, CI/CD, SQL, security labs). Full backlog: [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md).

## 18. Scalability

MVP is deliberately scoped to modest concurrent-workflow volume on a conventional Postgres+Redis+Celery stack; higher-scale components (dedicated vector DB, Kubernetes-based execution, a more durable workflow engine) are identified as explicit future options to adopt only if the MVP's measured load actually requires them, not pre-built speculatively. Full detail: [`../TRD.md`](../TRD.md) §16 "Deferred" notes.

Scaling to **additional technical subjects** (AWS, Kubernetes, CI/CD, SQL, cybersecurity labs) beyond the Docker-on-Ubuntu MVP is a separate concern from infrastructure load — the architecture is designed so a new domain only requires new prompt/plan templates and, at most, a scoped MCP tool addition, never a change to the coordinator graph, agent set, or schema. Full detail and a per-domain cost table: [`IMPLEMENTATION_APPROACH.md`](IMPLEMENTATION_APPROACH.md) §12.

## 19. Risks

| Risk | Mitigation |
|---|---|
| LLM-hallucinated commands presented as fact | Mandatory execution-based verification before any "confirmed" claim |
| Non-authoritative/outdated sources cited | Source trust tiers; community-tier sources cannot be the sole citation for an executable step |
| Sandbox escape or resource abuse | Disposable containers, default-deny egress, CPU/memory limits, hard timeouts, dedicated isolation tests |
| Prompt injection via scraped content | Untrusted-data framing at the prompt layer; anomalous instruction-like content is flagged, never obeyed |
| Drift into unsupervised autonomy | Approval gates enforced server-side, not just in the UI |

Full detail: [`../PRD.md`](../PRD.md) §14.

## 20. Success Metrics

Plan grounding rate, execution verification rate (target: 100%, a hard requirement rather than an aspiration), QA mismatch catch rate on planted failures, human review time per tutorial. No values are reported as already measured. Full detail: [`../PRD.md`](../PRD.md) §13.

## 21. Conclusion

The proposed architecture treats verification as a structural property of the system — enforced through typed schemas, mandatory execution evidence, trust-tiered sourcing, and server-side approval gates — rather than as a property the system merely asserts about itself. The accompanying ten engineering documents in [`../`](../) and the fourteen-phase ticket backlog in [`../FEATURE_TICKETS.md`](../FEATURE_TICKETS.md) provide the concrete path from this proposal to a working Docker-on-Ubuntu MVP and beyond.
