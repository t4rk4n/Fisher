# Review Log: Angler XP & Level

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode; no Phase 3b)
Blocking items: 2 | Recommended: 6
Summary: The formulas re-derive exactly (cost table, thresholds, bonus table, Pike flip at level 14, Perch flip at level 21, the six rounding ties, the 1,600-case oracle, the levels-gained bounds) and registry values match. Two spec contradictions blocked approval and were revised the same day; the rest is registry and acceptance-criteria housekeeping.
Prior verdict resolved: Partly. The GDD header records an earlier NEEDS REVISION on 2026-11-17, but no review log existed, so its blocking items could not be tracked.
Findings:
- [BLOCKING] Core Rules 9 and 12: `level_bonus_for` was listed as an allocation-free per-frame read but returned a Dictionary, and Pool Interaction & Entry works out player power every physics frame. Fixed: it now returns a plain float (`-1.0` for an invalid level or not ready); rules 9 and 12, the Interactions table, edge cases and AC-11, AC-15, AC-22, AC-28, AC-36, AC-49 and AC-50 updated.
- [BLOCKING] Interactions and Dependencies: Pool Interaction & Entry was listed as an indirect reader, but it reads `get_level()` every frame, and its own GDD still said "Not designed" and "provisional". Fixed: both tables here corrected, a Cross-References row and amendment X9 added, and the two stale rows in `pool-interaction-entry.md` updated.
- [RECOMMENDED] Cross-References / registry: `xp_base`, `xp_growth`, `xp_exp`, `level_bonus_shape`, `xp_round_eps`, `species_xp_max` and `xp_mult_max` are not in `design/registry/entities.yaml`. Open.
- [RECOMMENDED] Open Questions 2: "resolve by before Gear X1 is applied" but X1 was applied 2026-11-17; only the Pike flip was checked. Open.
- [RECOMMENDED] Core Rule 12 / X5: `get_total_xp()` returns `-1` when not ready, so Save & Load could persist it; X5 should say Save & Load never saves while not ready. Open.
- [RECOMMENDED] Acceptance Criteria: AC-53 is not pass/fail as worded (use 0.7519 at or above `rating_min_ratio_medium` 0.75 is Medium, 0.7468 below it is Easy); AC-15 and AC-21 rest on code review; the Game Feel targets (first level-up in about 3 catches, about 26 catches per late level) have no criterion. Open.
- [RECOMMENDED] Systems index: row 13 says Designed while the GDD is In Review. Open.
- [RECOMMENDED] Core Rule 12: `new_game` is described as "cannot fail" but can return `not_ready`. Open.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at `standard`); Open Question 3 admits the first levels are imperceptible, which undercuts the Overview's claim.
Receipt note: the reviewed GDD and `pool-interaction-entry.md` are deliberately not stamped below, because both were edited after the review. The next `/design-review` will therefore see the GDD as NEW and run a full re-review.
Reviewed-Content-Hash: design/registry/entities.yaml 13938f11349bff9a8b1cc9463953f1e572673708
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/gdd/systems-index.md 7ebf1a23af155e77ecff9a7a2e360754828fcb00

## Review — 2026-11-17 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode; no Phase 3b)
Blocking items: 0 | Recommended: 7
Summary: Full re-review after the two blockers of the earlier entry were revised. The cost table, thresholds, bonus table, Pike flip (level 14), Perch flip (level 21), levels-gained bounds and pacing table all re-derive exactly, and registry values match. What remains is stale text and registry housekeeping; the design is sound and implementable as written.
Prior verdict resolved: Yes. Both blockers (per-frame allocation of `level_bonus_for`; Pool Interaction dependency direction) are fixed and consistent across the rules, Interactions table and ACs.
Findings:
- [RECOMMENDED] Dependencies (Gear row): says "its F3 holds the stand-in", but X1 is applied and Gear F3 now calls `level_bonus_for`.
- [RECOMMENDED] Cross-References / registry: `xp_base`, `xp_growth`, `xp_exp`, `level_bonus_shape`, `xp_round_eps`, `species_xp_max` and `xp_mult_max` are still missing from `design/registry/entities.yaml`, though the section says they were added. Carried over from the prior review.
- [RECOMMENDED] Systems index: row 13 said Designed while the GDD was In Review. Fixed with this review (now Approved).
- [RECOMMENDED] Open Questions 2: "before Gear X1 is applied" is stale (X1 applied 2026-11-17); only the Pike flip was checked.
- [RECOMMENDED] Core Rule 12 / X5: `new_game` "cannot fail" contradicts its `not_ready` return (AC-49); X5 should say Save & Load never saves while not ready, since `get_total_xp()` returns -1 then.
- [RECOMMENDED] Core Rule 12: `level_bonus_for` with a whole float (5.0) is unspecified, while `set_state` accepts whole floats.
- [RECOMMENDED] Acceptance Criteria: AC-15 and AC-21 rest on code review; AC-53 ends in a soft "confirm the tier bounds" (rewrite as 0.7519 at or above `rating_min_ratio_medium` 0.75 is Medium, 0.7468 below it is Easy); the Game Feel targets have no criterion.
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`); Open Question 3 admits the early levels are imperceptible, which undercuts the Overview.
- [ADVISORY] Dependency graph: Save & Load and Fishdex GDDs do not exist yet (Save & Load is a hard dependency; amendment X5 waits on it).
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/registry/entities.yaml 13938f11349bff9a8b1cc9463953f1e572673708
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/systems-index.md a07f33b0c88e50741756cdb0dcab2ca2a9c8de3d
