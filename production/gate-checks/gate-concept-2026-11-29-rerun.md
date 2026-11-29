# Gate Check: Concept → Systems Design (re-run)

**Date**: 2026-11-29
**Checked by**: gate-check skill
**Tier**: `standard` (review_mode lean, qa.level standard, team.size individual)
**Verdict: CONCERNS**
**Supersedes**: `gate-concept-2026-11-29.md` (FAIL: `design/gdd/game-concept.md` was missing). That report is kept for history.

## Required Artifacts: 1/1 present
- [x] `design/gdd/game-concept.md` — present, 13.8 KB, every template section filled, no placeholders

## Recommended Artifacts
- [x] Game pillars — 5 pillars with design tests, 4 anti-pillars
- [x] Visual Identity Anchor — "Pocket Pixel Shore": one visual rule, 3 supporting principles, colour philosophy
- [ ] Concept prototype in `prototypes/` with REPORT.md — missing (no `prototypes/` folder)

## Quality Checks: 4/4 passing, with a caveat
- [x] Core loop described
- [x] Target audience identified
- [x] Visual Identity Anchor has a one-line rule and 2+ principles
- [x] Concept reviewed — `/design-review` verdict NEEDS REVISION (not MAJOR REVISION NEEDED), meets the gate's wording. Caveat: lean-mode review, the reviewer also drafted the concept, and the 2 blocker fixes were not re-reviewed (`design/gdd/reviews/game-concept-review-log.md`).

## Director Panel Assessment (2 of 4, `workflow: standard`)

Technical Director: **CONCERNS**
- Concept is feasible on Godot 4.7.2 / GDScript (2D portrait, no networking, low art complexity, Compatibility renderer for web). Nothing blocks entering Systems Design.
- The three web-export risks are now written in the concept (Technical Considerations, Risks) but remain unverified: stopping browser scroll/zoom/navigation, save storage and page-hide write safety, whether the map data file ships in the web export.
- No `prototypes/` folder, so the duel's feel is unproven; run the throwaway duel prototype before revising the four core duel GDDs further.
- No `export_presets.cfg` (no Web preset) and no phone test. Touch input suppression is the item most likely to change the input and UX GDDs, so spike it before those GDDs reach Approved.
- The engine reference has no web/HTML5 export module; add one (or refresh via `/setup-engine`) before Technical Setup.

Producer: **CONCERNS**
- The required artifact is in place and last run's blocker is fixed; brief and systems index now use the same MVP. Nothing blocks entering Systems Design.
- Prototype still missing; prototype first (2-3 days), then revise the 11 Needs Revision GDDs in dependency order, or the cascade is done twice.
- Schedule is uncalibrated: every tier timeline is labelled unsourced and "MVP 1-2 weeks" sits against 24 GDDs plus 9 UX specs for one developer. Run `/estimate` after the prototype.
- The concept review is weak evidence (lean, anchored, NEEDS REVISION); do the fresh-session re-review early in Systems Design.
- Scope cut list is sound (Shop, XP, Fishdex, hats, save are Vertical Slice).

Panel: 2 of 4. Creative and Art perspectives not consulted. Set `modes.workflow: full` (or raise `modes.rigor` to `full`) for the complete panel.

## Blockers
None.

## Concerns
1. **No duel prototype** — the duel's feel is unproven while 24 GDDs depend on it. Fix: `/prototype fishing duel` (2-3 days, throwaway).
2. **Weak concept review** — lean, anchored, fixes unverified. Fix: fresh-session `/design-review design/gdd/game-concept.md`.
3. **Web-export risks unverified** — no Web export preset, no phone test, no web notes in the engine reference. Fix: web-export spike on a real phone before the input and UX GDDs reach Approved.
4. **Uncalibrated schedule** — estimates are unsourced. Fix: `/estimate` after the prototype.

## Recommendations
- Prototype first, then revise the Needs Revision GDDs in dependency order.
- Advisory: `design/art/art-bible.md` is conditional at `standard` (required once visual-asset stories exist); age range, a third reference and non-game inspirations are still open in the concept.

## Stage
Unchanged: **Concept**. `project.yaml` and `production/stage.txt` were not modified. A CONCERNS verdict moves the stage only if the user explicitly accepts the concerns above; no such acceptance has been given.

Chain-of-Verification: 5 questions checked — verdict unchanged. Re-checked against files: stage files still read Concept; concept holds 5 pillars, 4 anti-pillars and the anchor with 3 principles, with no placeholders; review log carries the NEEDS REVISION verdict; art bible is conditional at `standard`.
