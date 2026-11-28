# Review Log: HUD & Interaction Prompt

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 4 | Recommended: 4
Summary: The formulas, worked examples, layout checks and registry values (48 px, 999,999, 180 x 320, 0.40, 240) all check out; the HUD is exact and testable. It was written against Input and Scene Flow as of 2026-11-07, so four contracts are stale: the registry, last_device and the action button, the Error context, and the joystick coordinate frame.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Rule 9 / Interactions / AC-51 / AC-52: the HUD registers and removes a single rectangle, but Input now has an owner-keyed set_buttons(owner, list) with id, signal and role, cleared on every context change, with screens covering the HUD.
- [BLOCKING] Rule 10 / Edge Cases / AC-49: last_device values (none vs unknown), "mouse changes nothing" (Input counts the mouse as keyboard) and "its rectangle is registered" (the action button's hit area is Input's); the HUD should read action_visible and last_device as published.
- [BLOCKING] Rule 3 / States / AC-35 / H2: error screens are treated as Disabled, but Input and Scene Flow have an Error context in which the action button is the Retry confirm.
- [BLOCKING] Rule 8 / H1c / AC-50: joystick positions are converted with Camera's CSS-to-internal conversion, which subtracts the origin a second time; Input already publishes game-area pixels (client minus origin), so the joystick is drawn offset on any letterboxed display.
- [RECOMMENDED] Summary / Overview / Rule 3: "the island's HUD only" contradicts the action and pause buttons drawn in the Duel (also answers Input Open Question 17).
- [RECOMMENDED] F5 V8: the action-button check should use the BTN_HIT square, and Input logs hit_overlap for the same case.
- [RECOMMENDED] Amendments / Dependencies / Open Questions 4 and 11: H1 and H2 are applied by Input and Scene Flow; Lure Picker is no longer "Not designed"; Cross-References cite old Input rule numbers.
- [RECOMMENDED] Rule 3 / Scene Flow: the Duel to Modal pause path (back or menu in the Duel) is not stated once.
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/registry/entities.yaml a4419f9552e14561a746f873941d5ffb66245534
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 6072d5d312b46cadcc4e325deca2c947e165ed93
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/world-clock.md b54ae99732d5a51232588e0a2484422448827c76
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/inventory-currency.md 6dde8c561bea9d0fe5bc2fa8a37d29870ecc50ce
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/pool-spawner.md 222602d7d023785345ba3defd8afb1ce8e4e122b
