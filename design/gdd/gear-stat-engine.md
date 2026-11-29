# Gear & Stat Engine

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-29
> **Last Verified**: 2026-11-01
> **Revision note (2026-11-29)**: wording only, no gear number changed. The duel prototype (`prototypes/fishing-duel-concept/REPORT.md`) turned the old sized marker into a power level with a darker tip; `marker_size` keeps its id and is now the tip base size, and Open Question 8 is partly answered.
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Gear & Stat Engine defines the fishing gear the player can own (twelve pieces: four tiers each of Pole, Reel and Line) and one pure function that turns the equipped pieces into the stats the fight uses and into the player's power. Better gear makes the power bar quicker to rise and fall, the tip at its top thicker, the line quicker, the fish's pull-back weaker, and raises the single power number the difficulty rating compares with each fish; a level raises only that power number, and a skill tree for real stats is planned for later. It keeps no state: the Inventory says what is equipped, the Fishing Duel plays the stats, the Difficulty Rating reads the power and the Shop sells the pieces.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Angler XP & Level (its pure function level_bonus_for; the level is an argument of compute)`

## Overview

Gear & Stat Engine defines the fishing gear the player can own and turns what is equipped into the numbers the fight uses. It holds a small table of Poles, Reels and Lines, four tiers of each, every piece with its own mix of effects and a price, and one pure function that takes the equipped Pole, Reel and Line and returns the effective stats: how fast the power level rises and falls, how fast the line is reeled in, how thick the tip at the top of the power bar is (the stat `marker_size`, the tip base size; formerly the size of the marker), how much the line shortens the distance, and how much the fish's pull-back and bar movement are reduced. The same function also returns the player's power, a single number that is 1.0 for a new player with starter gear and grows with better gear and with level, which the difficulty rating compares with each fish. The level raises only that power number, not the fight's stats; a skill tree that spends a skill point per level on real stats is planned for later and is not part of this design. The system keeps no state of its own: the Inventory says what is equipped, the Fishing Duel plays the stats, the Difficulty Rating reads the power, and the Shop sells the pieces.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. Two parts, no state.** This system is (a) a read-only table of gear pieces and (b) a pure function, `compute`, that combines the equipped pieces and the level into effective stats and player power. It keeps no record of what is owned or equipped and changes nothing: callers pass the equipped piece ids and the level each time, and equal inputs always give equal results. The table is loaded once at boot, validated (rule 11) and never changed while the game runs.

**2. Three gear slots.** Gear is **Pole**, **Reel** and **Line**. The Lure slot and the Hat slot are not gear here: a lure's effects reach the Catch Roller as arguments (Lures), and a hat's luck and boosts belong to Hats. Neither enters the effective stats or the player power. A player is **able to fish** only with a Pole, a Reel and a Line equipped.

**3. The piece row.** A piece has an `id`, a `name`, a `slot` (`pole`, `reel` or `line`), a `tier` (1 to `MAX_TIER`, which is 4), the stats of its slot, and a `price` in coins: the starters (tier 1) are free and have price 0; every upgrade (tier 2 to 4) has a whole-number price from 1 to `GEAR_PRICE_MAX` (9999). Every piece has exactly the stats of its slot and no others:

| Slot | Stat | Meaning |
|---|---|---|
| Pole | `rise_rate` | How fast the power level rises while the player holds, in bar-lengths per second |
| Pole | `fall_rate` | How fast the power level falls when the hold is released, in bar-lengths per second |
| Pole | `bar_slow` | The fraction by which the fish bar's movement is slowed (0 to 1) |
| Reel | `reel_speed` | Metres of line reeled in per second while the tip touches the fish bar |
| Reel | `marker_size` | The **tip base size**: the thickness of the darker tip at the top of the power bar, as a fraction of the bar, for a fish with tip factor 1.0. The effective tip in a fight is `marker_size` × the species' tip factor (Fish & Pool Data: Minnow 1.0, Perch 0.8, Pike 0.6) |
| Reel | `pull_back_reduction` | The fraction by which the fish's pull-back is reduced (0 to 1) |
| Line | `meter_reduction` | The fraction by which the line shortens the fish's start meters (0 to 1) |
| Line | `pull_back_reduction` | The fraction by which the fish's pull-back is reduced (0 to 1) |
| Line | `bar_slow` | The fraction by which the fish bar's movement is slowed (0 to 1) |

**4. Four tiers per slot.** The MVP has twelve pieces. Tier 1 of each slot is the starter, and a new game gives the player all three starters (the Inventory does this):

| Slot | Tier 1 (starter) | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| Pole | `wooden_pole` Wooden Pole | `bamboo_pole` Bamboo Pole | `fibreglass_pole` Fibreglass Pole | `carbon_pole` Carbon Pole |
| Reel | `basic_reel` Basic Reel | `geared_reel` Geared Reel | `ball_bearing_reel` Ball-bearing Reel | `pro_reel` Pro Reel |
| Line | `cotton_line` Cotton Line | `nylon_line` Nylon Line | `braided_line` Braided Line | `fluorocarbon_line` Fluorocarbon Line |

The numbers of each piece are in Formulas. Gear is a **ladder**: within one slot every higher tier is at least as good as the one below in every stat and costs more, so a higher tier is never worse. (Gear is the player's main way to turn a Super hard fish into a fair one; lures, by contrast, differ in flavour.) Each upgrade piece (tier 2 and above) improves all three of its slot's stats over the tier below it. A player may buy any tier directly: skipping tiers is allowed, and no level is required.

**5. Identifiers.** Every piece id is lowercase letters, digits and underscores, starting with a letter, unique in the table, and **never renamed, reused or removed** once the game has shipped with it, because the Inventory and the save store ids. The `name` is display text and may change. Lookups that list pieces return them in file order (slot by slot, tier ascending).

**6. `compute`.** The function takes the equipped Pole, Reel and Line ids and the level (a whole number from 1; the caller passes `get_level()` of Angler XP & Level, or 1 when it has no level), and returns: the **effective stats**, the **gear power** and the **player power**. It returns an error and no stats if the level is not a whole number of at least 1 (`invalid_level`, checked first), and then, taking the Pole, the Reel and the Line in that order and stopping at the first problem, if a slot is empty (`slot_empty`), an id is unknown (`unknown_id`) or a piece is in the wrong slot (`wrong_slot`); it never fills a missing slot with a default piece. This system sets no maximum level: a level above the cap of Angler XP & Level gets that system's capped bonus.

**7. Effective stats.** The effective stats are the stats of the equipped pieces: `rise_rate` and `fall_rate` from the Pole; `reel_speed` and `marker_size` from the Reel; `meter_reduction` from the Line. Two stats are shared by two pieces and are combined by multiplying what is left: `pull_back_reduction = 1 − (1 − Reel.pull_back_reduction) × (1 − Line.pull_back_reduction)` and `bar_slow = 1 − (1 − Pole.bar_slow) × (1 − Line.bar_slow)`. Each combined value is below 1 by construction, and the per-piece limits of Formulas make the combined `bar_slow` at most 0.51, below `BAR_SLOW_CAP` (the Catch Roller keeps the fish bar's speed above 40% of its unslowed speed, which is now set by the rating tier; `bar_slow` scales the fast move, not the resting drift); validation fails a table that could exceed it, and nothing is clamped. The level does **not** change any effective stat. For the starter gear the effective stats are the starter values of Formulas (reel speed 2.5 m/s, no reductions, no slow-down).

**8. Player power.** `gear_power` is one number, 1.0 for the starter gear, that grows as any stat improves (Formulas F2). **Player power** `P = gear_power × (1 + level_bonus)`, where `level_bonus` is `level_bonus_for(level)` of Angler XP & Level (F3): 0 at level 1, rising with every level and flattening toward a ceiling of 0.40 at that system's level cap of 30. That system owns the rule, the curve and the cap; this system only applies the bonus (amendment X1, 2026-11-17: this replaced the provisional stand-in `LEVEL_BONUS_PER_LEVEL × (level − 1)`). So `P` is exactly 1.0 for a new player with starter gear at level 1 (the value `P_START` of Fish & Pool Data). `P` depends on gear and level only: never on the lure, the hat or the pool. The Difficulty Rating compares `P` with a fish's challenge; this system only produces it. `P` is bounded only through the bonus ceiling: at the level cap it is `gear_power × 1.40`. `gear_power` counts every stat, including pull-back, which has no effect in a fight rated Easy or Medium; pull-back therefore raises `P` a little on fights where it does nothing (a compromise in the weights, recorded in Open Questions).

**9. The level acts on the rating, not on the fight.** By the user's decision, a higher level raises player power and so lowers a fish's rating, but does not change a single effective stat: a fight against the same fish plays exactly the same at level 1 and level 20 with the same gear. The rating can therefore say a fish has become easier (and its pull-back tier can drop with it) while the bar, the meters and the reel speed are unchanged. This is accepted until the skill tree below exists.

**10. A planned skill tree (not designed, not implemented).** Each level is to give the player a skill point that can be spent in a fishing skill tree, adding power to the effective stats and other things. It is planned for later and nothing for it is built here: there is no skill field in the pieces, no skill input to `compute`, no placeholder stat. When the tree is designed, `compute` will take its bonuses as one extra argument, and the level may then also act on the stats through the tree. Until then `compute` has exactly the three equipped ids and the level as its inputs.

**11. Validation.** After the table is read, one ordered validation runs and collects every failure (Formulas lists the checks and codes): the table exists; ids are valid and unique; each slot has exactly the tiers 1 to `MAX_TIER`, each once; each piece's stats are finite numbers inside their ranges; each higher tier is at least as good in every stat and costs more; each starter has the starter values that define `gear_power` 1.0; each price is a whole number from 1 to `GEAR_PRICE_MAX`. Nothing is clamped to make it pass, and no built-in fallback table exists.

**12. Lookups.** Read-only lookups: a piece by id; all pieces in file order; the pieces of one slot in tier order; the starter piece of each slot; `compute`. A missing id is an error (`unknown_id`), never a default piece, and lookups return copies.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Unloaded | The table has not been read | Game start | `load` |
| Ready | Every check passed (warnings allowed); lookups and `compute` answer | `load` with no failure | Never |
| Invalid | One or more checks failed | `load` with a failure | A new `load` (Retry from the boot error screen) that re-reads the file |

Lookups and `compute` answer only in Ready; otherwise they return `not_ready`. `load` while Ready is refused with `already_loaded`. `compute` itself has no state: it is a pure function of its inputs and the table.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Fishing Duel | Reads | The effective stats of the equipped gear (`rise_rate`, `fall_rate`, `reel_speed`, `marker_size`, `pull_back_reduction`, `bar_slow`, `meter_reduction`). The duel reads `marker_size` as the tip base size and multiplies it by the species' tip factor; the line drains only while the tip touches the fish bar, so the overlap window is `marker_size` × tip factor + the fish bar width | This system defines the stats; the duel owns the simulation |
| Catch Roller | Reads | `meter_reduction`, `bar_slow`, and the stats it passes into the catch plan | This system defines the stats; the roller owns the formulas |
| Difficulty Rating | Reads | The player power `P` for the equipped gear and the level | This system defines `P`; the rating system owns the comparison |
| Inventory & Currency | Is read by and calls | The Inventory owns what is owned and equipped and the starter gear; it calls `compute` with the equipped ids; gear piece ids are item definitions | Inventory owns counts and slots |
| Shop | Reads | Piece names, slot, tier, stats and `price` | Shop owns what it stocks and when |
| Inventory & Equipment Screen | Reads | Piece stats and the effective stats, for the stat deltas shown when comparing | The screen owns layout |
| Pool Interaction & Entry | Reads | Whether Pole, Reel and Line are equipped ("able to fish"); `compute`'s `slot_empty` error is the signal | Pool Interaction owns the prompt |
| Angler XP & Level | Calls | `level_bonus_for(level)`, a pure function that returns the level bonus (0 to `LEVEL_BONUS_MAX`, 0.40); the callers pass `get_level()` as the `level` of `compute` | Angler XP & Level owns the rule, the curve and the cap; this system keeps the `P` formula and the `invalid_level` check |
| Save & Load | Stores ids | The ids of owned and equipped pieces, never values | Save owns the file |
| Scene Flow & Transitions | Provisional | An Invalid result must end boot in the BootError screen | Scene Flow's boot rule must also wait for this table |
| Lures, Hats, Fish & Pool Data | None | Lure effects and hat boosts are passed elsewhere; this system names no species, pool type or lure | |

> **→ becomes an ADR**: how the table is stored and loaded, how `compute` is exposed to the duel's fixed-step loop and to the UI preview, and how "read-only" is enforced in GDScript is the same technical decision as for the other data tables (`/architecture-decision`).

## Formulas

Notation: `pb` = `pull_back_reduction`, `bs` = `bar_slow`. All numbers are placeholders to be tuned in play; a tuning script over the final table is the first test to write. Tuning constants are data, not code, and are checked when they load.

**The twelve pieces** (a tier-1 starter is free; every upgrade improves all three stats of its slot; prices in coins, set by the pricing rule below and the user's choice of about three hours to earn the whole set):

| id | Tier | Stats | Price |
|---|---:|---|---:|
| `wooden_pole` | 1 | rise 0.75, fall 0.60, bs 0 | 0 |
| `bamboo_pole` | 2 | rise 0.85, fall 0.68, bs 0.05 | 95 |
| `fibreglass_pole` | 3 | rise 0.95, fall 0.76, bs 0.10 | 360 |
| `carbon_pole` | 4 | rise 1.05, fall 0.84, bs 0.15 | 960 |
| `basic_reel` | 1 | speed 2.5, tip 0.10, pb 0 | 0 |
| `geared_reel` | 2 | speed 3.1, tip 0.12, pb 0.10 | 145 |
| `ball_bearing_reel` | 3 | speed 3.8, tip 0.15, pb 0.20 | 540 |
| `pro_reel` | 4 | speed 4.6, tip 0.20, pb 0.30 | 1440 |
| `cotton_line` | 1 | meter 0, pb 0, bs 0 | 0 |
| `nylon_line` | 2 | meter 0.05, pb 0.10, bs 0.05 | 120 |
| `braided_line` | 3 | meter 0.10, pb 0.20, bs 0.10 | 450 |
| `fluorocarbon_line` | 4 | meter 0.15, pb 0.30, bs 0.15 | 1200 |

In the piece table, "tip" is the stat `marker_size` (the tip base size). The starter stats (rise 0.75 and fall 0.60 bar-lengths per second, reel speed 2.5 m/s, tip base size 0.10, no reductions) define `gear_power` 1.0. The rise is faster than the fall for a floaty feel. Fish bar speed is now set by the rating tier (0.55, 0.80, 1.10 and 1.50 bar-lengths per second for Easy to Super hard, Fish & Pool Data and Catch Roller), so the starter power level (0.60 down, 0.75 up) can follow an Easy fish bar's fast move (0.55) but not a Hard or Super hard one (1.10, 1.50), and only just fails to follow Medium (0.80): from Medium up the player must lead the fish rather than trail it, and the tip's overlap window gives the slack. The overlap window is the effective tip plus the fish bar width, and the effective tip is the tip base size times the species' tip factor. For starter gear against a Normal fish with no lure: a Pike has 0.10 × 0.6 = 0.06, plus its 0.12 bar, a window of 0.18 (hard but possible); a Perch has 0.10 × 0.8 = 0.08, plus 0.20, a window of 0.28; a Minnow has 0.10 × 1.0 = 0.10, plus 0.30, a window of 0.40 (all before lure effects). **Design requirement (duel prototype):** gear must be able to make the power bar faster or slower; this is met by the Pole's `rise_rate` and `fall_rate`. The starter values were played in the prototype (`prototypes/fishing-duel-concept/REPORT.md`) and the Medium fish felt "not too hard and not too easy"; that is one internal tester, so the values stay provisional (Open Question 8).

**Combined stats of a full set:**

| Set | `pb` combined | `bs` combined |
|---|---:|---:|
| Tier 1 | 0 | 0 |
| Tier 2 | 0.19 | 0.0975 |
| Tier 3 | 0.36 | 0.19 |
| Tier 4 | 0.51 | 0.2775 |

**Pricing rule.** The tier budgets are 120, 450 and 1,200 coins for tiers 2, 3 and 4, and a piece costs the budget times a slot weight of 0.8 (Pole), 1.2 (Reel) or 1.0 (Line), rounded to the nearest 5, so the full set costs 360, 1,350 and 3,600. The Reel is the strongest slot (it holds 57% of tier-4 power against 20% for the Pole and 23% for the Line), so it is the dearest; if it still dominates in play, retune the stat steps rather than widening the price weights. The prices give, at about 11 to 35 coins per cast and 1.3 casts per minute: the first upgrade in about 10 minutes, a full tier-2 set in about 20 minutes, tier 3 in about an hour, and all twelve pieces in about 3 hours (about 250 casts). Skipping a tier wastes the cheaper step, which is allowed.

**Constants owned here**

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `MAX_TIER` | 4 | fixed | data file | The 12-piece table and F4 |
| `GEAR_PRICE_MAX` | 9999 | 2000–99999 | data file | The shop layout, or tier-4 prices above it |
| `GRIP_REF_BAR` | 0.12 | 0.10–0.20 | data file | The tip index (`markerGrip`) strength (Pike's bar is 0.12; revisit, Open Question 13) |
| `W_POLE`, `W_REEL`, `W_METER`, `W_PB`, `W_BS`, `W_GRIP` | 0.38, 0.43, 0.28, 0.29, 0.24, 0.28 | each above 0 and at most 0.6, total 1.5–2.4 (compared within 1e-9) | data file | A weight of 0 would make a stat count for nothing and break monotonicity; at a total of 1.5 a full tier-2 set gives 1.23, below Pike Hard's 1.257; at 2.4 a full tier-4 set gives 2.84 |
| `BAR_SLOW_CAP` | 0.6 | from the combined limit `1 − (1 − BAR_SLOW_PIECE_MAX)²` (0.51) up to 0.6 | data file | Above 0.6 the fish bar goes below 40% of its unslowed (rating-tier) speed; below the combined limit a valid table could exceed it |
| `RISE_MAX`, `FALL_MAX` | 1.5, 1.2 | each 1.2–1.8 | data file | The power level becomes too twitchy to hold steady |
| `REEL_SPEED_MAX` | 6.0 | 4.6–6.5 | data file | A 55 m Pike is reeled in under 9 s |
| `MARKER_MAX` | 0.30 | 0.20–0.30 | data file | Above 0.30 the tip is too forgiving against a thin bar such as Pike's; below 0.20 the tier-4 reel does not fit |
| `PB_PIECE_MAX` | 0.40 | 0.30–0.50 | data file | The combined reduction approaches 1 (combined at most 0.64) |
| `BAR_SLOW_PIECE_MAX` | 0.30 | 0.30–0.3675 | data file | The combined slow exceeds the cap (combined at most 0.51) |
| `LINE_METER_MAX` | 0.20 | 0.15–0.286 | data file | The 3 m floor hides the line's value; below 0.15 the tier-4 line does not fit |

The level-bonus constants (`LEVEL_BONUS_MAX`, `LEVEL_BONUS_SHAPE`, `LEVEL_CAP`) belong to Angler XP & Level and are not constants of this table; the provisional `LEVEL_BONUS_PER_LEVEL` was removed with amendment X1. The catchability rule `OUTSIDE_ALLOWANCE_MIN` (0.40, from Fish & Pool Data) and the duel timer `T` (30 s, provisional) are not constants of this table: they arrive with the fish data as arguments of F6.
| `RATING_MARGIN_WARN` | 0.02 | 0.01–0.05 | data file | Too many or too few warnings |

**Checks and codes.** `load` runs these checks in order and collects every failure as a record of `code`, `table`, `row_id`, `field` and `detail`; any failure returns `invalid_data`: `v0_structure` (the table exists and is a list of records); `v1_identity` (id pattern, unique ids, a non-empty name, a known slot); `v2_tiers` (each slot has exactly the tiers 1 to `MAX_TIER`, each once); `v3_stat` (every stat of the slot is a finite number within its per-piece limit, and the piece has no stat of another slot); `v4_price` (tier 1 price 0, others a whole number from 1 to `GEAR_PRICE_MAX`); `v5_ladder` (F4); `v6_starter` (F5); `v7_constant` (every constant present, finite and inside its stated range, and `BAR_SLOW_CAP` at least the combined limit `1 − (1 − BAR_SLOW_PIECE_MAX)²`). Warnings, which never make the data Invalid: `f6_rating` (the three conditions of F6). The call errors are `not_ready`, `already_loaded`, `unknown_id`, `slot_empty`, `wrong_slot` and `invalid_level`. F6 needs the fish data, the duel timer `T` and `OUTSIDE_ALLOWANCE_MIN` as arguments (the load's optional context); when they are absent, or `T` is not a finite number above 0, it is skipped and the skip is listed in the load result under `skipped` (a skip is neither a failure nor a warning).

**Records and details.** The tables in records are named `pieces` and `constants`. A failure about a constant has table `constants`, the constant's name as `row_id` and an empty `field`; a missing `constants` table is `v0_structure` naming `constants`. A duplicate id gives one `v1_identity` record per id naming every row position (counted from 0); a duplicate name likewise (names are compared exactly, and a name of only white space is empty). A `v5_ladder` record has the higher-tier piece as `row_id`, the stat or `price` as `field`, and a `detail` naming the slot and the tier pair; `v6_starter` gives one record per wrong starter stat and one for `gear_power` (`row_id` empty, `field` `gear_power`). An `f6_rating` warning has the set (its three piece ids) as `row_id`, the fish and quality as `field` and a `detail` with level, `P`, ratio, tier and margin. Records come in the order of the checks, then file order, then field order. A piece that fails V1 to V4 is skipped by V5 and V6, F6 runs only when no check has failed, and a `v0_structure` failure skips the later checks on that table. Fields that the table does not define (for example a `sell_price`) are ignored; a `tier` that is missing, not a whole number or outside 1 to `MAX_TIER` is `v2_tiers`. An unknown slot name given to `pieces_of` or `starter_of` is the error `unknown_slot`. An empty slot is given as the empty text, `null` or an absent value. A level of 2.0 counts as the whole number 2. A call in a state that is not Ready returns `not_ready` before any other check. `all_pieces` returns the pieces in the order of the file; `pieces_of` returns one slot in tier order.

### F1. Combined stats

`pb = 1 − (1 − Reel.pb) × (1 − Line.pb)`  ·  `bs = 1 − (1 − Pole.bs) × (1 − Line.bs)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `Reel.pb`, `Line.pb` | float | 0–`PB_PIECE_MAX` | data file | A piece's pull-back reduction |
| `Pole.bs`, `Line.bs` | float | 0–`BAR_SLOW_PIECE_MAX` | data file | A piece's fish-bar slow |
| `pb` | float | 0–0.64 | calculated | The combined pull-back reduction |
| `bs` | float | 0–0.51 | calculated | The combined bar slow, at most `BAR_SLOW_CAP` |

