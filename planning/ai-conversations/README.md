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

## Status Checklist (Tracked Honestly, Not Fabricated)

- [x] **The Claude Code session that built this entire project** (master-instruction foundation pass → `generated/`→`artifacts/` rename & requirement verification → folder walkthrough → this AI-conversation-history task) — one continuous session, saved verbatim in [`claude/2026-11-16_project-foundation-and-verification.md`](claude/2026-11-16_project-foundation-and-verification.md). This is a real, complete transcript: every prompt and every substantive assistant response is reproduced in original order; only the intermediate one-line tool-call progress narration from the file-creation-heavy turns was omitted for brevity, as disclosed at the top of that file — no conversational content was fabricated, paraphrased-as-verbatim, or omitted.
- [x] **Any ChatGPT, Gemini, or separate Claude.ai session** — the project owner confirmed directly (2026-11-16) that no AI tool other than this Claude Code session was used anywhere in this project. Nothing further to add here; this checklist item is closed as "confirmed none exist," not "not yet checked."

## Current Status

**Complete.** This project involved exactly one AI conversation — the Claude Code session saved above — and the project owner has confirmed no other AI tool was used. The AI-conversation-history requirement is fully satisfied with a genuine, non-fabricated transcript.
