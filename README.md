# dual n-back — attempt #1 (frozen)

What: a dual n-back trainer — 3×3 grid position (visual) + spoken letter (audio),
n trials back. Ink-on-paper monochrome design.

Status: **frozen 2026-11-14** — the owner re-scoped the deliverable to web + iOS.
The Defold engine cannot verify either target on this machine (no `bob.jar`, no
Java, no HTML5 export path; builds only via the editor's HTTP API), so no
production work lands here anymore. This repo is kept as the record, not the product.

The live app: [stussysenik/dual-n-back-app](https://github.com/stussysenik/dual-n-back-app) —
<https://dual-n-back-app.vercel.app> (Expo, web + iOS).

## the two repos

- **dual-n-back** (this repo) — attempt #1, Defold/desktop. Frozen. Holds the
  approved screens mock (`docs/mocks/2026-11-14-screens/`), the normative design
  spec (`docs/superpowers/specs/2026-11-14-dual-n-back-design.md`), the semantic
  token table, and the `luajit` core/storage tests that the live app's vitest
  suite ports.
- **dual-n-back-app** — attempt #2, Expo (web + iOS). The product.

If you are looking for the app, it is the other repo. If a design question
mentions "the approved mock" or the spec, they live here.

## history

Build log and decisions: `JOURNAL.md` (append-only). The pivot entry is
2026-11-14 — PIVOT: attempt #1 frozen; delivery moves to Expo (web + iOS).
