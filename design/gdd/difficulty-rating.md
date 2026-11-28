# Difficulty Rating

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Difficulty Rating tells the player how hard a fish or pool is for them right now, as Easy, Medium, Hard or Super hard, by comparing a fish's challenge (raised by quality, lowered by a lure that shortens the line or widens the fish bar) with the player's power from gear and level. It rates the hooked fish (which decides its pull-back and XP), a pool as the average of its fish with a "?" when a harder fish can pull back more than the rating says, and a pool once for each lure so the picker shows which lure helps. It is a pure calculation with no state, and it never stops the player from entering a pool.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Fish & Pool Data, Gear & Stat Engine`

## Overview

Difficulty Rating tells the player how hard a fish or a pool is for them right now, as one of four words and colours: Easy, Medium, Hard or Super hard. It compares how hard a fish is (its challenge, nudged up for a higher quality and down by a lure that shortens the line or widens the fish bar) with the player's power from their gear and level, and turns the ratio into a rating. It rates a single fish (the one that is hooked, which decides how hard the fish pulls back and how much XP it is worth), a whole pool (the average of its fish, shown on the entry prompt with a "?" when a harder fish can bite), and a pool once for every lure the player could choose, so the picker shows how much each lure would help. It is a pure calculation that stores nothing and never blocks the player: a Super hard pool can always be entered. The numbers come from other systems: Fish & Pool Data holds the challenges and the rating boundaries, Gear & Stat Engine produces the player's power, and Lures supplies each lure's effects.

## Detailed Design

### Core Rules

Constants and formulas are defined in Formulas.

**1. A pure function.** This system is a set of calculations with no state, no randomness and no side effects: the same inputs always give the same rating. It keeps nothing between calls and changes no other system. It needs the Fish & Pool Data table to be Ready; otherwise every call returns `not_ready`.

**2. The inputs.** A rating takes: the **player power** `P` (from the Gear & Stat Engine's `compute`, a finite number above 0, 1.0 for starter gear at level 1); for a fish, a **species id** and a **quality id**; and the **lure effects** in force, `meter_reduction` and `bar_size_bonus` (both 0 for "No lure"). For a pool, the lure effects are the same and the fish are given as a **fish table**: a list of species ids with weights, passed in by the caller (the pool type's own table, or the Catch Roller's adjusted weights; this system does not decide the weights). A lure's quality bonus is **not** an input: it changes what is rolled, not how hard a given fish is.

**3. The effective challenge.** A fish's **effective challenge** is its species challenge, times the quality's challenge multiplier, times `(1 − meter_reduction)` for a lure that shortens the line, divided by `(1 + bar_size_bonus)` raised to `BAR_EXPONENT` (0.5, the square root) for a lure that widens the fish bar. The exponent is below 1 because a wider bar adds less to the share of time spent in the bar than its width suggests (the overlap window is the marker plus the bar); it is a tuning constant. With no lure it is the plain species challenge times the quality multiplier. The **ratio** is the effective challenge divided by `P`.

**4. From ratio to rating.** The rating is the tier of Fish & Pool Data whose `min_ratio` is the highest one not above the ratio; a ratio equal to a `min_ratio` (within a tiny `RATING_EPS`, so floating-point noise in `P` cannot flip a tie) belongs to that tier (so 0.75 is Medium, 1.25 Hard, 1.75 Super hard). Every non-negative ratio has a tier (Easy starts at 0). The result also reports the **margin** to the nearest boundary other than 0, which tests and tuning use and the player never sees.

**5. Rating a fish.** `rate_fish` returns the tier, the ratio and the margin for one species and quality with the given lure effects and power. It is the rating of the hooked fish: the Catch Roller passes the lure the player actually chose. The same function with the same inputs gives the same number, but the picker rates a **pool** (at Normal quality) while the duel rates the **hooked fish**, whose species and quality can be harder (a Perfect fish is up to 24% harder), so an Easy pool can hook a Medium fish. The tier decides the fish's pull-back factor (Fishing Duel) and the rating XP multiplier (Angler XP & Level); both are read from Fish & Pool Data by tier id.

**6. Rating a pool.** `rate_pool` takes the fish table and returns: the **ratio**, which is the weighted average of the fish's effective challenges (each at Normal quality, because quality is rolled only at the cast) divided by `P`, using the weights as given; its **tier**; the **hardest tier**, the tier of the single hardest fish in the table at Normal quality; and **uncertain**, true when the hardest tier's pull-back factor is above the pool tier's pull-back factor (the entry prompt then shows a "?"). The "?" therefore means "a fish in this pool can drag the line out, or harder, when the rating says it cannot", and is not shown for a pool whose hardest fish is only one Easy or Medium step above the pool, where nothing differs in the fight. Fish with a weight of 0 are ignored (they count neither in the average nor as the hardest). The result lists nothing about size, region or time.

**7. A rating for every lure.** `rate_pool_for_lures` takes the fish table and a list of lure effect sets and returns one pool rating per set, in the order given (the caller puts "No lure" first). The lure picker shows these so the player can see which lure would lower the rating. The same function with a single set is `rate_pool`.

**8. Nothing blocks the player.** The rating is information. It never prevents entering a pool, choosing a lure or fishing, and has no effect of its own except through the tier that the Fishing Duel reads: the Duel turns it into the pull-back factor and the rating XP multiplier (both from Fish & Pool Data) and passes that multiplier to Angler XP & Level as a plain number, so Angler XP & Level never reads a tier itself.

**9. What a rating does not use.** The lure's quality bonus, the hat, the pool's size, colour, region and time, the individual fish's rolled length or meters inside its species range, the fish's position in the pool, and the player's level except through `P`. Two fish of the same species and quality, with the same lure and power, always have the same rating.

**10. Checking the inputs.** An unknown species or quality id (in a fish table, any one unknown species fails the whole call) is `unknown_id`; a power that is not a finite number above 0 is `invalid_power` (a power below 1 is allowed); a lure effect that is not a finite number (`meter_reduction` in 0 to below 1, `bar_size_bonus` 0 or more; the Lures table caps the first at 0.5, which is narrower) is `invalid_lure`; a fish table that is empty, has a weight that is not a finite number of 0 or more, or has no weight above 0 is `empty_table`; a species that appears twice in a table is `duplicate_species`. When several problems apply, the first of this order is returned: `not_ready`, `invalid_power`, `invalid_lure`, `unknown_id`, `duplicate_species`, `empty_table`; a fish with weight 0 is still checked for `unknown_id` and `duplicate_species`. A lure effect set must have both keys as numbers (a boolean is not a number; an extra key such as `quality_bonus` is ignored, a missing key is `invalid_lure`), a null fish table is `empty_table`, an empty list of lure sets is `invalid_lure`, and a power so small that the ratio is not finite is `invalid_power`. `rate_pool` also returns the margin and the hardest ratio, and `rate_pool_for_lures` returns the rank shift of each result against the first. After `invalid_constants` the calls return `not_ready`. A call that fails returns the error and no rating; nothing is defaulted. The 3 m start-meter floor of the Catch Roller is not applied, and a line's own meter cut is already inside `P`, so only the lure's cut is applied here.

### States and Transitions

This system has no states of its own: it is a set of pure functions. It is available when the Fish & Pool Data table is Ready, and returns `not_ready` otherwise.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Fish & Pool Data, Gear & Stat Engine and Lures, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Fish & Pool Data | Reads | Species challenge, quality challenge multiplier, the rating tiers (`min_ratio`, names, colours, `pull_back_factor`, XP multiplier) | Fish & Pool Data defines the tables |
| Gear & Stat Engine | Is given | The player power `P`, from `compute` with the equipped ids and the level | Gear defines `P` |
| Lures | Is given | A lure's `meter_reduction` and `bar_size_bonus` as arguments | Lures defines the effects |
| Pool Interaction & Entry | Is called by | `rate_pool` for the entry prompt (rating and the "?") | Pool Interaction owns the prompt |
| Lure Picker & Catch Result | Is called by | `rate_pool_for_lures` for the picker | The screens own layout |
| Catch Roller | Is called by | `rate_fish` for the catch plan, with the chosen lure | The roller owns the plan |
| Fishing Duel | Indirect | The plan's rating, whose tier gives the pull-back factor | Duel owns the simulation |
| Angler XP & Level | Indirect (through the Duel) | The tier id, which the Duel turns into the rating XP multiplier (Fish & Pool Data) and passes on as a number | Angler XP & Level owns the reward formula (its F1) |
| HUD & Interaction Prompt | Indirect | The tier name and colour from Fish & Pool Data | HUD owns the display |

> **→ becomes an ADR**: how the calculations are exposed to the screens and to the catch plan (functions on a static helper, or an autoload), and how the Fish & Pool Data table is read, is an architecture decision (`/architecture-decision`).

## Formulas

All numbers are placeholders to be tuned in play. Tuning constants are data, not code, and are checked when they load.

**Constants owned here**

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `BAR_EXPONENT` | 0.5 | 0.3–1.0 | data file | Below 0.3 a wider fish bar does almost nothing; above 1.0 it overstates the bar's effect and a lure could make a Super hard fish Easy |
| `RATING_EPS` | 1e-9 | 1e-12 to 1e-6 | data file | Too small misses floating-point noise at a boundary; too large moves real ties (the smallest real margin is 0.003) |

`RATING_MARGIN_WARN` (0.02) is owned by Gear & Stat Engine and is reused for the margin warnings; it is not redefined here. **Load rules (hard failures, `invalid_constants`):** `BAR_EXPONENT` is finite, above 0 and at most 1; `RATING_EPS` is finite, above 0 and below 1e-6. **Warning** (`lure_multiplier_low`): the strongest lure caps should leave the lure multiplier `(1 − meter_cap) / (1 + bar_cap)^BAR_EXPONENT` at or above the limit `min_ratio[medium] / min_ratio[super_hard]` = 0.75 / 1.75 = 0.4286, so no lure alone can turn a Super hard fish Easy. With the caps of the Lures table (0.5 and 0.6) the multiplier is 0.5 / 1.6^0.5 = 0.395, below the limit, so the warning fires for the caps (a lure at both caps at once is not planned); the starter spinner gives 0.667.

### F1. Effective challenge

`C_eff = challenge × challenge_mult × (1 − meter_reduction) / (1 + bar_size_bonus)^BAR_EXPONENT`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `challenge` | float | above 0 | Fish & Pool Data | The species challenge |
| `challenge_mult` | float | 1.0–1.24 | Fish & Pool Data | The quality tier's nudge |
| `meter_reduction` | float | 0 to below 1 (0 for No lure) | Lures | The lure's line shortening |
| `bar_size_bonus` | float | 0 or more | Lures | The lure's fish-bar widening |
| `C_eff` | float | above 0 | calculated | The effective challenge |

**Output Range:** above 0 and not clamped; the smallest starter value is 0.334 (a Normal Minnow with the spinner, 0.5 × 0.667) and the largest 2.728 (a Perfect Pike with no lure). **Examples:** Normal Pike with the spinner: 2.2 × 1.00 × 0.70 / 1.1^0.5 = 1.468. A Perfect Pike with the worm: 2.2 × 1.24 × 0.95 / 1.3^0.5 = 2.273. The lure multipliers at exponent 0.5 are worm 0.833, spinner 0.667 and glow bait 0.839. *Why 0.5:* treating the share of time in the bar as proportional to the overlap window (marker 0.10 plus the fish bar), a +30% bar gives Minnow ×1.225, Perch ×1.200 and Pike ×1.164, equivalent to exponents of 0.77, 0.69 and 0.58; the square root understates this by about 7% in ratio terms, well under one tier width (about 40%), and a larger marker is already counted in Gear's `markerGrip`, so a window-aware form would count it twice.

### F2. Ratio and tier lookup

`ratio = C_eff / P`  ·  `tier = the highest tier k with ratio ≥ min_ratio[k] − RATING_EPS`  ·  `margin = min over tiers k ≥ 1 of |ratio − min_ratio[k]|` (the 0 boundary of Easy is excluded)

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `P` | float | finite, above 0 (normally 1 or more) | Gear & Stat Engine | The player power |
| `min_ratio[k]` | float | 0, 0.75, 1.25, 1.75 | Fish & Pool Data | The tier floors, strictly increasing |
| `ratio` | float | 0 or more | calculated | Challenge over power |
| `margin` | float | 0 or more | calculated | The distance to the nearest non-zero boundary |

**Output Range:** every ratio has a tier because the first `min_ratio` is 0; the margin is at most 0.25 between Medium and Hard and has no upper limit above Super hard. **Example:** a Normal Pike with no lure at P = 1.710 gives ratio 1.2865, Hard, margin 0.0365; at exactly 1.75 the tier is Super hard with margin 0.

**Ratings at Normal quality** (tier and ratio; `*` marks a change of tier against No lure; P = 1.0, 1.303, 1.710 and 2.283 are the full tier-1 to tier-4 gear sets):

| Species and lure | P 1.0 | P 1.303 | P 1.710 | P 2.283 |
|---|---|---|---|---|
| Minnow, any lure | Easy 0.50 to 0.33 | Easy 0.38 to 0.26 | Easy 0.29 to 0.20 | Easy 0.22 to 0.15 |
| Perch, none | Medium 1.000 | Medium 0.768 | Easy 0.585 | Easy 0.438 |
| Perch, worm | Medium 0.833 | Easy* 0.640 | Easy 0.487 | Easy 0.365 |
| Perch, spinner | Easy* 0.667 | Easy* 0.512 | Easy 0.390 | Easy 0.292 |
| Perch, glow bait | Medium 0.839 | Easy* 0.644 | Easy 0.491 | Easy 0.368 |
| Pike, none | Super hard 2.200 | Hard 1.688 | Hard 1.287 | Medium 0.964 |
| Pike, worm | Super hard 1.833 | Hard 1.407 | Medium* 1.072 | Medium 0.803 |
| Pike, spinner | Hard* 1.468 | Medium* 1.127 | Medium* 0.859 | Easy* 0.643 |
| Pike, glow bait | Super hard 1.846 | Hard 1.417 | Medium* 1.080 | Medium 0.809 |

**What it shows:** at starter gear the spinner drops a Normal Pike one tier (Super hard to Hard) and the worm and glow bait drop none; no starter lure can make a Super hard fish Easy (it would need a multiplier of 0.4286 or less; the best is 0.667). The spinner can take a Normal Pike from Super hard to Medium for `P` between 1.175 and 1.257 (a starter set at levels 9 to 13 with the Angler XP & Level bonus, which replaced the provisional 0.02 per level in Gear amendment X1), a knife edge outside the Gear F6 grid (at level 10, P 1.2024, the ratio is 1.2211, margin 0.0289 inside Medium; at level 9, P 1.1849, it is 1.2392, margin 0.0108). The ratios in these tables are quoted to three decimals from the listed `P` (1.303, not Gear's exact 1.302799), so a last digit can differ by one from a calculation with Gear's exact values (for example Perch with no lure at P 1.303 is 0.7675, 0.7676 with the exact value); no tier changes. In the whole grid only Perch with no lure at P 1.303 is within 0.02 of a boundary (0.768, margin 0.0175). A lure only lowers the meters, so the Easy and Medium catchability allowance never gets worse for a given tier; but a lure can make a Pike Medium while the worm (allowance 0.303) and glow bait (0.34) leave the 40% rule unmet, which needs the mixed gear sets noted in Gear's Open Questions (a worm makes Pike Medium above P 1.466 and glow bait above 1.477).

### F3. Pool rating

`C_bar = Σ(w_i × C_eff,i) / Σ w_i` at Normal quality over the entries with `w_i > 0`  ·  pool ratio = `C_bar / P`  ·  hardest ratio = `max(C_eff,i) / P`  ·  the pool tier and the hardest tier come from F2  ·  `uncertain = pull_back_factor(hardest tier) > pull_back_factor(pool tier)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `w_i` | float | finite, 0 or more, at least one above 0 | caller | The fish table weight |
| `pull_back_factor(·)` | float | 0–2.5 | Fish & Pool Data | The factor of a tier |
| `uncertain` | bool | true or false | calculated | Shows the "?" |

