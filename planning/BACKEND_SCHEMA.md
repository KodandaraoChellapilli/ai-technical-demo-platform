# Backend Schema Document

**Status: PROPOSED** — no migrations exist yet. This is the target data model for PostgreSQL + pgvector described in [`TRD.md`](TRD.md). Field lists are the MVP-necessary set; extend via ADR, not silently.

---

## 1. Design Notes

- All tables use UUID primary keys (`gen_random_uuid()`), `created_at`/`updated_at` timestamps (UTC), and soft references to `organization_id` for multi-tenant isolation, enforced at the repository layer and ideally via Postgres row-level security (deferred decision — record as ADR when implemented).
- Every table that represents AI-generated content carries a `generated_by` (agent/model identifier) and a `verification_status` where applicable, so the UI's "unverified vs. verified vs. approved" distinction ([`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md)) is backed by real data, not inferred.
- Retention: raw execution logs and media default to 90-day retention unless attached to a published tutorial (indefinite, until org deletes); exact policy is configurable per organization — see [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md).

## 2. Entities

### `users`
**Purpose:** Platform accounts.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| email | text, unique | |
| hashed_password | text | nullable if SSO-only (future) |
| full_name | text | |
| created_at / updated_at | timestamptz | |
| last_login_at | timestamptz | nullable |

### `organizations`
**Purpose:** Tenant boundary.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| name | text | |
| slug | text, unique | |
| created_at / updated_at | timestamptz | |

### `memberships`
**Purpose:** Join table linking users to organizations with a role.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| user_id | UUID (FK → users.id) | |
| organization_id | UUID (FK → organizations.id) | |
| role_id | UUID (FK → roles.id) | |
| created_at | timestamptz | |
| Constraint | unique(user_id, organization_id) | one role per user per org for MVP |

### `roles`
**Purpose:** Named RBAC roles (instructor, reviewer, administrator). See [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| name | text, unique | `instructor` \| `reviewer` \| `administrator` |
| permissions | jsonb | structured permission set, not free text |

### `projects`
**Purpose:** Grouping of tutorials within an organization (e.g., "Cloud Fundamentals Course").
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| organization_id | UUID (FK) | |
| name | text | |
| description | text | nullable |
| created_by | UUID (FK → users.id) | |
| created_at / updated_at | timestamptz | |

### `tutorials`
**Purpose:** The central work item — one tutorial generation lifecycle.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| project_id | UUID (FK) | |
| title | text | |
| status | enum | `draft, researching, plan_review, executing, recording, narrating, documenting, qa, final_review, published, failed, cancelled` |
| created_by | UUID (FK → users.id) | |
| created_at / updated_at | timestamptz | |
| Index | (project_id, status) | dashboard filtering |

### `learning_objectives`
**Purpose:** The structured input for a tutorial (one-to-one with `tutorials` for MVP; modeled separately for future multi-objective tutorials).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK, unique) | |
| raw_text | text | instructor's free-text input |
| domain | text | e.g., `docker`, `aws`, `kubernetes` |
| target_versions | jsonb | nullable, e.g., `{"os": "ubuntu-22.04"}` |
| constraints | jsonb | nullable free-form constraints |

### `research_sources`
**Purpose:** Authoritative documentation/sources discovered by the Research Agent.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| url | text | |
| title | text | |
| trust_tier | enum | `official_docs, vendor_blog, community, unknown` — see [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md) trust boundaries |
| retrieved_at | timestamptz | |
| content_hash | text | for dedup / change detection |
| embedding | vector(1536) | pgvector; for semantic dedup/retrieval across tutorials. Dimension matches the recommended embedding model (OpenAI `text-embedding-3-small`) — see [`TRD.md`](TRD.md) §6a; if a different embedding model is chosen, update this column's dimension to match |

### `instructional_plans`
**Purpose:** One structured plan per tutorial (versioned on regeneration).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| version | integer | increments on regeneration |
| status | enum | `draft, approved, superseded` |
| approved_by | UUID (FK → users.id) | nullable until approved |
| approved_at | timestamptz | nullable |
| created_at | timestamptz | |
| Constraint | unique(tutorial_id, version) | |

