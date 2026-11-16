# Application Flow Document

**Status: PROPOSED** — describes intended screens and flows for the frontend defined in [`TRD.md`](TRD.md). No UI has been implemented yet. Visual direction lives in [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md).

---

## Flow Overview

```
Login/Register → Dashboard → New Tutorial → Learning Objective Input → Topic Configuration
   → Research Progress → Instructional Plan Review (HUMAN APPROVAL GATE 1)
   → Execution Progress (Agent Activity Monitor) → Recording Preview → Narration Preview
   → Documentation Preview → QA Report → Final Tutorial Approval (HUMAN APPROVAL GATE 2)
   → Publishing & Downloading
```

Each screen below follows the same documentation shape: Purpose, Components, User Actions, Button Behavior, Form Validation, API Interactions, Loading/Error/Empty/Success States, Navigation Transitions.

---

## 1. Registration and Login

**Purpose:** Authenticate instructors/admins and establish an organization-scoped session.

- **Components:** Email/password form, SSO placeholder (future), organization selector (if user belongs to multiple orgs).
- **User Actions:** Submit credentials; request password reset; switch organization.
- **Button Behavior:** "Sign In" disabled until email+password pass client validation; shows spinner while `POST /auth/login` is in flight.
- **Form Validation:** Valid email format; password non-empty; server-side validation always re-checked (`SECURITY_ACCESS.md`).
- **API Interactions:** `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh` (see [`API_SPECIFICATION.md`](API_SPECIFICATION.md)).
- **Loading State:** Button spinner; form inputs disabled during submit.
- **Error State:** Inline error banner for invalid credentials; field-level errors for validation failures.
- **Empty State:** N/A (static form).
- **Success State:** Redirect to Dashboard with session established.
- **Navigation Transitions:** Login ⇄ Register ⇄ Forgot Password; successful login → Dashboard.

## 2. User Dashboard

**Purpose:** Entry point showing the user's tutorials, their status, and quick actions.

- **Components:** Tutorial card grid/list (see [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md) "Tutorial Cards"), status filter (Draft/In Progress/Awaiting Approval/Published/Failed), "New Tutorial" primary action, org/project switcher.
- **User Actions:** Filter/search tutorials; open a tutorial; start a new tutorial; switch project.
- **Button Behavior:** "New Tutorial" always enabled; navigates to Learning Objective Input.
- **Form Validation:** Search input has no hard validation (free text).
- **API Interactions:** `GET /projects/{id}/tutorials?status=&q=` (paginated).
- **Loading State:** Skeleton cards while list loads.
- **Error State:** Retry banner if the list fails to load.
- **Empty State:** "No tutorials yet" with a prominent "Create your first tutorial" CTA.
- **Success State:** Populated grid with accurate status badges.
- **Navigation Transitions:** Card click → Tutorial detail/monitor screen (deep-links into whichever stage the tutorial is currently in).

## 3. Tutorial Creation

**Purpose:** Container flow that walks the user through objective input → configuration → submission.

- **Components:** Stepper/progress indicator (Objective → Configuration → Review), Save Draft action.
- **User Actions:** Move between steps; save as draft; cancel.
- **Button Behavior:** "Continue" disabled until the current step's required fields are valid.
- **Form Validation:** Enforced per sub-step (see below).
- **API Interactions:** `POST /tutorials` (creates draft record), `PATCH /tutorials/{id}`.
- **Loading/Error/Empty/Success:** Standard create-flow states; draft autosave failures show a non-blocking toast, not a blocking error (work-in-progress must not be lost).
- **Navigation Transitions:** Cancel → Dashboard (with confirmation if unsaved changes exist); Continue → next sub-step.

## 4. Learning Objective Input

**Purpose:** Capture the free-text learning objective and high-level context.

- **Components:** Title field, objective description textarea, optional example-objective chips (e.g., "Install Docker on Ubuntu").
- **User Actions:** Type/select objective; proceed.
- **Button Behavior:** "Continue" disabled until title (min length) and description are present.
- **Form Validation:** Title 5–120 chars; description 10–2000 chars; profanity/abuse filtering deferred to backend moderation (future).
- **API Interactions:** `PATCH /tutorials/{id}` with objective payload.
- **Loading State:** Inline save spinner on blur/continue.
- **Error State:** Field-level validation messages.
- **Empty State:** Placeholder text with example objective.
- **Success State:** Advances to Topic Configuration.

## 5. Topic Configuration

**Purpose:** Narrow scope — target OS/tool versions, execution environment type, constraints.

