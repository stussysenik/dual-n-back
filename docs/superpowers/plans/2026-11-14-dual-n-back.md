# dual n-back Implementation Plan

> **FROZEN 2026-11-14** — owner pivot: delivery is web + iOS (Expo), desktop third. This plan executed Tasks 1–4 + 5 (mock) before the freeze; Tasks 6–9 are superseded by the Expo attempt in `../dual-n-back-app`. See JOURNAL.md 2026-11-14 pivot entry. Do not execute this plan further.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (recommended for this plan) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A proper, local-only dual n-back trainer for working memory, desktop, in Defold, styled like constrained-todo — ink-on-paper monochrome, oversized numerals, hairlines, calm lower-case voice.

**Architecture:** One Defold collection with one game object carrying a GUI component. All non-trivial logic lives in pure-Lua modules (`modules/core.lua`, `modules/storage.lua`, `modules/theme.lua`, `modules/layout.lua`) that run under `luajit` for testing. `trainer.gui_script` builds scenes imperatively from the theme/layout tokens; `sys.save` is the whole data layer.

**Tech Stack:** Defold 2.0 · Lua (5.1-compatible, Defold runtime) · Inter (OFL) fonts · `say` + `ffmpeg` for letter WAVs · `luajit` for unit tests · editor HTTP API (`/command/run`, `/console`, `/preview`) for build/verify.

**Spec:** `docs/superpowers/specs/2026-11-14-dual-n-back-design.md` — read it first; this plan argues from it and assumes its acceptance criteria.

## Global Constraints

- Monochrome only: ink on paper; one accent, defaults to ink. No gradients, no shadows, radius ≤ 4, hairlines only as separators.
- Copy: lower-case, no exclamation marks, never celebrates. Level changes are stated factually ("level 2 → 3", "held at 2").
- Type scale: micro 11 / label 13 / body 15 / title 17 / statement 26 / heading 22 / numeral 56. Tabular numerals. Inter only.
- Layout: 960×640 window, content column 560, gutter 24, control ≥ 44, header 52. 4 pt spacing grid.
- Motion: ≤120 ms UI, 200 ms screen fades, numeral transitions none. Reduced motion → 0 ms, structure unchanged.
- Lua modules are Lua 5.1-compatible and must run under `luajit`. Zero runtime libraries.
- Persistence: `sys.save` / `sys.load` only; schema `{ v = 1, appearance, level = {dual, visual, audio}, best = {…}, history = [max 12] }`; aborts never save; saves only in summary state.
- Start position n = 2 for all modes. Adapt: both modalities ≥ 80% → n+1; either ≤ 50% → n−1; clamp 1…9; single modes judge on their one modality.
- In-game string `!` is a bug. `"great"|"excellent"|"awesome"` are banned.
- Never commit `.internal/` or `build/`; never put `.internal/editor.token` in prompts or commits.
- UI pixels gate (global rule, 2026-11-14): before any production UI code, the proposal renders as a throwaway HTML mock on the project's real tokens at `docs/mocks/<YYYY-MM-DD>-<slug>/` (`mock.html` + `shot.png`, optional `design.md`). Nothing in production imports a mock; formatters ignore `docs/mocks`; undo = delete the folder; production moves only after the owner's yes against the screenshot.

## Review Focus

Failure modes the spec implies but no unit test exercises; each pins a test in its owning task.

