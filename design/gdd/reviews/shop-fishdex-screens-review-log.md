# Shop & Fishdex Screens — Review Log

## Review — 2026-11-27 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 3 | Recommended: 8
Summary: The rules, formulas and fixtures re-derive correctly against the registry, `shop.md` and `fishdex.md`, and no registry value conflicts. The blockers were two spec contradictions and one data-contract error, all fixed in the same session after the review; the revised GDD is deliberately not stamped below, so the next review reads it as new and runs in full.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Detailed Design / UI Requirements / AC-37: hat effect words keyed on a `flavour` field that Hats does not have (it has `rarity_shift`, `quality_bonus`, `pool_boosts`); fixed, words now derive from the non-neutral groups
- [BLOCKING] Edge Cases vs AC-02: Fishdex opening order contradicted (`get_summary()` first vs `settle()` before its reads); fixed, `settle()` first, then `get_summary()`, stopping at the first `not_ready`
- [BLOCKING] Core Rule 9 vs AC-12/13/14: "Bought {name}" in the rules against "Bought Bamboo Pole." in the ACs; fixed, every purchase line ends with a full stop
- [RECOMMENDED] Core Rule 9 / Core Rule 12: at W 300 the action button's hit area (x 127 to 175, y 267 to 315) leaves about 19 glyphs beside it; "Sell everything 999,999" is 23 glyphs, and Put back beside a 24-glyph line needs 178 to 205 px of 180
- [RECOMMENDED] Game Feel / AC-44: "a small purchase is one tap" is 2 taps on touch, because only the highlighted row is expanded and shows Buy
- [RECOMMENDED] Visual/Audio Requirements: fish glyph and item icon ownership is circular (Fishdex, Shop and this GDD each name another owner); no system defines them
- [RECOMMENDED] AC-43, AC-45: not independently testable ("can still be told apart", "a playtest note records the stepper's feel"); measurable rewrites suggested
- [RECOMMENDED] Core Rules 12 / Edge Cases: tab-switch behaviour (highlight, scroll, expanded row), the empty-Sell-tab highlight, the confirm's "tap outside" rectangle and a change of W while open are unspecified
- [RECOMMENDED] Dependencies / Constants: `lures()` is not a Lures lookup (`get_lure`, `get_effects`, `get_price`, `all_lures`); `shopui_constant` has no loader in Scene Flow's boot table and SS3 does not list one
- [RECOMMENDED] Formulas F1 / Open Question 2: F1 holds a display copy of the Shop's stop rule guarded by a blocking pin test; resolve SS1 and prefer `preview_sell_everything()`
- [RECOMMENDED] Dependencies: the heading "Amendments (none applied)" is stale, since systems-index row 24 already carries SS6
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`; the `SHOPUI_*` constants table carries safe ranges)
- [ADVISORY] F1 uses `room_stop` without defining it; no reduced-motion or text-scale statement beyond the coin flash
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 3 | Recommended: 13
Summary: The first review's three blockers are fixed and the rules, formulas, fixtures and registry values re-derive correctly (no registry conflicts). Three new blockers were found and fixed in the same session after the review; the revised GDD is deliberately not stamped below, so the next review reads it as new and runs in full. All eight recommended items of the first review remain open.
Prior verdict resolved: Yes (the three blockers of 2026-11-27); the eight recommended items are still open
Findings:
- [BLOCKING] Detailed Design Rule 7 / F2 / AC-11, AC-23, AC-24: hold-to-repeat needs a held-state read that Input does not have (`pick` and `interact` are one-frame presses); fixed, added to SS4 and the hold criteria marked provisional (SS4)
- [BLOCKING] AC-21 vs F1: "coins 999,999 (0, none)" contradicts F1 (a non-empty cooler at COIN_MAX refuses its first stack, so `blocked_at` is that stack) and names no fixture; fixed, COIN-FULL fixture with (0, minnow/normal), pinned by AC-22
- [BLOCKING] UI Requirements / AC-37: "where it works" had a data path only for `pool_boosts` hats; fixed, derived for all three groups (`rarity_shift` from pools with more than one rarity tier, `quality_bonus` "Every pool"), with no hat id in code
- [RECOMMENDED] Core Rules 9 and 12 / AC-27, AC-42: the 24-glyph (144 px) result line cannot sit beside the action button at W 300 (about 20 glyphs left of x 127); say the footer stacks above y 267 or lower the minimum
- [RECOMMENDED] Game Feel / AC-44: "a small purchase is one tap" is two taps on touch (select the row, then Buy)
- [RECOMMENDED] Visual/Audio: ownership of fish glyphs and item icons is circular across Shop, Fishdex and this GDD; the Buy row has no icon
- [RECOMMENDED] AC-43, AC-45: not independently testable; measurable rewrites needed
- [RECOMMENDED] Core Rules 2, 8, 12 / Edge Cases: tab-switch highlight, scroll and expanded row, the empty-Sell-tab highlight, which controls are live while Confirming, the "tap outside" rectangle (conflicts with AC-03's Close during a confirm) and a change of W are unspecified
- [RECOMMENDED] Core Rule 6 / Interactions / Constants: `lures()` is not a Lures lookup (`get_lure`, `get_effects`, `get_price`, `all_lures`); `shopui_constant` has no loader in Scene Flow's boot table and SS3 does not list one
- [RECOMMENDED] F1 / Open Question 2: F1 holds a display copy of the Shop's stop rule; resolve SS1 and prefer `preview_sell_everything()`
- [RECOMMENDED] Dependencies: the heading "Amendments (none applied)" is stale, since SS6 is applied
- [RECOMMENDED] Core Rule 6: the expanded lure "effect" and gear "stats" are not defined (Lures has numbers only; which fields, words or numbers)
- [RECOMMENDED] Core Rule 6: the `Owned` word is ambiguous against the Shop's lure `owned` flag; define it as `blocked == owned` so a lure with a count reads `Have N`
- [RECOMMENDED] Core Rule 3 / AC-04: `sell_everything` makes one announcement per stack, so one frame can make several redraws; state whether redraws coalesce
- [RECOMMENDED] AC-24: "`_RATE_MAX` below `_RATE` fails" is unreachable, since the safe ranges (4 to 12, 12 to 30) never allow it
- [RECOMMENDED] AC-35 / Edge Cases: F during the Shop is ignored by Input's `modal_kind` filter, not refused by Scene Flow with `slot_occupied`
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
- [ADVISORY] F1 uses `room_stop` without defining it; "Moonlit pool pools appear more often" doubles the word; `Last Verified` predates the revision; no reduced-motion or text-scale statement
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 2 | Recommended: 11
Summary: The second review's three blockers are fixed and every number re-derives against the registry and sibling GDDs (no registry conflicts); none of its 14 recommended items had been addressed. Two blockers were found and fixed in the same session after the review (AC-35's F key and the W 300 footer geometry); the revised GDD is deliberately not stamped below, so the next review reads it as new and runs in full.
Prior verdict resolved: Yes (the three blockers of the second 2026-11-28 review); the recommended items are still open
Findings:
- [BLOCKING] AC-35 / Edge Cases: "F while the Shop is open is refused (`slot_occupied`)" is wrong, since Input's `modal_kind` filter ignores F and Scene Flow gets no request; fixed
- [BLOCKING] Core Rules 9 and 12 / AC-27, AC-41, AC-42: Put back beside a 24-glyph line needs about 178 of 180 px at W 300 and the footer must clear the action button (y 267); fixed, Put back on its own row and the footer stacked above the action button
- [RECOMMENDED] Core Rules 2, 8, 12 / Edge Cases: tab-switch highlight, scroll and expanded row, the empty-Sell-tab highlight, live controls while Confirming, the "tap outside" rectangle (conflicts with AC-03's Close) and a change of W are unspecified
- [RECOMMENDED] Game Feel / AC-44: "a small purchase is one tap" is two taps on touch (select the row, then Buy)
- [RECOMMENDED] Visual/Audio: ownership of fish glyphs and item icons is circular across Shop, Fishdex and this GDD; the Buy row has no icon
- [RECOMMENDED] AC-43, AC-45: not independently testable; measurable rewrites needed
- [RECOMMENDED] Core Rule 6 / Interactions / Constants: `lures()` is not a Lures lookup (`get_lure`, `get_effects`, `get_price`, `all_lures`); `shopui_constant` has no loader in Scene Flow's boot table
- [RECOMMENDED] F1 / Open Question 2: F1 holds a display copy of the Shop's stop rule and `room_stop` is undefined; resolve SS1, prefer `preview_sell_everything()`
- [RECOMMENDED] Dependencies: the heading "Amendments (none applied)" is stale, since SS6 is applied
- [RECOMMENDED] Core Rule 6: the expanded lure "effect" and gear "stats" are not defined
- [RECOMMENDED] Core Rule 6: `Owned` is ambiguous against the Shop's lure `owned` flag; define it as `blocked == owned`
- [RECOMMENDED] Core Rule 3 / AC-04: state whether the per-stack announcements of `sell_everything` coalesce into one redraw
- [RECOMMENDED] AC-24: "`_RATE_MAX` below `_RATE` fails" is unreachable within the safe ranges
- [RECOMMENDED] UI Requirements / AC-37: the hat "where it works" line has no rule for its region and hour words (nothing yields "Moonlit pool: dusk, dawn and night" from the pool table's weights)
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
- [ADVISORY] "Moonlit pool pools appear more often" doubles the word; `Last Verified` predates the revisions; no text-scale statement
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 2 | Recommended: 14
Summary: The third review's two blockers are fixed and every number re-derives against the registry and sibling GDDs (no registry conflicts). Two spec holes were found and fixed in the same session (the live controls while a confirm is open, and the hat "where it works" derivation, now pool names only); 12 of the 14 recommended items were fixed in the GDD and the rest listed as amendments (SS1, SS3, SS7) or Open Questions. The revised GDD is deliberately not stamped below, so the next review reads it as new and runs in full.
Prior verdict resolved: Yes (the two blockers of the third 2026-11-28 review); the 11 recommended items of that review were still open at the start and are now fixed or listed
Findings:
- [BLOCKING] Core Rule 8 / AC-03 / AC-12: a tap on Close while a confirm is open was both "a tap outside" (cancel) and Close (close the screen), and the live controls in Confirming were unspecified; fixed, only Close, Buy and Cancel are registered
- [BLOCKING] UI Requirements / AC-37: the hat "where it works" line for `pool_boosts` had no rule for region and hour words ("dusk, dawn and night" cannot be derived from `moonlit_pool`'s weights); fixed, pool names only, rule deferred to Open Question 10
- [RECOMMENDED] Core Rules 4, 12 / Edge Cases: tab-switch highlight, scroll, expanded row, empty Sell tab and a change of W were unspecified; fixed, Core Rule 4 and AC-46
- [RECOMMENDED] Game Feel / AC-44: "a small purchase is one tap" is two taps on touch; fixed, reworded
- [RECOMMENDED] Visual/Audio: glyph and icon ownership circular across Shop, Fishdex and this GDD; fixed, these screens own the placeholder slots
- [RECOMMENDED] AC-43, AC-45: not independently testable; fixed, pixel-measurable and the playtest moved to Open Question 8
- [RECOMMENDED] Core Rule 6 / Interactions: `lures()` is not a Lures lookup; fixed here to `get_lure` and `get_effects`; the Shop's own `lures()` is listed in SS1; `shopui_constant` has no boot-table loader (SS3)
- [RECOMMENDED] F1 / Open Question 2: display copy of the Shop's stop rule; `room_stop` now defined, SS1 still open
- [RECOMMENDED] Dependencies: stale "Amendments (none applied)" heading; fixed
- [RECOMMENDED] Core Rule 6: lure "effect", gear "stats" and the `Owned` word were undefined; fixed
- [RECOMMENDED] Core Rule 3 / AC-04: announcements of `sell_everything` did not say whether they coalesce; fixed, one redraw per call
- [RECOMMENDED] AC-24: "`_RATE_MAX` below `_RATE` fails" unreachable; removed
- [RECOMMENDED] Overview vs Core Rule 2: both screens "close with their own menu key" but the Shop has none; fixed
- [RECOMMENDED] Core Rule 9 / AC-42: the W 300 Sell-tab footer worst case (two-line result, Put back, stop line, Sell everything) has no minimum list height; fixed, stated and added to AC-42
- [RECOMMENDED] Dependencies: Inventory, Fish & Pool Data, Gear and Lures do not list these screens as readers; listed as SS7, not applied
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
- [ADVISORY] No text-scale statement or reduced-motion statement beyond the coin flash; the Status line is a long paragraph
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 1 | Recommended: 9
Summary: The fourth review's two blockers are fixed and every number re-derives against the registry and sibling GDDs (no registry conflicts; prices, caps, hit sizes and the F2 timings all checked). One new blocker: the confirm's "tap outside cancels" cannot be received, because only Close, Buy and Cancel are registered and Input ignores a touch outside every live rectangle. The nine recommended items are interface and test-wording gaps.
Prior verdict resolved: Yes (the two blockers of the fourth 2026-11-28 review)
Findings:
- [BLOCKING] Core Rule 8 / States / Edge Cases / AC-12, AC-03, AC-19, AC-20: "a tap on none of Close, Buy and Cancel cancels the confirm" is unreachable (Input rule 9: a touch outside every live rectangle does nothing; `pick` carries owner, id and role, not a point); drop the behaviour or register a backdrop control
- [RECOMMENDED] Core Rule 5 / F1 / AC-22: `cooler()` order is guaranteed only for `get_state()`; sort explicitly or state it in the Inventory (SS7) or take `cooler_listing()` from the Shop (SS1)
- [RECOMMENDED] Core Rule 8(b) vs Core Rule 13: the screen "never decides when a confirm is needed" yet adds its own confirm for a `superseded` piece
- [RECOMMENDED] AC-03 / test vocabulary: Close is registered with signal `back`, so Input emits it, not the screen; `pick(point)` does not match Input's `pick(owner, id, role)`; point-based clauses (AC-19, AC-12) belong to an Input integration test
- [RECOMMENDED] AC-45 vs Fixtures: "LAYOUT-F4 with 3 headings" but the fixture has no headings or gaps
- [RECOMMENDED] Visual/Audio: "pressed state on the press frame" needs SS4's `down` read; registered rectangles publish on release
- [RECOMMENDED] Fishdex F10 / Overview say "slot grid"; this GDD specifies a list
- [RECOMMENDED] Core Rule 8: where the highlight returns after Cancel or a confirmed Buy is unspecified
- [RECOMMENDED] Dependencies: SS1 to SS5 and SS7 still unapplied, so the Shop, Scene Flow and Input rows for these screens still read "Not designed"
- [RECOMMENDED] Core Rule 10 / AC-16: the screen restarts the coin flash on a new result, the HUD does not restart a running flash
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
- [ADVISORY] The Status line is a long paragraph; systems-index row 24 reads "In Review" while SS6 says "Designed"
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7912739efb54a5d9446f28c41c008eba72594247
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode, single-session analysis; no creative-director pass)
Blocking items: 1 | Recommended: 6
Summary: The fifth review's blocker (a tap outside the confirm) is fixed and every number re-derives against the registry and sibling GDDs. One new blocker: `nav` is keyboard only and the GDD leaves touch scrolling open, so a touch player cannot reach most of the 15 Buy rows or a full cooler. All findings below were revised in the same session (Core Rules 7, 8, 9, 12 and 13, F4, AC-12, AC-14, AC-19, AC-20, AC-41, new AC-47 and AC-48, Open Question 3); a re-review in a fresh session decides approval.
Prior verdict resolved: Yes (the one blocker of the fifth 2026-11-28 review)
Findings:
- [BLOCKING] Core Rule 12 / Open Question 3 / Game Feel: no touch way to scroll or reach rows below the fold (Input `nav` is keyboard only); fixed: two registered page-sized scroll controls, F4 `step`, AC-47, AC-48
- [RECOMMENDED] Core Rule 8: the highlight after a confirmed Buy was unspecified; fixed (the bought row's Buy control)
- [RECOMMENDED] Core Rule 9: the highlight after Put back was unspecified; fixed (first row of the active list)
- [RECOMMENDED] Core Rule 13: "changes coins only through the Shop's calls" ignored `settle()`; fixed
- [RECOMMENDED] Core Rule 7 / AC-41: the expanded lure row's stepper width at W 300 unchecked; fixed (note and AC-41 state)
- [RECOMMENDED] Core Rule 12: a Sell row has one control, not an expandable row; fixed
- [RECOMMENDED] Dependencies: SS1 to SS5 and SS7 still unapplied; the neighbours' rows still read "Not designed"; not fixed here (other GDDs)
- [RECOMMENDED] Registry: `referenced_by` does not list this GDD for `coin_max`, `touch_min`, `coin_flash_time`, `dim_alpha` or the item prices; not fixed here
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`)
Target-document receipt omitted on purpose: the GDD was revised after this review, so its next check reads as changed and forces a full re-review.
Reviewed-Content-Hash: design/registry/entities.yaml f480c3d767aa779694aed06742497f5d33d3cb1e
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-28 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 0 | Recommended: 8
Summary: The seventh lean review found no blocking item. The sixth review's blocker (no touch way to scroll a long list) is fixed by the two page-sized scroll controls in Core Rule 12, F4, AC-47 and AC-48, and the new rules agree with the rest of the document. Every price implied by AC-09, AC-12 and AC-25 and every limit (`coin_max`, `lure_stack_max`, `fish_stack_max`, `touch_min`, `dim_alpha`, `coin_flash_time`, `max_frame_dt`) matches the registry, and the F1 to F4 numbers re-derive by hand (F2 timing 0.112 s, 18 at 1.4 s, 4.77 s for 1 to 99, 9.35 s and 3.63 s at the extremes). The recommended items are clarifications and cross-document bookkeeping.
Prior verdict resolved: Yes (the one blocker of the sixth 2026-11-28 review and its recommended items, the registry `referenced_by` item partly)
Findings:
- [RECOMMENDED] Dependencies: statuses read "Designed" for Inventory, Fish & Pool Data, Gear, Lures, Scene Flow, Input and HUD; the systems index says Needs Revision (Inventory, Fish & Pool Data, Gear, Lures) and In Review (Scene Flow, Input, HUD)
- [RECOMMENDED] Dependencies / IE9: the Inventory & Equipment Screen (Approved) shares the stat labels, number format, lure effect format, hat words and F4 but is not named here; settle IE9 (the seven-stat order and signed change)
- [RECOMMENDED] Core Rule 6: "{value × 100}%" and "at most two decimals" have no rounding rule (Lures validates effects to 1e-7); the Inventory screen pins half-up with an EPS guard, so state one shared rule
- [RECOMMENDED] Core Rule 12 / F4 / AC-19 / AC-41: whether a row's registered rectangle is `R` or `R − gap` tall is not stated (the Inventory screen's third-review blocker); say `R − gap` on a pitch of `R`
- [RECOMMENDED] Core Rule 12 / AC-47: `interact` on a control scrolled out of view does nothing, while the Inventory screen (which says it follows this rule) scrolls it into view; unify the two screens
- [RECOMMENDED] AC-27: asserts wrapped lines of at most 30 glyphs, the width before margins; the capacity after the 4 px margin is 28
- [RECOMMENDED] Registry: the item `price_coins` entries cited by AC-09, AC-12 and AC-25 do not list this GDD in `referenced_by`
- [RECOMMENDED] Dependencies: amendments SS1 to SS5 and SS7 unapplied; the dependent criteria stay provisional (skipped, never passed)
- [NICE] The scroll controls' placement has no width check (a side column costs 34 px of every row at W 300); Open Question 5 and Inventory amendment IE2 are the same question
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
Reviewed-Content-Hash: design/registry/entities.yaml 3ccc1a279c15a9da189c64558c55c1910e9e56f9
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/shop.md dca47e6fa8c85db46904291ead515f77b6eabb93
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md 7ba1fe5a1e357cb5c0491576abd060dbb84fbd7e
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/gear-stat-engine.md 763404fe4de7818dd38ea0e07fdc4d9cf0a1e044
Reviewed-Content-Hash: design/gdd/lures.md 6b948a93f56d99bd418c952d7e2d7afa4ddeadcc
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
Reviewed-Content-Hash: design/gdd/inventory-equipment-screen.md 8d15138185badb81ba1565375598269cd7f3561b