**Output Range:** both are below 1 by construction; the limits are checked (a failure), not clamped. **Example:** Reel tier 3 and Line tier 3: `pb` = 1 − 0.8 × 0.8 = 0.36; Pole tier 4 and Line tier 2: `bs` = 1 − 0.85 × 0.95 = 0.1925.

### F2. Gear power and its six indices

`poleControl = √((rise / 0.75) × (fall / 0.60))`  ·  `reelSpeed = V / 2.5`  ·  `meterReduction = 1 / (1 − meter_reduction)`  ·  `pullBackResist = 1 / (1 − pb)`  ·  `barSlow = 1 / (1 − bs)`  ·  `markerGrip = (marker + GRIP_REF_BAR) / (0.10 + GRIP_REF_BAR)`  ·  `gear_power = poleControl^W_POLE × reelSpeed^W_REEL × meterReduction^W_METER × pullBackResist^W_PB × barSlow^W_BS × markerGrip^W_GRIP`

Each index is 1.0 at the starter. A reduction uses the reciprocal `1 / (1 − x)` (not `1 + x`) because the time to reel in scales with the meters left, `M × (1 − r)`, pull-back with `(1 − pb)` and the fish bar's speed with `(1 − bs)`: a pull-back reduction of 0.51 is worth 2.04, not 1.51. A weighted product keeps each index multiplying difficulty the way its stat does; the weights add to 1.9 so a full tier-4 set reaches about 2.3.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `rise`, `fall` | float | 0.75–1.5 and 0.60–1.2 | Pole | The power level's rise and fall rates |
| `V` | float | 2.5–6.0 | Reel | Reel speed in metres per second |
| `marker` | float | 0.10–0.30 | Reel | The stat `marker_size`: the tip base size (the formula's name for it is kept) |
| `meter_reduction` | float | 0–0.20 | Line | The line's meter reduction |
| `pb`, `bs` | float | from F1 | F1 | The combined stats |
| `W_*` | float | each 0–0.6 | data file | The index weights (all above 0 so every stat counts) |
| `gear_power` | float | 1.0 to about 3.86 | calculated | The combined gear power |

**Output Range:** 1.0 at the starter; about 3.86 with every stat at its cap; it cannot divide by zero and is monotonic (every weight is above 0 and every index rises with its stat). **Example:** a full tier-4 set has the indices 1.400, 1.840, 1.176, 2.041, 1.384 and 1.455, so `gear_power` = exp(0.38 ln 1.400 + 0.43 ln 1.840 + 0.28 ln 1.176 + 0.29 ln 2.041 + 0.24 ln 1.384 + 0.28 ln 1.455) = exp(0.8254) = 2.283.

| Set | `gear_power` |
|---|---:|
| Full tier 1 | 1.000 |
| Full tier 2 | 1.303 |
| Full tier 3 | 1.710 |
| Full tier 4 | 2.283 |
| Tier-4 Reel only | 1.601 |
| Tier-4 Pole and Line, starter Reel | 1.426 |
| Every stat at its cap | about 3.86 |

By stat the tier-4 power splits as reel speed 31.8%, pull-back 25.1%, pole control 15.5%, tip (`markerGrip`) 12.7%, bar slow 9.5% and meter 5.5%; no stat exceeds a third.

### F3. Player power

`P = gear_power × (1 + level_bonus)` with `level_bonus = level_bonus_for(level)` of Angler XP & Level (its F5: `LEVEL_BONUS_MAX × (1 − e^(−s × (m − 1))) / (1 − e^(−s × (LEVEL_CAP − 1)))` with `m = min(level, LEVEL_CAP)`, `s` = `LEVEL_BONUS_SHAPE`; 0 at level 1, 0.40 at the cap and above)

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `level` | int | 1 or more | caller | The angler level (`get_level()` of Angler XP & Level, or 1 when the caller has none) |
| `level_bonus` | float | 0 to 0.40 | Angler XP & Level (`level_bonus_for`) | The bonus: 0 at level 1 and 0.40 at its level cap of 30 and above |
| `P` | float | 1.0 to `gear_power × 1.40` | calculated | The player power |

**Output Range:** 1.0 at starter gear and level 1. A level below 1 or not a whole number is the error `invalid_level`. **Example:** a full tier-3 set at level 10: 1.710375 × 1.202432 = 2.0566; at level 30 or above 1.710375 × 1.40 = 2.3945.

### F4. Tier ladder check (a failure)

For each slot and tier `t` from 1 to `MAX_TIER − 1`: every stat of tier `t + 1` is strictly greater than the same stat of tier `t` (so all three improve), and the price of `t + 1` is greater than the price of `t`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `stat_t` | float | the slot's stats | data file | A piece's stats |
| `price_t` | int | 0 (tier 1) or 1–`GEAR_PRICE_MAX` | data file | A piece's price |
| `ok` | bool | true or false | calculated | The result for each slot and tier pair |

**Output Range:** a false result is a failure naming the slot and the tier pair. **Example:** Pole tier 2 to tier 3 raises rise, fall and bar slow and costs 95 then 360, so `ok` is true.

### F5. Starter check (a failure)

The three starters must have exactly the starter stats (rise 0.75, fall 0.60, reel speed 2.5, `marker_size` (tip base size) 0.10, every reduction and slow 0) and `|gear_power(starters) − 1| ≤ 1e-9`.

**Variables:** the starter stats (floats, exact values above, from the data file); `gear_power` (float, 1.0 ± 1e-9, F2); `ok` (bool). **Output Range:** a false result is a failure. **Example:** all six indices are 1.0, so the product is 1.0.

### F6. Design-time ratings (warnings)

For each full set (tiers 1 to 4), level (1, 10, 20) and fish at Normal and Perfect quality: `R = challenge × challenge_mult / P`, and for every Easy or Medium cell `allowance = 1 − M / (V × T)` at the fish's largest meters. **Variables:** `challenge`, `challenge_mult` and `M` from Fish & Pool Data; `V` from the Reel; `T` 30 (provisional, the duel timer). The check warns when the Pike ladder at level 1 is not Super hard, Hard, Hard, Medium for tiers 1 to 4, when an allowance is below `OUTSIDE_ALLOWANCE_MIN`, or when a margin to a rating boundary is below `RATING_MARGIN_WARN`.

| Set | Level | `P` | Perch N | Perch Perfect | Pike N | Pike Perfect |
|---|---:|---:|---|---|---|---|
| Tier 1 | 1 | 1.000 | Medium (1.00) | Medium (1.24) | Super hard (2.20) | Super hard (2.73) |
| Tier 1 | 10 | 1.202 | Medium (0.83) | Medium (1.03) | Super hard (1.83) | Super hard (2.27) |
| Tier 1 | 20 | 1.330 | Medium (0.75) | Medium (0.93) | Hard (1.65) | Super hard (2.05) |
| Tier 2 | 1 | 1.303 | Medium (0.77) | Medium (0.95) | Hard (1.69) | Super hard (2.09) |
| Tier 2 | 10 | 1.567 | Easy (0.64) | Medium (0.79) | Hard (1.40) | Hard (1.74) |
| Tier 2 | 20 | 1.733 | Easy (0.58) | Easy (0.72) | Hard (1.27) | Hard (1.57) |
| Tier 3 | 1 | 1.710 | Easy (0.58) | Easy (0.72) | Hard (1.29) | Hard (1.59) |
| Tier 3 | 10 | 2.057 | Easy (0.49) | Easy (0.60) | Medium (1.07) | Hard (1.33) |
| Tier 3 | 20 | 2.275 | Easy (0.44) | Easy (0.55) | Medium (0.97) | Medium (1.20) |
| Tier 4 | 1 | 2.283 | Easy (0.44) | Easy (0.54) | Medium (0.96) | Medium (1.20) |
| Tier 4 | 10 | 2.745 | Easy (0.36) | Easy (0.45) | Medium (0.80) | Medium (0.99) |
| Tier 4 | 20 | 3.036 | Easy (0.33) | Easy (0.41) | Easy (0.72) | Medium (0.90) |

*Amended 2026-11-17 (X1): the level 10 and 20 rows use the Angler XP & Level bonus (0.2024 and 0.3300) instead of the stand-in (0.18 and 0.38).*

Minnow is Easy in every cell (worst ratio 0.62). **What the table shows:** a Pike needs `P` above 1.76 to be Medium (a ratio of exactly 1.25 is Hard) and above 2.93 to be Easy; a starter set at level 20 reaches only 1.33 (Hard), and level alone can never make a Normal Pike Medium (at the level cap `P` is 1.40 and the ratio 1.571, still Hard), so the player has to buy gear. The cheapest routes to a Medium Pike are a full tier-3 set at level 3, a tier-2 set at level 23, or a tier-4 set at level 1. For matching full sets the 40% rule holds: at the largest Pike (55 m) the allowance is 0.409 (tier 2, reel 3.1; it must not fall below reel 3.06), 0.518 (tier 3) and 0.601 (tier 4). **Knife edges.** The cells the check warns about (a margin below `RATING_MARGIN_WARN` 0.02 to a rating boundary) are a Perfect Perch with the starter set at level 1 (ratio 1.2400, margin 0.0100 to the Hard line), a Normal Perch with the starter set at level 20 (0.7519, margin 0.0019 to the Medium line), a Normal Perch with the tier-2 set at level 1 (0.7676, margin 0.0176 to the Medium line), a Perfect Pike with the tier-2 set at level 10 (1.7414, margin 0.0086 to the Super hard line) and a Normal Pike with the tier-2 set at level 20 (1.2697, margin 0.0197 to the Hard line); the last three are new with the Angler XP & Level bonus (X1). Close but not warned: a tier-3 set at level 2 gives Pike 1.2509 against 1.25 (margin 0.0009; level 2 is not one of the checked levels); the tier-2 allowance of 0.409 is 0.009 above the rule (a margin of the rule, not of a rating). **F6 evaluates only the four full sets.** **A mixed set can break the 40% rule:** a tier-4 Pole and Line with the starter Reel has `gear_power` 1.426, so from level 12 `P` is above 1.76 and Pike is Medium (ratio 1.2499, a knife edge), but with reel speed 2.5 the allowance is 0.267 (0.377 with the line's 15% meter cut: `1 − 55 × 0.85 / (2.5 × 30)`). It raises no warning and is accepted for the MVP and recorded in Open Questions, since the Fish & Pool Data rule was written for the starter-intent check.

## Edge Cases

**Data and loading**
- **If the table has several problems**: validation reports every failure in one result (code, table, row id, field) and the state is Invalid; it never stops at the first.
- **If the state is Unloaded or Invalid and anything is looked up or `compute` is called**: it returns `not_ready`; no default piece, no stats and no built-in fallback table.
- **If `load` is requested again after Invalid** (Retry): the file is read again and the earlier failures are discarded; while Ready it is refused with `already_loaded`.
- **If a piece id is duplicated, malformed, or a slot lacks a tier or has a tier twice**: validation fails and names the slot and tier; neither duplicate is used.
- **If a stat is missing, not a number, infinite, negative or above its per-piece limit, or a price is out of its range**: validation fails and names the piece and field; nothing is clamped.
- **If a higher tier is not strictly better in every stat, or is not dearer**: F4 fails and names the slot and the tier pair.
- **If the starters do not have the exact starter stats or `gear_power` is not 1.0**: F5 fails.
- **If a caller changes a returned piece, list or result**: the table is unaffected, because lookups return copies.

**`compute`**
- **If a slot is empty, an id is unknown or a piece is in the wrong slot**: `compute` returns `slot_empty`, `unknown_id` or `wrong_slot` for the first problem (Pole, then Reel, then Line) and no stats; "able to fish" is false.
- **If the level is below 1, not a whole number, not a number or infinite**: `compute` returns `invalid_level` (checked before the slots).
- **If the level is above the cap of Angler XP & Level** (30): `level_bonus_for` clamps it and returns `LEVEL_BONUS_MAX` (0.40), so `P` stops at `gear_power × 1.40` (SET1 at level 1000 gives 1.40); there is no error, and `invalid_level` still applies only to a level below 1, a fraction or a non-number.
- **If `level_bonus_for` is not ready or returns an error** (Angler XP & Level's data failed to load): `compute` returns `not_ready` and no stats; the shared boot waits for every table and constant, so this cannot happen once the game is running.
- **If the same inputs are given twice**: the result is identical (a pure function).
- **If a piece from a higher tier is bought without the lower ones** (skipping tiers): it is accepted; nothing requires the lower tiers or a level.
- **If a player owns several pieces of one slot**: only the equipped one counts; the Inventory decides what is equipped.

**Ratings and balance**
- **If a mixed set pairs a strong Pole and Line with a weak Reel**: `P` can rate a fish Medium while the 40% catchability rule is not met; accepted for the MVP (Open Questions).
- **If a rating or an allowance is within `RATING_MARGIN_WARN` of a boundary** (the knife edges of F6): the design check warns; the data stays valid.
- **If the level rises**: the rating of a fish can improve with no change in the fight's bar, meters or reel speed (rule 9); this is intended until the skill tree exists.
- **If the Shop is not built** (it is a Vertical Slice system): the prices are unused and the player keeps the starter gear; every other rule still holds.

**The future skill tree**
- **If a skill tree is added later**: its bonuses enter `compute` as one new argument and must not be counted twice with the level bonus (Open Questions); until then no skill input, field or stat exists.

## Dependencies

**Upstream (this system needs):** Angler XP & Level, for its pure function `level_bonus_for(level)` (hard for `compute` once Angler XP & Level exists; the function is injected, so in this system's tests, and in the first playable before that Vertical Slice system is built, a stub that returns 0 stands in, which is exact at level 1). The level itself is still an argument of `compute`, and Angler XP & Level has no dependency on this system, so there is no cycle (amendment X1, 2026-11-17: this replaced the stand-in of rule 8). The fish data (challenge and meters) is used only by the design-time check F6, passed in as arguments.

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Fishing Duel | Hard | The effective stats | Not designed |
| Catch Roller | Hard | `meter_reduction`, `bar_slow` and the stats it passes into the catch plan | Not designed |
| Difficulty Rating | Hard | The player power `P` | Not designed |
| Inventory & Currency | Hard | Gear piece ids as item definitions; `compute` for what is equipped; the starter gear | Not designed |
| Shop | Hard | Piece names, slot, tier, stats and price | Not designed |
| Inventory & Equipment Screen | Hard | Piece stats and the effective stats for comparison | Not designed |
| Pool Interaction & Entry | Indirect | The `slot_empty` error as the "able to fish" signal | Not designed |
| Save & Load | Indirect | Stores piece ids only | Not designed |
| Scene Flow & Transitions | Boot condition (provisional) | An Invalid result must lead to the BootError screen | Designed, needs an amendment (see Open Questions) |

**Systems index.** `design/gdd/systems-index.md` lists this system's dependency on Angler XP & Level ("level input, default 1 until designed") and lists Fishing Duel, Catch Roller, Difficulty Rating, Inventory & Currency, Shop and Inventory & Equipment Screen as dependents, so no dependent row needs to change. **Row 15 now keeps the dependency on Angler XP & Level** (amendment X1, 2026-11-17: `compute` calls its pure function `level_bonus_for`; the earlier advice to drop the dependency is withdrawn); and **Difficulty Rating's dependency on this system carries the player power `P`**, so it needs Angler XP & Level only through `P`. Because the downstream GDDs do not exist yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing. It supplies the identity of each piece, which the screens and the fight view draw:

- **Twelve icons**, one per piece, with clearly different silhouettes between slots and a visible step between tiers (for example a plain wooden rod to a slim carbon one), readable at the small size of a phone-width list. The table has no icon field yet (Open Questions); until the art bible exists the presentation systems use the piece `id` to pick a placeholder.
- **The pole in the fight view.** The fisher is drawn holding the equipped Pole in the fishing view (PLAN.md §7.2), so each Pole needs a held sprite; the Reel and Line are not drawn on the character.
- **Stats are never shown by colour alone**: every stat is shown as a number or a short bar with its name.
- **Audio.** None is specified here; the Shop and the duel own any purchase or reel sound.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the icon requirements are defined; after the art bible is approved, `/asset-spec system:gear-stat-engine` can turn them into per-asset descriptions.

## Game Feel

- **Every upgrade is felt.** Each piece improves all three stats of its slot, so buying one changes the fight in several small ways at once: the power bar responds faster, the tip is thicker, the line comes in quicker, the fish pulls back less. A new piece should be noticeable in the first fight, not only in a table.
- **A clear goal.** A Super hard Pike cannot be beaten by level alone: the player sees the rating drop from Super hard to Hard to Medium as gear is bought, which is the loop the brief asks for (collect, level, upgrade).
- **Fair, not sudden.** Tier steps are about 30% of power each (1.00, 1.30, 1.71, 2.28), so a new tier moves the fish one rating step at a time rather than turning the game trivial.
- **No wasted purchase.** A higher tier is never worse than a lower one in any stat, and skipping tiers is allowed.
- **The level helps the rating only.** A level-up lowers a fish's rating but does not change the fight's numbers; until the skill tree exists, the rating and the fight can disagree slightly, which the screens should not hide.

## UI Requirements

None of its own: this system has no screen. It supplies the text and numbers shown by the Shop (name, tier, stats, price), the Inventory & Equipment Screen (the equipped pieces and the effective stats, with the change when a piece is swapped, taken from `compute` differences) and the entry prompt's "able to fish" check. Every stat is shown with its name and a number, never by colour alone. The layout and flow belong to those systems' UX specs; no UX flag is raised here.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/fish-and-pool-data.md` | F2 and F3 (required time in the bar, the 40% outside-allowance rule, `reductions`), F4 (the bar cap), F5 (the starter rating check at `P_START` 1.0 and the starter reel speed 2.5), the rating tiers and species challenge and meters (inputs of F6) | Reads values as arguments |
| `design/gdd/lures.md` | A lure's effects are passed to the Catch Roller separately; the shared 3 m start-meter floor and the line's meter reduction (`LINE_METER_MAX`) | Related |
| `design/gdd/systems-index.md` | Row 15 and the dependents of this system | Source |
| `PLAN.md` | §6.1 (player power and the six indices, superseded here), §7.1 and §7.4 (the gear stats and the fight), §8.1 (the slots), §9 (tier names); PLAN.md §7.1's level bonus inside the stats is superseded by the user's decision | Source of the starter numbers |
| `design/game-brief.md` | The MVP list: Pole, Reel, Line, Lure and Hat slots | Source |

Registry entries owned by this system (added in the registry step): the twelve pieces as items (slot, tier and price), and the constants `bar_slow_cap` and `starter_reel_speed` (the provisional `level_bonus_per_level` was retired by amendment X1; Angler XP & Level owns the level bonus), which the Shop, the Inventory, Angler XP & Level and Fish & Pool Data depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = headless gdUnit4 test of the pure function or the validator, no scene (blocking); **[Integration]** = a test that loads the real data with the real Inventory, Shop, Scene Flow and so on, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory). The validator takes already-parsed tables, so unit tests inject them. This system has no visual or UI criteria; the Duel owns feel.

**Fixtures.** **STARTER** is the twelve rows of the Formulas table in file order (poles, reels, lines, tier ascending), with the names Wooden Pole, Bamboo Pole, Fibreglass Pole, Carbon Pole, Basic Reel, Geared Reel, Ball-bearing Reel, Pro Reel, Cotton Line, Nylon Line, Braided Line and Fluorocarbon Line, plus the table `constants` with its 18 constants: `MAX_TIER` 4, `GEAR_PRICE_MAX` 9999, `GRIP_REF_BAR` 0.12, `W_POLE`/`W_REEL`/`W_METER`/`W_PB`/`W_BS`/`W_GRIP` 0.38/0.43/0.28/0.29/0.24/0.28, `BAR_SLOW_CAP` 0.6, `RISE_MAX` 1.5, `FALL_MAX` 1.2, `REEL_SPEED_MAX` 6.0, `MARKER_MAX` 0.30, `PB_PIECE_MAX` 0.40, `BAR_SLOW_PIECE_MAX` 0.30, `LINE_METER_MAX` 0.20, `RATING_MARGIN_WARN` 0.02. **SET1 to SET4** are the full sets of tier 1 to 4: (`wooden_pole`, `basic_reel`, `cotton_line`), (`bamboo_pole`, `geared_reel`, `nylon_line`), (`fibreglass_pole`, `ball_bearing_reel`, `braided_line`) and (`carbon_pole`, `pro_reel`, `fluorocarbon_line`). **FISH** is the context of F6: minnow challenge 0.5 and perch 1.0 with largest meters 12 and 30, pike challenge 2.2 with largest meters 55; quality `challenge_mult` 1.0 (Normal) and 1.24 (Perfect); the rating tiers easy 0, medium 0.75, hard 1.25, super_hard 1.75 (a ratio equal to a `min_ratio` belongs to that tier); `T` 30; `OUTSIDE_ALLOWANCE_MIN` 0.40. Every negative test starts from STARTER and changes only what it names, written `STARTER with carbon_pole.price = 10000`. "Exactly one `vN`" counts only entries with that code; other codes are not asserted unless the criterion says "and no other entry".

**Test vocabulary** (the storage ADR may rename it): `load(tables, context)` returns `ok`, `code`, `state`, `failures`, `warnings` and `skipped`; `get_state()`, `get_piece(id)`, `all_pieces()`, `pieces_of(slot)` and `starter_of(slot)`, each returning `ok` true with a value or `ok` false with `code` and `subject`; `compute(pole_id, reel_id, line_id, level)` returns `ok`, `stats` (seven keys: `rise_rate`, `fall_rate`, `reel_speed`, `marker_size`, `meter_reduction`, `pull_back_reduction`, `bar_slow`), `gear_power` and `player_power`, or `ok` false with `code` and `subject` and no stats; and the pure functions `combine(a, b)`, `indices(stats, constants)`, `gear_power(stats, constants)`, `level_bonus_for(level)` (injected: the tests pass a stub or the real function of Angler XP & Level), `outside_allowance(M, V, T)` and `f6_cells(tables, fish, T)` (rows of set, level, fish, quality, P, ratio, tier). **Tolerances:** computed values are compared within 1e-9 against a reference computed in the test; values quoted to 6 decimals within 1e-6, to 4 decimals within 1e-4; stored values read back exactly; "limit + 1e-7" means the limit plus 0.0000001. Criteria marked *provisional* depend on a GDD that does not exist yet and are reported as skipped, never passed vacuously.

**A. Loading and state (rules 1, 11, 12; States and Transitions)**
- **AC-01 [Unit]** Given a new instance (Unloaded), `get_piece(wooden_pole)`, `all_pieces()`, `pieces_of(pole)`, `starter_of(pole)` and `compute(SET1, 1)` each return `ok` false with code `not_ready` (before any other check, even for an invalid level); no empty list, default piece or stats are returned.
- **AC-02 [Unit]** Given STARTER and no fish context, `load` returns `ok` true and the state is Ready; `failures` and `warnings` are empty; `skipped` holds exactly one entry, `f6_rating`, with a reason naming the missing fish data. Lookups now answer.
- **AC-03 [Unit]** Given STARTER and FISH, `load` returns `ok` true, Ready, empty `failures` and empty `skipped`; `warnings` holds exactly five `f6_rating` entries, in the order set, level, fish: SET1 at level 1 with perch at Perfect (ratio 1.2400, margin 0.0100), SET1 at level 20 with perch at Normal (0.7519, margin 0.0019), SET2 at level 1 with perch at Normal (0.7676, margin 0.0176), SET2 at level 10 with pike at Perfect (1.7414, margin 0.0086) and SET2 at level 20 with pike at Normal (1.2697, margin 0.0197); no allowance warning and no Pike-ladder warning. A warning never makes the data Invalid.
- **AC-04 [Unit]** Given `STARTER with carbon_pole.price = 10000`, `load` returns `ok` false with code `invalid_data`, the state is Invalid and `failures` holds exactly (`v4_price`, `pieces`, `carbon_pole`, `price`). Then `get_piece(wooden_pole)` (valid in that data), `all_pieces()`, `starter_of(pole)` and `compute(SET1, 1)` return `not_ready`; no table content is exposed.
- **AC-05 [Unit]** Given STARTER with `cotton_line.name = ""`, `pro_reel.marker_size = 0.35`, `braided_line.price = 450.5`, `bamboo_pole.fall_rate = 0.60`, `basic_reel.reel_speed = 2.6` and `RATING_MARGIN_WARN = 0.5`, the codes of `failures` with consecutive duplicates collapsed are [`v1_identity`, `v3_stat`, `v4_price`, `v5_ladder`, `v6_starter`, `v7_constant`], each of v1, v3, v4, v5 and v7 with exactly one entry naming `cotton_line`/`name`, `pro_reel`/`marker_size`, `braided_line`/`price`, `bamboo_pole`/`fall_rate` (pole, tiers 1 and 2) and `RATING_MARGIN_WARN`; `v6_starter` has at least one entry naming `basic_reel`. Validation does not stop at the first failure.
- **AC-06 [Unit]** Given an Invalid state, `load(STARTER)` returns Ready with empty `failures` and lookups answer; given an Invalid state, `load(STARTER with basic_reel.price = 5)` returns Invalid and `failures` holds exactly (`v4_price`, `pieces`, `basic_reel`, `price`), not the earlier failures.
- **AC-07 [Unit]** Given Ready, `load(STARTER with carbon_pole.price = 9000)` and `load(STARTER)` each return `ok` false with code `already_loaded`; the state stays Ready, `get_piece(carbon_pole)` still reads price 960, and `failures`, `warnings` and `skipped` are unchanged.
- **AC-08 [Unit]** Each of these returns Invalid with a `v0_structure` entry naming `pieces` (or `constants`) and raises no script error: no `pieces` table; `pieces` as a number, as text, as a dictionary and as `[]`; a `pieces` row that is a number, `null` or a list (the `detail` gives the row position); a missing `constants` table (naming `constants`). The `row_id` is empty for a missing or non-list table, and later checks on that table are skipped.

**B. Identifiers and pieces (rules 3, 4, 5, 12; V1, V2)**
- **AC-09 [Unit]** As the id of `wooden_pole`, each of `a`, `a_`, `a_1`, `x9` and `carbon_pole2` is accepted; each of `Wooden_pole`, `1pole`, `_pole`, `wo-den`, `wo den`, the empty string, `wódden`, `wooden_pole` plus a newline, the number 5 and a missing `id` returns exactly one `v1_identity` failure with field `id`.
- **AC-10 [Unit]** Given `STARTER with bamboo_pole.id = "wooden_pole"` or `STARTER with basic_reel.id = "wooden_pole"` (across slots), `failures` has one `v1_identity` entry for `wooden_pole`, field `id`, whose `detail` gives both row positions (0 and 1, or 0 and 4); `Wooden_pole` is not a duplicate but a pattern failure; neither duplicate is served by a lookup. A duplicate name (`bamboo_pole.name = "Wooden Pole"`) is a `v1_identity` failure with field `name` naming both rows; `"wooden pole"` (different case) is accepted.
- **AC-11 [Unit]** `wooden_pole.name` set to the empty string, `"   "`, `null`, the number 5 or a removed key each returns exactly one `v1_identity` failure with field `name`; a one-character name is accepted. `wooden_pole.slot` set to `hat`, `Pole`, the empty string, the number 5 or a removed key each returns exactly one `v1_identity` failure with field `slot`.
- **AC-12 [Unit]** Each case returns Invalid with a `v2_tiers` entry naming the slot and the tier: STARTER without `fibreglass_pole` (pole, tier 3 missing); STARTER plus `titanium_pole` (tier 4, rise 1.10, fall 0.90, bar_slow 0.20, price 1500) (pole, tier 4 twice); STARTER plus `ultra_pole` (tier 5, same stats, price 2000) (pole, tier 5); `carbon_pole.tier = 0` (pole, tiers 0 and 4); `carbon_pole.tier` 2.5, `"4"` or removed (pole); STARTER with all four line rows removed (line).
- **AC-13 [Unit]** After loading STARTER, `get_piece` reads back all 12 rows exactly as STARTER. Each row has exactly eight keys (`id`, `name`, `slot`, `tier`, the three stats of its slot, `price`); a pole has no `reel_speed`, `marker_size` or `meter_reduction`; a reel has no `bar_slow`; a line has no `rise_rate`; no count, owned or skill key exists. Given `STARTER with wooden_pole.sell_price = 2`, the load succeeds and the row still has exactly those keys.
- **AC-14 [Unit]** `all_pieces()` returns the 12 ids in the file order: `wooden_pole`, `bamboo_pole`, `fibreglass_pole`, `carbon_pole`, `basic_reel`, `geared_reel`, `ball_bearing_reel`, `pro_reel`, `cotton_line`, `nylon_line`, `braided_line`, `fluorocarbon_line`. `pieces_of(slot)` returns tiers 1 to 4 of that slot in tier order; `starter_of` returns `wooden_pole`, `basic_reel` and `cotton_line`; `pieces_of(hat)` and `starter_of("")` return `unknown_slot`. Given the pole rows listed [carbon, wooden, fibreglass, bamboo], `load` is Ready, `pieces_of(pole)` is [wooden, bamboo, fibreglass, carbon] and `all_pieces()` lists the poles in the file order.
- **AC-15 [Unit]** In Ready, `get_piece` for `ghost`, `Wooden_pole`, the empty string, `wooden_pole ` (trailing space), `null` and the number 5 returns `ok` false with code `unknown_id` and a `subject` naming the id; no default piece is returned, the state stays Ready, and a repeated call gives the same result.
- **AC-16 [Unit]** A test changes a returned piece (rise_rate 9.9, name `x`), the lists from `all_pieces`, `pieces_of(pole)` and `starter_of(pole)` (clear, append, edit) and the `stats` of a `compute` result; the next call of each returns the original values.

**C. Tier set and stats (rules 3, 4; V3)**
- **AC-17 [Unit]** Each stat at exactly its per-piece limit loads with `ok` true and no failure; at limit + 1e-7 and at twice the limit it returns exactly one `v3_stat` failure naming that piece and field, and no other entry. The nine cases are `carbon_pole.rise_rate` 1.5, `carbon_pole.fall_rate` 1.2, `pro_reel.reel_speed` 6.0, `pro_reel.marker_size` 0.30, `pro_reel.pull_back_reduction` 0.40, `fluorocarbon_line.pull_back_reduction` 0.40, `carbon_pole.bar_slow` 0.30, `fluorocarbon_line.bar_slow` 0.30 and `fluorocarbon_line.meter_reduction` 0.20.
- **AC-18 [Unit]** The limits come from the data, not from literals: `STARTER with RISE_MAX = 1.2 and carbon_pole.rise_rate = 1.25` gives one `v3_stat` failure, and `carbon_pole.rise_rate = 1.25` alone gives none; `REEL_SPEED_MAX = 6.5` with `pro_reel.reel_speed = 6.4` gives none, with 6.0 and 6.4 it gives one; `MARKER_MAX = 0.20` gives none for `pro_reel.marker_size` 0.20 and one for 0.21; `PB_PIECE_MAX = 0.30` with `fluorocarbon_line.pull_back_reduction = 0.35` gives one; `LINE_METER_MAX = 0.15` gives one for `fluorocarbon_line.meter_reduction` 0.16.
- **AC-19 [Unit]** Any of the nine stat fields (one piece each) set to −0.05 returns a `v3_stat` failure for that piece and field. For `carbon_pole.rise_rate`, `pro_reel.marker_size` and `fluorocarbon_line.meter_reduction` in turn, NaN, positive infinity, negative infinity, the text `"1.05"`, `""`, `null`, `true` and a removed key each return exactly one `v3_stat` failure naming that piece and field, with no script error. An integer-valued stat such as `wooden_pole.bar_slow = 0` (and 0.0) is accepted.
- **AC-20 [Unit]** A piece with a stat of another slot returns exactly one `v3_stat` failure naming the piece and that field, even when the value is 0: `wooden_pole` plus `reel_speed`, `marker_size`, `meter_reduction` or `pull_back_reduction`; `basic_reel` plus `bar_slow` or `rise_rate`; `cotton_line` plus `rise_rate`, `marker_size` or `reel_speed`. A line's own `bar_slow` and `pull_back_reduction`, and a pole's own `bar_slow`, are accepted.

**D. Prices (rule 3; V4)**
- **AC-21 [Unit]** On `carbon_pole.price`, each of 0, −1, 2.5, 960.0000001, `"960"`, `""`, NaN, positive infinity, negative infinity, `null`, a removed key and 10000 returns exactly one `v4_price` failure naming `carbon_pole` and `price`; each of 361, 960.0 (a whole float), 1440 and 9999 loads with no v4 failure; `bamboo_pole.price = 1` loads with `ok` true. With `GEAR_PRICE_MAX` 10000, price 10000 is accepted; with `GEAR_PRICE_MAX` 2000, 2000 is accepted and 2001 fails.
- **AC-22 [Unit]** On `basic_reel.price`, each of 1, 0.5, −1, `"0"`, `null` and a removed key returns exactly one `v4_price` failure naming `basic_reel`; 0 and 0.0 are accepted. The same holds for `wooden_pole` and `cotton_line`.

**E. Tier ladder (rule 4; F4)**
- **AC-23 [Unit]** Each stat set equal to the tier below returns exactly one `v5_ladder` failure with the higher-tier piece as `row_id`, the stat as `field` and a `detail` naming the slot and the tier pair: `bamboo_pole.rise_rate` 0.75 (pole, 1 to 2), `fibreglass_pole.fall_rate` 0.68 (pole, 2 to 3), `carbon_pole.bar_slow` 0.10 (pole, 3 to 4), `geared_reel.marker_size` 0.10 (reel, 1 to 2), `ball_bearing_reel.reel_speed` 3.1 (reel, 2 to 3), `pro_reel.pull_back_reduction` 0.20 (reel, 3 to 4), `nylon_line.meter_reduction` 0 (line, 1 to 2), `braided_line.pull_back_reduction` 0.10 (line, 2 to 3), `fluorocarbon_line.bar_slow` 0.10 (line, 3 to 4).
- **AC-24 [Unit]** A stat lower than the tier below returns exactly one `v5_ladder` failure for the pair 3 to 4: `carbon_pole.rise_rate` 0.90, `pro_reel.marker_size` 0.14, `fluorocarbon_line.meter_reduction` 0.05. A price equal to or below the tier below returns exactly one `v5_ladder` failure with field `price`: `bamboo_pole.price` 360 (equal to tier 3's 360), `fibreglass_pole.price` 90 (below tier 2's 95), `carbon_pole.price` 360 (below tier 3's 360 is not required: it is equal, and equal fails) and `geared_reel.price` 540 (equal to the tier-3 reel's 540); each of these prices is not above the tier below it.
- **AC-25 [Unit]** Each of these loads with `ok` true and no `v5_ladder` entry: `bamboo_pole.rise_rate = 0.7500001` (strictly greater is enough); `carbon_pole.price = 361`; `fibreglass_pole.price = 96`; `geared_reel.price = 50` (the ladder is within one slot, not across slots). A piece that already failed V1 to V4 produces no `v5_ladder` entry.

**F. Starter (rule 4; F5)**
- **AC-26 [Unit]** STARTER has no `v6_starter` entry. Each starter stat changed returns at least one `v6_starter` failure naming that piece and field, and no `v1` to `v5` entry: `wooden_pole.rise_rate` 0.76 and 0.7499999, `wooden_pole.fall_rate` 0.61, `wooden_pole.bar_slow` 0.0000001, `basic_reel.reel_speed` 2.5000001, `basic_reel.marker_size` 0.1000001, `basic_reel.pull_back_reduction` 0.0000001, `cotton_line.meter_reduction` 0.0000001, `cotton_line.pull_back_reduction` 0.0000001 and `cotton_line.bar_slow` 0.0000001; a further record has `row_id` empty and `field` `gear_power`. The zero starter stats given as the integer 0 or the float 0.0 are accepted. Renaming a starter id (`wooden_pole.id = "stick"`) is accepted, the starter being the tier-1 row.
- **AC-27 [Unit, F5]** `gear_power(starter stats, constants)` is 1.0 within 1e-9 for the STARTER constants, and also with `GRIP_REF_BAR` 0.10 and 0.20 and with the weights (0.3, 0.3, 0.2, 0.3, 0.2, 0.2) and (0.6, 0.6, 0.4, 0.4, 0.2, 0.2): all six indices are 1.0 at the starter whatever the constants.

**G. Constants (V7)**
- **AC-28 [Unit]** For each of the 18 constants set to NaN, positive infinity, the text `"0.5"`, `null` and a removed key, `load` returns exactly one `v7_constant` failure with table `constants` naming that constant as `row_id`, and the state is Invalid.
- **AC-29 [Unit]** Each constant at its range end loads with no `v7` failure; just outside it returns at least one `v7_constant` failure naming it (outside / ends): `GEAR_PRICE_MAX` 1999 and 100000 / 2000 and 99999; `GRIP_REF_BAR` 0.0999 and 0.2001 / 0.10 and 0.20; each `W_*` 0 and 0.6001 / 0.0001 and 0.6; `RISE_MAX` and `FALL_MAX` 1.19 and 1.81 / 1.2 and 1.8; `REEL_SPEED_MAX` 4.59 and 6.51 / 4.6 and 6.5; `MARKER_MAX` 0.1999 and 0.3001 / 0.20 and 0.30; `PB_PIECE_MAX` 0.29 and 0.51 / 0.30 and 0.50; `BAR_SLOW_PIECE_MAX` 0.2999 and 0.3676 / 0.30 and 0.3675; `LINE_METER_MAX` 0.1499 and 0.2861 / 0.15 and 0.286; `RATING_MARGIN_WARN` 0.0099 and 0.0501 / 0.01 and 0.05; `MAX_TIER` 3 and 5 / 4.
- **AC-30 [Unit]** The weight total must be 1.5 to 2.4 (compared within 1e-9): the weights (0.3, 0.3, 0.2, 0.3, 0.2, 0.2) (total 1.5) and (0.6, 0.6, 0.4, 0.4, 0.2, 0.2) (total 2.4) load with `ok` true; changing the last of each to 0.19 (total 1.49) and 0.21 (total 2.41) returns exactly one `v7_constant` failure each.
- **AC-31 [Unit]** `BAR_SLOW_CAP` must be at least `1 − (1 − BAR_SLOW_PIECE_MAX)²`, which is 0.51 at `BAR_SLOW_PIECE_MAX` 0.30, and at most 0.6: 0.51 and 0.6 are accepted; 0.5099 and 0.50 and 0.6000001 return exactly one `v7_constant` failure naming `BAR_SLOW_CAP`; with `BAR_SLOW_PIECE_MAX` 0.3675 (limit 0.59994375), `BAR_SLOW_CAP` 0.6 is accepted and 0.59 fails.

**H. `compute` (rules 6, 7, 9, 12)**
- **AC-32 [Unit]** `compute(SET1, level)` for the levels 0, −1, 0.9999999, 1.5, NaN, +inf, −inf, `"5"`, `""`, `null`, `true` and `false` returns `ok` false with code `invalid_level` and no stats, `gear_power` or `player_power`; the same code is returned with the ids (`""`, `""`, `""`) and (`ghost`, `ghost`, `ghost`), because `invalid_level` is checked first (once Ready). Levels 1, 2, 2.0, 10, 20 and 100 return `ok` true.
- **AC-33 [Unit]** At level 1, an empty id (`""`, `null` or absent) in the Pole, Reel or Line position returns `slot_empty` with a `subject` naming that slot; `ghost` or `Wooden_Pole` there returns `unknown_id`; a piece in the wrong slot returns `wrong_slot`: (`basic_reel`, `basic_reel`, `cotton_line`), (`wooden_pole`, `cotton_line`, `cotton_line`) and (`wooden_pole`, `basic_reel`, `wooden_pole`). Each returns no stats, no default piece is filled in, and the state stays Ready.
- **AC-34 [Unit]** With several problems, the first in Pole, Reel, Line order wins: (`ghost`, `""`, `wooden_pole`) returns `unknown_id` for the pole; (`""`, `ghost`, `wooden_pole`) `slot_empty` for the pole; (`basic_reel`, `""`, `ghost`) `wrong_slot` for the pole; (`wooden_pole`, `ghost`, `""`) `unknown_id` for the reel; (`wooden_pole`, `""`, `wooden_pole`) `slot_empty` for the reel; (`wooden_pole`, `basic_reel`, `ghost`) `unknown_id` for the line.
- **AC-35 [Unit]** `compute(SET1, 1)` returns `stats` of exactly the seven keys: `rise_rate` 0.75, `fall_rate` 0.60, `reel_speed` 2.5, `marker_size` 0.10, and `meter_reduction`, `pull_back_reduction` and `bar_slow` all 0 (each exactly); `gear_power` is exactly 1.0 and `player_power` is exactly 1.0.
- **AC-36 [Unit]** `compute` at level 1 returns these `stats` as (rise, fall, speed, `marker_size` (the tip base size), meter, pb, bs) within 1e-9, each from the right piece, the two shared stats combined and not added: SET2 (0.85, 0.68, 3.1, 0.12, 0.05, 0.19, 0.0975); SET3 (0.95, 0.76, 3.8, 0.15, 0.10, 0.36, 0.19); SET4 (1.05, 0.84, 4.6, 0.20, 0.15, 0.51, 0.2775); (`wooden_pole`, `pro_reel`, `cotton_line`) (0.75, 0.60, 4.6, 0.20, 0, 0.30, 0); (`carbon_pole`, `basic_reel`, `fluorocarbon_line`) (1.05, 0.84, 2.5, 0.10, 0.15, 0.30, 0.2775); (`bamboo_pole`, `ball_bearing_reel`, `fluorocarbon_line`) (0.85, 0.68, 3.8, 0.15, 0.15, 0.44, 0.1925).

**I. F1 combined stats (rule 7)**
- **AC-37 [Unit, F1]** `combine` returns 0 for (0, 0); 0.19 for (0.10, 0.10); 0.36 for (0.20, 0.20); 0.51 for (0.30, 0.30); 0.64 for (0.40, 0.40); 0.1925 for (0.05, 0.15) (that is 1 − 0.95 × 0.85). `combine(0, x)` equals x, `combine(a, b)` equals `combine(b, a)`, the result is below 1 for inputs 0 to 0.4, and 0.19 is not 0.20 (not additive). Through `compute`: (`wooden_pole`, `ball_bearing_reel`, `braided_line`) gives `pull_back_reduction` 0.36 and `bar_slow` 0.10; (`carbon_pole`, `basic_reel`, `nylon_line`) gives `bar_slow` 0.1925 and `pull_back_reduction` 0.10.
- **AC-38 [Unit, F1]** The four full sets give `pull_back_reduction` 0, 0.19, 0.36, 0.51 and `bar_slow` 0, 0.0975, 0.19, 0.2775. Given `STARTER with carbon_pole.bar_slow = 0.30, fluorocarbon_line.bar_slow = 0.30, pro_reel.pull_back_reduction = 0.40 and fluorocarbon_line.pull_back_reduction = 0.40`, the load is Ready and `compute` for SET4 gives `pull_back_reduction` 0.64 and `bar_slow` 0.51, which is not above `BAR_SLOW_CAP` 0.6; nothing is clamped.

**J. F2 gear power (rule 8)**
- **AC-39 [Unit, F2 indices]** `indices` returns (poleControl, reelSpeed, meterReduction, pullBackResist, barSlow, markerGrip) within 1e-4: SET1 (1, 1, 1, 1, 1, 1); SET2 (1.1333, 1.2400, 1.0526, 1.2346, 1.1080, 1.0909); SET3 (1.2667, 1.5200, 1.1111, 1.5625, 1.2346, 1.2273); SET4 (1.4000, 1.8400, 1.1765, 2.0408, 1.3841, 1.4545); tier-4 Reel only (1.0000, 1.8400, 1.0000, 1.4286, 1.0000, 1.4545); tier-4 Pole and Line with the starter Reel (1.4000, 1.0000, 1.1765, 1.4286, 1.3841, 1.0000).
- **AC-40 [Unit, F2]** `gear_power` and `compute(...).gear_power` give 1.000000 for SET1, 1.302799 for SET2, 1.710375 for SET3, 2.282699 for SET4, 1.600873 for (`wooden_pole`, `pro_reel`, `cotton_line`) and 1.425909 for (`carbon_pole`, `basic_reel`, `fluorocarbon_line`); the worked example exp(0.38 ln 1.4 + 0.43 ln 1.84 + 0.28 ln 1.1765 + 0.29 ln 2.0408 + 0.24 ln 1.3841 + 0.28 ln 1.4545) is 2.2827. A mixed set, (`bamboo_pole`, `ball_bearing_reel`, `fluorocarbon_line`), gives 1.733110.
- **AC-41 [Unit, F2 property]** For each base (starter stats, SET2, SET4 and the cap stats of AC-42), raising any one of the seven effective stats by 0.01 gives a strictly higher `gear_power`, and lowering it a strictly lower one; every index is at least 1 for stats at or above the starter and exactly 1 only at the starter value; there is no division by zero at `pull_back_reduction` 0.64 or `bar_slow` 0.51.
- **AC-42 [Unit, F2 cap]** The table of AC-38 (all tier-4 pieces at their limits) gives stats (1.5, 1.2, 6.0, 0.30, 0.20, 0.64, 0.51), the indices 2.0, 2.4, 1.25, 2.7778, 2.0408 and 1.9091, and `gear_power` 3.860768, so "about 3.86" holds.
- **AC-43 [Unit]** The constants come from the data, not from literals: with `GRIP_REF_BAR` 0.20, SET4 gives 2.227758 (markerGrip 1.3333); with 0.10 it gives 2.302452; with the weights (0.3, 0.3, 0.2, 0.3, 0.2, 0.2), SET4 gives 1.954875; in every case SET1 stays exactly 1.0.

**K. F3 player power and the level (rules 8, 9)**
- **AC-44 [Unit, F3]** With the real `level_bonus_for` (Angler XP & Level STARTER data), `player_power` at levels 1, 10 and 20 is within 1e-5 of: SET1 1.0 (exactly), 1.202432, 1.329993; SET2 1.302799, 1.566527, 1.732713; SET3 1.710375, 2.056609, 2.274787; SET4 2.282699, 2.744789, 3.035973. SET3 at level 14 gives 2.159788, SET1 at level 100 gives 1.40, and `level_bonus_for(1)` is 0.
- **AC-45 [Unit]** A level above the cap of Angler XP & Level is clamped by `level_bonus_for`, not refused: `compute(SET1, 1000)` and `compute(SET1, 1000000)` return `ok` true with `player_power` 1.40 (within 1e-6) and no error; `compute(SET1, 0)` and `compute(SET1, 1.5)` still return `invalid_level`.
- **AC-46 [Unit, property]** For the six sets of AC-40 and the levels 1, 2, 20, 100 and 1000000, the seven `stats` and the `gear_power` equal those at level 1 exactly; only `player_power` differs, and it is `gear_power × (1 + level_bonus_for(level))`.
- **AC-47 [Unit, plus a review item]** The level bonus is one function that Angler XP & Level owns: with a stub `level_bonus_for` that returns 0.10 for every level above 1, SET3 at level 10 gives 1.881413 (within 1e-5, 1.710375 × 1.10); with the real function level 1 gives `gear_power` unchanged. A review item confirms `compute` takes the bonus only from that function, the four inputs of `compute` did not change, and neither the Gear table nor the registry holds `LEVEL_BONUS_PER_LEVEL` any more (the registry entry is deprecated).

**L. F6 design-time ratings (warnings)**
- **AC-48 [Unit, F6]** `f6_cells` on STARTER and FISH returns `P`, ratio and tier as below (ratio within 1e-4, tier exact; E Easy, M Medium, H Hard, S Super hard); Minnow is E in every cell, with a worst ratio of 0.62: T1 L1 P 1.0000: Perch N 1.0000 M, Perfect 1.2400 M, Pike N 2.2000 S, Perfect 2.7280 S; T1 L10 1.2024: 0.8316 M, 1.0312 M, 1.8296 S, 2.2687 S; T1 L20 1.3300: 0.7519 M, 0.9323 M, 1.6541 H, 2.0511 S; T2 L1 1.3028: 0.7676 M, 0.9518 M, 1.6887 H, 2.0940 S; T2 L10 1.5665: 0.6384 E, 0.7916 M, 1.4044 H, 1.7414 H; T2 L20 1.7327: 0.5771 E, 0.7156 E, 1.2697 H, 1.5744 H; T3 L1 1.7104: 0.5847 E, 0.7250 E, 1.2863 H, 1.5950 H; T3 L10 2.0566: 0.4862 E, 0.6029 E, 1.0697 M, 1.3265 H; T3 L20 2.2748: 0.4396 E, 0.5451 E, 0.9671 M, 1.1992 M; T4 L1 2.2827: 0.4381 E, 0.5432 E, 0.9638 M, 1.1951 M; T4 L10 2.7448: 0.3643 E, 0.4518 E, 0.8015 M, 0.9939 M; T4 L20 3.0360: 0.3294 E, 0.4084 E, 0.7246 E, 0.8986 M.
- **AC-49 [Unit, F6]** The Pike ladder at level 1 is S, H, H, M for SET1 to SET4, and STARTER with FISH has no ladder warning. Given `pike.challenge = 2.0` the ladder is S (2.0), H (1.5352), M (1.1693), M (0.8762) and `warnings` has at least one `f6_rating` entry naming pike and tier 3, with the state staying Ready. A ratio at a boundary belongs to the higher tier: with SET1 at level 1 (P exactly 1.0), `pike.challenge` 0.75, 1.25 and 1.75 give M, H and S, and 0.7499999, 1.2499999 and 1.7499999 give E, M and H.
- **AC-50 [Unit, F6 margins]** `RATING_MARGIN_WARN` 0.02 gives exactly the five `f6_rating` warnings of AC-03; 0.0105 and 0.015 give exactly three (the cells with margins 0.0100, 0.0019 and 0.0086); 0.03 gives exactly seven and 0.05 gives ten. The values the GDD calls close but not warned are not warned: the tier-3 set at level 2 (Pike 1.2509, margin 0.0009; level 2 is not a checked level), and the allowance 0.4086 against 0.40 (a margin of the rule, not of a rating).
- **AC-51 [Unit, F6 allowance]** `outside_allowance(55, V, 30)` gives 0.266667 at V 2.5, 0.408602 at 3.1, 0.517544 at 3.8, 0.601449 at 4.6, 0.400871 at 3.06 and 0.398907 at 3.05; Perch (30 m) at V 2.5 gives 0.60 and Minnow (12 m) gives 0.84. Through `load` with FISH, `T` 30 gives no allowance warning; `T` 25 gives the two margin warnings plus exactly one allowance warning (SET2, level 20, pike, Normal, allowance 0.2903, Medium); `T` 29.5 gives one allowance warning (0.3986) and 29.6 gives none (0.4006). The allowance is checked only for Easy and Medium cells.
- **AC-52 [Unit]** The mixed set (`carbon_pole`, `basic_reel`, `fluorocarbon_line`) has `gear_power` 1.425909. At level 11 `player_power` is 1.738035 and Pike Normal is ratio 1.2658 (Hard); at level 12 `player_power` is 1.760145 and the ratio is 1.2499 (Medium); `outside_allowance(55, 2.5, 30)` is 0.266667, below 0.40, and `load` raises no `f6_rating` warning for the mixed set (F6 evaluates only the four full sets).
- **AC-53 [Unit]** With the context absent, with FISH but no `T`, and with `T` of 0, −1, NaN or `"30"`, `load` returns `ok` true with no `f6_rating` warning, `skipped` holds `f6_rating` with a reason naming the missing or invalid value, and all other checks still run. F6 does not run when any other check fails.

**M. Determinism and purity (rule 1)**
- **AC-54 [Unit]** Loading the same source into two fresh instances gives deep-equal results for every lookup and for `compute` over the six sets of AC-40 at levels 1, 10 and 20; for the faulty source of AC-05 it gives an identical `failures` list in identical order. STARTER with the keys inside each row inserted in a different order gives the same results, and repeating a `compute` gives the same result each time.
- **AC-55 [Unit, plus review items]** After 1000 interleaved `compute` calls (varied ids and levels, valid and invalid), `get_state()`, `failures`, `warnings`, `skipped`, `all_pieces()` and every `get_piece` are unchanged. The public methods are only those of the vocabulary: no setter, `add`, `remove`, `set_*`, `equip`, `buy`, `spend` or `reset`, and the state never returns to Unloaded; `compute` takes exactly four parameters; no piece row or `compute` result has a key containing `skill`. A review item confirms the file references no Inventory, Shop, Duel, Save, Scene Flow, lure, hat or pool symbol and holds no equipped or owned state. A later review item: the skill tree must enter `compute` as one new argument without counting twice with the level bonus (not a test now).

**N. Cross-system contracts (provisional until the other GDDs exist)**
- **AC-56 [Integration, provisional on Fishing Duel and Catch Roller]** The Duel reads the seven effective stats of SET3 as returned by `compute` (0.95, 0.76, 3.8, 0.15, 0.10, 0.36, 0.19), and a fight at level 1 and level 20 with the same gear plays with identical stats. The Catch Roller takes `meter_reduction` and `bar_slow` as plain arguments, and its code references no gear table symbol (review item).
- **AC-57 [Integration, provisional on Difficulty Rating]** The Difficulty Rating reads `player_power` only: SET3 at level 10 (P 2.056609) rates Perch Normal Easy (0.4862), Pike Normal Medium (1.0697) and Pike Perfect Hard (1.3265); SET1 at level 1 rates Perch Perfect Medium (1.24); it never reads individual stats.
- **AC-58 [Integration, provisional on Inventory and Pool Interaction]** A new game equips the three starters and `compute` returns AC-35's values; the Inventory calls `compute` with the equipped ids, and only the equipped piece counts when several of a slot are owned; with the Pole, Reel or Line unequipped in turn, `compute` returns `slot_empty` and Pool Interaction shows "able to fish" false; `wrong_slot` is not reachable from the equip UI.
- **AC-59 [Integration, provisional on the Shop and the Equipment Screen]** The Shop reads name, slot, tier, stats and price from `get_piece`; the price shown for `bamboo_pole` is 95 and is unchanged after a purchase; the stat deltas shown when swapping `wooden_pole` for `bamboo_pole` are rise +0.10, fall +0.08 and `bar_slow` +0.05 (from `compute` differences).
- **AC-60 [Integration, provisional on Scene Flow]** In the real boot sequence, `STARTER with pro_reel.marker_size = 0.35` ends boot in the BootError screen listing (`v3_stat`, `pieces`, `pro_reel`, `marker_size`); the game does not start while the state is Invalid; Retry calls `load` again (AC-06), and boot waits for Ready.
- **AC-61 [Integration, provisional on Save & Load]** In a save fixture the gear sections hold piece ids only (owned and equipped); every id resolves through `get_piece`, and the fixture contains no name, price or stat value from this table.

**O. Config/Data**
- **AC-62 [Config/Data]** Loading the shipped gear data returns `ok` true, Ready and empty `failures` and `warnings`; `skipped` is exactly [`f6_rating`] without fish data, and with the shipped fish data `warnings` is exactly the two of AC-03. The 12 ids are in AC-14's order and the values equal STARTER; the prices are 0 for the starters, and the tier-2, tier-3 and tier-4 full sets cost 360, 1350 and 3600 (poles 95/360/960, reels 145/540/1440, lines 120/450/1200). Advisory once a tuning pass changes a value.

**Provisional coverage.** AC-56 to AC-61 depend on GDDs that do not exist yet. Without the Shop (a Vertical Slice system) the prices are unused and the player keeps the starter gear; AC-59 is skipped until then. **Not testable as written:** how the stats feel in the duel (the Fishing Duel owns it), and the skill tree (planned, not designed).

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition must also wait for this table to be Ready and end in BootError when it is Invalid (AC-60); one amendment can cover all the data tables and constants | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | **Superseded 2026-11-17 (amendment X1).** The earlier advice to drop Angler XP & Level from row 15 is withdrawn: `compute` calls its `level_bonus_for`, so row 15 keeps the dependency; Difficulty Rating still gets player power `P` from this system | Systems index | Done (X1) |
| 3 | **Resolved 2026-11-17 (amendment X1).** Angler XP & Level now supplies the level-bonus rule: a cap at level 30 and a flattening bonus up to +40% (0.2024 at level 10, 0.3300 at level 20), and `compute` calls its `level_bonus_for`; the Pike flip stays at level 14 with starter gear | Angler XP & Level GDD | Done (X1) |
| 4 | **The skill tree (planned, not designed):** each level will give a skill point to spend in a fishing skill tree that adds power to the effective stats and other things. When it is added, `compute` takes its bonuses as one extra argument, and the level must not be counted twice (as a level bonus and as tree stats): either retire or reshape the level bonus of Angler XP & Level (its F5) or compute `gear_power` from gear only, and give power one budget (for example about 80% gear and 20% tree and level) with a cap on the total | Skill tree GDD (future) | When it is planned |
| 5 | The level raises only the rating (user decision), so a fish's rating can drop while the fight's bar, meters and reel speed do not change; the screens and the rating's pull-back tier should be checked for how this feels, and it is revisited when the skill tree adds stats | Playtest, then this GDD | After the first playable |
| 6 | A mixed set can break the 40% catchability rule (a tier-4 Pole and Line with the starter Reel is Medium for a Pike from level 12 but has an allowance of 0.267); F6 only checks the four full sets. Decide whether the rating should account for it or a warning should cover mixed sets | Difficulty Rating GDD and a balance pass | When they are designed |
| 7 | The Reel is the strongest slot (57% of tier-4 power) and the cheapest route to a better rating per coin; the prices (0.8 / 1.2 / 1.0 slot weights) correct this partly. If it still dominates in play, retune the stat steps rather than widening the price weights | Balance pass | After play testing |
| 8 | **Partly answered 2026-11-29 (duel prototype, `prototypes/fishing-duel-concept/REPORT.md`).** The starter rise 0.75, fall 0.60, tip base size (`marker_size`) 0.10 and reel speed 2.5 were played and kept: the Medium fish felt "not too hard and not too easy". Evidence is one internal tester who saw every build, so the values stay provisional; the timer `T` 30 is not tested here. A retune would change every index denominator and the tier balance | Fishing Duel GDD, a second tester | After a fresh-player playtest |
| 13 | The `markerGrip` index uses `GRIP_REF_BAR` 0.12 (Pike's bar width), but the meaningful reference in the duel is now the overlap window, the effective tip (`marker_size` × tip factor) plus the fish bar width. Revisit together with the species tip factors once more gear and fish are playtested. Deferred because it would change `gear_power` values, the indices and several acceptance criteria | Balance pass, Fish & Pool Data (tip factors) | After more gear and fish are playtested |
| 9 | Economy: after tier 4 the player earns about 35 coins per cast with little to buy (hats, a Golden fly lure or a tier 5 are the sinks), the whole gear set takes about 3 hours, and gear is not sold back in the MVP (the Shop decides; skipping tiers is allowed). Gear is only bought through the Shop, a Vertical Slice system, so without it the player keeps the starter gear | Shop and Hats GDDs, Economy | When they are designed |
| 10 | PLAN.md still has Pike challenge 1.8 and defines the gear indices as stat divided by starter (which divides by zero for reductions) and puts the level bonus in the stats; this GDD supersedes all three. The registry's comment on Pike says level alone cannot make a Normal Pike Hard, but at level 14 with the starter gear it does (P = 1.26) | PLAN.md and the registry comment | The next registry edit |
| 11 | How the table is stored and loaded, how `compute` is exposed to the duel's fixed-step loop and the UI preview, and how read-only is enforced in GDScript | ADR (`/architecture-decision`) | Architecture phase |
| 12 | Piece icons and the held-pole sprites; the table has no icon field yet | Art bible, then this GDD | When the art bible exists |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the piece table and the constants under Formulas are the knobs, each with its range.