1. **Mid-block abort persistence** — Esc during a session. Expected: no save, no history row, level untouched. → pinned by Task 7's playthrough edit (verify `sys.save` file mtime unchanged).
2. **Degenerate-score blocks** — user answers nothing (0% accuracy) and user answers everything (near-0 hits, high FA). Expected: level −1 in both; no crash in summary. → pinned by Task 2 core tests (0% and 5% FA-heavy adaptation cases).
3. **Generator target-rate drift** — re-draw fallback after 8 retries silently producing wrong match counts. Expected: ≤1 extra match per stream; counted; combined probability of coincidence unbiased. → pinned by Task 2 tests (200 blocks × both streams; and a forced-collision case).
4. **Persistence across relaunch** — appearance, level, history max-12 eviction, best-only-when-exceeds. Expected: exactly those survive. → pinned by Task 3 storage tests + Task 8 manual relaunch check.
5. **Warmup leakage into stats** — trials 1–5 scored or counter showing their indices. Expected: 5 warmup trials unscored; counter shows `n/20`; stats computed over 20 only. → pinned by Task 2 core tests (trial indexing) and Task 7 playthrough verification.
6. **Esc re-entrancy during timer** — Esc while feedback timer pending. Expected: session aborts to home, no summary, no save. → pinned by Task 7 verification note; no crash logged in `/console`.

---

### Task 1: Project scaffold, fonts, and letter audio

**Files:**
- Create: `game.project`, `input/game.input_binding`, `main/main.collection`, `main/trainer.gui`, `main/trainer.gui_script`, `main/player.go` (game object: GUI + 8 sound components), `assets/white.png` (4×4 white), `fonts/Inter-Regular.ttf`, `fonts/Inter-Medium.ttf`, `fonts/inter-*.font` (5 sizes), `sounds/*.wav` (8 letters), `scripts/generate_letters.sh`
- Test: none (build gate is the editor open/compile)

**Interfaces:**
- Produces: project compiles; GUI font list wired; 8 letter sounds at `/audio#letter_c`…`/audio#letter_t`; spawn/cwd ready for `luajit` at repo root.

- [ ] **Step 1: Write `scripts/generate_letters.sh`** — generates `sounds/{c,h,k,l,q,r,s,t}.wav` with `say -v Samantha -o tmp.aiff "c"` then `ffmpeg -af loudnorm=I=-16:TP=-1.5 -ar 44100 -ac 1 -sample_fmt s16 sounds/c.wav`; trims leading/trailing silence; prints `afinfo` duration per file.
- [x] **Step 2: Run it; verify 8 files.** Actual: durations 0.33–0.45 s; true peak −1.5 across the board; mean −13.4…−16.9 dBFS (PCM-verified). The ±0.5 LUFS gate is unverifiable at <0.4 s (ebur128 block gating reports −70 on the five shortest letters) — reported failed/unverifiable, not silently passed.
- [x] **Step 3: Create `game.project`** — `[project] title = Dual N-Back`, `[bootstrap] main_collection = /main/main.collectionc`, `[display] width = 960, height = 640, fullscreen_width/height = 960/640`, `[input] gamepad_layout = Default`, `[render] render = /builtins/render/default.renderc`, `[native_extension]` omitted, `[script]` pointing at luajit-compatible flags unnecessary for editor builds. Add `[physics] type = 2d` defaults harmlessly. Keep `dependencies` empty.
- [x] **Step 4: Create `main/trainer.gui`** — one root GUI, texture list with `white.png` (`default` 1×1 scaled), font list with the five Inter `.font` files (`inter-numeral` 56, `inter-heading` 22, `inter-body` 15, `inter-label` 13, `inter-micro` 11), no static nodes except root.
- [x] **Step 5: Create `.font` files** — each contains `font: "/fonts/Inter-Regular.ttf"`, `size: <n>`, `antialias: 4` (or Distance field), `alpha: 1.0`, `shadow_offset/…` absent, `character_ranges: default` style minimal; compile under the editor. If a `.font` fails, copy the shape of `/builtins/fonts/default.font` from the Defold install to fix the schema.
- [x] **Step 6: Create `main/main.collection`** — one game object `player` with `(a)` gui component `trainer.gui` script `trainer.gui_script`, `(b)` 8 sound components `letter_c…letter_t` each `sound = "/sounds/<l>.wav"`, `looping = 0`, `gain = 1.0`.
- [x] **Step 7: Write `input/game.input_binding`** — actions: `audio_match` (key `A`, key `A` shifted+alt+cmd+ctrl all mapped), `visual_match` (`L`), `start` (`SPACE`, `ENTER`), `abort` (`ESCAPE`), `mode_dual` (`1`), `mode_visual` (`2`), `mode_audio` (`3`), `toggle_appearance` (`B`). Key names must match Defold's `key_a`, `key_space`, `key_escape`, `key_1`…
- [x] **Step 8: Verify** — `POST /command/build` → HTTP 200, no ERROR lines in `/console`; silent, empty paper 960×640 window. Confirmed by the owner ("Again white window", rendered paper since the `.gui` `background_color` field is deprecated/ignored — the canvas is a box node).

