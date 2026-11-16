# API Specification

**Status: PROPOSED** — contract baseline for the FastAPI backend in [`TRD.md`](TRD.md). No endpoints are implemented yet. All schemas below are illustrative Pydantic-shaped examples, not final field-for-field contracts — they will be refined during Phase 1–2 implementation (see [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md)).

---

## 1. Conventions

- Base path: `/api/v1`.
- JSON request/response bodies; `Content-Type: application/json` except file/media downloads.
- All timestamps ISO 8601 UTC.
- All list endpoints are paginated: `?page=`, `?page_size=` (default 20, max 100), response envelope `{ "items": [...], "page": 1, "page_size": 20, "total": 142 }`.
- Resource IDs are UUIDv4 strings.

## 2. Versioning

- URL path versioning (`/api/v1/...`). Breaking changes require a new version prefix; additive fields are allowed within a version.

## 3. Authentication

- `Authorization: Bearer <access_token>` on all endpoints except `/auth/register`, `/auth/login`, `/auth/refresh`.
- Access tokens are short-lived JWTs; refresh tokens are longer-lived and rotated on use. Exact TTLs are a configuration detail, not fixed in this document.

## 4. Authorization

- Every request resolves to an authenticated user + an organization context (via membership). Endpoints under `/projects/{project_id}/...` and `/tutorials/{tutorial_id}/...` verify the resource belongs to a project within the caller's organization before any further processing — see [`SECURITY_ACCESS.md`](SECURITY_ACCESS.md).
- Role checks (`instructor`, `reviewer`, `administrator`) are enforced per endpoint; approval-gate endpoints additionally require the `can_approve` permission, which is not automatically granted to the `instructor` role in every organization configuration (configurable — some orgs may require a separate `reviewer` to approve).

## 5. Request/Response Formats

Standard envelope for single-resource responses:
```json
{ "data": { ... }, "meta": { "request_id": "..." } }
```
Standard error envelope:
```json
{ "error": { "code": "VALIDATION_ERROR", "message": "title must be between 5 and 120 characters", "details": [ ... ] } }
```

## 6. Validation

- All request bodies validated against Pydantic schemas server-side regardless of client-side validation; invalid requests return `422` with per-field details.

## 7. Pagination

- See Conventions above. Cursor-based pagination is deferred unless offset pagination proves insufficient at scale (not expected at MVP volume).

## 8. Error Responses

| HTTP Status | Meaning |
|---|---|
| 400 | Malformed request |
| 401 | Missing/invalid auth |
| 403 | Authenticated but not authorized for this resource/action |
| 404 | Resource not found or not visible to caller's organization |
| 409 | Conflict (e.g., approving a plan that was already superseded) |
| 422 | Validation error |
| 429 | Rate limited |
| 500 | Unexpected server error (logged with request_id for correlation) |

## 9. Idempotency

- Mutating endpoints that trigger side effects with cost (workflow start, regeneration, publish) accept an optional `Idempotency-Key` header; replaying the same key returns the original result rather than re-triggering the action.

## 10. Rate Limiting

- Per-organization and per-user rate limits apply to workflow-start and regeneration endpoints specifically (these trigger LLM/compute cost) — exact limits are a deployment configuration, not hardcoded in this spec.

---

## 11. Endpoint Groups

### Authentication
| Method | Path | Purpose | Auth |
|---|---|---|---|
| POST | `/auth/register` | Create user + organization | None |
| POST | `/auth/login` | Issue access/refresh tokens | None |
| POST | `/auth/refresh` | Rotate access token | Refresh token |
| POST | `/auth/logout` | Revoke refresh token | Access token |

**Example — `POST /auth/login`**
Request:
```json
{ "email": "instructor@example.com", "password": "********" }
```
Response:
```json
{ "data": { "access_token": "...", "refresh_token": "...", "user": { "id": "...", "email": "instructor@example.com" } } }
```
Errors: `401` invalid credentials; `422` malformed email.

### Users
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/users/me` | Current user profile + memberships | User |
| PATCH | `/users/me` | Update profile | User |
| GET | `/organizations/{org_id}/members` | List members | Administrator |
| POST | `/organizations/{org_id}/members` | Invite/add member with role | Administrator |
| PATCH | `/organizations/{org_id}/members/{user_id}` | Change role | Administrator |

### Projects
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/projects` | List projects in caller's org | User |
| POST | `/projects` | Create project | Instructor+ |
| GET | `/projects/{project_id}` | Get project | User (org-scoped) |
| PATCH | `/projects/{project_id}` | Update project | Instructor+ |
| DELETE | `/projects/{project_id}` | Archive project | Administrator |

