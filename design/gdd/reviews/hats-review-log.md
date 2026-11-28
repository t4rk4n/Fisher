# Review Log: Hats

## Review — 2026-11-19 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean mode); the reading was done by a fresh-context agent because the GDD was authored in the same session, and every blocking claim was re-checked against the files before it was reported
Blocking items: 4 | Recommended: 14
Summary: The design is coherent and its arithmetic reproduces (bite shares, quality chances, spawn shares, the 5.574 ceiling, prices, the 5,310 gear total), and every value matches the registry. Four text and criteria contradictions blocked approval: a warning-order rule against AC-46, AC-44 against V9, a false V6 cascade guarantee, and a wrong factor in H4. All four were fixed in the same session, with four design choices made by the user (boost cap as a moon-pool rule, lead check across flavours only, 24-character blurbs, Overworld glue calls set_hat).
Prior verdict resolved: First review
Findings:
- [BLOCKING] Core Rules 10 / AC-46: `h5_cap_headroom` is ordered rarity, quality, boost, but AC-46 expected file order (angler_cap, clover_hat, moon_cap). Fixed: grouping stated, AC-46 corrected.
- [BLOCKING] Acceptance Criteria AC-44 / V9: `clover_cap` was said to name `clover_x`, but the first dominating hat in file order is `clover_hat`; MOON_TWIN and three-clover warning sets were incomplete. Fixed: full warning lists.
- [BLOCKING] Core Rules 10 (V6): "a group that failed V2 or V3 counts as non-neutral" gave a second failure for any fault in a neutral field. Fixed: V6 is not run for a row with a V2 or V3 failure; AC-33 extended.
- [BLOCKING] Formulas H4: "every other type's share is multiplied by W_o / (B x W_t + W_o)" was the others' combined share; the factor is (W_t + W_o) / (B x W_t + W_o) = 0.5448 (AC-23 was right). Fixed.
- [RECOMMENDED] Formulas / V3: HAT_BOOST_MAX 5.0 is sized for the moon pool only (a boost of 5.0 on silver_shoal gives 93% by day). Fixed: stated as a moon-pool rule, Open Question 12.
- [RECOMMENDED] Formulas H5: a second hat tier of one flavour could not pass both the lead and headroom checks. Fixed: the check is the best hat's strength per flavour.
- [RECOMMENDED] Core Rules 10 / Cross-References: seven versus eight constants; the registry note was stale. Fixed.
- [RECOMMENDED] Core Rules 10: load contract gaps (missing constants, not_ready and already_loaded shapes, 0-based positions, id regex, white space, subject, helper signatures, copying rows). Fixed.
- [RECOMMENDED] Dependencies: Fishing Duel, Pool Interaction & Entry and Lure Picker name Hats but were absent from its tables; Lures LURE_QUALITY_MAX safe range reaches the cap; HAT_PRICE_MAX versus COIN_MAX (safe range from 9,999); buy_hat lacked not_ready first; yellow_hat ownership. Fixed: rows and amendments H10, H11, H1 extended.
- [RECOMMENDED] Formulas H7: the claim that Gear Open Question 9 uses 1,770 was wrong (only Fishdex F1 does). Fixed.
- [RECOMMENDED] Core Rules 6 / AC-57: nobody owned calling set_hat. Fixed: Overworld glue on the hats announcement (amendment H6).
- [RECOMMENDED] Edge Cases: "largest total 0.57 with a 0.50 lure" is wrong for shipped lures (0.32). Fixed; AC-21 and AC-52 name a fixture lure.
- [RECOMMENDED] Formulas H6 / AC-28: moon_cap income figures were inconsistent and unsourced. Fixed: by phase 0.62 / 3.74 / 12.95 coins per minute, mean 5.77, night up to +28% of post-gear income in the idealised mix; the simulation of Open Question 3 must confirm it.
- [RECOMMENDED] Formulas / Roster: a 36-character blurb is 216 px at 6 px per glyph on a 180 px view. Fixed: HAT_BLURB_MAX 24 and shorter blurbs; amendment H10 notes Lures' BLURB_MAX 36.
- [RECOMMENDED] Game Feel: "never punishes" contradicted rule 3. Fixed.
- [RECOMMENDED] AC-62: luck and spawn blurbs both named the moon pool. Fixed: three-option answer list and a blurb that no longer does.
- [RECOMMENDED] Acceptance Criteria: untestable statements (hat looks, "quick and quiet", simulation seeds, EPS scope, AC-51). Fixed with AC-63, AC-64 and wording.
- [RECOMMENDED] Open Questions 13: index Priority Vertical Slice versus the Inventory (MVP) hard dependency; a table with only yellow_hat loads (AC-30). Open, for the producer.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at standard); the Constants table covers part of Tuning Knobs.
- [ADVISORY] Dependency graph: Shop, Inventory & Equipment Screen and Save & Load GDDs do not exist yet.
Receipt note: the hash of design/gdd/hats.md is deliberately not stamped. The GDD was revised after this review, so the next /design-review must see it as new and run a full re-review; stamping it would let that run skip as unchanged and reuse this NEEDS REVISION verdict.
Reviewed-Content-Hash: design/registry/entities.yaml a4419f9552e14561a746f873941d5ffb66245534
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/catch-roller.md 4c5df6aaae642130c2a234f70a826579e9556cae
Reviewed-Content-Hash: design/gdd/pool-spawner.md 222602d7d023785345ba3defd8afb1ce8e4e122b
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07dfdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/gdd-cross-review-2026-11-17.md db22b5691ba57f4b8eada6f15bbf0e11b376014c
Reviewed-Content-Hash: design/gdd/systems-index.md 470c8b2edbd609dccba542a1638d8b738c88fbdd
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-19 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: M
Specialists: none (lean mode)
Blocking items: 0 | Recommended: 6
Summary: Re-review of the revised GDD. All four blocking items of the first review are confirmed fixed (AC-46 warning order, AC-44 / V9 warning lists, the V6 cascade rule, the H4 factor 0.5448). Every restated value matches the registry, and the arithmetic of H2 to H6, the gear totals (5,310; 7,110 with hats) and the Spawner mix (108 / 150.5 at night) reproduces from the owning GDDs. The remaining items are wording and testability gaps, not design faults; the open risk is design value (angler_cap is about +1.7% of income and the effects are invisible per cast), tracked in Open Questions 6 and 7 and AC-62.
Prior verdict resolved: Yes
Findings:
- [RECOMMENDED] Core Rules 10 (V1) / AC-31: the failure shape for a duplicate name (row_id, field, detail) is not defined; AC-31 says only "one failure naming both rows".
- [RECOMMENDED] AC-44: the all-four-types fixture is not named; an added row priced at or below 1,200 also dominates moon_cap and fires h5_dominated, so "one v10_boost_scope" would not hold.
- [RECOMMENDED] Core Rules 10 (V7) / AC-41: HAT_PRICE_MAX and HAT_BLURB_MAX are not required to be whole numbers.
- [RECOMMENDED] Core Rules 3 and 10 / AC-09: load must keep only the seven row fields for hat(id) to return exactly seven keys; the rule says only "ignored".
- [RECOMMENDED] Header: Last Updated and Last Verified (2026-11-17) are stale after the 2026-11-19 revision.
- [RECOMMENDED] Core Rules 10: in_range, boost_in_range, ceiling_ok and is_dominated are named only in the AC vocabulary, so AC-03's list of public methods cannot be checked against one list.
- [ADVISORY] Player Fantasy and Tuning Knobs sections are absent (advisory at standard); the Constants table covers part of Tuning Knobs.
- [ADVISORY] Dependency graph: Shop, Inventory & Equipment Screen and Save & Load GDDs do not exist yet; amendments H1 to H4 and H6 to H11 are not applied in the neighbouring GDDs.
- [ADVISORY] Open Question 13 (Vertical Slice priority against the MVP Inventory's hard dependency) is open for the producer.
Receipt note: the earlier entry stamped design/gdd/gear-stat-engine.md with a 41-character hash (an extra character), so the freshness check reported it CHANGED; the stamp below is the correct hash of the unchanged file. The index stamp is taken after this review set Hats to Approved.
Reviewed-Content-Hash: design/gdd/hats.md 0a2868b76f10a3f18d33e7d913d50df12149ae42
Reviewed-Content-Hash: design/registry/entities.yaml a4419f9552e14561a746f873941d5ffb66245534
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/catch-roller.md 4c5df6aaae642130c2a234f70a826579e9556cae
Reviewed-Content-Hash: design/gdd/pool-spawner.md 222602d7d023785345ba3defd8afb1ce8e4e122b
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/gdd-cross-review-2026-11-17.md db22b5691ba57f4b8eada6f15bbf0e11b376014c
Reviewed-Content-Hash: design/gdd/systems-index.md 244fde0f92dc9fd2161ff7d36234181c56999900
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
