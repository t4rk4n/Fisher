# Fishing Duel

> **Status**: In Review (revised 2026-11-07 after the first design review; awaiting re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-07
> **Last Verified**: 2026-11-07
> **Implements Pillar**: none (no pillars file exists; follows the core loop in design/game-brief.md)

## Summary

The Fishing Duel is the 30-second skill fight after the lure pick: the player holds one control to raise a marker and keeps it over a moving fish bar to reel the line in, while a hard fish drags line back out whenever the marker is off the bar. The Catch Roller has already decided what is on the line, so the fight contains no luck and the player only earns the catch, with the fish bar following a pattern fixed by the plan's seed. The duel also runs the cast flow (roll, spend the lure, mark the pool used) and applies the result, because it is the part of the game where gear, level and lure choices finally matter.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Catch Roller, Scene Flow & Transitions, Input & Touch Controls, Gear & Stat Engine, Pool Spawner, Inventory & Currency, Lures, Fish & Pool Data, Difficulty Rating (indirect), Hats (provisional), Angler XP & Level (calls `award` and reads `get_level()`; soft until that Vertical Slice system is built), Fishdex (soft, provisional)`

## Overview

The Fishing Duel is the 30-second skill fight that follows the lure pick, and the part of the game the player actually plays. By the time it starts, the Catch Roller has already decided what is on the line (the species, quality and length, the start meters, how big and fast the fish bar is, and how hard the fish pulls back), so the duel contains no luck of its own: it lets the player earn the catch that was decided at the cast. The player holds one control (Space, the on-screen action button, or a touch anywhere outside the HUD buttons) to raise a marker up a vertical power bar, and releases it to let the marker fall, trying to keep the marker over the fish bar that moves along the same power bar. While the marker overlaps the fish bar, line is reeled in and the meters the fish has left fall; while it does not, a hard fish drags line back out. Meters at 0 before the 30 seconds run out lands the fish; the timer reaching 0 loses it. This system owns the fight and the cast flow around it: on the lure confirm it rolls the catch, then spends the lure and marks the pool used (a "No lure" cast still marks it); at the end it stores a landed fish, awards the XP (one `award` call per caught fish), and asks Scene Flow to leave the scene with `caught` or `escaped`. It owns no odds, rating, gear stat, price or screen layout: the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Fish & Pool Data, and the Lure Picker & Catch Result screens own those. Without it the game would have a world to walk and a pool to pick but nothing to play, and the gear, level and lure choices would have nowhere to matter.

## Detailed Design

### Core Rules

Constants and symbols in capitals or italics are defined in Formulas. All values for the fight itself (rates, sizes, meters, pull-back) come from the plan the Catch Roller returns and are never recomputed here.

**1. What it owns.** The **duel session**: the stage (States), the catch plan it rolled, the marker and fish-bar positions, the meters, the elapsed time and the outcome; and the cast flow (rules 3 to 5) and the end-of-duel application (rule 11). It owns no odds, rating rule, gear stat, price, inventory, pool, scene switch or screen layout: those belong to the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Fish & Pool Data, the Inventory, the Pool Spawner, Scene Flow and the Lure Picker & Catch Result screens. Its state is readable as a **read-only snapshot** (the state, the marker, the fish bar, the meters, the elapsed time, the outcome and the hooked fish's rating), and the steps of F1 to F4 are **pure functions**, so each can be tested alone.

**2. Entry.** Scene Flow accepts `enter_fishing(pool)` from Pool Interaction & Entry and, when the wipe-in ends, switches to Fishing mode with the lure picker declared as the entry modal (Scene Flow rule 4). The duel receives the pool record exactly as the Pool Spawner's `pool(id)` returned it, **including `id`**, which `mark_used` needs (amendment A7: Scene Flow rule 4 names only type and size). The session starts in Picking. **Every entry starts a new session**: the marker, the fish bar, the fish stream, the meters, the timer and the outcome are set afresh, and nothing is kept from an earlier duel. There is no cast animation and no wait for a bite in the MVP: the cast tick (rule 4) advances nothing (the timer stays 0.0), and the fight starts on the first running tick after the picker closes.

**3. Picking.** While Picking, the Lure Picker & Catch Result screen is open as a modal. It owns the choice (the lure list, the rating shown per lure, the stock counts, "No lure" always available) and reports one thing to the duel: the confirmed lure id, or "No lure". `back` at the picker is `leave_fishing(cancelled)`: nothing is rolled or spent and the pool stays (Scene Flow rule 5).

**4. The cast (one tick, in this order).** On the confirmed lure the duel does, in this order: (a) build the roll request (rule 5); (b) call `roll(request, seed)`, and if it fails nothing has been spent, the picker stays open and the failure is logged once; (c) call `consume_lure(id)`, skipped for "No lure", and if it refuses nothing else is done and the picker stays open with its counts refreshed; (d) call `mark_used(pool.id)`, **once per confirmed cast, "No lure" included**; (e) close the picker and enter Fighting. Rolling first means a failed roll costs nothing (Catch Roller rule 3). Spending the lure before marking the pool means a refused lure never costs the player the pool. If `mark_used` refuses after the lure is spent (it cannot happen while the world is frozen), the duel goes on and logs the failure once.

**5. The roll request.** The duel assembles it: the pool's type and size from the record; the lure's effects from the Lures table by id (all zero for "No lure"); the gear stats and the player power `P` from `compute(equipped ids, level)` (the equipped ids from the Inventory, the level from `get_level()` of Angler XP & Level, 1 until that Vertical Slice system is built); the worn hat's effects from the Inventory's Hat slot through Hats (0 until Hats exists, **provisional**); and a seed. How the seed is made is an architecture decision (Catch Roller Open Question 4). The plan is read-only here: the duel never edits it.

**6. The power bar.** The fight is played on one vertical power bar from 0 (bottom) to 1 (top). The **marker** has the size `s_m` (from the plan's gear block) and the **fish bar** has the size `s_f` (from the plan). Each is placed by its centre, clamped so that the whole marker or bar stays inside the bar.

**7. The marker.** Each tick, while `hold` is true the marker rises at `rise_rate`, otherwise it falls at `fall_rate` (bar lengths per second, from the plan's gear block). There is no momentum and no bounce; it stops at the ends. It starts at the bottom. `hold` is read once per tick and is the same for all of that tick's sub-steps (rule 10), and a one-frame tap counts as a whole tick of hold (Input publishes it for one frame).

**8. The fish bar.** It moves at the plan's fish-bar speed, along a path that depends **only on the plan's seed and the elapsed duel time**, never on the player and never on the marker. It starts in the middle of the bar, moves in a straight line to a target position, rests there for a dwell time, then moves to the next target. The two draws of a segment (the target, then the dwell) are taken when that segment begins, the first at the first Fighting sub-step. The targets and dwells come from a random stream seeded from the plan's seed and kept separate from the roll's three draws, so the same plan always gives the same pattern (the pattern also depends on the plan's fish-bar size and speed, so a replay test must fix the plan), and a change here can never change what was caught. The fight has no other random number (the seed itself is made before it, rule 5).

**9. Overlap and meters.** The marker and the fish bar **overlap** when their centres are no farther apart than half the sum of their sizes (touching counts). The **meters** `m` start at the plan's start meters `M0`. While the two overlap, `m` falls at `reel_speed`. While they do not, `m` rises at the fish's effective pull-back, **never above `M0`**, so the first seconds outside the bar cost nothing. A pull-back of 0 (Easy and Medium ratings) means the meters never rise.

**10. The end.** The timer starts at 0 on the first Fighting tick and advances by `duel_dt`, capped so that the fight lasts **exactly** `DUEL_TIME` (F3). Each tick is split into sub-steps of at most `MAX_SUBSTEP` (1/60 s), so a long frame plays like steady frames and the outcome does not depend on the frame rate. In each sub-step, in order: the marker moves, the fish bar moves, the overlap is tested, the meters change, the timer advances, and the end is checked. If `m` is at most 1e-9 the fish is **caught** (the tolerance keeps a catch that lands exactly on 0 from being lost to floating-point error); otherwise, if the timer has reached `DUEL_TIME`, the fish is **lost**. The catch is checked first, so landing the fish in the last sub-step counts, and the tick stops at the first sub-step that ends the fight. The duel uses only Scene Flow's `duel_dt` and `duel_running`, never its own delta: a pause, a modal or a transition freezes everything, and on resume the fight continues exactly where it stopped. After a pause `hold` is false until a fresh press (Input rule 4).

**11. Applying the result.** On the tick the outcome is known, **before** the result card opens, the duel applies it. Caught: `add_fish(species, quality)` (a `stack_full` refusal does not undo the catch: the XP still counts and the card says the cooler cannot carry it), and the duel calls `award(species_xp, quality_mult, rating_mult)` of Angler XP & Level **once**: it looks up the species' `xp`, the quality's `xp_mult` and the rating tier's `xp_mult` in Fish & Pool Data by the ids the plan carries (the plan holds ids and the rating, not XP) and passes them as three plain numbers (F8). It receives the record (`xp_gain`, `xp_applied`, `level_before`, `level_after`, `levels_gained`, `capped`) and puts `xp_gain`, `level_before`, `level_after`, `levels_gained` and `capped` into the card's result record, so the card shows `+N XP` and a level-up line when `levels_gained` is 1 or more; the XP is awarded **before** the card opens and nothing is awarded for a lost fight (amendment X2, 2026-11-17). The catch (species, quality, length) goes to the Fishdex, **provisional** until it exists; until Angler XP & Level is built (a Vertical Slice system) the award is skipped and the record has no XP fields. Lost: nothing is awarded. The duel then opens the result card (a modal owned by the Lure Picker & Catch Result screens) **on that same tick**, so from the outcome tick on a modal is open and Scene Flow ignores the pause key and a focus loss; the card shows the outcome banner for its first 0.5 s (a reveal the card owns, provisional, Visual/Audio) and may be dismissed at any time, because the outcome is already applied. Its dismissal, or `back`, calls `leave_fishing(outcome)` with `caught` or `escaped`.

**12. Give up.** The pause menu (opened by `back`, `menu` or focus loss: Scene Flow) offers Resume and Give up. Give up calls `leave_fishing(escaped)`: the lure and the pool are already spent, nothing is awarded and no result card is shown. The pause menu can open only while Fighting: the picker and, from the outcome tick, the result card are open modals, so Scene Flow ignores `menu(pause)` there, `back` at the picker is `cancelled` and `back` at the result card is its dismissal (Scene Flow), so Give up has no other state and can never follow a fish that was already credited. If Scene Flow refuses it, the fight stays frozen where it is.

**13. The rating shown.** During the fight the duel shows the **hooked fish's own rating** from the plan (which includes its quality), not the pool's rating from the island (Difficulty Rating Open Question 6).

**14. What it does not do.** It adds no luck of its own beyond the seeded fish bar, never computes a rating, a table or a stat, writes to the Inventory only through `consume_lure` and `add_fish` and to the Pool Spawner only through `mark_used`, never touches the island, never saves (a duel is not saved), and never draws the picker, the result card or the pause menu.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Idle | Not in the fishing scene | Start; or `leave_fishing` is accepted | The fishing scene opens (to Picking) |
| Picking | The lure picker is open; nothing rolled or spent | The wipe-in of `enter_fishing` ends | A lure is confirmed and the cast succeeds (to Fighting); or `back` (to Idle through `leave_fishing(cancelled)`) |
| Fighting | The 30 s fight; the marker, fish bar, meters and timer run while `duel_running` | The cast succeeds | The fish is caught or lost (to Resolved); or Give up (to Idle through `leave_fishing(escaped)`) |
| Resolved | The outcome is applied and the result card is open (its first 0.5 s is a reveal the card owns) | Caught or lost | The card is dismissed and `leave_fishing(outcome)` is accepted (to Idle) |

A pause is not a state: while the pause menu, a modal or a transition is open, `duel_running` is false and Fighting is frozen, not left.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Scene Flow, Input, the Pool Spawner and the Inventory, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Scene Flow & Transitions | Called by, calls and reads | Receives the pool on `enter_fishing`; declares the picker as the entry modal; calls `leave_fishing(outcome)`; reads `duel_running` and `duel_dt` | Scene Flow defines the entry, exit and flags |
| Pool Interaction & Entry | Is handed a pool by (through Scene Flow) | The pool record, including its id | Pool Interaction defines the record |
| Pool Spawner | Calls | `mark_used(pool.id)` once per confirmed cast | Spawner owns the pools |
| Catch Roller | Calls | `roll(request, seed)`, the catch plan | Catch Roller owns the plan |
| Gear & Stat Engine | Calls | `compute(equipped ids, level)` for the gear stats and `P` | Gear defines them |
| Inventory & Currency | Reads and calls | The equipped ids and the Hat slot; `consume_lure(id)`; `add_fish(species, quality)` | Inventory owns the stock and the cooler |
| Lures | Reads | The chosen lure's effects, for the request | Lures defines them |
| Hats (provisional) | Reads | The worn hat's effects, 0 until Hats exists | Hats will define them |
| Angler XP & Level | Reads and calls | `get_level()` for `compute` (1 until it is built); `award(species_xp, quality_mult, rating_mult)` once per caught fish, and its record (`xp_gain`, `level_before`, `level_after`, `levels_gained`, `capped`) goes into the card's result record | Angler XP & Level owns the reward, the rounding, the level and the cap; the duel owns the call site and the order (award before the card) |
| Fishdex (provisional) | Calls | The caught species, quality and length | Fishdex will own its records |
| Fish & Pool Data | Reads | The species `xp`, the quality and rating tier `xp_mult`, looked up by the ids the plan carries | Fish & Pool Data defines the tables |
| Difficulty Rating | Indirect | The rating inside the plan; the picker calls `rate_pool_for_lures` | Difficulty Rating owns the rating |
| Input & Touch Controls | Reads | `hold` in the Duel context; `back` and `menu` open the pause menu | Input defines the signals |
| Lure Picker & Catch Result | Drives | The picker as the entry modal and the result card; they report the confirmed lure | The screens own layout and flow |
| World Clock | None in the MVP | The brief puts day and night tint out of scope, so the duel has no sky from the clock | — |

> **→ becomes an ADR**: how the seed is made and the fish-bar stream is kept apart from the roll's draws, whether the duel is a node or a plain object, and how the picker and the card report to it are architecture decisions (`/architecture-decision`).

## Formulas

*`systems-designer` proposed these formulas and boundary-tested them; the worked examples were re-derived in the main session. Tick rate: **NOT FOUND** in any GDD (Input says "once per physics frame", Scene Flow says "frame"). The duel is written so that sub-steps make its outcome independent of the rate; which loop runs it is an architecture decision.*

### Constants

| Constant | Value | Safe range | Source | Affects |
|---|---|---|---|---|
| `DUEL_TIME` (T) | 30 s (provisional) | 26–40 (F6) | duel data file (registry `duel_time`) | The limit of a fight |
| `MAX_SUBSTEP` | 1/60 s | 1/120–1/30 | duel data file | Time resolution of the overlap test |
| `FISH_MIN_STEP` | 0.15 bar lengths | 0.05–0.20 | duel data file | The smallest move of the fish bar |
| `DWELL_MIN` / `DWELL_MAX` | 0.4 s / 1.2 s | 0.2–0.8 / 0.8–2.0 | duel data file | How long the fish bar rests at a target |
| `MAX_FRAME_DT` | 0.1 s | fixed | Scene Flow (registry `max_frame_dt`) | The largest `duel_dt` of one tick |
| `METER_FLOOR` | 3 m | fixed | Catch Roller (registry `meter_floor`) | The smallest start meters |

All fight values (`rise_rate`, `fall_rate`, `reel_speed`, `s_m`, `s_f`, bar speed, `M0`, pull-back) come from the plan and are owned by the Gear & Stat Engine and the Catch Roller.

### F1. Marker step

The marker_step formula is defined as:

`c_m' = clamp(c_m + (hold ? rise_rate : −fall_rate) × h, s_m/2, 1 − s_m/2)`, with `c_m(0) = s_m/2` (the bottom).

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| c_m | float | s_m/2 to 1 − s_m/2 | calculated | The marker centre |
| s_m | float | 0.10–0.30 | plan, gear block (`marker_size`) | The marker size, as a fraction of the bar |
| hold | bool | true, false | Input, read once per tick | Whether the control is held |
| rise_rate, fall_rate | float | 0.75–1.5, 0.60–1.2 | plan, gear block | Bar lengths per second up and down |
| h | float s | 0 to `MAX_SUBSTEP` | F3 | The sub-step time |

**Output Range:** always within [s_m/2, 1 − s_m/2]; the largest move of one sub-step is 1.5/60 = 0.025. **Example:** the starter set (rise 0.75, s_m 0.10), c_m 0.50, hold, h = 1/60: 0.5125. From 0.93 with hold over a whole 0.1 s: 1.005, clamped to 0.95. **Boundaries:** h = 0 leaves the marker unchanged; s_m ≤ 0.30 keeps the clamp bounds ordered. With no momentum, the hold duty that keeps the marker still is fall/(rise + fall) = 0.444 for the starter and the tier-4 set alike (testable form: at the starter stats the pattern "hold 6 ticks of 1/60, release 9 ticks", about 4 Hz, moves the marker +0.075 then −0.090 per cycle, a net −0.015 and a peak-to-peak of 0.090, against the 0.22 starter-Pike window).

### F2. Fish bar path

The fish_bar_path formula is defined as:

`lo = s_f/2` · `hi = 1 − s_f/2` · `D = min(FISH_MIN_STEP, (hi − lo)/2)` · `left = max(0, c − D − lo)` · `right = max(0, hi − (c + D))` · `x = u_t × (left + right)` · `target = (x < left) ? lo + x : (c + D) + (x − left)` · `travel = |target − c| / bar_speed` · `dwell = DWELL_MIN + u_d × (DWELL_MAX − DWELL_MIN)`

A segment k starts at time `t_k` and lasts `travel_k + dwell_k`. During it, `c_f(t) = c_k ± min(bar_speed × (t − t_k), |target − c_k|)`. The path starts at `c_0 = 0.5`, `t_0 = 0`, and moves first.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| s_f | float | 0.05–0.60 | plan | The fish bar size |
| bar_speed | float | at least 0.08 (the roller's floor, 0.2 × 0.4); 0.20–0.55 before any slow | plan | Bar lengths per second |
| lo, hi | float | 0.025–0.30, 0.70–0.975 | calculated | The reachable centres |
| c, target | float | lo to hi | calculated | The current and the next centre |
| u_t, u_d | float | 0 to below 1 | the fish stream | The target draw and the dwell draw |
| FISH_MIN_STEP, DWELL_MIN, DWELL_MAX | float | see Constants | duel data file | Step and rest |
| t | float s | 0–`DUEL_TIME` | duel timer | Elapsed duel time |

**Draws.** The fish stream is its own random stream, seeded from `plan.seed` with a fixed salt (how the seed is made is an ADR), apart from the roll's three draws. Each segment uses exactly two draws, in the order `u_t`, then `u_d`, with no rejection loop, so the draw count never depends on the geometry. The position is worked out from the elapsed time, so the path is the same at every frame rate; while `duel_dt` is 0 the time does not advance and the pattern freezes. A segment lasts at least 0.15/0.55 + 0.4 = 0.67 s, so at most 45 segments (90 draws) fit in a fight.

**Output Range:** `target` is within [lo, hi] and at least D from `c`; `c_f` is within [lo, hi]. **Example:** a Normal Pike at the starter gear (s_f 0.12, speed 0.20): lo 0.06, hi 0.94, c 0.5, D 0.15, left 0.29, right 0.29. With u_t 0.8, x = 0.464 ≥ left, so target = 0.65 + 0.174 = 0.824; travel = 0.324/0.20 = 1.62 s; u_d 0.5 gives a dwell of 0.8 s. At t = 1.0 the bar is at 0.70. **Boundaries:** s_f 0.05 gives a range of 0.95; s_f 0.60 gives a range of 0.40 with D 0.15 (the cap of D at half the range is active only for s_f above 0.70, outside designed data, and keeps the reachable length above 0 there). A zero `bar_speed` would divide by zero; the roller keeps it at 0.08 or above and the duel's plan check asserts it. The longest single travel is about 12 s ((0.975 − 0.025)/0.08 at s_f 0.05 and the floor speed).

### F3. Overlap and the tick

The overlap formula is defined as:

`overlap = |c_m' − c_f(t')| ≤ (s_m + s_f)/2 + 1e-9`

**Tick order.** For a tick with `duel_dt` and `hold`: (1) `dt_eff = min(duel_dt, DUEL_TIME − t)`, so the fight lasts exactly `DUEL_TIME`; (2) `n = max(1, ceil(dt_eff / MAX_SUBSTEP − 1e-9))` sub-steps of `h = dt_eff / n`; (3) in each sub-step: the marker (F1), the fish bar at `t + h` (F2), the overlap, the meters (F4), `t = t + h`, the end check (F4); stop at the first sub-step that ends the fight. `hold` is the same for all sub-steps of the tick.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| c_m', c_f | float | 0–1 | F1, F2 | The centres at the end of the sub-step |
| s_m, s_f | float | 0.10–0.30, 0.05–0.60 | plan | The sizes |
| duel_dt | float s | 0 to `MAX_FRAME_DT` | Scene Flow | The time of the tick |
| n, h | int, float s | 1–6, 0 to 1/60 | calculated | Sub-steps and their length |

**Output Range:** `overlap` is a bool. At 60 Hz n is 1; a 0.1 s frame gives n = 6. **Example:** starter marker (s_m 0.10) and a Pike bar (s_f 0.12): the half-sum is 0.11. The marker at 0.60 and the bar at 0.72: 0.12 ≤ 0.11 is false. The bar at 0.70: 0.10 ≤ 0.11, so they overlap. (The full window, s_m + s_f = 0.22, is the "overlap window" of the Gear GDD.) **Boundaries:** touching counts, and the 1e-9 tolerance fixes the floating-point case. s_m 0.30 with s_f 0.60: the farthest centres are 0.55 apart against a half-sum of 0.45, so overlap is never always true. `duel_dt` 0 changes nothing.

### F4. Meters and the end

The meters formula is defined as:

`m' = overlap ? max(0, m − V × h) : min(M0, m + pb_eff × h)` · `caught = (m' ≤ 1e-9)` · `lost = (not caught) and (t' ≥ DUEL_TIME − 1e-9)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| m, M0 | float m | M0 3–55; m 0 to M0 | plan (`start_meters`) | The meters now and at the start |
| V | float m/s | 2.5–6.0 | plan, gear block (`reel_speed`) | The reel speed |
| pb_eff | float m/s | 0–4.0 (0 for Easy and Medium) | plan | The effective pull-back |
| h | float s | 0 to 1/60 | F3 | The sub-step time |
| t' | float s | 0–`DUEL_TIME` | duel timer | The elapsed time after this sub-step |

**Output Range:** `m` stays within [0, M0]; the most reeled in one tick is 6.0 × 0.1 = 0.6 m, the most dragged out 4.0 × 0.1 = 0.4 m. **Example:** a Pike at the starter set with m = 29 and M0 = 30, 0.5 s off the bar: 29 + 4.0 × 0.5 = 31, capped to 30. **Boundaries:** M0 = 3 with V = 6.0 is caught after 0.5 s in the bar; `pb_eff` 0 means the meters never rise; M0 is at least 3, so a fight never starts already caught; nothing goes negative, infinite or divided by zero. Caught is tested first, and the tick stops at the first ending sub-step, so a fish cannot un-catch itself.

### F5. Required in-bar fraction

The required_in_bar_fraction formula is defined as:

`f_hi = (M0/T + pb_eff) / (V + pb_eff)` and `f_lo = M0 / (V × T)`

The real requirement lies in [f_lo, f_hi]: for `pb_eff` 0 they are equal; with pull-back, the free time out of the bar while `m = M0` (the start) pulls the requirement below `f_hi`. This restates and reconciles Fish & Pool Data F3, whose `f_req` is the upper form.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| M0, V, pb_eff | | as F4 | plan | |
| T | float s | 30 (safe 26–40, F6) | `DUEL_TIME` | The limit of the fight |
| f | float | 0 to below 1 | calculated | The fraction of T the marker must overlap |

**Output Range:** over designed data (M0 ≤ 55, T = 30, V ≥ 2.5) `f_hi` peaks at 0.897 and never reaches 1; it would exceed 1 only if M0 > V × T. **Boundaries:** V + pb_eff ≥ 2.5, so no division by zero; `pb_eff` → ∞ makes f → 1.

**Winnability (Normal quality, No lure, `T` = 30):**

| Gear | Fish (rating, pb_eff) | M0 | Required f | In-bar seconds | Verdict |
|---|---|---|---|---|---|
| Starter, V 2.5 | Minnow (Easy, 0) | 6–12 | 0.080–0.160 | 2.4–4.8 | Winnable by skill, 25 s spare |
| Starter, V 2.5 | Perch (Medium, 0) | 15–30 | 0.20–0.40 | 6–12 | Winnable by skill, 18–24 s spare |
| Starter, V 2.5 | Pike (Super hard, 4.0) | 30–55 | f_hi 0.769–0.897 (f_lo 0.40–0.73) | 23.1–26.9 | Just winnable, expert only |
| Tier-4 set, V 4.6, line 0.15 | Minnow (Easy, 0) | 5.1–10.2 | 0.037–0.074 | 1.1–2.2 | Trivial |
| Tier-4 set | Perch (Easy, 0) | 12.75–25.5 | 0.092–0.185 | 2.8–5.5 | Winnable by skill |
| Tier-4 set | Pike (Medium, 0) | 25.5–46.75 | 0.185–0.339 | 5.5–10.2 | Winnable by skill |

At the starter gear a Normal Pike is won with 80% in-bar time up to M0 about 36 m, with 85% up to about 45.8 m and with 90% up to about 55.5 m (every Pike): about 24%, 63% and 100% of Pikes with M0 uniform over 30–55. These skill shares are an assumption for the playtest (Open Questions). The rating-ratio-1.25 step (pull-back factor 0 to 1.0) costs 10 to 23 points of in-bar time (starter stats, Pike: 0.40–0.733 at Medium, 0.634–0.837 at Hard; tier-4 stats: 0.185–0.339 and 0.304–0.435) and never makes a fish unwinnable; the harsh edge is Super hard at the starter gear. The tier-4 Minnow and Perch are nearly trivial, which is a balance flag for the Gear and Fish & Pool Data owners.

### F6. DUEL_TIME

`T` = 30 s. **Check:** the largest in-bar time any designed fish needs at 100% is 12 s (a starter Perch at M0 = 30) or 10.2 s (a tier-4 Pike); the 40% outside-allowance rule on a starter Perch gives `T ≥ 30/(0.6 × 2.5) = 20 s`. **But F5's `f_hi` for the starter Pike at M0 55 is 1.0385 at T = 20 (unwinnable), and exceeds 1 for any T below M0/V = 22 s**, so the safe range starts higher: at T = 26 `f_hi` is 0.941, at T = 30 it is 0.897. The safe range is therefore **26–40 s**, and the data load must fail a `DUEL_TIME` for which `f_hi` over the largest M0, the smallest V and the largest `pb_eff` reaches 1. 30 s is a limit, not a typical length: Easy fish end in about 4–7 s at 70% in-bar time, a starter Pike at 90% in-bar time takes about 16–30 s.

### F7. Timestep

The max_relative_displacement formula is defined as:

`Δ = (max(rise_rate, fall_rate) + bar_speed) × h`; an overlap can be skipped only if `Δ > s_m + s_f`.

**Output Range:** with `h` ≤ 1/60 and designed data, `Δ` ≤ (1.5 + 0.55)/60 = 0.034, far below the smallest window (0.15), so no overlap is skipped. **Example:** a 0.1 s frame without sub-steps: starter set against a Perfect Pike (window 0.10 + 0.084 = 0.184): Δ = (0.75 + 0.20) × 0.1 = 0.095, still safe, but the error is one tick (0.1 s) per entry or exit of the bar; sub-steps of 1/60 s bring it to 0.017 s and make a hitch frame play like steady frames. The duel must tick from the loop that publishes Input's `hold` (ADR).

### F8. XP inputs

The xp_inputs formula is defined as:

`inputs = (species.xp, quality.xp_mult, rating.xp_mult)`, passed as three plain numbers to `award`; the reward `xp_gain = max(1, floor((species.xp × quality.xp_mult) × rating.xp_mult + 0.5 + XP_ROUND_EPS))` is owned by Angler XP & Level (its F1) and returned in the record.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| species.xp | int | 10, 30, 80 | Fish & Pool Data, by the plan's species id | The species' base |
| quality.xp_mult | float | 1.0–2.0 | Fish & Pool Data, by the plan's quality id | The quality's multiplier |
| rating.xp_mult | float | 1.0–1.6 | Fish & Pool Data, by the plan's rating tier id | The hooked fish's rating tier multiplier |

**Output Range:** the product spans 10 (a Normal Easy Minnow) to 256 (a Perfect Super hard Pike, which exists only at starter gear); all three are above 0, so nothing is degenerate. Rounding is done by Angler XP & Level (half rounds up, minimum 1), so `xp_gain` is a whole number from 10 to 256 with today's data.

## Edge Cases

*`systems-designer` was not consulted for Edge Cases: Lean mode. Review manually before production.*

"Logged once" means one log entry for one episode of the condition; the entry is armed again when the condition clears.

**The cast**

- **If `roll` fails** (`not_ready`, `invalid_*`), **or the plan breaks a range the fight depends on** (any value that is not finite; `rise_rate`, `fall_rate`, `reel_speed` or `bar_speed` of 0 or less; `s_m` outside 0 to 0.30; `s_f` outside 0.05 to 0.60; `pb_eff` below 0; `M0` below `METER_FLOOR`): nothing has been spent, the picker stays open, and the failure is logged once. The plan is checked before `consume_lure`; the duel revalidates it because F1's clamp bounds and F2's division rely on these ranges.
- **If the confirmed lure id is not in the Lures table**: the cast is refused before the roll, nothing is spent, the picker stays open, and the failure is logged once.
- **If `consume_lure` refuses** (the stock changed): nothing else is done, the picker stays open with its counts refreshed, and `mark_used` is not called.
- **If `mark_used` refuses after the lure was spent** (`unknown_pool`, `already_used`, `not_live`; it cannot happen while the world is frozen): the duel goes on, the failure is logged once, and the pool is left as it is.
- **If the pool record handed over has no id** (amendment A7 not applied): the cast is refused before the roll, the duel calls `leave_fishing(cancelled)` and the failure is logged once. Nothing is spent.
- **If the player confirms "No lure"**: the request uses all-zero lure effects, `consume_lure` is not called, and `mark_used` is still called: a cast is spent by casting, not by the lure.
- **If the confirm is pressed twice in the same frame**: Input coalesces them, and the second has no modal to act on after the picker closes.
- **If the player backs out of the picker**: `leave_fishing(cancelled)`; nothing is rolled or spent, and Pool Interaction offers the pool again after its cooldown.

**The fight**

- **If the marker and the fish bar never overlap before the timer ends**: the fish is lost at `DUEL_TIME`; with `pb_eff` 0 the meters never rose, with `pb_eff` above 0 they sat at `M0`.
- **If the meters reach 0 and the timer reaches `DUEL_TIME` in the same sub-step**: caught (F4 tests it first).
- **If `duel_dt` is 0, negative, or not a finite number**: no sub-step runs and nothing changes; a non-finite value is logged once.
- **If `duel_dt` is above `MAX_FRAME_DT`** (Scene Flow clamps it, so it should not happen): the duel does not clamp it again and plays it as given, in sub-steps (F3).
- **If a pause, a modal or a transition opens during the fight**: `duel_running` is false, so nothing advances; on resume the fight continues exactly where it stopped, and `hold` stays false until a fresh press.
- **If the window loses focus in the frame the fight would end**: Scene Flow opens the pause menu first and the duel does not run that tick (Scene Flow AC-09); the end is found by the sub-step that produces it, after Resume.
- **If a frame is long (up to 0.1 s)**: the tick is split into sub-steps (F3), so the outcome equals that of steady frames, except that `hold` is the same for the whole tick; a one-frame tap on such a frame moves the marker up to 0.075 at the starter pole instead of 0.0125. This is accepted.
- **If the fish bar is as large as it can be (0.60)**: it still moves (range 0.40, step capped at half of it, F2) and the player still has to follow it.
- **If a second `hold` source starts while one is already held**: Input publishes one level signal; the duel sees only `hold`.

**The end**

- **If the fish is landed and `add_fish` answers `stack_full`**: the catch still counts, the XP award and the Fishdex record are still made, and the result card says the cooler cannot carry it.
- **If `add_fish` refuses for any other reason**: the failure is logged once, the XP award is still made, and the card shows the catch as not stored.
- **If Angler XP & Level is not built yet** (it is a Vertical Slice system, so in the first playable): the `award` call is skipped, the level passed to `compute` is 1, the result record has no XP fields and the card shows no XP line; once it exists the call is always made. **If the Fishdex does not exist yet**: its call is skipped and nothing is recorded.
- **If `award` returns an error** (`invalid_award` or `not_ready`): the failure is logged once, nothing is awarded, the result record has no XP fields and the card shows no XP line; the catch is still stored. Valid tables cannot produce `invalid_award`, so this is a data or boot fault, not a play case.
- **If one award crosses several levels or reaches the cap**: the record's `levels_gained` and `capped` go to the card as they are; the duel does not interpret them, and the card shows one level-up line for the final level.
- **If the fish is lost** (the timer, or Give up): nothing is awarded and the lure and the pool stay spent; the timer path shows the result card with what got away (**provisional**), Give up shows no card.
- **If Give up is chosen**: `leave_fishing(escaped)` is called at once; no outcome is applied and no card is shown.
- **If `menu(pause)`, `back` or a focus loss arrives in the card's first 0.5 s reveal**: the card is already an open modal, so the pause key and the focus loss are ignored (Scene Flow), and `back` is a dismissal that calls `leave_fishing(outcome)` with the outcome already applied; Give up can never be reached after the outcome tick.
- **If the card is dismissed twice**: Scene Flow refuses the second as `transition_running`; nothing else happens.
- **If `leave_fishing` is refused** (`transition_running`, `wrong_state`): the card stays open and the dismissal is not repeated; `wrong_state` is logged once.
- **If the game is closed or reloaded mid-duel**: a duel is not saved, so the island starts again from the last save; whether a spent lure is refunded is open (Open Questions).

**Boundaries of the design**

- **If the player holds the control for the whole fight**: the marker sits at the top, and the fish bar overlaps it only when it is near the top; the meters follow F4. Holding or never holding does not win by itself.
- **If a Perfect, Super hard Pike is hooked at the starter gear** (the hardest fish that can exist): its requirement is at most `f_hi` 0.897 for M0 55 (F5), which is a design intent of Fish & Pool Data, not a bug.
- **If the plan holds a pull-back of 0**: the meters never rise, so the only way to lose is the timer.
- **If the same plan is played twice**: the fish bar follows the same path, but the result differs with the player's input.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Catch Roller | Hard | `roll(request, seed)` and the plan | Designed |
| Scene Flow & Transitions | Hard | `enter_fishing(pool)`, the entry modal, `leave_fishing(outcome)`, `duel_running`, `duel_dt` | Designed (amendment A7) |
| Input & Touch Controls | Hard | `hold`, `back` and `menu` in the Duel context | Designed |
| Gear & Stat Engine | Hard | `compute(equipped ids, level)` for the request | Designed |
| Pool Spawner | Hard | `mark_used(pool.id)` | Designed |
| Inventory & Currency | Hard | The equipped ids, the Hat slot, `consume_lure`, `add_fish` | Designed |
| Lures | Hard | The chosen lure's effects, for the request | Designed |
| Fish & Pool Data | Hard | The species `xp`, the quality and rating tier `xp_mult`, looked up by the plan's ids | Designed |
| Difficulty Rating | Indirect | The hooked fish's rating, carried in the plan | Designed |
| Hats | Data contract (provisional) | The worn hat's effects, 0 by default | Not designed |
| Angler XP & Level | Soft until built (then the award runs on every catch) | `get_level()` for `compute` (1 until it is built); `award` with the three XP inputs, and its record | Designed (amendment X2 applied 2026-11-17) |
| Fishdex | Soft (provisional) | The caught species, quality and length | Not designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Lure Picker & Catch Result | Hard | The entry modal and the result card are driven by the duel; the confirmed lure is reported to it; the card shows the outcome | Not designed |
| Angler XP & Level | Soft | The three XP inputs of a catch (the `award` call) | Designed |
| Fishdex | Soft | The caught species, quality and length | Not designed |
| Pool Interaction & Entry | Data contract | It hands the pool over and relies on the duel to mark it used | Designed (its rule 10, AC-40 and AC-43) |

**Amendments to designed GDDs (to apply; none applied yet):**

- **A7, Scene Flow** (rule 4): the hand-over names the pool's "type and size"; it must pass the whole pool record, including `id`, because the duel needs the id for `mark_used`. Pool Interaction already passes the record.
- **A8, Systems index** (row 9): the Fishing Duel does not depend on World Clock in the MVP (the brief puts day and night tint out of scope), so drop that soft dependency; add Pool Spawner, Inventory & Currency and Lures, which the duel calls directly; World Clock's own GDD lists a soft duel dependency to pick the sky and should drop it.
- **A9, Catch Roller**: Open Question 6 (when pull-back acts) is resolved here (only while the marker is off the fish bar), and Open Question 10 (the order on confirm) is resolved here (roll, then `consume_lure`, then `mark_used`).
- **A10, Lures rule 7 and Inventory AC-57**: they say the picker's confirm spends the lure; the **duel** calls `consume_lure`, after the roll, when the picker reports the confirmed lure.
- **A11, Fish & Pool Data F3**: its `f_req` is the upper form of the requirement; Formulas F5 here gives the interval [f_lo, f_hi] and the winnability table.
- **A12, Gear & Stat Engine** (the note on the "overlap window" 0.22): it is the full width `s_m + s_f`; the overlap test here uses the half-sum of the centres' distance.
- **A13, Input & Touch Controls** (Dependencies and Interactions rows): they list `hold` and `back` as what the duel reads in the Duel context; it also reads `menu(pause)`.
- **X2, Angler XP & Level (applied 2026-11-17):** rule 11, F8, the edge cases, the dependency rows, AC-53 and Open Question 9 here now make the `award` call and the XP and level fields of the card's result record part of the duel; the card's own line for them is amendment X4 of the XP GDD, not yet applied.
- **A15, Fishing Duel HUD UX spec decisions (applied 2026-11-29, `design/ux/fishing-duel-hud.md` Open Question 7).** Applied here: no scale pop on the timer; the result card owns the outcome and the duel draws no banner or catch flash; the duel hides its readouts on the outcome tick; species and stars shown from the start; the hold cue (the action button's pressed look plus the marker chevrons); the pool name in the right panel. Closes Open Questions 8, 16 and 17. The spec also lists Open Question 7, but that question (keyboard access to Give up) does not match these decisions and stays open.
- **A14, Lure Picker & Catch Result GDD, when designed:** the result card is opened by the duel on the outcome tick and owns a 0.5 s reveal (it can be dismissed at any time); the picker reports the confirmed lure and the duel closes it.

## Visual/Audio Requirements

*Drafted from `art-director`'s proposal. No art bible exists yet, so the principles below are assumed; review them against the bible once it exists (palette, font and size ladder, outline weight, the pip, chevron and ripple shapes, the motion rates, and consistency with the picker, the card and the pause menu). Everything is code-drawn for the MVP, readable at the 180 × 320 view with integer pixel positions, and **all animation runs on duel time**, so it freezes with `duel_running`.*

**Layout (a starting proposal for the duel HUD UX spec).** A top strip (y 0 to 32) with the species name, the rating badge (tier word on the tier colour plus 1 to 4 pips for Easy to Super hard) and the timer in 16 px digits; Scene Flow's pause button is reserved at the top right and nothing sits within 6 px of it. The **power bar** is 24 px wide and 240 px tall (one bar length = 240 px) in the left third, away from the right thumb's resting place, on a dark opaque panel. A right panel holds the pool name (with an optional shape per pool type) at the top, then the meters gauge (full at M0, draining to 0, with the number in 12 px digits) and a status word (decision 2026-11-28, `design/ux/fishing-duel-hud.md`; amendment A15). The **action button** is the one Input defines (reel glyph, Input rule 5), and it also shows the held state (pressed shifts it down 2 px and inverts it) together with the chevrons inside the marker; before the first press a "HOLD TO REEL" hint pulses at 1 Hz in the water view below the panel and is removed at the first press. Touching anywhere outside the HUD buttons is still the hold.

**Feedback per event.**
- **The marker** is a hollow 2 px bracket (32 px wide, 4 px wider than the bar on each side, `s_m × 240` tall) that moves 1:1 with the centre, rounded to whole pixels, with no tween and no trail; chevrons inside it show while held. The **fish bar** is a solid rectangle (12 to 144 px tall) with a small fish glyph; a solid fish inside a hollow marker reads as "caught on the line".
- **Overlap (reeling):** the overlapped part of the marker fills solid, the line is taut, the gauge ticks down with chevrons marching toward the rod (steps of 2 px per 0.5 s, not a flash), and the status word reads REELING.
- **Off the bar with the meters rising (dragged out):** the marker stays hollow, the line sags into a 3 px curve, the gauge refills with chevrons marching away, and the status word reads SLIPPING with a "+" by the number. The visual layer detects it from the meters increasing between ticks, so it needs no pull-back value.
- **Off the bar with nothing happening** (pull-back 0, or the meters pinned at M0 in the free seconds): the status word reads STEADY, the line is straight, and there is no chevron and no warning tint. A danger cue is never shown while the meters are pinned at M0, so the free start reads as safe, not broken.
- **Low meters** (under 20% of M0): the last gauge segment gets a 1 px highlight, with no flashing.
- **The timer:** white above 10 s; amber with a 1 px underline at 10 s or less; at 5 s or less a 2 px box around the digits and one frame of inverted digits once a second, with no scale pop (decision 2026-11-28, amendment A15). A 4 px time bar across the width drains left to right, and its last 10 s are hatched, not only recoloured.
- **The outcome:** the result card owns the outcome. The duel draws no banner and no catch flash, and no fish-glyph flash or desaturation. On the outcome tick the duel hides its readouts (top strip, time bar, power bar, readout panel and hold hint) and keeps only the frozen backdrop and line under the card. The result is applied on the tick it is known and the card opens on that same tick (rule 11); the card shows the banner for a **0.5 s reveal** that it owns, and it can be dismissed at any time (decisions 2026-11-28 and 2026-11-29, `design/ux/fishing-duel-hud.md` and `design/ux/catch-result-card.md`; amendment A15).
- **A pause, a hitch or a modal:** the whole screen holds still, with no tween across a `duel_dt` of 0 and the pulses and ripples frozen; after a resume the action button shows unpressed until a fresh press.

**Backdrop.** One static water scene drawn once into a layer: a neutral dark band at the top (no sky from the clock) and four flat water bands in the pool type's colour at 25 to 35% saturation, stepped darker with depth, with 1 px lighter dashes. The only animation is two or three ripple rings in the pool's ripple colour at under 1 Hz behind the line. The pool tint never carries identity alone: the pool name is shown, and optionally a shape per type (silver_shoal one ring, reed_pool three reed strokes, deep_pool two rings, moonlit_pool a crescent dot). All HUD text and the gauge sit on opaque dark panels, and the backdrop is always darker than every HUD element. Budget: about 40 rectangles and lines for the static layer, plus the rings.

**Principles (assumed).** Integer positions, no scaling or rotation; a fixed palette of about 16 neutrals and UI colours plus the 4 pool tints and the 4 badge colours (which Fish & Pool Data fixes); value order from the marker and fish bar, then the meters and status, then the timer, then the backdrop; a 1 px dark outline on every HUD shape and every word on a dark plate; semantic colour always reinforced by text, shape or pattern.

**Accessibility.** Text contrast at least 4.5:1 against its plate, the marker frame and fish bar at least 3:1 against the bar panel (the yellow and orange badges need dark text). Every state has a non-colour cue: the tier word and pips, solid against hollow marker with taut against sagging line and chevron direction and the status word for reeling against slipping, the box, hatching and inverted digits for the timer, the name and ripple shape for the pool. Nothing flickers above 2 Hz (the limit is 3 Hz), there are no full-screen flashes and no catch flash, and the Reduce flashing setting makes the hold hint solid, the chevrons and ripples static and the timer inversion steady from 5 s. Minimum text height is 7 px for secondary text and 8 px for primary labels, with 12 to 16 px digits for the meters and timer.

**Audio.** None is in the MVP (the brief). The cue moments for a later pass: hold start and release, entering and leaving the bar, the drag-out start, low meters, the ticks of the last 5 s, the catch, and the loss.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:fishing-duel` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

*Reference: the fishing-bar minigame of Stardew Valley, which the brief names; the duel keeps the bar and the catch-the-fish idea and drops the bounce.*

- **The marker answers the thumb on the same frame.** There is no momentum and no bounce: hold and it rises, let go and it falls, and a tap is a small, exact move (0.0125 of the bar at 60 Hz). At the starter pole the marker crosses the bar in 1.33 s going up and 1.67 s going down, and both rates are above the fastest fish bar (0.55 bar lengths per second), so the marker can always keep up with a fish bar while it travels.
- **The fish can be read and learned.** It does not jitter: it travels in straight lines to a target and rests there, so the player sees where it is going and has the rest to settle on it. A Minnow darts and rests, a Pike drifts slowly.
- **The first seconds are free.** While the meters are full the fish cannot drag line out, so a late start or a miss at the beginning costs nothing; pressure appears only after the player has reeled in some line and then loses the fish.
- **Pressure is readable.** Meters falling is line coming in, meters rising is the fish pulling it out, and a hard fish pulls only while the marker is off the bar, so the player's own mistake is what the pressure punishes.
- **The last tick counts.** Landing the fish in the final sub-step beats the clock, and the timer never overshoots 30 s.
- **A pause is a pause, and a hitch is not a punishment.** Nothing advances while the pause menu or a modal is open, and a long frame plays like steady frames.
- **One thumb.** A touch anywhere outside the HUD buttons is the hold; no precise target is needed.
- **Losing is quick and clear.** There is no game over: the fish gets away, the lure is spent, and the card says what it was (provisional).
- **Fights are short.** An Easy fish ends in about 4 to 7 s, a hard Pike can use the full 30 s; with the picker and the card a whole cast fits the brief's "short 1 to 2 minute skill duels".

All of this is checked in play on a phone, and the marker's rates and size, `DUEL_TIME`, the dwell range and `FISH_MIN_STEP` are tuned in data (Open Questions 3).

## UI Requirements

This system owns the **content** of the duel screen; the layout belongs to the duel HUD UX spec. The picker and the result card belong to the Lure Picker & Catch Result screens, and the pause menu to Scene Flow.

- **Contents.** The power bar with the marker and the fish bar; the meters (a number in metres and a bar); the timer in seconds; the hooked fish's rating badge (the tier word and colour, never colour alone); the fish's species name and quality stars (shown from the start of the fight, Open Questions 8, resolved 2026-11-29).
- **Input.** A touch anywhere outside the HUD buttons, Space, or the action button is `hold`; the action button shows the reel glyph in the Duel context (Input rule 5). A HUD pause button publishes `menu` (Input), which opens Scene Flow's pause menu.
- **Readable at 180 × 320** and playable one-handed, with the power bar clear of the thumb's resting place.
- **No messages during the fight.** A refusal at the cast keeps the picker open (the picker owns its message); the fight itself shows no text beyond the HUD.

> **📌 UX Flag — Fishing Duel**: This system has UI requirements. In Phase 4 (Pre-Production), run `/ux-design` to create a UX spec for the duel HUD (`design/ux/fishing-duel-hud.md`) **before** writing epics. Stories that reference this UI should cite that spec, not this GDD directly.

## Cross-References

| This document references | Source GDD | Element referenced | Nature |
|---|---|---|---|
| `roll(request, seed)`, the plan, start meters, fish bar size and speed, effective pull-back, spend order | `design/gdd/catch-roller.md` | Core Rules 1, 3, 12; F4 to F6; Open Questions 6 and 10 | Data dependency; amendment A9 |
| `enter_fishing`, the entry modal, `leave_fishing(outcome)`, `duel_running`, `duel_dt`, pause and Give up, focus loss | `design/gdd/scene-flow-transitions.md` | Core Rules 3, 4, 5, 7; F3; AC-09 | State trigger and rule dependency; amendment A7 |
| `hold`, `back`, `menu` in the Duel context | `design/gdd/input-touch-controls.md` | Core Rules 2, 4, 5; AC-29 | Ownership handoff |
| Rise, fall, reel, marker stats and `compute` | `design/gdd/gear-stat-engine.md` | Core Rules 3, 7, 9; F6; the starter and tier-4 sets | Data dependency; amendment A12 |
| Species `xp`, quality and rating tier `xp_mult`, pull-back factors, `bar_size_min` and `bar_size_max` | `design/gdd/fish-and-pool-data.md` | Species, quality and rating tier tables; F3 | Data dependency; amendment A11 |
| `award(species_xp, quality_mult, rating_mult)`, its record (`xp_gain`, `level_before`, `level_after`, `levels_gained`, `capped`) and `get_level()` | `design/gdd/angler-xp-level.md` | Core Rules 3 to 6 and 12; F1 and F6; amendment X1 and X2 | Data dependency; amendment X2 |
| The hooked fish's rating and its tier | `design/gdd/difficulty-rating.md` | Core Rule 8; Open Questions 4 and 6 | Rule dependency |
| `mark_used`, once per confirmed cast | `design/gdd/pool-spawner.md` | Core Rule 5, AC-50 | Rule dependency |
| The hand-off of the pool and the duel's duty to mark it used | `design/gdd/pool-interaction-entry.md` | Core Rule 10, AC-40, AC-43 | Rule dependency |
| `consume_lure`, `add_fish`, `stack_full`, the equipped ids and the Hat slot | `design/gdd/inventory-currency.md` | Core Rules 8 and 10, AC-57 | Data dependency; amendment A10 |
| The lure effects used in the request | `design/gdd/lures.md` | Formulas L1 to L5, Core Rule 7 | Data dependency; amendment A10 |
| The duel has no sky from the clock | `design/gdd/world-clock.md` | The soft Fishing Duel dependency | Dependency removed in the MVP; amendment A8 |
| The core loop, the fail state, "no game over" | `design/game-brief.md` | Core loop, Player goal and fail state | Pillar stand-in |

## Acceptance Criteria

*Drafted by `qa-lead` against Core Rules, Formulas and Edge Cases; the 15 gaps they found were fixed in the GDD before writing (Lean mode: the only specialist review of this section). The key numbers were recomputed in the main session.*

**Conventions.** **[Unit]** is a headless gdUnit4 test with every collaborator injected and no scene; it is blocking and lives in `tests/unit/fishing_duel/`. **[Integration]** uses real collaborators (Scene Flow, Catch Roller, Gear, Pool Spawner, Inventory) and lives in `tests/integration/fishing_duel/`. **[Integration, provisional]** needs a system with no GDD yet (Lure Picker & Catch Result, Angler XP & Level, Fishdex, Hats) and is reported as skipped, never passed vacuously. **[UI, manual, provisional]** is a retained screenshot or playtest note in `production/qa/evidence/`, provisional on the HUD, picker and card GDDs. **[Performance, advisory, proposal]** lives in `tests/performance/fishing_duel/` and is kept out of the blocking suite because timing is not deterministic. Float comparisons use a tolerance of 1e-9 unless a criterion says otherwise.

**Fixtures and mocks.** No test reads a real clock or real randomness. The duel is driven by `tick(duel_dt, duel_running)`, and its read-only snapshot (Core Rule 1) exposes the state, marker, fish bar, meters, elapsed time, outcome and hooked rating; F1 to F4 are called as pure functions. **CALLS** is one shared ordered call log that every spy appends to. **SF** is a Scene Flow stub with a scripted `duel_running` and `duel_dt` and scripted accept or refuse results for `leave_fishing` (`transition_running`, `wrong_state`). **INPUT** returns a scripted `hold` and counts reads; **BOT** is a closed-loop policy, `hold = (marker < 0.5)`. **ROLL** is a `roll(request, seed)` stub returning a plan or failing (`not_ready`, `invalid_*`), recording the request and counting the draws taken from its own source. **INV** spies `consume_lure(id)` (accept or refuse) and `add_fish(species, quality)` (ok, `stack_full`, another refusal) and exposes the equipped ids and the Hat slot. **SPAWN** spies `mark_used(id)` with the refusals `unknown_pool`, `already_used`, `not_live`. **PICKER** and **CARD** record `close`, `refresh_counts` and `open(outcome, stored, reason)`. **XP** is a spy of `award` that returns a scripted record (default `{ok: true, xp_gain: 10, xp_applied: 10, level_before: 1, level_after: 1, levels_gained: 0, capped: false}`) and **DEX** is a spy. **LURES** and **HATS** are table stubs (no lure and no hat give all-zero effects). **GEAR** is a `compute(ids, level)` stub that records `level`; **LEVEL** is 1 by default. **DATA** is a Fish & Pool Data stub for the XP lookups. **LOG** is a log spy and **SEED** the seed source. **DRAWS(...)** is a scripted fish-stream source (pairs of `u_t`, `u_d`) that repeats its last pair when exhausted and counts draws; **STREAM(seed, salt)** is the real stream, used only for relation tests (equal or different), never for pinned literals. **Fixture plans** (the Catch Roller plan's fields): **PIKE** is a starter Normal Pike, `s_m` 0.10, rise 0.75, fall 0.60, V 2.5, `s_f` 0.12, `bar_speed` 0.20, M0 30, `pb_eff` 4.0, Super hard, species xp 80. **MINI** has `s_m` 0.30, `s_f` 0.60, rise 0.75, fall 0.60, V 6.0, M0 3.05 and `pb_eff` 0, and under BOT overlaps from the first sub-step. **HIGH** has `s_m` 0.10, `s_f` 0.05, `bar_speed` 0.20, V 2.5, M0 10, `pb_eff` 0 and a constant DRAWS of 0.99, so a marker held down at 0.05 never overlaps (half-sum 0.075). Ticks are 1/60 s unless a criterion says otherwise.

**A. Entry, Picking, cancel, reset (rules 2 and 3; States)**
- **AC-01 [Unit]** Given Idle, when the fishing scene opens with pool record R (with `id`), then the state is Picking and the picker is open, ROLL, INV and SPAWN have 0 calls, and the held record deep-equals R. After the cast the snapshot shows marker `s_m`/2, meters M0 and elapsed 0.0 (the cast tick advances nothing).
- **AC-02 [Unit]** Given Picking, when `back`, then `leave_fishing(cancelled)` is called once and, after SF accepts, the state is Idle; roll, `consume_lure`, `mark_used` and `add_fish` have 0 calls and no card opens.
- **AC-03 [Unit]** Given Picking or Resolved, when ticks run (`duel_running` true by mistake, `duel_dt` 0.1, hold true), then the snapshot is unchanged and nothing is applied; a lure confirm while Idle, Fighting or Resolved is ignored (0 calls).
- **AC-04 [Unit]** Given a finished duel and a new entry with pool R2 and a different plan, then the marker is `s_m`/2, the meters M0, elapsed 0, the outcome none, and the fish path restarts at 0.5 with its own stream.

**B. The cast (rules 4 and 5; Edge Cases: The cast)**
- **AC-05 [Unit]** Given a confirmed lure and everything accepting, then CALLS equals [roll, `consume_lure(id)`, `mark_used(pool.id)`, picker.close] in that order, `mark_used` is called once, and the state is Fighting on that tick.
- **AC-06 [Unit]** Given "No lure", then CALLS equals [roll, `mark_used`, picker.close], `consume_lure` has 0 calls, and every key of the request's lure effects is 0.
- **AC-07 [Unit]** Given ROLL fails with `not_ready` and with an `invalid_*` code, then the state stays Picking and the picker open, `consume_lure` and `mark_used` have 0 calls, repeated failing confirms write 1 log entry, and a later successful confirm proceeds and re-arms the log.
- **AC-08 [Unit]** Given a plan with a non-finite value, a rate or speed of 0 or less, `s_m` outside 0 to 0.30, `s_f` outside 0.05 to 0.60, `pb_eff` below 0, or M0 2.99 (each tested), then it behaves as AC-07 and `consume_lure` has 0 calls; M0 exactly 3.0 is accepted.
- **AC-09 [Unit]** Given `consume_lure` refuses, then `mark_used` has 0 calls, the state stays Picking, and `refresh_counts` is called once.
- **AC-10 [Unit]** Given `mark_used` refuses with each of `unknown_pool`, `already_used` and `not_live`, then the state is Fighting and the fight runs, 1 log entry is written, and there is no refund call.
- **AC-11 [Unit]** Given a pool record with no `id`, then ROLL has 0 calls, `leave_fishing(cancelled)` is called once, 1 log entry is written, and INV and SPAWN have 0 calls.
- **AC-12 [Unit]** Given a confirmed lure id that is not in LURES, then ROLL has 0 calls, nothing is spent, the picker stays open, and 1 log entry is written.
- **AC-13 [Unit]** Given the confirm arrives twice in the same frame, then CALLS contains exactly one of each spend call.
- **AC-14 [Unit]** Given a confirm, then the request holds the record's type and size, the lure effects by id from LURES, the gear stats and `P` from `compute(equipped ids, LEVEL)` (`level` 1 by default, 4 after LEVEL is set to 4), the Hat-slot effects from HATS (zero for no hat or no Hats), and the SEED value.
- **AC-15 [Unit]** Given a full fight to either end, then the plan deep-equals the copy taken before the cast.

**C. Marker (rules 6 and 7; F1)**
- **AC-16 [Unit]** Given `marker_step`: (0.50, hold, rise 0.75, `s_m` 0.10, h 1/60) gives 0.5125; (0.93, hold, h 0.1) gives 0.95; h = 0 leaves the marker unchanged; (0.50, no hold, fall 0.60, h 1/60) gives 0.49.
- **AC-17 [Unit]** Given PIKE with hold false from the cast, then the marker stays at 0.05 for 10 ticks (0.15 with `s_m` 0.30); with hold true it is 0.80 at tick 60, 0.95 at tick 72 and still 0.95 at tick 100 (it stops at the top, no bounce).
- **AC-18 [Unit]** Given hold true for 10 ticks (marker 0.175) and then false, then the next tick gives 0.165 (it falls at once, no momentum).
- **AC-19 [Unit]** Given one tick of 0.1 s with hold true, then INPUT is read once, the marker moves from 0.05 to 0.125, and a following 0.1 s release gives 0.065; a one-tick 1/60 tap gives +0.0125.
- **AC-20 [Unit]** Given the starter stats and the pattern "hold 6 ticks, release 9 ticks" from a marker at 0.50, then one cycle moves it +0.075 then −0.090, a net −0.015 with a peak-to-peak of 0.090.

**D. Fish bar (rule 8; F2)**
- **AC-21 [Unit]** Given PIKE with DRAWS(0.8, 0.5), then lo 0.06, hi 0.94, D 0.15, left 0.29, right 0.29; the first target is 0.824, travel 1.62 s, dwell 0.8 s; the bar is 0.5 at t = 0 and moves first, 0.70 at t = 1.0, 0.824 at t = 1.62 and still 0.824 at t = 2.42.
- **AC-22 [Unit]** Given DRAWS(0.25, 0.5) (the lower branch: x 0.145 < left 0.29), then the target is 0.205, travel 1.475 s, dwell 0.8 s, and the bar is 0.30 at t = 1.0.
- **AC-23 [Unit]** Given DRAWS(0.8, 0.5) then (0.0, 0.0), then segment 2 starts at 2.42 s from 0.824, `right` clamps to 0, the target is 0.06, travel 3.82 s, the bar is 0.708 at t = 3.0 and reaches 0.06 at 6.24 s, and segment 3 starts at 6.64 s (dwell 0.4).
- **AC-24 [Unit]** Given `u_t` 0 and 0.999999 from c = 0.5, then the targets are within 1e-6 of 0.06 and 0.94; given `u_d` 0 and 0.999999 the dwells are 0.4 and just under 1.2.
- **AC-25 [Unit]** Given `s_f` 0.60 and then 0.05, then the first target is at least 0.15 from c (0.60: in [0.30, 0.35) or [0.65, 0.70]) and c_f stays within [0.30, 0.70] and [0.025, 0.975] respectively over 30 s of ticks.
- **AC-26 [Unit]** Given DRAWS cycling 0, 0.25, 0.75, 0.999999 for `u_t` and 0, 0.999999 for `u_d` at `bar_speed` 0.55 over 30 s, then every target is within [lo, hi] and at least D from the current c, the draw count is even at every tick boundary and at most 90, and the bar stays within [lo, hi] at every sub-step.
- **AC-27 [Unit]** Given the F2 function with `s_f` 0.80 (outside designed data, injected directly), then D is capped to 0.10, the target from c = 0.5 is 0.60, and no NaN or division by zero occurs.
- **AC-28 [Unit]** Given PIKE with the same DRAWS and hold scripts all-true and all-false, then the fish-bar trace is identical at every tick (independent of the player and the marker).
- **AC-29 [Unit]** Given the same plan, SEED and hold script run twice, then the full trace (marker, bar, meters, elapsed per tick) and the outcome are identical; with a different seed the bar trace differs (only equal or different is asserted, never literal draw values).
- **AC-30 [Unit]** Given a cast, then ROLL is called once with (request, seed) and the duel takes 0 draws from ROLL's source; the fish stream is built once from `plan.seed` and the fixed salt (provisional on the ADR); the draws of a segment are taken when it begins.

**E. Overlap and meters (rule 9; F3, F4)**
- **AC-31 [Unit]** Given `s_m` 0.10 and `s_f` 0.12 (half-sum 0.11), then marker 0.60 with bar 0.72 is false and with bar 0.70 is true; bar 0.71 (touching) is true, 0.7101 is false, 0.7100000005 is true and 0.7100000020 is false (the 1e-9 tolerance).
- **AC-32 [Unit]** Given PIKE with hold true throughout and DRAWS(0.8, 0.5), then the first overlapping sub-step is 38 (marker 0.525, bar 0.6267, distance 0.1017) and sub-step 37 is not (0.1108); the last is 61 (0.1092) and 62 is not (0.1183). The meters are 29.0417 at tick 60 and 29.0 at tick 61, and after 30 more out-of-bar sub-steps they are 30.0 and never above 30 on any tick.
- **AC-33 [Unit]** Given `meters_step` with m 29, M0 30, V 2.5, `pb_eff` 4.0 and no overlap, then 30 sub-steps of 1/60 end at 30.0, and one step of h = 0.5 gives 31 capped to 30.
- **AC-34 [Unit]** Given HIGH with hold false for 600 ticks, then the meters equal M0 on every tick; with `pb_eff` 4.0 the same holds (the first out-of-bar seconds cost nothing); with `pb_eff` 0 the only outcome is lost.
- **AC-35 [Unit]** Given MINI under BOT, then the meters are 0.05 after 30 ticks and the outcome is caught at tick 31 (elapsed 31/60 s), not at tick 30, and the meters never go below 0. Given M0 3.0 and V 6.0 under the same policy, then it is caught at tick 30 (the 1e-9 tolerance).

**F. Tick, timer, end (rule 10; F3, F6, F7; Edge Cases: The fight)**
- **AC-36 [Unit]** Given HIGH with hold false and 1/60 s ticks, then at tick 1799 the state is Fighting (elapsed 29.9833), at tick 1800 it is lost with elapsed 30.0, and the lost outcome is applied exactly once; with 0.1 s ticks it ends on tick 300; with 0.07 s ticks it ends on tick 429, where only 0.04 s is played.
- **AC-37 [Unit]** Given 599 ticks of 0.05 and then one tick of 0.1, then elapsed is 30.0 and the outcome is lost, only 0.05 s was simulated in the last tick (the bar equals the path at 30.0), and further ticks change nothing.
- **AC-38 [Unit]** Given PIKE and the hold schedule true for [0, 1.0), false for [1.0, 1.5) and true for [1.5, 3.0), then one 0.1 s tick equals six 1/60 s ticks (the same hold per tick) at every 0.1 s boundary up to 3 s: marker, fish bar, meters and elapsed agree within 1e-9; a tick of 0.1 also equals 12 ticks of 1/120; a tick of 0.25 equals 15 steady 1/60 s ticks (the duel does not clamp `duel_dt` again).
- **AC-39 [Unit]** Given MINI at tick 29 (meters 0.15) and then `tick(0.1)`, then the catch happens at sub-step 2 of 6, elapsed is 31/60, marker, bar and meters equal the state after 31 steady ticks, the other 4 sub-steps are not played, and `add_fish` is called once.
- **AC-40 [Unit]** Given the end check, then m' = 0 with t' = 30 is caught, m' = 1e-7 with t' = 30 is lost, m' = 5e-10 counts as caught, and t' = 30 − 5e-10 counts as reached while t' = 30 − 2e-9 does not; the order inside a sub-step is marker, bar, overlap, meters, timer, end (pinned by AC-32's sub-step 38).
- **AC-41 [Unit]** Given `duel_running` false while `duel_dt` is 0.1 and hold true for 100 ticks, then every snapshot field and the draw count are unchanged and the hold is not latched; after the resume the trace equals a reference run that never paused.
- **AC-42 [Unit]** Given MINI at tick 30 (the next sub-step would catch), when `duel_running` is false for 5 ticks, then the state is Fighting and `add_fish` has 0 calls; on the first running tick the outcome is caught, applied once.
- **AC-43 [Unit]** Given `duel_dt` of 0, −0.1, NaN, +inf and −inf, then no sub-step runs and the snapshot is unchanged; NaN and inf each log once per episode (0 and negative do not log), and the next valid tick re-arms the log.
- **AC-44 [Unit]** Given `DUEL_TIME` injected as 26 and then 40, then HIGH is lost at elapsed 26.0 and 40.0.
- **AC-45 [Static check, CI]** Given the duel's logic source, then it never reads a `delta` value and makes no `Time.*` or `OS.get_ticks*` call: its only time input is `duel_dt` and `duel_running`. A node adapter may receive `delta` from the engine (for example in `_physics_process`) and must not pass it on.

**G. Required fraction and data checks (F5, F6, F7)**
- **AC-46 [Unit]** Given `required_fraction(M0, V, pb, T)` with T 30 and a tolerance of 5e-4: Minnow V 2.5, M0 6 gives 0.080 and M0 12 gives 0.160; Perch V 2.5, M0 15 gives 0.200 and M0 30 gives 0.400; Pike V 2.5, `pb_eff` 4.0, M0 30 gives f_hi 0.769 and f_lo 0.400 and M0 55 gives f_hi 0.897 and f_lo 0.733; tier-4 V 4.6, M0 5.1 gives 0.037, 10.2 gives 0.074, 12.75 gives 0.092, 25.5 gives 0.185 and 46.75 gives 0.339; `pb_eff` 0 gives f_hi equal to f_lo; M0 36, 45.75 and 55.5 at the starter Pike give f_hi 0.800, 0.850 and 0.900.
- **AC-47 [Unit]** Given the F3/F4 step with an injected overlap schedule (Pike M0 30, V 2.5, `pb_eff` 4.0), then 17.9 s out of the bar followed by 12.1 s in is caught before 30 s, and 18.2 s out followed by 11.8 s in is lost.
- **AC-48 [Unit]** Given the data-load check of F7, then Δ = (1.5 + 0.55)/60 = 0.0342 is below the smallest window 0.15 and passes; with `MAX_SUBSTEP` 1/30 it is 0.0683 and passes; with 0.1 it is 0.205 and the load fails.
- **AC-49 [Unit]** Given the data-load check of `DUEL_TIME` at M0 55, V 2.5 and `pb_eff` 4.0, then T 30 gives f_hi 0.897 and T 26 gives 0.941 (both pass), and T 20 gives 1.0385 and the load fails.

**H. Applying the result (rule 11; Edge Cases: The end)**
- **AC-50 [Unit]** Given a caught tick, then CALLS contains `add_fish(species, quality)`, the XP award, the Fishdex record (species, quality, `length_cm`) and `card.open(caught)`, all before the dismissal, and the card opens on the outcome tick itself (no tick has the state Resolved and no card); `leave_fishing` has 0 calls until the dismissal and the state is Resolved.
- **AC-51 [Unit]** Given a Normal Easy Minnow, then the XP inputs are (10, 1.0, 1.0); given a Perfect Super hard Pike they are (80, 2.0, 1.6) as three plain numbers, not their product 256; the values are looked up in DATA by the plan's ids, and the rating multiplier is the hooked plan's tier even when the pool's rating differs.
- **AC-52 [Unit]** Given `add_fish` answers `stack_full`, then the XP and Fishdex calls still happen and the card receives `stored` false with the reason `stack_full`; given any other refusal, 1 log entry is written, XP and Fishdex are still called, and the card shows not stored.
- **AC-53 [Unit]** Given a caught Fine Medium Perch and an XP spy that returns `{ok: true, xp_gain: 41, xp_applied: 41, level_before: 2, level_after: 3, levels_gained: 1, capped: false}`, then `award` is called exactly once with (30, 1.25, 1.1), before `card.open`, and the card's result record carries `xp_gain` 41, `level_before` 2, `level_after` 3, `levels_gained` 1 and `capped` false. Given no Angler XP & Level (the first playable) or no Fishdex (the calls are skipped), then there is no error, the result record has no XP fields and the card has no XP line. Given `award` returns `{ok: false, code: "invalid_award"}` or `not_ready`, then one log entry is written, the catch is still stored, the record has no XP fields and the card has no XP line. Given a lost fight or Give up, then `award` has 0 calls.
- **AC-54 [Unit]** Given a lost fight by timer, then `add_fish`, XP and Fishdex have 0 calls and the card opens with the lost outcome; `consume_lure` was called once and `mark_used` once (nothing is refunded); the dismissal calls `leave_fishing(escaped)`.
- **AC-55 [Unit]** Given the card is dismissed, then `leave_fishing(caught)` is called once and the state is Idle after SF accepts; `back` in Resolved calls `leave_fishing(outcome)` (not `cancelled`); a second dismissal refused as `transition_running` leaves the state Resolved with no extra effect and no log; `wrong_state` keeps the card open, is not repeated, and logs once.
- **AC-56 [Unit]** Given ticks after Resolved, then the `add_fish`, XP and Fishdex counts stay at 1 and the outcome does not change.
- **AC-68 [Unit]** Given a caught or a lost-by-timer outcome tick, when a pause key, `back` or a focus loss arrives on that tick or any later tick before the dismissal (SF stub: the card is the open modal), then the pause key and the focus loss change nothing, `back` calls `leave_fishing(outcome)` with the applied outcome, `leave_fishing(escaped)` is never called after a catch, and a dismissal inside the card's first 0.5 s reveal is accepted like any other.

**I. Give up and pause (rule 12; States)**
- **AC-57 [Unit]** Given Fighting, when Give up, then `leave_fishing(escaped)` is called once, `add_fish`, XP, Fishdex and the card have 0 calls, `consume_lure` and `mark_used` are not called again, and the state is Idle after SF accepts.
- **AC-58 [Unit]** Given Give up is refused by SF, then the state stays Fighting and frozen.
- **AC-59 [Unit]** Given a pause, a modal or a transition during Fighting, then the state stays Fighting throughout.

**J. Scope (rules 1, 13 and 14)**
- **AC-60 [Unit]** Given strict mocks over a cancelled, a caught and a lost duel, then the only calls made are `roll`, `compute`, `consume_lure`, `add_fish`, `mark_used`, `leave_fishing`, the XP and Fishdex calls and the card; INV sees only `consume_lure` and `add_fish`, SPAWN sees only `mark_used`, there are 0 rating calls, nothing is saved and the island is untouched.
- **AC-61 [Unit]** Given a plan rating that differs from the pool's rating, then `hooked_rating` equals the plan's.

**K. Integration and UI**
- **AC-62 [Integration]** Given the real Scene Flow, then `enter_fishing` gives Picking, `duel_running` is false while the picker is open and true after the cast, and a 0.5 s hitch delivers `duel_dt` 0.1.
- **AC-63 [Integration]** Given the real Catch Roller, Gear, Inventory and Pool Spawner, then a starter Pike request gives a plan the duel never mutates; the lure stock drops by 1 (0 for "No lure"), the pool is used exactly once, a catch is in the cooler, and a full cooler gives `stack_full`.
- **AC-64 [Integration, provisional]** Given the real picker, card, Angler XP & Level, Fishdex and Hats, then the lure report, the card (all outcomes and `stack_full`), the XP inputs and the Fishdex record land end to end, and hat effects reach the request.
- **AC-65 [UI, manual, provisional]** Retained screenshots in `production/qa/evidence/` of the duel HUD (the hooked fish's rating name and colour, the bar, marker, meters and timer), the result card for caught, `stack_full` and lost, and the picker after a refusal with refreshed counts.
- **AC-66 [UI, manual, provisional]** Given a build with a forced 0.1 s frame, a pause and resume, and a one-frame tap at the starter pole, then the recorded log shows: the forced frame moves the marker by exactly one hold tick of 0.1 s (+0.075), the pause and resume leave every snapshot field equal to its value before the pause, and the one-frame tap at 60 Hz moves it +0.0125; a playtest note says none of the three felt unfair (advisory).

**L. Performance (a proposal: the GDD states no budget)**
- **AC-67 [Performance, advisory, proposal]** On the reference development machine, headless, PIKE over 1800 ticks of 1/60 has a mean of at most 0.05 ms per tick and a worst tick of at most 0.25 ms; over 300 ticks of 0.1 s (6 sub-steps) a mean of at most 0.30 ms; `Performance.OBJECT_COUNT` changes by 0 over the run (no per-tick allocation); on the lowest supported phone a profiler capture shows at most 0.5 ms per tick. The thresholds are proposals for the lead-programmer and producer to confirm against the project's performance targets.

## Open Questions

| # | Question | Owner | Resolve by |
|---|---|---|---|
| 1 | **Which loop ticks the duel.** Input publishes `hold` once per physics frame and Scene Flow's `duel_dt` is a frame time, but no GDD names the loop or the tick rate (**NOT FOUND**). The duel must tick from the loop that publishes `hold` | ADR | Architecture phase |
| 2 | **The seed and the fish stream.** How `plan.seed` is made, the salt that keeps the fish stream apart from the roll's three draws, and the draw-source seam for tests | ADR, Catch Roller OQ4 | Architecture phase |
| 3 | **Prototype the feel.** The marker's rise, fall and size, `DUEL_TIME`, the dwell range, `FISH_MIN_STEP` and the fish-bar speeds are tuned in data and checked on a phone; the index rates the duel high risk and asks for a prototype with a dev switch for difficulty | game-designer, `/prototype` | Before epics |
| 4 | **The starter-gear Normal Pike** needs 77 to 90% in-bar time (F5); about 24 to 63% of Pikes are winnable at 80 to 85% skill, an assumption. It is kept as "practically unwinnable, intended"; confirm in the playtest and watch the 1.25 ratio step (10 to 23 points) | game-designer, playtest | Prototype |
| 5 | **The tier-4 Minnow and Perch** need only 1 to 5 s of in-bar time (F5): nearly trivial. A balance flag for the owners | Gear & Stat Engine, Fish & Pool Data | Balance pass |
| 6 | **A reload mid-duel.** A duel is not saved; whether a spent lure is refunded is open | Save & Load, Scene Flow OQ4 | When Save & Load is designed |
| 7 | **Keyboard access to Give up.** Input has no up and down navigation in the Modal context, so a keyboard player cannot reach it | Input, Scene Flow OQ3 | Before the HUD ships |
| 8 | **RESOLVED 2026-11-29 (amendment A15; decision 2026-11-28 in the HUD UX spec): the species and the stars are shown from the start.** Original question: **Show the species during the fight?** The GDD shows the species name and the quality stars from the start (provisional); hiding them until the catch is a possible surprise | UX spec | When the duel HUD is specified |
| 9 | **The level is resolved (amendment X2, 2026-11-17):** it comes from `get_level()` of Angler XP & Level, which is designed (the stand-in is level 1 until it is built). **The worn hat** still comes from Hats, not designed (the stand-in is no effects) | Hats | When Hats is designed |
| 10 | **The lost-fish card** shows what got away (provisional); the Give up path shows no card | Lure Picker & Catch Result GDD | When it is designed |
| 11 | **No duel sky.** The brief puts day and night tint out of scope; the World Clock GDD and the systems index still list a soft duel dependency (amendment A8) | World Clock, systems index | Next index pass |
| 12 | **Amendments A7 to A14** (Scene Flow hand-over of the pool id, the index, Catch Roller OQ6 and OQ10, Lures and Inventory wording on who spends the lure, Fish & Pool Data F3, Gear's window wording, Input's duel row, the Lure Picker & Catch Result card contract) are listed in Dependencies and not applied | each owner | Before the Core layer is reviewed |
| 13 | **A one-frame tap on a hitch frame** moves the marker up to 0.075 instead of 0.0125 (accepted, Edge Cases); revisit if the playtest finds it unfair | game-designer, playtest | Prototype |
| 14 | **The spinner's meter cut overstates its help against a Pike** (Difficulty Rating OQ4); revisit with the prototype | Difficulty Rating, Lures | After the prototype |
| 15 | **The performance budget** in AC-67 is a proposal | lead-programmer, producer | Architecture phase |
| 16 | **RESOLVED 2026-11-29 (amendment A15): the card owns the outcome, the banner and the 0.5 s reveal, and the duel hides its readouts on the outcome tick.** Original: **The card's 0.5 s reveal** (Visual/Audio) is provisional: the card opens on the outcome tick and owns the reveal, and may be dismissed at any time (A14) | UX spec, Lure Picker & Catch Result GDD | When the card is specified |
| 17 | **RESOLVED 2026-11-29 (amendment A15): the hold cue is the action button's pressed look plus the chevrons inside the marker, and a "HOLD TO REEL" hint before the first press.** Original: **The held indicator.** The art-director proposed a "HOLD" strip; this GDD uses Input's action button as the indicator, and the layout is the UX spec's | UX spec | When the duel HUD is specified |
