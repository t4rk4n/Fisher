# Fishing Duel

> **Status**: In Review (revised 2026-11-29 after the fishing-duel concept prototype; awaiting re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-29
> **Last Verified**: 2026-11-07
> **Implements Pillar**: none (no pillars file exists; follows the core loop in design/game-brief.md)
> **Revision note (2026-11-29)**: the marker is now a power level with a darker tip, the fish bar is never still, fish speed follows the rating tier, and start meters are 20-30 m for every fish, as found in the one-tester concept prototype `prototypes/fishing-duel-concept/REPORT.md`. All prototype numbers are starting values, to be tuned.

## Summary

The Fishing Duel is the 30-second skill fight after the lure pick: the player holds one control to fill a power bar from the bottom and keeps its darker tip touching a moving fish bar to reel the line in, while a hard fish drags line back out whenever the tip is off the fish bar. The Catch Roller has already decided what is on the line, so the fight contains no luck and the player only earns the catch, with the fish bar following a pattern fixed by the plan's seed. The duel also runs the cast flow (roll, spend the lure, mark the pool used) and applies the result, because it is the part of the game where gear, level and lure choices finally matter.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Catch Roller, Scene Flow & Transitions, Input & Touch Controls, Gear & Stat Engine, Pool Spawner, Inventory & Currency, Lures, Fish & Pool Data, Difficulty Rating (indirect), Hats (provisional), Angler XP & Level (calls `award` and reads `get_level()`; soft until that Vertical Slice system is built), Fishdex (soft, provisional)`

## Overview

The Fishing Duel is the 30-second skill fight that follows the lure pick, and the part of the game the player actually plays. By the time it starts, the Catch Roller has already decided what is on the line (the species, quality and length, the start meters of 20 to 30 m, how big and fast the fish bar is, how big the tip is, and how hard the fish pulls back), so the duel contains no luck of its own: it lets the player earn the catch that was decided at the cast. The player holds one control (Space, the on-screen action button, or a touch anywhere outside the HUD buttons) to raise a power level that fills a vertical power bar from the bottom, and releases it to let the level fall, trying to keep the darker tip at the top of the fill touching the fish bar that moves along the same power bar (the fish bar never rests still: it drifts slowly between its fast moves, and its fast-move speed follows the fish's rating tier). While the tip touches the fish bar, line is reeled in and the meters the fish has left fall; while it does not, a hard fish drags line back out. Meters at 0 before the 30 seconds run out lands the fish; the timer reaching 0 loses it. This system owns the fight and the cast flow around it: on the lure confirm it rolls the catch, then spends the lure and marks the pool used (a "No lure" cast still marks it); at the end it stores a landed fish, awards the XP (one `award` call per caught fish), and asks Scene Flow to leave the scene with `caught` or `escaped`. It owns no odds, rating, gear stat, price or screen layout: the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Fish & Pool Data, and the Lure Picker & Catch Result screens own those. Without it the game would have a world to walk and a pool to pick but nothing to play, and the gear, level and lure choices would have nowhere to matter.

## Detailed Design

### Core Rules

Constants and symbols in capitals or italics are defined in Formulas. All values for the fight itself (rates, sizes, speeds, meters, pull-back) come from the plan the Catch Roller returns and are never recomputed here.

**1. What it owns.** The **duel session**: the stage (States), the catch plan it rolled, the power level and fish-bar positions, the meters, the elapsed time and the outcome; and the cast flow (rules 3 to 5) and the end-of-duel application (rule 11). It owns no odds, rating rule, gear stat, price, inventory, pool, scene switch or screen layout: those belong to the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Fish & Pool Data, the Inventory, the Pool Spawner, Scene Flow and the Lure Picker & Catch Result screens. Its state is readable as a **read-only snapshot** (the state, the power level, the fish bar, the meters, the elapsed time, the outcome and the hooked fish's rating), and the steps of F1 to F4 are **pure functions**, so each can be tested alone.

**2. Entry.** Scene Flow accepts `enter_fishing(pool)` from Pool Interaction & Entry and, when the wipe-in ends, switches to Fishing mode with the lure picker declared as the entry modal (Scene Flow rule 4). The duel receives the pool record exactly as the Pool Spawner's `pool(id)` returned it, **including `id`**, which `mark_used` needs (amendment A7: Scene Flow rule 4 names only type and size). The session starts in Picking. **Every entry starts a new session**: the power level, the fish bar, the fish stream, the meters, the timer and the outcome are set afresh, and nothing is kept from an earlier duel. There is no cast animation and no wait for a bite in the MVP: the cast tick (rule 4) advances nothing (the timer stays 0.0), and the fight starts on the first running tick after the picker closes.

**3. Picking.** While Picking, the Lure Picker & Catch Result screen is open as a modal. It owns the choice (the lure list, the rating shown per lure, the stock counts, "No lure" always available) and reports one thing to the duel: the confirmed lure id, or "No lure". `back` at the picker is `leave_fishing(cancelled)`: nothing is rolled or spent and the pool stays (Scene Flow rule 5).

**4. The cast (one tick, in this order).** On the confirmed lure the duel does, in this order: (a) build the roll request (rule 5); (b) call `roll(request, seed)`, and if it fails nothing has been spent, the picker stays open and the failure is logged once; (c) call `consume_lure(id)`, skipped for "No lure", and if it refuses nothing else is done and the picker stays open with its counts refreshed; (d) call `mark_used(pool.id)`, **once per confirmed cast, "No lure" included**; (e) close the picker and enter Fighting. Rolling first means a failed roll costs nothing (Catch Roller rule 3). Spending the lure before marking the pool means a refused lure never costs the player the pool. If `mark_used` refuses after the lure is spent (it cannot happen while the world is frozen), the duel goes on and logs the failure once.

**5. The roll request.** The duel assembles it: the pool's type and size from the record; the lure's effects from the Lures table by id (all zero for "No lure"); the gear stats and the player power `P` from `compute(equipped ids, level)` (the equipped ids from the Inventory, the level from `get_level()` of Angler XP & Level, 1 until that Vertical Slice system is built); the worn hat's effects from the Inventory's Hat slot through Hats (0 until Hats exists, **provisional**); and a seed. How the seed is made is an architecture decision (Catch Roller Open Question 4). The plan is read-only here: the duel never edits it.

**6. The power bar and the tip.** The fight is played on one vertical power bar from 0 (bottom) to 1 (top). Two things move on it. The **power level** `L` is a fill that grows from the bottom of the bar up to height `L`. Its top segment is the **tip**: the span from `max(0, L − s_t)` to `L`, where `s_t` is the plan's `tip_size`. The tip size is the gear's `marker_size` (now the **tip base size**, starter 0.10, range 0.10 to 0.30) multiplied by the species' `tip_factor` (Minnow 1.0, Perch 0.8, Pike 0.6); the Catch Roller does the multiplication and the plan carries the product, so a bigger fish has a smaller, harder tip. The rest of the fill (the body below the tip) does nothing: only the tip counts. The **fish bar** has the size `s_f` (from the plan) and is placed by its centre `c_f`, clamped so that the whole fish bar stays inside the bar (`s_f/2` to `1 − s_f/2`).

**7. The power level.** Each tick, while `hold` is true the power level rises at `rise_rate`, otherwise it falls at `fall_rate` (bar lengths per second, from the plan's gear block), and it is clamped to 0 to 1. There is no momentum and no bounce; it stops at the ends. It starts at 0 (an empty bar). `hold` is read once per tick and is the same for all of that tick's sub-steps (rule 10), and a one-frame tap counts as a whole tick of hold (Input publishes it for one frame).

**8. The fish bar.** It follows a path that depends **only on the plan's seed, the plan and the elapsed duel time**, never on the player and never on the power level. **It is never still.** It starts in the middle of the bar and the path is a chain of segments. A segment is a **fast move** in a straight line to a target at the plan's `bar_speed`, then a **rest** of `dwell` seconds (0.4 to 1.2 s). The `bar_speed` is set by the fish's rating tier (0.55 Easy, 0.80 Medium, 1.10 Hard, 1.50 Super hard bar lengths per second, times one minus the gear's `bar_slow`, capped; the Catch Roller computes it and the species has no speed of its own), so a harder fish moves faster. During the rest the bar **drifts** at the plan's `drift_speed` (0.05, 0.07, 0.10 and 0.14 bar lengths per second by tier; `bar_slow` does not slow it) in a direction chosen by a draw, switches to the opposite direction **once**, when half the dwell has passed, and keeps its position within `s_f/2` to `1 − s_f/2` (clamped); the next segment then starts from where the drift left it. The one exception to "never still" is a clamp: a drift toward the end of the bar stops at the end until the switch (F2, Edge Cases). **Each segment uses three draws, in this fixed order: `u_t` (the target), `u_d` (the dwell) and `u_dir` (the drift direction: below 0.5 is up, otherwise down).** They are taken when the segment begins, that is, the first time the position at a time later than the segment's start is needed (the first segment's at the first Fighting sub-step). The draws come from a random stream seeded from the plan's seed and kept separate from the roll's three draws, so the same plan always gives the same pattern (the pattern also depends on the plan's fish-bar size, `bar_speed` and `drift_speed`, so a replay test must fix the plan), and a change here can never change what was caught. The position is worked out from the elapsed time, not by accumulating frames, so the path is the same at every frame rate. The fight has no other random number (the seed itself is made before it, rule 5).

**9. Overlap and meters.** The tip and the fish bar **overlap** when the power level is above 0 and the tip span `[max(0, L − s_t), L]` shares at least one point with the fish bar span `[c_f − s_f/2, c_f + s_f/2]` (touching counts). **Only the tip counts**: a power level that is above the fish bar still overlaps while the tip's lower end reaches the bar, and a level at 0 (an empty bar) **never** overlaps, even when the fish bar rests at the very bottom. The window in `L` is `s_t + s_f` wide (F3). The **meters** `m` start at the plan's start meters `M0` (20 to 30 m for every fish before the lure and line reductions, about 8 to 30 after). While the two overlap, `m` falls at `reel_speed`. While they do not, `m` rises at the fish's effective pull-back, **never above `M0`**, so the first seconds outside the bar cost nothing. A pull-back of 0 (Easy and Medium ratings) means the meters never rise.

**10. The end.** The timer starts at 0 on the first Fighting tick and advances by `duel_dt`, capped so that the fight lasts **exactly** `DUEL_TIME` (F3). Each tick is split into sub-steps of at most `MAX_SUBSTEP` (1/60 s), so a long frame plays like steady frames and the outcome does not depend on the frame rate. In each sub-step, in order: the power level moves, the fish bar moves, the tip overlap is tested, the meters change, the timer advances, and the end is checked. If `m` is at most 1e-9 the fish is **caught** (the tolerance keeps a catch that lands exactly on 0 from being lost to floating-point error); otherwise, if the timer has reached `DUEL_TIME`, the fish is **lost**. The catch is checked first, so landing the fish in the last sub-step counts, and the tick stops at the first sub-step that ends the fight. The duel uses only Scene Flow's `duel_dt` and `duel_running`, never its own delta: a pause, a modal or a transition freezes everything, and on resume the fight continues exactly where it stopped. After a pause `hold` is false until a fresh press (Input rule 4).

**11. Applying the result.** On the tick the outcome is known, **before** the result card opens, the duel applies it. Caught: `add_fish(species, quality)` (a `stack_full` refusal does not undo the catch: the XP still counts and the card says the cooler cannot carry it), and the duel calls `award(species_xp, quality_mult, rating_mult)` of Angler XP & Level **once**: it looks up the species' `xp`, the quality's `xp_mult` and the rating tier's `xp_mult` in Fish & Pool Data by the ids the plan carries (the plan holds ids and the rating, not XP) and passes them as three plain numbers (F8). It receives the record (`xp_gain`, `xp_applied`, `level_before`, `level_after`, `levels_gained`, `capped`) and puts `xp_gain`, `level_before`, `level_after`, `levels_gained` and `capped` into the card's result record, so the card shows `+N XP` and a level-up line when `levels_gained` is 1 or more; the XP is awarded **before** the card opens and nothing is awarded for a lost fight (amendment X2, 2026-11-17). The catch (species, quality, length) goes to the Fishdex, **provisional** until it exists; until Angler XP & Level is built (a Vertical Slice system) the award is skipped and the record has no XP fields. Lost: nothing is awarded. The duel then opens the result card (a modal owned by the Lure Picker & Catch Result screens) **on that same tick**, so from the outcome tick on a modal is open and Scene Flow ignores the pause key and a focus loss; the card shows the outcome banner for its first 0.5 s (a reveal the card owns, provisional, Visual/Audio) and may be dismissed at any time, because the outcome is already applied. Its dismissal, or `back`, calls `leave_fishing(outcome)` with `caught` or `escaped`.

**12. Give up.** The pause menu (opened by `back`, `menu` or focus loss: Scene Flow) offers Resume and Give up. Give up calls `leave_fishing(escaped)`: the lure and the pool are already spent, nothing is awarded and no result card is shown. The pause menu can open only while Fighting: the picker and, from the outcome tick, the result card are open modals, so Scene Flow ignores `menu(pause)` there, `back` at the picker is `cancelled` and `back` at the result card is its dismissal (Scene Flow), so Give up has no other state and can never follow a fish that was already credited. If Scene Flow refuses it, the fight stays frozen where it is.

**13. The rating shown.** During the fight the duel shows the **hooked fish's own rating** from the plan (which includes its quality), not the pool's rating from the island (Difficulty Rating Open Question 6).

**14. What it does not do.** It adds no luck of its own beyond the seeded fish bar, never computes a rating, a table or a stat, writes to the Inventory only through `consume_lure` and `add_fish` and to the Pool Spawner only through `mark_used`, never touches the island, never saves (a duel is not saved), and never draws the picker, the result card or the pause menu.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Idle | Not in the fishing scene | Start; or `leave_fishing` is accepted | The fishing scene opens (to Picking) |
| Picking | The lure picker is open; nothing rolled or spent | The wipe-in of `enter_fishing` ends | A lure is confirmed and the cast succeeds (to Fighting); or `back` (to Idle through `leave_fishing(cancelled)`) |
| Fighting | The 30 s fight; the power level, fish bar, meters and timer run while `duel_running` | The cast succeeds | The fish is caught or lost (to Resolved); or Give up (to Idle through `leave_fishing(escaped)`) |
| Resolved | The outcome is applied and the result card is open (its first 0.5 s is a reveal the card owns) | Caught or lost | The card is dismissed and `leave_fishing(outcome)` is accepted (to Idle) |

A pause is not a state: while the pause menu, a modal or a transition is open, `duel_running` is false and Fighting is frozen, not left.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with the Catch Roller, Difficulty Rating, the Gear & Stat Engine, Scene Flow, Input, the Pool Spawner and the Inventory, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Scene Flow & Transitions | Called by, calls and reads | Receives the pool on `enter_fishing`; declares the picker as the entry modal; calls `leave_fishing(outcome)`; reads `duel_running` and `duel_dt` | Scene Flow defines the entry, exit and flags |
| Pool Interaction & Entry | Is handed a pool by (through Scene Flow) | The pool record, including its id | Pool Interaction defines the record |
| Pool Spawner | Calls | `mark_used(pool.id)` once per confirmed cast | Spawner owns the pools |
| Catch Roller | Calls | `roll(request, seed)`, the catch plan. The request carries the gear's `marker_size` (the tip base size). The plan returns, for the fight: `start_meters` (20 to 30 m before reductions), `tip_size` (already `marker_size` times the species' `tip_factor`), `bar_speed` (the rating tier's fast-move speed after `bar_slow`), `drift_speed` (the tier's rest drift), the fish-bar size, the effective pull-back, the gear block (`rise_rate`, `fall_rate`, `reel_speed`), the ids, the rating and the seed | Catch Roller owns the plan |
| Gear & Stat Engine | Calls | `compute(equipped ids, level)` for the gear stats (including `marker_size`, the tip base size) and `P` | Gear defines them |
| Inventory & Currency | Reads and calls | The equipped ids and the Hat slot; `consume_lure(id)`; `add_fish(species, quality)` | Inventory owns the stock and the cooler |
| Lures | Reads | The chosen lure's effects, for the request | Lures defines them |
| Hats (provisional) | Reads | The worn hat's effects, 0 until Hats exists | Hats will define them |
| Angler XP & Level | Reads and calls | `get_level()` for `compute` (1 until it is built); `award(species_xp, quality_mult, rating_mult)` once per caught fish, and its record (`xp_gain`, `level_before`, `level_after`, `levels_gained`, `capped`) goes into the card's result record | Angler XP & Level owns the reward, the rounding, the level and the cap; the duel owns the call site and the order (award before the card) |
| Fishdex (provisional) | Calls | The caught species, quality and length | Fishdex will own its records |
| Fish & Pool Data | Reads | The species `xp`, the quality and rating tier `xp_mult`, looked up by the ids the plan carries (the species' `tip_factor` and the tier speeds reach the duel only through the plan) | Fish & Pool Data defines the tables |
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
| `DWELL_MIN` / `DWELL_MAX` | 0.4 s / 1.2 s | 0.2–0.8 / 0.8–2.0 | duel data file | How long the fish bar rests (drifting) between two fast moves |
| `DRIFT_FLIP_AT` | 0.5 of the dwell | fixed | duel data file (prototype) | When the rest drift switches direction (once) |
| `drift_speed` (plan field; by tier Easy / Medium / Hard / Super hard) | 0.05 / 0.07 / 0.10 / 0.14 bar lengths/s, provisional | 0.02–0.20 each (assumed, untested) | **plan-owned**: the Catch Roller owns the tier table; the duel reads the plan field | The speed of the rest drift; not slowed by `bar_slow` |
| `bar_speed` before slow (plan field; by tier) | 0.55 / 0.80 / 1.10 / 1.50 bar lengths/s, provisional | not set here | **plan-owned** (Catch Roller, F5 of that GDD); a pointer only | The speed of the fast move; the plan's `bar_speed` is this times `1 − min(bar_slow, cap)` |
| `MAX_FRAME_DT` | 0.1 s | fixed | Scene Flow (registry `max_frame_dt`) | The largest `duel_dt` of one tick |
| `METER_FLOOR` | 3 m | fixed | Catch Roller (registry `meter_floor`) | The smallest start meters the plan check accepts. Start meters are 20 to 30 m before reductions (about 8 to 30 m after), so the floor can **no longer bind**; it stays as a data guard and a lower bound for the plan check |

All fight values (`rise_rate`, `fall_rate`, `reel_speed`, `s_t`, `s_f`, `bar_speed`, `drift_speed`, `M0`, pull-back) come from the plan and are owned by the Gear & Stat Engine, Fish & Pool Data and the Catch Roller. The pull-back numbers (factors 0 / 0 / 1 / 2.5 by tier) are unchanged by this revision. **Prototype note:** at starter gear the Hard and Super hard pull-back felt too strong ("almost impossible" for the Pike); the numbers are left as they are here and are to be tuned through gear, fish and lure data (Open Questions 20).

### F1. Power level step

The power_level_step formula is defined as:

`L' = clamp(L + (hold ? rise_rate : −fall_rate) × h, 0, 1)`, with `L(0) = 0` (an empty bar). The tip after the step is the span `[max(0, L' − s_t), L']`, with `s_t = tip_size = marker_size × tip_factor`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| L | float | 0–1 | calculated | The power level (the height of the fill from the bottom) |
| s_t | float | 0.06–0.30 | plan (`tip_size`) = gear `marker_size` (0.10–0.30, starter 0.10) × species `tip_factor` (Minnow 1.0, Perch 0.8, Pike 0.6) | The tip size, as a fraction of the bar |
| hold | bool | true, false | Input, read once per tick | Whether the control is held |
| rise_rate, fall_rate | float | 0.75–1.5, 0.60–1.2 | plan, gear block | Bar lengths per second up and down |
| h | float s | 0 to `MAX_SUBSTEP` | F3 | The sub-step time |

**Output Range:** `L'` is always within [0, 1] (clamped, because the bar has a bottom and a top); the tip span is always inside [0, 1] and is shorter than `s_t` only while `L' < s_t`. The largest move of one sub-step is 1.5/60 = 0.025. **Example:** the starter set (rise 0.75, fall 0.60), L 0.50, hold, h = 1/60: 0.5 + 0.75/60 = 0.5 + 0.0125 = 0.5125. From 0.97 with hold over a whole 0.1 s: 0.97 + 0.075 = 1.045, clamped to 1.0. Release at 0.50: 0.5 − 0.60/60 = 0.49. Release at 0.0: 0 − 0.01 = −0.01, clamped to 0.0. From the empty bar, holding takes 1/0.75 = 1.33 s to the top; falling from the top takes 1/0.60 = 1.67 s. **Boundaries:** h = 0 leaves the level unchanged; with no hold the level stays at 0. With no momentum, the hold duty that keeps the level still is fall/(rise + fall) = 0.60/1.35 = 0.444 for the starter set (the tier-4 set has its own rates; the formula is the same). Testable form: at the starter stats the pattern "hold 6 ticks of 1/60, release 9 ticks", about 4 Hz, moves the level +6 × 0.0125 = +0.075 then −9 × 0.01 = −0.090 per cycle, a net −0.015 and a peak-to-peak of 0.090, against the 0.18 starter-Pike window (`s_t` 0.06 + `s_f` 0.12, F3). A bigger tip base size widens the overlap window (`s_t` + `s_f`), which is its gear purpose.

### F2. Fish bar path

The fish_bar_path formula is defined as:

Target and timing of segment k (from the position `c` at its start):

`lo = s_f/2` · `hi = 1 − s_f/2` · `D = min(FISH_MIN_STEP, (hi − lo)/2)` · `left = max(0, c − D − lo)` · `right = max(0, hi − (c + D))` · `x = u_t × (left + right)` · `target = (x < left) ? lo + x : (c + D) + (x − left)` · `travel = |target − c| / bar_speed` · `dwell = DWELL_MIN + u_d × (DWELL_MAX − DWELL_MIN)` · `dir = (u_dir < 0.5) ? +1 : −1`

Position within segment k, which starts at `t_k` with `c_k` (`t_0 = 0`, `c_0 = 0.5`, and the path moves first):

- **Fast move**, `t_k ≤ t < t_k + travel`: `c_f(t) = c_k ± bar_speed × (t − t_k)`, towards `target`.
- **Rest**, with `r = t − (t_k + travel)`, `0 ≤ r < dwell`, `half = DRIFT_FLIP_AT × dwell` (0.5 × dwell) and `c_mid = clamp(target + dir × drift_speed × half, lo, hi)`:
  - first half, `r < half`: `c_f = clamp(target + dir × drift_speed × r, lo, hi)`
  - second half, `r ≥ half`: `c_f = clamp(c_mid − dir × drift_speed × (r − half), lo, hi)`
- **Next segment:** `t_{k+1} = t_k + travel + dwell` and `c_{k+1}` is the second-half value at `r = dwell`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| s_f | float | 0.05–0.60 | plan | The fish bar size |
| bar_speed | float | 0.22–1.50 (Easy 0.55 × (1 − 0.60 cap) = 0.22 at the slowest; Super hard 1.50 with no slow at the fastest) | plan (tier speed 0.55 / 0.80 / 1.10 / 1.50 × `1 − min(bar_slow, cap)`) | Bar lengths per second of the fast move |
| drift_speed | float | 0.05–0.14 (0.05 / 0.07 / 0.10 / 0.14 by tier; not slowed by `bar_slow`) | plan | Bar lengths per second of the rest drift |
| lo, hi | float | 0.025–0.30, 0.70–0.975 | calculated | The reachable centres |
| c, target, c_mid | float | lo to hi | calculated | The current centre, the next target and the centre at the flip |
| u_t, u_d, u_dir | float | 0 to below 1 | the fish stream | The target draw, the dwell draw and the drift-direction draw, in this order |
| dir | int | +1 (up), −1 (down) | calculated | The direction of the first half of the drift |
| FISH_MIN_STEP, DWELL_MIN, DWELL_MAX, DRIFT_FLIP_AT | float | see Constants | duel data file | Step, rest and flip point |
| t, r | float s | 0–`DUEL_TIME`, 0 to `dwell` | duel timer, calculated | Elapsed duel time; time into the current rest |

**Draws.** The fish stream is its own random stream, seeded from `plan.seed` with a fixed salt (how the seed is made is an ADR), apart from the roll's three draws. **Each segment uses exactly three draws, in the order `u_t`, `u_d`, `u_dir`**, with no rejection loop, so the draw count never depends on the geometry; the draws of segment k are taken the first time a position at a time later than `t_k` is needed. The position is worked out from the elapsed time, so the path is the same at every frame rate; while `duel_dt` is 0 the time does not advance and the pattern freezes. **Segment count.** The shortest segment is the fastest speed with the smallest move and the smallest dwell: 0.15/1.50 + 0.4 = 0.1 + 0.4 = 0.50 s, so at most 30/0.5 = 60 segments (180 draws) begin in a fight. With the slowest speed the shortest segment is 0.15/0.22 + 0.4 = 0.68 + 0.4 = 1.08 s, so at most ceil(30/1.08) = 28 segments (84 draws).

**Output Range:** `target` is within [lo, hi] and at least D from `c`; `c_f` is within [lo, hi] at every time (the clamp). The largest drift excursion in a rest is 0.14 × 0.6 = 0.084, and without a clamp the bar is back at `target` when the rest ends. **Never still:** during a rest the speed of the bar is `drift_speed` (at least 0.05) in every sub-step, **except while a clamp holds it at `lo` or `hi`**: a target within `drift_speed × half` of the end that the first-half drift runs into holds the bar at the end until the flip (at most `half` = 0.6 s, the longest at `DWELL_MAX`), and after the flip it moves away from the end. The second half can never be clamped, because it moves away from the end the first half reached (the reachable range of at least 0.40 exceeds the 0.084 maximum excursion). **Example (Super hard Normal Pike at starter gear):** `s_f` 0.12, `bar_speed` 1.50, `drift_speed` 0.14: lo 0.06, hi 0.94, c 0.5, D 0.15, left 0.5 − 0.15 − 0.06 = 0.29, right 0.94 − 0.65 = 0.29. With `u_t` 0.8: x = 0.8 × 0.58 = 0.464 ≥ left, so target = 0.65 + (0.464 − 0.29) = 0.65 + 0.174 = 0.824; travel = 0.324/1.50 = 0.216 s; `u_d` 0.5 gives a dwell of 0.4 + 0.5 × 0.8 = 0.8 s; `u_dir` 0.3 is below 0.5, so dir = +1 (up). At t = 0.1 the bar is at 0.5 + 1.5 × 0.1 = 0.65; at t = 0.216 it arrives at 0.824; the rest runs from 0.216 to 1.016 with the flip at 0.216 + 0.4 = 0.616. The first half drifts up: at t = 0.416 (r = 0.2) 0.824 + 0.14 × 0.2 = 0.852; at 0.616 (r = 0.4) 0.824 + 0.056 = 0.880 = c_mid (below hi 0.94, no clamp). The second half drifts down: at t = 0.816 (r = 0.6) 0.880 − 0.14 × 0.2 = 0.852; at t = 1.016 (r = 0.8) 0.880 − 0.056 = 0.824, where segment 2 starts. **Wall example:** the same bar with `u_t` 0.999 gives target 0.65 + (0.57942 − 0.29) = 0.93942 and travel = 0.43942/1.5 = 0.2929 s; with `u_dir` 0.2 (up) the drift reaches hi 0.94 after 0.00058/0.14 = 0.0041 s of rest and the bar sits at 0.94 until the flip at r = 0.4 s, then moves down: 0.94 − 0.14 × 0.2 = 0.912 at r = 0.6 and 0.884 at r = 0.8, where the next segment starts. **Boundaries:** s_f 0.05 gives a range of 0.95; s_f 0.60 gives a range of 0.40 with D 0.15 (the cap of D at half the range is active only for s_f above 0.70, outside designed data, and keeps the reachable length above 0 there). A zero `bar_speed` would divide by zero; the plan's floor is 0.22 and the duel's plan check asserts a value above 0. The longest single travel is (0.975 − 0.025)/0.22 = 4.32 s (s_f 0.05 at the slowest speed), so the longest segment is 4.32 + 1.2 = 5.52 s. A `drift_speed` of 0 would make a rest still, so the plan check refuses it.

### F3. Overlap and the tick

The overlap formula is defined as:

`overlap = (L' > 0) and (L' ≥ c_f(t') − s_f/2 − 1e-9) and (max(0, L' − s_t) ≤ c_f(t') + s_f/2 + 1e-9)`

In words: the level is above 0, the top of the tip reaches the bottom of the fish bar, and the bottom of the tip does not pass the top of the fish bar. Equivalently, for `L' > 0`, `L'` lies in the window `[c_f − s_f/2, c_f + s_f/2 + s_t]`, which is `s_t + s_f` wide.

**Tick order.** For a tick with `duel_dt` and `hold`: (1) `dt_eff = min(duel_dt, DUEL_TIME − t)`, so the fight lasts exactly `DUEL_TIME`; (2) `n = max(1, ceil(dt_eff / MAX_SUBSTEP − 1e-9))` sub-steps of `h = dt_eff / n`; (3) in each sub-step: the power level (F1), the fish bar at `t + h` (F2), the tip overlap, the meters (F4), `t = t + h`, the end check (F4); stop at the first sub-step that ends the fight. `hold` is the same for all sub-steps of the tick.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| L' | float | 0–1 | F1 | The power level at the end of the sub-step |
| c_f | float | 0.025–0.975 | F2 | The fish bar centre at the end of the sub-step |
| s_t, s_f | float | 0.06–0.30, 0.05–0.60 | plan | The tip size and the fish bar size |
| duel_dt | float s | 0 to `MAX_FRAME_DT` | Scene Flow | The time of the tick |
| n, h | int, float s | 1–6, 0 to 1/60 | calculated | Sub-steps and their length |

**Output Range:** `overlap` is a bool. The window width `s_t + s_f` is from 0.06 + 0.05 = 0.11 to 0.30 + 0.60 = 0.90 (cut off at `L'` = 1 near the top of the bar). At 60 Hz n is 1; a 0.1 s frame gives n = 6. **Example:** starter Pike: `s_t` = 0.10 × 0.6 = 0.06, `s_f` 0.12, so the fish bar at `c_f` 0.70 spans 0.64 to 0.76 and the window in L is 0.64 to 0.76 + 0.06 = 0.82 (0.18 wide = 0.06 + 0.12). L 0.60: the tip [0.54, 0.60] is below the bar (0.60 ≥ 0.64 is false), no overlap. L 0.64: the tip [0.58, 0.64] touches the bottom of the bar, overlap. L 0.80: the tip [0.74, 0.80] and its bottom 0.74 ≤ 0.76, overlap, although the level itself is above the bar. L 0.83: the tip [0.77, 0.83], 0.77 ≤ 0.76 is false, no overlap. **Boundaries:** touching counts, and the 1e-9 tolerance fixes the floating-point case. `L'` = 0 **never** overlaps (the first condition), even with the fish bar at its lowest position (`c_f` = `s_f`/2, span starting at 0): the empty bar has no tip. For `L'` < `s_t` the tip is the span [0, `L'`]. With `s_t` 0.30 and `s_f` 0.60, overlap is not always true: at L = 0 it is false. `duel_dt` 0 changes nothing.

### F4. Meters and the end

The meters formula is defined as:

`m' = overlap ? max(0, m − V × h) : min(M0, m + pb_eff × h)` · `caught = (m' ≤ 1e-9)` · `lost = (not caught) and (t' ≥ DUEL_TIME − 1e-9)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| m, M0 | float m | M0 about 8–30 (20–30 before lure and line reductions; the plan check accepts 3 and above); m 0 to M0 | plan (`start_meters`) | The meters now and at the start |
| V | float m/s | 2.5–6.0 | plan, gear block (`reel_speed`) | The reel speed |
| pb_eff | float m/s | 0–4.0 (0 for Easy and Medium) | plan | The effective pull-back |
| h | float s | 0 to 1/60 | F3 | The sub-step time |
| t' | float s | 0–`DUEL_TIME` | duel timer | The elapsed time after this sub-step |

**Output Range:** `m` stays within [0, M0]; the most reeled in one tick is 6.0 × 0.1 = 0.6 m, the most dragged out 4.0 × 0.1 = 0.4 m. **Example:** a Pike at the starter set with m = 29 and M0 = 30, 0.5 s off the bar: 29 + 4.0 × 0.5 = 31, capped to 30. **Boundaries:** M0 = 3 with V = 6.0 (outside designed data, which starts at about 8 m; the plan check accepts it) is caught after 0.5 s in the bar; `pb_eff` 0 means the meters never rise; M0 is at least `METER_FLOOR` 3 (in designed data at least about 8), so a fight never starts already caught; nothing goes negative, infinite or divided by zero. Caught is tested first, and the tick stops at the first ending sub-step, so a fish cannot un-catch itself.

### F5. Required in-bar fraction

The required_in_bar_fraction formula is defined as:

`f_hi = (M0/T + pb_eff) / (V + pb_eff)` and `f_lo = M0 / (V × T)`

The real requirement lies in [f_lo, f_hi]: for `pb_eff` 0 they are equal; with pull-back, the free time out of the bar while `m = M0` (the start) pulls the requirement below `f_hi`. This restates and reconciles Fish & Pool Data F3, whose `f_req` is the upper form.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| M0, V, pb_eff | | as F4 | plan | |
| T | float s | 30 (safe 26–40, F6) | `DUEL_TIME` | The limit of the fight |
| f | float | 0 to below 1 | calculated | The fraction of T the tip must overlap |

**Output Range:** over designed data (M0 ≤ 30, T = 30, V ≥ 2.5) `f_hi` peaks at (30/30 + 4.0)/(2.5 + 4.0) = 5/6.5 = 0.769 (starter Pike) and never reaches 1; it would reach 1 only if M0 ≥ V × T (75 m at starter). **Boundaries:** V + pb_eff ≥ 2.5, so no division by zero; `pb_eff` → ∞ makes f → 1. F5 gives only the *required* fraction. How much of the time a player can actually keep the tip on the bar depends on `bar_speed`, `drift_speed`, `s_f` and `s_t`, and is measured in play, not computed here.

**Winnability (Normal quality, No lure, `T` = 30; M0 is 20–30 at starter and 17.0–25.5 = 20–30 × 0.85 with the tier-4 line):**

| Gear | Fish (rating, pb_eff) | M0 | Required f | In-bar seconds | Verdict |
|---|---|---|---|---|---|
| Starter, V 2.5 | Minnow (Easy, 0) | 20–30 | 20/75 to 30/75 = 0.267–0.400 | 8.0–12.0 | Winnable by skill, 18–22 s spare |
| Starter, V 2.5 | Perch (Medium, 0) | 20–30 | 0.267–0.400 | 8.0–12.0 | Winnable by skill (prototype: 9 of 10 caught) |
| Starter, V 2.5 | Pike (Super hard, 4.0) | 20–30 | f_hi 0.718–0.769 (f_lo 0.267–0.400) | 21.5–23.1 | Expert only; the prototype found Super hard "almost impossible" |
| Tier-4 set, V 4.6, line 0.15 | Minnow (Easy, 0) | 17.0–25.5 | 17/138 to 25.5/138 = 0.123–0.185 | 3.7–5.5 | Low requirement |
| Tier-4 set | Perch (Easy, 0) | 17.0–25.5 | 0.123–0.185 | 3.7–5.5 | Low requirement |
| Tier-4 set | Pike (Medium, 0) | 17.0–25.5 | 0.123–0.185 | 3.7–5.5 | Low requirement (the bar is faster, Medium 0.80 base) |

Arithmetic for the Pike row: `f_hi` = (M0/30 + 4.0)/(2.5 + 4.0): M0 20 gives (0.667 + 4)/6.5 = 0.718, M0 30 gives (1.0 + 4)/6.5 = 0.769; × 30 s = 21.5 s and 23.1 s. Because every fish now has the same M0, the required fraction no longer separates species; the difficulty difference lives in bar speed, tip size and pull-back (and cannot be read from this table).

At starter gear a Normal Pike is won by a player who can keep the tip on the bar for a fraction `s` of the fight when `f_hi(M0) ≤ s`, i.e. `M0 ≤ 30 × (6.5 s − 4)`: at s = 72% up to M0 20.4 m (about 4% of Pikes with M0 uniform over 20–30), at 74% up to 24.3 m (about 43%), at 75% up to 26.25 m (62.5%), at 77% every Pike (f_hi at most 0.769). These skill shares are an **assumption**, not a measurement (Open Questions 18 and 20). A plausibility check, also an estimate: at Super hard the fish bar moves for about 0.22 s (a typical move of about 0.33 bar lengths at 1.50) and rests for a mean of 0.8 s, so it rests about 80% of the time, and a 72 to 77% requirement means being on the bar through nearly every rest and some of the fast moves, which the starter pole (rise 0.75, below the 1.50 fast move) can only do by anticipating; this is consistent with the prototype's "almost impossible", and the prototype's bot (0.2 s reaction, no prediction) won 0% of Super hard.

The rating-ratio-1.25 step (pull-back factor 0 to 1.0, Medium to Hard, Pike base pull-back 1.6) costs 23 to 29 points of in-bar time at starter stats (Medium 0.267–0.400; Hard `f_hi` = (M0/30 + 1.6)/4.1 = 0.553 at M0 20 and 0.634 at M0 30: +0.286 and +0.234) and 21 to 23 points at tier-4 stats (V 4.6: Medium 0.123–0.185; Hard `f_hi` = (M0/30 + 1.6)/6.2 = 0.349 at M0 17 and 0.395 at M0 25.5: +0.226 and +0.210). The next step to Super hard (factor 2.5) adds another 0.165 (M0 20) and 0.135 (M0 30) at starter stats. No fish is made unwinnable by arithmetic (f_hi < 1); the harsh edge is Hard and Super hard at the starter gear, which the prototype found too strong (Open Questions 20).

### F6. DUEL_TIME

`T` = 30 s. **Check:** the largest in-bar time any designed fish needs at 100% is 30/2.5 = 12 s (a starter fish at M0 = 30) or 25.5/4.6 = 5.5 s (tier-4); the 40% outside-allowance rule on the starter at M0 30 gives `T ≥ 30/(0.6 × 2.5) = 20 s`. F5's `f_hi` for the starter Pike at M0 30 is (30/T + 4)/6.5: T = 40 gives 0.731, T = 30 gives 0.769, T = 26 gives (1.154 + 4)/6.5 = 0.793, T = 20 gives 0.846, and it reaches 1 at T = M0/V = 12 s. **The maths no longer forces the 26 s floor:** the old floor came from the Pike's M0 of up to 55 (unwinnable below 22 s), and with M0 at most 30 the formula allows down to just above 12 s, and the allowance rule down to 20 s. The safe range is **kept at 26–40 s** as a conservative tuning range (30 s is the length the prototype played; at T = 20 the starter Pike would need 84.6% in-bar time), so lowering the floor is a later balance decision, not a formula result. The data load fails a `DUEL_TIME` outside 26–40 s or one for which `f_hi` over the largest M0, the smallest V and the largest `pb_eff` reaches 1 (the second check now binds only at T of 12 s and below). 30 s is a limit, not a typical length: a starter fish with pull-back 0 needs M0/(V × f) = 20 to 30/(2.5 × f) s at in-bar fraction f, i.e. 11.4–17.1 s at 70% and 8.9–13.3 s at 90%; the prototype logged Medium catches of 7–15 s (51–94% on the bar), slightly below this range, which its unlogged lure and line values may explain (not reconciled). A starter Pike needs at least 21.5–23.1 s of in-bar time, so it ends at 22–30 s (prototype: up to 29 s).

### F7. Timestep

The max_relative_displacement formula is defined as:

`Δ = (max(rise_rate, fall_rate) + bar_speed) × h`; an overlap can be skipped only if `Δ > s_t + s_f`.

**Output Range:** with `h` ≤ 1/60 and designed data, `Δ` ≤ (1.5 + 1.5)/60 = 0.05 (the fastest pole and the fastest fish bar), below the smallest window s_t + s_f = 0.06 + 0.05 = 0.11, so no overlap is skipped. **Example:** a 0.1 s frame without sub-steps: starter set (rise 0.75) against a Perfect Super hard Pike (s_f 0.084, the Catch Roller's example; window 0.06 + 0.084 = 0.144): Δ = (0.75 + 1.50) × 0.1 = 0.225 > 0.144, so an overlap **can** be skipped, and the error is up to one tick (0.1 s) per entry or exit of the bar; sub-steps of 1/60 s give Δ = 2.25/60 = 0.0375, below 0.144, an error of at most 0.017 s, and make a hitch frame play like steady frames. With `MAX_SUBSTEP` 1/30 the worst Δ is 3.0/30 = 0.10, still below 0.11 but with a margin of only 0.01. The duel must tick from the loop that publishes Input's `hold` (ADR).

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

- **If `roll` fails** (`not_ready`, `invalid_*`), **or the plan breaks a range the fight depends on** (any value that is not finite; `rise_rate`, `fall_rate`, `reel_speed`, `bar_speed` or `drift_speed` of 0 or less; `tip_size` of 0 or less or above 0.30; `s_f` outside 0.05 to 0.60; `pb_eff` below 0; `M0` below `METER_FLOOR`): nothing has been spent, the picker stays open, and the failure is logged once. The plan is checked before `consume_lure`; the duel revalidates it because F2's clamp bounds and division and the "never still" rule rely on these ranges.
- **If the confirmed lure id is not in the Lures table**: the cast is refused before the roll, nothing is spent, the picker stays open, and the failure is logged once.
- **If `consume_lure` refuses** (the stock changed): nothing else is done, the picker stays open with its counts refreshed, and `mark_used` is not called.
- **If `mark_used` refuses after the lure was spent** (`unknown_pool`, `already_used`, `not_live`; it cannot happen while the world is frozen): the duel goes on, the failure is logged once, and the pool is left as it is.
- **If the pool record handed over has no id** (amendment A7 not applied): the cast is refused before the roll, the duel calls `leave_fishing(cancelled)` and the failure is logged once. Nothing is spent.
- **If the player confirms "No lure"**: the request uses all-zero lure effects, `consume_lure` is not called, and `mark_used` is still called: a cast is spent by casting, not by the lure.
- **If the confirm is pressed twice in the same frame**: Input coalesces them, and the second has no modal to act on after the picker closes.
- **If the player backs out of the picker**: `leave_fishing(cancelled)`; nothing is rolled or spent, and Pool Interaction offers the pool again after its cooldown.

**The fight**

- **If the tip and the fish bar never overlap before the timer ends**: the fish is lost at `DUEL_TIME`; with `pb_eff` 0 the meters never rose, with `pb_eff` above 0 they sat at `M0`.
- **If the player never holds the control**: the power level stays at 0, the tip is empty and never overlaps (F3), even with the fish bar at its lowest position; the fish is lost at `DUEL_TIME`.
- **If a fast fish-bar move is faster than the power level can rise or fall** (the Hard and Super hard speeds 1.10 and 1.50 against the starter rise 0.75): by design the player cannot follow the move and must anticipate the target and settle during the rest; no rule changes.
- **If the rest drift runs into the end of the bar** (a target within `drift_speed × half` of `lo` or `hi`, drifting towards it): the clamp holds the bar at the end until the flip, at most `half` = 0.6 s, the one case where the bar's position does not change; after the flip it moves away from the end (F2, AC-71).
- **If the meters reach 0 and the timer reaches `DUEL_TIME` in the same sub-step**: caught (F4 tests it first).
- **If `duel_dt` is 0, negative, or not a finite number**: no sub-step runs and nothing changes; a non-finite value is logged once.
- **If `duel_dt` is above `MAX_FRAME_DT`** (Scene Flow clamps it, so it should not happen): the duel does not clamp it again and plays it as given, in sub-steps (F3).
- **If a pause, a modal or a transition opens during the fight**: `duel_running` is false, so nothing advances; on resume the fight continues exactly where it stopped, and `hold` stays false until a fresh press.
- **If the window loses focus in the frame the fight would end**: Scene Flow opens the pause menu first and the duel does not run that tick (Scene Flow AC-09); the end is found by the sub-step that produces it, after Resume.
- **If a frame is long (up to 0.1 s)**: the tick is split into sub-steps (F3), so the outcome equals that of steady frames, except that `hold` is the same for the whole tick; a one-frame tap on such a frame moves the power level up to 0.075 at the starter pole instead of 0.0125. This is accepted.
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

- **If the player holds the control for the whole fight**: the power level sits at 1 and the tip covers the top `s_t` of the bar, so the fish bar overlaps only when `c_f ≥ 1 − s_t − s_f/2` (starter Pike: 1 − 0.06 − 0.06 = 0.88, against a highest centre of 0.94); the meters follow F4. Holding or never holding does not win by itself.
- **If a Perfect, Super hard Pike is hooked at the starter gear** (the hardest fish that can exist): its requirement is at most `f_hi` 0.769 for M0 30 (F5), a number the prototype found too strong in play (Open Questions 20), not an arithmetic impossibility.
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
- **A9, Catch Roller**: Open Question 6 (when pull-back acts) is resolved here (only while the tip is off the fish bar), and Open Question 10 (the order on confirm) is resolved here (roll, then `consume_lure`, then `mark_used`).
- **A10, Lures rule 7 and Inventory AC-57**: they say the picker's confirm spends the lure; the **duel** calls `consume_lure`, after the roll, when the picker reports the confirmed lure.
- **A11, Fish & Pool Data F3**: its `f_req` is the upper form of the requirement; Formulas F5 here gives the interval [f_lo, f_hi] and the winnability table.
- **A12, Gear & Stat Engine** (the note on the "overlap window" 0.22): it is now the full window in the power level, `tip_size + s_f` (the tip base size times the species' `tip_factor`, plus the fish bar), tested here as the tip span against the fish bar span (F3).
- **A16, the concept prototype (2026-11-29, `prototypes/fishing-duel-concept/REPORT.md`):** the matching amendments are being applied to `catch-roller.md` (start meters 20 to 30, `bar_speed` by tier, `drift_speed`, `tip_size`), `gear-stat-engine.md` (`marker_size` is the tip base size) and `fish-and-pool-data.md` (no species `bar_speed`, a `tip_factor`, no size-based meters) in the same pass; check them on re-review. **Not yet applied:** `design/ux/fishing-duel-hud.md` and `design/ux/catch-result-card.md` still describe a marker bracket, and the registry (`design/registry/entities.yaml`) still holds the old `meter_floor`, `start_meters` and `fish_dwell_*` wording.
- **A13, Input & Touch Controls** (Dependencies and Interactions rows): they list `hold` and `back` as what the duel reads in the Duel context; it also reads `menu(pause)`.
- **X2, Angler XP & Level (applied 2026-11-17):** rule 11, F8, the edge cases, the dependency rows, AC-53 and Open Question 9 here now make the `award` call and the XP and level fields of the card's result record part of the duel; the card's own line for them is amendment X4 of the XP GDD, not yet applied.
- **A15, Fishing Duel HUD UX spec decisions (applied 2026-11-29, `design/ux/fishing-duel-hud.md` Open Question 7).** Applied here: no scale pop on the timer; the result card owns the outcome and the duel draws no banner or catch flash; the duel hides its readouts on the outcome tick; species and stars shown from the start; the hold cue (the action button's pressed look plus the chevrons inside the fill, formerly the marker, amendment A16); the pool name in the right panel. Closes Open Questions 8, 16 and 17. The spec also lists Open Question 7, but that question (keyboard access to Give up) does not match these decisions and stays open.
- **A14, Lure Picker & Catch Result GDD, when designed:** the result card is opened by the duel on the outcome tick and owns a 0.5 s reveal (it can be dismissed at any time); the picker reports the confirmed lure and the duel closes it.

## Visual/Audio Requirements

*Drafted from `art-director`'s proposal. No art bible exists yet, so the principles below are assumed; review them against the bible once it exists (palette, font and size ladder, outline weight, the pip, chevron and ripple shapes, the motion rates, and consistency with the picker, the card and the pause menu). Everything is code-drawn for the MVP, readable at the 180 × 320 view with integer pixel positions, and **all animation runs on duel time**, so it freezes with `duel_running`.*

**Layout (a starting proposal for the duel HUD UX spec).** A top strip (y 0 to 32) with the species name, the rating badge (tier word on the tier colour plus 1 to 4 pips for Easy to Super hard) and the timer in 16 px digits; Scene Flow's pause button is reserved at the top right and nothing sits within 6 px of it. The **power bar** is 24 px wide and 240 px tall (one bar length = 240 px) in the left third, away from the right thumb's resting place, on a dark opaque panel. A right panel holds the pool name (with an optional shape per pool type) at the top, then the meters gauge (full at M0, draining to 0, with the number in 12 px digits) and a status word (decision 2026-11-28, `design/ux/fishing-duel-hud.md`; amendment A15). The **action button** is the one Input defines (reel glyph, Input rule 5), and it also shows the held state (pressed shifts it down 2 px and inverts it) together with the chevrons inside the power fill; before the first press a "HOLD TO REEL" hint pulses at 1 Hz in the water view below the panel and is removed at the first press. Touching anywhere outside the HUD buttons is still the hold.

**Feedback per event.**
- **The power fill** is drawn inside the power bar from the bottom up to `L × 240` px, rounded to whole pixels, with no tween and no trail (it is empty at 0, so nothing shows before the first press). Its top `s_t × 240` px (14 px for the starter Pike, 24 px for a starter Minnow; at least 14 px in designed data) is the **tip**, drawn **darker** than the body of the fill and with a 2 px bright top edge so it reads without colour; chevrons inside the fill show while held. The **fish bar** is a solid rectangle (12 to 144 px tall) with a small fish glyph, drawn 32 px wide (4 px wider than the power bar on each side) so the fill and its tip read against it; a dark tip inside a solid fish bar reads as "caught on the line". The fish bar is never drawn still: its slow rest drift is visible. (Provisional: the HUD UX spec still describes a marker bracket and must follow this change, amendment A16.)
- **Overlap (reeling):** the part of the tip inside the fish bar fills solid bright, the line is taut, the gauge ticks down with chevrons marching toward the rod (steps of 2 px per 0.5 s, not a flash), and the status word reads REELING.
- **Off the bar with the meters rising (dragged out):** the tip stays dark with no bright part, the line sags into a 3 px curve, the gauge refills with chevrons marching away, and the status word reads SLIPPING with a "+" by the number. The visual layer detects it from the meters increasing between ticks, so it needs no pull-back value.
- **Off the bar with nothing happening** (pull-back 0, or the meters pinned at M0 in the free seconds): the status word reads STEADY, the line is straight, and there is no chevron and no warning tint. A danger cue is never shown while the meters are pinned at M0, so the free start reads as safe, not broken.
- **Low meters** (under 20% of M0): the last gauge segment gets a 1 px highlight, with no flashing.
- **The timer:** white above 10 s; amber with a 1 px underline at 10 s or less; at 5 s or less a 2 px box around the digits and one frame of inverted digits once a second, with no scale pop (decision 2026-11-28, amendment A15). A 4 px time bar across the width drains left to right, and its last 10 s are hatched, not only recoloured.
- **The outcome:** the result card owns the outcome. The duel draws no banner and no catch flash, and no fish-glyph flash or desaturation. On the outcome tick the duel hides its readouts (top strip, time bar, power bar, readout panel and hold hint) and keeps only the frozen backdrop and line under the card. The result is applied on the tick it is known and the card opens on that same tick (rule 11); the card shows the banner for a **0.5 s reveal** that it owns, and it can be dismissed at any time (decisions 2026-11-28 and 2026-11-29, `design/ux/fishing-duel-hud.md` and `design/ux/catch-result-card.md`; amendment A15).
- **A pause, a hitch or a modal:** the whole screen holds still, with no tween across a `duel_dt` of 0 and the pulses and ripples frozen; after a resume the action button shows unpressed until a fresh press.

**Backdrop.** One static water scene drawn once into a layer: a neutral dark band at the top (no sky from the clock) and four flat water bands in the pool type's colour at 25 to 35% saturation, stepped darker with depth, with 1 px lighter dashes. The only animation is two or three ripple rings in the pool's ripple colour at under 1 Hz behind the line. The pool tint never carries identity alone: the pool name is shown, and optionally a shape per type (silver_shoal one ring, reed_pool three reed strokes, deep_pool two rings, moonlit_pool a crescent dot). All HUD text and the gauge sit on opaque dark panels, and the backdrop is always darker than every HUD element. Budget: about 40 rectangles and lines for the static layer, plus the rings.

**Principles (assumed).** Integer positions, no scaling or rotation; a fixed palette of about 16 neutrals and UI colours plus the 4 pool tints and the 4 badge colours (which Fish & Pool Data fixes); value order from the power fill's tip and the fish bar, then the meters and status, then the timer, then the backdrop; a 1 px dark outline on every HUD shape and every word on a dark plate; semantic colour always reinforced by text, shape or pattern.

**Accessibility.** Text contrast at least 4.5:1 against its plate, the power fill (body and tip) and fish bar at least 3:1 against the bar panel, and the tip at least 3:1 against the body of the fill (the yellow and orange badges need dark text). Every state has a non-colour cue: the tier word and pips, the bright overlapped tip against the dark tip (with the tip's bright top edge) with taut against sagging line and chevron direction and the status word for reeling against slipping, the box, hatching and inverted digits for the timer, the name and ripple shape for the pool. Nothing flickers above 2 Hz (the limit is 3 Hz), there are no full-screen flashes and no catch flash, and the Reduce flashing setting makes the hold hint solid, the chevrons and ripples static and the timer inversion steady from 5 s. Minimum text height is 7 px for secondary text and 8 px for primary labels, with 12 to 16 px digits for the meters and timer.

**Audio.** None is in the MVP (the brief). The cue moments for a later pass: hold start and release, entering and leaving the bar, the drag-out start, low meters, the ticks of the last 5 s, the catch, and the loss.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:fishing-duel` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

*Reference: the fishing-bar minigame of Stardew Valley, which the brief names; the duel keeps the bar and the catch-the-fish idea and drops the bounce.*

- **The power level answers the thumb on the same frame.** There is no momentum and no bounce: hold and it rises, let go and it falls, and a tap is a small, exact move (0.0125 of the bar at 60 Hz). At the starter pole the level crosses the bar in 1.33 s going up and 1.67 s going down. Against the fast-move speeds by tier (Easy 0.55, Medium 0.80, Hard 1.10, Super hard 1.50 bar lengths per second) the starter pole follows an Easy bar with room to spare, is just behind a Medium one (rise 0.75), and cannot follow a Hard or Super hard move at all: the player reads the target and gets there during the rest. This is the intended "less forgiving fish speed that rises with difficulty" of the prototype tester.
- **The fish can be read and learned.** It does not jitter and it is never dead: it travels in a straight line to a target, then drifts slowly in one direction, switches direction once, and darts again, so the player sees where it is going and has the rest to settle on it (the prototype's "resting still felt wrong"). A harder fish darts faster (1.50 against 0.55 bar lengths per second) and drifts faster (0.14 against 0.05), and a bigger fish has a smaller tip.
- **The first seconds are free.** While the meters are full the fish cannot drag line out, so a late start or a miss at the beginning costs nothing; pressure appears only after the player has reeled in some line and then loses the fish.
- **Pressure is readable.** Meters falling is line coming in, meters rising is the fish pulling it out, and a hard fish pulls only while the tip is off the bar, so the player's own mistake is what the pressure punishes.
- **The last tick counts.** Landing the fish in the final sub-step beats the clock, and the timer never overshoots 30 s.
- **A pause is a pause, and a hitch is not a punishment.** Nothing advances while the pause menu or a modal is open, and a long frame plays like steady frames.
- **One thumb.** A touch anywhere outside the HUD buttons is the hold; no precise target is needed.
- **Losing is quick and clear.** There is no game over: the fish gets away, the lure is spent, and the card says what it was (provisional).
- **Fights are short.** An Easy fish ends in about 4 to 7 s, a hard Pike can use the full 30 s; with the picker and the card a whole cast fits the brief's "short 1 to 2 minute skill duels".

All of this is checked in play on a phone, and the power bar's rates, the tip base size and `tip_factor`, the tier speeds, the drift speeds, `DUEL_TIME`, the dwell range and `FISH_MIN_STEP` are tuned in data (Open Questions 19 and 20).

## UI Requirements

This system owns the **content** of the duel screen; the layout belongs to the duel HUD UX spec. The picker and the result card belong to the Lure Picker & Catch Result screens, and the pause menu to Scene Flow.

- **Contents.** The power bar with its fill, the darker tip and the fish bar; the meters (a number in metres and a bar); the timer in seconds; the hooked fish's rating badge (the tier word and colour, never colour alone); the fish's species name and quality stars (shown from the start of the fight, Open Questions 8, resolved 2026-11-29).
- **Input.** A touch anywhere outside the HUD buttons, Space, or the action button is `hold`; the action button shows the reel glyph in the Duel context (Input rule 5). A HUD pause button publishes `menu` (Input), which opens Scene Flow's pause menu.
- **Readable at 180 × 320** and playable one-handed, with the power bar clear of the thumb's resting place.
- **No messages during the fight.** A refusal at the cast keeps the picker open (the picker owns its message); the fight itself shows no text beyond the HUD.

> **📌 UX Flag — Fishing Duel**: This system has UI requirements. In Phase 4 (Pre-Production), run `/ux-design` to create a UX spec for the duel HUD (`design/ux/fishing-duel-hud.md`) **before** writing epics. Stories that reference this UI should cite that spec, not this GDD directly.

## Cross-References

| This document references | Source GDD | Element referenced | Nature |
|---|---|---|---|
| `roll(request, seed)`, the plan, start meters (20 to 30), fish bar size, tier speed and drift speed, tip size, effective pull-back, spend order | `design/gdd/catch-roller.md` | Core Rules 1, 3, 12; F4 to F6; Open Questions 6 and 10 | Data dependency; amendment A9 |
| `enter_fishing`, the entry modal, `leave_fishing(outcome)`, `duel_running`, `duel_dt`, pause and Give up, focus loss | `design/gdd/scene-flow-transitions.md` | Core Rules 3, 4, 5, 7; F3; AC-09 | State trigger and rule dependency; amendment A7 |
| `hold`, `back`, `menu` in the Duel context | `design/gdd/input-touch-controls.md` | Core Rules 2, 4, 5; AC-29 | Ownership handoff |
| Rise, fall, reel, `marker_size` (the tip base size) and `compute` | `design/gdd/gear-stat-engine.md` | Core Rules 3, 7, 9; F6; the starter and tier-4 sets | Data dependency; amendment A12 |
| Species `xp`, quality and rating tier `xp_mult`, pull-back factors, `tip_factor`, `bar_size_min` and `bar_size_max` | `design/gdd/fish-and-pool-data.md` | Species, quality and rating tier tables; F3 | Data dependency; amendment A11 |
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

**Fixtures and mocks.** No test reads a real clock or real randomness. The duel is driven by `tick(duel_dt, duel_running)`, and its read-only snapshot (Core Rule 1) exposes the state, power level, fish bar, meters, elapsed time, outcome and hooked rating; F1 to F4 are called as pure functions. **CALLS** is one shared ordered call log that every spy appends to. **SF** is a Scene Flow stub with a scripted `duel_running` and `duel_dt` and scripted accept or refuse results for `leave_fishing` (`transition_running`, `wrong_state`). **INPUT** returns a scripted `hold` and counts reads; **BOT** is a closed-loop policy, `hold = (L < 0.5)`, read at the start of each tick. **ROLL** is a `roll(request, seed)` stub returning a plan or failing (`not_ready`, `invalid_*`), recording the request and counting the draws taken from its own source. **INV** spies `consume_lure(id)` (accept or refuse) and `add_fish(species, quality)` (ok, `stack_full`, another refusal) and exposes the equipped ids and the Hat slot. **SPAWN** spies `mark_used(id)` with the refusals `unknown_pool`, `already_used`, `not_live`. **PICKER** and **CARD** record `close`, `refresh_counts` and `open(outcome, stored, reason)`. **XP** is a spy of `award` that returns a scripted record (default `{ok: true, xp_gain: 10, xp_applied: 10, level_before: 1, level_after: 1, levels_gained: 0, capped: false}`) and **DEX** is a spy. **LURES** and **HATS** are table stubs (no lure and no hat give all-zero effects). **GEAR** is a `compute(ids, level)` stub that records `level`; **LEVEL** is 1 by default. **DATA** is a Fish & Pool Data stub for the XP lookups. **LOG** is a log spy and **SEED** the seed source. **DRAWS(...)** is a scripted fish-stream source (triples of `u_t`, `u_d`, `u_dir`) that repeats its last triple when exhausted and counts draws; **STREAM(seed, salt)** is the real stream, used only for relation tests (equal or different), never for pinned literals. **Fixture plans** (the Catch Roller plan's fields): **PIKE** is a starter Normal Pike, `tip_size` 0.06 (0.10 × 0.6), rise 0.75, fall 0.60, V 2.5, `s_f` 0.12, `bar_speed` 1.50, `drift_speed` 0.14, M0 30, `pb_eff` 4.0, Super hard, species xp 80. **MINI** has `tip_size` 0.30, `s_f` 0.60, rise 0.75, fall 0.60, V 6.0, M0 3.05, `pb_eff` 0, `bar_speed` 0.55, `drift_speed` 0.05 and DRAWS(0.0, 0.5, 0.7); under BOT it first overlaps at sub-step 10 (L 0.125 against a fish-bar bottom of 0.5 − 0.55 × 10/60 − 0.30 = 0.108; at sub-step 9 L 0.1125 against 0.1175 is not) and overlaps on every sub-step to tick 40, because L rises faster than the bar falls and then the bar rests at `lo` 0.30 (its bottom at 0). **HIGH** has `tip_size` 0.10, `s_f` 0.05, `bar_speed` 0.55, `drift_speed` 0.05, V 2.5, M0 10, `pb_eff` 0 and a constant DRAWS of (0.99, 0.5, 0.5), so a power level held at 0 (hold false) never overlaps (F3). Ticks are 1/60 s unless a criterion says otherwise. New criteria are numbered AC-69 to AC-73 and placed with their sections, so existing numbers stay stable.

**A. Entry, Picking, cancel, reset (rules 2 and 3; States)**
- **AC-01 [Unit]** Given Idle, when the fishing scene opens with pool record R (with `id`), then the state is Picking and the picker is open, ROLL, INV and SPAWN have 0 calls, and the held record deep-equals R. After the cast the snapshot shows L 0.0, meters M0 and elapsed 0.0 (the cast tick advances nothing).
- **AC-02 [Unit]** Given Picking, when `back`, then `leave_fishing(cancelled)` is called once and, after SF accepts, the state is Idle; roll, `consume_lure`, `mark_used` and `add_fish` have 0 calls and no card opens.
- **AC-03 [Unit]** Given Picking or Resolved, when ticks run (`duel_running` true by mistake, `duel_dt` 0.1, hold true), then the snapshot is unchanged and nothing is applied; a lure confirm while Idle, Fighting or Resolved is ignored (0 calls).
- **AC-04 [Unit]** Given a finished duel and a new entry with pool R2 and a different plan, then L is 0.0, the meters M0, elapsed 0, the outcome none, and the fish path restarts at 0.5 with its own stream.

**B. The cast (rules 4 and 5; Edge Cases: The cast)**
- **AC-05 [Unit]** Given a confirmed lure and everything accepting, then CALLS equals [roll, `consume_lure(id)`, `mark_used(pool.id)`, picker.close] in that order, `mark_used` is called once, and the state is Fighting on that tick.
- **AC-06 [Unit]** Given "No lure", then CALLS equals [roll, `mark_used`, picker.close], `consume_lure` has 0 calls, and every key of the request's lure effects is 0.
- **AC-07 [Unit]** Given ROLL fails with `not_ready` and with an `invalid_*` code, then the state stays Picking and the picker open, `consume_lure` and `mark_used` have 0 calls, repeated failing confirms write 1 log entry, and a later successful confirm proceeds and re-arms the log.
- **AC-08 [Unit]** Given a plan with a non-finite value, a rate or speed of 0 or less, `tip_size` 0 or 0.31, `drift_speed` 0, `s_f` outside 0.05 to 0.60, `pb_eff` below 0, or M0 2.99 (each tested), then it behaves as AC-07 and `consume_lure` has 0 calls; M0 exactly 3.0 is accepted.
- **AC-09 [Unit]** Given `consume_lure` refuses, then `mark_used` has 0 calls, the state stays Picking, and `refresh_counts` is called once.
- **AC-10 [Unit]** Given `mark_used` refuses with each of `unknown_pool`, `already_used` and `not_live`, then the state is Fighting and the fight runs, 1 log entry is written, and there is no refund call.
- **AC-11 [Unit]** Given a pool record with no `id`, then ROLL has 0 calls, `leave_fishing(cancelled)` is called once, 1 log entry is written, and INV and SPAWN have 0 calls.
- **AC-12 [Unit]** Given a confirmed lure id that is not in LURES, then ROLL has 0 calls, nothing is spent, the picker stays open, and 1 log entry is written.
- **AC-13 [Unit]** Given the confirm arrives twice in the same frame, then CALLS contains exactly one of each spend call.
- **AC-14 [Unit]** Given a confirm, then the request holds the record's type and size, the lure effects by id from LURES, the gear stats and `P` from `compute(equipped ids, LEVEL)` (`level` 1 by default, 4 after LEVEL is set to 4), the Hat-slot effects from HATS (zero for no hat or no Hats), and the SEED value.
- **AC-15 [Unit]** Given a full fight to either end, then the plan deep-equals the copy taken before the cast.

**C. Power level (rules 6 and 7; F1)**
- **AC-16 [Unit]** Given `power_level_step`: (0.50, hold, rise 0.75, h 1/60) gives 0.5125; (0.97, hold, h 0.1) gives 1.0 (1.045 clamped); h = 0 leaves the level unchanged; (0.50, no hold, fall 0.60, h 1/60) gives 0.49; (0.0, no hold, h 1/60) gives 0.0 (clamped, never negative).
- **AC-17 [Unit]** Given PIKE with hold false from the cast, then L stays 0.0 for 10 ticks; with hold true L is 0.75 at tick 60, 0.9875 at tick 79, 1.0 at tick 80 and still 1.0 at tick 100 (it stops at the top, no bounce).
- **AC-18 [Unit]** Given hold true for 10 ticks (L 0.125) and then false, then the next tick gives 0.115 (it falls at once, no momentum).
- **AC-19 [Unit]** Given one tick of 0.1 s with hold true from L 0.0, then INPUT is read once, L moves to 0.075, and a following 0.1 s release gives 0.015; a one-tick 1/60 tap from 0.0 gives +0.0125.
- **AC-20 [Unit]** Given the starter stats and the pattern "hold 6 ticks, release 9 ticks" from L 0.50, then one cycle moves it +0.075 (to 0.575) then −0.090 (to 0.485), a net −0.015 with a peak-to-peak of 0.090.

**D. Fish bar (rule 8; F2)**
- **AC-21 [Unit]** Given PIKE with DRAWS(0.8, 0.5, 0.3), then lo 0.06, hi 0.94, D 0.15, left 0.29, right 0.29; the first target is 0.824, travel 0.216 s, dwell 0.8 s, direction up (0.3 < 0.5); the bar is 0.5 at t = 0 and moves first, 0.65 at t = 0.1, 0.824 at t = 0.216, 0.852 at t = 0.416, 0.880 at t = 0.616 (the flip), 0.852 at t = 0.816 and 0.824 at t = 1.016 (segment 2 starts).
- **AC-22 [Unit]** Given PIKE with DRAWS(0.25, 0.5, 0.7) (the lower branch: x 0.145 < left 0.29), then the target is 0.205, travel 0.295/1.5 = 0.1967 s, dwell 0.8 s, direction down (0.7 ≥ 0.5), and the bar is 0.35 at t = 0.1, 0.205 at t = 0.1967, 0.149 at t = 0.5967 (the flip, 0.205 − 0.14 × 0.4) and 0.205 at t = 0.9967.
- **AC-23 [Unit]** Given PIKE with DRAWS(0.8, 0.5, 0.3) then (0.0, 0.0, 0.7), then segment 2 starts at 1.016 s from 0.824, `right` clamps to 0 and left is 0.824 − 0.15 − 0.06 = 0.614, the target is 0.06, travel 0.764/1.5 = 0.5093 s, dwell 0.4 s, direction down; the bar is 0.098 at t = 1.5, reaches 0.06 at 1.5253 s and is held there by the clamp until the flip at 1.7253 s, then drifts up to 0.088 (0.06 + 0.14 × 0.2) at t = 1.9253 s, where segment 3 starts.
- **AC-24 [Unit]** Given `u_t` 0 and 0.999999 from c = 0.5, then the targets are within 1e-6 of 0.06 and 0.94; given `u_d` 0 and 0.999999 the dwells are 0.4 and just under 1.2; given `u_dir` 0.4999999 and 0.5 the directions are up and down.
- **AC-25 [Unit]** Given `s_f` 0.60 and then 0.05, then the first target is at least 0.15 from c (0.60: in [0.30, 0.35) or [0.65, 0.70]) and c_f, drift included, stays within [0.30, 0.70] and [0.025, 0.975] respectively over 30 s of ticks.
- **AC-26 [Unit]** Given DRAWS cycling 0, 0.25, 0.75, 0.999999 for `u_t`, 0, 0.999999 for `u_d` and 0.1, 0.9 for `u_dir` at `bar_speed` 1.50 and `drift_speed` 0.14 over 30 s, then every target is within [lo, hi] and at least D from the current c, the draw count is a multiple of 3 at every tick boundary and at most 180 (60 segments of at least 0.5 s), and the bar stays within [lo, hi] at every sub-step. With `bar_speed` 0.22 the same run draws at most 84 (28 segments of at least 1.08 s).
- **AC-27 [Unit]** Given the F2 function with `s_f` 0.80 (outside designed data, injected directly), then D is capped to 0.10, the target from c = 0.5 is 0.60, and no NaN or division by zero occurs.
- **AC-28 [Unit]** Given PIKE with the same DRAWS and hold scripts all-true and all-false, then the fish-bar trace is identical at every tick (independent of the player and the power level).
- **AC-29 [Unit]** Given the same plan, SEED and hold script run twice, then the full trace (power level, bar, meters, elapsed per tick) and the outcome are identical; with a different seed the bar trace differs (only equal or different is asserted, never literal draw values).
- **AC-30 [Unit]** Given a cast, then ROLL is called once with (request, seed) and the duel takes 0 draws from ROLL's source; the fish stream is built once from `plan.seed` and the fixed salt (provisional on the ADR); the draws of a segment are taken when it begins (AC-73).
- **AC-71 [Unit]** *Drift is never still.* Given PIKE with DRAWS(0.8, 0.5, 0.3) (rest from t = 0.216 s to 1.016 s, flip at 0.616 s), then the bar position at the end of every 1/60 s sub-step k = 14 to 60 differs from the previous sub-step's: by +0.14/60 = +0.002333 (±1e-9) for k = 14 to 36, by +0.002147 at k = 37 (the sub-step containing the flip: 0.87776 at t = 0.6 to 0.879907 at t = 0.61667) and by −0.002333 for k = 38 to 60; no sub-step of the rest has a change of 0. Given `u_t` 0.999 and `u_dir` 0.2 (target 0.93942, drift up, travel 0.2929 s) then the bar is held at 0.94 from r = 0.0041 s to the flip at r = 0.4 s (the one allowed case of no change), 0.912 at r = 0.6 s and 0.884 at r = 0.8 s, and moves in every sub-step after the flip.
- **AC-72 [Unit]** *One flip per rest.* Given PIKE with DRAWS(0.8, u_d, 0.3) for `u_d` 0.5, 0.0 and 0.999999 (dwells 0.8, 0.4, just under 1.2), then over each rest the sign of the bar's movement per sub-step (ignoring a clamped hold) is up then down with exactly one change, at r = dwell/2 (t = 0.616, 0.416 and about 0.816 s); with `u_dir` 0.7 the sign is down then up with exactly one change; no other sign change occurs during the rest, and the fast move before it has the sign of target − c.
- **AC-73 [Unit]** *Three draws per segment.* Given the DRAWS spy and PIKE with DRAWS(0.8, 0.5, 0.3), then after the first sub-step the log is [u_t, u_d, u_dir] (3 draws, in this order); it stays 3 through sub-step 60 (t = 1.0 s) and becomes 6 at sub-step 61 (t = 1.0167 s, the first time past the segment start 1.016 s); the count is a multiple of 3 at every tick boundary; `u_dir` 0.4999999 gives up and 0.5 gives down; a segment that would start at exactly `DUEL_TIME` takes no draws.

**E. Overlap and meters (rule 9; F3, F4)**
- **AC-31 [Unit]** Given `s_t` 0.06 and `s_f` 0.12 with the fish bar at `c_f` 0.70 (span 0.64 to 0.76), then L 0.60 is false and L 0.64 (the tip's top touches the bar's bottom) is true; L 0.6399999995 is true and 0.6399999980 is false (the 1e-9 tolerance on the lower edge); L 0.82 (the tip's bottom 0.76 touches the bar's top) is true, 0.8200000005 is true and 0.8200000020 is false (the tolerance on the upper edge); L 0.83 is false.
- **AC-69 [Unit]** *Tip touch rule.* Given `s_t` 0.06, `s_f` 0.12, `c_f` 0.70 and L 0.80 (tip [0.74, 0.80]), then overlap is true although L itself is above the bar's top 0.76 (a rule that tested only L would say false); given L 0.03 with `s_t` 0.06 the tip is [0, 0.03] and with `c_f` 0.06 (span [0, 0.12]) overlap is true; given L 1.0 and `c_f` 0.88 overlap is true (tip [0.94, 1.0], bar top 0.94), with `c_f` 0.86 false (bar top 0.92 < 0.94); the body of the fill below the tip never counts (L 0.80, `s_t` 0.06, a bar spanning [0.20, 0.32] is false).
- **AC-70 [Unit]** *An empty bar never overlaps.* Given L 0.0 and the fish bar at its lowest position (`c_f` = `s_f`/2 = 0.06, span [0.0, 0.12]), then overlap is false; given the same bar and L 0.001 it is true; given HIGH or PIKE with hold false from the cast for 600 ticks, overlap is false on every sub-step and the meters equal M0 on every tick whatever the fish bar does.
- **AC-32 [Unit]** Given PIKE with hold true throughout and DRAWS(0.25, 0.5, 0.3) (target 0.205, travel 0.1967 s, drift up), then the first overlapping sub-step is 12 (L 0.15, bar 0.205467, bar bottom 0.145467, margin 0.0045) and sub-step 11 is not (L 0.1375, bar 0.225, bar bottom 0.165); the last is 29 (L 0.3625, tip bottom 0.3025, bar 0.245133, bar top 0.305133) and 30 is not (tip bottom 0.315, bar top 0.307467). The meters are 30.0 at tick 11, 29.9583 at tick 12 (30 − 2.5/60), 29.25 at tick 29 (30 − 18 × 0.04167), then rise 4.0/60 = 0.06667 per sub-step to 29.9833 at tick 40 and are 30.0 on every tick from 41 to 60 (capped, never above 30).
- **AC-33 [Unit]** Given `meters_step` with m 29, M0 30, V 2.5, `pb_eff` 4.0 and no overlap, then 30 sub-steps of 1/60 end at 30.0, and one step of h = 0.5 gives 31 capped to 30.
- **AC-34 [Unit]** Given HIGH with hold false for 600 ticks, then the meters equal M0 on every tick; with `pb_eff` 4.0 the same holds (the first out-of-bar seconds cost nothing); with `pb_eff` 0 the only outcome is lost.
- **AC-35 [Unit]** Given MINI under BOT, then the meters are 3.05 through tick 9, 2.95 at tick 10 (the first overlap), 0.05 at tick 39 (30 overlapping sub-steps × 0.1) and the outcome is caught at tick 40 (elapsed 40/60 s), not at tick 39, and the meters never go below 0. Given M0 3.0 and V 6.0 under the same policy, then it is caught at tick 39 (the 1e-9 tolerance).

**F. Tick, timer, end (rule 10; F3, F6, F7; Edge Cases: The fight)**
- **AC-36 [Unit]** Given HIGH with hold false and 1/60 s ticks, then at tick 1799 the state is Fighting (elapsed 29.9833), at tick 1800 it is lost with elapsed 30.0, and the lost outcome is applied exactly once; with 0.1 s ticks it ends on tick 300; with 0.07 s ticks it ends on tick 429, where only 0.04 s is played.
- **AC-37 [Unit]** Given 599 ticks of 0.05 and then one tick of 0.1, then elapsed is 30.0 and the outcome is lost, only 0.05 s was simulated in the last tick (the bar equals the path at 30.0), and further ticks change nothing.
- **AC-38 [Unit]** Given PIKE and the hold schedule true for [0, 1.0), false for [1.0, 1.5) and true for [1.5, 3.0), then one 0.1 s tick equals six 1/60 s ticks (the same hold per tick) at every 0.1 s boundary up to 3 s: power level, fish bar, meters and elapsed agree within 1e-9; a tick of 0.1 also equals 12 ticks of 1/120; a tick of 0.25 equals 15 steady 1/60 s ticks (the duel does not clamp `duel_dt` again).
- **AC-39 [Unit]** Given MINI under BOT at tick 38 (meters 0.15) and then `tick(0.1)`, then the catch happens at sub-step 2 of 6, elapsed is 40/60, L, bar and meters equal the state after 40 steady ticks, the other 4 sub-steps are not played, and `add_fish` is called once.
- **AC-40 [Unit]** Given the end check, then m' = 0 with t' = 30 is caught, m' = 1e-7 with t' = 30 is lost, m' = 5e-10 counts as caught, and t' = 30 − 5e-10 counts as reached while t' = 30 − 2e-9 does not; the order inside a sub-step is power level, bar, overlap, meters, timer, end (pinned by AC-32's sub-step 12, which overlaps only if both the level and the bar have already moved to their sub-step 12 values).
- **AC-41 [Unit]** Given `duel_running` false while `duel_dt` is 0.1 and hold true for 100 ticks, then every snapshot field and the draw count are unchanged and the hold is not latched; after the resume the trace equals a reference run that never paused.
- **AC-42 [Unit]** Given MINI under BOT at tick 39 (meters 0.05, the next sub-step would catch), when `duel_running` is false for 5 ticks, then the state is Fighting and `add_fish` has 0 calls; on the first running tick the outcome is caught, applied once.
- **AC-43 [Unit]** Given `duel_dt` of 0, −0.1, NaN, +inf and −inf, then no sub-step runs and the snapshot is unchanged; NaN and inf each log once per episode (0 and negative do not log), and the next valid tick re-arms the log.
- **AC-44 [Unit]** Given `DUEL_TIME` injected as 26 and then 40, then HIGH is lost at elapsed 26.0 and 40.0.
- **AC-45 [Static check, CI]** Given the duel's logic source, then it never reads a `delta` value and makes no `Time.*` or `OS.get_ticks*` call: its only time input is `duel_dt` and `duel_running`. A node adapter may receive `delta` from the engine (for example in `_physics_process`) and must not pass it on.

**G. Required fraction and data checks (F5, F6, F7)**
- **AC-46 [Unit]** Given `required_fraction(M0, V, pb, T)` with T 30 and a tolerance of 5e-4: starter V 2.5 with `pb_eff` 0, M0 20 gives 0.267 and M0 30 gives 0.400; Pike V 2.5, `pb_eff` 4.0, M0 20 gives f_hi 0.718 and f_lo 0.267, and M0 30 gives f_hi 0.769 and f_lo 0.400; Hard Pike V 2.5, `pb_eff` 1.6, M0 20 gives f_hi 0.553 and M0 30 gives 0.634; tier-4 V 4.6 with `pb_eff` 0, M0 17.0 gives 0.123 and M0 25.5 gives 0.185; tier-4 Hard Pike (`pb_eff` 1.6), M0 17.0 gives 0.349 and M0 25.5 gives 0.395; `pb_eff` 0 gives f_hi equal to f_lo; M0 20.4, 24.3 and 26.25 at the starter Pike give f_hi 0.720, 0.740 and 0.750.
- **AC-47 [Unit]** Given the F3/F4 step with an injected overlap schedule (Pike M0 30, V 2.5, `pb_eff` 4.0), then 17.9 s out of the bar followed by 12.1 s in is caught before 30 s, and 18.2 s out followed by 11.8 s in is lost.
- **AC-48 [Unit]** Given the data-load check of F7, then Δ = (1.5 + 1.5)/60 = 0.05 is below the smallest window s_t + s_f = 0.06 + 0.05 = 0.11 and passes; with `MAX_SUBSTEP` 1/30 it is 3.0/30 = 0.10 and passes (margin 0.01); with 0.1 it is 0.30 and the load fails.
- **AC-49 [Unit]** Given the data-load check of `DUEL_TIME` at M0 30, V 2.5 and `pb_eff` 4.0, then T 30 gives f_hi 0.769, T 26 gives 0.793 and T 40 gives 0.731 (all pass); T 20 gives 0.846 and fails only the safe-range check (26–40), not the f_hi check; T 12 gives f_hi 1.0 and fails the f_hi check (F6).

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
- **AC-65 [UI, manual, provisional]** Retained screenshots in `production/qa/evidence/` of the duel HUD (the hooked fish's rating name and colour, the power bar with its fill and darker tip, the fish bar, meters and timer), the result card for caught, `stack_full` and lost, and the picker after a refusal with refreshed counts.
- **AC-66 [UI, manual, provisional]** Given a build with a forced 0.1 s frame, a pause and resume, and a one-frame tap at the starter pole, then the recorded log shows: the forced frame moves the power level by exactly one hold tick of 0.1 s (+0.075 from an empty bar), the pause and resume leave every snapshot field equal to its value before the pause, and the one-frame tap at 60 Hz moves it +0.0125; a playtest note says none of the three felt unfair (advisory).

**L. Performance (a proposal: the GDD states no budget)**
- **AC-67 [Performance, advisory, proposal]** On the reference development machine, headless, PIKE over 1800 ticks of 1/60 has a mean of at most 0.05 ms per tick and a worst tick of at most 0.25 ms; over 300 ticks of 0.1 s (6 sub-steps) a mean of at most 0.30 ms; `Performance.OBJECT_COUNT` changes by 0 over the run (no per-tick allocation); on the lowest supported phone a profiler capture shows at most 0.5 ms per tick. The thresholds are proposals for the lead-programmer and producer to confirm against the project's performance targets.

## Open Questions

| # | Question | Owner | Resolve by |
|---|---|---|---|
| 1 | **Which loop ticks the duel.** Input publishes `hold` once per physics frame and Scene Flow's `duel_dt` is a frame time, but no GDD names the loop or the tick rate (**NOT FOUND**). The duel must tick from the loop that publishes `hold` | ADR | Architecture phase |
| 2 | **The seed and the fish stream.** How `plan.seed` is made, the salt that keeps the fish stream apart from the roll's three draws, and the draw-source seam for tests | ADR, Catch Roller OQ4 | Architecture phase |
| 3 | **RESOLVED 2026-11-29 (concept prototype, `prototypes/fishing-duel-concept/REPORT.md`, one tester): the one-control power-bar duel feels good** ("much better now" after the drifting bar, the power bar with a dark tip, and tier-based fish speeds with 20 to 30 m of line; Medium "not too hard and not too easy"). Original: **Prototype the feel.** Still open from it: a fresh player (Open Questions 18), a phone (19) and the Hard and Super hard numbers (20) | game-designer, `/prototype` | Done; see 18 to 20 |
| 4 | **SUPERSEDED 2026-11-29 by Open Questions 20.** Original: the starter-gear Normal Pike needed 77 to 90% in-bar time (F5). With start meters at 20 to 30 m it needs 72 to 77% (F5), and the prototype found Super hard "almost impossible" | game-designer, playtest | See 20 |
| 5 | **The tier-4 Minnow, Perch and Pike** need only 3.7 to 5.5 s of in-bar time (12 to 18% of the fight, F5): a low requirement. Since every fish now has the same M0, the difference between fish lives in bar speed, tip size and pull-back; whether they are still too easy at tier-4 is a balance flag for the owners | Gear & Stat Engine, Fish & Pool Data | Balance pass |
| 6 | **A reload mid-duel.** A duel is not saved; whether a spent lure is refunded is open | Save & Load, Scene Flow OQ4 | When Save & Load is designed |
| 7 | **Keyboard access to Give up.** Input has no up and down navigation in the Modal context, so a keyboard player cannot reach it | Input, Scene Flow OQ3 | Before the HUD ships |
| 8 | **RESOLVED 2026-11-29 (amendment A15; decision 2026-11-28 in the HUD UX spec): the species and the stars are shown from the start.** Original question: **Show the species during the fight?** The GDD shows the species name and the quality stars from the start (provisional); hiding them until the catch is a possible surprise | UX spec | When the duel HUD is specified |
| 9 | **The level is resolved (amendment X2, 2026-11-17):** it comes from `get_level()` of Angler XP & Level, which is designed (the stand-in is level 1 until it is built). **The worn hat** still comes from Hats, not designed (the stand-in is no effects) | Hats | When Hats is designed |
| 10 | **The lost-fish card** shows what got away (provisional); the Give up path shows no card | Lure Picker & Catch Result GDD | When it is designed |
| 11 | **No duel sky.** The brief puts day and night tint out of scope; the World Clock GDD and the systems index still list a soft duel dependency (amendment A8) | World Clock, systems index | Next index pass |
| 12 | **Amendments A7 to A14** (Scene Flow hand-over of the pool id, the index, Catch Roller OQ6 and OQ10, Lures and Inventory wording on who spends the lure, Fish & Pool Data F3, Gear's window wording, Input's duel row, the Lure Picker & Catch Result card contract) are listed in Dependencies and not applied | each owner | Before the Core layer is reviewed |
| 13 | **A one-frame tap on a hitch frame** moves the power level up to 0.075 instead of 0.0125 (accepted, Edge Cases); revisit if the playtest finds it unfair (not tested in the prototype, which had no hitch frames) | game-designer, playtest | Prototype |
| 14 | **The spinner's meter cut overstates its help against a Pike** (Difficulty Rating OQ4); revisit with the prototype | Difficulty Rating, Lures | After the prototype |
| 15 | **The performance budget** in AC-67 is a proposal | lead-programmer, producer | Architecture phase |
| 16 | **RESOLVED 2026-11-29 (amendment A15): the card owns the outcome, the banner and the 0.5 s reveal, and the duel hides its readouts on the outcome tick.** Original: **The card's 0.5 s reveal** (Visual/Audio) is provisional: the card opens on the outcome tick and owns the reveal, and may be dismissed at any time (A14) | UX spec, Lure Picker & Catch Result GDD | When the card is specified |
| 17 | **RESOLVED 2026-11-29 (amendment A15): the hold cue is the action button's pressed look plus the chevrons inside the fill (formerly the marker), and a "HOLD TO REEL" hint before the first press.** Original: **The held indicator.** The art-director proposed a "HOLD" strip; this GDD uses Input's action button as the indicator, and the layout is the UX spec's | UX spec | When the duel HUD is specified |
| 18 | **A fresh-player test.** The prototype had one tester who saw every build. Its signals are weak: win rate rising with practice is not shown in the log; distinct difficulties are supported for Easy and Medium against Super hard but not for Hard (almost no Hard duels logged); coming back after a loss is weak support. Run a first-impression test with a tester who has not seen the builds, tag each duel with a build id, and log Hard fish | game-designer, playtest | Before the duel is marked Approved |
| 19 | **Phone and touch.** Touch input, the phone feel and the web export were not tested in the prototype (keyboard and mouse only); the technical director's web-export spike still stands. Check the hold-anywhere touch and the tip size against a thumb on a 180 × 320 view | game-designer, technical-director | First playable |
| 20 | **Hard and Super hard pull-back at starter gear.** In the prototype the Pike (Super hard) was "almost impossible" because it pulls back too much, and the bot (0.2 s reaction, no prediction) won 0% of Super hard and 24% of one Hard case. This GDD leaves the numbers (pull-back factors 0 / 0 / 1 / 2.5, F5: Super hard needs 72 to 77% in-bar time at starter V 2.5) unchanged and defers tuning to gear, fish and lure data; the fast moves of 1.10 and 1.50 bar lengths per second are also faster than the starter pole's 0.75 rise, so decide whether that is intended difficulty or unfairness | game-designer, Catch Roller, Gear & Stat Engine, Fish & Pool Data | Balance pass |
| 21 | **The wall pin.** A rest drift into the end of the bar holds the bar still for up to 0.6 s (F2, AC-71), the one exception to "never still". Keep the clamp (as in the prototype) or reflect the drift off the end if play shows the pause is noticeable | game-designer, playtest | Prototype or first playable |