**Output Range:** the pool ratio lies between the smallest and the largest fish ratio; the hardest tier is never below the pool tier. **Example:** deep_pool with the spinner at P 1.0: `C_bar` = (3 × 0.667 + 2 × 1.468) / 5 = 0.988, Medium; the hardest is Pike at 1.468, Hard, and 1.0 > 0, so `uncertain` is true.

Weighted mean challenge of the starter pools at Normal quality: silver_shoal 0.600, reed_pool 1.000, deep_pool 1.480, moonlit_pool 1.960. Pool tier (ratio), hardest tier and the "?":

| Pool | P 1.0 | P 1.303 | P 1.710 | P 2.283 |
|---|---|---|---|---|
| silver_shoal | Easy 0.600, hardest Medium | Easy 0.461, Medium | Easy 0.351, Easy | Easy 0.263, Easy |
| reed_pool | Medium 1.000, Medium | Medium 0.768, Medium | Easy 0.585, Easy | Easy 0.438, Easy |
| deep_pool | Hard 1.480, Super hard **?** | Medium 1.136, Hard **?** | Medium 0.866, Hard **?** | Easy 0.648, Medium |
| moonlit_pool | Super hard 1.960, Super hard | Hard 1.504, Hard | Medium 1.146, Hard **?** | Medium 0.859, Medium |

