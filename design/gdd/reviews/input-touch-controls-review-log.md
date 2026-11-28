# Review Log: Input & Touch Controls

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 4 | Recommended: 8
Summary: The math, worked examples and registry values (48 px, 0.50, 0.40, 0.19, 180 x 320) all check out, the edge cases are specific and nearly every AC is testable. Approval is blocked by the integration surface: how the HUD and action-button rectangles reach Input, the coordinate origin, a Modal keyboard navigation signal, and hit-test precedence in Modal and Error.
Prior verdict resolved: First review (the header cites an earlier /design-review, but no log existed)
Findings:
- [BLOCKING] Core Rules 4 and 9 / F3 / Interactions: HUD buttons and the action button need rectangles, but the registry is "ignored" outside Modal and Error; no mapping from a rectangle to `menu(kind)` or `back`; action-button rectangle ownership is split between F6 and the HUD; the touch state and `last_device` the HUD reads are not in the published state.
- [BLOCKING] Formulas Units / Dependencies: touch positions are client coordinates and Camera publishes `origin`, size and `scale`; F3, F6 and Rule 9 never subtract `origin`, the inset is listed as input though already excluded, and a touch on a letterbox bar is undefined.
- [BLOCKING] Core Rule 2 / Rule 9 / Open Question 11: the Modal context has only confirm and back for the keyboard, so Resume vs Give up and picker rows are unreachable; add a `nav` signal or commit to engine UI focus.
- [BLOCKING] Core Rules 4 and 9: precedence between the action button (`interact` on press), HUD buttons and registered rectangles (`pick` on release) is undefined in Modal and Error.
- [RECOMMENDED] Core Rule 5 / AC-32: mouse `hold` over a HUD button in the Duel is unspecified.
- [RECOMMENDED] Core Rule 5 / AC-34: engine-synthesised mouse can double-source `pick` and `menu`; only `interact`, `move` and `hold` are constrained.
- [RECOMMENDED] UI Requirements / AC-31 / AC-44: the touch route to pause and Give up in the Duel is unstated; HUD H1(d) omits the back button.
- [RECOMMENDED] Core Rule 1: no frame model (fixed physics vs variable frame; zero or several physics ticks per render frame).
- [RECOMMENDED] F1 vs F2: JOY_RADIUS range 48-96 vs knob ranges 40-120.
- [RECOMMENDED] Dependencies: Scene Flow, HUD, Lure Picker and Camera amendments (Error context, registry, role mapping, `W`/`H`/origin) are unapplied.
- [RECOMMENDED] Acceptance Criteria: AC-46 has no threshold, AC-44 cites a fixture table that does not exist, AC-43 names no data-file path or schema, AC-38 has no sample set.
- [RECOMMENDED] Structure: no Tuning Knobs section (advisory at standard); Player Fantasy absent (advisory).
Reviewed-Content-Hash: design/gdd/input-touch-controls.md 3a1f2fc662c6a80d48c9925d82b37e1aea72bb97
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 3 | Recommended: 8
Summary: The four blockers of the first review are resolved in the text, and the math, worked examples and registry values (48 px, 0.50, 0.40, 0.19, 180 x 320) all check out. Approval is blocked by three integration defects introduced around the new registry, `last_device` and the Modal `menu` rule; all are small spec changes, not redesigns.
Prior verdict resolved: Yes (all 4 prior blockers resolved; 4 of 8 recommendations still open)
Findings:
- [BLOCKING] Core Rule 9 / Interactions: `set_buttons(list)` replaces the whole registry but the HUD and a modal screen both register in Modal; the second caller wipes the first, stacked modals never re-register, and any call cancels every touch in flight; the HUD's H1(b) asked for per-rectangle register and remove.
- [BLOCKING] Core Rule 2 / AC-05 / AC-15: in Modal only "a screen's own key" closes it, but `set_context` carries only the context, so Input cannot know which of I, F or P applies.
- [BLOCKING] Core Rules 1 and 5 / AC-60: the mouse counts as keyboard for `last_device` and the engine synthesises a mouse event from a touch, so the first phone tap would switch `last_device` to `keyboard`, hide the action button and kill its hit area.
- [RECOMMENDED] Core Rules 5 and 11 / AC-33 / AC-52: a mouse click on the action button is claimed by it (Rule 11) yet a mouse never publishes `interact` (Rule 5); the outcome is unstated.
- [RECOMMENDED] UI Requirements / Visual/Audio / Fishing Duel: nobody owns the action button, the pause button or the reel glyph in the Duel, or the action button in Error (the HUD is island-only).
- [RECOMMENDED] F6 / Core Rule 9: action-button hit-area shape (circle or square) and rectangle edge convention are unspecified.
- [RECOMMENDED] Dependencies: Scene Flow (error screens in Disabled), HUD (`none` vs `unknown`, per-rectangle register, CSS vs game-area pixels) and Lure Picker (role mapping) amendments are unapplied.
- [RECOMMENDED] Core Rule 1 / AC-53: no frame model (zero or several physics ticks per render frame).
- [RECOMMENDED] F1 vs F2: JOY_RADIUS range 48-96 vs knob ranges 40-120.
- [RECOMMENDED] Acceptance Criteria: AC-44 cites a fixture table that does not exist, AC-43 names no data-file path or schema, AC-61 tests "same frame" for an event that may arrive later, AC-24 is listed as device-dependent but is a unit test.
- [RECOMMENDED] Quick reference / Open Question 14: Input is labelled Foundation with "Key deps: None", but the systems index lists it as Core and it hard-depends on Camera.
Reviewed-Content-Hash: design/gdd/input-touch-controls.md e45eafea61bf085bfc9db949c3f7655e6297c622
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24

