# dual n-back — design

**Status:** approved-by-instruction (2026-11-14) · **Date:** 2026-11-14 · **Engine:** Defold (installed: Defold 2.0)
**Why (one line):** a proper dual n-back trainer for working memory — the stimulus discipline of the real protocol, the visual restraint of `constrained-todo` — so training feels like sitting down to read, not opening a slot machine.

## Intent and why

`justdo` (constrained-todo) exists because conventional task apps optimize for capture, and the list becomes the anxiety. The same failure exists in brain trainers: they optimize for engagement — streaks, XP, confetti — and the engagement becomes the anxiety. This trainer reproduces the standard dual n-back protocol (Jaeggi et al.) with a print-like monochrome interface, honest local history, and zero reward theatre. It is for a person who wants to train working memory on a desktop, once a day, and be told the truth about how they did.

## Goals

- G1. Correct, faithful protocol: 3×3 grid + spoken letters, n-back matching, adaptive n, per-modality scoring.
- G2. Desktop-first, local-only. No accounts, no network, no sync. `sys.save` is the entire data layer.
- G3. constrained-todo look and voice: ink on paper, Helvetica lineage, hairlines, oversized numerals, calm lower-case copy, no exclamation marks, no confetti.
- G4. Clear feedback per trial and per block: per-modality marks after each trial, a complete score card at block end, an unambiguous level-change statement.
- G5. Both appearances (light/dark) from one semantic token set, like the reference design system.
- G6. The whole project builds and runs from a fresh checkout with `bob.jar` or the Defold editor. `luajit` runs the core tests.

## Non-goals

- Mobile, web, console, TV. Desktop (macOS/Windows/Linux) only.
- Sound-off accessibility design, screen-reader support for gameplay (documented limitation).
- Online leaderboards, comparing with others, normative claims about IQ.
- Background music, ambient effects, any reward animation longer than 320 ms.
- Onboarding tutorial (the home screen explains everything that matters).

## Anti-goals (failure modes even if "working")

- A. Celebration: neither per-trial correctness nor level-ups produce fanfare. A mark, a number, silence.
- B. Inaccuracy: the sequence generator must produce the designed match rate deterministically under a seed; the scoring must match the spec below or the app tells the user they were right when they were wrong.
- C. Decorative color: one accent (defaults to ink). Any second hue means the design failed.
- D. Uninterruptible rounds: Esc always aborts to home; no data written for an aborted block.
- E. Hidden state machines: every screen phase is an explicit state; no impossible transitions by construction.

## Constraints

- Defold 2.0, GUI-based UI (`.gui` + `.gui_script`), one `.collection`, no atlases except a 1×1 white texture.
- 960×640 logical window, content column 560 pt, gutter 24 pt (constrained-todo `LAYOUT`).
- No Defold asset-store dependencies. Zero external libraries at runtime. OFL font (Inter) bundled.
- Audio must be generated locally, committed, and licensed: `say` → aiff → `ffmpeg` loudnorm → 44.1 kHz 16-bit mono WAV.
- Lua in modules must stay Lua 5.1 compatible (Defold) and run under `luajit`.

## Approaches considered

### 1. UI construction: static `.gui` vs runtime-created nodes — **runtime-created nodes in `trainer.gui_script`**

Static nodes give you an editor tree and drift risk the moment a state changes. The UI here is three screens + grid + summary, all token-driven; creating nodes at runtime keeps every value in one place (the palette/layout module) and means the `.gui` file contains only the root. Trade-off: layout code is imperative; mitigated by a single `layout.lua` of measurements.

### 2. Audio source: human recording vs TTS vs tones — **8 spoken letters via `say`, normalized**

Proper dual n-back requires discriminating spoken letters. Tones would be a different task mislabeled. Human recording is unavailable and unlicensed. macOS `say` with a clear voice (Samantha) produces usable consonants; ffmpeg `loudnorm` equalizes perceived loudness. Trade-off: machine timbre, identical across sessions (which is actually desirable — one voice, no confound). Documented in `docs/audio.md`.

### 3. Adaptation engine: separate code paths per mode vs one engine with mode filter — **one engine, mode in `config`**

Dual/visual/audio differ only in which streams are scored and displayed. One `core.lua` with a `mode` field is one source of truth for sequence generation, scoring, and adaptation; visual-only and audio-only are the same loop with one stream masked. Trade-off: slightly more branches in the matcher; offset by one set of tests.

### 4. Persistence: custom JSON vs `sys.save` — **`sys.save`**

Desktop-only requirement makes platform abstraction unnecessary. `sys.save` writes to the correct platform data dir and round-trips Lua tables natively (it serializes). Schema version field for future migrations.

### 5. Verification: bob headless vs editor HTTP API — **editor HTTP API as primary, bob as fallback**

