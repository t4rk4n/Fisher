# Fish & Pool Data

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-29
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)
> **Revision 2026-11-29**: amended from the playtested prototype `prototypes/fishing-duel-concept/REPORT.md`. The species table drops `bar_speed`, `meter_min` and `meter_max` and gains `tip_factor`; the rating-tier table gains `bar_speed` and `drift_speed`; line length is the same for every fish and is owned by the Catch Roller (`LINE_MIN` 20 m, `LINE_MAX` 30 m, provisional inputs here). The registry (`design/registry/entities.yaml`) is updated in a later step.

## Summary

Fish & Pool Data is the read-only home of every fixed fish and pool fact in Fisher: the species table (bar size, tip factor, pull-back, challenge, XP, sell price), the pool-type table (fish tables, region, time-of-day and size weights, water type), and the shared quality, rating (with the fish bar's speed and drift speed), rarity and pool-size tiers. It decides nothing; the Pool Spawner, Catch Roller, Difficulty Rating, Fishdex and Shop read it and own the logic. It validates every table at boot (never serving bad data), uses the Island's region ids and the World Clock's phase ids as test-time contracts, and ships three starter species and four pool types with placeholder numbers.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None (region ids and phase ids are test-time contracts with Island World & Collision and World Clock)`

## Overview

Fish & Pool Data is the single place where every fixed fact about Fisher's fish and fishing pools is written down. It holds the species table (how big a fish's bar is, how large a share of the gear's tip it allows, how hard it pulls back, its challenge, XP and sell price), the pool-type table (which fish a pool holds, and how likely each type is to appear in each region, each phase of the day and each pool size), and the shared tier tables that the rest of the game reads: the four fish qualities and the four difficulty ratings with their thresholds, XP multipliers, pull-back factors and the speeds of the fish bar. (How far the line must be reeled in is not stored here: it is the same for every fish and the Catch Roller owns it.) It contains no logic that decides anything. The Pool Spawner reads it to choose what to spawn, the Catch Roller to choose what bites, the Difficulty Rating to compare a fish with the player, and the Fishdex and Shop to show names and prices. The player never sees this system, only its effects: a Minnow on a wide bar that lets the tip grow to its full size, a Pike on a sliver that shrinks the tip to 60%, a violet pool that shows up mostly at night in the north-west. It exists so that balancing the game means editing one set of tables, not hunting through six systems, and it holds three starter species and four pool types that later content extends by adding rows.

## Detailed Design

### Core Rules

**1. Data only.** This system holds tables and answers lookups. It decides nothing: no rolling, no rating, no weighting. Every formula that uses these values belongs to the system named in Interactions. The tables are loaded once at boot, validated (rule 9) and never changed while the game runs. No system writes to them and no table holds a per-player value (no gear, level or XP).

**2. Identifiers.** Every row has an `id`: lowercase letters, digits and underscores, starting with a letter. An id is unique within its table. Species ids and tier ids are **never renamed, reused or removed** once the game has shipped with them, because saves and the Fishdex store ids, never values or display names. Pool-type ids appear in no save (pools are not saved), so a pool type may be renamed or removed; the test that checks the ids named by Hats then fails for any hat that still points at it. A row's `name` is display text and may change freely. New content is added as new rows at the end of a table; the file order of a table is part of its contract and every lookup that lists rows returns them in that order.

**3. Five fixed vocabularies.** Other systems already name these values, so their ids are fixed. Adding or removing one is a design change to every system that names it, not a data edit.

| Vocabulary | Ids, in rank order | Named by |
|---|---|---|
| Pool size | `small`, `medium`, `large` | Island (`maxPoolSize`), Pool Spawner, Catch Roller |
| Rarity tier | `common`, `uncommon`, `rare` | Catch Roller, Hats, Fishdex |
| Quality tier | `normal`, `fine`, `excellent`, `perfect` | Catch Roller, Difficulty Rating, Shop, Fishdex |
| Rating tier | `easy`, `medium`, `hard`, `super_hard` | Difficulty Rating, Fishing Duel, HUD, Angler XP & Level |
| Water type | `sea`, `pond` | Island (anchor `waterType`), Pool Spawner |

Each vocabulary is a short table of `id` and `name` rows in the data. The rank of an id is its position in its table, counting from 0, so `normal`, `easy`, `common` and `small` are rank 0. Water type has a table too, but its order carries no meaning.

**4. Species table.** One row per fish species. A row has these fields:

| Field | Meaning |
|---|---|
| `id`, `name` | Identity and display name |
| `size_class` | `small`, `medium` or `large`: how big the fish is. (A different thing from a pool's size, which uses the same three words.) |
| `rarity` | One rarity tier. Luck, hats and pool size shift bite chances up the tiers (Catch Roller owns how much) |
| `bar_size` | The fish bar as a fraction of the power bar, for a Normal-quality fish before lure and cap |
| `tip_factor` | The share of the gear's tip base size that this fish allows, a number above 0 and at most 1 (1 means the full tip; 0.6 means 60% of it). The Fishing Duel applies it; the gear owns the tip base size |
| `pull_back` | Metres per second the fish drags the line out while the player is outside the bar, before the rating tier factor and gear |
| `challenge` | One number for how hard the species is for the Difficulty Rating (1.0 means "an even match for a new player") |
| `xp` | Base XP for a catch |
| `sell_price` | Base sell price, in coins |
| `length_min_cm`, `length_max_cm` | The length shown on the result card and in the Fishdex, picked by the same individual size roll |

**Bigger fish are harder in every way that the player feels.** Between any two species where one `size_class` is smaller than the other, the smaller one has a strictly larger `bar_size`, a strictly smaller `challenge` and a strictly larger `tip_factor` (a small fish has a wide bar and lets the tip grow large; a large fish has a thin bar and a small tip). Within one size class the rows are free. Speed is **not** part of this ordering: how fast the fish bar moves is set by the rating tier (rule 6), not by the species, and the line length is the same for every species. Validation enforces the ordering (rule 9).

**Starter species** (`bar_size`, `pull_back`, `challenge`, `xp`, `sell` and lengths are placeholders from PLAN.md §7.5; `tip_factor` comes from the playtested prototype table; all to be tuned in play):

| id | size_class | rarity | bar_size | tip_factor | pull_back | challenge | xp | sell | length (cm) |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| `minnow` | small | common | 0.30 | 1.0 | 0.6 | 0.5 | 10 | 5 | 8–15 |
| `perch` | medium | common | 0.20 | 0.8 | 1.0 | 1.0 | 30 | 20 | 18–35 |
| `pike` | large | uncommon | 0.12 | 0.6 | 1.6 | 2.2 | 80 | 80 | 45–90 |

**5. Pool-type table.** One row per kind of pool. A row has:

| Field | Meaning |
|---|---|
| `id`, `name` | Identity and display name |
| `colour` | The colour of the pool's ripples (the same colour is used for its marker) |
| `water_type` | `sea` or `pond`: a pool of this type may only use anchors with the same water type |
| `base_weight` | How common the type is overall, relative to other types |
| `region_default` | Optional multiplier for every region not listed in `region_weights`. When the field is absent it is 1 |
| `region_weights` | Multiplier per region id, overriding `region_default` for that region. **0 means never** |
| `time_weights` | Multiplier per phase id (`dawn`, `day`, `dusk`, `night`). A missing phase counts as 1. **0 means never** |
| `size_weights` | Relative chance of a small, medium or large pool. A missing size counts as 0 |
| `fish_table` | An ordered list of entries, each a species id and a weight above 0, that can bite from this pool. A species may appear once per table |

`colour` is a text value (a colour name or a `#rrggbb` code) that the presentation systems interpret; this system only requires it to be non-empty. "Non-empty" everywhere in this GDD means at least one character that is not white space. `region_weights`, `time_weights` and `size_weights` are each optional; an absent map counts as an empty map.

All weights are **relative**, not percentages: they never have to add up to anything, and a value of 2 simply doubles a chance. A weight of 0 is the only way to forbid something; any other value only raises or lowers a chance. A region's weight is `region_weights[region]` if listed, otherwise `region_default`; a phase's weight is `time_weights[phase]` if listed, otherwise 1; a size's weight is `size_weights[size]` if listed, otherwise 0. The region ids are the 12 of the Island GDD (rule 6) and the phase ids are `PHASE_IDS` of the World Clock GDD; a unit test checks every key against those lists (a test-time contract, not a build dependency).

**Starter pool types** (placeholders from PLAN.md §5.1):

| id | colour | water | base | region default / listed regions | time weights | size small / medium / large | fish table (weight) |
|---|---|---|---:|---|---|---|---|
| `silver_shoal` | silver | sea | 3 | 1 / none (anywhere) | day 2, dawn 1, dusk 1, night 0.5 | 6 / 3 / 1 | minnow 8, perch 2 |
| `reed_pool` | green | pond | 5 | 1 / none (the pond is its only home) | dawn 2, dusk 2, day 0.5, night 0.5 | 5 / 4 / 1 | perch 1 |
| `deep_pool` | blue | sea | 2 | 0.5 / N 2, NE 2, E 2 | none (any time) | 3 / 4 / 3 | perch 3, pike 2 |
| `moonlit_pool` | violet | sea | 1 | 0.1 / NW 4 | night 5, dawn 0.5, dusk 0.5, day 0.1 | 2 / 4 / 4 | pike 4, perch 1 |

The starter display names are the id with a capital and spaces: Minnow, Perch, Pike; Silver shoal, Reed pool, Deep pool, Moonlit pool; and the tier names in the tables of rule 6.

The pond is a separate water type, so a pond pool cannot appear on the west or forest coast as PLAN.md first described; `reed_pool` lives only on pond anchors. Per-fish time-of-day multipliers (PLAN.md §7.6) are not part of the MVP: time of day acts only through the pool type's `time_weights`.

**6. Shared tier tables.** These are read by several systems, and this system is the one place their numbers live. The Catch Roller and Difficulty Rating own the *formulas* that use them.

*Quality tiers* (rank order is Normal to Perfect; the roll chances belong to the Catch Roller):

| id | name | stars | `bar_factor` | `xp_mult` | `sell_mult` | `challenge_mult` |
|---|---|---:|---:|---:|---:|---:|
| `normal` | Normal | 0 | 1.0 | 1.0 | 1.0 | 1.00 |
| `fine` | Fine | 1 | 0.9 | 1.25 | 1.25 | 1.08 |
| `excellent` | Excellent | 2 | 0.8 | 1.5 | 1.5 | 1.16 |
| `perfect` | Perfect | 3 | 0.7 | 2.0 | 2.0 | 1.24 |

*Rating tiers* (a fish's rating is the tier whose `min_ratio` is the highest one not above the ratio of the fish's challenge to the player's power; a ratio exactly equal to a `min_ratio` belongs to that tier; the Difficulty Rating system owns the ratio and the lookup):

| id | name | `min_ratio` | `xp_mult` | `pull_back_factor` | `bar_speed` | `drift_speed` | badge colour |
|---|---|---:|---:|---:|---:|---:|---|
| `easy` | Easy | 0 | 1.0 | 0 | 0.55 | 0.05 | green |
| `medium` | Medium | 0.75 | 1.1 | 0 | 0.80 | 0.07 | yellow |
| `hard` | Hard | 1.25 | 1.3 | 1.0 | 1.10 | 0.10 | orange |
| `super_hard` | Super hard | 1.75 | 1.6 | 2.5 | 1.50 | 0.14 | red |

A `pull_back_factor` of 0 is the "meters stop" rule of Easy and Medium: the fish cannot drag the line out. The badge always shows the tier's `name` as a word as well as the colour.

`bar_speed` is the **fast-move speed** of the fish bar, in bar lengths per second, before Pole and Line slow it; `drift_speed` is the **slow drift** of the fish bar, in bar lengths per second, while it rests (the bar is never still, so `drift_speed` is always above 0 and below `bar_speed`). Both belong to the *rating tier*, not to the species: the same Perch moves faster when it rates Hard than when it rates Medium, and a small fish is no longer faster than a large one. The Duel receives both numbers in the catch plan. The prototype's starter values (`TIER_SPEED`, `DRIFT_SPEED` in `prototypes/fishing-duel-concept/duel.gd`) are placeholders to be tuned in play.

*Pull-back note.* In the prototype the Hard and Super hard pull-back (species `pull_back` times `pull_back_factor`) was too strong for starter gear. The `pull_back` and `pull_back_factor` numbers are deliberately unchanged here; the strength is to be tuned by gear, fish and lure (Open Question 15).

*Pool sizes* (the footprint radius of each size is owned by Island, `pool_radius_small`, `pool_radius_medium` and `pool_radius_large`, and is not repeated here). The two values are what the Catch Roller applies for a pool of that size; their meaning is defined in its formulas:

| id | `rarity_shift` | `size_roll_bonus` |
|---|---:|---:|
| `small` | 0 | 0 |
| `medium` | 0.15 | 0.05 |
| `large` | 0.30 | 0.10 |

*Rarity tiers* have only an `id` and a `name` (Common, Uncommon, Rare) and a rank; how far luck moves weight between them is the Catch Roller's.

**7. Lookups.** The system exposes read-only lookups and nothing else: a species by id; a pool type by id; the fish table of a pool type (species id and weight, in file order); each tier table as an ordered list; the rank of a quality, rating, rarity or pool-size id; every table's rows in file order; and three resolving lookups, `region_weight(pool_type, region)`, `time_weight(pool_type, phase)` and `size_weight(pool_type, size)`, which return the listed value or else the default of rule 5 (the type's `region_default`, 1, and 0), so that no caller repeats the default rules. A row lookup returns the row with `region_default` filled in (1 when absent) and the three weight maps exactly as authored, with no keys invented. A lookup with an id that does not exist is an **error result** (`unknown_id`, naming the table and the id), never a default row. Lookups return copies or read-only views, so a caller cannot change a table.

**8. What this system does not do.** It does not pick a pool type or a fish, does not compute a rating, a bar size or a price, does not know the player, the clock or the map (it only names their ids), and does not own the hat boosts or lure effects (Hats and Lures own those and refer to species and pool-type ids; a test checks that every id they name exists here).

**9. Validation.** After the tables are read, one ordered validation runs and **collects every failure** (it does not stop at the first), so a content author fixes all of them in one pass. Each failure is reported as a code, the table, the row id and the field. Checks:

- **V0** Every table exists and is a list of rows (a missing table or a row that is not a record fails with the table named; the later checks skip what V0 failed).
- **V1** The five vocabularies contain exactly the ids in rule 3, in that order.
- **V2** Every id matches the id pattern and is unique within its table; every row has a non-empty `name`.
- **V3** Species numbers: `0 < bar_size ≤ BAR_SIZE_MAX`; `0 < tip_factor ≤ 1`; `pull_back ≥ 0`; `challenge > 0`; `xp` and `sell_price` whole numbers ≥ 0 (a value with no fractional part counts as whole); `0 < length_min_cm < length_max_cm`; every value finite and a number, not text. The same check requires `0 < BAR_SIZE_MIN < BAR_SIZE_MAX ≤ 1` and each within its range (Formulas).
- **V4** Every species `size_class` is a pool-size id and every `rarity` a rarity id.
- **V5** The bigger-fish rule of rule 4 holds across size classes (bar size, challenge, tip factor; speed is not part of it). One failure is reported per offending pair of species, naming both and listing the violated fields; a pair is skipped when either species already failed V3 or V4.
- **V6** Every pool type has a non-empty `colour`, a valid `water_type`, a finite `base_weight ≥ 0`, and a non-empty `fish_table` whose entries name existing species, have a finite weight above 0, and name no species twice.
- **V7** Every `region_default` (when present), `region_weights`, `time_weights` and `size_weights` value is finite and ≥ 0, and every `size_weights` key is a pool-size id. Region and phase keys are checked against the Island and World Clock id lists by a test, not here.
- **V8** Every pool type can ever be chosen: `base_weight > 0` and at least one size weight above 0.
- **V9** Quality tiers: the first has `bar_factor`, `xp_mult`, `sell_mult` and `challenge_mult` all 1.0 and `stars` 0; `stars` rises by exactly 1 per tier; `bar_factor` strictly decreases and stays above 0; the other three strictly increase.
- **V10** Rating tiers: the first has `min_ratio` 0 and `xp_mult` 1.0; `min_ratio` strictly increases; `xp_mult` and `pull_back_factor` never decrease; `pull_back_factor` ≥ 0 and the first two are 0; every tier has a finite `bar_speed` and `drift_speed`, both strictly increasing from tier to tier, and `0 < drift_speed < bar_speed` in every tier. A failure of the ordering is reported on the row that does not exceed the row before it; a failed positivity or "drift below bar" check is reported on that row (field `bar_speed` for `bar_speed ≤ 0`, field `drift_speed` for `drift_speed ≤ 0` or `drift_speed ≥ bar_speed`).
- **V11** Pool sizes: `small` has `rarity_shift` 0 and `size_roll_bonus` 0; both columns are within 0–1 and never decrease from small to large.
- **V12 (warning)** A species that appears in no fish table is reported as a warning in the load result (it can never be caught); a warning does not make the data Invalid.

**Result and codes.** `load` returns whether it succeeded, the state, a list of failures and a list of warnings. A failure or warning is a record of a stable `code`, the `table`, the `row_id` (empty for a whole-table problem), the `field` and a `detail` text; a duplicate id also reports each row's position in the file. Codes: failures `v0_structure`, `v1_vocabulary`, `v2_identity`, `v3_species_number`, `v4_species_ref`, `v5_bigger_fish`, `v6_pool_type`, `v7_weight`, `v8_unspawnable`, `v9_quality_tier`, `v10_rating_tier`, `v11_pool_size` and `f4_bar_floor`; warnings `v12_unused_species`, `f2_reel_time`, `f3_outside_allowance`, `f5_near_boundary` and `f6_reward_ladder`. A load with any failure returns `invalid_data`; the call errors are `not_ready`, `unknown_id` and `already_loaded`. The checks V0 to V12 and the Formulas checks run on every load.

### States and Transitions

| State | Meaning | Entered by | Left by |
|---|---|---|---|
| Unloaded | The tables have not been read | Game start | `load` |
| Ready | Every check passed (warnings allowed); lookups answer | `load` with no failure | Never (the tables are fixed for the session) |
| Invalid | One or more checks failed | `load` with a failure | A new `load` request (Retry from the boot error screen) that re-reads the files; it ends in Ready or Invalid again |

Lookups are answered only in Ready; in Unloaded or Invalid every lookup is an error result (`not_ready`), never an empty or default answer. No built-in fallback tables exist: an Invalid result carries the full list of failures and the game does not start with bad data.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Pool Spawner | Reads | Pool types (`base_weight`, `region_weights`, `time_weights`, `size_weights`, `water_type`, `colour`) and the pool-size ids | This system defines the data; the spawner owns the weighted pick |
| Catch Roller | Reads | Fish tables, species rows (including `tip_factor`), `rarity`, quality tiers, rating tiers (`bar_speed`, `drift_speed`, `pull_back_factor`), pool-size `rarity_shift` and `size_roll_bonus` | This system defines the data; the roller owns the odds, the line length (`LINE_MIN` 20 m, `LINE_MAX` 30 m, `meter_base = LINE_MIN + u × (LINE_MAX − LINE_MIN)`) and the plan |
| Difficulty Rating | Reads | Species `challenge`, quality `challenge_mult`, the rating tiers (`min_ratio`, `name`, badge colour), fish tables (for a pool's rating) | This system defines the data; the rating system owns the ratio and the lookup |
| Fishing Duel | Indirect (through the catch plan) | Species `pull_back` and `tip_factor`, rating `pull_back_factor`, `bar_speed` and `drift_speed`, and the plan's bar size and line length. The plan carries these numbers, so the duel reads its speeds from the plan and does not read this system | Catch Roller owns the plan; Duel owns the simulation |
| Angler XP & Level | Indirect (arguments) | Species `xp`, quality `xp_mult` and rating `xp_mult`, passed in by the caller as plain numbers; the XP system stays a pure Foundation system with no dependency | Angler XP & Level owns the reward formula (its F1, designed 2026-11-17: `max(1, floor((species_xp × quality_mult) × rating_mult + 0.5 + XP_ROUND_EPS))`, rounded once on the final product, half up) |
| Shop | Reads | Species `sell_price`, quality `sell_mult` | Shop owns the sale |
| Fishdex | Reads | Species names, `size_class`, `rarity`, lengths; quality names and stars | Fishdex owns what is recorded |
| HUD, Lure Picker & Catch Result | Reads | Rating names and badge colours, quality names and stars, species names and lengths | The screens own layout |
| Hats, Lures | Referenced by | Their effects name species ids and pool-type ids; a test checks each exists | Hats and Lures own the effects |
| Save & Load | Stores ids | Species ids and quality ids only (for example Fishdex entries and caught fish), never values and never pool types | Save owns the file format |
| Scene Flow & Transitions | Provisional | An Invalid result must end boot in the BootError screen with the list of failures | Scene Flow's boot rule must be extended to include these tables (see Open Questions) |
| Island World & Collision, World Clock | Test-time contract | Region ids and `PHASE_IDS` are the allowed keys of the weights | Those two systems own the ids |

> **→ becomes an ADR**: how the tables are stored and loaded (Godot resources versus text files, and how they are made read-only) is a technical decision for `/architecture-decision`, not for this GDD.

## Formulas

This system decides nothing at runtime, so its formulas are **validation predicates and design-time checks** that keep the tables consistent. The formulas that *use* the tables (the weighted pick, the rating ratio, the catch plan, prices) belong to the Pool Spawner, Catch Roller, Difficulty Rating, Shop and Angler XP & Level. Five inputs are owned by other systems and are marked provisional: the duel timer `T`, the starter reel speed `V_REEL_START`, the starter power `P_START`, and the line length bounds `LINE_MIN` and `LINE_MAX` (owned by the Catch Roller, the same for every fish). The checks take them as arguments, so tests inject them, and the load supplies the defaults (30, 2.5, 1.0, 20 and 30) until the owning systems publish theirs; the starter check also assumes no gear reductions. The checks assume `0 < LINE_MIN < LINE_MAX`, which the Catch Roller guarantees.

**Provisional inputs (owned elsewhere, taken as arguments)**

| Input | Load default | Range | Owner | Meaning |
|---|---:|---|---|---|
| `T` | 30 | 20–45 | Fishing Duel | Duel timer, seconds |
| `V_REEL_START` | 2.5 | 1.5–4.0 | Gear & Stat Engine | Starter reel speed, metres per second |
| `P_START` | 1.0 | 0.8–1.5 | Difficulty Rating | Power of a new player with starter gear |
| `LINE_MIN` | 20 | 10–30 | Catch Roller | Shortest start line length, metres, same for every fish |
| `LINE_MAX` | 30 | 20–50 | Catch Roller | Longest start line length, metres, same for every fish |

**Status of the checks.** F1 is the same check as V5 and F4's floor is a failure (`f4_bar_floor`), because both use only values in this system's own data. F2, F3, F5 and F6 are **warnings** (`f2_reel_time`, `f3_outside_allowance`, `f5_near_boundary`, `f6_reward_ladder`), because they depend on the provisional inputs of other systems and must not stop the game from starting.

**Constants owned here**

| Constant | Value | Range | Source | Meaning |
|---|---:|---|---|---|
| `BAR_SIZE_MAX` | 0.6 | 0.4–0.8 | data file | The largest fish bar the player ever sees, as a fraction of the power bar. The Catch Roller applies it as a cap and V3 requires every species `bar_size` to be at or below it |
| `BAR_SIZE_MIN` | 0.05 | 0.03–0.10 | data file | The smallest bar a valid table can produce (F4). The Duel owner must confirm it against the tip size |

### F1. Bigger-fish ordering (check V5)

For every pair of species (a, b) where `rank(size_class_a) < rank(size_class_b)`:

`ordered(a, b) = bar_size_a > bar_size_b  AND  challenge_a < challenge_b  AND  tip_factor_a > tip_factor_b`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `size_class` | enum | small, medium, large | data file | Ranked by rule 3 |
| `bar_size` | float | 0 < x ≤ `BAR_SIZE_MAX` | data file | Fish bar, fraction of the power bar |
| `challenge` | float | > 0 | data file | Difficulty number |
| `tip_factor` | float | 0 < x ≤ 1 | data file | Share of the gear's tip base size that the fish allows |

**Output Range:** true or false per pair; any false is a V5 failure naming both species and the violated fields. Equal values violate it (all three comparisons are strict).
**Example:** minnow against perch: 0.30 > 0.20, 0.5 < 1.0 and 1.0 > 0.8, so true. Perch against pike: 0.20 > 0.12, 1.0 < 2.2 and 0.8 > 0.6, so true. Minnow against pike: 0.30 > 0.12, 0.5 < 2.2 and 1.0 > 0.6, so true.

### F2. Reel time at starter gear

`reel_time_min = LINE_MIN / V_REEL_START`  ·  `reel_time_max = LINE_MAX / V_REEL_START`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `LINE_MIN`, `LINE_MAX` | float | 0 < min < max (defaults 20 and 30) | Catch Roller (provisional) | The line length range in metres, the same for every species |
| `V_REEL_START` | float | 2.5 (provisional) | Gear & Stat Engine | Starter reel speed, in metres per second |
| `reel_time` | float | > 0 | calculated | Seconds spent inside the bar, with no pull-back |

**Output Range:** `reel_time` is unbounded above (it grows as `V_REEL_START` falls) and is not clamped; at the load defaults it is 8 s at the minimum (`LINE_MIN` 20) and 12 s at the maximum (`LINE_MAX` 30), the same for every species. The check requires `reel_time_max < T` for any species that can be Easy or Medium at starter gear (an equal value warns); with `T` 30 that holds whenever `V_REEL_START > LINE_MAX / T = 1.0`.
**Example:** `20 / 2.5 = 8 s` and `30 / 2.5 = 12 s` for minnow, perch and pike alike; 12 < 30, so no warning.

### F3. Required time inside the bar

`f_req = (M / T + pb_eff) / (V + pb_eff)`  with  `pb_eff = pull_back × pull_back_factor × (1 − reductions)`

For Easy and Medium, `pb_eff = 0`, so the time the player may spend *outside* the bar is `outside_allowance = 1 − M / (V × T)`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `M` | float | `LINE_MIN` to `LINE_MAX` (20 to 30) | Catch Roller (`meter_base`) | Start meters of the fish; the same range for every species. With lure and line reductions the start is lower, so the check uses the unreduced largest `M = LINE_MAX` |
| `T` | float | 30 (provisional) | Fishing Duel | Timer, in seconds |
| `V` | float | > 0 | Gear & Stat Engine | Reel speed, in metres per second |
| `pull_back` | float | ≥ 0 | data file | Species pull-back, metres per second |
| `pull_back_factor` | float | 0–2.5 | data file | The rating tier's factor |
| `reductions` | float | 0–1 | Gear & Stat Engine | The reel's and line's combined pull-back reduction |
| `f_req` | float | 0 to ∞ | calculated | Fraction of `T` the fish bar must be matched |

**Output Range:** above 1 means the fish cannot be won. It is an upper bound, because meters are capped at their start value so the first seconds outside the bar are free. **Rule (balance check):** any species and quality whose starter-gear rating (F5) is Easy or Medium must have `outside_allowance ≥ 0.40` at `M = LINE_MAX`, so these are winnable while you miss the bar up to 40% of the time (PLAN.md §6.3). The allowance at `LINE_MAX` is the smallest over `M`, so the check passes for the whole line range when it passes there. The range of `outside_allowance` over `M` in 20 to 30 at starter gear is 0.7333 (`M` = 20) to 0.60 (`M` = 30); it falls below 0 only when `M > V × T`, where the fight cannot be won by reeling alone (unbounded below as `M` grows; not clamped).
**Example:** perch at M = 30: `1 − 30 / (2.5 × 30) = 1 − 30 / 75 = 0.60`, passes. Perch (or minnow) at M = 20: `1 − 20 / 75 = 0.7333`. Because the line is the same for every species, a Pike at M = 30 also has `outside_allowance` 0.60 at starter gear, so a Pike may now be Medium at starter gear (an effect of the equal line lengths); the check holds for any `V ≥ 30 / (0.6 × 30) = 1.667`. Pike Super hard at M = 25 (middle of the range) and starter reel: `pb_eff = 1.6 × 2.5 = 4.0`, `f_req = (25/30 + 4.0) / (2.5 + 4.0) = (0.8333 + 4.0) / 6.5 = 0.744`; at M = 30: `(1 + 4.0) / 6.5 = 0.769`; at M = 20: `(0.6667 + 4.0) / 6.5 = 0.718`. That is about 72% to 77% of the timer on a 0.12 bar, practically unwinnable at starter gear, which is intended.

### F4. Bar bounds

`bar_eff = min(BAR_SIZE_MAX, bar_size × bar_factor × (1 + lure_bonus))`  ·  check: `min(bar_size) × min(bar_factor) ≥ BAR_SIZE_MIN`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `bar_size` | float | 0 < x ≤ `BAR_SIZE_MAX` | data file | Species bar at Normal quality |
| `bar_factor` | float | 0.7–1.0 | data file | The quality tier's shrink |
| `lure_bonus` | float | ≥ 0 | Lures | Bar enlargement (not owned here) |
| `bar_eff` | float | `BAR_SIZE_MIN` to `BAR_SIZE_MAX` | calculated | The bar the player sees (the Catch Roller applies this) |

**Output Range:** at most 0.6; the smallest in the starter data is 0.084 (a Perfect Pike). A Normal Minnow reaches the cap at a lure bonus of 100%.
**Example:** a Perfect Perch with a 10% lure bonus: `0.20 × 0.7 × 1.1 = 0.154`.

### F5. Starter-intent rating check

`R = challenge × challenge_mult / P_START`; the tier is the one with the highest `min_ratio` not above `R`. The check reports `margin = min over rating tiers of |R − min_ratio|` and **warns** when it is below 0.02.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `challenge` | float | > 0 | data file | Species challenge |
| `challenge_mult` | float | 1.0–1.24 | data file | The quality tier's nudge |
| `P_START` | float | 1.0 (provisional) | Difficulty Rating | Power of a new player with starter gear |
| `min_ratio` | float | 0–1.75 | data file | Rating tier boundaries |

**Output Range:** 0.5 to 2.73 in the starter data. **Intent:** at P = 1.0 a Normal minnow is Easy, a Normal perch Medium and a Normal pike Super hard, and quality never moves a species out of its tier.
**Example:** a Perfect Perch is `1.0 × 1.24 = 1.24`, Medium, margin 0.01, so the warning fires. It is accepted as long as the Difficulty Rating system guarantees `P ≥ 1.0`; a Perfect Perch becomes Hard below `P = 0.992`. Pike: 2.2, 2.376, 2.552 and 2.728 at the four qualities, all Super hard; a Normal Pike becomes Hard only at `P ≥ 1.257`.

### F6. Reward ladder (warning)

For each pair of species of adjacent size class (small to medium, medium to large):

`sell_price_big ≥ max(sell_mult) × sell_price_small`  and  `xp_big ≥ max(xp_mult) × xp_small`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `sell_price`, `xp` | int | ≥ 0 | data file | Base rewards |
| `sell_mult`, `xp_mult` | float | 1.0–2.0 | data file | Quality multipliers |

**Output Range:** true or false; a false is a warning (a Perfect smaller fish would out-earn a Normal bigger one), not a failure.
**Example:** sell 20 ≥ 2.0 × 5 and 80 ≥ 2.0 × 20; XP 30 ≥ 2.0 × 10 and 80 ≥ 2.0 × 30, so all true.

> Quality multipliers give fractions (a Fine Minnow sells for 6.25). Rounding of XP is owned by Angler XP & Level (round half up, once, on the final product, minimum 1: a Fine Easy Minnow is 12.5 and pays 13), and of prices by the Shop (not designed); this system stores whole base values only (V3).

## Edge Cases

**Data and loading**
- **If a file has several problems**: validation reports every failure in one result (code, table, row id, field) and the state is Invalid; it never stops at the first.
- **If the state is Unloaded or Invalid and anything is looked up**: the lookup returns the error `not_ready`. No empty list, no default row, no built-in fallback table is ever returned.
- **If `load` is requested again after Invalid** (Retry on the boot error screen): the files are read again and the earlier failures are discarded; the result is Ready or Invalid with a fresh list. There is no reload while the game is running.
- **If `load` is requested while Ready**: it is refused with `already_loaded` and the tables are unchanged.
- **If two rows in one table share an id, or an id breaks the pattern**: V2 fails and names both rows; neither is used.
- **If a number is missing, not a number, infinite or out of its range**: the owning check (V3, V6, V7, V9–V11) fails and names the field. Nothing is rounded or clamped to make it pass.
- **If a file lists the same table rows in a different order on a later load**: the order is whatever the file says; lookups that list rows always follow it, so a test that compares two loads of one file sees identical lists.
- **If a caller changes a returned row or list**: the tables are unaffected, because lookups hand out copies or read-only views.

**Lookups and ids**
- **If an id is looked up that does not exist** (an old save, a misspelt hat boost, a corrupted file): the error `unknown_id` names the table and the id. This system never substitutes another row; the caller decides what to show or skip.
- **If a species id is kept in a save and the species is later removed from the data**: this is a breach of rule 2. The lookup returns `unknown_id` and Save & Load decides how to repair the save.
- **If a weight key is not a real region or phase id** (a typo, a wrong-case key): the runtime does not notice, because the weight is then simply never matched and the default applies. The unit test that checks every key against the Island region list and `PHASE_IDS` is the only guard (the agreed test-time contract), so this test must run in every build check.

**Weights and spawning**
- **If a pool type has a weight of 0 for every phase, or for every region it could use** (and `region_default` is 0): V8 cannot see it, because it does not know the id lists. A test over the real region and phase lists fails it as an unspawnable type.
- **If a pool type's `water_type` has no anchor with a non-zero region weight**: the same test fails it (for example a `pond` type whose `region_default` and `Pond` weight are both 0).
- **If an anchor's `maxPoolSize` is smaller than the size the spawner rolls**: the Pool Spawner shrinks the pool to fit (Island F5). The size weights here describe the wish; the spawn mix actually seen is the spawner's result, and may have fewer large pools than the weights suggest.
- **If a pool size has weight 0 in every pool type**: that size can never spawn, and a test over all types fails it, because the Island map guarantees anchors for every size.
- **If a species is in no fish table**: the load result carries warning V12; the species is valid but can never be caught or enter the Fishdex.
- **If a pool type's fish table holds only species of one size class**: allowed. Pool size and fish size are independent, and this is how `reed_pool` holds only perch.

**Tiers and ratings**
- **If a ratio equals a `min_ratio` exactly**: it belongs to that tier (the lower bound is inclusive), so a ratio of exactly 0.75 is Medium.
- **If the ratio is 0 or below the first `min_ratio`**: the first tier is `easy` with `min_ratio` 0 (V10), so every non-negative ratio has a tier.
- **If a species' starter rating sits within 0.02 of a tier boundary**: the F5 check warns. The starter table has one such case (a Perfect Perch at 1.24 against the Hard line at 1.25), accepted because starter power never falls below 1.0.
- **If a rating tier's `drift_speed` reaches or passes its `bar_speed`, or either speed fails to rise from one tier to the next**: V10 fails naming the row and field (AC-30a). Nothing is reordered or clamped. A `drift_speed` of 0 also fails, because a resting fish bar is never still.
- **If a species' `tip_factor` is exactly 1**: valid (the full tip); 0 and anything above 1 fail V3. A fish that allowed no tip at all is not representable.
- **If the line length range is changed by the Catch Roller** (for example `LINE_MAX` 30 to 40): no table here changes; F2 and F3 are re-run with the new arguments and warn only if a limit is crossed (at `LINE_MAX` 40 the reel time is `40 / 2.5` = 16 s, below `T`, and the allowance is `1 − 40/75` = 0.4667, so both still pass; at `LINE_MAX` 50 F3 warns, AC-39).
- **If the quality or rating tier table has the wrong number of rows or ids**: V1 fails the whole table. Adding a fifth quality is a design change, not a data edit.
- **If a quality multiplier gives a fraction** (a Fine Minnow sells for 6.25): this system stores only base whole numbers; Angler XP & Level rounds the XP (half up, once, on the final product) and the Shop will round the price.

**Cross-system**
- **If Hats or Lures name an id that does not exist here**: a test over their tables fails; at runtime the lookup returns `unknown_id` and the caller treats the effect as absent.
- **If the World Clock's boundary hours change**: nothing here changes, because only the four phase ids matter. A weight key is never an hour.
- **If the Island gets a new region id**: it is a missing key in every pool type and takes `region_default`, so existing types keep working; the test that lists regions must be updated to include it.

## Dependencies

**Upstream (this system needs):** none. It is a Foundation system with no build dependency. Its keys use two id lists owned by other Foundation systems, checked by tests only:

| System | Nature | What is used | Status |
|---|---|---|---|
| Island World & Collision | Test-time contract (not a build dependency) | The 12 region identifiers as the allowed keys of `region_weights`; the pool-size ids `small`, `medium` and `large` as the values of an anchor's `maxPoolSize` | Designed (matches Island rule 6 and its Dependencies table) |
| World Clock | Test-time contract (not a build dependency) | `PHASE_IDS` as the allowed keys of `time_weights` | Designed (matches the World Clock GDD, AC-44) |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Pool Spawner | Hard | Pool types and pool-size ids | Not designed |
| Catch Roller | Hard | Fish tables, species rows (including `tip_factor`), rarity, quality and rating tiers (`bar_speed`, `drift_speed`), pool-size values. The Catch Roller in turn owns `LINE_MIN` and `LINE_MAX`, which this system's F2 and F3 take as provisional arguments | Not designed (being amended 2026-11-29 for the prototype changes) |
| Difficulty Rating | Hard | Species `challenge`, quality `challenge_mult`, rating tiers, fish tables | Not designed |
| Fishdex | Hard | Species display data, quality tiers | Not designed |
| Shop | Hard | Species `sell_price`, quality `sell_mult` | Not designed |
| Lure Picker & Catch Result | Hard (to add to the systems index) | Names, lengths, quality stars, rating names and badge colours | Not designed |
| Hats, Lures | Test-time contract (referenced by) | They name species and pool-type ids; a test checks each exists | Not designed |
| Fishing Duel, Angler XP & Level | None (through the plan and arguments, see Interactions) | | Designed (the Duel looks up the XP numbers by the plan's ids and Angler XP & Level rounds the reward; amendment X6) |
| Scene Flow & Transitions | Boot condition (provisional) | An Invalid result must lead to the BootError screen | Designed, needs an amendment (see Open Questions) |

**Systems index.** `design/gdd/systems-index.md` already lists Pool Spawner, Catch Roller, Difficulty Rating, Fishdex and Shop as dependents. **Lure Picker & Catch Result** must be added as a dependent; it is in the Presentation layer, so the layering does not change. Hats and Lures are deliberately not listed as dependents, for the same reason Island does not list this system as a dependent: adding either would re-layer Foundation systems for a check that is a test, not a build order. Because none of the downstream GDDs exists yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing. It supplies the **identity values** that the presentation systems turn into visuals:

- **Pool colour** (`colour`): silver, green, blue and violet for the four starter pool types. The Pool Spawner and the island view use it for the ripples and the marker; it must stay distinguishable on the island's water tiles, and the pool's name (and its rating word) must also be shown on the entry prompt, so colour is never the only way to tell the types apart.
- **Rating badge** (`name` and colour): Easy green, Medium yellow, Hard orange, Super hard red, always with the word as well as the colour.
- **Quality** (`name` and `stars`): shown as 0 to 3 stars with the name, so quality is not carried by colour alone.
- **Species and tier names** are display text only; no icons, sprites or sounds are defined here.

`art-director` and `audio-director` were not consulted: Lean mode, and the visual content is a handful of colour values. Review manually before production. No sound is specified; the Fishing Duel and Pool Spawner own any audio cues. 📌 **Asset Spec** — these colour requirements are defined; after the art bible is approved, `/asset-spec system:fish-and-pool-data` can turn them into per-asset descriptions (fish silhouettes and pool ripples).

## Game Feel

The numbers in these tables are where the feel of every fight comes from, so these are the targets the starter data is meant to hit (all checked in play, and tuned in the data, never in code):

- **Small fish feel forgiving, big fish feel heavy.** A Minnow has the widest bar (30% of the power bar) and lets the tip grow to its full size (`tip_factor` 1.0); a Pike has a sliver (12%) and a tip of 60% of that size. Bigger is harder in every species measure the player feels (the bigger-fish rule). How fast the bar moves is the rating tier's, not the species': the same fish moves at 0.55 bar lengths a second when Easy and 1.50 when Super hard, and always drifts a little (0.05 to 0.14) while it rests.
- **Fight length at starter gear:** 8 to 12 s of reeling for every species (F2), since the line is 20 to 30 m for every fish, inside a 30 s timer. An Easy or Medium fish is winnable even while the player misses the bar up to 40% of the time (F3).
- **Super hard is a dare, not a wall.** A Pike at starter gear needs about 72% to 77% of the 30 s on a 12% bar (F3) and is meant to be nearly out of reach; better gear and levels bring it to Hard (from about 26% more power) and then Medium. The prototype found Hard and Super hard pull-back too strong for starter gear (Open Question 15).
- **Pool mix by time of day** (the starter tables, with about 8 live pools; the share of a fresh pick from the Pool Spawner's pair-weight rule over an assumed 44 anchors): by day about 73% silver shoals and 24% deep pools; at night about 24% silver, 31% deep and 42% moonlit pools, and moonlit pools clustered in the north-west; dawn and dusk about 49% silver, 33% deep, 4% moonlit and 14% reed (the pond), always a blend because pools outlive the shorter phases. These shares are to be confirmed by a simulation over the real anchor list. A player should be able to find a pool of each kind within a few game days; if one never appears in play, its weight is tuned up.
- **Quality never changes a tier at starter gear**, so a Perfect catch is a bonus, not a surprise difficulty spike (one near-miss: a Perfect Perch rates 1.24 against the Hard line at 1.25).

## UI Requirements

None of its own: this system has no screen, widget or prompt. It supplies the text and colour values listed under Visual/Audio Requirements to the screens of other systems (the entry prompt, the lure picker, the fight HUD, the result card, the Fishdex and the Shop). Those screens must show a rating and a quality as a word or stars, never as colour alone. No UX flag is raised for this system.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/island-world-collision.md` | Rule 3 (the 12 region ids); anchor `waterType` (`sea`, `pond`) and `maxPoolSize` (`small`, `medium`, `large`); pool radii `pool_radius_small`, `pool_radius_medium`, `pool_radius_large` (registry); the Pool Spawner's shrink-to-fit (F5) | Test-time contract |
| `design/gdd/world-clock.md` | `PHASE_IDS` = [`dawn`, `day`, `dusk`, `night`]; AC-44 (the same key check) | Test-time contract |
| `design/gdd/scene-flow-transitions.md` | The Boot and BootError states: an Invalid result must end boot in BootError | Provisional, needs an amendment |
| `design/gdd/catch-roller.md` | Owner of `LINE_MIN` and `LINE_MAX` (the line length for every fish) and of the plan that carries `tip_factor`, `bar_speed` and `drift_speed` to the Duel | Provisional (amended in parallel, 2026-11-29) |
| `design/gdd/fishing-duel.md` | Consumer of `tip_factor`, tier `bar_speed` and `drift_speed` through the plan | Provisional (amended in parallel, 2026-11-29) |
| `prototypes/fishing-duel-concept/REPORT.md`, `duel.gd` | Source of `tip_factor`, `bar_speed`, `drift_speed` and the equal line length (`FISH`, `TIER_SPEED`, `DRIFT_SPEED`, `LINE_MIN`, `LINE_MAX`) | Playtested placeholders |
| `design/gdd/systems-index.md` | Row 12 and the dependents of this system | Source |
| `PLAN.md` | §5.1 pool types, §6.1 difficulty ratings, §7.4 the duel numbers, §7.5 initial fish, §7.6 and §7.7 the catch roll and quality | Source of the starter numbers (placeholders) |
| `design/game-brief.md` | The MVP list (3 fish to start, 8 pools) | Source |

Registry entries owned by this system (added in the registry step, which follows this amendment): `bar_size_max` and `bar_size_min`, the quality tier `bar_factor`s, the rating tier boundaries and tier `bar_speed` and `drift_speed`, and the starter species values (including `tip_factor`), so other GDDs cannot contradict them.

## Acceptance Criteria

**Conventions.** **[Unit]** = gdUnit4 headless test, no scene (blocking); **[Integration]** = a test that loads the real data files together with the real Island and World Clock data, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory). The validator takes already-parsed tables (no file input or output), so unit tests inject them. **STARTER** is the set of starter tables exactly as this GDD states them (species, pool types, the five vocabularies, quality, rating and pool-size tiers, `BAR_SIZE_MAX` 0.6, `BAR_SIZE_MIN` 0.05). Every negative test starts from STARTER and changes only what the criterion names, written `STARTER with minnow.xp = 10.5`. **TROUT** is an extra valid species: medium, common, bar_size 0.25, tip_factor 0.7, pull_back 0.8, challenge 0.9, xp 40, sell_price 30, length 20–40 cm, in no fish table (it passes V5 against minnow: 0.30 > 0.25, 0.5 < 0.9, 1.0 > 0.7, and against pike: 0.25 > 0.12, 0.9 < 2.2, 0.7 > 0.6). Table names in failures: `species`, `pool_types`, `rarity_tiers`, `quality_tiers`, `rating_tiers`, `pool_sizes`, `water_types`, `constants`. Records and codes are those of the Result and codes paragraph of rule 9. The design-time checks F2 to F6 take `V_REEL_START` 2.5, `T` 30, `P_START` 1.0, `LINE_MIN` 20 and `LINE_MAX` 30 as arguments, so they stay valid when the owning systems publish their values. Computed values are compared within 1e-9 unless a tolerance is given; stored values read back from a lookup are compared exactly. Criteria marked *provisional* depend on a GDD or data file that does not exist yet and are reported as skipped, never passed vacuously.

**A. Loading and state (rules 1, 8, 9; States and Transitions)**
- **AC-01 [Unit]** Given a new instance (Unloaded), when each lookup is called with an id that exists in STARTER (species `minnow`, pool type `silver_shoal`, its fish table, every tier list, every rank lookup, every resolving lookup, and every table's rows in order), then each returns `ok` false with code `not_ready`. No empty list, default row or fallback table is returned.
- **AC-02 [Unit]** Given STARTER, when `load` is called, then `ok` is true, the state is Ready, `failures` is empty, and `warnings` holds no `v12_unused_species` entry. Lookups now answer.
- **AC-03 [Unit]** Given `STARTER with minnow.xp = 10.5` (one failure), when loaded, then `ok` is false with code `invalid_data`, the state is Invalid and `failures` has exactly one entry. Every lookup then returns `not_ready`, including `perch`, which is valid in that data; no table content is exposed.
- **AC-04 [Unit]** Given `STARTER with minnow.xp = 10.5`, `reed_pool.fish_table = [perch 1, trout 1]` (no `trout` species), `fine.bar_factor = 1.0` and `hard.min_ratio = 0.5`, when loaded, then `failures` has exactly four entries in the order of the checks: (`v3_species_number`, `species`, `minnow`, `xp`), (`v6_pool_type`, `pool_types`, `reed_pool`, `fish_table`), (`v9_quality_tier`, `quality_tiers`, `fine`, `bar_factor`), (`v10_rating_tier`, `rating_tiers`, `hard`, `min_ratio`).
- **AC-05 [Unit]** Given an Invalid state, when `load` is called with STARTER, then the state is Ready, `failures` is empty and lookups answer. Given an Invalid state, when `load` is called with a different faulty source, then the state is Invalid and `failures` holds only the new failures.
- **AC-06 [Unit]** Given a Ready state, when `load` is called with a source where `minnow.xp = 99` (and again with identical data), then each call returns `ok` false with code `already_loaded`, the state stays Ready, `minnow.xp` still reads 10, and `failures` and `warnings` are unchanged.
- **AC-07 [Unit]** The data object's public methods are only `load` and the read-only lookups of rule 7: no setter, unload, reset, reload, price, rating or roll function exists, and the state never returns to Unloaded. A code-review item confirms the file references no World Clock, Island, Pool Spawner, Save, player or gear symbol.
- **AC-08 [Unit]** Given Ready, when a test changes a returned species row, pool-type row (including its nested weight maps), fish-table list, tier list or rows list, then the next lookup of each returns the original values.
- **AC-09 [Unit]** Given STARTER plus TROUT, when loaded, then `ok` is true, the state is Ready, `warnings` has exactly one entry (`v12_unused_species`, `species`, `trout`), and a lookup of `trout` succeeds.
- **AC-10 [Unit]** Given a source with no `species` table, a source where `pool_types` is not a list of rows, and a source where a species row is a number, each load returns Invalid with a `v0_structure` failure naming the table, and the validator raises no error.

**B. Identifiers and vocabularies (rules 2, 3; V1, V2)**
- **AC-11 [Unit]** After loading STARTER the five vocabulary lists equal exactly: pool size [`small`, `medium`, `large`], rarity [`common`, `uncommon`, `rare`], quality [`normal`, `fine`, `excellent`, `perfect`], rating [`easy`, `medium`, `hard`, `super_hard`], water type [`sea`, `pond`].
- **AC-12 [Unit]** For each vocabulary and each of the mutations "last id removed", "extra id appended" (`legendary`, `mythic`, `huge`, `lake`) and "two adjacent ids swapped" (not for water type, whose order is free), the load returns Invalid with exactly one `v1_vocabulary` failure for that table with an empty `row_id`; failures of rows that depend on the changed table are also allowed.
- **AC-13 [Unit]** Ids `a`, `a_1`, `super_hard` and `x9` are accepted. Each of `Minnow`, `1minnow`, `_minnow`, `min-now`, `min now`, the empty string and `minnowé`, used as a species id and as a pool-type id, returns a `v2_identity` failure with field `id`, naming the table and the row.
- **AC-14 [Unit]** Given two species with id `perch`, then one `v2_identity` failure names `perch` and both row positions (file order, from zero); the same for two pool types. A species `perch` and a pool type `perch` in one file raise no failure. A row whose `name` is empty, missing or only white space returns `v2_identity` with field `name`.
- **AC-15 [Unit]** For every table the rows-in-order lookup returns STARTER's file order (species [minnow, perch, pike]; pool types [silver_shoal, reed_pool, deep_pool, moonlit_pool]; the tier tables as in rule 6). Given the same data with species listed [perch, minnow, pike], the list is [perch, minnow, pike], and the fish table of `deep_pool` stays [(perch 3), (pike 2)].
- **AC-16 [Unit]** The rank lookup of quality, rating, rarity and pool-size ids returns the position from 0: `normal` 0 < `fine` 1 < `excellent` 2 < `perfect` 3; `easy` 0 to `super_hard` 3; `common` 0 to `rare` 2; `small` 0 to `large` 2.

**C. Species (rule 4; V3, V4)**
- **AC-17 [Unit]** The three starter rows read back exactly: minnow (small, common, bar_size 0.30, tip_factor 1.0, pull_back 0.6, challenge 0.5, xp 10, sell 5, 8–15 cm); perch (medium, common, 0.20, 0.8, 1.0, 1.0, 30, 20, 18–35); pike (large, uncommon, 0.12, 0.6, 1.6, 2.2, 80, 80, 45–90). The names are Minnow, Perch and Pike. No species row has a `bar_speed`, `meter_min` or `meter_max` field.
- **AC-18 [Unit]** Each of these mutations on `minnow` returns a `v3_species_number` failure naming `species`, `minnow` and that field, and nothing is rounded or clamped: `bar_size` 0, −0.1 and 0.6000001; `tip_factor` 0, −0.1, 1.2 and 1.0000001; `pull_back` −0.1; `challenge` 0; `xp` −1 and 10.5; `sell_price` −1 and 2.5; `length_min_cm` 0, 15 (equal to the maximum) and 16; every numeric field set to NaN, positive infinity, negative infinity, the text `"0.3"`, and removed. Accepted with no v3 failure: `bar_size` exactly 0.6, `tip_factor` exactly 1.0 and 0.0001, `pull_back` 0, `xp` 0, `sell_price` 0, and `xp` 10.0.
- **AC-19 [Unit]** `size_class` values `tiny`, `Small` and the empty string, and `rarity` values `legendary` and `Common`, each return a `v4_species_ref` failure naming the species and the field.

**D. Pool types (rule 5; V6, V7, V8)**
- **AC-20 [Unit]** The four starter pool types read back exactly: `silver_shoal` (silver, sea, base 3, `region_default` 1, no listed regions, time day 2 / dawn 1 / dusk 1 / night 0.5, sizes 6/3/1, fish minnow 8, perch 2); `reed_pool` (green, pond, 5, 1, dawn 2 / dusk 2 / day 0.5 / night 0.5, 5/4/1, perch 1); `deep_pool` (blue, sea, 2, `region_default` 0.5 with N 2, NE 2, E 2, no time weights, 3/4/3, perch 3, pike 2); `moonlit_pool` (violet, sea, 1, `region_default` 0.1 with NW 4, night 5 / dawn 0.5 / dusk 0.5 / day 0.1, 2/4/4, pike 4, perch 1). The names are Silver shoal, Reed pool, Deep pool and Moonlit pool.
- **AC-21 [Unit]** A row lookup of `silver_shoal` with `region_default` omitted returns `region_default` 1. `deep_pool` returns an empty `time_weights` with no phase keys invented. `moonlit_pool` returns `region_weights` holding only `NW` and `size_weights` holding only its listed sizes.
- **AC-22 [Unit]** Each of these on `moonlit_pool` returns a `v6_pool_type` failure naming `pool_types`, `moonlit_pool` and the field: `colour` empty, white space or missing; `water_type` `lake` or `Sea`; `base_weight` −1, NaN or positive infinity; `fish_table` empty; `fish_table` naming `trout` (no such species); a fish weight of 0, −1 or NaN; two entries naming `perch` (the failure names the duplicate species in `detail`).
- **AC-23 [Unit]** These pass V6: `base_weight` 0 (V8 then fails it, AC-26), a fish weight of 0.0001, a table with one species (`reed_pool`), and a table whose species are all one size class.
- **AC-24 [Unit]** Each of these returns a `v7_weight` failure naming the table, the row and the field: `region_default` −0.1 and NaN; a `region_weights` value of −1 and NaN; a `time_weights` value of −0.5; a `size_weights` value of −1; a `size_weights` key `huge` or `Small`.
- **AC-25 [Unit]** Accepted with no v7 failure: `region_default` 0, a region weight of 0, a time weight of 0, a size weight of 0. A `region_weights` key `Nowhere` and a `time_weights` key `Night` load without any runtime failure or warning (the test-time guard is AC-47 and AC-48).
- **AC-26 [Unit]** `base_weight` 0, `size_weights` empty or absent, and `size_weights` of {small 0, medium 0, large 0} each return a `v8_unspawnable` failure naming the pool type. A single positive size weight with `base_weight` above 0 passes V8.
- **AC-27 [Unit]** The resolving lookups answer: `region_weight(deep_pool, N)` is 2 and `region_weight(deep_pool, W)` is 0.5; `region_weight(moonlit_pool, NW)` is 4 and `region_weight(moonlit_pool, S)` is 0.1; `region_weight(silver_shoal, Pond)` is 1; `time_weight(deep_pool, night)` is 1 (absent) and `time_weight(moonlit_pool, night)` is 5; `size_weight(reed_pool, large)` is 1 and `size_weight(silver_shoal, large)` is 1; with `moonlit_pool.size_weights` listing only `medium` 4, `size_weight(moonlit_pool, small)` is 0. An unknown pool type returns `unknown_id`.

**E. Tier tables (rule 6; V9, V10, V11)**
- **AC-28 [Unit]** Quality tiers read back exactly: `normal` (stars 0, bar_factor 1.0, xp 1.0, sell 1.0, challenge 1.00), `fine` (1, 0.9, 1.25, 1.25, 1.08), `excellent` (2, 0.8, 1.5, 1.5, 1.16), `perfect` (3, 0.7, 2.0, 2.0, 1.24). Rating tiers read back exactly: `easy` (min_ratio 0, xp_mult 1.0, pull_back_factor 0, bar_speed 0.55, drift_speed 0.05, green), `medium` (0.75, 1.1, 0, 0.80, 0.07, yellow), `hard` (1.25, 1.3, 1.0, 1.10, 0.10, orange), `super_hard` (1.75, 1.6, 2.5, 1.50, 0.14, red), with the names of rule 6. Pool sizes read back exactly: `small` (rarity_shift 0, size_roll_bonus 0), `medium` (0.15, 0.05), `large` (0.30, 0.10). Rarity tiers are Common, Uncommon and Rare in rank order.
- **AC-29 [Unit]** Each of these returns a `v9_quality_tier` failure naming the row and field: `normal.bar_factor` 0.95, `normal.xp_mult` 1.1, `normal.stars` 1; a `stars` sequence 0, 1, 3, 3 and 0, 1, 1, 2; `excellent.bar_factor` 0.9 (equal to `fine`); `perfect.bar_factor` 0 and −0.1; `perfect.bar_factor` 0.85 (rising); `fine.xp_mult` 1.0; `excellent.sell_mult` 1.2; `fine.challenge_mult` 1.0; NaN in any column.
- **AC-30 [Unit]** Each of these returns a `v10_rating_tier` failure naming the row and field: `easy.min_ratio` 0.1; `easy.xp_mult` 1.1; `hard.min_ratio` 0.75 and 0.5; `hard.xp_mult` 1.0; `super_hard.pull_back_factor` 0.5; `hard.pull_back_factor` −1; `easy.pull_back_factor` 0.5; `medium.pull_back_factor` 0.1; NaN in any column. Equal `xp_mult` or `pull_back_factor` between neighbours (for example `super_hard.pull_back_factor` 1.0) is accepted.
- **AC-30a [Unit, V10 speeds]** Each of these returns a `v10_rating_tier` failure naming the row and field given (the ordering failure is named on the later row): `easy.bar_speed` 0 and −0.1 (failure includes `easy`, `bar_speed`); `easy.bar_speed` 0.05 (equal to `easy.drift_speed`: `easy`, `drift_speed`); `medium.bar_speed` 0.55 (equal to `easy`, so not strictly rising) and 0.50 (falling): `medium`, `bar_speed`; `hard.bar_speed` 0.80 (equal to `medium`): `hard`, `bar_speed`; `super_hard.bar_speed` 1.0 (below `hard`'s 1.10): `super_hard`, `bar_speed`; `easy.drift_speed` 0 and −0.01: `easy`, `drift_speed`; `medium.drift_speed` 0.05 (equal to `easy`) and 0.04 (falling): `medium`, `drift_speed`; `super_hard.drift_speed` 1.5 (equal to its `bar_speed`) and 1.6 (above it): `super_hard`, `drift_speed`; `easy.drift_speed` 0.55 (equal to `easy.bar_speed`) returns two failures, (`easy`, `drift_speed`) because drift is not below bar speed and (`medium`, `drift_speed`) because the next row's drift 0.07 no longer rises; `bar_speed` or `drift_speed` removed, NaN or the text `"0.5"` on any tier. Accepted with no failure: `easy.bar_speed` 0.10 (still above its drift 0.05 and below `medium`'s 0.80) and `super_hard.drift_speed` 1.49.
- **AC-31 [Unit]** Each of these returns a `v11_pool_size` failure naming the row and field: `small.rarity_shift` 0.1; `small.size_roll_bonus` 0.05; any value 1.1 or −0.1; `large.rarity_shift` 0.10; `large.size_roll_bonus` 0.04; NaN. The values 0 and 1 and equal values for `medium` and `large` are accepted.
- **AC-32 [Unit]** `BAR_SIZE_MIN` 0, `BAR_SIZE_MAX` 1.2, `BAR_SIZE_MIN` equal to `BAR_SIZE_MAX`, and a constant given as text each return a `v3_species_number` failure with table `constants` naming the constant.

**F. Lookups (rule 7)**
- **AC-33 [Unit]** After loading STARTER, species by id returns the full row for `minnow`, `perch` and `pike`; pool type by id for all four types; the fish table of each type returns (species id, weight) in file order: `silver_shoal` [(minnow 8), (perch 2)]; `reed_pool` [(perch 1)]; `deep_pool` [(perch 3), (pike 2)]; `moonlit_pool` [(pike 4), (perch 1)].
- **AC-34 [Unit]** In Ready each of these returns `ok` false with code `unknown_id`, a `subject` naming the table and id, and no default row: species `trout` and `Minnow`; the empty id; pool type `reef`; the fish table of `reef`; the rank of quality `legendary`; the rank of pool size `huge`; the rank of `easy` asked as a quality. The state stays Ready and a repeated call gives the same result.

**G. Formulas F1 to F6**
- **AC-35 [Unit, F1]** The F1 predicate is true for minnow against perch, perch against pike and minnow against pike; STARTER passes V5.
- **AC-36 [Unit, V5]** Each of `perch.bar_size` 0.30, `perch.challenge` 0.5 and `perch.tip_factor` 1.0 (each equal to minnow's value, so the strict comparison fails) returns exactly one `v5_bigger_fish` failure naming minnow and perch with the violated field in `detail`. A bigger fish with a larger `tip_factor` fails: `minnow.tip_factor` 0.7 returns exactly one failure, (minnow, perch), listing `tip_factor` (0.7 > 0.8 is false; minnow against pike still passes, 0.7 > 0.6); `pike.tip_factor` 0.85 returns exactly one failure, (perch, pike), listing `tip_factor` (0.8 > 0.85 is false; minnow against pike passes, 1.0 > 0.85). `pike.bar_size` 0.31 returns exactly two failures, (minnow, pike) and (perch, pike). Given TROUT added, V5 passes. A species that already failed V3 (for example `perch.tip_factor` 1.2) produces no V5 failure for any pair. Changing any rating tier's `bar_speed` or `drift_speed` never produces a V5 failure.
- **AC-37 [Unit, F2]** At `V_REEL_START` 2.5, `LINE_MIN` 20 and `LINE_MAX` 30, reel time is 8 s to 12 s for minnow, perch and pike alike (20 / 2.5 and 30 / 2.5); STARTER at `T` 30 raises no `f2_reel_time` warning. With `LINE_MAX` 75 (reel time exactly 30) it raises two warnings, naming minnow and perch (the two species that can be Easy or Medium at starter gear); with `LINE_MAX` 74.5 (29.8 s) it raises none. `LINE_MAX` 100 raises none naming pike, because pike is Super hard at every quality and so exempt (the warnings for minnow and perch remain).
- **AC-38 [Unit, F3]** At `V` 2.5, `T` 30, reductions 0: `outside_allowance` is 0.60 for perch at M = 30, 0.7333 (within 1e-4) for minnow or perch at M = 20, and 0.60 for a Pike treated as Medium at M = 30; the `V` at which M = 30 reaches 0.40 is 1.6667 (within 1e-3). For Easy and Medium `f_req` + `outside_allowance` = 1. Pike Super hard (pb_eff 4.0) gives `f_req` 0.7436 at M = 25, 0.7692 at M = 30 and 0.7179 at M = 20 (each within 1e-3), and with reductions 0.5 (pb_eff 2.0) at M = 25 gives `(25/30 + 2.0) / (2.5 + 2.0) = 0.6296` (within 1e-3).
- **AC-39 [Unit, F3 check]** STARTER raises no `f3_outside_allowance` warning (the lowest value of an Easy or Medium species is 0.60 at `LINE_MAX` 30). With `LINE_MAX` 50 (allowance `1 − 50/75` = 0.3333) it raises two warnings naming minnow and perch with the argument `LINE_MAX`; with `LINE_MAX` 45 (exactly 0.40) it raises none. With `LINE_MAX` 55 it raises none naming pike (Super hard, exempt). With `V` 1.7 and `LINE_MAX` 30 it raises none (allowance `1 − 30/51` = 0.4118); with `V` 1.6 it raises two (allowance `1 − 30/48` = 0.375).
- **AC-40 [Unit, F4]** Perfect perch with lure bonus 0.10 gives 0.154; Normal minnow with lure bonus 1.0 gives 0.6 (the cap) and with 0.5 gives 0.45. With no lure, the smallest `bar_size × bar_factor` over all species and qualities is 0.084 (Perfect pike); Perfect minnow is 0.21 and Perfect perch 0.14.
- **AC-41 [Unit, F4 check]** STARTER passes the floor check. `pike.bar_size` 0.06 (product 0.042) returns an `f4_bar_floor` failure naming pike and `bar_size`; 0.0715 passes. With `BAR_SIZE_MIN` 0.09, STARTER fails naming pike.
- **AC-42 [Unit, F5]** At `P_START` 1.0, R = challenge × challenge_mult is: minnow 0.500, 0.540, 0.580, 0.620 (all `easy`); perch 1.000, 1.080, 1.160, 1.240 (all `medium`); pike 2.200, 2.376, 2.552, 2.728 (all `super_hard`), at normal, fine, excellent and perfect. The smallest R is 0.5 and the largest 2.728.
- **AC-43 [Unit, F5 margin]** STARTER returns exactly one `f5_near_boundary` warning, for perch at `perfect` (margin 0.01 against 1.25); every other margin is at least 0.02. `perch.challenge` 1.2301 warns for (perch, normal) and 1.2299 does not. The warning does not make the data Invalid.
- **AC-44 [Unit, F5 tier lookup]** The tier selector returns: ratio 0 `easy`; 0.7499 `easy`; 0.75 `medium`; 1.2499 `medium`; 1.25 `hard`; 1.7499 `hard`; 1.75 `super_hard`; 100 `super_hard`. With injected `P_START`: Normal pike is `super_hard` at 1.25 and `hard` at 1.26; Perfect perch is `medium` at 0.995 and `hard` at 0.99.
- **AC-45 [Unit, F6]** STARTER returns no `f6_reward_ladder` warning. `perch.sell_price` 9 returns it naming (minnow, perch) and `sell_price`; 10 does not; `perch.xp` 19 warns and 20 does not; `pike.sell_price` 39 warns for (perch, pike). The multiplier used is the largest in the loaded quality table (`perfect.sell_mult` 5 makes perch 20 < 25 warn). The state stays Ready.

**H. Determinism**
- **AC-46 [Unit]** Loading the same source into two fresh instances gives deep-equal results for every rows-in-order list, every lookup in AC-33 and, for the faulty source of AC-04, an identical `failures` list in identical order. Repeating the load in one process gives the same result each time.

**I. Cross-system contracts**
- **AC-47 [Integration, provisional on the Island region list]** Every key of every `region_weights` is one of NW, N, NE, W, Center, E, SW, S, SE, Pond, Pier, Harbour (case-sensitive). The test first asserts the Island list has 12 members, so an empty list cannot pass. The injected keys `nw`, `North`, `Pond ` (trailing space) and `Cove` each fail naming the pool type and the key. With a thirteenth Island id `Cove`, STARTER still passes this criterion and AC-49.
- **AC-48 [Integration, provisional on World Clock; the same check as World Clock AC-44, one test serves both]** Every key of every `time_weights` is a member of the real `PHASE_IDS`. The test asserts `PHASE_IDS` has 4 members; the keys `Night`, `evening` and `5` each fail naming the pool type and the key.
- **AC-49 [Integration, provisional on the Island anchor data]** A pool type is spawnable if some anchor of the real list and some phase exist with `base_weight` above 0, the anchor's `waterType` equal to the type's `water_type`, a region weight above 0, a time weight above 0, and at least one size weight above 0. STARTER passes for all four types. Each of these fails naming the pool type and the blocked dimension: all four time weights 0 (phase); `region_default` 0 with no positive region weight (region); a pond type with `region_default` 0 and `Pond` 0 (region); an anchor list with no pond anchor for `reed_pool` (water type); `moonlit_pool` with `region_default` 0 and no sea anchor in `NW` (region and water type).
- **AC-50 [Integration]** Every pool size can spawn: for each of `small`, `medium` and `large` some pool type has a weight above 0 (STARTER passes; STARTER with `large` set to 0 in all four types fails naming `large`). In STARTER the union of the fish tables is exactly {minnow, perch, pike}, and every species named by a fish table exists.
- **AC-51 [Config/Data]** Loading the shipped data files gives `ok` true, the state Ready, empty `failures`, and `warnings` equal to the single entry of AC-43. The shipped starter values equal STARTER. This is advisory once the first tuning pass changes a value; until then it pins the starter numbers.
- **AC-52 [Integration, provisional on Hats and Lures]** Every species id and pool-type id named by the Hats and Lures data exists here. A planted id `ghost_fish` fails the test and names the hat or lure. When that data does not exist yet the test is reported as skipped.
- **AC-53 [Integration, provisional on Save & Load]** Every species id and quality id stored in a Fishdex or caught-fish save fixture resolves through the lookups, and the fixture contains no pool-type id and no value from these tables.
- **AC-54 [Integration, provisional on Scene Flow]** In the real boot sequence, STARTER with `minnow.xp = 10.5` ends boot in the BootError screen listing the failure (code, table, row id, field); Retry calls `load` again (AC-05); the game does not start while the state is Invalid.

**Provisional coverage.** AC-47 to AC-49 need the real Island region list, its anchor data and `PHASE_IDS`; AC-52 to AC-54 depend on GDDs that do not exist yet. AC-37 to AC-45 take their provisional inputs as arguments, so they remain valid when Gear & Stat Engine, Fishing Duel and Difficulty Rating fix the real values, which are then re-run through them. A rule that cannot be tested yet is flagged in Open Questions.

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition lists only the map and the save; it must also wait for Ready here and end in BootError when this system is Invalid (AC-54) | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | The Island GDD gives the 12 region ids in prose only; it should export them as a constant list like `PHASE_IDS`, so AC-47 does not pin a literal copy | Island GDD amendment | Before AC-47 is implemented |
| 3 | How the tables are stored and loaded (Godot resources or text files), how "whole number" and the rule against NaN are enforced, and how the tables are made read-only | ADR (`/architecture-decision`) | Architecture phase |
| 4 | Should validation also check that a pool type's positive size weights can be realised by anchors that fit that size (`maxPoolSize`), not only that some anchor exists? Today the Pool Spawner shrinks pools to fit, so a type weighted only toward large may spawn smaller | Pool Spawner GDD | When the Pool Spawner is designed |
| 5 | Rule 2 (ids never renamed or removed) can only be tested once a snapshot of shipped ids is committed; until the first release it is a process rule | Release process | Before the first release |
| 6 | **The XP half is resolved 2026-11-17 (amendment X6):** Angler XP & Level F1 rounds half up once on the final product, minimum 1. **The price half is still open:** rounding of prices after the quality multiplier (a Fine Minnow sells for 6.25) | Shop GDD | When the Shop is designed |
| 7 | No species is `rare` yet, so the rarity shift toward `rare` is untestable on real data | Content (post-MVP species) | Before the first rare species |
| 8 | Difficulty Rating must guarantee starter power P is at least 1.0; below 0.992 a Perfect Perch becomes Hard (F5) | Difficulty Rating GDD | When it is designed |
| 9 | The catch plan (Catch Roller) must carry the species pull-back and `tip_factor`, the rating's `pull_back_factor`, `bar_speed` and `drift_speed`, and the rolled line length, so the Fishing Duel does not need to read this system | Catch Roller GDD | When it is designed |
| 10 | A pool's rating from the average challenge reads lower than its worst fish (about Hard for a Deep pool, Super hard for a Moonlit pool, whose bites are 40% and 80% Pike); how to show the worst case (for example a "?" marker) | Difficulty Rating GDD | When it is designed |
| 11 | Whether the Harbour region hosts pools, and with which pool-type weights (it takes `region_default` today) | Island GDD (its own open question) | When pool use of the Harbour is decided |
| 12 | `BAR_SIZE_MIN` 0.05 must be confirmed against the tip size, and `T`, `V_REEL_START`, `P_START`, `LINE_MIN` and `LINE_MAX` replaced by the real values | Fishing Duel, Gear & Stat Engine, Difficulty Rating GDDs | When those are designed |
| 13 | V12 stays silent for a species that appears only in the fish table of an unspawnable pool type | This GDD (later pass) | Optional |
| 14 | Per-fish time-of-day multipliers (PLAN.md §7.6) were left out of the MVP on purpose; revisit if pool types alone cannot express a night-only fish | Design | After play testing |
| 15 | The prototype found Hard and Super hard pull-back too strong for starter gear. `pull_back` and `pull_back_factor` are unchanged here; the strength is to be tuned by gear, fish and lure | Gear & Stat Engine, Fishing Duel and Lures GDDs, then a tuning pass here | Before the first balance pass |
| 16 | Equal line lengths mean a Pike has the same reel time and outside allowance as a Minnow (F2, F3), so a Pike may be Medium at starter gear if its rating allowed it; confirm that fish difficulty is carried by bar size, tip factor, pull-back and rating tier alone | Design (creative-director if it affects fish identity) | After play testing |
| 17 | Tier `bar_speed` and `drift_speed` are playtested placeholders; whether `drift_speed` should also depend on the species is open | Fishing Duel GDD | After play testing |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the data tables themselves are the knobs, and `BAR_SIZE_MAX` and `BAR_SIZE_MIN` are listed with their ranges under Formulas. All starter numbers are placeholders from PLAN.md and the specialist's design check, to be tuned in play.
