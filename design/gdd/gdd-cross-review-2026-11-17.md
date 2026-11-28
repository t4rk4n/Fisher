# Cross-GDD Review Report

Date: 2026-11-17
GDDs Reviewed: 19 of 19 present (coverage partial, see "Coverage gaps")
Not read: none by file; section-level gaps are listed under "Coverage gaps"
Focus: full (consistency and design theory both ran)
Systems covered: all 19 designed systems. Hats, Shop, Save & Load, Inventory & Equipment Screen and Shop & Fishdex Screens have no GDD.

**Method.** The GDDs total 1.2 MB, too large to paste into sub-agents. Four read-only `game-designer` agents read sections from disk: (1) dependencies and references (2a, 2c), (2) world / input / presentation cluster (2b, 2d, 2e, 2f), (3) catch / duel / gear / economy cluster (2b, 2d, 2e, 2f), (4) design-theory holism (3a-3g). Every agent hit its turn limit and was asked to deliver what it had read. Their findings are model output. Three claims were re-checked against GDD text: the Duel / Lure Picker record conflict (C-B2) holds; the error-screen input gap (C-B1) holds in part; the world agent's "who tells the Duel about Give up" finding does not hold (Duel rule 12 and Scene Flow rule 7 agree) and was downgraded to info. All other findings were not independently re-verified. The Phase 4 scenario walkthrough was built from the agents' evidence, not from a fresh read of the GDDs.

---

## Consistency Issues

### Blocking (must resolve before the affected stories or architecture)

🔴 **C-B1. Screen buttons have no input path on touch.**
- Scene Flow rule 2 puts BootError and TransitionError in the Disabled context; rules 9 and 11 give them a Retry button.
- Input rule 2: Disabled has no live signals; its edge cases say a press in Disabled is discarded. Input rule 1: raw events never leave Input. Input defines no pointer or tap signal for screen-owned buttons.
- HUD rule 9 removes the only touch source of `back`. HUD rule 3 hides the pause button in Fishing/Modal.
- Result: on touch, nothing lets the player tap Retry, choose Give up in the pause menu, or cancel the lure picker.
- The Lure Picker and HUD also rely on Input interfaces that Input does not contain (hit-rectangle registry L1/H1, `nav` signal L2, `last_device`); Input has them only as open questions (OQ5, OQ10). The Lure Picker's story gate bars stories until L1 and L3 are applied.
- Options: add a screen-button channel to Input; make the error screens their own context; restore a touch `back`; or declare that screens use engine UI handling and amend Input rule 1 and Scene Flow rule 2.
- Mitigation: the error screens are developer-facing.

🔴 **C-B2. Duel and Lure Picker disagree on the result record handed to the card.**
- Duel AC-52: the card receives `stored` false with a reason. Lure Picker L3(c): a single `storage` enum (`stored`, `stack_full`, `failed`, `none`) replaces that wording. L3 is not applied to the Duel.
- XP field: `xp_gain` in Duel rule 11 and AC-53; `xp` in Lure Picker rule 11. Nobody names where the rename happens.
- The Lure Picker's record requires `species_id`, `quality_id`, `length_cm`, `rating_tier_id`, `outcome`; the Duel names none of them. The Fishdex flags (`new_species`, `new_best_length`, `new_best_quality`) are in neither record. The Duel also lacks the `cast_refused` hand-over and the picker context.
- Options: apply L3 to the Duel; have the Lure Picker adopt the Duel's names; or define one shared record schema both cite, folding in Fishdex amendments F1 and F2.

### Warnings (should resolve, not blocking)

