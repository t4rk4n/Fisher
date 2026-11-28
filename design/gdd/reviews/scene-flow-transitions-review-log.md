# Review Log: Scene Flow & Transitions

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode)
Blocking items: 4 | Recommended: 7
Summary: The state machine, one-modal rule, frame order, wipe maths and cooldown are precise and the registry values (0.5 s, 0.1 s, 48 px) check out. The GDD was last updated 2026-11-01 and is stale against the Input revisions and neighbouring GDDs: four contracts it must adopt are missing.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Rule 2 / States / AC-01 / AC-64: BootError and TransitionError map to Disabled, but Input now has an Error context (interact and pick live) and drops all input in Disabled, so Retry is unreachable.
- [BLOCKING] Rules 2 and 12 / AC-03 / Interactions: set_context lacks modal_kind (and the six-to-four kind mapping), and is called only when the context changes, so a same-tick modal swap leaves Input's modal_kind stale.
- [BLOCKING] UI Requirements / Open Question 3: the pause menu and error screens have no controls spec (default highlight, nav and interact, owner-keyed set_buttons, pick, Retry confirm, action-button rectangle kept clear).
- [BLOCKING] Rule 9 / AC-58 to AC-61: Boot waits only for the map and the save; at least six GDDs require it to wait for their data tables and end in BootError when Invalid.
- [RECOMMENDED] Interactions / Dependencies: open_modal and close_modal callers are stale (Lure Picker L5, HUD H2).
- [RECOMMENDED] Edge Cases / Rule 1: casting, waiting and hooked stages do not exist in the Fishing Duel GDD (Idle, Picking, Fighting, Resolved).
- [RECOMMENDED] Rule 4: the pool hand-over names type and size but the duel needs the whole record including id (Fishing Duel A7).
- [RECOMMENDED] Edge Cases: the caller of leave_fishing for the picker back and the card dismissal is unstated.
- [RECOMMENDED] Formulas constants / AC-62: W = 180 duplicates the registry's view_width and collides with the CSS-pixel W of Input and Camera.
- [RECOMMENDED] Dependencies / Cross-References: GDD statuses and the "no GDD yet" note are stale; Camera is not listed for the wipe area.
- [RECOMMENDED] Rule 7: authoring-voice residue ("by your decision").
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/registry/entities.yaml 44022f85a9162772eac657612ed145415af048ad
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/input-touch-controls.md c805a7cc90790376f0951c782228def815e50565
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 187ceea65638daeac5d409c44a3774f82b712091
Reviewed-Content-Hash: design/gdd/lure-picker-catch-result.md c1ab379fb12dc366b6f2c7605572481cb9bc69c0
Reviewed-Content-Hash: design/gdd/fishing-duel.md b46466c4f1c93fe7a328ec3550d8454ce9a5a8a5
Reviewed-Content-Hash: design/gdd/pool-interaction-entry.md 15a4c77cbeded1193987a7dba8dfdf54c165bc24
Reviewed-Content-Hash: design/gdd/player-character-movement.md 1c395b5fc29b3f586e4380c616ba008d67aa783c
Reviewed-Content-Hash: design/gdd/island-world-collision.md 88351bd9398b82284cb496a2889c3814ed332e9f
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md 7e8eeb44cc566a1d2ef0cd41bd6e610db524b48a
Reviewed-Content-Hash: design/gdd/angler-xp-level.md 0002e9f6a1b1eb92da4a4b36a648810a042056b9
Reviewed-Content-Hash: design/gdd/fishdex.md fb173e0d6824d3c0b5993a213c61c4f13290544e
Reviewed-Content-Hash: design/gdd/hats.md a9d2797d9ffeb89a6cfc4191c4dc468c44c49d16
Reviewed-Content-Hash: design/gdd/difficulty-rating.md 27b4efeaa1ff476a97b569be59477b159a871786
Reviewed-Content-Hash: design/gdd/world-clock.md b54ae99732d5a51232588e0a2484422448827c76
Reviewed-Content-Hash: design/gdd/pool-spawner.md 222602d7d023785345ba3defd8afb1ce8e4e122b