### Tutorials
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/projects/{project_id}/tutorials` | List tutorials (paginated, filterable by status) | User |
| POST | `/projects/{project_id}/tutorials` | Create draft tutorial | Instructor+ |
| GET | `/tutorials/{id}` | Get tutorial detail | User (org-scoped) |
| PATCH | `/tutorials/{id}` | Update objective/config while in draft | Instructor+ |
| DELETE | `/tutorials/{id}` | Delete draft tutorial | Instructor+ (own) / Administrator |

**Example — `POST /projects/{project_id}/tutorials`**
Request:
```json
{ "title": "Install Docker on Ubuntu", "objective": { "raw_text": "Teach a beginner to install Docker Engine on Ubuntu 22.04", "domain": "docker" } }
```
Response: `201` with the created tutorial resource, `status: "draft"`.

### Research
| Method | Path | Purpose | Auth |
|---|---|---|---|
| POST | `/tutorials/{id}/workflow/start` | Kick off research→plan workflow | Instructor+ |
| GET | `/tutorials/{id}/research-sources` | List discovered sources | User |
| GET | `/workflows/{workflow_id}/events` | SSE/WebSocket stream of agent activity | User |
| POST | `/workflows/{workflow_id}/cancel` | Cancel an in-flight workflow | Instructor+ |

### Instructional Planning
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/tutorials/{id}/plan` | Get current plan + steps | User |
| PATCH | `/tutorials/{id}/plan` | Edit plan steps | Instructor+ |
| POST | `/tutorials/{id}/plan/regenerate` | Request regeneration (optionally scoped to one step) | Instructor+ |
| POST | `/tutorials/{id}/plan/approve` | **Approval Gate 1** — approve plan, unlock execution | Instructor+ with `can_approve` |

**Example — plan resource shape**
```json
{
  "data": {
    "id": "plan_123",
    "version": 2,
    "status": "draft",
    "steps": [
      {
        "id": "step_1",
        "sequence": 1,
        "command": "sudo apt-get update",
        "explanation": "Refresh the package index before installing Docker's dependencies.",
        "expected_output": "Exit code 0; package lists updated.",
        "source": { "url": "https://docs.docker.com/engine/install/ubuntu/", "trust_tier": "official_docs" }
      }
    ]
  }
}
```

### Workflow Execution
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/workflows/{id}` | Workflow execution status/summary | User |
| POST | `/workflows/{id}/abort` | Abort execution | Instructor+ |
| POST | `/workflows/{id}/steps/{step_id}/retry` | Retry a single failed step | Instructor+ |

### Agent Monitoring
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/workflows/{id}/agent-executions` | List agent invocations for this run | User |
| GET | `/agent-executions/{id}/mcp-calls` | List MCP tool calls for one agent invocation (audit detail) | User |

### Execution Environments
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/workflows/{id}/environments` | List sandbox environments used | User |
| GET | `/environments/{id}/artifacts` | List execution artifacts (stdout/stderr/exit code) | User |

### Recordings
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/tutorials/{id}/recordings` | List recordings/screenshots | User |
| GET | `/recordings/{id}` | Get recording metadata + signed media URL | User |

### Narration
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/tutorials/{id}/narration` | List per-step narration | User |
| POST | `/tutorials/{id}/narration/regenerate` | Regenerate narration (full or scoped to a step) | Instructor+ |

### Documents
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/tutorials/{id}/document` | Get current generated document | User |
| PATCH | `/tutorials/{id}/document` | Edit document content | Instructor+ |
| POST | `/tutorials/{id}/document/regenerate` | Regenerate document (full or by section) | Instructor+ |

### QA
| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/tutorials/{id}/qa-report` | Get latest QA report + findings | User |
| POST | `/qa-findings/{id}/acknowledge` | Acknowledge a non-blocking finding | Instructor+ |

### Publishing
| Method | Path | Purpose | Auth |
|---|---|---|---|
| POST | `/tutorials/{id}/approve` | **Approval Gate 2** — final approval | Instructor+ with `can_approve` |
| POST | `/tutorials/{id}/reject` | Reject with required comment, routes back to relevant stage | Instructor+ with `can_approve` |
| POST | `/tutorials/{id}/package` | Build downloadable bundle | Instructor+ |
| GET | `/tutorials/{id}/package/download` | Download bundle (signed URL redirect) | User |

---

## 12. External Integrations (Documented, Not Yet Configured)

| Integration | Purpose | Notes |
|---|---|---|
| LLM Providers (Anthropic, OpenAI) | Agent reasoning, generation | Abstracted behind a provider-neutral interface per [`TRD.md`](TRD.md) §6; **no credentials are configured in this repository** |
| Research/search provider | Authoritative documentation lookup | Specific provider **not yet selected** — to be recorded as an ADR in [`planning/decisions/`](decisions/) |
| TTS service | Narration audio generation | Provider **not yet selected** |
| S3-compatible object storage | Media/document storage | Local dev uses a self-hosted S3-compatible service (e.g., MinIO via Docker Compose); production target **not yet decided** |
| MCP servers | Tool execution surface for agents | Internal, hosted within this repository's `mcp_servers/` — see individual server contracts referenced from [`TRD.md`](TRD.md) §7 |

No API keys, tokens, or endpoint URLs for the above are present anywhere in this repository. Configuration is via `.env` (see root [`.env.example`](../.env.example)), never committed.