So 4 of the 16 cells show a "?" (the earlier rule "hardest tier above pool tier" would have shown 7, including Easy pools holding a Medium fish where Easy and Medium both have no pull-back).

### F4. A rating for every lure

`results[i] = F3(table, effects[i], P)` for each lure effect set in the order given (the caller puts No lure first); an optional `shift[i] = rank(tier[i]) − rank(tier[0])`.

**Variables:** the fish table, the list of lure effect sets and `P` as above; `results` (a list of the same length, each with the range of F3); `shift` (an integer, 0 or negative for these lures). **Example:** deep_pool at P 1.0 with None, worm, spinner and glow bait gives Hard, Medium, Medium, Medium (shifts 0, −1, −1, −1).

| Pool, P | None | Worm | Spinner | Glow bait |
|---|---|---|---|---|
| deep, 1.0 | Hard 1.480 / Super hard **?** | Medium 1.233 / Super hard **?** | Medium 0.988 / Hard **?** | Medium 1.242 / Super hard **?** |
| deep, 1.303 | Medium 1.136 / Hard **?** | Medium 0.946 / Hard **?** | Medium 0.758 / Medium | Medium 0.953 / Hard **?** |
| moonlit, 1.0 | Super hard 1.960 / Super hard | Hard 1.633 / Super hard **?** | Hard 1.308 / Hard | Hard 1.645 / Super hard **?** |
| moonlit, 1.303 | Hard 1.504 / Hard | Hard 1.253 / Hard | Medium 1.004 / Medium | Hard 1.262 / Hard |