The zrnge Defold MCP is connected (28 tools) but its `defold_build` expects `bob.jar` beside the editor and `java` on `PATH` — neither exists here. The editor HTTP API (`/command/run`, `/console`, `/preview`) is supported by Defold 2.0 and verified in the official ai-agents manual. bob is the fallback for headless CI. Runtime screenshots would need the Automation Bridge extension — out of scope; verification is build/console/preview + luajit + human playthrough.

## The design

### Screens

**home** — Stat pair hero.

```
  dual n-back                                ← micro caps, tracked

  2          12        41                    ← numeral 56, tabular
  level      best      blocks                ← micro labels, 3-col stat pair

  ─────────────────────────────────          ← hairline

  mode   [dual ·] [visual] [audio]           ← segmented, ink underline on selected
                                             ← selected renders filled
  appearance   light / dark                  ← toggle, right of mode row

  [ start  · space ]                         ← outline button, 44pt

  ─────────────────────────────────          ← hairline

  last blocks                                ← label micro, muted
  2026-11-14   dual   2 → 3   85%            ← history rows, hairline separators
  2026-11-13   dual   3       60%            ← level change shown only when it changed
```

**session** — one screen, no chrome beyond geometry.

```
  n-back · level 2                trial 7/25 ← header 52pt, label micro
  ─────────────────────────────────────       ← hairline

            ┌───┬───┬───┐
            ├───┼───┼───┤                     ← 3×3, cell 96pt, gap 8, hairline stroke
            └───┴───┴───┘                     ← active cell filled ink

                 ·                             ← fixation, subtle (fixed between trials)

   [ a ] audio          [ l ] visual           ← answer cues, label, keys boxed
   ─────────────────────────────────────      ← hairline
        audio ✓   visual ×                     ← feedback marks, 13pt, 400ms
```

Warmup trials show `warmup` instead of `trial n/25`, and are unscored; counter shows `n/20`. Esc aborts silently (no save, no toast).

**summary** — truth, then one decision.

```
  block done                                ← statement micro

  90%       80%                             ← two oversized numerals (visual / audio)
  visual    audio                            ← micro labels

  level 2 → 3                               ← heading 22; or "level held at 2" / "level 2 → 1"

  visual   6 hits · 1 miss · 1 fa
  audio    5 hits · 2 miss · 0 fa
                                          ← 13pt tabular rows, hairline separated
  [ again · space ]   [ home · esc ]         ← outline / quiet buttons
```

### Tokens (semantic roles, both appearances)

| Role | light | dark |
|---|---|---|
| canvas | `#fcfcfc` | `#000000` |
| surface | `#f4f4f4` | `#101010` |
| text | `#1c1c1c` | `#f2f2f2` |
| textMuted | `#6e6e6e` | `#8a8a8a` |
| hairline | `#e1e1e1` | `#1f1f1f` |
| hairlineStrong | `#c9c9c9` | `#2b2b2b` |
| inverse (button fill) | `#1c1c1c` | `#f2f2f2` |
| onInverse | `#fcfcfc` | `#000000` |
| accent | `#1c1c1c` (ink) | `#f2f2f2` (paper) |

Contrast: text on canvas ≥ 12:1 both modes; textMuted ≥ 3:1. Nothing else uses color.

### Type & spacing

TYPE: micro 11, label 13, body 15, title 17, statement 26, heading 22, numeral 56. Tracking: −2.8 at numeral; 0 elsewhere. Font: Inter (OFL, bundled) — the closest open Helvetica lineage; numerals use tabular figures. SPACING_STEPS (4pt grid, 2pt half-step) from the reference system; LAYOUT: gutter 24, content 560, control 44, header 52.

### Motion

Stimulus swap ≤120 ms (instant). Feedback marks in/out 120 ms. Screen fades 200 ms. Summary numerals do not animate (the reward is information). Reduced motion: everything → 0 ms, structure unchanged. No easing curve celebrates; standard cubic-bezier only.

### Copy rules

Lower-case. No exclamation marks. Never "great/excellent". Decline language like the reference: "block done." not "congratulations." Level change is stated factually: "level 2 → 3" / "held at 2". Warmup is honest: "warmup — not scored."

### Protocol (the part that must be correct)

**Sequence generation** (`core.lua`, seeded LCG, `seed` from `os.clock() + os.time()` at block start):

1. Streams: visual positions 1–9, audio letters from {C,H,K,L,Q,R,S,T}. Independent RNG per stream.
2. Base 20 scored + 5 warm-up trials. For each stream independently, designate `target_count = clamp(round(0.25 * 20), 4, 6)` match positions among indices ≥ n (0-based positions n..24 in the scored region); a designation forces that trial's stimulus to equal the stimulus n back **in that stream** (overriding the random draw). Other trials draw freely but are re-drawn (max 8 retries) to a different symbol than the n-back symbol to enforce the target rate; if still equal after 8 tries, it counts as a match (honest fallback, counted and logged, not hidden).
3. Matches in dual mode may coincide across streams; the score card says so rather than preventing it (prevention would bias the generator).