---

### Task 2: Core protocol module (TDD)

**Files:**
- Create: `modules/core.lua`
- Test: `tests/core_test.lua`

**Interfaces:**
- Produces (all pure, no Defold API):

```lua
M.new_stream(seed, count)                       -> { positions = {…}, letters = {…} }  -- count = 25 (5 warmup + 20 scored)
M.generate(seed, mode)                          -> { visual = <stream>, audio = <stream> }  -- mode = "dual"|"visual"|"audio"
M.trial_at(gen, index)                          -> { index, visual = <1-9>, audio = <letter>, is_match_visual = bool, is_match_audio = bool, warmup = <index < 5> }
M.score_trial(state, index, pressed)            -> state   -- pressed = { audio=bool, visual=bool } for the trial window
M.finalize(state)                               -> { visual = {hits,misses,fa,cr,accuracy}, audio = {…}, combined }
M.adapt(accuracy_visual, accuracy_audio, mode)  -> "up"|"down"|"hold"
M.level_delta(result, current, mode)            -> new_level   -- applies clamp 1..9; single modes judge on one modality
```
- `M.new / M.observe / M.abort` session lifecycle: `M.new(mode, level)` returns state; `M.reset(state)`.

- [ ] **Step 1: Write `tests/core_test.lua`** — seeded LCG reproducibility; generator match count within 4–6 per stream over 20 scored trials across 200 seeds; adaptation boundaries (0.79/0.80/0.50/0.51); warmup excluded from accuracy; 0% and FA-heavy blocks → `"down"`; both ≥0.8 → `"up"`; trial index at n and n+n is a match.
- [ ] **Step 2: Run `luajit tests/core_test.lua` — all fail** (module not loaded).
- [ ] **Step 3: Implement** per spec protocol (25 trials: 5 warmup + 20 scored; target_count = clamp(round(0.25*20), 4, 6) ≈ 5; re-draw ≤8 retries to non-matching symbol, then accept match; LCG `a=1664525, c=1013904223, m=2^32`).
- [ ] **Step 4: `luajit tests/core_test.lua` — all green.**
- [ ] **Step 5: Commit.**

---

### Task 3: Storage module

**Files:**
- Create: `modules/storage.lua`
- Test: `tests/storage_test.lua` (uses injected save/load fakes)

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces:

```lua
M.defaults() -> table
M.load(save_fn) -> state        -- save_fn/load_fn injected for tests; Defold wrapper passes sys.save/sys.load
M.record_block(state, block)    -- appends history (max 12, FIFO), updates level/best
M.abort(state)                  -- no-op marker; real guard lives in trainer.gui_script (no save call)
M.serialize(state) -> string    -- not needed if routing through wrapper; expose schema version check
```

- [x] **Step 1: Write `tests/storage_test.lua`** — defaults when nothing stored; corrupt/missing/wrong `v` → defaults; history cap at 12; best updated only when level rises; `record_block` increments `blocks` counter correctly; load after record round-trips.
- [x] **Step 2: Run, watch fail. Step 3: Implement. Step 4: green.** Verified: RED module-not-found → 7/7 green; commit `03e5ebb`.

---

### Task 4: Theme and layout modules

**Files:**
- Create: `modules/theme.lua` (semantic roles + both appearances), `modules/layout.lua` (positions/sizes)

**Interfaces:**
- Produces: `theme.resolve(appearance) -> tokens`; `layout.rect(name)` constants used by the gui_script (window 960×640, header 52, grid origin, stat pair columns, history rows, button bounds).

