# Review Log: Inventory & Equipment Screen

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 1 | Recommended: 6
Summary: The document is complete (6/6 required sections) and its arithmetic reproduces: F2 examples A to E were recomputed from Gear's piece table and formulas, and F3 at W 300, 390 and 1200, the V1 maximum 173, the AC-50 scroll ranges and the AC-12/36/37 offsets all hold; no registry value is contradicted. One blocking item: F3 V3 (footer clears the action button) fails at 107 of 901 widths (worst -3 px at W 480) when the button rectangle is derived from Input F6's defaults, and AC-68 tests only W 300 and 1200.
Prior verdict resolved: First review
Findings:
- [BLOCKING] F3 V3 / AC-68 / AC-50: `strip_top <= floor(btn_top)` fails at W 432-433, 435-437, 440-441, 445 and 455-553 (107 of 901 widths; worst -3 px at W 480, with BTN_FRAC 0.19, margin 16, hit pad 8); the claimed "minimum published with Input F6" does not exist; no criterion sweeps V3.
- [RECOMMENDED] F3: the top inset is undefined and `fixed` omits it; the 5-row Hat list at W 390 has zero spare, and with a 4 px top inset it scrolls up to W 392 (AC-36 flips).
- [RECOMMENDED] F1 variables: "a single swap changes a stat by at most 120" is wrong (Reel speed basic to pro is 210); Power ceiling 5.41 and d up to 541 should be 5.40 and 540.
- [RECOMMENDED] Core Rule 7 / IE9: the Shop screen defines only field-named `tr()` keys and the slot's three stats; the English labels and the signed change originate in this GDD, not the Shop's.
- [RECOMMENDED] F3 V2: the 4-glyph slot tile word is not a named constant and not checked; add `INVUI_TILE_WORD_MAX`.
- [RECOMMENDED] Core Rules 8 and 9: `interact` on a highlighted row scrolled out of view does nothing, so on touch the visible action button is silently inert while Equip still works.
- [RECOMMENDED] Dependencies and amendments: Inventory is "In Design" / Needs Revision, not "Designed"; IE10 is already applied; Input rule 9 already accepts `signal: back`; Scene Flow's row still says `open_modal` (IE3).
Reviewed-Content-Hash: design/gdd/inventory-equipment-screen.md 7cf570677182a1fbfad2148822aa4a1e89131cb9
Reviewed-Content-Hash: design/registry/entities.yaml ee5891d8b5166528eee9f2705c8f030dcdd489d8
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 1 | Recommended: 7
Summary: The prior blocking item (F3 V3 against the hit rectangle) is fixed: F3 was re-run over all 901 widths and V1, V3 and V5 hold at every W (minimum spare 0 px at W 480), and the F2 examples A to E, the Power-by-level rows and the F1 float trap (36 of 541) all reproduce from Gear's table. One new blocking item: the hat file order in Core Rule 6, HATS4 and AC-15 (`yellow_hat`, `moon_cap`, `clover_hat`, `angler_cap`) contradicts the Hats GDD's shipped roster and the registry (`yellow_hat`, `angler_cap`, `clover_hat`, `moon_cap`), which also breaks AC-12's index-4 and offset-54 case. All findings were revised in the same session, and the GDD needs a re-review.
Prior verdict resolved: Yes (the V3 blocking item and the six recommended items)
Findings:
- [BLOCKING] Core Rule 6 / HATS4 / AC-15 / AC-12: hat file order contradicts Hats § shipped roster and the registry; `angler_cap` is list index 2 (offset 0), `moon_cap` is index 4 (offset 54)
- [RECOMMENDED] Core Rule 8 / Open Question 3: keyboard slot switching is `r + 1` to `r + 5` steps (up to 9 in the Hat list), not "up to five", and a selection returns the highlight to the list
- [RECOMMENDED] F3 / AC-36: the W 390 5-row Hat list fits with 0 spare (and V3 has 0 spare at W 480) on unsourced font metrics; assert `n × R ≤ H` instead of a literal pin
- [RECOMMENDED] Game Feel / Acceptance Criteria: the tap and keypress counts have no AC (added AC-69)
- [RECOMMENDED] AC-01: bundles about eight assertions (split into AC-01, AC-01a, AC-01b)
- [RECOMMENDED] Core Rule 4 / F3 V3: the "clear of the action button's rectangle" wording contradicts the 3 px hit-pad overlap
- [RECOMMENDED] Core Rule 8: the highlight after a `pick` on Equip or a scroll control is unspecified
- [RECOMMENDED] Registry: this GDD missing from `lure_stack_max.referenced_by`
- [NICE] F1 variables: `d` range 0 to 540 omits reel speed up to 6.0 (600)
Reviewed-Content-Hash: design/gdd/inventory-equipment-screen.md 3a6e083faf52caf5c17cfec2d9d1432b33c1e185
Reviewed-Content-Hash: design/registry/entities.yaml ee5891d8b5166528eee9f2705c8f030dcdd489d8
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/save-load.md 3295ec252756d86c40078d1be48403473055ccf1
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 1 | Recommended: 4
Summary: The arithmetic reproduces: the F3 sweep over all 901 widths (V1 maximum 173, V3 holds at every W with 0 spare at W 480, V5 minimum spare 4.2, the hit-rectangle mutant fails at 107 widths), the F1 float trap (36 of 541), F2 rows A to E and the AC-12, AC-36, AC-37 and AC-51 numbers; no registry value is contradicted and the hat order is fixed. One blocking item: AC-35 (neighbouring rectangles a gap apart) and AC-66 (rows 34 and 20 tall, the full pitch) cannot both pass, because the text never says whether a row's registered rectangle is `R` or `R - gap` tall. All findings were revised in the same session; the GDD needs a re-review.
Prior verdict resolved: Yes (the hat file order blocking item and the second review's recommended items)
Findings:
- [BLOCKING] Core Rule 6 / F3 / AC-35 / AC-66: row rectangle height undefined; now `R - gap` tall on a pitch of `R` (29, 24, 23, 18, 18)
- [RECOMMENDED] Summary / Overview / fixtures: "only this screen sets the default lure" contradicts Inventory rule 7 (a purchase fills an empty slot); `INV-START` had no Worms against Inventory rule 4 and `starter_worms` 2; added `INV-NOLURES` and AC-70
- [RECOMMENDED] Core Rules 8 and 9 / AC-29: the highlight after a keyboard equip (on Equip) contradicted "stays on its row"; now it does not move
- [RECOMMENDED] Dependencies: statuses stale against the systems index (Gear, Lures, Angler XP, Fish & Pool Data are Needs Revision; HUD and Save & Load are In Review)
- [RECOMMENDED] Dependencies / Cross-References: Lure Picker & Catch Result not listed (it reads `default_lure()`, which this screen's equips change)
- [NICE] AC-69 sits after AC-37; the Power-line width mixes glyphs and px; no check covers the header width
Note: the GDD's own content hash is not stamped on purpose. The findings above were revised in this same session, so the file no longer matches what was reviewed, and a stamp of the revised file would make the next freshness check treat the document as already reviewed.
Reviewed-Content-Hash: design/registry/entities.yaml 3ccc1a279c15a9da189c64558c55c1910e9e56f9
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/save-load.md 3295ec252756d86c40078d1be48403473055ccf1
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93

## Review — 2026-11-28 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 0 | Recommended: 5
Summary: The fourth lean review found no blocking item. The third review's blocking item (row rectangle height) is resolved: rows are `R − gap` tall on a pitch of `R`, and AC-35 and AC-66 agree. The F3 sweep over all 901 widths was recomputed with an independent script and reproduces every pinned number (V1 maximum 173, `H − 2R` at least 48, at least 3 rows visible, V3 against the drawn button holds at every width with 0 spare at worst, the hit-rectangle mutant fails at 107 widths, V5 minimum spare 4.2, scroll controls for 4 rows on W 300 to 332 and for 5 rows on W 300 to 375). No registry value is contradicted (`coin_max`, `lure_stack_max`, `starter_worms`, the hat order, `touch_min`, the view size). The recommended items are clarifications, none changes a rule.
Prior verdict resolved: Yes (the row rectangle height blocking item and the third review's four recommended items)
Findings:
- [RECOMMENDED] Core Rule 9 / Edge Cases / AC-31 / States: a post-refusal re-read that answers `not_ready` is undefined (the Not ready state is entered only on opening)
- [RECOMMENDED] F3 `fixed`: the `4 × gap` term does not name its four gaps
- [RECOMMENDED] Visual/Audio: the island dim is never visible, because the opaque panel fills the whole 180 × 320 view
- [RECOMMENDED] Game Feel: says its criteria are in Acceptance Criteria, but only AC-69 covers it; "a player can say what a piece does" is Open Question 1 (playtest)
- [RECOMMENDED] Acceptance Criteria: the ten Provisional criteria (AC-04 to AC-06, AC-20, AC-21, AC-34, AC-50, AC-51, AC-53, AC-68) wait on amendments IE1 to IE9, which are not applied
- [NICE] F3 V2 Power-line width mixes glyphs and px; no check covers the header width; AC-39 wraps the Not ready line at the strip's capacity though that state has no strip
Reviewed-Content-Hash: design/gdd/inventory-equipment-screen.md 8d15138185badb81ba1565375598269cd7f3561b
Reviewed-Content-Hash: design/registry/entities.yaml 3ccc1a279c15a9da189c64558c55c1910e9e56f9
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/save-load.md 3295ec252756d86c40078d1be48403473055ccf1
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
