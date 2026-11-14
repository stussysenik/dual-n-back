# Screens — design answer

Charter: deliverable = `mock.html` + `shot.png`; production GUI code moves only after the owner's yes. Throwaway: nothing in production imports this folder; undo = delete it.

**What the mock decides.** Three screens, both appearances, one page, frames at exactly 960×640 (the product canvas), 1× scale, system Chrome via Playwright.

**Tokens.** Verbatim from the spec token table — light canvas `#fcfcfc` / dark `#000000`, one accent = ink (`#1c1c1c` light / `#f2f2f2` dark), hairlines only as separators, radius 2 on controls and cells, 44 pt minimum control height, content column 560, gutter 24, header 52. Inter 4.1 (OFL, `fonts/`) with `tnum` on all numerals; numeral 56 tracked −2.8, heading 22, body 15, label 13, micro 11 tracked .12em on wordmark and kickers.

**Layout decisions the spec left open.**
- Appearance toggle sits on its own line under the mode segmented control (the spec's ASCII layout), not crammed onto the mode row — one line ran full and the two segmented groups read as one toolbar.
- Session renders two phases per appearance, not one: `session · stimulus` (ink cell, empty marks row reserved) and `session · response` (stimulus hidden, fixation restored, marks shown). The same screen, so both belong in the yes. The marks row reserves its 44 px in the stimulus phase so the layout never jumps.
- Marks render as `audio ✓` / `visual ×` under a hairline, 48 px apart, centered — one line, per modality, straight from the spec.

**Numbers.** Home hero `2 / 12 / 41`, history rows, accuracy `90/80`, level `2 → 3`, and `6 hits · 1 miss · 1 fa` are illustrative for layout. They are consistent with each other (90% visual = 18/20 correct rejections+hits; 6 hits + 1 miss + 1 FA plausible), but they are not a record of anything — the footnote under the history list says so inside the frame. Real rows come from `sys.save`.

**States shown.** Ready states only — home, both session phases, summary. Warmup header, empty history, and error states are out of this mock; they are specified in `docs/superpowers/specs/2026-11-14-dual-n-back-design.md` and will be built and checked in the running app under the verify loop.

**A11y.** Not assessed here — this is a pixel gate, not a focus audit; reduced-motion and contrast are handled in the build (spec: reduced motion → 0 ms; text-on-canvas ≥ 12:1, muted ≥ 4.5:1 both appearances) and checked in the running app.

**Undo.** Delete `docs/mocks/2026-11-14-screens/`.