The worm and glow bait can drop the deep pool from Hard to Medium at P 1.0 while its Pike stays Super hard, which would mislead if only the pool rating were shown; so the picker shows the hardest tier and the "?" for every lure. The knife edges here come from averaging and shift with the exponent: deep pool P 1.0 with glow bait 1.2421 (margin 0.008); deep P 1.303 with the spinner 0.7581 (0.008); moonlit P 1.303 with the worm 1.2533 (0.003), which becomes Medium at exponent 0.6.

## Edge Cases

**Inputs**
- **If the Fish & Pool Data table is not Ready**: every call returns `not_ready`.
- **If a species or quality id is unknown** (including one species in a fish table): `unknown_id` and no rating; the whole call fails.
- **If the power is not a finite number above 0**: `invalid_power`. A power below 1 (not produced by Gear, but allowed here) is accepted and gives higher ratios.
- **If a lure effect is not finite, `meter_reduction` is negative or 1 or more, or `bar_size_bonus` is negative**: `invalid_lure`.
- **If the fish table is empty, has a negative or non-finite weight, or has no weight above 0**: `empty_table`. A species twice in a table is `duplicate_species`.
- **If a fish has a weight of 0**: it is ignored; it counts neither in the average nor as the hardest fish.
- **If the weights are not whole numbers or have very different sizes**: they are used as given (relative weights).
- **If the constants are wrong**: the load fails with `invalid_constants` and nothing runs.

**The ratio and the tier**
- **If the ratio equals a boundary** (within `RATING_EPS`): it belongs to the higher tier; so exactly 0.75 is Medium, 1.25 Hard and 1.75 Super hard.
- **If the ratio is 0 or tiny**: it is Easy; the margin ignores the 0 boundary.
- **If a lure's effects are extreme** (a meter cut near 1): the effective challenge approaches 0 and the rating is Easy; no clamp is applied (the Lures table caps the cut at 0.5).
- **If the hooked fish's quality is higher than Normal**: its rating can be a tier above the pool's rating shown earlier (a Perfect fish is up to 24% harder).
- **If a lure's quality bonus is high**: the rating does not change; the bonus affects what is rolled, not how hard a given fish is.

**Pools**
- **If the pool tier is one that no fish in the pool occupies** (it is an average): it is shown as the pool tier; the "?" and the hardest tier tell the rest.
- **If the pool's hardest fish pulls back no harder than the pool's tier says**: no "?" is shown, even when the hardest tier is higher (Easy against Medium).
- **If the same pool is rated with several lures**: each gets its own pool tier, hardest tier and "?"; the picker shows the hardest tier and "?" with each, because an average can drop while the hardest fish does not.
- **If the weights differ between the entry prompt and the picker** (the pool's raw weights against luck-adjusted ones): the ratings and the "?" can differ; the callers pass the same weights to both (Open Questions).
- **If the player's gear or level changes while a prompt is open**: the rating is recalculated by the caller with the new power; this system keeps nothing.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Fish & Pool Data | Hard | Species challenge, quality challenge multiplier, the rating tiers (`min_ratio`, `pull_back_factor`) | Designed (matches its F5 and rating tiers) |
| Gear & Stat Engine | Hard | The player power `P`, passed in (produced by `compute` with the equipped ids and the level) | Designed (matches its rule 8) |
| Lures | Indirect | A lure's `meter_reduction` and `bar_size_bonus`, passed in as arguments, so there is no dependency on the table | Designed (resolves Lures' Open Question 2) |
| Angler XP & Level | None | The level reaches this system only through `P` (the index row that listed it was corrected) | Designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Pool Interaction & Entry | Hard | `rate_pool` for the entry prompt, with the "?" | Not designed |
| Lure Picker & Catch Result | Hard | `rate_pool_for_lures`, with the hardest tier and "?" for each lure | Not designed |
| Catch Roller | Hard | `rate_fish` for the catch plan, with the chosen lure | Not designed |
| Fishing Duel | Indirect | The plan's rating tier, for the pull-back factor | Not designed |
| Angler XP & Level | Indirect (through the Duel) | The tier id, which the Duel turns into the rating XP multiplier and passes on as a number | Designed (amendment X7) |
| HUD & Interaction Prompt | Indirect | The tier name and colour (from Fish & Pool Data) | Not designed |

**Systems index.** `design/gdd/systems-index.md` lists this system's dependencies as Fish & Pool Data, Gear & Stat Engine and Angler XP & Level. **Angler XP & Level should be dropped** (applied: the index row now lists only Fish & Pool Data and Gear & Stat Engine; the level is part of the power `P` that Gear produces, so this system needs no direct dependency on it); Pool Interaction & Entry, Catch Roller and Lure Picker & Catch Result already list this system as a dependency. Because the downstream GDDs do not exist yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing. It supplies the tier id; the screens draw it with the name and colour from Fish & Pool Data:

- **The rating badge**: the tier's word (Easy, Medium, Hard, Super hard) always shown with its colour (green, yellow, orange, red), never colour alone.
- **The "?" mark** next to a pool's rating (a small, clearly separate symbol, with a text alternative such as "a harder fish can bite").
- **In the lure picker**, one rating (with its hardest tier and "?") per lure, so the player can compare.
- **Audio.** None.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production.

## Game Feel

- **Honest, never a gate.** The rating is a plain warning about what to expect; any pool can be entered, and a harder one is a dare, not a wall.
- **Gear and level visibly pay off.** As the player buys gear and levels up, the same pool reads one tier easier, which is the loop of "turn Super hard into Medium".
- **A lure is a visible choice.** The picker shows how much each lure would help, so choosing one feels informed; the spinner is the lure that moves a Pike down a tier.
- **A pool's rating is an average, and says so.** The "?" appears only when a fish in the pool can pull back harder than the rating suggests, so it is rare enough to be believed.
- **The rating can be a tier off for the fish that bites**: a Perfect fish is a tier harder, and the pool is rated at Normal quality; the result card and the duel badge show the hooked fish's own rating.

## UI Requirements

