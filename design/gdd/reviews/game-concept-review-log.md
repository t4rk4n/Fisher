# Review Log: Game Concept (`design/gdd/game-concept.md`)

## Review — 2026-11-29 — Verdict: NEEDS REVISION
Review mode: lean · Workflow: standard
Scope signal: XL (whole game; producer should verify)
Specialists: none (lean mode; single-session review, anchored: the reviewer also drafted the concept)
Blocking items: 2 | Recommended: 4
Summary: Pillars, anti-pillars and the Visual Identity Anchor are coherent and fit the brief. Both blockers were factual mismatches with other documents: the MVP promised selling although the Shop is Vertical Slice, and "1–2 minute duels" contradicted the 30 s duel. Revisions were applied in the same session (user chose to drop selling from the MVP); a fresh-session re-review is still pending.
Prior verdict resolved: First review
Findings:
- [BLOCKING] MVP Definition: "selling a catch for coins" cannot work in the MVP; `sell_fish` belongs to the Shop (Vertical Slice per shop.md and the systems index). Resolved: selling and the Shop moved out of the MVP.
- [BLOCKING] Core Identity, Pillar 5, Target Player Profile: "duels of 1–2 minutes" contradicts `duel_time` = 30 and fishing-duel.md (4–7 s Easy, up to 30 s Hard). Resolved: wording now says a whole catch takes 1–2 minutes.
- [RECOMMENDED] Core Loop: duel described imprecisely vs fishing-duel.md (marker on a power bar over a moving fish bar). Resolved.
- [RECOMMENDED] Pillar 1: "never whether you can win" overclaimed because quality shrinks the bar. Resolved: "luck decides which fish you meet; skill decides whether you land it."
- [RECOMMENDED] Scope Tiers: timelines unsourced. Resolved by labelling; to be replaced after a duel prototype and `/estimate`.
- [RECOMMENDED] design/game-brief.md and systems-index.md still list the old MVP. Open at the time of logging (sync offered next).
- [ADVISORY] Age range undefined, 2 of 3 reference rows filled, no non-game inspirations.

Receipt note: the concept's own hash is deliberately omitted. It was revised after the review, so stamping it would make a later run treat the failed text as unchanged. Only cross-document files are stamped.
Reviewed-Content-Hash: design/registry/entities.yaml c48450c6f08c32322517bd0d34c48efd09e7e57c
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/fishing-duel.md 37d161acffd0c7eb047c5424978ca4af675493b4
Reviewed-Content-Hash: design/gdd/shop.md dd9d8c7099450990e0772419fd6010294fc061ef
Reviewed-Content-Hash: design/gdd/inventory-currency.md 7676c5c36d0b4c8e1f2c63ad8373c9ad02ba62a4
Reviewed-Content-Hash: design/gdd/systems-index.md a6bca5bffb49ace4c5a8dfac2999c272afce9e4a
Reviewed-Content-Hash: design/game-brief.md f822868fbdd1ff3749c1d635b28309c2b940994d
