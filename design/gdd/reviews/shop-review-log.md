# Shop — Review Log

## Review — 2026-11-19 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis)
Blocking items: 2 | Recommended: 7
Summary: The design is thorough and its arithmetic checks out (S1 to S5 and the worked ACs were re-derived), and its Inventory check orders match. One internal defect (Rule 8 and Formula S6 disagreed on "superseded") and one cross-document gap (the Inventory had no `buy_hat`, and Hats AC-49 contradicted the auto-equip rule) blocked approval. Both blockers and six of the seven recommended items were fixed in the same session; a re-review in a fresh session decides approval.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Dependencies: neighbouring GDDs not amended, so dependencies were not bidirectional (Inventory had no `buy_hat`; Hats AC-49 and H8 contradicted Rule 8 and the Shop's listing); SA1 and SA5 applied in this session, SA2, SA3, SA4, SA6 to SA10 and SA12 deferred to the Core-layer review (Open Question 11)
- [BLOCKING] Core Rules 8 / Formulas S6: auto-equip compared against the worn tier while `superseded` compared against the best tier owned; both now use the best tier owned, with a mixed-state AC (MIXED-WORN in AC-14)
- [RECOMMENDED] Formulas S3: the 5.5-tile door contract guarantees the prompt at the tile centre only; advisory `door_pool_margin` at 6.5 tiles added
- [RECOMMENDED] Formulas Constants: `SALE_ROUND_EPS` lower bound 1e-12 is safe only while the largest unit price is under about 1,000; note rewritten with the price scaling; range and registry text not changed
- [RECOMMENDED] Acceptance Criteria: AC-02 and AC-22 ended in "a review item confirms"; rewritten as static tests
- [RECOMMENDED] Acceptance Criteria: Game Feel claims had no AC; AC-50 added
- [RECOMMENDED] Acceptance Criteria: AC-34 boundary rows left the release value ambiguous; explicit pairs added
- [RECOMMENDED] Formulas design-time numbers: the 2.3-hour and 3-hour pacing figures were not reproducible from the stated income; marked as hand-computed and income-dependent
- [RECOMMENDED] Edge Cases: written without `systems-designer`; no further contradictions found beyond the Rule 8 / S6 mismatch (not changed)
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`; the Constants table carries the ranges)

Note: no hash receipt is stamped on this entry. Shop, Inventory and Hats were all edited after the review, so a stamp of the current files would make the next run treat the revised document as already reviewed. The next `/design-review design/gdd/shop.md` therefore runs in full.

## Review — 2026-11-19 (second pass) — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis)
Blocking items: 1 | Recommended: 4
Summary: Both blockers of the first review hold as fixed (Rule 8 and S6 agree; the Inventory has `buy_hat`). The sums, boundary tests and worked ACs re-derive correctly and no registry value conflicts. One blocker remained: three lines in Hats and Inventory that SA1 and SA5 reported as applied still said the opposite of Shop rules 3 and 4. It and two of the four recommended items were fixed in the same session; a re-review in a fresh session decides approval.
Prior verdict resolved: Yes (both prior blockers)
Findings:
- [BLOCKING] Dependencies: Hats lines 130 and 320 said the Shop does not list owned hats (Shop rule 3 and Hats H8 and AC-58 say it does), and Inventory line 212 said sales in pieces and in a batch can pay differently (Shop rule 4, AC-26 and the Inventory's own example say they cannot); all three corrected
- [RECOMMENDED] Core Rule 13 / AC-12, AC-14, AC-17: "equipped none" had no fixed representation; `equipped` is now `null`, an empty slot is `""`, `blocked` is always one of four words (fixed)
- [RECOMMENDED] Formulas S1: `SALE_ROUND_EPS` scale relation to the largest price was documented but not checked; warning `s1_eps_scale` and AC-38a added (fixed)
- [RECOMMENDED] Dependencies: SA2, SA3, SA4, SA6 to SA10 and SA12 still deferred to the Core-layer review (Open Question 11); SA6 and SA10 gate the door and keep AC-46 and AC-47 skipped (not changed)
- [RECOMMENDED] Edge Cases: written without `systems-designer`; a specialist pass at `full` is owed (not changed)
- [ADVISORY] Formulas S3: `door_pool_margin` at 6.5 tiles is conservative; a fresh pool acquisition pre-empts the door only within 6.0 tiles
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)

Note: no hash receipt is stamped on this entry. Shop, Hats and Inventory were all edited after the review, so a stamp of the current files would make the next run treat the revised documents as already reviewed. The next `/design-review design/gdd/shop.md` therefore runs in full.

(The Shop's Status line also cites a third pass, with one blocking item about the door inputs, that has no entry in this log; it was not recorded.)

## Review — 2026-11-19 (fresh session) — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis)
Blocking items: 0 | Recommended: 7
Summary: A full re-read of the Shop found it internally consistent. The 12 unit prices, S2 to S5, the worked ACs, the price sums and the design-time arithmetic all re-derive correctly, and no value conflicts with the registry. The remaining issues are cross-document tidying and wording: Player Character does not mention the Shop, SA7 is stale against Scene Flow's codes, and the door cannot be built until SA6, SA8, SA9 and SA10 land. Edge Cases and Acceptance Criteria still have no specialist review (owed at `full`).
Prior verdict resolved: Yes (the blockers of passes 1 and 2)
Findings:
- [RECOMMENDED] Dependencies: Player Character & Movement does not mention the Shop (it reads the feet point) and the Shop lists "no amendment"; add SA14
- [RECOMMENDED] Dependencies SA7 / Core Rule 10: Scene Flow's `open_modal` already returns `wrong_state` in Boot and error states (its AC-42) and its busy-slot code is `slot_occupied`, not `modal_open`; reword SA7 and add `slot_occupied` to Rule 10
- [RECOMMENDED] Core Rules 5 and 13 / Edge Cases: order of `unknown_id` against `invalid_qty` for `sell` is not stated (the Shop must price first); `door_update` and `door_press` are undefined in the Unloaded and Invalid states
- [RECOMMENDED] Formulas S3 load rules: say that `shop_door_band` is skipped when either door constant is missing or non-finite and runs whenever both are finite (AC-33, AC-34 and AC-35 rely on it)
- [RECOMMENDED] Acceptance Criteria AC-35: the fixture also triggers the `s1_eps_scale` warning; list it in the expected result
- [RECOMMENDED] Dependencies / door: SA6, SA8, SA9 and SA10 must land before the door story can close (no HUD card, `interact` does not reach `door_press()`, the pool contract is unenforced); AC-46 and AC-47 stay skipped until then (Open Question 11)
- [RECOMMENDED] Review log: the pass cited as the third in the Status line has no entry (noted above)
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
- [ADVISORY] Lures rule 4 ("profit lure") and Gear Open Question 9 ("35 coins per cast") still contradict this GDD's numbers (Open Questions 1 and 2)
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/registry/entities.yaml 2d682dee3a0bf786a7bec06d6f934d64d3e36710
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/island-world-collision.md 88351bd9398b82284cb496a2889c3814ed332e9f
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