**Rule conflicts**
- ⚠️ Island "reloads" (Input context table) vs "nothing reloaded" (Scene Flow rule 1; AC-19, AC-29).
- ⚠️ Input's context table lacks rows Scene Flow relies on (Disabled to Modal; Modal to Duel on picker confirm; Modal to Disabled on picker cancel / Give up); Input AC-44 omits the entry-modal path tested by Scene Flow AC-13 and AC-64. Scene Flow's claim to "match the Input GDD's table" is false as written.
- ⚠️ HUD "covered by the wipe" vs hidden from the first Out frame (Scene Flow rule 2, AC-52); Scene Flow AC-68 and HUD AC-36 are then vacuous.
- ⚠️ Who opens modals and sends `back`: Scene Flow and Input say HUD buttons; HUD rule 14 and H2 say the HUD calls neither. H1, H2 and Lure Picker L5 are unapplied.
- ⚠️ Frame-time model: Scene Flow F3 assumes a variable frame time (0.1 s clamp, 30 s hidden tab); Input, Player, Camera and Pool Interaction assume a fixed physics frame; the Duel's tick rate is "NOT FOUND in any GDD".
- ⚠️ Safe-area inset: Input F6 adds it to the action-button centre; HUD rule 11 says Camera already excludes it (possible double application). Camera was not read.
- ⚠️ Hysteresis band: a player who cancels or opens a modal 80-88 px from a pool gets no prompt back (Pool Interaction rule 2, AC-21), contradicting its edge cases and Scene Flow F2.
- ⚠️ Worn hat id has two owners (Player rule 1/9 with `set_hat` and AC-51 reset to `yellow_hat`; Pool Interaction reads the Inventory Hat slot). After a Retry the drawn and rated hats can differ.
- ⚠️ `MAX_FRAME_DT` x `WALK_SPEED` ranges: Scene Flow AC-56 fails speeds of 64 px/s or more at 0.25; Player's safe range is 48-72 and its sub-steps already prevent tunnelling.
- ⚠️ Duel AC-60 ("INV sees only `consume_lure` and `add_fish`") vs rule 5 / AC-14 (reads of equipped ids, Hat slot, `get_level`).
- ⚠️ Lure spend wording: Duel and Lure Picker say roll, `consume_lure`, `mark_used`; Lures, Inventory and Catch Roller text still says "at the picker's confirm"; Duel amendment A10 is unapplied. Inventory AC-57 was not read; if it asserts spend-before-roll this becomes blocking.

**Ownership and data**
- ⚠️ MVP hard-depends on Vertical Slice systems: Inventory refuses to start without a Hats table (Hats is Vertical Slice, Not Started) while every other GDD treats hat inputs as optional zeros; Gear `compute` calls `level_bonus_for` from Angler XP & Level but does not say what it does when that module is absent.
- ⚠️ `sell_fish(..., unit_price)` takes an integer, yet Inventory's example has 8 Fine Minnows paying 50 batched vs 48 piecemeal (an integer price can only give 48 or 56). Nobody owns price rounding; the Shop is undesigned.
- ⚠️ `P_START` is claimed by three GDDs and defined by none; `OUTSIDE_ALLOWANCE_MIN` is named in Gear but stated only inline in Fish & Pool Data; `V_REEL_START` is registered as `starter_reel_speed`; Fish & Pool Data Open Question 12 is stale.
- ⚠️ Lure Picker AC-17, AC-44 and the F2 example quote deep_pool ratings valid only for a small pool (the picker rates the size-shifted table).
- ⚠️ Fishdex BEST test works at 0.1 cm; the card shows whole cm.
- ⚠️ Fishdex F1 rationale uses 1,770 coins (the three line prices) as the tier 2-4 cost; the real figure is 5,310, so 90 coins is 1.7% (not 5%) and 440 is 8.3% (not 25%).
- ⚠️ Pacing assumptions differ about 2.6x: Gear and Inventory assume 78 casts an hour; XP assumes 30 catches an hour; the brief says 1-2 minute duels.

