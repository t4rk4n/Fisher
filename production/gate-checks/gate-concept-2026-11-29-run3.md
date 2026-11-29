# Gate Check: Concept → Systems Design (third run)

**Date**: 2026-11-29
**Checked by**: gate-check skill
**Tier**: `standard` (review_mode lean, qa.level standard, team.size individual)
**Verdict: CONCERNS**
**Supersedes**: `gate-concept-2026-11-29-rerun.md` (CONCERNS) and `gate-concept-2026-11-29.md` (FAIL). Both kept for history.

## Required Artifacts: 1/1 present
- [x] `design/gdd/game-concept.md`

## Recommended Artifacts
- [x] Game pillars (5 pillars, 4 anti-pillars)
- [x] Visual Identity Anchor ("Pocket Pixel Shore": one rule, 3 principles)
- [x] Concept prototype with REPORT.md — `prototypes/fishing-duel-concept/REPORT.md`, verdict PROCEED, hypothesis CONFIRMED by one internal tester (was missing in the earlier runs)

## Quality Checks: 4/4 passing, with a caveat
- [x] Core loop described
- [x] Target audience identified
- [x] Visual Identity Anchor has a one-line rule and 2+ principles
- [x] Concept reviewed — `/design-review` verdict NEEDS REVISION (not MAJOR REVISION NEEDED). Caveat: lean-mode review, anchored, blocker fixes not re-reviewed.

## Director Panel Assessment (2 of 4, `workflow: standard`)

Technical Director: **CONCERNS**
- Run 2's main gap is closed: the duel was built in Godot, ran first time, went through 3 builds and logged 21 duels. Nothing unusual is needed from the engine; no technical blocker to entering Systems Design.
- Still open: three web-export behaviours (stopping browser scroll and zoom, save safety when the page is hidden, whether the map data file ships), no `export_presets.cfg`, no web-export module in the engine reference. The prototype tested keyboard and mouse only, while the game's promise is "one thumb" on a phone. Run the phone/web spike before Technical Setup.
- The prototype reversed several GDD assumptions (line length, bar speed by tier instead of species, resting drift, tip-touch instead of marker size). `REPORT.md` lists 7 documents to amend, none applied yet; do them before systems design builds on the duel, catch roller, gear or fish data.
- The concept doc is partly out of date (Design Risks, Open Questions).
- Evidence is thin (one tester who saw every build); Hard and Super hard are unwinnable with starter gear. Treat the numbers as starting values and write gear scaling into the Formulas of the gear and catch GDDs.

Producer: **CONCERNS**
- Scope is adequate for entering Systems Design. The prototype removed run 2's biggest schedule risk; its changes are to numbers and rules, not a pivot, so the MVP list and Scope Tiers still hold.
- The 7 pending amendments belong in Systems Design and do not block entry, but they are its first sequenced block: catch-roller F3-F5, fishing-duel rules 6-10, gear-stat-engine, fish-and-pool-data, then registry, concept and index, with `/design-review` after each, before any `/design-system` on new systems. On top of 11 Needs Revision GDDs, probably a few days of solo time on documents.
- The schedule is still uncalibrated; run `/estimate` on the MVP before Pre-Production, using the roughly 1-hour, 3-build prototype as a first data point.
- The concept doc is out of date (line 213, lines 227-229); update with the Core Loop amendment.
- Plan a second, fresh tester and the concept's fresh-session design re-review early in Systems Design. The web-export and phone spike is the main risk to the "weeks" timeline; time-box it in parallel with the amendments.

Panel: 2 of 4. Creative and Art perspectives not consulted. Set `modes.workflow: full` (or raise `modes.rigor` to `full`) for the complete panel.

## Blockers
None.

## Concerns
1. **Stale concept doc** — Core Loop (line 100) still describes the old "marker", Design Risks (line 213) says "no prototype exists", Open Questions (line 227) lists duel fun as unanswered. Fix: update with the Core Loop amendment.
2. **Seven GDD amendments pending** — fishing-duel.md rules 6-10, catch-roller.md F3-F5, gear-stat-engine.md, fish-and-pool-data.md, the registry, the concept Core Loop, the systems index. First block of Systems Design work.
3. **Weak concept review** — lean, anchored, fixes unverified. Fix: fresh-session `/design-review design/gdd/game-concept.md`.
4. **Web-export and phone spike not done** — no Web preset, phone test or web-export notes in the engine reference.
5. **Thin evidence, uncalibrated estimates** — one internal tester; estimates unsourced. Fix: a second, fresh tester and `/estimate` on the MVP.

## Recommendations
- Order of work in Systems Design: concept doc fix, the 7 amendments with `/design-review` after each, then new systems; run the web-export spike in parallel.
- Advisory: `design/art/art-bible.md` is conditional at `standard`; age range, a third reference and non-game inspirations are still open in the concept.

## Stage
Advanced to **Systems Design** on 2026-11-29 after the user accepted the concerns below (see Accepted Risks). No required check was NOT ASSESSED, so the override was available.

### Accepted Risks
Accepted by the user on 2026-11-29 ("Accept risks, advance"):
- Stale concept doc (Core Loop line 100, Design Risks line 213, Open Questions line 227) — accepted by the user, 2026-11-29
- Seven GDD amendments pending (fishing-duel, catch-roller, gear-stat-engine, fish-and-pool-data, registry, concept Core Loop, systems index) — accepted by the user, 2026-11-29
- Weak concept review (lean, anchored, fixes not re-reviewed) — accepted by the user, 2026-11-29
- Web-export and phone spike not done (no Web preset, phone test or web-export engine notes) — accepted by the user, 2026-11-29
- Thin evidence (one internal tester) and uncalibrated estimates — accepted by the user, 2026-11-29

Chain-of-Verification: 5 questions checked — verdict unchanged. Re-checked against files: concept lines 100, 213 and 227 are stale; the prototype report's recommendation is PROCEED; the stage files still read Concept; the review log carries the NEEDS REVISION verdict.