### `plan_steps`
**Purpose:** Individual steps within an instructional plan.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| plan_id | UUID (FK → instructional_plans.id) | |
| sequence | integer | ordering |
| command | text | nullable (some steps are explanatory-only) |
| explanation | text | |
| expected_output | text | |
| source_id | UUID (FK → research_sources.id) | nullable but should be populated for command-bearing steps |
| created_at | timestamptz | |
| Index | (plan_id, sequence) unique | |

### `workflow_executions`
**Purpose:** One LangGraph workflow run instance per tutorial (allows re-runs/retries as distinct records).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| status | enum | `running, succeeded, failed, cancelled` |
| started_at / ended_at | timestamptz | |
| checkpoint_ref | text | pointer into LangGraph checkpoint store |

### `workflow_steps`
**Purpose:** Coordinator-level stage tracking (research/plan/execute/record/narrate/document/qa/publish), distinct from `plan_steps` (which are the instructional commands).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| workflow_execution_id | UUID (FK) | |
| stage | enum | matches `tutorials.status` stage values |
| status | enum | `pending, running, succeeded, failed, skipped` |
| started_at / ended_at | timestamptz | |
| error_detail | text | nullable; populated verbatim on failure, never summarized away |

### `agent_executions`
**Purpose:** Record of each individual agent invocation (research agent run #3, planning agent run #1, etc.) for audit and evaluation.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| workflow_step_id | UUID (FK) | |
| agent_name | text | `research, planning, execution, recording, narration, qa` |
| model_provider | text | e.g., `anthropic`, `openai` |
| model_name | text | |
| input_summary | jsonb | structured input (not full raw prompt, to bound row size — full prompt/response goes to Langfuse per `TRD.md` §14) |
| output_summary | jsonb | structured output |
| token_usage | jsonb | nullable |
| started_at / ended_at | timestamptz | |

### `mcp_tool_executions`
**Purpose:** Record of each MCP tool call made by an agent — the core audit trail for "did this actually happen."
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| agent_execution_id | UUID (FK) | |
| mcp_server | text | e.g., `execution`, `research`, `recording` |
| tool_name | text | |
| input_payload | jsonb | |
| output_payload | jsonb | |
| status | enum | `succeeded, failed, denied` — `denied` for permission-boundary rejections |
| started_at / ended_at | timestamptz | |

### `execution_environments`
**Purpose:** Disposable sandbox instances used for a workflow run.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| workflow_execution_id | UUID (FK) | |
| environment_type | text | e.g., `docker:ubuntu-22.04` |
| container_ref | text | container ID/handle |
| resource_limits | jsonb | CPU/memory/timeout actually applied |
| destroyed_at | timestamptz | nullable until teardown confirmed |

### `execution_artifacts`
**Purpose:** Raw stdout/stderr/exit-code evidence per executed plan step — the literal proof behind any "this command works" claim.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| execution_environment_id | UUID (FK) | |
| plan_step_id | UUID (FK) | |
| exit_code | integer | |
| stdout | text | |
| stderr | text | |
| executed_at | timestamptz | |

### `recordings`
**Purpose:** Video recording metadata (pointer into object storage).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| plan_step_id | UUID (FK) | nullable (some recordings span multiple steps) |
| storage_key | text | S3-compatible object key |
| duration_seconds | numeric | nullable |
| created_at | timestamptz | |

### `screenshots`
**Purpose:** Still-image evidence per step.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| plan_step_id | UUID (FK) | |
| storage_key | text | |
| captured_at | timestamptz | |

### `narrations`
**Purpose:** Generated voice audio per step.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| plan_step_id | UUID (FK) | |
| storage_key | text | audio file |
| transcript | text | |
| voice_id | text | |
| language | text | default `en` |
| created_at | timestamptz | |

### `subtitles`
**Purpose:** Subtitle track synced to narration.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| storage_key | text | e.g., `.srt`/`.vtt` file |
| language | text | default `en` |
| created_at | timestamptz | |

### `generated_documents`
**Purpose:** Written tutorial document (Markdown/PDF) — versioned on edit/regeneration.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| version | integer | |
| format | enum | `markdown, pdf` |
| storage_key | text | |
| created_by | UUID (FK → users.id) | nullable if system-generated and not yet human-edited |
| created_at | timestamptz | |

### `qa_reports`
**Purpose:** QA Agent's structured pass/fail analysis.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| workflow_execution_id | UUID (FK) | |
| summary | jsonb | counts by severity |
| created_at | timestamptz | |

### `qa_findings`
**Purpose:** Individual QA findings tied to a specific plan step.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| qa_report_id | UUID (FK) | |
| plan_step_id | UUID (FK) | |
| severity | enum | `blocking, warning, info` |
| expected | text | |
| actual | text | |
| acknowledged_by | UUID (FK → users.id) | nullable |
| acknowledged_at | timestamptz | nullable |

### `approval_records`
**Purpose:** Immutable audit record of every human approval/rejection gate (plan approval, final publish approval).
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| gate | enum | `plan_approval, final_approval` |
| decision | enum | `approved, rejected` |
| decided_by | UUID (FK → users.id) | |
| comment | text | nullable |
| decided_at | timestamptz | |
| Constraint | append-only | never updated/deleted — new decisions create new rows |

### `publishing_records`
**Purpose:** Record of a tutorial package being produced/published.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| tutorial_id | UUID (FK) | |
| bundle_storage_key | text | |
| published_by | UUID (FK → users.id) | |
| published_at | timestamptz | |

### `audit_logs`
**Purpose:** General security/activity audit trail (logins, role changes, deletions) — distinct from `mcp_tool_executions`, which is agent-action-specific.
| Field | Type | Notes |
|---|---|---|
| id | UUID (PK) | |
| organization_id | UUID (FK) | |
| actor_user_id | UUID (FK) | nullable for system actions |
| action | text | e.g., `role_changed`, `tutorial_deleted` |
| target_type / target_id | text / UUID | polymorphic reference |
| metadata | jsonb | |
| created_at | timestamptz | |

## 3. Entity-Relationship Diagram

```mermaid
erDiagram
    ORGANIZATIONS ||--o{ MEMBERSHIPS : has
    USERS ||--o{ MEMBERSHIPS : has
    ROLES ||--o{ MEMBERSHIPS : defines
    ORGANIZATIONS ||--o{ PROJECTS : owns
    PROJECTS ||--o{ TUTORIALS : contains
    TUTORIALS ||--|| LEARNING_OBJECTIVES : has
    TUTORIALS ||--o{ RESEARCH_SOURCES : gathers
    TUTORIALS ||--o{ INSTRUCTIONAL_PLANS : has
    INSTRUCTIONAL_PLANS ||--o{ PLAN_STEPS : contains
    PLAN_STEPS }o--|| RESEARCH_SOURCES : cites
    TUTORIALS ||--o{ WORKFLOW_EXECUTIONS : runs
    WORKFLOW_EXECUTIONS ||--o{ WORKFLOW_STEPS : tracks
    WORKFLOW_STEPS ||--o{ AGENT_EXECUTIONS : invokes
    AGENT_EXECUTIONS ||--o{ MCP_TOOL_EXECUTIONS : calls
    WORKFLOW_EXECUTIONS ||--o{ EXECUTION_ENVIRONMENTS : provisions
    EXECUTION_ENVIRONMENTS ||--o{ EXECUTION_ARTIFACTS : produces
    PLAN_STEPS ||--o{ EXECUTION_ARTIFACTS : evidences
    PLAN_STEPS ||--o{ RECORDINGS : captured_by
    PLAN_STEPS ||--o{ SCREENSHOTS : captured_by
    PLAN_STEPS ||--o{ NARRATIONS : narrated_by
    TUTORIALS ||--o{ SUBTITLES : has
    TUTORIALS ||--o{ GENERATED_DOCUMENTS : has
    TUTORIALS ||--o{ QA_REPORTS : has
    QA_REPORTS ||--o{ QA_FINDINGS : contains
    PLAN_STEPS ||--o{ QA_FINDINGS : flagged_by
    TUTORIALS ||--o{ APPROVAL_RECORDS : has
    TUTORIALS ||--o{ PUBLISHING_RECORDS : has
    ORGANIZATIONS ||--o{ AUDIT_LOGS : logs
```

This diagram is duplicated as a standalone file at [`architecture/database_erd.mmd`](architecture/database_erd.mmd) for diagram tooling that prefers a bare `.mmd` file.

## 4. Explicitly Not Modeled Yet

- Billing/usage tables — deferred until a pricing model exists (future feature per [`PRD.md`](PRD.md)).
- Learner-facing catalog/consumption tables — out of MVP scope.
- Multi-language narration variants as first-class rows beyond the `language` column on `narrations`/`subtitles` — the column exists for forward compatibility, but multi-language *generation* is not MVP.