**Dependency graph (about 105 edges checked; all 19 Cross-References tables present)**
- ⚠️ One-sided or mismatched edges: Duel and World Clock (index, Duel, World Clock disagree); Duel and Fish & Pool Data (Hard in the Duel only); Lures, Inventory, HUD, Camera each list the Duel but the Duel has no matching row; Duel and Lure Picker ("leaf" claim vs Duel downstream); Fishdex and the Duel (Hard vs Soft, absent from index row 9); Fishdex Dependency Map vs row 14; Pool Interaction and Angler XP (omitted from row 8); Fish & Pool Data downstream omits Inventory, Pool Interaction, HUD; six edges with different strength words per side; Scene Flow downstream omits boot-condition edges; Input and Camera direction; stale Input "index is broken" paragraph and Shop row 19 omitting Input; Lures and Fish & Pool Data disagree about naming ids.
- ⚠️ systems-index bookkeeping: Progress Tracker says 2 approved (three rows are Approved); "Last Updated" reads 2026-10-27; Circular Dependencies text describes Difficulty Rating's inputs wrongly.
- ⚠️ Recorded but unapplied amendments: Fishdex F1-F3; Pool Interaction A6(b) and (c) in Player and Gear; H1 and H2 in HUD, Scene Flow, Input; Duel A7-A14; the Duel's text on X4 is stale (X4 is applied).
- ⚠️ Edges to undesigned systems (Hats, Shop, Save & Load, the two screens) cannot be verified in reverse; carry X5, F5, F10, H7 into those GDDs.

**Info**
Stale "Not designed" status cells; Scene Flow `W` (180 internal px) duplicates `view_width` while Input/HUD `W` is game-area CSS px; `TOUCH_MIN` and the 8 px gap named in several places; Island AC-03/AC-58 use an 8x6 foot box; `METER_FLOOR` "fixed" vs safe range 2-4; `consume_lure` caller wording; Gear hardcodes 0.40 / 1.40 while `LEVEL_BONUS_MAX` is tunable; "Perfect Super hard Pike exists only at starter gear" is wrong (also tier-1 gear at level 20); dangling "Duel Open Question 16"; unreachable `+0 XP` card branch; card "Quality +5%" is not the real effect; HUD AC-46 vs HUD F4 change rate; Shop-door ownership open in three GDDs; touch cannot open Inventory or Fishdex in the MVP; Fishdex NEW/BEST lines will change card plate heights.

---

## Game Design Issues

### Blocking

🔴 **D-B1. Coin economy has no sink after gear.** Income is 11-35 coins a cast; at 1.3 casts a minute that is about 109,000-273,000 coins in 100 hours. The sink is 6,894 (gear 5,310 plus lure stacks 1,584), so source outruns sink 16-40x; `COIN_MAX` is 145x the sink. Named sinks (hats, tier 5, Golden fly, cosmetics) have no GDD, so everything after about hour 3 is un-assessable. Acknowledged in Gear OQ9, Inventory OQ5 and F5, Fish & Pool Data OQ6. Options: design sinks; scale income down; add failure-tied sinks; or accept idle coins in an MVP that ends at gear completion.

🔴 **D-B2. One species carries the whole difficulty curve.** Normal Pike turns Easy at tier-4 gear plus level 16; Minnow is Easy everywhere; Perch is Easy from tier 2 plus level 10. 17,670 of 22,259 XP (79%) lie past the last point where a Normal Pike rating can change. After that, in-bar time is 1-10 s of a 30 s duel and the XP rating multiplier falls from 1.6 to 1.0. Partly acknowledged (Duel OQ5, Fishdex OQ1, Fish & Pool Data OQ7); the Pike-only curve and the 79% figure are not. Options: higher-challenge species or pools; lower level cap or XP growth; feed late levels into something other than power; a fifth gear tier (the brief excludes bosses).

