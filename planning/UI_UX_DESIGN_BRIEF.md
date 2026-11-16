# UI/UX Design Brief

**Status: PROPOSED** — visual/interaction direction for the frontend described in [`APP_FLOW.md`](APP_FLOW.md). No reference design URLs are included below because none have been collected yet; do not fabricate them — add real links here only when actually sourced.

---

## 1. Design Principles

1. **Evidence over assertion.** Every AI claim (a step succeeded, a source is authoritative) is visually distinguishable from a human-approved fact. Badges and color communicate verification state, not just "done."
2. **Calm density.** This is a professional tool used for extended review sessions, not a marketing surface. Favor information density and scanability over whitespace-for-its-own-sake.
3. **Predictable, not playful.** No skeuomorphism, no celebratory animation on routine actions (confetti on "approve" is explicitly out). Save emphasis for things that deserve it (a blocking QA failure).
4. **Fast feedback loops.** Live agent activity must never leave the user wondering if something is stuck — always show a heartbeat, timestamp, or explicit "no activity in Ns" state.

## 2. Visual Direction

Enterprise developer-platform aesthetic — think the control-plane dashboards of CI/CD and cloud infrastructure tools, not a consumer AI chat app. Flat surfaces, clear hierarchy through typography and spacing (not drop shadows or gradients), information-dense tables and timelines as first-class citizens.

**Avoid:** decorative gradients, glassmorphism, large rounded "bubble" cards, bouncing/pulsing loaders beyond a simple spinner, auto-playing marketing-style animation, emoji in system-generated UI copy.

## 3. Color Palette

A neutral, desaturated base with a small set of functional accent colors reserved for status meaning only (not decoration). Exact hex values are a design-system implementation detail to be finalized in Phase 1 (see [`FEATURE_TICKETS.md`](FEATURE_TICKETS.md)) — this brief fixes the *semantics*, not final tokens:

| Token role | Usage |
|---|---|
| `bg-canvas` / `bg-surface` | Page background / card background — neutral grays, light and dark mode both supported |
| `text-primary` / `text-muted` | Body text / secondary text |
| `accent-brand` | Primary actions, active nav state — one brand color only |
| `status-success` | Execution passed, QA passed, approved |
| `status-warning` | Non-blocking QA flag, pending review |
| `status-danger` | Execution failed, blocking QA flag, rejected |
| `status-info` | In-progress / running / streaming activity |
| `status-unverified` | AI-generated content awaiting verification — deliberately distinct from `status-warning` so "not yet checked" is never confused with "checked and found an issue" |

## 4. Typography

- A single system/professional sans-serif typeface family for UI text (e.g., Inter or the platform's existing design-system font — to be finalized with the frontend design system, not invented here).
- A monospace family for all command/code/terminal output rendering (critical — commands and execution output must be visually unambiguous from narrative prose).
- Type scale: limit to 5–6 steps (e.g., display, h1, h2, body, small, code) to keep the dashboard calm and consistent.

## 5. Spacing System

- 4px base unit, standard 8/12/16/24/32 scale for padding/margin — consistent with Tailwind's default spacing scale (matches the chosen frontend stack in [`TRD.md`](TRD.md), avoids inventing a parallel system).
- Dense data views (step tables, activity logs) use tighter vertical rhythm (8–12px row padding); card-level containers use more generous spacing (16–24px).

## 6. Component Standards

- **Sidebar:** Persistent left navigation — Dashboard, Projects, Tutorials, (future: Org Settings, Usage). Collapsible on smaller viewports. Active route indicated by accent color + weight change, not background pill shapes.
- **Header:** Breadcrumb-style context (Org / Project / Tutorial name), user menu, environment indicator if multiple environments exist (dev/staging/prod) — never ambiguous about which org/project context is active.
- **Dashboard:** Tutorial card grid (see below) + status filter bar + primary "New Tutorial" action, top-right.
- **Tutorial Cards:** Title, domain tag (Docker/AWS/etc.), status badge (Draft/Researching/Awaiting Approval/Executing/QA/Published/Failed), last-updated timestamp, owner avatar/initials. No cover-image thumbnails required for MVP (avoids implying visual content exists before it does).
- **Agent Activity Panel:** Chronological, auto-scrolling log of agent/tool actions with timestamps, agent name, action summary, and a link to full detail (tool input/output) for power users — collapsed by default to avoid overwhelming non-technical reviewers.
- **Workflow Timeline:** Horizontal stepper (Research → Plan → Execute → Record → Narrate → Document → QA → Approve → Publish) with current stage highlighted and prior stages marked complete/failed — present on every screen within a tutorial's flow so the user always has orientation.
- **Recording Preview / Video Player:** Standard HTML5-based player with per-step chapter markers aligned to the workflow timeline; thumbnail strip for screenshot-only steps.
- **QA Dashboard:** Scorecard (counts by severity) at top, filterable/sortable table below (step, expected, actual, status, source-check) — this is the single most information-dense screen in the product and should be built as a proper data table, not a card list.
- **Notifications:** Toast for transient confirmations (draft saved); persistent banner for blocking states (workflow failed, approval required); never use a toast for something the user must act on.

## 7. Responsive Behavior

- Primary usage is desktop/laptop (this is a professional authoring tool, not a mobile-first consumer product). Tablet breakpoint: collapse sidebar to icon-only, keep tables scrollable. Mobile breakpoint: read-only summary views acceptable for MVP (approving a tutorial from a phone is not a required MVP flow, but viewing status is a reasonable future nicety) — do not block on full mobile parity for MVP.

## 8. Accessibility Requirements

- WCAG 2.1 AA color contrast minimum for all text and status indicators; status must never be conveyed by color alone (pair every status color with an icon/label).
- All interactive elements keyboard-navigable and screen-reader labeled, especially approval actions (these are consequential actions and must not depend on mouse-only interaction).
- Live-updating regions (activity feed, execution log) use appropriate ARIA live-region semantics so screen readers announce updates without spamming.
- Video player must support captions by default (directly serves the subtitle-generation feature, not just an accessibility afterthought).
