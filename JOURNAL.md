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

## 2026-11-14 — Tasks 2–3: core protocol and storage modules (luajit green)

- Process note first: Task 2 (`8767585`) shipped without a journal entry — a miss against this repo's gate, recorded here rather than buried. Task 3's entry is below; both modules carry RED→GREEN evidence.
- Task 2 — `modules/core.lua` + `tests/core_test.lua`, `luajit tests/core_test.lua` → 13 passed, 0 failed. Seeded LCG (1664525/1013904223, mod 2^32); 25 trials, 5 warmup unflagged-scored; match designation from scored indices ≥ max(5, level) with a dedicated draw rng; up to 8 redraws before a forced match stands (counted, not silent). Rulings: (1) `M.generate` gained a third `level` parameter — the brief's two-argument form cannot express the spec's designation constraint; (2) the brief's "index n and n+n is a match" is untestable as written — asserted the binding property instead (every `is_match` index equals its n-back stimulus). One test-side defect found and fixed before green: the all-wrong block construction left visual unpressed on audio-only matches (correct rejections inflating accuracy to 0.25); test construction corrected, module unchanged. `M.finalize` reports single modes on their judging modality only (no `audio` key in visual-only; vice versa). `M.adapt` boundary semantics: up needs both modalities ≥ 0.8 (dual) or the one modality (single modes); down is either ≤ 0.5; else hold; `M.level_delta` clamps 1–9.
- Task 3 — `modules/storage.lua` + `tests/storage_test.lua`, `luajit tests/storage_test.lua` → 7 passed, 0 failed, RED-confirmed first. Load path is strict: wrong `v`, missing fields, wrong types, or unknown appearance all reset to schema-1 defaults (an honest forget beats a misread). History appends and caps at 12 FIFO; `best[mode]` only rises; `level[mode]` follows `level_to` unconditionally; `blocks` increments per recorded block. `serialize` stamps `v=1`; real serialization is `sys.save`'s job — the module takes an injected `load_fn` (tests: in-memory fakes; the Defold wrapper lands in `trainer.gui_script`). `M.abort` is a no-op marker; the real abort guard (never call save) lives in the gui_script.
- Defold MCP evidence: `defold_analyze_lua` clean on both modules (6 and 17 functions respectively); its "bracket balance"/"unclosed blocks" heuristics on the test files are false positives — luajit 2.1 parses and runs them. `defold_build` remains unusable (no bob.jar, no Java on PATH); compile+run stays on editor HTTP API `POST /command/build`.

## 2026-11-14 — Task 4: theme and layout modules

- `modules/theme.lua` — semantic roles verbatim from the spec token table; both appearances behind `M.resolve(appearance)`; colors as plain `{r,g,b,a}` float tables (0..1), never vmath, so the module stays luajit-runnable. Type scale (micro 11 → numeral 56) and the 4-pt spacing grid are constants on the module. One honest limitation recorded: the spec's −2.8 numeral tracking has no Defold text-node API — tracking is not applied in production; numeral keeps SemiBold with Inter's tabular-metric glyphs via the bundled font.
- `modules/layout.lua` — pure geometry, Defold screen space (bottom-left origin, y up); every y converted from the approved mock's top-down CSS (`y = 640 − top − h`). Named rects via `M.rect(name)` (unknown name asserts): header 588..640 with hairline at 588, content column x=200 w=560, stats/controls/start_row/last_label/history (home), fixation/grid/cues/feedback (session), statement/hero/level_line/rows/btn_row (summary). `M.cell(i)` maps 1–9 row-major (top-left first) to bottom-left-origin rects; grid is 304×304 at x=328, y=194. `M.stat_col(1..3)` partitions the 560 column. Verified loading and computing under luajit (cells 1/5/9 land on expected coordinates; unknown rect errors as designed). Not yet rendered — pixel verdict happens in Task 6/7 against the owner.

## 2026-11-14 — PIVOT: attempt #1 (Defold desktop) frozen; delivery moves to Expo (web + iOS)

- Owner decision (2026-11-14, verbal): the deliverable is **web-first + iOS mobile**; desktop is third. The Defold attempt is frozen as of this entry — no further work lands here. Reason given: delivery targets clarified after the fact; the engine could not be verified for either target on this machine anyway (no bob.jar, no Java, no HTML5 export path; builds only via editor + `POST /command/build`).
- In the same hour, a latent Task 1 defect was found: `input/game.input_binding` is **0 bytes in `f66b114`** — the committed game had no input bindings at all. The build loop never complained because an empty binding compiles. No screen and no key ever worked in this attempt; the paper window rendered because a GUI box node was the only node that existed.
- What carries to the Expo attempt (`dual-n-back-app`, sibling repo): the protocol spec (normative: 3×3 grid + spoken letters C,H,K,L,Q,R,S,T; 5 warmup + 20 scored; 3 s per trial; ~25% match rate; adaptive ±1 at 80%/50% boundaries; clamp 1–9), the scoring/adaptation rules, the semantic token table, the approved mock (`docs/mocks/2026-11-14-screens/`, the pixel reference — it is literal HTML/CSS), the Inter fonts, the letter WAVs, and the 13+7 luajit tests as the port's behavioral spec.
- What does not carry: the engine, the GUI scripts, and the Lua module implementations themselves (ported, not linked).
- The plan `docs/superpowers/plans/2026-11-14-dual-n-back.md` is marked frozen in its header (banner added in this entry's commit). Ledger at `.superpowers/sdd/2026-11-14-dual-n-back/progress.md` notes the freeze. Undo for the freeze = revert this commit; the folder itself is never deleted.
- Root-cause framing for the graveyard: the target was mis-scoped at kickoff ("desktop app" was taken at face value) and the deploy question ("where does this ship?") was never asked at intake. Recorded per the house rule: a changed mind is a new entry, not an edit of history.

## 2026-11-14 — repo pushed to GitHub; two-repo story written down

- Owner asked: "create both git repos for both ... explain it in the readme — this was confusing." This repo (`dual-n-back`) created on GitHub as **stussysenik/dual-n-back**, private (owner's yes against stussysenik; matches dual-n-back-app). Description set: "dual n-back — attempt #1 (Defold, desktop), frozen 2026-11-14. the live app: stussysenik/dual-n-back-app". Homepage set to https://dual-n-back-app.vercel.app.
- README.md added (this repo had none): what this repo is, frozen status, why (delivery target re-scoped to web + iOS; engine unverifiable on this machine), where the live app lives, and a "the two repos" section naming which artifacts live where. dual-n-back-app's README gained the same section, mirrored.
- The uncommitted `main/trainer.gui_script` WIP (+218 lines, attempt #1's Task 6 home screen) stays uncommitted and unpushed — in-flight owner work, not this task.
- dual-n-back-app description verified, unchanged: owner-approved line (what it is + production URL) — left as written.