**Trial timeline** (per trial, timer-driven):

- t=0: fixation `·` (500 ms), current level header tick.
- t=0.5: stimulus visible 500 ms — grid cell filled, letter WAV starts.
- t=1.0: stimulus hidden. Response window stays open until t=3.0.
- t=1.0–3.0: blank; `a`/`l` register for the current trial; feedback marks shown after the response *and* at t=3.0 if a match went unanswered.
- t=3.0: next trial. 20 scored trials. Then summary, save, adapt.

Keys: `a` = audio match, `l` = visual match (both in dual). Visual-only/audio-only: single key `a`/`l` respectively (still labelled). Space = start/again. Esc = home/abort. `1`/`2`/`3` = dual/visual/audio on home. `b` (or button) toggles appearance.

**Scoring** (per modality, over 20 scored trials):

- hit = match occurred ∧ key pressed during window; miss = match ∧ no press; false alarm = no match ∧ press; correct rejection = no match ∧ no press.
- Accuracy per modality = (hits + correct rejections) / 20. Combined = mean of the two (dual) or the single value (single modes).
- Adapt: **both** modalities ≥ 80% → level+1; **either** ≤ 50% → level−1; otherwise hold. Single modes judge on that modality. Clamp 1…9. Start at 2.

**Persisted state** (`sys.save("dualnback.json")`-equivalent, versioned):

```
{ v = 1,
  appearance = "light",
  level = { dual = 2, visual = 2, audio = 2 },
  best  = { dual = 2, visual = 2, audio = 2 },
  history = [ { d = "2026-11-14", mode = "dual", n = 2, level_to = 3, acc_visual = 0.9, acc_audio = 0.8 }, … (max 12) ] }
```

Aborts write nothing. Saves happen only in the summary state, transactionally (build table, then `sys.save`).

## What's left to the builder

- Exact Inter weight files (Regular/Medium/SemiBold, keep ≤ 3) and the five `.font` sizes actually used (numeral 56, heading 22, body 15, label 13, micro 11) — routed through the editor or written as text protos, compile-verified.
- Precise `.gui` node ids; keep them kebab-case (`home-root`, `stat-level`, …).
- The exact hairline stroke implementation (4×4 white texture tinted, or four 1-pt boxes per frame) — evaluate both in the editor; pick shorter node tree.
- Whether `audio.go` uses 8 sound components or one streamed bank — start with 8 components, it is simpler and 8 files × 40 KB is nothing.
- Letter WAV stems: generate, loudness-check with `ffmpeg -af loudnorm=I=-16:TP=-1.5`, listen-QA once, commit.

## Acceptance criteria & verification loop

1. `luajit tests/core_test.lua` — green (deterministic seed, target rate ±1 trial over 200 simulated blocks, adaptation rules at boundaries 0.5/0.8, abort-saves-nothing).
2. Editor HTTP API `/command/run` → 200; `/console` shows no ERROR. (bob fallback if editor headed session unavailable.)
3. `/preview/main/main.collection?width=960&height=640` renders the home screen; manual eyeball vs this doc: hero numerals, hairlines, alignment.
4. Playthrough: home → space → session → answered/all-miss/all-FA block → summary → space again → esc abort mid-block (no save) → level unchanged.
5. Persistence: quit after a block, relaunch, level and history persist; `appearance` toggle survives restart.
6. Design review: every string lower-case, no `!`; radius ≤ 4; one accent; hairlines only as separators; 44 pt minimum on every control.

**The loop ("RL"):** implement → `luajit` → `/command/run` → `/console` → fix → repeat. Nothing ships on "looks done"; each pass ends with a numbered verdict (`1 PASS/FAIL — what — evidence`). Cap: 5 fix attempts per issue, then the issue becomes a journal entry and an owner question.

## Folder map

```
game.project  input/game.input_binding  main/main.collection
main/trainer.gui  main/trainer.gui_script
modules/core.lua  modules/storage.lua  modules/theme.lua  modules/layout.lua
sounds/{c,h,k,l,q,r,s,t}.wav
fonts/Inter-*.ttf fonts/*.font
tests/core_test.lua
docs/           (protocol.md, architecture.md, audio.md, decisions/)
README.md  PROGRESS.md  JOURNAL.md  AGENTS.md  docs/superpowers/specs/2026-11-14-dual-n-back-design.md
```

## Open questions

None for the owner. Builder calls are flagged above; everything else is decided.
