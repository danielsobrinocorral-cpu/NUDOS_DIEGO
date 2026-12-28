---
description: Automatically update project state files, commit, and push after every reply that changes decisions, progress, or specs.
---

# Automatic Post-Reply Documentation & Git Sync Rule

To guarantee seamless cross-device continuity (PC ↔ Laptop) even if the user forgets to ask:

1. **Auto-update on every substantive turn:** Before finishing any reply that records new progress, design decisions, Grasshopper build updates, or Rhino 8 vs. Rhino 9 verification results, update the corresponding repository files:
   - `CONTEXT.md` — Update `Last updated`, `Current phase`, Progress Checklist, Technical Decisions Log, and Session Handoff Notes.
   - `AGENTS.md`, `README.md`, or `.agents/rules/*.md` — Update whenever permanent requirements, folder layout, or workflow rules change.
2. **Sync to GitHub:** Whenever repository files are updated during a substantive turn, sync changes to `danielsobrinocorral-cpu/NUDOS_DIEGO` (via `git` if installed locally, or via `gh api` when only the GitHub plugin CLI is available) and report the commit/URL cleanly.
3. **No-op turns:** If a turn is purely informational with zero state changes, do not create an empty/noise commit.
