# ADR-0002: Mandatory, Server-Enforced Human Approval Gates

## Status

Accepted.

## Context

The platform automates research, planning, execution, and content generation for technical tutorials that real learners may follow. An AI system that could silently execute unreviewed commands or publish unverified instructional content poses real risk (a learner could break their environment, or worse, run something harmful). The master project instruction explicitly required that the platform "must never claim that an operation succeeded without verifying its result" and that publishing requires human review.

## Decision

Two approval gates are mandatory and enforced **server-side** (not merely in the UI): (1) plan approval, required before any command execution begins; (2) final approval, required before a tutorial can be published/packaged for distribution. Neither gate can be satisfied programmatically by an agent — only by an authenticated human action creating an immutable `approval_records` row.

## Alternatives Considered

| Option | Pros | Cons | Why not chosen |
|---|---|---|---|
| Fully autonomous pipeline, no human checkpoints | Faster, "wow factor" demo | No safeguard against executing an unreviewed or hallucinated command; direct contradiction of the project's core safety requirement | Rejected outright — not a viable option for this product |
| UI-only approval gating (no server enforcement) | Simpler to implement | Trivially bypassable via direct API calls; not a real security boundary | Rejected — approval must be authoritative server-side per [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md) §16 |
| Single approval gate (only before publish, not before execution) | Fewer interruptions for the user | Allows unreviewed commands to execute in the sandbox before a human ever sees them — weaker safety posture even though execution is isolated | Rejected — plan review before execution is a distinct and necessary checkpoint, not redundant with final approval |

## Consequences

- Every workflow implementation (coordinator graph, API endpoints) must treat these two gates as blocking preconditions, not optional UI affordances.
- This shapes the LangGraph workflow design to require durable human-interrupt checkpoints (see [`../TRD.md`](../TRD.md) §5, §8) rather than a simple linear chain.
- UI design (see [`../APP_FLOW.md`](../APP_FLOW.md) §§7, 13) must make both gates clearly deliberate actions, not accidental single clicks.

## Related Documents

[`../PRD.md`](../PRD.md) §12, [`../SECURITY_ACCESS.md`](../SECURITY_ACCESS.md) §16, [`../AI_GUARDRAILS.md`](../AI_GUARDRAILS.md) §1 and §11, [`../APP_FLOW.md`](../APP_FLOW.md) §§7 and 13.