None of its own: this system has no screen. It supplies a tier (and, for a pool, the hardest tier and the "?") to the entry prompt (HUD & Interaction Prompt and Pool Interaction & Entry), the lure picker (one rating per lure) and the duel badge. The word and the colour are always shown together, and the "?" has a text alternative. The layout and the flows belong to those systems' UX specs; no UX flag is raised here.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/fish-and-pool-data.md` | Species challenge, quality `challenge_mult`, the rating tiers (`min_ratio`, `pull_back_factor`, names and colours), F3 (the 40% rule) and F5 (the starter-intent check) | Reads |
| `design/gdd/gear-stat-engine.md` | Rule 8 and F3 (player power `P`), F6 (the ratings table, mixed-set gap), the starter power 1.0 | Is given |
| `design/gdd/lures.md` | The lure effects (`meter_reduction`, `bar_size_bonus`), the caps, and Open Question 2 (the rating with a lure, resolved here) | Is given |
| `design/gdd/inventory-currency.md` | None directly; the equipped ids that Gear's `compute` needs come from it | Related |
| `design/gdd/systems-index.md` | Row 11 and the dependents of this system | Source |
| `PLAN.md` | §6.1 and §6.2 (the ratio, the tiers, what the player sees), §7.3 (the picker shows the rating with each lure) | Source |

Registry entries owned by this system (added in the registry step): `bar_exponent` and `rating_eps`, which the Gear checks and tests depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = headless gdUnit4 test of the pure functions with the tables injected, no scene (blocking); **[Integration]** = a test that loads the real Fish & Pool Data file or the real Gear `compute`, or a documented playtest (blocking); **[Config/Data]** = static or smoke check (advisory). Criteria marked *provisional* depend on a GDD that does not exist yet and are reported as skipped, never passed vacuously.