### Warnings
- ⚠️ 3a: loops are serial and only gear pays off (gear +128% power in about 3 h; level +40% over about 13.7 h with no unlocks and marginal power per XP falling about 195x; Fishdex pays 90 coins). The brief's goal is "level up and fill the Fishdex".
- ⚠️ 3b: the lure picker exceeds the attention budget (up to 8 rating badges and 4 "?" marks plus stock, price and 3 effects per row). The cooler has no decision; "sell all" is dominant.
- ⚠️ 3c-1: the highest-value pool always wins (expected coins a cast 8.5 in silver shoal to 76 in moonlit large; a failed cast costs only the lure and the pool), undercutting "repeat with harder pools as gear turns them Hard to Medium".
- ⚠️ 3c-2: the spinner is the best lure in every rating cell; worm and glow bait are never best. Glow bait's quality bonus is worth about 5 coins on a Pike against an 8-coin price, and the Fishdex pays nothing for quality.
- ⚠️ 3c-3: Reel-first is the cheapest route (tier-4 Reel alone: power 1.601 for 1,440 coins; Pike Medium at level 5). Gear F6 lists only full-set routes; the real sink is 3,600 when tiers are skipped.
- ⚠️ 3d: XP pacing assumes mostly Pike-pool play (expected XP a catch about 15.6 in silver shoals, 59-73 in deep or moonlit pools).
- ⚠️ 3f: pillars file missing (check run against the brief only); the brief lists Hats, Shop, XP and Fishdex as MVP while XP and Fishdex are Vertical Slice and the others are Not Started; "a few catches and one upgrade" does not hold for gear (first gear piece about 9-13 casts away).
- ⚠️ 3g: the skill duel shrinks (late in-bar time 1-10 s) while picker, card and walking overhead stay constant.

**Info:** early levels are well paced (about 3 casts for the first level-up); moonlit pools depend on the player noticing the time of day; the planned skill tree and a "quest" example are outside the brief.

---

## Cross-System Scenario Issues

