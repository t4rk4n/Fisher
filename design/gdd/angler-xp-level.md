# Angler XP & Level

> **Status**: In Review (revised 2026-11-17 after `/design-review`, verdict NEEDS REVISION; a second review on 2026-11-17 found two blocking items (per-frame allocation of `level_bonus_for`, and the Pool Interaction dependency direction), both revised the same day; re-review pending)
> **Author**: user + agents
> **Last Updated**: 2026-11-17
> **Last Verified**: 2026-11-17
> **Implements Pillar**: None (no pillars file; serves the brief's goal "level up and fill the Fishdex")

## Summary

Angler XP & Level turns every caught fish into whole XP and a level from 1 to 30, and converts the level into a small, flattening bonus (up to +40%) on player power. The bonus is what slowly turns a Super hard Pike into a Hard one next to gear, and the level and XP bar give the player a steady sense of getting better. The system is pure rules with one stored number, so the HUD, the result card, the Gear & Stat Engine and Save & Load read it without a scene of its own.

> **Quick reference** — Layer: `Foundation` · Priority: `Vertical Slice` · Key deps: `None (species xp and the two multipliers arrive as plain numbers)`

## Overview

Angler XP & Level is the rules layer that turns catches into long-term growth. Every caught fish awards whole XP, worked out from three plain numbers the Fishing Duel hands over (the species' base XP, the quality multiplier and the rating-tier multiplier); XP accumulates against a level curve, and the angler level is a whole number that starts at 1. The system has no scene, nodes or dependencies of its own: its entire state is one (level, XP) pair, and every rule is a pure function of numbers passed in.

The level touches the game in exactly one mechanical way: it replaces the provisional stand-in level bonus in the Gear & Stat Engine's player power, so a higher level slowly turns yesterday's Super hard pool into a Hard one, alongside gear. It also feeds three readers: the HUD (level and progress to the next level), the result card (the XP a catch earned) and Save & Load (the pair to persist). The player experiences it as the slow, steady number behind "I am getting better at this", and without it gear would be the only lever on difficulty and a catch would pay out only coins and a Fishdex entry.

## Detailed Design

### Core Rules

1. **One persistent number.** The whole state is `total_xp`, a whole number from 0 to `TOTAL_XP_MAX`. The level and the progress to the next level are always *derived* from it by the formulas (F3, F4), never stored on their own, so a curve retune can never leave a saved level that disagrees with the saved XP. A new game starts at `total_xp` 0, which is level 1.
2. **Levels are whole numbers from 1 to `LEVEL_CAP`.** There is no level 0, no fractional level and no negative XP. There is no gating by level anywhere: the level never blocks a pool, a lure, a shop item or a duel (the "no hard gating" decision D9); it only changes player power (rule 7).
3. **XP is awarded only for a catch.** The Fishing Duel calls `award` once per caught fish, passing three plain numbers it read from Fish & Pool Data by the plan's ids: the species' base `xp`, the quality `xp_mult` and the rating-tier `xp_mult`. An escaped fish, a give-up, a cancelled cast, a purchase, a sale and a Fishdex entry award nothing in this system (a first-catch bonus is an open question).
4. **The reward is the product, rounded once.** `xp_gain = max(1, round_half_up(species_xp × quality_mult × rating_mult))` (F1). Rounding happens here, once, on the final product, as Fish & Pool Data and the Fishing Duel left it to this system. A catch always pays at least 1 XP.
5. **A single award can cross several levels.** A 256 XP catch at total 0 may pass more than one threshold (at most 3 levels, and 3 only from levels 1 and 2; 2 only from levels 1 to 6). All crossed levels are applied in one `award`, and the returned record carries `level_before`, `level_after` and `levels_gained`; the player sees one level-up notice for the final level, not one per level.
6. **The cap discards the surplus.** At `LEVEL_CAP`, `total_xp` stops at `TOTAL_XP_MAX`: an award that would pass it applies only the part up to the cap (`xp_applied`), and an award at the cap applies 0. The record still carries the full `xp_gain`, so the result card shows what the catch was worth; the system never stores XP above the cap.
7. **The level feeds player power through one function.** `level_bonus(level)` (F5) replaces the provisional stand-in in the Gear & Stat Engine's player-power formula (`P = gear_power × (1 + level_bonus)`). The bonus acts only on `P`, never on a fish's stats or a gear stat. It is 0 at level 1, rises with every level, flattens toward the cap and never exceeds `LEVEL_BONUS_MAX`.
8. **The new level counts at once.** `award` returns after the state has changed, and any caller that reads the level afterwards (Pool Interaction recomputing a rating, the HUD) sees the new level. No duel is running when this happens: the award is the last step of a catch, before the card is shown, so the plan's own copy of `P` is never changed under a running duel.
9. **Reads are free and pure.** `get_level`, `get_progress`, `get_xp_to_next`, `get_total_xp` and `level_bonus_for(level)` change nothing and are safe to call every frame (Pool Interaction & Entry works out player power every physics frame, so `level_bonus_for` is a per-frame read): all five return a plain number, never a Dictionary, allocate nothing and call no `pow` or `exp`, because the threshold table (F2) and the level-bonus table (F5) are computed once at load and cached (checked by code review). `get_progress` is 0 to 1 within the current level and is `1` (with `get_xp_to_next` of 0) at the cap, which the HUD shows as MAX.
10. **Loading is validated.** `set_state(total_xp)` accepts a whole number from 0 up; a value above `TOTAL_XP_MAX` is clamped to it, and anything else (a fraction, a negative, a boolean, a non-number, NaN, infinity) is refused with an error and leaves the current state unchanged. A whole float is accepted and stored as an integer, so a huge whole float is clamped like a huge integer; the clamp to `TOTAL_XP_MAX` is made on the number **before** any conversion to an integer, because converting a float above the 64-bit integer range gives the most negative integer in Godot 4.7.2 (checked: `int(1e20)` and `int(1e300)` both give −9223372036854775808), which no later clamp can repair. `new_game()` sets `total_xp` to 0.
11. **No randomness, no clock.** Every result is a pure function of the stored number and the three arguments, so tests need no seed or time source.
12. **Return shapes.** Every call that changes state (`award`, `set_state`, `new_game`) returns a Dictionary with `ok` (bool) and, when `ok` is false, `code` (a string). The reads, `level_bonus_for` included, return plain numbers. `award` returns `{ok: true, xp_gain, xp_applied, level_before, level_after, levels_gained, capped}` or `{ok: false, code: "invalid_award"}`; `set_state` and `new_game` return `{ok: true}` or `{ok: false, code: "invalid_state"}` (`new_game` cannot fail), and a successful `set_state` returns no level-up record and emits no event; `level_bonus_for(level)` returns the bonus as a float from 0 to `LEVEL_BONUS_MAX`, or the sentinel `-1.0` (never a valid bonus) for a level below 1, a fraction, a boolean, NaN or a non-number; Gear's `compute` checks the level before it calls, so a negative result that reaches `compute` means this system is not ready. While the curve data is invalid or not yet loaded, `award`, `set_state` and `new_game` return `{ok: false, code: "not_ready"}` and change nothing, and each of the five reads (`get_level`, `get_progress`, `get_xp_to_next`, `get_total_xp` and `level_bonus_for`) returns the sentinel `-1` (`-1.0` for `level_bonus_for`; never a valid level, progress, XP remaining, total or bonus), so a read never returns a Dictionary and a caller never needs a type check before a read (the boot has stopped; see Edge Cases). The names are the contract used by the criteria; the storage ADR may rename them.

### States and Transitions

The system has two states, derived from `total_xp` and never set directly.

| State | Condition | Behaviour |
|---|---|---|
| `Levelling` | `total_xp < TOTAL_XP_MAX` | `award` adds the XP and may raise the level; progress is below 1; the HUD shows the bar |
| `Capped` | `total_xp = TOTAL_XP_MAX` | `award` applies 0 and returns the record; progress is 1; the HUD shows MAX |

| From | Trigger | To | Result |
|---|---|---|---|
| `Levelling` | `award`, total stays under the cap and inside the same level | `Levelling` | `levels_gained` 0 |
| `Levelling` | `award`, total crosses one or more thresholds, under the cap | `Levelling` | `levels_gained` 1 or more |
| `Levelling` | `award`, total reaches or passes `TOTAL_XP_MAX` | `Capped` | the surplus is discarded (rule 6) |
| `Capped` | `award` | `Capped` | `xp_applied` 0, `levels_gained` 0 |
| either | `new_game()` | `Levelling` | `total_xp` 0 |
| either | `set_state(valid)` | the state of the loaded value | no level-up record is produced |

### Interactions with Other Systems

| System | Direction | Data | Owner of the interface |
|---|---|---|---|
| Fishing Duel | calls this | `get_level()` as the `level` of `compute`; `award(species_xp, quality_mult, rating_mult)` once per caught fish; receives the record (`xp_gain`, `xp_applied`, `level_before`, `level_after`, `levels_gained`, `capped`); hands `xp_gain` and the level-up to the result card | this system defines `award` and the record; the Duel owns the call site and the order (award before the card) |
| Gear & Stat Engine | reads this | `level_bonus_for(level)` replaces the stand-in `LEVEL_BONUS_PER_LEVEL × (level − 1)`; its callers pass `get_level()` as the `level` argument of `compute`; the result is a plain float (`-1.0` when not ready) | this system owns the bonus rule and the cap; Gear keeps the `P` formula and the `invalid_level` check, and maps a negative result to `not_ready` |
| HUD & Interaction Prompt | reads this | `level` (at least 1) and `level_progress` (0 to 1, with 1 at the cap meaning MAX) | this system defines the values; the HUD owns the drawing and `LEVEL_DISPLAY_MAX` |
| Lure Picker & Catch Result | indirect (through the duel) | the card's `xp` (`xp_gain`) and a level-up flag with the new level | the Duel's result record; the card owns the text |
| Save & Load | reads and calls this | `get_total_xp()` on save; `set_state(total_xp)` on load | this system validates; Save & Load owns the file and its version |
| Pool Interaction & Entry | reads this | `get_level()` every physics frame, as the `level` argument of `compute`, to work out `P`; it re-rates the target pool when `P` differs from the cached rating's `P`, so no event or signal is needed | this system defines the read; Pool Interaction owns the per-frame call and the rating cache |
| Difficulty Rating | indirect | the level reaches it only through player power `P` | Gear & Stat Engine owns `P` |
| Fish & Pool Data | indirect (through the duel) | the species `xp` and the two `xp_mult` columns arrive as plain numbers, so this system has no dependency on it | Fish & Pool Data owns the values; this system owns what they are used for |
| Fishdex | none | not used in the first version of this system | |

## Formulas

Proposed by `systems-designer` and recomputed in the main session; the cost table, the thresholds, the bonus table, the Pike flip level and the SET2 to SET4 power figures below were re-derived independently and match. The curve is named `level_cost(n)` (the XP to go from level n to n+1) to keep `xp_to_next` free for the XP *remaining* in the current level.

### F1. XP gain

The xp_gain formula is defined as:

`xp_gain = max(1, floor((species_xp × quality_mult) × rating_mult + 0.5 + XP_ROUND_EPS))`

The product is taken in this order (species, then quality, then rating), because binary results depend on it.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| species_xp | number | above 0 and at most `SPECIES_XP_MAX` (10,000); 10 to 80 today (an int in the data) | data file (Fish & Pool Data, species `xp`) | The species' base XP; a fraction is accepted; a boolean, a non-number, or a value above `SPECIES_XP_MAX` is refused (`invalid_award`) |
| quality_mult | float | above 0 and at most `XP_MULT_MAX` (10.0); 1.0 to 2.0 today (1.0, 1.25, 1.5, 2.0) | data file (Fish & Pool Data, quality `xp_mult`) | The quality's multiplier |
| rating_mult | float | above 0 and at most `XP_MULT_MAX` (10.0); 1.0 to 1.6 today (1.0, 1.1, 1.3, 1.6) | data file (Fish & Pool Data, rating-tier `xp_mult`) | The hooked fish's rating-tier multiplier |
| SPECIES_XP_MAX | int | 1,000 to 100,000 (10,000) | data file | Upper bound accepted for `species_xp`; keeps the product far below the 64-bit integer range, where converting a float to an integer silently gives the most negative integer |
| XP_MULT_MAX | float | 2.0 to 100.0 (10.0) | data file | Upper bound accepted for each multiplier; with `SPECIES_XP_MAX` it limits the product to at most 1,000,000 at the shipped bounds |
| XP_ROUND_EPS | float | 1e-9 to 1e-6 (1e-9) | constant | A defensive guard against a binary result a hair below an exact .5 tie; with today's data no combination needs it (see Example) |
| xp_gain | int | 1 to 256 with today's data; at most 1,000,000 at the argument bounds | calculated | The XP the catch is worth |

**Output Range:** 10 (Normal Easy Minnow) to 256 (Perfect Super hard Pike) with today's data; rounding happens once, on the final product, and half rounds up. The `max(1, …)` only acts if future data lets the product fall below 0.5. Arguments above their bounds are refused before the product is taken, so the product is always finite and at most `SPECIES_XP_MAX × XP_MULT_MAX²` (1,000,000), and the conversion of the floored product to an integer cannot overflow.
**Example:** a Fine Medium Perch: 30 × 1.25 × 1.1 = 41.25, so 41. A Fine Easy Minnow: 10 × 1.25 × 1.0 = 12.5, so 13. An Excellent Medium Minnow: 10 × 1.5 × 1.1 = 16.5, so 17 (an exact tie rounds up). All 48 combinations of the three species, four qualities and four tiers were enumerated in double precision in the stated order: six are exact .5 ties (Minnow Fine Easy 12.5, Minnow Excellent Medium 16.5, Minnow Excellent Hard 19.5, Perch Fine Easy 37.5, Perch Excellent Medium 49.5 (stored as 49.500000000000007), Perch Excellent Hard 58.5) and every one rounds to the same integer with and without the epsilon. The epsilon therefore changes nothing today; it protects future multipliers whose product lands just below a tie, and the 1,600-case integer oracle of the criteria is the safety net.

### F2. Level cost and thresholds

The level_cost and xp_at formulas are defined as:

`level_cost(n) = XP_BASE + round_half_up(XP_GROWTH × (n − 1)^XP_EXP)` for n = 1 to LEVEL_CAP − 1
`xp_at(1) = 0`, `xp_at(n) = xp_at(n − 1) + level_cost(n − 1)`
`TOTAL_XP_MAX = xp_at(LEVEL_CAP)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n | int | 1 to LEVEL_CAP − 1 | calculated | The level being left |
| XP_BASE | int | 40 to 60 (50) | data file | The cost of level 1 to 2 |
| XP_GROWTH | float | 8 to 16 (12) | data file | The growth multiplier of the curve |
| XP_EXP | float | 1.2 to 1.8 (1.5) | data file | The growth exponent |
| LEVEL_CAP | int | 20 to 50 (30) | data file | The maximum level |
| level_cost(n) | int | 50 to 1828 | calculated | XP to go from level n to n + 1 |
| xp_at(n) | int | 0 to 22,259 | calculated | Cumulative XP at which level n starts |
| TOTAL_XP_MAX | int | 22,259 | calculated | `xp_at(LEVEL_CAP)`; never stored separately, so a retune cannot disagree with it |

**Output Range:** the table is built once at load by summing the already-rounded costs (never by rounding a running total, so no drift) and cached, or generated into the data file, which avoids relying on `pow` behaviour across platforms. `(n − 1)^1.5` is never exactly x.5 apart from integer cases, so there are no rounding ties.
**Example:** level_cost(3) = 50 + round(12 × 2^1.5) = 50 + round(33.94) = 84; xp_at(4) = 50 + 62 + 84 = 196.

| n | level_cost(n) | xp_at(n) | n | level_cost(n) | xp_at(n) | n | level_cost(n) | xp_at(n) |
|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| 1 | 50 | 0 | 11 | 429 | 1,832 | 21 | 1,123 | 9,055 |
| 2 | 62 | 50 | 12 | 488 | 2,261 | 22 | 1,205 | 10,178 |
| 3 | 84 | 112 | 13 | 549 | 2,749 | 23 | 1,288 | 11,383 |
| 4 | 112 | 196 | 14 | 612 | 3,298 | 24 | 1,374 | 12,671 |
| 5 | 146 | 308 | 15 | 679 | 3,910 | 25 | 1,461 | 14,045 |
| 6 | 184 | 454 | 16 | 747 | 4,589 | 26 | 1,550 | 15,506 |
| 7 | 226 | 638 | 17 | 818 | 5,336 | 27 | 1,641 | 17,056 |
| 8 | 272 | 864 | 18 | 891 | 6,154 | 28 | 1,734 | 18,697 |
| 9 | 322 | 1,136 | 19 | 966 | 7,045 | 29 | 1,828 | 20,431 |
| 10 | 374 | 1,458 | 20 | 1,044 | 8,011 | 30 | none | 22,259 |

### F3. Level from total XP

The level formula is defined as:

`level = max n in [1, LEVEL_CAP] such that xp_at(n) ≤ total_xp`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| total_xp | int | 0 to TOTAL_XP_MAX | state | The stored XP |
| xp_at(n) | int | 0 to 22,259 | calculated (F2) | The threshold table |
| level | int | 1 to LEVEL_CAP | calculated | The derived level |

**Output Range:** 1 to 30. A total exactly equal to a threshold belongs to the **higher** level (111 is level 2, 112 is level 3), and `total_xp ≥ TOTAL_XP_MAX` is `LEVEL_CAP`. A scan or binary search over at most 50 entries is enough.
**Example:** 130 is level 3 (112 ≤ 130 < 196).

### F4. Progress and XP remaining

The progress and xp_to_next formulas are defined as:

below the cap: `progress = (total_xp − xp_at(level)) / level_cost(level)` and `xp_to_next = xp_at(level + 1) − total_xp`
at the cap: `progress = 1` and `xp_to_next = 0`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| level_cost(level) | int | 50 to 1828 | calculated (F2) | The span of the current level |
| progress | float | 0 to 1 | calculated | The fill of the XP bar |
| xp_to_next | int | 0 to 1828 | calculated | The XP remaining to the next level |

**Output Range:** while levelling, `progress` is in [0, 1), exactly 0 at a threshold, and `xp_to_next` is 1 to `level_cost`; at the cap `progress` is 1 and `xp_to_next` is 0, which the HUD shows as MAX.
**Example:** total 130, level 3: progress = 18 / 84 = 0.2143, xp_to_next = 196 − 130 = 66.

### F5. Level bonus

The level_bonus formula is defined as:

`level_bonus(level) = min(LEVEL_BONUS_MAX, LEVEL_BONUS_MAX × (1 − e^(−s × (m − 1))) / (1 − e^(−s × (LEVEL_CAP − 1))))` with `m = min(level, LEVEL_CAP)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| level | int | 1 or more | caller | The angler level (Gear rejects below 1 as `invalid_level`) |
| m | int | 1 to LEVEL_CAP | calculated | The level clamped to the cap |
| s | float | 0.03 to 0.12 (0.06) | data file (`LEVEL_BONUS_SHAPE`) | How quickly the bonus saturates |
| LEVEL_BONUS_MAX | float | 0.30 to 0.50 (0.40) | data file | The ceiling of the bonus |
| level_bonus | float | 0 to LEVEL_BONUS_MAX | calculated | Added to player power: `P = gear_power × (1 + level_bonus)` |

**Output Range:** exactly 0 at level 1 and exactly `LEVEL_BONUS_MAX` at the cap and above (so the HUD and the tests have a clean end value: at `m = LEVEL_CAP` the function returns `LEVEL_BONUS_MAX` directly instead of evaluating the quotient, which could land a hair below it in floating point); strictly rising every level, with the step shrinking from 0.0283 (level 1 to 2) to 0.0053 (level 29 to 30); the `min` guards float overshoot, and the denominator is positive for any `s` above 0.
**Example:** level 14: 0.4 × (1 − e^(−0.78)) / (1 − e^(−1.74)) = 0.4 × 0.5416 / 0.8245 = 0.2628; with SET3 (gear power 1.710375) P = 2.1599.

| Level | level_bonus | P at starter gear | Old stand-in 0.02 × (n − 1) |
|--:|--:|--:|--:|
| 1 | 0 | 1.0000 | 0 |
| 2 | 0.0283 | 1.0283 | 0.02 |
| 5 | 0.1035 | 1.1035 | 0.08 |
| 10 | 0.2024 | 1.2024 | 0.18 |
| 14 | 0.2628 | 1.2628 | 0.26 |
| 20 | 0.3300 | 1.3300 | 0.38 |
| 25 | 0.3702 | 1.3702 | 0.48 |
| 30 | 0.4000 | 1.4000 | 0.58 |

**Balance point kept.** A Normal Pike (challenge 2.2) is Super hard while 2.2 / P ≥ 1.75, so P ≤ 1.2571. At starter gear level 13 gives P 1.2490 (ratio 1.761, Super hard) and level 14 gives P 1.2628 (ratio 1.742, Hard): the flip stays at level 14, as with the stand-in, so Fish & Pool Data needs no change. The new curve is ahead of the old one from level 2 to 14 (by at most about 0.027) and behind it from level 15 (−0.05 at level 20, −0.18 at level 30). With starter gear a Pike never drops below Hard (ratio 1.571 at the cap), and a Normal Perch (challenge 1.0) turns from Medium to Easy at level 21 (P 1.3390, ratio 0.7468; level 20 gives 1.3300 and 0.7519), so the level alone also makes the Perch easy before the cap. The flip level at `LEVEL_BONUS_MAX` 0.30 is 22 and at 0.50 is 11. Only the Pike flip was checked; the other species and pools shift by up to about two levels either way (see Open Questions).

### F6. Award

The award formulas are defined as:

`xp_gain` = F1; `xp_applied = min(xp_gain, TOTAL_XP_MAX − total_xp)`; `total_after = total_xp + xp_applied`
`level_after` = F3 of `total_after`; `levels_gained = level_after − level_before`; `capped = (total_after = TOTAL_XP_MAX)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| xp_gain | int | 1 to 256 | calculated (F1) | The full value of the catch, always the figure the card shows |
| xp_applied | int | 0 to xp_gain | calculated | The part actually stored |
| levels_gained | int | 0 to 3 with today's data (0 to `LEVEL_CAP − 1` at the argument bounds) | calculated | Levels crossed by this one award |
| capped | bool | true or false | calculated | True when the state after the award is Capped, including an award made while already capped |

**Output Range:** with a largest award of 256, 4 levels can never be gained (the three smallest costs after the first, 62 + 84 + 112, already sum to 258); 3 can be gained only from levels 1 and 2, 2 or more only from levels 1 to 6; from level 7 on (the next cost is 272) at most 1 can be. **Examples:** 256 XP at total 0: total 256, level 4 (196 ≤ 256 < 308), 3 levels gained, one notice for level 4. A Normal Super hard Pike (128 XP) at total 0: total 128, level 3, 2 levels gained. 256 XP at total 111 (level 2): total 367, level 5, 3 levels gained. Total 22,200 (level 29) plus 256: room 59, `xp_applied` 59, 197 discarded, level 30, 1 level gained, capped; the card still shows 256. At the cap: `xp_applied` 0, 0 levels gained, capped.

### Reference pacing (an assumption, not a locked design number)

Assumes about 30 catches an hour and an average XP per catch that rises as the player moves from Minnow and Perch to Pike on better gear. It should be replaced by a simulation of the real pool, quality and rating mix.

| Band | XP in band | Assumed avg XP per catch | Catches | Hours | Cumulative hours |
|---|--:|--:|--:|--:|--:|
| Level 1 to 5 | 308 | 22 | 14 | 0.5 | 0.5 |
| Level 5 to 10 | 1,150 | 30 | 38 | 1.3 | 1.7 |
| Level 10 to 15 | 2,452 | 40 | 61 | 2.0 | 3.7 |
| Level 15 to 20 | 4,101 | 50 | 82 | 2.7 | 6.4 |
| Level 20 to 25 | 6,034 | 60 | 101 | 3.4 | 9.8 |
| Level 25 to 30 | 8,214 | 70 | 117 | 3.9 | 13.7 |

The first level-up (50 XP) takes about 2.5 catches on a Minnow and Perch mix (Minnow + Minnow + Perch = 53 in three; two Perches = 66 in two; the worst case is five Minnows). The cap comes at about 13 to 14 hours and about 410 catches, with a range of 10 to 18 hours if the averages are 30% off. The PLAN.md curve `60 + 40 × n^1.4` was rejected: level 1 to 2 costs 100 XP (about 5 catches, and not reachable with three Medium Perches) and the total to level 30 is about 58,000 XP.

## Edge Cases

`systems-designer` was not consulted for this section (Lean mode). Review manually before production.

- **If `award` receives a value that is not a finite number above 0, or above its bound** (a zero or negative multiplier, a `species_xp` of 0 or less, NaN, infinity, a string, a boolean, null, a `species_xp` above `SPECIES_XP_MAX`, a multiplier above `XP_MULT_MAX`): the call is refused with `{ok: false, code: "invalid_award"}`, `total_xp` is unchanged and no record is produced. A fractional `species_xp` (10.5) is valid. The bounds are checked on each argument **before** the product is taken, so the product is always finite and at most 1,000,000 and the conversion to an integer cannot overflow (in Godot 4.7.2 `int()` of a float above the 64-bit range, or of INF, gives −9223372036854775808, which would make `xp_applied` negative and the total fall); with the bounds in place the stored total can never pass `TOTAL_XP_MAX` nor fall below 0 whatever is passed. The shipped data sits far inside the bounds (80 and 2.0, 1.6), and the data file check (AC-52) keeps it there. A refused award is never turned into 1 XP; the `max(1, …)` of F1 applies only to a valid product that rounds below 1.
- **If `award` is called twice for the same catch**: both calls apply. This system cannot tell them apart; the once-per-caught-fish guarantee belongs to the Fishing Duel (its result handling), and a duplicate there is a Duel bug, not an XP rule.
- **If an award would pass the cap**: only the room up to `TOTAL_XP_MAX` is applied (`xp_applied`), the surplus is discarded, `capped` is true, and the record still carries the full `xp_gain` so the card shows what the catch was worth (rule 6, F6).
- **If an award is made while already capped**: `xp_applied` 0, `levels_gained` 0, `capped` true, the state does not change, and the HUD keeps showing MAX.
- **If one award crosses several thresholds**: all of them apply in one call (at most 3, and 3 only from levels 1 and 2, F6); `levels_gained` is the sum and the record carries only the first and the final level, so the player sees one notice, for the final level.
- **If `total_xp` equals a threshold exactly**: it belongs to the higher level (F3), and `progress` is exactly 0 there.
- **If `set_state` receives a whole number above `TOTAL_XP_MAX`** (a save from a longer curve, or an edited save): it is clamped to `TOTAL_XP_MAX`, no error, and the level is the cap.
- **If `set_state` receives a float with no fractional part** (GDScript parses 100.0 from JSON): it is accepted and stored as the integer 100. **If it has a fraction** (100.5), is negative, is NaN or infinite, is not a number, or is a boolean: it is refused with `invalid_state`, and the current state is unchanged (rule 10). A huge whole float (1e20, 1e300) is clamped like a huge integer, on the float before it is converted to an integer (rule 10), so the stored total is never negative.
- **If a save was written under a different curve** (a retune of `XP_BASE`, `XP_GROWTH`, `XP_EXP` or `LEVEL_CAP`): the stored `total_xp` is read under the new curve, so the level may change on load; no migration is needed because the level is never stored (rule 1). If `LEVEL_CAP` was lowered, the value is clamped; if it was raised, a player who was at the old cap is simply below the new one. No level-up record is produced on load.
- **If the curve data is invalid** (`XP_BASE` not a whole number of at least 1; `XP_GROWTH` of 0 or less, which would make the costs flat; `XP_EXP` of 0 or less; `LEVEL_CAP` not a whole number from 2 to 50; `LEVEL_BONUS_SHAPE` of 0 or less; `LEVEL_BONUS_MAX` of 0 or less, which would break "rises with every level"; `SPECIES_XP_MAX` not a whole number from 1 to 1,000,000; `XP_MULT_MAX` of 0 or less or above 1,000; any non-finite value): load fails with the error `invalid_data` and a message that names the constant, and the system reports itself as not ready, so every write call returns `not_ready` and each read, `level_bonus_for` included, returns `-1` (`-1.0` for `level_bonus_for`; rule 12); if a caller ignores the stopped boot, the HUD shows `Lv 1` (it treats a level below 1 as 1) and an empty bar (its `xp_fill` is 0 for a progress of 0 or less) and Gear's `compute` returns `not_ready`; the game must not start with a broken curve (the shared boot amendment: the boot waits for every data table and constant, and an invalid one stops it with the error screen). These are the limits of *validity*; the narrower safe ranges of the formulas are tuning advice, and a value inside the validity limits but outside its safe range loads without error.
- **If `level_bonus_for` receives a level above `LEVEL_CAP`**: it is clamped to the cap and returns `LEVEL_BONUS_MAX` (this changes the Gear GDD, which treated a very high level as uncapped). **If it receives a level below 1, a fraction, a boolean, NaN or a non-number**: it returns the sentinel `-1.0`; Gear's own `invalid_level` check runs first, so `compute` never passes such a level on.
- **If the game is closed or crashes between a catch and the next save**: the XP of that catch is lost together with the fish and the coins of the same catch, because all of it lives in the one save state; there is no half-applied award, since `award` is a single step with no partial states.
- **If a level-up lowers a rating and with it the next catch's `rating_mult`** (a Perch drops from Medium to Easy and pays 30 instead of 33): this is intended, mild negative feedback, not a bug; the XP rules never look at the player's level, only at the three numbers passed in.
- **If the level changes while an interaction prompt is showing**: this cannot happen during a duel (rule 8); on the island the only change comes from `set_state` at load, before the first frame, so there is no mid-prompt change in the MVP.
- **If `get_progress` is read by the HUD at the cap**: it returns 1 and `get_xp_to_next` returns 0, never a division by zero (F4 does not divide at the cap).
- **If a species, quality or tier's multiplier is retuned in Fish & Pool Data**: the reward changes with it and no rule here changes; the range check of Fish & Pool Data keeps all three multipliers above 0 (its V9 and V10), so `invalid_award` cannot come from valid data.

## Dependencies

**Upstream (this system needs):** nothing built. The species `xp` and the two `xp_mult` values arrive as plain numbers in the `award` call, so there is no dependency on Fish & Pool Data, the Catch Roller or the Difficulty Rating; the curve and bonus constants live in this system's own data file. This keeps the system a pure Foundation system.

| System | Direction | Strength | What flows | Status of the other GDD |
|---|---|---|---|---|
| Fishing Duel | Depended on by | Hard for XP to be awarded (the system works without it, but nothing earns XP) | The `award` call and its record | Designed; calls `award` once per caught fish (amendment X2 applied) |
| Gear & Stat Engine | Depended on by | Hard for the real bonus (it has a stand-in until this exists) | `level_bonus_for(level)`; the caller passes `get_level()` | Designed; its F3 holds the stand-in |
| HUD & Interaction Prompt | Depended on by | Soft | `level`, `level_progress` (1 at the cap means MAX) | Designed; reads both and draws `MAX` at the cap (amendment X3 applied); stand-in level 1 and no bar until this system is built |
| Lure Picker & Catch Result | Depended on by (through the duel) | Soft | `xp_gain`, `levels_gained` and `level_after` | Designed; draws `+N XP` and `LEVEL UP! Lv N` (amendment X4 applied); no XP or level-up line until this system is built |
| Save & Load | Depended on by | Hard | `get_total_xp()` and `set_state(total_xp)` | Not designed |
| Pool Interaction & Entry | Depended on by | Soft (it passes level 1 until this system is built) | `get_level()` every physics frame, as the `level` of `compute` | Designed; amendment X9 applied 2026-11-17 |
| Difficulty Rating | Indirect | None | The level reaches it only as `P` | Designed |
| Fish & Pool Data | Indirect (values passed in by the Duel) | None | The three multipliers' source | Designed |
| Fishdex | None in the first version | None | A first-catch XP bonus is an open question | Not designed |
| Scene Flow & Transitions | Indirect | Soft | The boot waits for this system's curve data like every other table (shared amendment) | Designed |

### Amendments to other GDDs (X1 to X4 and X6 to X9 applied 2026-11-17; X10 applied 2026-11-29; X5 waits for the Save & Load GDD)

- **X1, Gear & Stat Engine (applied 2026-11-17).** The Gear AC-44 figures were regenerated to 1e-5 (SET1 1.202432 and 1.329993, SET2 1.566527 and 1.732713, SET3 2.056609 and 2.274787, SET4 2.744789 and 3.035973 at levels 10 and 20), the F6 table and AC-48 were recomputed, and the F6 knife-edge warnings went from 2 to 5 (three new cells: the starter set at level 20 with a Normal Perch, and the tier-2 set with a Perfect Pike at level 10 and a Normal Pike at level 20); the tier-2 route to a Medium Pike moved from level 19 to 23, and the mixed set of Gear AC-52 turns Medium at level 12 (ratio 1.2499) instead of 13. Original text: Replace the provisional stand-in of F3 (`LEVEL_BONUS_PER_LEVEL × (level − 1)`, rule 8, the tuning row, the edge case "very high level" and Open Question 3) with this system's `level_bonus_for(level)`; retire the `LEVEL_BONUS_PER_LEVEL` constant (registry safe range 0.01 to 0.03) in favour of `LEVEL_BONUS_MAX` and `LEVEL_BONUS_SHAPE`; a level above the cap is clamped and no longer an unbounded value. Rewrite AC-44 (SET1 gives 1.0, 1.2024 and 1.3300 at levels 1, 10 and 20; SET2 1.302799, 1.5665, 1.7327; SET3 1.710375, 2.0566, 2.2748; SET4 2.282699, 2.7448, 3.0360, to be regenerated to 1e-5 from the final data), AC-45 (`compute(SET1, 1000)` gives 1.40 instead of 20.98), AC-46 and AC-47 (which test the removed per-level constant). The Gear `invalid_level` check for a level below 1 or a fraction stays.
- **X2, Fishing Duel (applied 2026-11-17).** Rule 11, F8, the edge cases, the dependency and cross-reference rows, AC-53 and Open Question 9 of the Duel GDD now carry the call and the record. The skip rule (AC-53) was kept until this system is built, because it is a Vertical Slice system and the Duel is MVP, and AC-53 also covers an `award` error. Original text: On a caught fish, call `award(species_xp, quality_mult, rating_mult)` before the card (F8 becomes a call to F1 of this system) and put `xp_gain`, `level_before`, `level_after`, `levels_gained` and `capped` into the result record. Close the level half of Open Question 9. The "skip the call when this system does not exist" rule (AC-53) can be dropped once this exists.
- **X3, HUD & Interaction Prompt (applied 2026-11-17).** The `MAX` word is drawn right-aligned to x 56 on the level line beside the level text (a new layout row, formula `max_label` in F2, check V11, AC-64), the stand-in stays until this system is built, and `LEVEL_DISPLAY_MAX` was lowered from 999 to 99 (safe range 30 to 99, because the label needs a two-digit level text). Original text: Close H4 and Open Question 1: the HUD reads `level` and `level_progress`, and at the cap (`level_progress` 1 and `capped`) shows the bar full with the label MAX. `LEVEL_DISPLAY_MAX` (999) is far above the cap of 30 and may be lowered to a value at or above `LEVEL_CAP`.
- **X4, Lure Picker & Catch Result (applied 2026-11-17).** The card's text is `LEVEL UP! Lv N` (the final level, drawn once) as a new item after `+N XP`; the record gained `levels_gained` and `level_after`; the plate has five heights (167, 181, 195, 207, 221) and the reveal up to 8 items (AC-76 and AC-77 there). Original text: The card gets a level-up line (the new level) when `levels_gained` is 1 or more, and keeps showing `xp_gain` at the cap. A field for the new level is added to the card's result record (UX flag for the card spec).
- **X5, Save & Load (when designed).** Persist `total_xp` only; never a level. Call `set_state` on load and keep the no-level-up-on-load rule.
- **X6, Fish & Pool Data (applied 2026-11-17; the price half of its Open Question 6 stays open for the Shop).** Close Open Question 6 for XP: the rounding is round half up, once, on the final product (F1). Update the "Not designed" row of its interaction tables.
- **X7, Catch Roller, Difficulty Rating (applied 2026-11-17, with the stale systems-index note and Open Question 1 of Difficulty Rating also marked applied).** Update the "Not designed" rows for this system, and the wording in Difficulty Rating rule 8 (the tier is read by the Duel, which passes its multiplier; this system never reads a tier).
- **X8, Systems index (applied 2026-11-17).** Row 13 becomes Designed; the Fishdex dependency of row 14 is unchanged.
- **X9, Pool Interaction & Entry (applied 2026-11-17).** Its Interactions row and its Dependencies row for this system said "Not designed" and "provisional". They now say that Pool Interaction reads `get_level()` each physics frame as the `level` of `compute` (it uses 1 until this system is built), and that the system is designed. Found by the second `/design-review` of this GDD, which showed that Pool Interaction is a direct reader, not an indirect one.
- **X10, this GDD's Game Feel (applied 2026-11-29).** The Game Feel line said the card shows `+N XP` on its first reveal step. The card shows it as item 6 of its reveal (the banner is the first item). Found in `design/ux/catch-result-card.md` Open Question 4 and applied in the Game Feel text. Original text: "The card shows `+N XP` on its first reveal step".

## Visual/Audio Requirements

This system draws and plays nothing; it supplies the numbers that the HUD and the result card show.

- **Three things need a look**, all drawn by other systems: the `Lv N` text with the XP bar (HUD), the `+N XP` line (result card, already specified) and a level-up line on the card (X4). Each uses text first: the level-up reads as words with the new level (for example "LEVEL UP! Lv 7"), never as colour or a flash alone, so it works without colour and with reduced motion.
- **The cap needs its own state.** At the cap the bar is drawn full and the label reads MAX, so a player can tell "finished" from "just filled the bar" by the word.
- **Audio**: none is specified here. A level-up cue is a polish item (PLAN.md Phase 8) owned by the card and the audio work later.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the level-up and MAX presentation are defined only as requirements; after the art bible is approved, `/asset-spec system:angler-xp-level` can turn them into per-asset descriptions.

## Game Feel

Levelling should feel like a steady, readable trickle that now and then pays out a visible milestone. Targets for the screens that use this data (all checked in play):

- **The first level-up in about 3 catches** (F2: 50 XP), so the first session ends with a visible reward, matching the brief's "a few catches and one upgrade".
- **The XP a catch earned is known at once.** The card shows `+N XP` as item 6 of its reveal (after the banner, species, stars, length and rating; the first item is the banner), and the HUD bar already holds the new value when the player is back on the island, so no number ever appears to lag the catch.
- **A level-up is told once.** One line on the card for the final level, even when an award crosses several thresholds (rule 5); never a sequence of notices the player must dismiss.
- **Early levels are quick and later ones are long but never empty.** Roughly 3 catches per level at first, about 26 at the end (F2 reference pacing); the bonus per level shrinks from +2.8 points to +0.5 points, so late levels pay in prestige and rating flips rather than in felt power.
- **Nothing is taken away.** XP is never lost, a miss gives no penalty here, and the cap discards surplus silently without shortening the card's `+N XP`.

## UI Requirements

None of its own: this system has no screen. It supplies `level`, `level_progress`, the cap flag and the record of each award to the HUD (the `Lv N` text and the bar, with MAX at the cap, amendment X3) and to the result card (`+N XP` and the level-up line, amendment X4). The values are plain numbers; the HUD and the card own layout, text and timing. A level-up notice outside the card (for example a banner on the island) is not specified; see Open Questions. 📌 **UX Flag — Angler XP & Level**: the level-up line and the MAX state belong in the UX specs `design/ux/hud.md` and `design/ux/catch-result-card.md`; run `/ux-design` for those before epics are written.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/gear-stat-engine.md` | F3 (player power and the provisional level bonus), rule 8, `LEVEL_BONUS_PER_LEVEL`, AC-44 to AC-47, Open Question 3 | Replaces the stand-in (X1) |
| `design/gdd/fishing-duel.md` | F8 (the XP inputs), Open Question 9, AC-53 | Calls `award`; amendment X2 |
| `design/gdd/hud-interaction-prompt.md` | H4, Open Question 1, `LEVEL_DISPLAY_MAX`, rule 5 (the level stand-in) | Supplies `level` and `level_progress` (X3) |
| `design/gdd/lure-picker-catch-result.md` | The result record's `xp` and the card contents | Supplies the XP and level-up fields (X4) |
| `design/gdd/fish-and-pool-data.md` | Species `xp`, quality and rating-tier `xp_mult` (the three inputs of F1), V9, V10, Open Question 6 (rounding) | Reads values as arguments; closes its rounding question (X6) |
| `design/gdd/difficulty-rating.md` | Rule 8 and the rating tiers, and the Pike challenge 2.2 behind the level-14 balance point | Context for F5; wording fix (X7) |
| `design/gdd/pool-interaction-entry.md` | Rule 9 (player power each physics frame from `get_level()`), the Interactions row and the Dependencies row | Reads `get_level()`; stale rows corrected (X9) |
| `design/gdd/catch-roller.md`, `design/gdd/inventory-currency.md`, `design/gdd/scene-flow-transitions.md` | The "Not designed" rows for this system; the level is not stored in the inventory; the shared boot amendment | Pointers (X7, Dependencies) |
| `design/gdd/systems-index.md` | Row 13 and its dependents | Source (X8) |
| `PLAN.md` | §6.1 (level bonus on player power, XP multipliers by rating), §9 (the suggested curve `60 + 40 × n^1.4`, rejected here), §10 Phase 7 (the level-up banner) | Source of the placeholder numbers |
| `design/game-brief.md` | The MVP list ("XP and level") and the goal "level up and fill the Fishdex" | Source |

Registry entries owned by this system (added in the registry step): `level_cap`, `xp_base`, `xp_growth`, `xp_exp`, `level_bonus_max`, `level_bonus_shape`, `xp_round_eps`, the derived `total_xp_max`, and the formulas `xp_gain` and `level_bonus`; the registry's `level_bonus_per_level` (owned by Gear, provisional) is retired.

## Acceptance Criteria

Drafted by `qa-lead` against Core Rules 1 to 12, the States, Formulas F1 to F6 and the Edge Cases (Lean mode: the only specialist review of this section). Its gaps in the GDD were fixed before this list was written (the F5 citation, return shapes, the epsilon and multiplication order, the `levels_gained` range, argument types, curve-data validity, the exact value at the cap, and the cached tables); the Perch flip level of AC-56 was recomputed in the main session.

**Conventions.** **[Unit]** = a gdUnit4 headless test with no scene (blocking). **[Integration]** = a test with the real data files and the real Gear, Duel, HUD, card or Save system, or a documented playtest (blocking). **[Integration, provisional]** = depends on a GDD that is not yet designed or an amendment (X1 to X5) not yet applied; reported as skipped, never as passed. UI screenshots are retained in `production/qa/evidence/`.

**Test vocabulary** (rule 12; the storage ADR may rename): `new_game()`, `award(species_xp, quality_mult, rating_mult)`, `set_state(total_xp)`, `get_total_xp()`, `get_level()`, `get_progress()`, `get_xp_to_next()`, `level_bonus_for(level)`, and the pure helpers `level_for_total(total)`, `xp_at(n)`, `level_cost(n)`. Curve data is injected as a constants dictionary, so unit tests do no file I/O. **STARTER** is the shipped data: `XP_BASE` 50, `XP_GROWTH` 12, `XP_EXP` 1.5, `LEVEL_CAP` 30, `LEVEL_BONUS_SHAPE` 0.06, `LEVEL_BONUS_MAX` 0.40, `SPECIES_XP_MAX` 10,000, `XP_MULT_MAX` 10.0, `TOTAL_XP_MAX` 22,259. **Tolerances:** integers compare exactly; floats quoted to four decimals compare within 1e-4; `progress` compares within 1e-9 of its fraction. Every state-changing test starts with `new_game()`, then `set_state(x)` where a start total is named.

**A. Core rules**

- **AC-01 [Unit] (R1)** Given `new_game()`, then `get_total_xp()` is 0, `get_level()` 1, `get_progress()` 0.0 and `get_xp_to_next()` 50; given `set_state(130)`, `get_level()` is 3. A code review confirms the only persisted member is `total_xp`.
- **AC-02 [Unit] (R2)** Given `set_state(x)` for every x from 0 to 22,259, then `get_level()` is a whole number from 1 to 30, never falls as x rises, is 1 at 0 and 30 at 22,259.
- **AC-03 [Unit] (R2)** The public API has no method that allows, denies or requires a level (code review); the same `award` inputs return the same `xp_gain` at total 0 and at total 22,259.
- **AC-04 [Integration, provisional] (R2)** Given a new game at level 1, when the player enters the Pike pool, buys a lure and starts a duel, then none is refused for a level reason (documented playtest).
- **AC-05 [Unit] (R3)** Only `award`, `set_state` and `new_game` change `total_xp`. Given total 130, when the reads `get_level`, `get_progress`, `get_xp_to_next`, `get_total_xp`, `level_bonus_for(5)` and `level_for_total(500)` are called, then `get_total_xp()` is still 130.
- **AC-06 [Integration, provisional] (R3, X2)** Given total 130, when a fish escapes, the player gives up, a cast is cancelled, an item is bought, a fish is sold or a Fishdex entry is made, then `award` was called 0 times and the total is 130; a caught fish calls `award` exactly once.
- **AC-07 [Unit] (R4, F1)** `award(30, 1.25, 1.1)` gives `xp_gain` 41; `award(10, 1.25, 1.0)` gives 13; `award(10, 1.5, 1.1)` gives 17; `award(10, 1.0, 1.0)` gives 10; `award(80, 2.0, 1.6)` gives 256. The rounding is applied once, to the final product.
- **AC-08 [Unit] (R4)** `award(1, 0.4, 1.0)` gives 1; `award(1, 0.0001, 1.0)` gives 1; `award(3, 0.5, 1.0)` gives 2 (1.5 rounds up). A valid product below 0.5 pays 1, never 0.
- **AC-09 [Unit] (R5)** Given `set_state(0)` and `award(80, 2.0, 1.6)` (256), then `level_before` 1, `level_after` 4, `levels_gained` 3, total 256. Given `set_state(111)` and the same award, then total 367, `level_after` 5, `levels_gained` 3. Given `set_state(637)` (level 6), then `level_after` 8, `levels_gained` 2. Given `set_state(863)` (level 7), then total 1,119, `level_after` 8, `levels_gained` 1. The success record has exactly the fields `ok`, `xp_gain`, `xp_applied`, `level_before`, `level_after`, `levels_gained` and `capped`, and no per-level list.
- **AC-10 [Unit] (R6)** Given `set_state(22200)` and `award(80, 2.0, 1.6)`, then `xp_gain` 256, `xp_applied` 59, total 22,259, `level_before` 29, `level_after` 30, `levels_gained` 1, `capped` true. Given `set_state(22259)` and the same award, then `xp_gain` 256, `xp_applied` 0, `levels_gained` 0, `capped` true, total 22,259. The stored total never exceeds 22,259.
- **AC-11 [Unit] (R7)** `level_bonus_for(1)` is 0.0, `level_bonus_for(2)` is 0.0283, `level_bonus_for(30)` is exactly 0.40. The function writes no state (code review).
- **AC-12 [Integration, provisional] (R7, X1)** Given Gear `compute` with starter gear SET1 (gear power 1.0) fed `get_level()`, then P is 1.0000 at total 0, 1.2024 at 1,458 (level 10) and 1.3300 at 8,011 (level 20); the bonus changes only P, never a fish stat or a gear stat.
- **AC-13 [Unit] (R8)** Given `set_state(111)` and `award(1, 1.0, 1.0)`, then the record has `level_after` 3 and an immediate `get_level()` returns 3.
- **AC-14 [Integration, provisional] (R8, X2)** Given a Duel catch at total 111 that awards at least 1 XP, then `award` runs before the result card is built, the card shows the new level, and the plan's own copy of P is unchanged for the whole duel.
- **AC-15 [Unit] (R9)** Given `set_state(130)`, when each read is called 1,000 times in any order, then every call returns the same value (`get_level()` 3, `get_progress()` 0.2143, `get_xp_to_next()` 66, `get_total_xp()` 130, `level_bonus_for(5)` 0.1035), and the `typeof` of every result is `TYPE_INT` or `TYPE_FLOAT`, never `TYPE_DICTIONARY`. A code review confirms the reads, `level_bonus_for` included, allocate nothing and call no `pow` or `exp`, because the threshold and bonus tables are cached at load.
- **AC-16 [Unit] (R9)** Given `set_state(22259)`, then `get_progress()` is 1.0, `get_xp_to_next()` is 0 and `get_level()` is 30, with no division by zero and no script error.
- **AC-17 [Unit] (R10)** `set_state(0)`, `set_state(130)` and `set_state(22259)` return `{ok: true}` and `get_total_xp()` returns the value. `set_state(22260)`, `set_state(30000)`, `set_state(1000000)`, `set_state(1e20)`, `set_state(9.3e18)` (just above the 64-bit integer range) and `set_state(1e300)` return `{ok: true}` and store 22,259 (level 30); the stored total is never negative.
- **AC-18 [Unit] (R10)** Given `set_state(130)` first, when `set_state` is called with `-1`, `100.5`, `NAN`, `INF`, `-INF`, `"100"`, `true` and `null`, then each returns `{ok: false, code: "invalid_state"}` and `get_total_xp()` is still 130, `get_level()` still 3.
- **AC-19 [Unit] (R10)** `set_state(100.0)` is accepted and `get_total_xp()` returns the integer 100 (`typeof` is `TYPE_INT`); `set_state(0.0)` stores 0; `set_state(22259.0)` is accepted; `set_state(22259.5)` is refused.
- **AC-20 [Unit] (R10)** Given `set_state(5000)`, when `new_game()` is called, then `get_total_xp()` is 0 and `get_level()` is 1.
- **AC-21 [Unit] (R11)** Given the same start total and the same sequence of 20 `award` calls run twice from `new_game()`, then both record sequences and final totals are identical; a code review confirms no `RandomNumberGenerator`, `randi`, `randf`, `Time` or `OS` reference.
- **AC-22 [Unit] (R12)** `award` success returns `ok` true; `award(0, 1.0, 1.0)` returns exactly `{ok: false, code: "invalid_award"}`; `set_state(-1)` returns exactly `{ok: false, code: "invalid_state"}`; `level_bonus_for(0)` returns exactly `-1.0` and `level_bonus_for(5)` returns 0.1035 (within 1e-4), a float and not a Dictionary; a successful `set_state` returns no `levels_gained` key and emits no event.

**B. Formulas**

- **AC-23 [Unit] (F1)** The examples of AC-07 hold, `award(10, 1.0, 1.0)` is the minimum (10) and `award(80, 2.0, 1.6)` the maximum (256) with today's data; `award(10.5, 1.0, 1.0)` gives 11 (a fractional `species_xp` is valid).
- **AC-24 [Unit] (F1)** For every `species_xp` from 1 to 100, every `quality_mult` in {1.0, 1.25, 1.5, 2.0} and every `rating_mult` in {1.0, 1.1, 1.3, 1.6} (1,600 cases), `xp_gain` equals the integer oracle `max(1, (2 × s × Q × R + 40) div 80)` with Q = 4 × `quality_mult` and R = 10 × `rating_mult`; zero mismatches. The six exact ties of the GDD (12.5, 16.5, 19.5, 37.5, 49.5, 58.5) each round up, with the epsilon and, with today's data, also without it.
- **AC-25 [Unit] (F2)** `level_cost(1)` 50, `level_cost(2)` 62, `level_cost(3)` 84, `level_cost(29)` 1,828; `xp_at(1)` 0, `xp_at(4)` 196, `xp_at(30)` 22,259. The full 30-row table of the GDD matches `level_cost` and `xp_at` exactly.
- **AC-26 [Unit] (F3)** `level_for_total` of 0 is 1, of 49 is 1, of 50 is 2, of 111 is 2, of 112 is 3, of 130 is 3, of 22,258 is 29, of 22,259 is 30, of 30,000 is 30.
- **AC-27 [Unit] (F4)** Given `set_state(130)`: progress 18 / 84 = 0.2143 and `get_xp_to_next()` 66. Given 112: progress exactly 0.0, xp_to_next 84. Given 111: progress 61 / 62 = 0.9839, xp_to_next 1. Given 22,258: progress 1,827 / 1,828 = 0.9995, xp_to_next 1, level 29, not capped. Given 22,259: progress 1.0, xp_to_next 0.
- **AC-28 [Unit] (F5)** `level_bonus_for(n)` for n = 1, 2, 5, 10, 14, 20, 25, 30 is 0, 0.0283, 0.1035, 0.2024, 0.2628, 0.3300, 0.3702, 0.4000; the step from level 1 to 2 is 0.0283 and from 29 to 30 is 0.0053.
- **AC-29 [Unit] (F5)** `level_bonus_for(30)`, `(31)` and `(1000)` return exactly 0.40 (`m = LEVEL_CAP` returns the constant directly).
- **AC-30 [Unit] (F6)** Given `set_state(0)` and `award(80, 2.0, 1.6)`: total 256, level 4, `levels_gained` 3. Given `set_state(0)` and `award(80, 1.0, 1.6)` (128): total 128, level 3, `levels_gained` 2. Given `set_state(22200)` and 256: `xp_applied` 59, level 30, `levels_gained` 1, `capped` true, `xp_gain` 256. Given `set_state(22259)` and 256: `xp_applied` 0, `levels_gained` 0, `capped` true.
- **AC-31 [Unit] (F6)** For every case of AC-30: `xp_applied = min(xp_gain, 22259 − total_before)`, `total_after = total_before + xp_applied`, `levels_gained = level_after − level_before`, and `capped` is true exactly when `total_after` is 22,259. No award from any total in 0 to 22,259 with 1 to 256 XP returns a `levels_gained` above 3, and 3 occurs only from levels 1 and 2.
- **AC-32 [Unit] (States)** Given `set_state(22258)` and `award(1, 1.0, 1.0)`: Capped, progress 1.0, `capped` true, `levels_gained` 1. Given `set_state(22249)` and `award(10, 1.0, 1.0)`: `xp_applied` 10, level 29 to 30, `capped` true. Given `set_state(22258)` and a refused award: still Levelling. Given `set_state(22259)` and `new_game()`: Levelling with total 0.

**C. Data checks (design-time validation)**

- **AC-33 [Unit] (F2)** In STARTER, `level_cost(n)` is at least 1 and strictly greater than `level_cost(n − 1)` for every n from 2 to 29.
- **AC-34 [Unit] (F2)** The sum of `level_cost(1)` to `level_cost(29)` is 22,259, `xp_at(30)` is 22,259, and `TOTAL_XP_MAX` equals `xp_at(LEVEL_CAP)` (code review: computed, never a separate stored constant).
- **AC-35 [Unit] (F2)** The 30 `xp_at(n)` values equal the GDD table exactly: 0, 50, 112, 196, 308, 454, 638, 864, 1136, 1458, 1832, 2261, 2749, 3298, 3910, 4589, 5336, 6154, 7045, 8011, 9055, 10178, 11383, 12671, 14045, 15506, 17056, 18697, 20431, 22259.
- **AC-36 [Unit] (F5)** `level_bonus_for(n)` is strictly increasing for n = 1 to 30 and never above `LEVEL_BONUS_MAX` for any n from 1 to 1,000.
- **AC-37 [Unit] (F5)** Given starter gear power 1.0 and Pike challenge 2.2: P at level 13 is 1.2490 and 2.2 / P is 1.7614 (at or above the Super hard bound 1.75); at level 14 P is 1.2628 and the ratio 1.7422 (Hard); at level 30 P is 1.4000 and the ratio 1.5714 (Hard). The tier changes from Super hard to Hard between levels 13 and 14 and at no other level from 1 to 30.
- **AC-38 [Unit] (data file)** The data file holds STARTER exactly (including `SPECIES_XP_MAX` 10,000 and `XP_MULT_MAX` 10.0) and `XP_ROUND_EPS` between 1e-9 and 1e-6.

**D. Boundaries and inputs**

- **AC-39 [Unit] (F3)** For every n from 2 to 30: `level_for_total(xp_at(n) − 1)` is n − 1 and `level_for_total(xp_at(n))` is n.
- **AC-40 [Unit] (F4)** For every n from 2 to 29, `set_state(xp_at(n))` gives progress exactly 0.0 and `get_xp_to_next()` equal to `level_cost(n)`; `set_state(xp_at(n + 1) − 1)` gives `get_xp_to_next()` 1.
- **AC-41 [Unit] (F1)** `award(20, 1.25, 1.1)` gives 28 (27.5), `award(30, 1.5, 1.1)` gives 50 (49.5), `award(10, 1.25, 1.3)` gives 16 (16.25, not a tie).
- **AC-42 [Unit] (EC1)** Each of these returns `{ok: false, code: "invalid_award"}` with the total unchanged and no record: a multiplier of 0, of −1; `species_xp` 0, −5; NaN in any of the three arguments; INF in any; `"10"` in any; `true` in any; `null` in any; `species_xp` 10,001 and 1e300; a multiplier of 10.0001 and of 1e300 in either multiplier position (a product that would overflow to INF is refused before it is taken). A refused award is never converted to 1 XP; `award(1, 0.01, 1.0)` is valid and gives 1.
- **AC-42a [Unit] (EC1, bounds)** The bounds themselves are valid: given `set_state(0)`, `award(10000, 10.0, 10.0)` returns `ok` true, `xp_gain` 1,000,000, `xp_applied` 22,259, `level_after` 30, `levels_gained` 29, `capped` true, and `get_total_xp()` is 22,259; given `set_state(22259)` the same call gives `xp_applied` 0 and the total stays 22,259. For any valid argument triple at or below the bounds, `xp_applied` is between 0 and the room left and the total never falls.
- **AC-43 [Unit] (EC refused calls)** Given `set_state(130)`, after every refused call of AC-18 and AC-42 the total is 130, `get_level()` 3, `get_progress()` 0.2143 and `get_xp_to_next()` 66.
- **AC-44 [Unit] (EC load)** A `set_state` that changes the level returns no level-up record and emits no event; a following `award(1, 1.0, 1.0)` reports `level_before` equal to the loaded level.
- **AC-45 [Unit] (EC2)** Given `set_state(0)`, when `award(30, 1.25, 1.1)` is called twice, then the total is 82 and both calls return `xp_gain` 41.
- **AC-46 [Unit] (EC3, EC4)** Given `set_state(22259)`, when `award(80, 2.0, 1.6)` is called 10 times, then `get_total_xp()` is 22,259 after each and `get_progress()` is 1.0.
- **AC-47 [Unit] (EC6)** Given `set_state(112)`: level 3 and progress exactly 0.0; given `set_state(111)`: level 2.
- **AC-48 [Unit] (EC9)** Given a curve with `XP_BASE` 100 (costs 100, 112, 134; thresholds 0, 100, 212, 346) and `set_state(130)`, the level is 2, where STARTER gives 3 (no migration). Given an injected `LEVEL_CAP` 20 (`TOTAL_XP_MAX` 8,011) and `set_state(10000)`, the total is 8,011 and the level 20. Given an injected `LEVEL_CAP` 31 (`level_cost(30)` 1,924, `xp_at(31)` 24,183) and `set_state(22259)`, the level is 30, progress 0.0 and not capped.
- **AC-49 [Unit] (EC10)** Each of these constants injected into otherwise STARTER data makes load fail with `invalid_data` and a message naming the constant, and the system reports not ready: `XP_BASE` 0, 1.5; `XP_GROWTH` 0, −1; `XP_EXP` 0; `LEVEL_CAP` 1, 51, 30.5; `LEVEL_BONUS_SHAPE` 0; `LEVEL_BONUS_MAX` 0, −0.1; `SPECIES_XP_MAX` 0, 1.5, 1,000,001; `XP_MULT_MAX` 0, −1, 1,001; NaN or INF in each constant in turn. While not ready, `award`, `set_state` and `new_game` each return exactly `{ok: false, code: "not_ready"}` and change nothing, and `get_level()`, `get_progress()`, `get_xp_to_next()`, `get_total_xp()` and `level_bonus_for(5)` each return `-1` (`-1.0` for `level_bonus_for`; a number, never a Dictionary). A value inside the validity limits but outside its safe range (`XP_GROWTH` 20) loads without error.
- **AC-50 [Unit] (EC11)** `level_bonus_for(31)`, `(100)` and `(1000)` each return 0.4; `level_bonus_for(0)`, `(-1)`, `(1.5)`, `(NAN)`, `(true)` and `("5")` each return `-1.0`.
- **AC-51 [Unit] (EC13)** Given `set_state(0)` and `set_state(22259)` in turn, `award(30, 1.0, 1.1)` gives 33 both times and `award(30, 1.0, 1.0)` gives 30 both times.
- **AC-52 [Integration] (EC16)** For every species, quality and tier row of the real Fish & Pool Data, `species_xp` is at least 1 and at most `SPECIES_XP_MAX`, both multipliers are above 0 and at most `XP_MULT_MAX`, and `award` accepts every combination.

**E. Cross-system**

- **AC-53 [Integration, provisional] (X2, EC13)** Given a Normal Perch (30 XP) on starter gear, whose rating is Medium at level 20 (P 1.3300, ratio 0.7519) and Easy at level 21 (P 1.3390, ratio 0.7468), then the catch at level 20 awards 33 (30 × 1.0 × 1.1) and at level 21 awards 30, with no error or warning (confirm the tier bounds against the Difficulty Rating data).
- **AC-54 [Integration, provisional] (X2)** Given a Fine Medium Perch catch read from the real data, when the duel ends in a catch, then `award(30, 1.25, 1.1)` is called exactly once, before the card is built; the record shows `xp_gain` 41 and the result record carries `xp_gain`, `level_before`, `level_after`, `levels_gained` and `capped`. An escape, give-up or cancel makes 0 calls.
- **AC-55 [Integration, provisional] (X1)** `compute(SET1, 1)` returns 1.0, `compute(SET1, 10)` 1.2024, `compute(SET1, 20)` 1.3300, `compute(SET1, 1000)` 1.40 (clamped, not 20.98), `compute(SET3, 14)` 2.1599 (within 1e-4), `compute(SET1, 0)` Gear's `invalid_level`; the removed constant `LEVEL_BONUS_PER_LEVEL` appears nowhere in the data or code.
- **AC-56 [Integration, provisional] (X3, UI)** Given `set_state(130)`, the HUD shows level 3 and a bar filled to 0.2143; given `set_state(22259)`, level 30, a full bar and the label MAX; `LEVEL_DISPLAY_MAX` is at least 30. One retained screenshot each in `production/qa/evidence/`.
- **AC-57 [Integration, provisional] (X4, UI)** Given a Fine Medium Perch catch (`xp_gain` 41) at total 0 (level 1 to 1), the card shows 41 XP and no level-up line; at total 111 (level 2 to 3), 41 XP and a level-up line naming level 3; at total 22,259, 41 XP and no level-up line; a 256 XP award at total 0 (level 1 to 4) shows exactly one level-up line, naming level 4. One retained screenshot each.
- **AC-58 [Integration, provisional] (X5)** Given `set_state(130)` saved, the save holds `total_xp` 130 and no level or progress key; loaded into a fresh instance, `get_total_xp()` is 130, `get_level()` 3, progress 0.2143 and no level-up record is produced; a file edited to 30,000 loads as 22,259 (level 30); a file with 100.5 is refused with `invalid_state` and leaves the state unchanged.
- **AC-59 [Integration, provisional] (Pool Interaction, Difficulty Rating)** Given starter gear and a Normal Pike (challenge 2.2), when the angler level goes from 13 to 14 through an `award`, the Pike rating is recomputed from the new P and changes from Super hard to Hard, with no change to Fish & Pool Data.
- **AC-60 [Integration, provisional] (EC12)** Given a save at total 130, when a catch awards 41 XP and the game closes without saving, then after reload the total is 130 and the fish and coins of that catch are also absent.
- **AC-61 [Integration, provisional] (EC14)** The island HUD level does not change between the first frame after load and the next catch; it changes only through `set_state` at load and `award` after a catch, never during an open duel or prompt (documented playtest).
- **AC-62 [Integration, provisional] (Scene Flow boot)** Given a data file with `XP_BASE` 0, the boot stops on the error screen naming `XP_BASE` and the game does not start; a STARTER data file boots normally.

## Open Questions

| # | Question | Owner | Resolve by |
|--:|---|---|---|
| 1 | **Time to the cap.** The reference pacing (about 13.7 hours to level 30, about 410 catches) rests on an assumed average XP per catch, not a measured one. If about 10 hours is wanted, lowering `XP_GROWTH` to about 9 does it. Validate with a simulation of the real pool, quality and rating mix (Fish & Pool Data, Catch Roller, Difficulty Rating) | systems-designer, game-designer | After the Fishing Duel prototype |
| 2 | **Flip levels for other species, pools and gear sets.** Only the Pike flip (level 14 at starter gear) was checked against the new bonus curve; other pairs shift by up to about two levels either way. A small script should list the flip level per species, pool and gear set under the new and the old curve | systems-designer | The balance pass, before Gear X1 is applied |
| 3 | **Is the early bonus perceptible?** +2.8% at level 2 changes a rating only when a ratio sits within 2.8% above a tier boundary, so most early levels change nothing visible. Options: a level-up line that names a rating change when one happens; a more front-loaded curve (`s` about 0.10 with `LEVEL_BONUS_MAX` about 0.35, which moves the Pike anchor) | game-designer, ux-designer | The card UX spec |
| 4 | **XP for a new species.** A first-catch bonus tied to the Fishdex is not part of this version; decide with the Fishdex GDD whether a new entry pays XP, and who owns the rule | game-designer | Fishdex GDD |
| 5 | **A level-up notice outside the card.** The card shows the level-up (X4); a banner on the island (PLAN.md Phase 7) is not specified in the HUD GDD | ux-designer | HUD UX spec |
| 6 | **A skill point per level.** The Gear GDD notes a possible fishing skill tree later. This version gives the level only the power bonus; a skill-point reward would add a second use of the level and must avoid double counting with F5 | game-designer | Post-slice |
| 7 | **Rounding by float or by integer percent.** F1 uses a float product with an epsilon; integer-percent multipliers (125, 110, 130, 160) would avoid the epsilon but need a Fish & Pool Data change | lead-programmer | Architecture (an ADR or the code review) |
| 8 | **Curve table: computed at load or generated into the data file.** Either must give the identical table of F2; the choice affects the boot check and test data | lead-programmer | Architecture |
| 9 | **Rating feedback.** A level-up can lower a fish's rating tier and with it the XP of the same fish (Perch 33 to 30). It is mild and pushes players to harder fish; confirm in play that it does not feel like a punishment | game-designer | Playtest |
| 10 | **A consolation XP for an escape.** Locked at 0 in this version (XP only for a catch); revisit if the early game feels harsh | game-designer | Playtest |
| 11 | **Shared boot amendment.** Scene Flow's boot should wait for this system's curve data like every other table and stop on an invalid constant | systems-designer | When Scene Flow is next amended |