## Review — 2026-11-28 — Verdict: APPROVED
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 0 | Recommended: 5
Summary: The third lean review found no blocking item. The three blockers of the second 2026-11-17 review are resolved in the text (the owner-keyed registry with layers, `set_context(context, modal_kind)` so the live menu key is known, and synthesised mouse events kept out of `last_device`), and seven of its eight recommended items are resolved or deliberately deferred to the ADR (Open Question 16). The registry values (`touch_min`, the joystick zone fractions, `action_button_diameter_frac` and its expression) match, and the F1, F2, F3 and F6 numbers re-derive by hand. The recommended items are stale cross-document text and amendments the two screens requested.
Prior verdict resolved: Yes (the three blocking items of the second 2026-11-17 review; seven of its eight recommended items)
Findings:
- [RECOMMENDED] Dependencies / Interactions / Cross-References / Open Question 12: Scene Flow, HUD and Lure Picker amendments read "needed" though applied, the Inventory and Shop screens read "Not designed" though Approved, and the HUD no longer calls the no-input device `none`
- [RECOMMENDED] Systems index row 1: lists no dependencies although Camera is a hard upstream (Open Question 14); the Shop soft edge is also absent
- [RECOMMENDED] Core Rule 9 / Game Feel / amendments IE5 and SS4: a per-frame held-state read for registered controls (stepper hold-repeat, pressed look on the press frame), owners `inventory`, `shop` and `fishdex`, and the Inventory screen's Open Question 3 (a horizontal `nav`) are unapplied or undecided
- [RECOMMENDED] Core Rule 9 vs the Inventory screen: Input publishes at most one `pick` per frame, but the Inventory screen's Edge Cases entry and AC-60 handle two `pick` signals in one frame; fix there
- [RECOMMENDED] Open Question 16 / AC-53: the frame model (zero or several physics ticks per render frame) is deferred to the ADR, so "published on that frame" stays ambiguous until then
- [NICE] AC-46 has no fixed threshold (Open Question 9 names no target phone); UI Requirements still propose a top-left back button the HUD declined
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/registry/entities.yaml 3ccc1a279c15a9da189c64558c55c1910e9e56f9
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md f08159d12578f694da164d1fa2371600d64ee2d9
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/inventory-equipment-screen.md 8d15138185badb81ba1565375598269cd7f3561b
Reviewed-Content-Hash: design/gdd/shop-fishdex-screens.md 7e4a4d096a2c017ba724bd030466f907aca5ed36
