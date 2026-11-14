# Journal

## 2026-11-14 — Defold MCP setup

- Cloned `zrnge/defold-mcp` at `d2dc872` into `~/.local/share/defold-mcp`; installed and built with `npm ci && npm run build`.
- Added a project-local `defold` MCP entry in `opencode.json`; `opencode mcp list` reports it connected, and `defold_get_project` sees `/Applications/Defold.app/Contents/MacOS/Defold`.
- Inspected the server before installing: no network calls; process execution is limited to Defold, `bob.jar`, and read-only git status. Dependency audit reports 24 advisories, all in build/dev tooling.
- Limitation: `defold_build` looks for `bob.jar` beside the editor executable and `java` on `PATH`; neither exists on this Mac. `defold_run` opens the editor, not the game. Build/run/screenshot verification will use the editor HTTP API (`/command/run`, `/console`, `/preview`) and the engine service.
- No product code yet. Design doc is the next gate.

## 2026-11-14 — mocks convention applied here and on the remote

- Asked by the owner after `~/Desktop/sentence-selection-expo` pinned `docs/mocks/<YYYY-MM-DD>-<slug>/{mock.html,shot.png}` beside `docs/journal.md`.
- Global `~/Desktop/opencode-setup/AGENTS.md`: the one-line "UI changes show pixels first" rule now spells out the convention (location, contents, throwaway status, formatter exemption, undo = delete the folder, owner's yes against the screenshot). Committed as `0b9ad30` and pushed to `stussysenik/opencode-setup` on the owner's yes; `JOURNAL.md` created in that repo for the entry.
- This project: `AGENTS.md` gained the same gate under "Developer documentation matter"; the plan (`docs/superpowers/plans/2026-11-14-dual-n-back.md`) gained Task 5 "UI mocks gate — screens on real tokens" (six frames, both appearances, gated production) and tasks 5–8 renumbered to 6–9 with all cross-references updated. Theme/layout land first (Task 4) because the mock copies their literals.
- Nothing built yet; the mock happens when Task 4 completes, under the normal build/verify loop.

## 2026-11-14 — screens mock built, awaiting review

- Owner asked for the mock first, native execution after. Built per the new global pixels gate.
- `docs/mocks/2026-11-14-screens/mock.html` — eight frames (home, session stimulus, session response, summary × light/dark) at exactly 960×640, real tokens from the spec, Inter 4.1 OFL from `fonts/` (downloaded from the upstream release; license kept at `fonts/Inter-LICENSE.txt`).
- `shot.png` (2048×2820, 1×, system Chrome via global Playwright) is the review artifact; `design.md` records the layout decisions the spec left open (appearance on its own line; both session phases; reserved marks row) and labels every number illustrative.
- Inter Regular/Medium/SemiBold TTFs landed in `fonts/` now rather than Task 1 — the mock needs them and production does too.
- Awaiting the owner's yes against `shot.png`. No production GUI code written; commit held until the verdict (a no shrinks or revises; undo = delete the folder).

## 2026-11-14 — screens mock approved

- Owner gave the yes on `shot.png` ("yes", dismissing the question form). Production GUI code is unblocked; execution proceeds natively from Task 1.
- Folder stays in the repo as the pixel reference (mocks are committed, never imported); undo remains deleting the folder.