- **Components:** Domain/category selector (Docker, AWS, Python env, CI/CD, Kubernetes, SQL, security lab — MVP: Docker/Ubuntu only is functional end-to-end), version pinning fields, environment type selector (MVP: Docker/Ubuntu fixed).
- **User Actions:** Choose domain and constraints; proceed or go back.
- **Button Behavior:** "Start Research" triggers backend workflow kickoff; disabled while a required selector is unset.
- **Form Validation:** Domain required; version field optional (defaults to "latest stable" with a note that research will confirm the actual current version — never silently assumed by the UI).
- **API Interactions:** `PATCH /tutorials/{id}` then `POST /tutorials/{id}/workflow/start`.
- **Loading State:** "Starting research…" spinner on submit.
- **Error State:** If workflow start fails (e.g., quota exceeded), show actionable error, keep user on this screen.
- **Success State:** Navigates to Research Progress.

## 6. Research Progress

**Purpose:** Real-time visibility into the Research Agent locating authoritative sources and prerequisites.

- **Components:** Live activity feed (agent step log), source list as it's discovered, cancel action.
- **User Actions:** Watch progress; cancel the run.
- **Button Behavior:** "Cancel" available anytime during research; confirmation modal before cancelling.
- **API Interactions:** Server-Sent Events/WebSocket subscription `GET /workflows/{id}/events`; `POST /workflows/{id}/cancel`.
- **Loading State:** Streaming step list with per-step spinner→checkmark transitions.
- **Error State:** If research agent fails/times out, show failure banner with "Retry Research" action (does not silently fall back to ungrounded content).
- **Empty State:** N/A — always shows at least a "starting…" placeholder.
- **Success State:** Transitions automatically to Instructional Plan Review once the Planning Agent produces a plan.
- **Navigation Transitions:** Auto-advance on completion; manual back is disabled once execution-adjacent work has started (prevents inconsistent state).

## 7. Instructional Plan Review — **HUMAN APPROVAL GATE 1**

**Purpose:** The instructor reviews the structured plan (steps, commands, expected outputs, cited sources) before anything executes.

- **Components:** Step-by-step editable list (command, explanation, expected output, source citation per step), diff/edit controls, "Request Regeneration" and "Approve & Execute" actions.
- **User Actions:** Edit a step's command/explanation; remove a step; request the Planning Agent regenerate from a comment; approve the plan.
- **Button Behavior:** "Approve & Execute" is the only action that advances the workflow into execution; disabled if any step has an unresolved validation flag (e.g., missing source citation).
- **Form Validation:** Edited commands are syntax-checked client-side (best-effort) but authoritative validation happens server-side before execution is allowed to start.
- **API Interactions:** `GET /tutorials/{id}/plan`, `PATCH /tutorials/{id}/plan`, `POST /tutorials/{id}/plan/regenerate`, `POST /tutorials/{id}/plan/approve`.
- **Loading State:** Spinner while regenerate is in flight; plan list remains read-only during regeneration.
- **Error State:** Regeneration failure shows retry option; approval failure (e.g., concurrent edit conflict) surfaces a clear conflict message.
- **Empty State:** N/A (plan always has ≥1 step by the time this screen is reachable).
- **Success State:** On approve, transitions to Execution Progress.

## 8. Execution Progress — Agent Activity Monitoring

**Purpose:** Real-time view of the Execution Agent running approved steps inside the isolated sandbox.

- **Components:** Per-step status (pending/running/passed/failed), live terminal output pane, elapsed time, sandbox resource indicator.
- **User Actions:** Watch live output; cancel/abort run; retry a single failed step (re-enters a scoped approval for just that step).
- **Button Behavior:** "Abort" terminates the sandbox and marks remaining steps as "Not Executed" (never silently skipped and marked passed).
- **API Interactions:** `GET /workflows/{id}/events` (stream), `POST /workflows/{id}/steps/{stepId}/retry`, `POST /workflows/{id}/abort`.
- **Loading State:** Live-updating per-step spinners.
- **Error State:** A failed step shows actual captured stderr/exit code, not a generic message; QA flags propagate from here.
- **Empty State:** N/A.
- **Success State:** All steps terminal (passed/failed/skipped-by-abort) → auto-advance to Recording Preview.

## 9. Recording Preview

**Purpose:** Review captured screenshots/video evidence per step.

