# Review Log: Lure Picker & Catch Result

## Review — 2026-11-17 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: L
Specialists: none (lean mode; no Phase 3b)
Blocking items: 2 | Recommended: 7
Summary: The geometry (F1, V1 to V6), text (F2) and reveal clock (F3) re-derive correctly, registry values match, and the design fits the brief (one-handed portrait, no game over). Two gaps blocked implementation: no behaviour for a resize or rotation while a screen is open, and a hard dependency on unapplied Input and Fishing Duel amendments (L1, L3). Revisions for all blockers and most recommended items were applied the same day and are awaiting re-review.
Prior verdict resolved: First review
Findings:
- [BLOCKING] Edge Cases / F1 / AC-67: no resize or rotation behaviour while a screen is open (Camera and HUD recompute and re-register in the same frame). Fixed: edge case and AC-75 added, AC-67 updated.
- [BLOCKING] Dependencies: touch input and the duel hand-over depend on unapplied amendments L1, L2 and L3. Fixed in this GDD with a story gate (L1 and L3 block stories); the amendments themselves are still unapplied in the Input and Fishing Duel GDDs.
- [RECOMMENDED] Scope: systems index sized this S. Fixed: now L.
- [RECOMMENDED] Dependencies: amendment L6 listed as unapplied but already in the systems index. Fixed.
- [RECOMMENDED] Card plate height undefined for a note without XP and for items dropped for bad data. Fixed: height depends only on outcome, XP presence and the note.
- [RECOMMENDED] F3 / Edge Cases: reveal order when an item is omitted. Fixed: omitted items take no step.
- [RECOMMENDED] Result record shape (`storage` enum) differs from Fishing Duel AC-52 wording. Fixed here by keeping the enum and recording it in L3(c); the Duel GDD still needs the change.
- [RECOMMENDED] Acceptance Criteria: AC-64, AC-74 and AC-67 were not independently measurable. Fixed: checklists and sign-offs; AC-67's 1.0 ms is a measurement, not a gate, until the technical director sets a budget.
- [RECOMMENDED] Dependencies: Hats (hat effects through the picker context) not listed. Fixed: soft, provisional row added.
- [ADVISORY] Player Fantasy and Tuning Knobs sections absent (advisory at `standard`; the Constants table covers the knobs).
- [NICE-TO-HAVE] Row label `Max` vs panel label `Hardest:`; Back control at top-left for a right thumb; two confirm controls on touch.

Receipt note: the revised GDD was edited after this review, so it is deliberately not stamped. Its next `/design-review` therefore reads as NEW and runs a full re-review. The stamps below cover the cross-document files this review read; `design/game-brief.md` stood in for the pillars file.

Reviewed-Content-Hash: design/registry/entities.yaml 1d4c3cc24b84a0535b386c952d4ad4af400aafe6
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fishing-duel.md f8175555b631676db46ae0b62a7a952132680830
Reviewed-Content-Hash: design/gdd/scene-flow-transitions.md 173a2dc99359782637d99cfeb215265c24fe72b4
Reviewed-Content-Hash: design/gdd/input-touch-controls.md 75a66bb35c3af10537bc33458e8773f348e60d07
Reviewed-Content-Hash: design/gdd/difficulty-rating.md a76e4a2cbd848c032ede69d349e848d659b4dfc4
Reviewed-Content-Hash: design/gdd/catch-roller.md 3428fd431c72d351b58915d39ea90fb8b1df03a8
Reviewed-Content-Hash: design/gdd/lures.md 673f2e788f2071eb94bfe34e23c7b77b51d10b35
Reviewed-Content-Hash: design/gdd/inventory-currency.md 98e8ec6c6f759009087339a58a0edb0287bbc8b4
Reviewed-Content-Hash: design/gdd/fish-and-pool-data.md e31fd7dc6dc33def38d7064b7ca1ce59d084fece
Reviewed-Content-Hash: design/gdd/hud-interaction-prompt.md 926941a0f5c2c311cc7b3b5c50e926a6476d234e
Reviewed-Content-Hash: design/gdd/camera-portrait-viewport.md adbe1155a19855755a7fb81faa6b75fd8d8b74fb
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
