# Review Log: Fishdex

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean mode); the reading was done by a fresh-context subagent because the GDD was authored in the same session
Blocking items: 1 | Recommended: 12
Summary: The design is coherent. Registry values, species data and arithmetic are correct, and the retry points and return shapes agree across rules, states, edge cases and ACs. One fixture error blocks approval: STARTER-R totals 165 coins with the amount 10 twice, so AC-20 and AC-26 (155, each amount once) cannot pass for a correct implementation.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Acceptance Criteria (line 273, AC-20, AC-26): STARTER-R is STARTER plus marlin, which gives 10+10+30+75+40 = 165 with 10 twice, not the stated 155 with each amount once. Define STARTER-R as minnow, pike and marlin only, or change the expectations to 165.
- [RECOMMENDED] Rule 14 / AC-27 / AC-29: the load call that returns `invalid_data`, `warnings` and `bound` is not defined; line 184 is garbled.
- [RECOMMENDED] Rule 8 / F5: Inventory `not_ready` is called "cannot be cured by waiting", but it can be; state that Save & Load loads the Inventory before `settle()`.
- [RECOMMENDED] Core Rule 12: `set_state` validation order for an unknown species with invalid content, and the `invalid_state` behaviour, are unspecified.
- [RECOMMENDED] Rule 3 / line 156 vs rule 10 / AC-07: `new_species` is true for any 0 to 1 count change but false for non-catchable species; add the exception.
- [RECOMMENDED] Acceptance Criteria: `ghost` is both an unknown id (AC-16, AC-32) and a valid non-catchable id (AC-07, AC-36).
- [RECOMMENDED] Game Feel / Open Question 5 / AC-38: the BEST tag for a catch that is both longer and higher quality is undecided and has no screenshot.
- [RECOMMENDED] Interactions / Game Feel: the discovery reward is not on the card's result record, so the player is not told the coins came from the Fishdex.
- [RECOMMENDED] Line 151 vs rule 10 / F2: length limit is worded as "above the maximum" in one place and as `len10 > round(MAX x 10)` in another; they differ for 500.04.
- [RECOMMENDED] Edge Cases: a catchable species whose pool weights are all 0 can never be caught, so the log cannot complete.
- [RECOMMENDED] Rule 14: logger interface, Fishdex ownership and lifetime, `String` vs `StringName` ids, and an upper validity bound on `FISHDEX_LENGTH_CM_MAX` are undefined.
- [RECOMMENDED] Dependencies: amendments F1-F4 and F6-F9 are unapplied, so neighbouring GDDs contradict this one; apply or schedule them before the epics.
- [RECOMMENDED] Header: status says Designed while systems-index row 14 says Needs Revision.
- [RECOMMENDED] Acceptance Criteria: AC-01, AC-02, AC-13 rest on code review; AC-38 and AC-43 are not measurable; AC-41 has no pass criterion.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at `standard`).
- [ADVISORY] Dependency graph: Save & Load and Shop & Fishdex Screens GDDs do not exist yet.
- [ADVISORY] Line 265 "Registry entries to add" is stale; the entries exist. Validity limits (200, 1,000, 999,999) are not in the registry notes.
Receipt note: the hashes below are of the GDD as reviewed. The GDD is revised after this review, so the next `/design-review` will see it as CHANGED and run a full re-review.
Reviewed-Content-Hash: design/gdd/fishdex.md dacd1cd5544b4cef22ac5b4afa6bf78a28a0001e
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/catch-roller.md 4c5df6aaae642130c2a234f70a826579e9556cae
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/systems-index.md b7cb5639b4749682ed7f3be0b9615bfdce8e4883
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean mode)
Blocking items: 1 | Recommended: 6
Summary: Second review of the revised GDD. The prior blocker (STARTER-R fixture) and 11 of the 12 recommended items are fixed, and registry values, species data and AC arithmetic check out. One interface mismatch blocked approval: the Inventory refuses any non-integer amount (even 10.0) as invalid_amount, while the Fishdex accepted whole-float rewards from a JSON data file, so every payment could be refused forever. It was revised in the same session.
Prior verdict resolved: Yes (blocker fixed; amendments to neighbouring GDDs still scheduled)
Findings:
- [BLOCKING] Core Rule 8 / F1 / AC-27: whole-float rewards (10.0) pass setup() but grant_coins refuses non-integers as invalid_amount. Fixed: whole-number constants are stored as integers, FakeInv refuses non-integer n, AC-27 extended.
- [RECOMMENDED] Rule 15 / AC-27: the source of the five constants is undefined. Fixed: setup(constants) takes a Dictionary; file path left to the data-loading ADR.
- [RECOMMENDED] Rule 12: aliasing of get_state/set_state, the missing ok key on success and the order of paid are unspecified. Fixed, with new AC-46.
- [RECOMMENDED] Edge Cases (can never spawn): a fish-table weight of 0 is already refused by Fish & Pool Data. Fixed: reworded to pool-level weights.
- [RECOMMENDED] AC-29: the clause "371 gives one" is ambiguous. Fixed.
- [RECOMMENDED] Edge Cases (loading): species:ghost in paid is unspecified. Fixed: dropped; AC-32 extended.
- [RECOMMENDED] Dependencies: amendments F1-F4 and F6-F8 are unapplied, so the Duel, Inventory and Fish & Pool Data still say Not designed. Open, scheduled.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at standard).
- [ADVISORY] Dependency graph: Save & Load and Shop & Fishdex Screens GDDs do not exist yet.
Receipt note: the GDD hash is deliberately not stamped. The GDD was revised after this review, so the next /design-review must see it as new and run a full re-review; stamping it would let that run skip as unchanged and reuse this NEEDS REVISION verdict.
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/catch-roller.md 4c5df6aaae642130c2a234f70a826579e9556cae
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/systems-index.md fb13f3ef19057d2f79dfd2b1bd7bca564136aec7
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-17 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean mode)
Blocking items: 0 | Recommended: 10
Summary: Third review of the revised GDD. Both earlier blockers (the STARTER-R fixture and the whole-float reward refused by the Inventory) are fixed. Registry values, species data, COIN_MAX boundary arithmetic and the hand-traced ACs (04, 10, 11, 12, 19, 24, 32) agree with the rules. What remains is specification polish and the scheduled neighbouring-GDD amendments.
Prior verdict resolved: Yes
Findings:
- [RECOMMENDED] Rule 12 / Edge Cases 176, 179: set_state refuses a count above the tunable FISHDEX_COUNT_MAX as invalid_state; lowering the cap would make old saves "damaged". Clamp on load or state that refusal is intended.
- [RECOMMENDED] Rule 15 / AC-18 / AC-27: setup() result is undefined when Fish & Pool Data is not Ready, for a second setup(), and for calls before setup().
- [RECOMMENDED] AC-35: "a rare 75-coin species" with the real Inventory, but the real data has no rare species; name the fixture source.
- [RECOMMENDED] AC-29: "bound 441" cannot be built from the shipped rewards (all multiples of 5); name the constants that produce it.
- [RECOMMENDED] AC-38: "at its specified size" refers to a size not specified here; make it measurable once the card UX spec exists.
- [RECOMMENDED] Rule 10 / Interactions: coins_granted above 0 with every flag false (an older pending milestone paid by a record) has no card line; decide and keep it out of AC-38's "no tag" case.
- [RECOMMENDED] Rule 10 / Edge Case 152: round(FISHDEX_LENGTH_CM_MAX x 10) has no rounding mode; use len10(MAX) from F2.
- [RECOMMENDED] Dependencies: amendments F1-F4 and F6-F8 are still unapplied; apply them before the Core layer review.
- [RECOMMENDED] AC-02 / AC-13: the static-scan checks are brittle; carry as code review items or name the scan rule.
- [RECOMMENDED] Rule 12: StringName species keys and integer best_length_cm in set_state are unspecified.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at standard).
- [ADVISORY] Dependency graph: Save & Load and Shop & Fishdex Screens GDDs do not exist yet.
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/catch-roller.md 4c5df6aaae642130c2a234f70a826579e9556cae
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/systems-index.md d6ca8f40432728e0a9983ef121d05af965b426d5
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
