# Catch Roller

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-29
> **Last Verified**: 2026-11-03
> **Revision 2026-11-29**: amended to the playtested duel of `prototypes/fishing-duel-concept/REPORT.md` (power level with a tip, bar speed and drift set by rating tier, a 20-30 m line for every fish); not re-verified.
> **Implements Pillar**: none (no pillars file exists; follows the core loop in design/game-brief.md)

## Summary

The Catch Roller decides a whole catch at the moment the player confirms a lure: which fish bites (shifted toward rarer fish in bigger pools), how big and how good it is, how much line it starts with (20 to 30 m for every fish), how wide its bar is, how fast and how restless the bar is (set by the fish's difficulty tier), how big the tip of the player's power level is against this fish, and how hard it is for this player. It returns one read-only catch plan that the Fishing Duel plays out, and it supplies the single adjusted fish table that the entry prompt, the lure picker and the roll all rate with. It exists so that the rating, the fight and the result card always agree, and so a catch can be replayed from its seed.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Fish & Pool Data, Gear & Stat Engine, Lures, Difficulty Rating, Hats (not designed; inputs are arguments)`

## Overview

The Catch Roller decides a whole catch in one step, at the moment the player confirms a lure and before the duel starts. Given the pool the player entered, the lure chosen, the equipped gear and the worn hat, it picks which fish bites (species), how big this individual fish is, its quality (Normal to Perfect), how much line it starts with (the same 20 to 30 m range for every fish, a little more for a longer one), how wide its bar is, how hard it is for this player (its rating), and, from that rating, how fast the bar moves, how fast it drifts while resting, and how big the tip of the player's power level is against this fish. All of this is returned as one **catch plan**, which the Fishing Duel plays out and the result card reports; the duel itself contains no further luck. The player never meets the roller directly: they influence it by where they fish (the pool's type and size), which lure they spend, what gear they carry and which hat they wear, and they see its effect as the rating, the fish and the size on the result card. Deciding at the cast keeps the rating shown to the player, the plan the duel runs and the card at the end in agreement, makes a catch repeatable from its seed for testing, and lets the duel be built and tuned on its own. Without it, the species and sizes the data tables describe would never turn into a fish.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. A pure function of a request and a seed.** `roll(request, seed)` returns one **catch plan** and keeps nothing: no state between casts, no side effects, no clock. The same request and seed always give the same plan. It needs Fish & Pool Data and Difficulty Rating to be Ready; otherwise it fails with `not_ready`. A failed call returns an error and no plan; nothing is defaulted.

**2. The request.** Everything the roller uses is passed in:
- the **pool**: its type id and its size id (`small`, `medium`, `large`), as handed over on entry;
- the **lure effects** of the lure chosen: `meter_reduction`, `quality_bonus`, `bar_size_bonus` (all 0 for "No lure");
- the **gear stats** from the Gear & Stat Engine's `compute`: `meter_reduction` (the Line's), `bar_slow`, `pull_back_reduction`, and the stats the duel needs (`rise_rate`, `fall_rate`, `reel_speed`, `marker_size`, which is now the **tip base size** of the power level), plus the **player power** `P`;
- the **hat effects**: `rarity_shift` and `quality_bonus`, both 0 for no hat or the Yellow Hat (**provisional**: Hats is not designed, so these two names and their meaning are this GDD's proposal);
- the **seed**, a whole number supplied by the caller.

The roller reads no table of Gear, Lures or Hats, so none of them is a build dependency; it reads Fish & Pool Data (species, quality tiers, pool types, pool sizes, rating tiers).

**3. When it is called.** The Fishing Duel calls it once, when the player confirms the lure picker, and runs the plan. The caller should call the roller **before** it spends anything (the Inventory's `consume_lure`, the Spawner's `mark_used`), so a roll that fails costs the player nothing. Backing out of the picker never calls it. The picker itself does not roll: it only shows ratings (rule 5). *(Provisional until the Fishing Duel and Lure Picker are designed.)*

**4. Three draws, always in this order.** The roller takes three uniform random numbers in [0, 1) from the seed, in a fixed order: `u_species`, `u_quality`, `u_size`. Each decision uses exactly its own draw, so changing a lure, a hat or a gear piece changes the odds but never which random number a decision sees. All three draws are always taken, even from a one-species table. **Every pick uses one convention**: the first entry whose running total is strictly above `u × total`; if floating-point rounding leaves no entry above it (a `u` just below 1), the last entry with a weight above 0 is taken, so a pick always succeeds. The pick is a pure helper `pick(entries, u)` and the three draws come from an **injectable draw source** (seeded by default, scripted or logging in tests); both are test seams, so that "the same draws" and the fallback can be tested. (How the seed becomes numbers, and which generator is used, is an architecture decision.)

**5. The adjusted fish table.** `table_for(pool type, pool size, hat)` returns the pool type's fish table as a list of (species id, weight) in file order, after the **rarity shift**. The shift `r` is the pool size's `rarity_shift` plus the hat's `rarity_shift`, capped at `RARITY_SHIFT_MAX`. It moves a fraction `r` of the weight of each rarity tier present in the table up to the next higher tier that is present (a table whose species are all one tier is unchanged); the top present tier loses nothing and gains what the tier below it gives up, and inside a tier the species keep their relative weights, the weight moved up being spread over the receiving tier's species in proportion to their own weights (Formulas F1). When a middle tier is absent, weight moves straight to the next present tier, so the shift's reach depends on which tiers a table holds. **The roll, the entry prompt and the lure picker all rate and pick with this one table**, so the rating shown always matches what can bite. The picker calls `table_for` and then Difficulty Rating's `rate_pool_for_lures`; the entry prompt does the same with No lure (amendment to Pool Interaction & Entry, see Dependencies).

**6. Which fish.** The species is picked from the adjusted table by `u_species`: the first species whose running total of weights strictly exceeds `u_species × total` (file order). The lure, gear and quality do not change the species.

**7. Which quality.** The **quality bonus** is the lure's `quality_bonus` plus the hat's, capped at `QUALITY_BONUS_MAX`. It moves a fraction `q` of the chance of each tier up one tier from the **base chances** `BASE_QUALITY_CHANCE` (normal 0.80, fine 0.15, excellent 0.04, perfect 0.01); the top tier keeps its own chance and gains from the one below (Formulas F2). The quality is picked by `u_quality` over the shifted chances in tier order (normal first), with the same running-total convention as rule 6.

**8. How big this fish is.** The size draw is lifted by the pool size's `size_roll_bonus` `b`: `u = u_size + b × (1 − u_size)`, a fraction `b` of the way to the top. `u` then places the fish inside its species ranges with **one** number, so a longer fish always has more line out: `length_cm = length_min + u × (length_max − length_min)` and `meter_base = LINE_MIN + u × (LINE_MAX − LINE_MIN)` (Formulas F3). The line range is **the same for every species** (20 to 30 m): a fish's size moves its line only inside that range, so a longer fish of a species has a little more line, but a small species does not start with less line than a big one. Quality does not change the size.

**9. Start meters.** The meters the fish starts with are `meter_base` times (1 − the lure's `meter_reduction`) times (1 − the Line's `meter_reduction`), and never below `METER_FLOOR` (3 m, provisional) (Formulas F4). The floor is now only a guard: the smallest possible start is 20 × 0.5 × 0.8 = 8 m, so it cannot bind with the designed data. Difficulty Rating does not apply the floor (its rule 9 and AC-11), which is deliberate: the rating is about the fish, the floor is about the plan.

**10. The fish bar's size.** The bar's size is the species' `bar_size` times the quality's `bar_factor` times (1 + the lure's `bar_size_bonus`), kept between `BAR_SIZE_MIN` and `BAR_SIZE_MAX` (Fish & Pool Data F4). Its **speed and its resting drift are not set here**: they depend on the rating tier, which is known only after rule 11 (Formulas F5).

**11. The rating, then everything the tier sets.** The order matters, because the bar's speed depends on the rating and the rating depends on the rolled fish: (a) the draws, size, line and bar size (rules 6 to 10) are computed first; (b) the plan's rating is Difficulty Rating's `rate_fish` for the rolled species and quality with `P` and the lure's `meter_reduction` and `bar_size_bonus` (the Line's cut is already in `P`; the quality bonus is not an input); (c) only then, from the tier, the plan takes the **`bar_speed`** (the tier's `bar_speed` times (1 − `bar_slow`), with `bar_slow` limited to `BAR_SLOW_CAP` so a gear set can never slow the bar below 40% of the tier speed), the **`drift_speed`** (the tier's `drift_speed`, not slowed by `bar_slow`) and the `pull_back_factor`; (d) the fish's effective pull-back is the species' `pull_back` times that factor times (1 − the gear's `pull_back_reduction`) (Formulas F5, F6); (e) the **`tip_size`** is the gear's `marker_size` times the species' `tip_factor` (Formulas F5). The species no longer has a bar speed: a fish's speed is the speed of its difficulty tier, so the same species is faster when it is rated harder. The plan's rating must equal a direct call of `rate_fish` with the same arguments. The roller supplies the numbers only; the power level, the tip and the overlap are simulated by the Fishing Duel.

**12. The catch plan.** A read-only record with: the pool type and size ids; the species id and quality id; `length_cm`; the start meters; the fish bar's size, `bar_speed` and `drift_speed`; the `tip_size`; the effective pull-back and its two factors; the rating (tier id, ratio, margin); a copy of the **player block** (the gear stats and `P` the roll used, so the duel needs no other lookup); the lure effects used; the **quality bonus `q` and the rarity shift `r` after capping**; and the seed. The plan holds no XP, price, Fishdex entry or outcome: those belong to Angler XP & Level, the Shop, the Fishdex and the Fishing Duel, which compute them from the species, quality and tier.

**13. What it does not do.** It does not spend a lure, mark a pool, add a fish, decide whether the fish is caught or escapes, simulate the bar, rate a whole pool (Difficulty Rating), choose the pool or lure, or keep the odds from sending the player a harder fish than the pool's rating suggests: the rating is advice, a catch can be one tier harder (Difficulty Rating rule 5). It does not enforce the 40% catchability rule at run time; that is a design-time check (Fish & Pool Data F3).

### States and Transitions

None: the roller is a set of pure functions. It is available when Fish & Pool Data and Difficulty Rating are Ready and returns `not_ready` otherwise.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Fish & Pool Data, Gear & Stat Engine, Lures and Difficulty Rating, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Fish & Pool Data | Reads | Species rows, quality tiers, pool types and their fish tables, pool-size `rarity_shift` and `size_roll_bonus`, rating tiers (`pull_back_factor`, `bar_speed`, `drift_speed`), species `tip_factor`, `BAR_SIZE_MIN`, `BAR_SIZE_MAX`. It reads no species `bar_speed`, `meter_min` or `meter_max` (removed) | Fish & Pool Data defines the tables; this GDD owns `LINE_MIN` and `LINE_MAX` |
| Difficulty Rating | Calls | `rate_fish` for the plan | Difficulty Rating defines the rating |
| Gear & Stat Engine | Is given | The effective stats and `P` from `compute`, as arguments; `marker_size` is the tip base size | Gear defines the stats |
| Lures | Is given | The chosen lure's three effects, as arguments | Lures defines the effects |
| Hats | Is given (provisional) | `rarity_shift` and `quality_bonus` of the worn hat, as arguments, 0 by default | Hats will define them |
| Fishing Duel | Is called by | `roll(request, seed)`; reads the plan | The duel owns the call and the simulation |
| Lure Picker & Catch Result | Is called by | `table_for`, then `rate_pool_for_lures` with its result | The screens own layout |
| Pool Interaction & Entry | Is called by | `table_for` for the entry prompt's rating (amendment A5) | Pool Interaction owns the prompt |
| Angler XP & Level, Shop, Fishdex | Indirect | The species, quality and rating tier in the plan | Each owns its own formula |

> **→ becomes an ADR**: how the seed is made and turned into the three draws (a seeded `RandomNumberGenerator`, one per cast), where the roller's base chances and the roller's constants live in the data files, and whether `roll` and `table_for` are static functions or an autoload are architecture decisions (`/architecture-decision`).

## Formulas

### Constants

| Constant | Value | Safe range | Source | Affects |
|---|---|---|---|---|
| `BASE_QUALITY_CHANCE` | normal 0.80, fine 0.15, excellent 0.04, perfect 0.01 (sums to 1) | Perfect 0.005–0.03; each at least 0 | data file (this system) | How often a fish is better than Normal |
| `QUALITY_BONUS_MAX` | 0.60 | 0.5–0.8; at least `LURE_QUALITY_MAX` (0.50), or a hat could add nothing | data file (this system) | The total of lure and hat quality bonus |
| `RARITY_SHIFT_MAX` | 0.50 | 0.3–0.7; at least the largest pool-size `rarity_shift` (0.30) | data file (this system) | The total of pool-size and hat rarity shift |
| `LINE_MIN`, `LINE_MAX` | 20 m, 30 m | `LINE_MIN` 15–25 and `LINE_MAX` 25–40, always `LINE_MIN` below `LINE_MAX` (otherwise the data load fails) | data file (this system) | The line every fish starts with before lure and Line (F3, F4); the same for every species |
| `METER_FLOOR` | 3 m (provisional) | 2–4, and at most `LINE_MIN` (20); a larger floor fails the data load. A guard only: the smallest start is 20 × 0.5 × 0.8 = 8 m, so it cannot bind | data file (this system) | The least line a fish can start with |
| Pool-size `rarity_shift`, `size_roll_bonus` | small 0 / 0; medium 0.15 / 0.05; large 0.30 / 0.10 | fixed here | Fish & Pool Data | Rarity shift (F1) and size lift (F3) |
| `BAR_SIZE_MIN`, `BAR_SIZE_MAX` | 0.05, 0.60 | — | Fish & Pool Data (registry `bar_size_min`, `bar_size_max`) | The bar clamp (F5) |
| `BAR_SLOW_CAP` | 0.60 | — | Gear & Stat Engine (registry `bar_slow_cap`) | The bar speed floor (F5) |
| Rating-tier `bar_speed`, `drift_speed` | easy 0.55 / 0.05; medium 0.80 / 0.07; hard 1.10 / 0.10; super hard 1.50 / 0.14 (bar lengths per second) | prototype starting values | Fish & Pool Data (rating tiers) | The bar's speed and resting drift (F5) |
| Species `tip_factor` | minnow 1.0, perch 0.8, pike 0.6 | prototype starting values | Fish & Pool Data (species) | The tip size (F5) |

### F1. The adjusted fish table

The adjusted_weight formula is defined as:

`r = min(RARITY_SHIFT_MAX, rs_pool + rs_hat)` · with the rarity tiers present in the table in order `t_1 < … < t_k` and `M_t = Σ weights of the species of tier t`: `M'_{t_i} = M_{t_i} × (1 − r) + M_{t_{i−1}} × r`, where the first term drops the `(1 − r)` for `i = k` (the top tier keeps all of its own weight) and the second term is 0 for `i = 1` · `w'_s = w_s × M'_t / M_t` for every species `s` of tier `t` · with `k = 1` nothing changes

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| w_s | float | above 0 | Fish & Pool Data (the pool type's `fish_table`) | A species' weight |
| rs_pool | float | 0, 0.15 or 0.30 | Fish & Pool Data (pool-size table) | The pool size's rarity shift |
| rs_hat | float | 0 or more | request (Hats, provisional) | The worn hat's rarity shift |
| r | float | 0–`RARITY_SHIFT_MAX` | calculated | The fraction moved up one tier |
| M_t, M'_t | float | 0 or more | calculated | The weight of a tier before and after |
| w'_s | float | above 0 | calculated | The adjusted weight |

**Output Range:** `Σ w'_s = Σ w_s` (the total is kept), every `w'_s` is above 0, and the file order is kept. **Example:** `deep_pool` (perch 3 common, pike 2 uncommon, total 5): small pool, r = 0: pike 2 (40%). Medium, r = 0.15: perch 3 × 0.85 = 2.55, pike 2 + 3 × 0.15 = 2.45 (49%). Large, r = 0.30: perch 2.1, pike 2.9 (58%). Large with a hat of 0.10, r = 0.40: perch 1.8, pike 3.2 (64%). `moonlit_pool` (pike 4, perch 1) large: perch 0.7, pike 4.3 (86%). `silver_shoal` (minnow 8, perch 2, both common) and `reed_pool` (perch only): unchanged at every size.

**Pick.** The species is the first one in file order whose running total of adjusted weights is strictly above `u_species × total`. With `deep_pool` large and `u_species` 0.45: the total is 5, 0.45 × 5 = 2.25, perch's running total is 2.1 (not above) and pike's is 5.0, so the fish is a pike. (Floating-point products such as 3 × 0.7 are not exactly 2.1, so tests avoid boundary values that depend on the last bit; the fallback of Core Rule 4 covers a `u` just below 1.) The shift's reach depends on the tiers present: with only common and rare species, common weight moves straight to rare.

### F2. The quality chances

The quality_chance formula is defined as:

`q = min(QUALITY_BONUS_MAX, q_lure + q_hat)` · `p'_0 = p_0 × (1 − q)` · `p'_1 = p_1 × (1 − q) + p_0 × q` · `p'_2 = p_2 × (1 − q) + p_1 × q` · `p'_3 = p_3 + p_2 × q`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| p_0 … p_3 | float | 0–1, sum 1 | `BASE_QUALITY_CHANCE` | Normal, fine, excellent, perfect before the bonus |
| q_lure | float | 0 or more (Lures caps it at 0.50) | request (Lures) | The lure's `quality_bonus` |
| q_hat | float | 0 or more | request (Hats, provisional) | The hat's `quality_bonus` |
| q | float | 0–`QUALITY_BONUS_MAX` | calculated | The fraction of each tier moved up |
| p'_i | float | 0–1, sum 1 | calculated | The chances used |

**Output Range:** `Σ p'_i = 1`; the Perfect chance runs from 0.010 (q = 0) to 0.034 (q = 0.60) and the Normal chance from 0.80 to 0.32. **Example:** the starter lures: no lure (q 0): 0.80 / 0.15 / 0.04 / 0.01; worm (q 0): the same; spinner (q 0.05): 0.76 / 0.1825 / 0.0455 / 0.012; glow bait (q 0.25): 0.60 / 0.3125 / 0.0675 / 0.02; a full lure with a hat (q 0.60): 0.32 / 0.54 / 0.106 / 0.034. **Pick:** the tier is the first, in the order normal, fine, excellent, perfect, whose running total is strictly above `u_quality`; with glow bait and `u_quality` 0.65 the running totals are 0.60 and 0.9125, so the fish is Fine (a `u_quality` exactly on a running total is not specified by an example, since the sums are not exact in floating point).

### F3. The size

The size formula is defined as:

`u = u_size + b × (1 − u_size)` · `length_cm = round1(length_min + u × (length_max − length_min))` · `meter_base = LINE_MIN + u × (LINE_MAX − LINE_MIN)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| u_size | float | 0 to below 1 | the seed | The size draw |
| b | float | 0, 0.05 or 0.10 | Fish & Pool Data (pool-size `size_roll_bonus`) | The lift toward the top |
| u | float | 0 to below 1 | calculated | The place in the species' range |
| length_min, length_max | float, cm | per species | Fish & Pool Data | The species' length range |
| LINE_MIN, LINE_MAX | float, m | 20 and 30 (safe 15–25 and 25–40) | data file (this system) | The line range, the same for every species |
| meter_base | float, m | `LINE_MIN` to below `LINE_MAX` (20 to below 30) | calculated | The line before lure and Line |
| round1 | function | — | constant | Round to one decimal, half up |

**Output Range:** `u` is in [0, 1) for a small pool and in [b, 1) for a medium or large one (it is below 1 while `b` is below 1); `length_cm` lies inside its species range, and can equal `length_max` after rounding (for a pike when `u` is 0.99889 or more) but never exceed it while the bounds have one decimal; `meter_base` lies in [20, 30) for every species. A larger `u` always gives a longer fish of the same species with more line out, and one `u` for both makes length and line correlate perfectly within a species, on purpose; across species there is no link (a minnow can start with more line than a pike). The mean `u` is 0.5, 0.525 and 0.55 for small, medium and large pools, so the mean `meter_base` is 25.0, 25.25 and 25.5 m. **Example:** a pike (45–90 cm) in a large pool, `u_size` 0.40: `u` = 0.40 + 0.10 × 0.60 = 0.46, length 45 + 0.46 × 45 = 65.7 cm, `meter_base` 20 + 0.46 × 10 = 24.6 m. At `u_size` 0 in a small pool: 45.0 cm and 20 m; the largest possible is 90.0 cm (after rounding) and just under 30 m. A minnow at the same `u` of 0.46 also has `meter_base` 24.6 m.

### F4. The start meters

The start_meters formula is defined as:

`start = max(METER_FLOOR, meter_base × (1 − m_lure) × (1 − m_line))`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| meter_base | float, m | 20 to below 30 | F3 | The size-based start |
| m_lure | float | 0–0.50 | request (Lures) | The lure's `meter_reduction` |
| m_line | float | 0–0.20 | request (Gear) | The Line's `meter_reduction` |
| METER_FLOOR | float, m | 2–4 (default 3) | data file | The least line (a guard) |

**Output Range:** `start` is at least `METER_FLOOR` and at most `meter_base`; with the designed data it lies in [8.0, 30) m: the smallest is a fish at `LINE_MIN` (20 m) with the strongest lure (0.50) and Line (0.20), 20 × 0.5 × 0.8 = 8.0 m, which is above the 3 m floor, so **the floor cannot bind** and only guards later data (a smaller `LINE_MIN` or a stronger lure or Line). The largest is a fish just under `LINE_MAX` with no lure and no Line. **Example:** the pike above (24.6 m) with a spinner (0.30) and a tier-4 Line (0.15): 24.6 × 0.70 = 17.22; 17.22 × 0.85 = 14.637 m. The smallest case: 20 × 0.5 × 0.8 = 8.0 m, so the plan starts at 8.0 m. The floor would act only if injected higher (a floor of 10 gives 10.0 m for that case).

### F5. The fish bar and the tip

The fish_bar formula is defined as (the speeds and the tip are computed **after** the rating, Core Rule 11; `tier` is the tier of the plan's `rate_fish`):

`bar_size = clamp(species.bar_size × bar_factor × (1 + bonus_lure), BAR_SIZE_MIN, BAR_SIZE_MAX)` · `bar_speed = tier.bar_speed × (1 − min(bar_slow, BAR_SLOW_CAP))` · `drift_speed = tier.drift_speed` · `tip_size = marker_size × species.tip_factor`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| species.bar_size | float | 0.12–0.30 | Fish & Pool Data | The bar at Normal quality (fraction of the power bar) |
| bar_factor | float | 0.7–1.0 | Fish & Pool Data (quality tier) | The quality's bar factor |
| bonus_lure | float | 0–0.60 | request (Lures) | The lure's `bar_size_bonus` |
| tier | text | easy, medium, hard, super_hard | Difficulty Rating (`rate_fish`, Core Rule 11) | The rating tier of this fish |
| tier.bar_speed | float | 0.55 / 0.80 / 1.10 / 1.50 | Fish & Pool Data (rating tier) | Bar lengths per second before slowing; **the species has no bar speed** |
| tier.drift_speed | float | 0.05 / 0.07 / 0.10 / 0.14 | Fish & Pool Data (rating tier) | Bar lengths per second while the fish bar rests (it is never still) |
| bar_slow | float | 0–`BAR_SLOW_CAP` (0.51 at most for the designed gear) | request (Gear) | The gear's slowing (capped by Gear at `BAR_SLOW_CAP`); it slows `bar_speed` only, never `drift_speed` |
| marker_size | float | 0.10–0.30 (starter 0.10) | request (Gear) | The tip base size |
| species.tip_factor | float | 0.6–1.0 (minnow 1.0, perch 0.8, pike 0.6) | Fish & Pool Data | The fish's factor on the tip |
| tip_size | float | 0.06–0.30 (starter gear 0.06–0.10) | calculated | The tip's size as a fraction of the power bar; the tip is [max(0, L − tip_size), L] for power level L |

**Output Range:** `bar_size` in 0.05–0.60 (at the default data the widest is 0.48, a Normal minnow with the widest lure, so the cap never binds; it guards later data). `bar_speed` is at least 40% of the tier speed: from 0.22 (Easy at the cap) to 1.50 (Super hard, no slowing); with designed gear (`bar_slow` at most 0.51) from 0.2695 (0.55 × 0.49) to 1.50. `drift_speed` is one of 0.05, 0.07, 0.10, 0.14 whatever the gear. `tip_size` runs from 0.10 × 0.6 = 0.06 to 0.30 × 1.0 = 0.30 and is positive while both factors are. The duel's overlap window is `tip_size + bar_size` wide (starter gear, Normal minnow with a worm: 0.10 + 0.39 = 0.49; Perfect pike with no lure: 0.06 + 0.084 = 0.144). **Example (the tier is assumed in each line; how it is reached is F6's business):**
- A Normal minnow with a worm, rated Easy: `bar_size` 0.30 × 1.0 × 1.30 = 0.39; `bar_speed` with starter gear (`bar_slow` 0) 0.55 × 1 = 0.55, with a tier-4 gear set (`bar_slow` 0.2775) 0.55 × (1 − 0.2775) = 0.55 × 0.7225 = 0.397375; `drift_speed` 0.05 in both; `tip_size` 0.10 × 1.0 = 0.10 (starter gear).
- A Fine perch with a spinner, rated Medium: `bar_size` 0.20 × 0.9 × 1.10 = 0.198; `bar_speed` 0.80 (starter gear); `drift_speed` 0.07; `tip_size` 0.10 × 0.8 = 0.08.
- A Perfect pike with no lure, rated Super hard: `bar_size` 0.12 × 0.7 = 0.084, above the 0.05 floor; `bar_speed` 1.50 (starter gear) or 1.50 × 0.7225 = 1.08375 (tier-4 set); `drift_speed` 0.14 in both (not slowed); `tip_size` 0.10 × 0.6 = 0.06.
- The same Pike rated Hard instead (a better `P`): `bar_speed` 1.10 (starter gear), `drift_speed` 0.10; this is why the speed is computed after the rating.

### F6. The pull-back

The pull_back formula is defined as:

`pull_back_eff = species.pull_back × pull_back_factor(tier) × (1 − pull_back_reduction)` · `tier` = the tier of `rate_fish(P, species, quality, lure effects)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| species.pull_back | float, m/s | 0.6–1.6 | Fish & Pool Data | The species' pull before the tier |
| pull_back_factor | float | 0, 0, 1.0, 2.5 (easy, medium, hard, super hard) | Fish & Pool Data (rating tier) | The tier's factor |
| pull_back_reduction | float | 0–0.64 (0.51 for the tier-4 set) | request (Gear) | The gear's reduction |
| tier | text | easy–super_hard | Difficulty Rating | The rating of this fish |

**Output Range:** 0 (a fish rated Easy or Medium does not pull back) up to 4.0 m/s (a Super hard Pike with no reduction). **Example:** a Perfect Pike with a worm at P 1.0: `rate_fish` ratio = 2.2 × 1.24 × 0.95 / 1.3^0.5 = 2.273, Super hard, factor 2.5; with starter gear (reduction 0): 1.6 × 2.5 = 4.0 m/s, faster than the starter reel's 2.5 m/s; with a tier-4 set (reduction 0.51): 1.6 × 2.5 × 0.49 = 1.96 m/s. A Normal Minnow with no lure at P 1.0: ratio 0.5, Easy, factor 0, so 0 m/s. **Notes.** (1) The factor is 0 for Easy and Medium by Fish & Pool Data, so there is a step at ratio 1.25 from no pull-back to the full species pull-back, and a Minnow's own `pull_back` only matters if its rating reaches Hard; this is that table's design, not a rule of the roller. (2) A Normal Pike at starter gear is Super hard with a pull-back of 4.0 m/s, above the reel's 2.5 m/s. The pull acts only while the tip is off the fish bar (the Fishing Duel's rule; the roller only supplies the number). **The prototype found Hard and Super hard pull-back too strong for starter gear** (the tester called the Pike "almost impossible to catch as it pulls back too much"; `prototypes/fishing-duel-concept/REPORT.md`). No pull-back number is changed here: it is to be tuned through gear, fish and lure (Open Questions 6). (3) Gear acts twice on a fish's difficulty, deliberately: it raises `P` (and so can lower the tier) and `pull_back_reduction` then reduces the pull of whatever tier results.

## Edge Cases

*`game-designer` and `systems-designer` were not consulted for Detailed Design and Edge Cases: Lean mode (the systems-designer reviewed Formulas). Review manually before production.*

**The call and its inputs.** Checks run in this order and the first failure wins: `not_ready`, `invalid_seed`, `invalid_stats`, `invalid_lure`, `invalid_hat`, `unknown_pool_type`, `unknown_pool_size`. A failed call returns the code and no plan, and changes nothing.

- **If Fish & Pool Data or Difficulty Rating is not Ready**: `not_ready`, for `roll` and for `table_for`.
- **If the seed is not a whole number** (a decimal, text, a missing value, NaN): `invalid_seed`. Any whole number, negative or large, is accepted.
- **If the gear stats are missing a key, or `P` is not a finite number above 0, or a reduction or `bar_slow` is not a finite number from 0 to below 1, or a duel stat (`rise_rate`, `fall_rate`, `reel_speed`, `marker_size`, the tip base size) is not a finite number above 0**: `invalid_stats`, naming the first bad key in the order `P`, `meter_reduction`, `bar_slow`, `pull_back_reduction`, `rise_rate`, `fall_rate`, `reel_speed`, `marker_size`.
- **If `table_for` is called**: it returns the same codes that apply to its inputs, in the same order: `not_ready`, `invalid_hat`, `unknown_pool_type`, `unknown_pool_size`. A `P` below 1 is accepted (Difficulty Rating allows it).
- **If a lure effect is missing, not a finite number, or `meter_reduction` is 1 or more, or `quality_bonus` or `bar_size_bonus` is negative**: `invalid_lure`. Values above the Lures caps (0.50, 0.50, 0.60) are not refused here: Lures owns its caps, and the roller's own limits (below) apply on top.
- **If a hat effect is missing, not a finite number or negative**: `invalid_hat`. "No hat" is `{0, 0}`.
- **If the pool type or the pool size is not in Fish & Pool Data**: `unknown_pool_type` or `unknown_pool_size`. The roller does not check that the pool still exists, is unused or has time left: that is the Spawner's and the Duel's business.

**The odds**

- **If the pool type has one species** (`reed_pool`): that species is always picked; all three draws are still taken, so `u_quality` and `u_size` are unaffected.
- **If a lure and a hat together ask for more quality bonus than `QUALITY_BONUS_MAX`** (a 0.50 lure and a 0.20 hat): the total is capped at 0.60 and the plan records the capped value; the hat is never refused for it.
- **If the hat's rarity shift and the pool size's together pass `RARITY_SHIFT_MAX`**: capped at 0.50.
- **If the table holds species of only one rarity tier**: the rarity shift changes nothing, whatever its size.
- **If a quality tier has a chance of exactly 0** (a data change): it is skipped in the pick, never returned.
- **If `u_species`, `u_quality` or `u_size` is just below 1**: the fallback of Core Rule 4 returns the last entry with a weight above 0; a pick never fails.
- **If the rolled fish is harder than the pool's rating suggests** (a Perfect Pike in a pool rated Medium): allowed and expected; the plan carries its own rating, which can be one tier harder (Difficulty Rating rule 5).

**The plan**

- **If the 3 m floor would apply**: with the designed data it cannot (the smallest start is a fish at `LINE_MIN` 20 m with the strongest lure and Line: 20 × 0.5 × 0.8 = 8.0 m). If later data lowers `LINE_MIN` or raises the caps so that the product falls below `METER_FLOOR`, the plan starts at `METER_FLOOR`; the rating does not use meters at all (Difficulty Rating rule 9), so it is the same with or without the floor.
- **If `LINE_MIN` is not below `LINE_MAX`, or `METER_FLOOR` is above `LINE_MIN`**: the data load fails and names the constant; no plan is ever rolled with such data.
- **If the rating is Easy, Medium, Hard or Super hard for the same species** (a better or worse `P`, a different lure): the plan's `bar_speed` and `drift_speed` follow the tier, not the species; a Pike rated Easy has `bar_speed` 0.55 at `bar_slow` 0, a Minnow rated Super hard has 1.50.
- **If `bar_slow` is at or above `BAR_SLOW_CAP`**: `bar_speed` uses the cap (at least 40% of the tier speed); `drift_speed` is unchanged either way, since gear never slows the resting drift.
- **If a species has no `tip_factor`, or a tier has no `bar_speed` or `drift_speed`, in the data**: that is a Fish & Pool Data load failure; the roller never defaults them. With `marker_size` above 0 and `tip_factor` above 0, `tip_size` is always above 0.
- **If the fish bar would pass `BAR_SIZE_MAX` or fall below `BAR_SIZE_MIN`**: it is clamped to the limit; this cannot happen with the designed data and guards later data.
- **If `rate_fish` fails after the draws** (a table that changed between the checks and the call, which should not happen): the whole call fails with its code and no partial plan is returned.
- **If the same request and seed are rolled twice**: the two plans are equal in every field (the Duel can safely re-roll after a failed scene switch). Different seeds give the same plan only by chance.
- **If the returned plan is changed by the caller**: it is a copy; a later `roll` is unaffected and the next plan is a fresh copy.
- **If a gear stat or a lure effect changes between two rolls with the same seed**: `u_species`, `u_quality` and `u_size` are unchanged; only the odds and the formulas move, so the same seed can give a different fish.

**Rating consistency**

- **If the prompt, the picker and the roll are called with the same pool, lure and hat**: they use the same `table_for` result and therefore the same weights; the plan's rating equals the picker's per-species rating for that fish (Difficulty Rating AC-41).
- **If the hat or the lure changes between the picker and the roll** (it cannot while the picker is open): the roll uses what is in the request; the picker's ratings are advice only.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Fish & Pool Data | Hard | Species rows (including `tip_factor`), quality tiers, pool types and fish tables, pool-size table, rating tiers (including `bar_speed` and `drift_speed`), `BAR_SIZE_MIN`, `BAR_SIZE_MAX`. The species `bar_speed`, `meter_min` and `meter_max` are no longer read; `LINE_MIN` and `LINE_MAX` live in this system's data | Designed (amendment A8 pending) |
| Difficulty Rating | Hard | `rate_fish` | Designed |
| Gear & Stat Engine | Data contract | The effective stats and `P`, passed as arguments; no call and no build dependency; `marker_size` is the tip base size | Designed (amendment A8 pending) |
| Lures | Data contract | The chosen lure's three effects, passed as arguments | Designed |
| Hats | Data contract (provisional) | `rarity_shift` and `quality_bonus` of the worn hat, passed as arguments, 0 by default; the field names are this GDD's proposal | Not designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Fishing Duel | Hard | `roll`; the plan (including `bar_speed`, `drift_speed`, `tip_size`); it simulates the power level, the tip and the overlap | Needs Revision (amendment A8 pending) |
| Lure Picker & Catch Result | Hard | `table_for` for the picker's ratings; the plan's species, quality and size for the result card | Not designed |
| Pool Interaction & Entry | Hard (amendment A5) | `table_for` for the entry prompt's rating | Designed |
| Fishdex | Indirect | The species, quality and length of a catch, through the plan | Not designed |
| Angler XP & Level | Indirect | The species, quality and rating tier of a catch (the Fishing Duel looks up the XP numbers by the plan's ids and calls `award`; the roller computes no XP) | Designed (amendment X7) |

**Amendments to designed GDDs and the index (to apply once, before the Feature layer is reviewed):**

- **A5, Pool Interaction & Entry** (applied 2026-11-03): its entry prompt rated with the pool type's raw fish table (Core Rule 9, AC-34, Interactions and Dependencies rows, Open Question 4). It now rates with `table_for(pool type, pool size, hat)` of this GDD, so the prompt, the picker and the roll agree. This added a dependency of Pool Interaction on this system and an input: the worn hat's effects (0 until Hats exists).
- **A6, Systems index**: row 10 should drop **Hats** (the hat effects arrive as arguments, so the system does not wait for a Vertical Slice system, as with the Pool Spawner); row 8 (Pool Interaction & Entry) should add Catch Roller. The index's description of Difficulty Rating ("start meters") is out of date: Difficulty Rating takes lure effects and no meters.
- **A7, answers to open questions elsewhere** (pointers only, no change of values): Lures Open Question 3 (how `quality_bonus` spreads over the tiers, the lure and hat total limit, the 3 m floor and the bar cap) is answered by Core Rules 7, 9 and 10; Fish & Pool Data's pool-size `rarity_shift` and `size_roll_bonus` are defined by F1 and F3; Difficulty Rating Open Question 2 (the same weights for the prompt and the picker) is answered by Core Rule 5.
- **A8, the prototype amendment** (2026-11-29, from `prototypes/fishing-duel-concept/REPORT.md`; the sibling GDDs are amended in the same pass): Fish & Pool Data drops the species `bar_speed`, `meter_min` and `meter_max`, adds the species `tip_factor` and the rating tiers' `bar_speed` and `drift_speed`; Gear & Stat Engine's `marker_size` becomes the tip base size (id unchanged); the Fishing Duel replaces the marker with a power level and its tip. The registry constants named in the report (`meter_floor`, `start_meters`, and the new `LINE_MIN`, `LINE_MAX`) follow.

## Visual/Audio Requirements

This system draws and plays nothing: it is a calculation. It decides what the screens and the duel show, and those requirements belong to them:

- **The fish.** The plan's species, `length_cm` and quality are what the duel and the result card draw: a fish sprite per species (placeholder code-drawn shapes for the MVP), scaled or captioned by its length, and a quality shown with the stars of Fish & Pool Data (0 to 3). The roller supplies the numbers; the Lure Picker & Catch Result and the Fishing Duel specify the look.
- **The fish bar and the line.** The plan's `bar_size`, `bar_speed`, `drift_speed`, `tip_size` and `start_meters` are what the duel's HUD draws (the fish bar never rests still: it drifts at `drift_speed` between its fast moves); a quality above Normal should be readable in the bar's look (its width already changes with the quality's bar factor).
- **Audio.** None is specified here; a "better fish" cue for Fine and above belongs to a later audio pass.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production.

## Game Feel

- **Luck is decided, not teased.** The catch is fixed at the cast, so the rating in the picker, the fish in the duel and the card at the end always agree; the player is never handed a harder fish by a hidden re-roll mid-fight.
- **A lure is a visible bet.** The lure picker shows its effect on the rating, and the roller keeps its promise: a lure that cuts the line or widens the bar does so on the plan, every time.
- **Quality is a pleasant surprise, not an entitlement.** About one catch in five is better than Normal with no lure and about four in ten with glow bait (F2); a Perfect is a rare moment (1 to 3.4%), and a hat or lure raises it only a little.
- **A bigger pool is a better bet.** A large pool turns up the rarer fish more often and a longer one inside its species, so choosing which pool to enter has a visible, honest pay-off.
- **Every fish is a similar fight in length.** The line is 20 to 30 m for every fish, so a Minnow does not feel like a short chore next to a Pike; the prototype found that size-based line (6 to 55 m) made fish feel too different. What changes between fish is how fast the bar moves (its tier), how small the tip is against it and how hard it pulls back.
- **Difficulty is felt in the bar's speed.** A harder-rated fish moves faster (0.55 to 1.50 bar lengths per second) and its resting bar still drifts (0.05 to 0.14), so no fish is ever a standing target; the prototype's tester picked the drifting bar, the power bar with its tip and the tier speeds as why the duel became "much better". The speed follows the rating, so the same species is faster when it is rated harder.
- **A good tip is a gear and fish story.** The tip is the gear's tip base size times the fish's factor (a Pike's tip is 60% of a Minnow's), so a better reel visibly widens the contact and a slippery fish narrows it.
- **A fish can be harder than its pool looked.** The rating is advice; a Perfect fish can be a tier harder, which is why the "?" exists. The roller does not hide this.
- **Repeatable for testing.** Because a catch comes from a seed, a tester or a developer can replay the same fish.

These are checked in play on a phone; the odds are tuned in data (Open Questions 5); the tier speeds, drift and tip factors are prototype starting values from one tester (Open Questions 11).

## UI Requirements

None of its own: this system has no screen, widget or prompt. It supplies the data for the Lure Picker & Catch Result and the Fishing Duel HUD (the plan) and for the entry prompt and the picker (`table_for`). No UX flag is raised.

## Cross-References

| This document references | Source GDD | Element referenced | Nature |
|---|---|---|---|
| Species, quality tiers, pool types, pool-size table, rating tiers (`bar_speed`, `drift_speed`), species `tip_factor`, `BAR_SIZE_MIN`, `BAR_SIZE_MAX`, the bar formula | `design/gdd/fish-and-pool-data.md` | Species and quality tables, F4, the pool-size table, the rating-tier table | Data dependency; this GDD defines the meaning of `rarity_shift` and `size_roll_bonus` and owns `LINE_MIN` and `LINE_MAX` |
| The playtested duel (power level, tip, tier speeds, 20–30 m line) | `prototypes/fishing-duel-concept/REPORT.md` | If Proceeding: core tuning values | Evidence for amendment A8; prototype code is never imported |
| `rate_fish`, the lure-effect arguments, rules 5 and 9, the same-weights rule | `design/gdd/difficulty-rating.md` | Core Rules 2, 5, 9; AC-41, AC-45; Open Question 2 | Rule dependency; Open Question 2 answered by Core Rule 5 |
| `meter_reduction`, `bar_slow`, `pull_back_reduction`, `P`, `BAR_SLOW_CAP`, the 40% rule | `design/gdd/gear-stat-engine.md` | `compute` outputs, F-rules, Open Question 6 | Data contract (arguments) |
| The three lure effects and their caps, the 3 m floor, the quality roll | `design/gdd/lures.md` | Effects, caps, Open Question 3 | Data contract; Open Question 3 answered here |
| `consume_lure` on confirm, `add_fish` on a confirmed catch | `design/gdd/inventory-currency.md` | Core Rules 8 and 10 | Ownership handoff (not called by this system) |
| The pool handed to the fishing scene, the lure picker as the entry modal | `design/gdd/scene-flow-transitions.md` | Core Rules 4 and 5 | Ownership handoff |
| `mark_used` by the Duel; the entry prompt's table | `design/gdd/pool-spawner.md`, `design/gdd/pool-interaction-entry.md` | Core Rule 5; Core Rule 9 | Amendment A5 |
| `hat_boost` is the Spawner's input, not a roll input | `design/gdd/pool-spawner.md` | Interactions | Distinct from this GDD's hat effects |

## Acceptance Criteria

*Drafted by `qa-lead` against Core Rules, Formulas and Edge Cases; the gaps they found were fixed in the GDD before writing (Lean mode: the only specialist review of this section).*

**Conventions.** **[Unit]** is a headless gdUnit4 test of the pure functions with the tables injected, no scene; it is blocking. **[Unit, slow]** runs over 100,000 fixed seeds in the slow suite only (blocking there). **[Integration]** uses the real Fish & Pool Data file, the real `rate_fish` or the real Gear `compute`. **[Integration, provisional]** needs a system with no GDD yet and is reported as skipped, never passed vacuously.

**Fixtures and mocks.** **STARTER** is the Fish & Pool Data table of the Difficulty Rating GDD. Pools as ordered lists: `silver_shoal` [minnow 8, perch 2], `reed_pool` [perch 1], `deep_pool` [perch 3, pike 2], `moonlit_pool` [pike 4, perch 1]; pool sizes (`rarity_shift` / `size_roll_bonus`): small 0 / 0, medium 0.15 / 0.05, large 0.30 / 0.10. **FPD loader mock** injects tables and constants. **DRAWS(a, b, c)** is a scripted draw source returning `u_species` a, `u_quality` b, `u_size` c, with a call log. **RATE stub** replaces `rate_fish` with a call log and a configurable result; **RATE real** is the real Difficulty Rating. **SPY** watches `consume_lure`, `mark_used` and `add_fish`. Lure effects are (`meter_reduction`, `bar_size_bonus`, `quality_bonus`): NONE (0, 0, 0), WORM (0.05, 0.30, 0), SPINNER (0.30, 0.10, 0.05), GLOW (0.10, 0.15, 0.25). **LINE4** is a Line `meter_reduction` of 0.15. Hats are `{rarity_shift, quality_bonus}`; NOHAT is {0, 0}. **Tolerances:** ids, codes and tiers exactly; floats within 1e-9 of a reference computed in the test; values quoted to 4 decimals within 1e-4; lengths compared after `round1`. **Float-boundary rule:** no criterion puts a draw exactly on a running total computed from products such as 3 × 0.7; boundary picks use exactly representable weights.

**A. Purity, determinism and readiness (rules 1 to 3, 13)**
- **AC-01 [Unit]** Given Fish & Pool Data or Difficulty Rating not Ready, when `roll` and `table_for(deep_pool, large, NOHAT)` are called, then each returns `ok` false, code `not_ready` and no plan; after a successful load both return `ok` true; a failed `roll` calls no SPY method.
- **AC-02 [Unit]** Given the same request (deep_pool, large, GLOW, LINE4, NOHAT) and seed 12345 rolled twice with a different roll in between, then the two plans are equal in every field; over seeds 1 to 100 the plans are not all equal.
- **AC-03 [Unit]** Given DRAWS(0.45, 0.65, 0.40) and requests that differ only in lure (NONE vs GLOW), hat (NOHAT vs {0.10, 0.10}) and gear (starter vs tier-4), then the draw log is identical in all: exactly 3 draws in the order species, quality, size; the plans may differ because only the odds move.
- **AC-04 [Unit]** Given a seeded generator wrapped in a logging draw source, when the same seed is rolled with a lure, hat or gear change, then the three logged numbers equal those of the unchanged request.
- **AC-05 [Unit]** Given deep copies of the request, the tables and the constants taken before the call, when `roll` and `table_for` return (success or error), then every input equals its copy; `roll(A)`, `roll(B)`, `roll(A)` gives the same plan for A both times; the global random state is unchanged.
- **AC-06 [Unit]** Given SPY mocks and any successful `roll` or `table_for`, then `consume_lure`, `mark_used` and `add_fish` are called 0 times, no XP, price or outcome is computed, and no collaborator other than the loader and `rate_fish` is touched.
- **AC-07 [Unit]** Given the Gear, Lures and Hats tables not loaded at all, when a full request is rolled, then it succeeds (they are arguments, never reads).
- **AC-08 [Integration, provisional]** Given the Fishing Duel and Lure Picker, then the Duel calls `roll` once, on confirming the lure and before `consume_lure` and `mark_used`; backing out calls it 0 times; a failed roll leaves the lure count and the pool unchanged.

**B. Draw order and the pick (Core Rules 4, 6; F1 pick)**
- **AC-09 [Unit]** Given deep_pool large, GLOW, LINE4, NOHAT, P 1.303, `bar_slow` 0, `marker_size` 0.10, a RATE stub returning tier Hard, and DRAWS(0.45, 0.65, 0.40), then the plan is a pike, Fine, `length_cm` 65.7, `start_meters` 18.819 (`meter_base` 24.6 × 0.90 × 0.85: 24.6 × 0.90 = 22.14; 22.14 × 0.85 = 18.819), `bar_size` 0.1242 (0.12 × 0.9 × 1.15), `bar_speed` 1.10, `drift_speed` 0.10 and `tip_size` 0.06 (0.10 × 0.6): each decision used its own draw.
- **AC-10 [Unit]** Given the injected table [perch 2, pike 2] (small, r 0, total 4), then `pick` with u 0.0 gives perch, 0.25 perch, 0.5 pike (the running total 2.0 is not strictly above 2.0), 0.75 pike.
- **AC-11 [Unit]** Given `pick` with u = 1 − 2^−53 on [perch 3, pike 2], then it returns the last entry with a weight above 0 (pike) and never fails; as `u_quality` it gives Perfect, and as `u_size` a pike's `length_cm` is at most 90.0. The fallback is exercised through the `pick` seam with a table whose float total is below `u × total`.
- **AC-12 [Unit]** Given DRAWS(0.45, 0.30, 0.40) and requests that differ in lure (NONE vs GLOW) and in gear, then the species is the same (quality bonus never changes the species).
- **AC-13 [Unit]** Given reed_pool (one species) and DRAWS(0.0, 0.65, 0.40), then the plan is a perch, the draw log still has 3 entries, and the quality and size equal those of deep_pool small with the same draws.

**C. The adjusted fish table, F1 (Core Rule 5)**
- **AC-14 [Unit]** `table_for(deep_pool, size, NOHAT)` gives small perch 3, pike 2 (pike 40%); medium perch 2.55, pike 2.45 (49%); large perch 2.1, pike 2.9 (58%); each total 5 within 1e-9.
- **AC-15 [Unit]** Given a hat `rarity_shift` of 0.10, `table_for(deep_pool, large, hat)` gives r 0.40: perch 1.8, pike 3.2 (64%); `table_for(moonlit_pool, large, NOHAT)` gives perch 0.7, pike 4.3 (86%).
- **AC-16 [Unit]** Given a large pool with a hat of 0.20 and with a hat of 0.40, then both give r capped at 0.50: deep_pool perch 1.5, pike 3.5 (identical tables).
- **AC-17 [Unit]** Given silver_shoal (one tier) or reed_pool (one species), then `table_for` returns the file weights unchanged at every size and with a hat of 0.40.
- **AC-18 [Unit]** Given the injected [perch common 5, pike uncommon 3, X rare 2] and r 0.20, then perch 4.0, pike 3.4, X 2.6 (the top tier loses nothing and gains).
- **AC-19 [Unit]** Given [perch common 5, X rare 5] and r 0.30 (middle tier absent), then perch 3.5 and X 6.5.
- **AC-20 [Unit]** Given [perch common 5, pike uncommon 3, eel uncommon 1] and r 0.20, then perch 4.0, pike 3.75, eel 1.25 (the 1.0 moved up is spread 3 : 1).
- **AC-21 [Unit]** For each of the 4 STARTER pools, 3 sizes and hats {0, 0.10, 0.40}, the total of adjusted weights equals the total of file weights within 1e-9, every weight is above 0 and the file order is kept.
- **AC-22 [Unit]** Given deep_pool large with hat 0.10 (perch 1.8, pike 3.2), then `roll` with `u_species` 0.35 picks perch and 0.37 picks pike (with r 0.30, perch 2.1, 0.37 would give perch): the roll uses the table `table_for` returns.

**D. The quality chances, F2 (Core Rule 7)**
- **AC-23 [Unit]** The chance vectors for q 0 / 0.05 / 0.25 / 0.60 are 0.80 / 0.15 / 0.04 / 0.01; 0.76 / 0.1825 / 0.0455 / 0.012; 0.60 / 0.3125 / 0.0675 / 0.02; 0.32 / 0.54 / 0.106 / 0.034, each summing to 1 within 1e-9; a worm (quality bonus 0) gives the q 0 row.
- **AC-24 [Unit]** Given GLOW (running totals 0.60 / 0.9125 / 0.98 / 1.0), then `u_quality` 0.0 and 0.59 give Normal; 0.61 and 0.65 Fine; 0.95 Excellent; 0.99 Perfect.
- **AC-25 [Unit]** Given a lure of 0.50 with a hat of 0.20 (sum 0.70) and a lure of 0.50 with a hat of 0.10, then both use q 0.60 (the plan records `q` 0.60); `u_quality` 0.31 gives Normal, 0.33 Fine, 0.90 Excellent, 0.99 Perfect; the hat is never refused.
- **AC-26 [Unit]** Given a lure of 0.25 with a hat of 0.10 and a lure of 0.35 with no hat, then the chance vectors and the picks for `u_quality` 0.0 to 0.99 in steps of 0.01 are identical.
- **AC-27 [Unit]** Given an injected base chance of fine 0 (0.80 / 0 / 0.19 / 0.01) and q 0, then `u_quality` 0.81 returns Excellent and Fine is never returned.
- **AC-28 [Unit]** Given `u_quality` 0.0 and 0.995 with the same other draws on a pike table, then `length_cm`, `meter_base` and `start_meters` are identical (quality does not change the size).

**E. The size, F3 (Core Rule 8)**
- **AC-29 [Unit]** Given a pike in deep_pool large with `u_size` 0.40, NONE and no Line, then u 0.46, `length_cm` 65.7, `meter_base` and `start_meters` 24.6 (20 + 0.46 × 10).
- **AC-30 [Unit]** Given a pike, then `u_size` 0 in a small pool gives 45.0 cm and 20 m, in a large pool u 0.10, 49.5 cm and 21.0 m; `u_size` 0.5 in a small pool gives 67.5 cm and 25.0 m, in a medium pool u 0.525, 68.6 cm (68.625 rounded half up) and 25.25 m.
- **AC-31 [Unit]** Given `u_size` = 1 − 2^−53 in small, medium and large pools, then `length_cm` is at most 90.0, `meter_base` is below 30 and u is below 1; `u_size` 0.7 gives strictly more length and meters than 0.2.
- **AC-32 [Unit]** For 20 scripted `u_size` values on a pike, `(length_cm − 45) / 45` and `(meter_base − 20) / 10` agree within 0.0012 (one u for both; the tolerance is the rounding).
- **AC-65 [Unit]** Given `LINE_MIN` 20 and `LINE_MAX` 30 and the same `u_size` and pool, then a minnow, a perch and a pike have the identical `meter_base`: 20.0 at `u_size` 0 in a small pool, 25.0 at `u_size` 0.5 in a small pool, and 24.6 at `u_size` 0.40 in a large pool; no species field is read for the line (a loader mock without `meter_min` and `meter_max` still rolls).

**F. The start meters, F4 (Core Rule 9)**
- **AC-33 [Unit]** Given the pike of AC-29 (24.6 m), SPINNER (0.30) and LINE4 (0.15), then `start_meters` is 14.637 (24.6 × 0.70 = 17.22; 17.22 × 0.85; quoted 14.64).
- **AC-34 [Unit]** Given a fish at the smallest line (`u_size` 0 in a small pool, 20 m), a lure of 0.50 and a Line of 0.20, then `start_meters` is 8.0 (20 × 0.5 × 0.8), **not** 3.0: the default 3 m floor does not bind; the RATE stub's arguments contain no meter value and the rating fields are those the stub returned; with `METER_FLOOR` injected as 10 (a test seam) the start is 10.0.
- **AC-35 [Unit]** Given a fish at 20 m, a lure of 0.30 and a Line of 0.15, then `start_meters` is 11.9 (20 × 0.70 = 14; 14 × 0.85); with no lure and no Line it equals `meter_base`; for 20 scripted sizes and the strongest lure and Line it is never below 8.0 and never above `meter_base`.

**G. The fish bar and the tip, F5 (Core Rules 10, 11)** (AC-61 to AC-64 were added with the prototype amendment; ids are appended so earlier ids stay stable)
- **AC-36 [Unit]** A Normal minnow with WORM gives `bar_size` 0.39; a Fine perch with SPINNER 0.198; a Perfect pike with NONE 0.084 (above the 0.05 floor).
- **AC-37 [Unit]** Given a `bar_size_bonus` of 0.60 on a Normal minnow (0.48) and `BAR_SIZE_MAX` injected as 0.40, then `bar_size` is 0.40; with `BAR_SIZE_MIN` injected as 0.10 the Perfect pike with NONE (0.084) gives 0.10; with the designed data no species, quality and lure combination exceeds 0.48.
- **AC-38 [Unit]** Given a RATE stub returning Hard (tier `bar_speed` 1.10), then `bar_slow` 0 gives `bar_speed` 1.10; 0.2775 gives 0.79475 (1.10 × 0.7225); 0.80 (valid) is limited to `BAR_SLOW_CAP` 0.60 and gives 0.44; with `BAR_SLOW_CAP` injected as 0.50 the same call gives 0.55. With the stub returning Easy (0.55) and `bar_slow` 0.2775 the speed is 0.397375.
- **AC-61 [Unit]** Given a RATE stub returning each tier in turn and `bar_slow` 0, then `bar_speed` is 0.55 / 0.80 / 1.10 / 1.50 and `drift_speed` 0.05 / 0.07 / 0.10 / 0.14 (easy / medium / hard / super hard), identically for a minnow, a perch and a pike; the loader mock carries no species `bar_speed`.
- **AC-62 [Unit]** Given a RATE stub returning Super hard and `bar_slow` 0.2775, then `bar_speed` is 1.08375 (1.50 × 0.7225) and `drift_speed` is 0.14; with `bar_slow` 0.80 (limited to 0.60) `bar_speed` is 0.60 and `drift_speed` is still 0.14 (gear never slows the drift).
- **AC-63 [Unit]** Given `marker_size` 0.10, then `tip_size` is 0.10 for a minnow, 0.08 for a perch and 0.06 for a pike; given `marker_size` 0.30 it is 0.30, 0.24 and 0.18; the rating tier and the quality do not change it (checked with the stub returning Easy and Super hard, and Normal and Perfect).
- **AC-64 [Unit]** Given the same pike request twice with the RATE stub returning Easy the first time and Super hard the second, then `bar_speed` is 0.55 then 1.50 and `drift_speed` 0.05 then 0.14 (the speed follows the plan's rating, not the species), `rate_fish` was called exactly once per roll, and `length_cm`, `start_meters` and `bar_size` are equal in the two plans.

**H. The rating and the pull-back, F6 (Core Rules 11, 13)**
- **AC-39 [Unit]** Given a RATE stub and a Perfect pike with WORM and P 1.303, then `rate_fish` was called once with (pike, perfect, {`meter_reduction` 0.05, `bar_size_bonus` 0.30}, P 1.303), with no quality bonus and no Line cut among the arguments; the plan's tier, ratio and margin are what the stub returned.
- **AC-40 [Integration]** Given the real `rate_fish`, then for 3 species, 4 qualities, 4 lures and P in {1.0, 1.303, 1.710, 2.283} the plan's tier equals a direct `rate_fish` call's and its ratio and margin agree within 1e-12; for a Normal fish they also equal the picker's `rate_pool_for_lures` result for a one-species table.
- **AC-41 [Unit]** Given a Perfect pike with WORM at P 1.0 (ratio 2.273, Super hard, factor 2.5), then `pull_back_eff` is 4.0 with `pull_back_reduction` 0 and 1.96 with 0.51; the plan records both factors.
- **AC-42 [Unit]** Given a Normal minnow with NONE at P 1.0 (ratio 0.5, Easy) and a Normal perch with NONE at P 1.0 (ratio 1.0, Medium), then both give `pull_back_eff` 0, also with reduction 0.51.
- **AC-43 [Unit]** Given a Normal pike with NONE at P 1.710 (ratio 1.2865, Hard, factor 1.0), then `pull_back_eff` is 1.6 with reduction 0 and 0.784 with 0.51; with the Hard factor injected as 1.5 it is 2.4 with reduction 0 (the factor is read by tier id from the data).
- **AC-44 [Unit]** Given a RATE stub that returns `not_ready` after the draws, then `roll` returns `ok` false with that code and no partial plan, and SPY shows no call.
- **AC-45 [Unit]** Given deep_pool at P 1.710 (pool rated Medium) and DRAWS(0.99, 0.995, 0.40), then the plan is a Perfect pike rated Hard (ratio 1.5953), one tier above the pool; and moonlit_pool at P 1.0 (Super hard) still returns a plan: neither the rating nor the 40% rule refuses a roll.

**I. The plan record (Core Rule 12)**
- **AC-46 [Unit]** The plan of AC-09 holds the pool type and size ids, species and quality ids, `length_cm`, `start_meters`, `bar_size`, `bar_speed`, `drift_speed`, `tip_size`, `pull_back_eff` with its two factors, the rating (tier, ratio, margin), a copy of the player block (gear stats and P), the lure effects used, `q` and `r` after capping, and the seed; it holds no XP, price, Fishdex entry or outcome.
- **AC-47 [Unit]** Given the returned plan and the request changed by the caller after the call, then a second `roll` of the original request and seed returns a plan equal to the first and independent of it.
- **AC-48 [Unit]** Given the request's lure effects changed between `table_for` (as the picker used it) and `roll`, then the plan uses and records the effects given to `roll`.

**J. Request checks and error codes (Edge Cases)**
- **AC-49 [Unit]** Given a request with every fault at once (not Ready, seed 1.5, P 0, a lure missing, a hat negative, pool type "nope", size "huge"), then the code is `not_ready`; fixing one fault at a time gives in turn `invalid_seed`, `invalid_stats`, `invalid_lure`, `invalid_hat`, `unknown_pool_type`, `unknown_pool_size`; each failed call returns no plan and calls no SPY method.
- **AC-50 [Unit]** `invalid_seed` for 1.5, "7", null, a missing value and NaN; accepted: 0, −5, 2^40.
- **AC-51 [Unit]** `invalid_stats` for a missing key, P 0, P −1, P NaN, a reduction of 1.0, `bar_slow` 1.0 or −0.1, `rise_rate` 0, `reel_speed` NaN, `marker_size` −1; with `P` and `marker_size` both bad the named key is `P`; P 0.8 is accepted.
- **AC-52 [Unit]** `invalid_lure` for a missing effect, a NaN effect, `meter_reduction` 1.0, `quality_bonus` −0.1, `bar_size_bonus` −0.1; a `quality_bonus` of 0.70 and a `bar_size_bonus` of 0.80 (above the Lures caps) are accepted.
- **AC-53 [Unit]** `invalid_hat` for a missing effect, a NaN effect, `rarity_shift` −0.1, `quality_bonus` −0.1; NOHAT and a hat {0.40, 0.40} (above the roller caps) are accepted.
- **AC-54 [Unit]** `unknown_pool_type` for a type id not in the data and `unknown_pool_size` for "huge"; a used pool or one with no time left is not checked and gives a plan; `table_for` returns `not_ready`, `invalid_hat`, `unknown_pool_type` and `unknown_pool_size` in that order of precedence.
- **AC-55 [Unit]** Given a `METER_FLOOR` above `LINE_MIN` (injected as 21 with `LINE_MIN` 20), then the data load fails and names `METER_FLOOR`; a floor of 20 loads. Given `LINE_MIN` 30 with `LINE_MAX` 30, or `LINE_MIN` 31 with `LINE_MAX` 30, then the data load fails and names `LINE_MIN`; `LINE_MIN` 20 with `LINE_MAX` 30 loads.

**K. Statistical tests (fixed seeds 1 to 100000, the real seeded generator, tolerances of 4 standard errors)**
- **AC-56 [Unit, slow]** Given no lure and no hat on a single-species table, then the quality shares are normal 0.80 ± 0.0051, fine 0.15 ± 0.0045, excellent 0.04 ± 0.0025, perfect 0.01 ± 0.0013.
- **AC-57 [Unit, slow]** Given GLOW over the same seeds, then the shares are normal 0.60 ± 0.0062, fine 0.3125 ± 0.0059, excellent 0.0675 ± 0.0032, perfect 0.02 ± 0.0018.
- **AC-58 [Unit, slow]** Given deep_pool large, then the pike share is 0.58 ± 0.0063; moonlit_pool large 0.86 ± 0.0044; deep_pool medium 0.49 ± 0.0063.
- **AC-59 [Unit, slow]** Given a pike-only test pool with NONE and no Line, where u = (`start_meters` − 20) / 10, then the mean u is 0.50 ± 0.0037 (small), 0.525 ± 0.0035 (medium) and 0.55 ± 0.0033 (large); the minimum u is below 0.01 for small and at least 0.10 for large.
- **AC-60 [Unit, slow]** Given the same tests run twice with the same seeds, then every count is identical (the run is deterministic; the tolerances are statistical bounds only), and no test hard-codes a per-seed outcome (a different engine version may change the generator).

## Open Questions

| # | Question | Owner | Resolve by |
|---|---|---|---|
| 1 | ~~**Amendment A5.** Pool Interaction & Entry must rate its prompt with `table_for`~~ **Applied 2026-11-03** (its Core Rule 9, Interactions, Dependencies, Cross-References, AC-34 and AC-57 to 59, Open Question 4). The worn hat's effects stay provisional until Hats exists | Pool Interaction GDD | Done |
| 2 | **Amendment A6.** The systems index: drop Hats from row 10, add Catch Roller to row 8, and correct the Difficulty Rating description ("start meters") | Systems index | Same |
| 3 | **The hat fields** `rarity_shift` and `quality_bonus` (meaning, the Yellow Hat's 0, and the caps `RARITY_SHIFT_MAX` 0.50 and `QUALITY_BONUS_MAX` 0.60) are this GDD's proposal; Hats must adopt them or change them here | Hats GDD | When it is designed |
| 4 | **The seed**: who makes it (the Duel, Scene Flow), how it becomes three draws, the generator, and the injectable draw source and `pick` seams that tests need | ADR | Architecture phase |
| 5 | **Tune the odds in play.** A Perfect catch is 1 to 3.4% and most of a quality bonus goes to Fine (0.15 to 0.54); check on a phone whether quality feels rewarding or invisible, and whether pool size is a visible reason to choose a pool | game-designer, playtest | Prototype |
| 6 | **Pull-back at starter gear.** The prototype showed Hard and Super hard pull-back is too strong for starter gear (a Normal Pike is Super hard with a pull of 4.0 m/s against a 2.5 m/s reel; the tester found it "almost impossible"; the bot won 0% of Super hard and 24% of one Hard case). No pull-back number (species values, the 0 / 0 / 1 / 2.5 factors, `pull_back_reduction`) is changed here; they are to be tuned through gear, fish and lure. The pull also has a step at ratio 1.25 (0 to the full pull) | game-designer, balance pass (Fish & Pool Data, Gear, Lures) | Before content is locked |
| 7 | **The 40% catchability rule** is a design-time check only (Fish & Pool Data F3); mixed gear sets and lures can break it (Gear Open Question 6, Difficulty Rating); decide whether the roller or the balance pass guards it | Balance pass | Before content is locked |
| 8 | **The three-tier and rare cases** of F1 are tested only with injected tables: no species is rare yet (Fish & Pool Data Open Question 7) | Fish & Pool Data | When a rare species is added |
| 9 | **`table_for` per frame**: the entry prompt may call it every frame a pool is targeted; it is pure and small, but whether to cache it is an implementation decision | ADR | Architecture phase |
| 10 | **Who calls `roll`, and the order on confirm** (roll first, then `consume_lure` and `mark_used`) is a rule for the Fishing Duel and Lure Picker GDDs | Fishing Duel GDD | When it is designed |
| 11 | **Prototype numbers need a fresh tester.** Tier `bar_speed` (0.55 / 0.80 / 1.10 / 1.50), `drift_speed` (0.05 / 0.07 / 0.10 / 0.14), `tip_factor` (1.0 / 0.8 / 0.6) and the 20 to 30 m line come from one tester who saw every build; almost no Hard duels were logged, so Hard is untested; practice gain is not shown; touch was not tested. Retest on a phone with a first-impression player and tag each duel with a build id | game-designer, playtest | Before content is locked |
| 12 | **Tune `LINE_MIN` and `LINE_MAX` per fish?** The prototype used one 20 to 30 m range for every fish; whether a later species or a boss fish needs its own line is open, and would reintroduce a per-species field in Fish & Pool Data | game-designer | After the second playtest |
