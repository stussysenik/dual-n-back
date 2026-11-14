# AGENTS.md — dual-n-back (this project)

These are this project's rules. They sit under the owner's global `~/Desktop/opencode-setup/AGENTS.md` and add project-specific ones. Append-only: a changed mind is a new entry marking the old one superseded.

## The 150k rule

- When session context approaches **150k tokens**, compact before the next task: summarize state into the day's journal entry and the current plan, then continue from the compaction. Never start a task near the limit expecting it to survive.

## Build and verify loop (owner's instruction, 2026-11-14)

- The work is not done when it compiles. The loop is: implement → `luajit tests/core_test.lua` → Defold editor `/command/run` → `/console` → `/preview` → fix. Repeat until green. Cap: 5 fix attempts per issue; the 6th becomes a journal entry and an owner question.
- Every pass ends with a numbered verdict (`1 PASS/FAIL — what — evidence`). No "looks done".

## Developer documentation matter

- Docs are a deliverable, not an afterthought: `README.md` (what/how), `docs/architecture.md`, `docs/protocol.md`, `docs/audio.md`, `docs/superpowers/specs/2026-11-14-dual-n-back-design.md` (the why), `JOURNAL.md` (decisions and supersessions), `PROGRESS.md` (where we are). If it isn't written down, it isn't done.
- Every repo change that ships appends a dated `JOURNAL.md` entry before the verdict.
- UI pixels gate (global rule, 2026-11-14): mocks live at `docs/mocks/<YYYY-MM-DD>-<slug>/` (`mock.html` + `shot.png`, throwaway, never imported, formatter-ignored); production UI moves only after the owner's yes against the screenshot.
- One concept per doc file; the full record lives in the journal, cited by name from the docs.

## Style and voice (non-negotiable)

- Monochrome: ink on paper. One accent, defaulting to ink. No second hue, no gradients, no shadows.
- Hairlines only as separators. Radius ≤ 4. 44 pt minimum control height.
- Lower-case copy. No exclamation marks. Never celebrate the user; state the result.
- Type: Inter, tabular numerals, micro 11 / label 13 / body 15 / title 17 / statement 26 / heading 22 / numeral 56.

## Protocol integrity

- `modules/core.lua` is the contract. Sequence generation, scoring, and adaptation are tested by `luajit` and may not be "improved" without a journal entry and owner sign-off.
- Aborts never write saves. Saves happen only in the summary state.

## Verification tooling

- Build/verify through the Defold editor HTTP API (`/command/run`, `/console`, `/preview/...`). The `defold` MCP (`zrnge/defold-mcp`) is for project inspection and editing; its `defold_build` is not usable here (no `bob.jar`, no `java` on `PATH`).
- `.internal/` and `build/` are never committed. Token from `.internal/editor.token` never leaves the local layer.
