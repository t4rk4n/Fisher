# Save & Load: Review Log

## Review: 2026-11-27 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean, single-session analysis)
Blocking items: 4 | Recommended: 6
Summary: The design is strong and precise: Rules, Formulas and Acceptance Criteria agree on nearly every point, and registry values (total_xp_max, max_frame_dt, max_elapsed, starter_worms, pool_count, fish_stack_max, the five save_* constants) match. Four narrow blockers: a data-loss path in promotion, a contradiction on page_hidden during a write, an undefined end state for start() failures, and an incomplete SL1 amendment for the Start over confirm.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Core Rule 3 / AC-04: `validates` covers the envelope only, so a current copy refused by an owner at load was copied over the good previous; a cut between copy and move left both copies unrestorable. Fixed: `current_known_bad` flag, edge case, AC-04 case S5.
- [BLOCKING] Core Rule 6 / F2 / AC-11: Rule 6 said `on_page_hidden()` writes synchronously, F2 and AC-11 said it waits for a running write to finish (a hidden page gets no ticks). Fixed: a save is one synchronous call (user decision); F1, F2, States, AC-11, AC-25, AC-27 reworded.
- [BLOCKING] States and Transitions / Rule 10: end state of `storage_unavailable`, `not_ready`, `new_game_failed` undefined; `storage_unavailable` missing from Rule 10's codes. Fixed: Failed covers every failure, new "What each failure leaves" table, `restart()` and `load(constants)` allowed while Failed, AC-23 extended.
- [BLOCKING] Dependencies, SL1: Scene Flow's BootError has one button and no modal slot in Boot/BootError, so Start over's confirm had no place. Fixed: SL1 adds a second button and an in-screen confirm state (user decision) and changes Scene Flow's Save & Load row to Hard.
- [RECOMMENDED] F1 / F2 / AC-26: F1 dropped the dt of the tick a write finished, F2's order and AC-26's values counted it. Fixed: attempt made in the tick, after `t` is advanced.
- [RECOMMENDED] Core Rule 2: `check` over exact stored text; decimals (player x, y, Fishdex lengths) need full-precision output or integer storage. Fixed in Rule 2 and Open Question 8.
- [RECOMMENDED] Overview / Rule 1: the Player position exception (Rule 7.4) was not stated. Fixed.
- [RECOMMENDED] Quick reference / Dependencies: layer said Foundation (index: Polish); SL9 already applied; Polish-layer index line omits Scene Flow. Fixed in the GDD; the index line is noted in SL9 and not yet edited.
- [RECOMMENDED] Open Question 7: constants are already registered. Marked resolved.
- [RECOMMENDED] F1 Output Range: operation count (three) disagreed with AC-03 (four primitives plus a read of current). Fixed.
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at standard); Constants table and Game Feel cover them.

Receipt: none stamped. This GDD was revised after this review (the four blockers and six recommended items above), so a content hash taken now would describe the revised text, not the text that was reviewed. Leaving it out makes the next `/design-review` read RECEIPT: NONE and run a full re-review, which is what is wanted.