- **Components:** Per-step thumbnail gallery, inline video player, "flag evidence as unclear" action.
- **User Actions:** Scrub video; view screenshots; flag an artifact for QA attention.
- **API Interactions:** `GET /tutorials/{id}/recordings`.
- **Loading State:** Thumbnail skeletons while media loads from object storage.
- **Error State:** Broken/missing media shows an explicit "capture failed for this step" indicator — never a silently blank player.
- **Empty State:** If a step genuinely has no visual evidence (e.g., pure CLI output already shown as text), explicitly labeled "No visual capture required for this step," not left blank/ambiguous.
- **Success State:** Proceeds to Narration Preview.

## 10. Narration Preview

**Purpose:** Review/approve generated voice narration per step.

- **Components:** Per-step audio player, transcript text, "regenerate narration" action, voice selection (future: multiple voices/languages).
- **User Actions:** Play narration; edit transcript text and regenerate audio; approve.
- **API Interactions:** `GET /tutorials/{id}/narration`, `POST /tutorials/{id}/narration/regenerate`.
- **Loading/Error/Empty/Success:** Standard media-preview states; regeneration failure keeps prior audio intact until a new version succeeds (never deletes last-known-good artifact first).

## 11. Documentation Preview

**Purpose:** Review the generated written tutorial document.

- **Components:** Rendered Markdown/PDF preview, inline edit mode, source-citation sidebar.
- **User Actions:** Edit text; approve; request regeneration of a section.
- **API Interactions:** `GET /tutorials/{id}/document`, `PATCH /tutorials/{id}/document`.
- **Loading/Error/Empty/Success:** Standard document-preview states.

## 12. QA Report

**Purpose:** Present the automated QA Agent's pass/fail analysis before final human approval.

- **Components:** Summary scorecard (steps passed/failed/flagged), per-step QA detail (expected vs. actual, source-citation check, media-presence check), severity tags.
- **User Actions:** Drill into a flagged step; acknowledge a flag; request fixes (routes back to the relevant stage — plan, execution, narration, or docs).
- **Button Behavior:** "Proceed to Final Approval" is disabled while any **blocking** QA flag is unacknowledged; non-blocking flags (e.g., stylistic) can be acknowledged and passed through.
- **API Interactions:** `GET /tutorials/{id}/qa-report`.
- **Error State:** If the QA Agent itself fails to run, this is shown explicitly as "QA incomplete — cannot proceed," never treated as a silent pass.
- **Success State:** All blocking flags resolved → proceeds to Final Tutorial Approval.

## 13. Final Tutorial Approval — **HUMAN APPROVAL GATE 2**

**Purpose:** Last checkpoint before publishing; explicit, auditable approval record.

- **Components:** Final bundle summary (video, docs, subtitles, QA report links), approver identity, approval checkbox/confirmation, comments field.
- **User Actions:** Review bundle; approve & publish; reject with required comment (routes back to the relevant stage).
- **Button Behavior:** "Approve & Publish" requires an explicit confirmation step (not a single accidental click) given its irreversible, visible effect.
- **API Interactions:** `POST /tutorials/{id}/approve`, `POST /tutorials/{id}/reject`.
- **Success State:** Creates an immutable approval record (see [`BACKEND_SCHEMA.md`](BACKEND_SCHEMA.md) `approval_records`) and transitions to Publishing.

## 14. Publishing and Downloading

**Purpose:** Package and make available the finished tutorial bundle.

- **Components:** Download links (video, docs, subtitles, QA report, full bundle zip), publish-destination selector (MVP: download only; future: catalog publish).
- **User Actions:** Download artifacts; (future) publish to catalog.
- **API Interactions:** `POST /tutorials/{id}/package`, `GET /tutorials/{id}/package/download`.
- **Loading State:** Packaging progress indicator (zipping/transcoding can take noticeable time).
- **Error State:** Packaging failure is explicit and retryable; never returns a partial/corrupt bundle silently.
- **Success State:** Tutorial status set to "Published"; appears as such on the Dashboard.

---

## Cross-Cutting Notes

- Every screen that displays agent-generated content must visibly distinguish **AI-generated/unverified**, **execution-verified**, and **human-approved** states (see [`UI_UX_DESIGN_BRIEF.md`](UI_UX_DESIGN_BRIEF.md) and [`AI_GUARDRAILS.md`](AI_GUARDRAILS.md)).
- Any screen with a long-running backend operation subscribes to the same workflow event stream (`GET /workflows/{id}/events`) rather than polling, to keep activity visibility consistent.
- Back-navigation is disabled once a step would invalidate downstream state (e.g., you cannot silently edit an already-executed step's command without triggering re-execution).
