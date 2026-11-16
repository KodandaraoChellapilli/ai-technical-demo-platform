# AI Conversation History — Organization Template

This directory is where the **genuine** AI conversation history for this assignment should be collected and organized — the actual prompts, follow-up questions, and generated responses exchanged with ChatGPT, Claude, Gemini, or any other AI tool used while building this project.

**Important — read before adding anything here:**

- This README is a template and set of instructions. It does **not** contain fabricated conversations, and no assistant working on this repository should ever invent conversation transcripts to fill this directory.
- An AI assistant generally cannot export or access the complete conversation history of a *different* tool or a *different* session than the one it is currently running in. If you (the project owner) want this directory populated, you need to export/copy those real transcripts yourself from each tool (e.g., ChatGPT's "Export data" feature, Claude's conversation export, or manual copy-paste), or explicitly paste them into a session for an assistant to save on your behalf. Do not ask an assistant to "reconstruct" what a past conversation probably said.

## Suggested Structure

```
planning/ai-conversations/
  README.md                      (this file)
  chatgpt/
    2026-xx-xx_topic-name.md
  claude/
    2026-xx-xx_topic-name.md
  gemini/
    2026-xx-xx_topic-name.md
  other/
    2026-xx-xx_tool-name_topic-name.md
```

One file per distinct conversation/session, named with the date and a short topic slug, so the sequence of work is reconstructable chronologically.

## Per-Transcript Template

Each transcript file should follow this shape:

```markdown
# [Tool Name] — [Topic] — [Date]

**Tool/Model:** e.g., ChatGPT (GPT-5), Claude (Sonnet 5.5), Gemini 2.x
**Date:** YYYY-MM-DD
**Purpose of this conversation:** one line — what you were trying to accomplish

---

## Transcript

**You:**
> [your actual prompt, verbatim]

**Assistant:**
> [the actual response, verbatim]

**You:**
> [follow-up, verbatim]

**Assistant:**
> [response, verbatim]

...
```

## What Belongs Here

- Genuine prompts you actually typed.
- Genuine responses the tool actually generated.
- Follow-up questions and clarifications, in the order they actually happened.
- Conversations relevant to this project's design, architecture, or implementation decisions — not unrelated personal chats.

## What Does Not Belong Here

- Fabricated or reconstructed conversations.
- Paraphrased summaries presented as if they were verbatim transcripts.
- Screenshots with no accompanying text transcript (screenshots alone are hard for reviewers/graders to verify or search — prefer pasted text, with a screenshot as a supplementary attachment if useful).

## Still Needed (Tracked Honestly, Not Fabricated)

The assignment requires genuine conversation history covering how this project was actually designed and built. As of this writing, **no transcripts have been added to this directory.** The following sessions are known to exist and are the most relevant candidates to add, in rough chronological order:

- [ ] The Claude Code session that generated the initial `planning/` document set, repository structure, README, and AGENTS.md (the "master project instruction" foundation pass).
- [ ] The Claude Code session that renamed `generated/` → `artifacts/` and verified assignment-requirement coverage across the planning documents (this current session).
- [ ] Any other ChatGPT/Claude/Gemini sessions used earlier to draft the original assignment prompt or brainstorm the product concept, if any exist outside this repository's own AI coding sessions.

**Important:** an AI assistant running inside this repository's Claude Code session can only see its own current conversation — it cannot retroactively produce a transcript of a past session it wasn't shown, and it must not invent one. To close out this checklist, export the real transcript for each session above (Claude Code sessions can be copied from the terminal/IDE scrollback or an export feature, if available) and save it under `claude/` here following the template above, then check it off.

## Current Status

**Empty — template only.** This directory structure and instructions are ready to receive real conversation exports; the checklist above tracks exactly what's missing.