**Fixtures.** **STARTER** is the Fish & Pool Data table: species minnow 0.5, perch 1.0, pike 2.2; qualities normal 1.0, fine 1.08, excellent 1.16, perfect 1.24; tiers easy 0, medium 0.75, hard 1.25, super_hard 1.75 with `pull_back_factor` 0 / 0 / 1.0 / 2.5; pools as ordered lists silver_shoal = [minnow 8, perch 2], reed_pool = [perch 1], deep_pool = [perch 3, pike 2], moonlit_pool = [pike 4, perch 1]. **CONSTANTS** = `BAR_EXPONENT` 0.5, `RATING_EPS` 1e-9. **CAPS** = meter cap 0.5, bar cap 0.6. Lure effect sets as (`meter_reduction`, `bar_size_bonus`): NONE (0, 0), WORM (0.05, 0.30), SPINNER (0.30, 0.10), GLOW (0.10, 0.15). **P4** = 1.0, 1.303, 1.710, 2.283 (the listed values); **GEARP** = 1.000000, 1.302799, 1.710375, 2.282699 (Gear's exact full-set values). **EDGE(c)** is a test-only species with challenge `c` added to STARTER, which gives exact boundary ratios without float noise. Negative tests start from `rate_fish(perch, normal, NONE, 1.0)` (Medium, ratio 1.0000) and change only what they name.

**Test vocabulary** (the storage ADR may rename it): `load(tables, constants, caps)` returns `ok`, `code`, `state`, `warnings`; `rate_fish(species, quality, effects, P)` returns `ok`, `tier`, `ratio`, `margin`; `rate_pool(table, effects, P)` returns `ok`, `tier`, `ratio`, `hardest_tier`, `uncertain` (and the margin and hardest ratio); `rate_pool_for_lures(table, effects_list, P)` returns `ok` and `results` (each with its shift against the first); a failed call returns `ok` false, `code`, `subject` and no rating fields. **Tolerances:** tiers, codes and booleans exactly; a reference value computed in the test within 1e-9; values quoted to 4 decimals within 1e-4; boundary criteria that name a distance (1e-10, 1e-8) compare the margin within 1e-12; a ratio exactly `RATING_EPS` from a boundary is never asserted (float-ambiguous).

**A. Constants and load rules (rule 1; Formulas)**
- **AC-01 [Unit]** Given a new instance, or an Invalid or not-Ready Fish & Pool Data table, `rate_fish(perch, normal, NONE, 1.0)`, `rate_pool(reed_pool, NONE, 1.0)` and `rate_pool_for_lures(reed_pool, [NONE], 1.0)` each return `ok` false, code `not_ready`, and no tier or ratio. After a successful `load` the same three calls return `ok` true.
- **AC-02 [Unit]** `load(STARTER, CONSTANTS, CAPS)` returns `ok` true and Ready, with exactly one `lure_multiplier_low` warning reporting multiplier 0.3953 (= 0.5 / 1.6^0.5) and limit 0.4286 (= 0.75 / 1.75). The warning does not fail the load: the calls of AC-01 then answer.
- **AC-03 [Unit]** `lure_multiplier_low` for (meter cap, bar cap, exponent): (0.30, 0.10, 0.5), the starter spinner, 0.6674, no warning; (0.5, 0.36, 0.5) 0.4287, no; (0.5, 0.37, 0.5) 0.4272, yes; (0.5, 0.6, 0.3) 0.4342, no; (0.5, 0.6, 1.0) 0.3125, yes. The limit comes from the data: with `min_ratio` medium 0.80 and super_hard 1.60 (limit 0.5), caps (0.5, 0.1) give 0.4767 and warn.
- **AC-04 [Unit]** `BAR_EXPONENT` 0.1, 0.3, 0.5 and 1.0 return `ok` true (the safe range 0.3 to 1.0 is a guide; no warning is defined below it). Each of 0, −0.5, 1.0000001, 2, NaN, +inf, −inf, `"0.5"`, `null` and a removed key returns `ok` false with code `invalid_constants`, and afterwards `rate_fish` returns `not_ready`.
- **AC-05 [Unit]** `RATING_EPS` 1e-12, 1e-9 and 9.9e-7 load; each of 0, −1e-9, 1e-6 (the limit is exclusive), 1e-5, NaN, +inf, `"1e-9"`, `null` and a removed key returns `invalid_constants`. Both constants invalid in one load returns `invalid_constants` and no rating.

**B. Effective challenge, F1** (at P 1.0 the ratio equals `C_eff`; tolerance 1e-9 against a test-computed reference unless a decimal count is given)
- **AC-06 [Unit]** The worked examples at P 1.0: Normal Pike with SPINNER 1.4683 (2.2 × 1.00 × 0.70 / 1.1^0.5); Perfect Pike with WORM 2.2730 (2.2 × 1.24 × 0.95 / 1.3^0.5); Normal Minnow with WORM 0.4166; Perfect Pike with NONE 2.728 exactly.
- **AC-07 [Unit]** The lure multipliers: a Normal Perch at P 1.0 gives NONE 1.0000, WORM 0.8332, SPINNER 0.6674, GLOW 0.8393. Any species at any quality gives `ratio = challenge × mult × multiplier`.
- **AC-08 [Unit]** Qualities and no lure: Pike at P 1.0 with NONE gives 2.2, 2.376, 2.552 and 2.728 for normal, fine, excellent and perfect. For all 12 species-quality pairs with NONE the ratio equals `challenge × challenge_mult` within 1e-12, with no lure term.
- **AC-09 [Unit]** Over all 48 combinations (3 species × 4 qualities × 4 lures) at P 1.0, the smallest ratio is Normal Minnow with SPINNER = 0.3337 and the largest is Perfect Pike with NONE = 2.728.
- **AC-10 [Unit]** `BAR_EXPONENT` is read from the data. Normal Pike SPINNER and Perfect Pike WORM at P 1.0: exponent 0.3: 1.4966 and 2.3954; exponent 0.6: 1.4544 and 2.2141; exponent 1.0: 1.4000 and 1.9935 (the spinner is exactly 2.2 × 0.7 / 1.1). A meter-only lure (0.30, 0) gives 1.54 at every exponent, and a bar-only lure (0, 0.10) gives 2.0976 at exponent 0.5.
- **AC-11 [Unit]** No clamp and no floor: a Normal Minnow with (0.9999, 0) gives ratio 5.0e-5 and Easy; a Minnow with both caps (0.5, 0.6) gives 0.1976; the Catch Roller's 3 m start-meter floor is not applied.

**C. Ratio, tier and margin, F2**
- **AC-12 [Unit]** Exact boundaries at P 1.0 with NONE: EDGE(0.75) is Medium, EDGE(1.25) Hard and EDGE(1.75) Super hard, each with margin 0.
- **AC-13 [Unit]** Just below and above, EDGE(c) at P 1.0: 0.75 − 1e-10 is Medium and 0.75 − 1e-8 is Easy (margin 1e-8); 0.75 + 1e-8 is Medium; 1.25 − 1e-10 is Hard, 1.25 − 1e-8 is Medium, 1.25 + 1e-8 is Hard; 1.75 − 1e-10 is Super hard, 1.75 − 1e-8 is Hard, 1.75 + 1e-8 is Super hard.
- **AC-14 [Unit]** `RATING_EPS` comes from the data: EDGE(0.75 − 5e-8) is Medium with `RATING_EPS` 1e-7 and Easy with 1e-9; EDGE(0.75 − 1e-10) is Easy with `RATING_EPS` 1e-12.
- **AC-15 [Unit]** Float noise cannot flip a tie: Perch NONE at P = 4/3 is Medium; Pike NONE at P = 2.2/1.75 is Super hard; Pike NONE at P = 2.2/1.25 = 1.76 is Hard; each with a margin below 1e-9.
- **AC-16 [Unit]** The 0 boundary is excluded: EDGE(1e-9) at P 1.0 is Easy with margin 0.75 (within 1e-8), not 1e-9; Minnow NONE at P 1.0 gives 0.5000, margin 0.2500; Perfect Pike NONE gives 2.728, Super hard, margin 0.9780 (no upper limit above Super hard); Pike NONE at P 1.710 gives 1.2865, Hard, margin 0.0365.
- **AC-17 [Unit]** The 9-row × 4-column ratings table, Normal quality, P4. Tiers at P 1.0 / 1.303 / 1.710 / 2.283 (E Easy, M Medium, H Hard, S Super hard): Minnow, every lure: E E E E; Perch NONE: M M E E; Perch WORM: M E E E; Perch SPINNER: E E E E; Perch GLOW: M E E E; Pike NONE: S H H M; Pike WORM: S H M M; Pike SPINNER: H M M E; Pike GLOW: S H M M. The tier changes marked `*` against NONE equal the GDD's marked cells exactly (15 of 36, none in the Minnow row). Recomputing with GEARP gives the same 36 tiers.
- **AC-18 [Unit]** Ratios of the same table at P4 (4 decimals; Minnow equals 0.5 × the Perch row to 1e-12): Perch NONE 1.0000, 0.7675, 0.5848, 0.4380; WORM 0.8332, 0.6395, 0.4873, 0.3650; SPINNER 0.6674, 0.5122, 0.3903, 0.2923; GLOW 0.8393, 0.6441, 0.4908, 0.3676; Pike NONE 2.2000, 1.6884, 1.2865, 0.9636; WORM 1.8331, 1.4068, 1.0720, 0.8029; SPINNER 1.4683, 1.1269, 0.8587, 0.6432; GLOW 1.8464, 1.4170, 1.0797, 0.8087. With GEARP the ratios differ by at most 3e-4.
- **AC-19 [Unit]** Knife-edge margins (within 1e-4): Perch NONE at 1.303 gives 0.7675, Medium, margin 0.0175; at GEARP 1.302799 it gives 0.7676, margin 0.0176 (matching Gear's AC-03); Perfect Pike WORM at 1.303 gives 1.7444, Hard, margin 0.0056; at 1.302799 it gives 1.7447, margin 0.0053; Perfect Perch NONE at 1.0 gives 1.2400, Medium, margin 0.0100.
- **AC-20 [Unit]** The spinner two-tier window, Pike Normal: P 1.17: NONE Super hard 1.8803, SPINNER Hard 1.2550 (margin 0.0050); P 1.175: SPINNER 1.2496, Medium (margin 0.0004); P 1.18: NONE 1.8644 Super hard, SPINNER 1.2443 Medium (margin 0.0057), a drop of two ranks; P 1.257: NONE 1.7502 Super hard, SPINNER 1.1681 Medium; P 1.258: NONE 1.7488 Hard, a drop of one rank.

**D. Pool rating, F3**
- **AC-21 [Unit]** `rate_pool` with NONE at P 1.0 gives ratio, pool tier and hardest tier: silver_shoal 0.6000 Easy, Medium; reed_pool 1.0000 Medium, Medium; deep_pool 1.4800 Hard, Super hard; moonlit_pool 1.9600 Super hard, Super hard.
- **AC-22 [Unit]** The 4 × 4 grid, NONE, at P4: pool tier / hardest tier / `uncertain` at P 1.0, 1.303, 1.710, 2.283: silver: E/M/no, E/M/no, E/E/no, E/E/no; reed: M/M/no, M/M/no, E/E/no, E/E/no; deep: H/S/**?**, M/H/**?**, M/H/**?**, E/M/no; moonlit: S/S/no, H/H/no, M/H/**?**, M/M/no. Exactly 4 of the 16 cells have `uncertain` true; three cells have a hardest tier above the pool tier but `uncertain` false (silver at 1.0, silver at 1.303 and deep at 2.283).
- **AC-23 [Unit]** The pool ratios of AC-22 (4 decimals) at P 1.0 / 1.303 / 1.710 / 2.283: silver 0.6000, 0.4605, 0.3509, 0.2628; reed 1.0000, 0.7675, 0.5848, 0.4380; deep 1.4800, 1.1358, 0.8655, 0.6483; moonlit 1.9600, 1.5042, 1.1462, 0.8585.
- **AC-24 [Unit]** `uncertain` is a strict "greater than" on the pull-back factors, read from the data: equal factors give false (an Easy pool with a Medium hardest, a Hard pool with a Hard hardest); a Medium pool with a Hard hardest gives true (0 against 1.0); a Hard pool with a Super hard hardest gives true (1.0 against 2.5). With the injected `pull_back_factor[medium]` = 0.5, silver_shoal at P 1.0 flips to true (Easy 0 against Medium 0.5).
- **AC-25 [Unit]** Weight 0 is ignored (it counts neither in the average nor as the hardest): [perch 3, pike 0] at P 1.0 gives ratio 1.0000, Medium and Medium, `uncertain` false; [minnow 8, perch 2, pike 0] equals silver_shoal in every field; a table with only perch positive equals reed_pool. A weight-0 entry with an unknown species is still `unknown_id`, and a weight-0 duplicate is still `duplicate_species`.
- **AC-26 [Unit]** Weights are relative and used as given: [minnow 0.5, perch 0.5] at P 1.0 gives ratio 0.75 exactly and Medium (boundary); silver as [8, 2], [0.8, 0.2] and [800, 200] gives equal ratios within 1e-9 and equal tiers; [minnow 1e6, pike 1] gives 0.5000017, Easy, hardest Super hard, `uncertain` true.
- **AC-27 [Unit]** Every permutation of silver, deep and moonlit gives the same tier, hardest tier and `uncertain`, and a ratio within 1e-9 of the other permutations.
- **AC-28 [Unit]** `duplicate_species`: [perch 3, perch 2] and [minnow 8, perch 2, minnow 1] return `ok` false with code `duplicate_species` (also from `rate_pool_for_lures`), with no ratio or tier; `Perch` against `perch` is `unknown_id`, not a duplicate.
- **AC-29 [Unit]** `unknown_id` fails the whole call: [minnow 8, ghost 2] returns `ok` false, code `unknown_id`, `subject` ghost, and no tier, ratio or partial value; the same for [ghost 1] alone, ghost as the third entry, and `Perch`, `""`, `null` and the number 5 as species; also from `rate_pool_for_lures`.
- **AC-30 [Unit]** `empty_table`: [], a null table, [perch 0, pike 0], a weight of −1, NaN, +inf, the text `"2"`, `null` or a removed weight each return `empty_table`; [perch 0.0000001] and [perch 1, pike 0] return `ok` true.
- **AC-31 [Unit, property]** Over all 4 pools × 4 lures × P4 (64 cases) the pool ratio lies within [the smallest fish ratio, the largest fish ratio] and the hardest tier's rank is at least the pool tier's rank.

**E. Per-lure ratings, F4**
- **AC-32 [Unit]** `rate_pool_for_lures(deep_pool, [NONE, WORM, SPINNER, GLOW], 1.0)` returns 4 results in that order: NONE Hard 1.4800, hardest Super hard, `uncertain` true; WORM Medium 1.2331, Super hard, true; SPINNER Medium 0.9878, Hard, true; GLOW Medium 1.2421, Super hard, true. The rank shifts against index 0 are 0, −1, −1, −1.
- **AC-33 [Unit]** The other three rows of the GDD table (NONE / WORM / SPINNER / GLOW): deep at 1.303: ratios 1.1358, 0.9464, 0.7581, 0.9533, all Medium, hardest Hard, Hard, Medium, Hard, `uncertain` true, true, false, true; moonlit at 1.0: 1.9600 Super hard, 1.6331 Hard, 1.3082 Hard, 1.6449 Hard, hardest Super hard, Super hard, Hard, Super hard, `uncertain` false, true, false, true; moonlit at 1.303: 1.5042 Hard, 1.2533 Hard, 1.0040 Medium, 1.2624 Hard, hardest Hard, Hard, Medium, Hard, `uncertain` false in all four.
- **AC-34 [Unit]** Order and equivalence: the list [GLOW, NONE, SPINNER, WORM] returns results in that order; `results[i]` equals `rate_pool(table, effects[i], P)` in every field with exact equality; a one-element list equals `rate_pool`; for every pool and P the pool ratio with a lure equals the NONE ratio times the lure multiplier of AC-07 within 1e-9.
- **AC-35 [Unit]** Knife edges and the exponent: deep at 1.0 with GLOW is Medium (1.2421), not Hard; moonlit at 1.303 with WORM is Hard (1.2533); with `BAR_EXPONENT` 0.6, moonlit at 1.303 with WORM is Medium 1.2209, hardest Hard (1.3704), `uncertain` true, and deep at 1.303 with SPINNER stays Medium (0.7509); [pike 1] at P 1.18 with [NONE, SPINNER] gives Super hard then Medium, shift −2.

**F. Input checks (rule 10)**
- **AC-36 [Unit]** `invalid_power`: from the base, P as NaN, +inf, −inf, 0, −0.0, −1, `"1.0"` or `null` returns `ok` false with `invalid_power` and no rating (also from `rate_pool` and `rate_pool_for_lures`); a P so small that the ratio is not finite (5e-324) is also `invalid_power`. P 0.5 and 0.9999999 are accepted: at 0.5 Minnow gives 1.0000 Medium, Perch 2.0000 Super hard, Pike 4.4000 Super hard (margin 2.65); a P below 1 is not rewritten.
- **AC-37 [Unit]** `invalid_lure`: `meter_reduction` of −0.01, 1, 1.0000001, 5, NaN, +inf, −inf, `"0.05"` or `null` returns `invalid_lure`; `bar_size_bonus` of −0.1, −1e-9, NaN, +inf, `"0.3"` or `null` returns `invalid_lure`; a missing key, a boolean value and an empty list of lure sets are `invalid_lure`; an extra key (`quality_bonus`) is ignored. 0, 0.5, 0.9999999 (meter) and 0, 5.0 (bar) are accepted. One invalid set among four valid ones in `rate_pool_for_lures` fails the whole call with no partial results.
- **AC-38 [Unit]** `rate_fish` with species `ghost`, `Pike`, `""`, `null` or 5, or with quality `ghost`, `Normal` or `""`, returns `ok` false, code `unknown_id` and a `subject` naming the id; the state stays Ready, a repeated call gives the same result, and nothing is defaulted. With several problems at once the order is `not_ready`, `invalid_power`, `invalid_lure`, `unknown_id`, `duplicate_species`, `empty_table` (for example an unknown id with an invalid power returns `invalid_power`).

**G. Purity and independence (rules 1, 9)**
- **AC-39 [Unit]** No state: 1000 identical calls give identical results; the sequence deep, silver, a failing call, deep gives identical deep results; afterwards the table list, the effect sets and the constants are deep-equal to their snapshots; two fish with the same species, quality, lure and P always return the same rating.
- **AC-40 [Config/Data, review item]** The three functions take only P, species and quality or the fish table, and the lure effect sets; they take no hat, size, level, lure quality bonus, rolled length, position, region or time; the rating source has no reference to Inventory, Gear `compute`, Angler XP or the Catch Roller; no 3 m floor is applied (AC-11).

**H. Consistency (rules 5, 6; Edge Cases)**
- **AC-41 [Unit]** The roller's value equals the picker's: for 3 species × 4 lures × P4, `rate_fish(species, normal, lure)` has the same tier and ratio (1e-12) as the single-species pool from `rate_pool_for_lures`; for every STARTER pool the pool ratio equals the weighted mean of the `rate_fish` Normal ratios (1e-9) and the hardest tier equals the maximum of the `rate_fish` tiers over the entries with weight above 0.
- **AC-42 [Unit]** A higher quality lifts the tier: silver_shoal at 1.303 is Easy (0.4605) while a hooked Perfect Perch with NONE is Medium (0.9517); reed_pool at an injected P 1.5 is Easy (0.6667), the Normal Perch is Easy (0.6667) and the Perfect Perch is Medium (0.8267); at P 1.710 the Perfect Perch (0.7251) stays Easy, so there is no lift. `rate_pool` takes no quality: pools are always rated at Normal.

**I. Cross-system contracts**
- **AC-43 [Integration, provisional]** Pool Interaction: the entry prompt for deep_pool at P 1.0 shows "Hard" in the tier colour from Fish & Pool Data, plus "?"; silver_shoal at P 1.0 shows "Easy" with no "?"; a Super hard pool (moonlit at 1.0) can still be entered, because the rating never blocks.
- **AC-44 [Integration, provisional]** Lure Picker: for deep_pool at 1.0 the four rows show the AC-32 pool tier, hardest tier and "?" for NONE, WORM, SPINNER and GLOW, and the picker passes the same weights as the entry prompt.
- **AC-45 [Integration, provisional]** Catch Roller and Fishing Duel: the roller passes the chosen lure effects; the plan's `rate_fish` equals the direct call for the same inputs; the Duel's pull-back factor is read by tier id (Easy 0, Medium 0, Hard 1.0, Super hard 2.5; Pike NONE at 1.0 gives 2.5, Perch SPINNER at 1.0 gives 0).
- **AC-46 [Integration, provisional]** Angler XP & Level: the tier id from `rate_fish` is the key for the XP multiplier in Fish & Pool Data; the reward itself is defined by Angler XP & Level F1 and asserted in its AC-07 and AC-23, not here.
- **AC-47 [Integration]** The real Fish & Pool Data file is loaded with no Inventory, Scene Flow or Gear node present and the calls answer; with the real Gear `compute` for SET1 to SET4 at level 1, Pike NONE gives Super hard 2.2000, Hard 1.6887, Hard 1.2863 and Medium 0.9638. The Fish & Pool Data table is this system's only boot dependency.

**Provisional coverage.** AC-43 to AC-46 depend on GDDs that do not exist yet. **Not testable as written:** a ratio exactly `RATING_EPS` from a boundary (float-ambiguous), and how the tiers feel in play (balance is checked in Gear's F6 and by playtest).

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | **Applied.** Systems index: Angler XP & Level was dropped from this system's dependencies (the level is part of `P`); row 11 lists Fish & Pool Data and Gear & Stat Engine only | Systems index | Done |
| 2 | Which weights the entry prompt and the lure picker pass for a pool (the pool type's raw table, or the Catch Roller's luck-adjusted weights with pool size and hat): they must pass the same ones so the ratings and the "?" agree | Catch Roller and Pool Interaction GDDs | When they are designed |
| 3 | **The "?" rule was refined from the user's wording** ("a harder one can bite") to "the hardest fish's pull-back factor is above the pool tier's", which shows it on 4 of 16 starter cells instead of 7; confirm it reads well in play | Playtest | After the first playable |
| 4 | The lure's meter cut is applied across the whole challenge, which overstates the spinner for Pike (even at 3 m a Super hard Pike needs 63% of the time in the bar); a spinner can take a Normal Pike two tiers (Super hard to Medium) for a starter set at levels 10 to 13, with margin 0.0057; revisit the exponent or the meter term after a duel prototype | Fishing Duel prototype, then this GDD | After the prototype |
| 5 | A rating can say Medium while the 40% catchability rule is not met (worm or glow bait with a Pike, mixed gear sets); this system is lure-blind to that rule | Gear Open Question 6, balance pass | When they are designed |
| 6 | The pool is rated at Normal quality; the hooked fish can be a tier harder; decide how the result card and the duel badge explain it | Lure Picker & Catch Result and Duel GDDs | When they are designed |
| 7 | How the three functions are exposed (a static helper or an autoload) and the shape of `load` and the results, including where the lure caps for the multiplier warning come from | ADR (`/architecture-decision`) | Architecture phase |
| 8 | Scene Flow's Boot condition for the Fish & Pool Data table (its shared amendment) | Scene Flow GDD amendment | Before Scene Flow is implemented |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: `BAR_EXPONENT` and `RATING_EPS` under Formulas are the knobs, each with its range.