Scenarios walked: 6 (built from the agents' evidence, not a fresh GDD read)
1. Standard catch: entry, picker, roll, duel, store, XP, Fishdex, card
2. Level-up on a catch at a rating boundary
3. Cancel at the picker while in the hysteresis band
4. Give up in the pause menu mid-duel
5. Cooler or coin cap with a Fishdex reward pending
6. Boot error and Retry

### Blockers
- 🔴 **Give up on touch (4)** - Scene Flow, HUD, Input, Duel. Duel rule 12 and Scene Flow rule 7 agree on what Give up does (`leave_fishing(escaped)`, lure and pool already spent, nothing awarded), but HUD rule 3 hides the pause button during a fight and Input has no touch source of `back` or `menu`. A touch player has no defined way to reach Give up (C-B1).
- 🔴 **Boot error and Retry (6)** - Scene Flow, Input. Tapping Retry in Disabled, where Input discards presses (C-B1).
- 🔴 **Standard catch hand-over (1)** - Duel, Lure Picker, Fishdex. The record the Duel builds and the one the card expects differ in the storage enum, the XP field name and the required fields, and neither carries the Fishdex flags (C-B2).

### Warnings
- ⚠️ **Standard catch: lure spend and `P` timing (1).** Documents describe the lure spend "at confirm" or "after the roll"; `P` is computed once at scene entry in Lure Picker L3(a) but at the cast in Duel rule 5 (equal today).
- ⚠️ **Cancel in the hysteresis band (3).** A player who entered at 85 px and cancelled gets no prompt back for that pool, even standing still.

### Info
- ℹ️ **Level-up on a catch (2).** `award` returns `level_after`, the card shows one "LEVEL UP" line, the next prompt re-rates with the new `P`. Consistent. The known knife-edge (Perfect Perch 1.24 vs the 1.25 Hard line) is already tracked.
- ℹ️ **Cooler or coin cap (5).** Cooler full: XP and Fishdex still apply, the fish is not stored. Coin cap: the Fishdex reward stays pending and pays at `settle`. Both agree across Inventory and Fishdex and are unreachable in normal play.
- ℹ️ **Pool freeze during a duel.** A used pool stays frozen and starts fading on the first running frame after; Pool Spawner, Scene Flow and the Duel agree.

---

## GDDs Flagged for Revision

| GDD | Reason | Type | Priority |
|-----|--------|------|----------|
| input-touch-controls.md | No screen-button channel, no touch `back`; context table and AC-44 missing rows; stale paragraphs; L1/L2/H1 missing | Consistency | Blocking |
| scene-flow-transitions.md | Error screens in a context that discards presses; HUD wipe, `open_modal`, frame-time and AC-56 conflicts | Consistency | Blocking |
| fishing-duel.md | L3 hand-over and record unapplied; AC-60 wording; stale X4 text; dependency rows | Consistency | Blocking |
| lure-picker-catch-result.md | Record contract depends on unapplied L3; deep_pool ACs; stale Open Question reference | Consistency | Blocking |
| hud-interaction-prompt.md | H1/H2 unapplied; wipe and hidden conflict; no touch route to Give up | Consistency | Blocking |
| inventory-currency.md | Hard Hats dependency; `sell_fish` integer price vs batch example; caller wording | Consistency | Warning |
| gear-stat-engine.md | Missing behaviour when `level_bonus_for` is absent; `P_START` owner; stale A6 text | Consistency | Warning |
| fish-and-pool-data.md | `P_START` / `OUTSIDE_ALLOWANCE_MIN` / `V_REEL_START` ownership; stale Open Question 12; incomplete downstream table | Consistency | Warning |
| fishdex.md | 1,770 base wrong (5,310); BEST at 0.1 cm vs whole-cm card; amendments F1-F3 unapplied | Consistency | Warning |
| pool-interaction-entry.md | Hysteresis band; hat id owner; A6 stale in targets | Consistency | Warning |
| player-character-movement.md | Worn hat id ownership; stale foot-box/facing text; speed range conflict | Consistency | Warning |
| systems-index.md | Out-of-sync bookkeeping and dependency rows | Consistency | Warning |
| angler-xp-level.md | Pacing assumption differs from Gear and Inventory; X8 status | Design Theory | Warning |
| difficulty-rating.md / lures.md / catch-roller.md | Lure dominance, difficulty curve, `consume_lure` caller wording | Design Theory | Warning |

---

## Verdict: FAIL

Four blocking issues are open: two in consistency (C-B1, C-B2) and two in design (D-B1, D-B2). Both consistency blockers were declared and story-gated by their authors. The design blockers are acknowledged only in part.

### NOT ASSESSED elements alongside the FAIL
- **Pillar drift:** no `game-pillars.md` or `game-concept.md` exists and no GDD has a Player Fantasy section; check 3f was run against `design/game-brief.md` only.
- **The economy after about hour 3:** Hats, Shop and the other undesigned systems hold all the sinks.
- **Parts of every cluster:** see "Coverage gaps".

### Required actions before re-running
1. **Input and Scene Flow:** settle how screen-owned buttons receive touch (Retry, Give up, picker cancel); apply L1, L2, H1; reconcile the context table and AC-44.
2. **Duel and Lure Picker:** apply L3; define one result-record schema covering the storage enum, the `xp` / `xp_gain` names and the Fishdex flags.
3. **Economy:** decide how coins are meant to be spent after gear, or record that the MVP ends at gear completion.
4. **Difficulty curve:** decide how content or level scaling keeps the game from becoming Easy at about tier 4 and level 16.

## Coverage gaps
- **Dependencies agent:** read all Dependencies and Cross-References sections and the index. It did not read the Detailed Design, Formulas or Acceptance Criteria of most GDDs, and mostly did not name-grep Cross-References rows in their targets.
- **World cluster agent:** read five GDDs in full and Island partly. It did not read World Clock, Camera, Pool Spawner, Fishing Duel, Lure Picker, Catch Roller or Gear, and checked no registry values.
- **Catch cluster agent:** did not read Lures, Pool Interaction, Pool Spawner, HUD, Scene Flow, World Clock or Input; skipped Edge Cases onward of several GDDs, including their Acceptance Criteria.
- **Design-theory agent:** did not read 10 GDDs (including Pool Spawner, Pool Interaction, HUD, Scene Flow and the Lure Picker). Its numbers are its own arithmetic from the tables.
- **No playtest data:** win rates, casts an hour and walking time are all assumptions in the GDDs.
- A `/consistency-check` run earlier today found all registered values consistent across the GDDs; that run was pattern-based and did not read every mention.