- [x] **Step 1:** Write both modules with values verbatim from the spec token tables. No test cycle; verified visually in Task 6.
- [x] **Step 2:** Commit.

---

### Task 5: UI mocks gate — screens on real tokens

**Files:**
- Create: `docs/mocks/2026-11-14-screens/mock.html`, `docs/mocks/2026-11-14-screens/shot.png`
- Modify: none

**Interfaces:**
- Consumes: literal token values from `modules/theme.lua` (Task 4) and the design spec — the mock reuses them verbatim: 960×640 canvas, Inter from `fonts/`, ink/paper roles, numeral 56 / heading 22 / body 15 / label 13 / micro 11, content column 560, gutter 24, header 52.
- Produces: owner-approved screenshots of home, session, and summary in both appearances (six frames in one `mock.html`), kept at `docs/mocks/2026-11-14-screens/`. Production GUI code (Task 6 onward) is gated on the owner's yes against `shot.png`.

- [x] **Step 1:** Write `mock.html` — three frames per appearance, real tokens verbatim; copy strings match the spec exactly ("dual n-back", "block done", "held at 2", "level 2 → 3", "warmup — not scored", keys `a`/`l`, stat pair `level · best · blocks`, history rows). No invented entries: history rows use illustrative dates labeled as such.
- [x] **Step 2:** Screenshot at 960×640, 1× device scale factor; keep `shot.png` in the mock folder. Light and dark in one image, or one PNG per appearance — owner's call at review.
- [x] **Step 3:** Owner review — production GUI code (Task 6) does not start until the yes against the screenshot. Undo = delete `docs/mocks/2026-11-14-screens/`.
- [ ] **Step 4:** Commit the mock folder with the journal entry that cites it.

---

### Task 6: GUI scene skeleton + home screen

**Files:**
- Modify: `main/trainer.gui_script`
- Create: none beyond Task 1

**Interfaces:**
- Consumes: `modules.theme`, `modules.layout`.
- Produces: home screen rendered: mode segmented control (dual/visual/audio), appearance toggle, start button, 3-stat pair (level/best/blocks), history rows (last 12), wordmark. Space activates start.

- [ ] **Step 1:** Write the gui_script home state: `show_home()` destroys child nodes, builds header (wordmark), Stat pair at y=head, hairline, mode group, appearance row, start button, hairline, history list. All text lower-case.
- [ ] **Step 2:** `/command/run` → 200; read `/console` for errors.
- [ ] **Step 3:** `/preview/main/main.collection?width=960&height=640` — capture PNG. Compare: numerals present, hairlines, three-column stat pair, no color, no overflow. If preview is blank or missing nodes, check `.gui` font/texture wiring first.
- [ ] **Step 4:** Commit.

---

### Task 7: Session screen — grid, timing, input, feedback

**Files:**
- Modify: `modules/core.lua` (export trial timeline helpers if gui_script needs them — prefer gui_script holds timers), `main/trainer.gui_script`

**Interfaces:**
- Consumes: `modules.core` (trial data), `modules.theme`, `modules.layout`; letter sounds at `/audio#letter_*`.
- Produces: full trial loop; on block end, transitions to summary (Task 8). Input: `audio_match`/`visual_match` register in window `[t_stimulus, t_stimulus+2.5s]`; feedback marks per modality render after each response and re-render at window close for unanswered matches.

- [ ] **Step 1:** Implement `show_session()`: header (`n-back · level n` / `trial i/25` or `warmup`), hairline, 3×3 grid (cells 96pt, gap 8, 1pt hairline frames via 4 thin boxes each or a stroked grid texture — choose shorter tree), fixation `·`, answer cues `[a] audio` / `[l] visual`, feedback mark row.
- [ ] **Step 2:** Implement the state machine `home → session → summary` with timer-driven trials (`t=0` fixation 500 ms → stimulus 500 ms → blank until t=3.0 → next). Use `gui` updates + accumulator in `update(dt)` rather than multiple `timer.delay` calls (one source of time).
- [ ] **Step 3:** On stimulus: fill active cell (ink), `sound.play("/audio#letter_" <> letter)` (dual/audio mode). On trial close: compute feedback marks; render ✓ (hit) / – (miss) / × (false alarm) per answering modality for 400 ms.
- [ ] **Step 4:** Esc anywhere in session → destroy session nodes, `show_home()`; nothing saved. Verify visually via a playthrough + `/console` silent.
- [ ] **Step 5:** Playthrough with deliberate mix (hits, misses, FAs) — confirm marks and no console errors. Commit.

