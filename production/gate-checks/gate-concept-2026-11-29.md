# Gate Check: Concept → Systems Design

**Date**: 2026-11-29
**Checked by**: gate-check skill
**Tier**: `standard` (review_mode lean, qa.level standard, team.size individual)
**Verdict: FAIL**

## Required Artifacts: 0/1 present
- [ ] `design/gdd/game-concept.md` — MISSING (required at `standard`)

## Recommended Artifacts (a gap is CONCERNS only)
- [ ] Game pillars — missing (`design/game-brief.md` has none)
- [ ] Visual Identity Anchor — missing (brief has one line of art direction, not a visual rule plus 2+ principles)
- [ ] Concept prototype in `prototypes/` with REPORT.md — missing (no `prototypes/` folder)

## Quality Checks: 2/4 passing
- [x] Core loop is described (`design/game-brief.md`, "Core loop")
- [x] Target audience is identified (brief: casual browser and phone players, one-handed, portrait)
- [ ] Game concept reviewed — nothing to review, no concept doc exists
- [ ] Visual Identity Anchor with one-line rule and 2+ principles — not present

## Director Panel Assessment (2 of 4, `workflow: standard`)

Technical Director: **CONCERNS**
- Engine fit is sound (Godot 4.7.2, Compatibility renderer, Godot Physics 2D); no technical blocker.
- Three web-export behaviours are unproven because there is no prototype: stopping browser scroll/zoom/navigation on keys and gestures (input-touch-controls OQ1), save storage and page-hide write safety on Web (save-load), and whether the non-resource map data file ships in the web export (island-world-collision AC-57). Recommends a throwaway web-export spike on a real phone before Technical Setup.
- No Web export preset; `commands.build` is `[TO BE CONFIGURED]`; `commands.run` opens a 1280x720 landscape window for a portrait game.
- `godot-gdextension-specialist` is listed in `specialists.additional` with no need; no performance or load-time budgets exist yet.

Producer: **CONCERNS**
- The missing concept doc is a paperwork gap, not a scope gap; the brief covers pitch, core loop, audience, MVP, out-of-scope and build order. About half a day to convert.
- Scope is controlled; every system traces to one of the brief's 7 MVP items.
- Planning mismatch: the brief lists Shop, XP/Fishdex and Save/Load as MVP, but `systems-index.md` puts them in Vertical Slice. Settle which governs before Pre-Production.
- Main risk: core feel is unproven while a lot of design has piled up. Fishing Duel, Catch Roller, Difficulty Rating and Lure Picker are Needs Revision; no prototype and no code. 11 of 24 GDDs are Needs Revision and each revision ripples through many dependents.
- Recommends a 2-3 day throwaway duel prototype (power bar, fish bar, 30 s timer, 3 fish) with a REPORT.md before revising more GDDs.

Panel: 2 of 4. Creative and Art perspectives not consulted. Set `modes.workflow: full` (or raise `modes.rigor` to `full`) for the complete panel.

## Blockers
1. **No `design/gdd/game-concept.md`** — run `/brainstorm` at standard tier to turn the brief into the concept doc, adding pillars and a Visual Identity Anchor.
2. **Concept not reviewed** — after the concept doc exists, run `/design-review design/gdd/game-concept.md`.

## Recommendations
- Time-box a throwaway duel prototype with `/prototype` before revising more GDDs; fold the phone web-export spike into it.
- Settle which MVP list governs (brief or systems index) before Pre-Production.
- Mark the Vite/React/TS sections of `PLAN.md` as superseded; set `commands.run` to the portrait viewport.
- `design/art/art-bible.md` is listed as required for this phase in the workflow catalog but is not on this gate's checklist; treated as advisory. Write it with `/art-bible`.
- The stage on disk (Concept) is behind the work done (24 GDDs, 9 UX specs). The next gate, Systems Design → Technical Setup, will likely hit the 11 Needs Revision GDDs.

## Stage
Unchanged: **Concept**. `project.yaml` and `production/stage.txt` were not modified (only PASS, or CONCERNS the user accepts, moves the stage).

Chain-of-Verification: 5 questions checked — verdict unchanged (one finding corrected: audience is identified).
