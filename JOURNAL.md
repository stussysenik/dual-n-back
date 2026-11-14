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

## 2026-11-14 — Task 1: scaffold, letter sounds, build loop reality

- Letter audio: macOS `say -v Samantha` → aiff → ffmpeg (silence trim −55 dB, `loudnorm I=-16:TP=-1.5`, 44.1 kHz mono/s16). All eight WAVs decode healthy: mean −13.4…−16.9 dBFS, true peak exactly −1.5. The plan's ±0.5 LUFS gate is unverifiable at <0.4 s: ebur128's gating reports −70 LUFS on the five shortest letters while c/h/k (≥0.409 s) read −16 to −17. Reported as unverifiable, not silently passed.
- Build route is not what the plan/spec say. Editor HTTP API on port 8181 exposes `POST /command/build` (compiles **and** launches) and `GET /console`; there is no `/command/run` and no `/preview` route in this build. Visual verification is by the owner's eyes; `screencapture` is off the table (owner interrupted the attempt).
- The "Defold 2.0" app bundle is engine **1.13.0** (f735c12), editor API version 1.0.
- Text schemas corrected by the build loop (HTTP 422 each round): new FontDesc requires `material: "/builtins/fonts/font-df.material"` with `output_format: TYPE_DISTANCE_FIELD` and `all_chars: true` (the old `font:`/`size:`/`character_ranges` shape is gone); new Atlas uses `images { image: }`; `.collection` uses `instances { id prototype }` — `component:` does not exist on InstanceDesc and `scale { }` is not a block (field dropped); key enums are unquoted, `KEY_ESC` is 68 (`KEY_ESCAPE` does not exist); key_triggers take no modifiers.
- Dark-window root cause: `.gui` `background_color` is deprecated/ignored. The paper canvas is drawn as a full-size box node (`gui.new_box_node`, color 0.9882) in `trainer.gui_script`. Owner confirmed the window renders paper after the fix.
- Auto-compaction: global config `~/.config/opencode/opencode.json` now carries `compaction: { auto: true, buffer: 898576 }` for `inkling-2-small-free` (window 1,048,576 − buffer → compaction starts ≈150k tokens). Applies from new sessions; this session compacts manually per the 150k rule.
- Verification: `POST /command/build` → HTTP 200 `{"success":true,"issues":[]}`; console clean (Defold Engine 1.13.0, Vulkan on Apple M4; no ERROR lines). Visual verdict: owner's "Again white window" — the paper canvas renders.