---

### Task 8: Summary screen, adaptation, persistence, history

**Files:**
- Modify: `main/trainer.gui_script`, `modules/storage.lua` (call from gui_script at summary only)

**Interfaces:**
- Consumes: `M.finalize`, `M.level_delta`, `storage.load/record_block`.
- Produces: summary screen (spec layout); Space → new block (same level, fresh sequence); Esc → home; block saved exactly once.

- [ ] **Step 1:** Implement `show_summary(result, level_from, level_to)`: statement `block done` micro, two oversized numerals (visual/audio accuracy %, numeral 56; single mode → one numeral), heading `level 2 → 3` / `held at 2` / `level 2 → 1`, stat rows `6 hits · 1 miss · 1 fa` per modality, hairline separators, buttons `again · space` (outline) / `home · esc` (quiet).
- [ ] **Step 2:** At summary entry: compute results, `storage.record_block()`, `sys.save`. Abort from session never reaches here.
- [ ] **Step 3:** Manual verification — play block to completion; quit app; relaunch; confirm level advanced/saved, history row added (max 12), appearance toggle persisted. `luajit` storage tests still green.
- [ ] **Step 4:** `/command/run` → 200; `/console` clean. Commit.

---

### Task 9: Developer documentation + final loop

**Files:**
- Create: `README.md` (what, install, build/run, tests, folder map, shortcuts), `docs/protocol.md` (the spec protocol section as user-facing doc), `docs/architecture.md` (module map + data flow + state machine diagram in ASCII), `docs/audio.md` (generation, licensing note: macOS TTS output committed; Inter OFL; loudnorm stats), `PROGRESS.md` (status: everything done), `docs/superpowers/plans/2026-11-14-dual-n-back.md` (this plan, kept)
- Modify: `JOURNAL.md` (append build entry with verdict), `PROGRESS.md`

**Interfaces:** none.

- [ ] **Step 1:** Write the four docs. README must include exact run commands: open project in Defold → F5; or editor HTTP API build; `luajit tests/core_test.lua`.
- [ ] **Step 2:** Run the full loop end-to-end: clean build → home → one warmup+scored block → summary → quit → relaunch → appearance dark toggle → Esc mid-block → verify no save. Record anything surprising in `docs/notes.md`.
- [ ] **Step 3:** Design review pass: grep all user-facing strings for `!`, uppercase-first letters outside proper nouns, any non-monochrome values in code, radius > 4, shadow definitions. Fix what it finds.
- [ ] **Step 4:** Append `JOURNAL.md` entry: what was built, verification results (numbered verdicts), known limitations (no runtime screenshot automation, TTS voice is a confound, accessibility).
- [ ] **Step 5:** Commit + tag `v1.0.0` locally if a remote exists (it does not — note as such).

---

## Self-review notes

- Spec coverage: sections map 1:1 — Protocol → Tasks 2/7; Screens → Tasks 6/7/8; Tokens/Type → Tasks 4/6; Persistence → Tasks 3/8; Acceptance criteria → distributed across Tasks 2,7,8,9. Anti-goal A: no reward anywhere (Tasks 4–9 copy review). G5 both appearances: appearance toggle wired Task 6, persisted Task 8.
- Proportion: plan is ~2× the spec, mostly task interface blocks — acceptable.
- Type consistency: `M.finalize` returns `{ visual, audio, combined }`; Task 8 consumes exactly that; storage `record_block(state, block)` consumes `{ d, mode, n, level_to, acc_visual, acc_audio }`.
