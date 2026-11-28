# Lures

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Lures defines the consumable baits a player picks before each cast: a small read-only table of lures, each with a name, a price and three effects (shorter line, better quality chance, wider fish bar), plus the always-available "No lure" choice. The three starter lures each lean on one effect (worm for the bar, spinner for the line, glow bait for quality), so the choice at the picker is a real decision. The Catch Roller applies the effects, the Inventory counts the lures, the Shop sells them and the picker shows them; a lure is spent when the cast is confirmed, even if the fish escapes.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

Lures defines the consumable baits a player chooses before every cast. It is a small read-only table: each lure has a name, a price in coins and three effects, which are how much it shortens the line the player must reel in, how much it raises the chance of a higher-quality fish, and how much it widens the fish bar in the duel. It also defines the built-in "No lure" choice, which has no effects and is always available, so a player with no coins and no lures can always fish. The three starter lures each lean on a different effect, so choosing one is a real decision about which fish and which pool it is worth spending on. A lure is spent when the player confirms the cast, even if the fish gets away. This system only defines what a lure is and what its effects mean; the Catch Roller applies the effects, the Inventory holds how many the player owns, the Shop sells them, and the lure picker shows them.

## Detailed Design

### Core Rules

**1. Data only.** This system holds a table and answers lookups. It does not count how many lures the player owns, does not spend one, and does not apply an effect to a catch. The table is loaded once at boot, validated (rule 9) and never changed while the game runs.

**2. Identifiers.** Every lure has an `id`: lowercase letters, digits and underscores, starting with a letter, unique in the table. The id is what the Inventory and the save store (a count per lure id), so an id is **never renamed, reused or removed** once the game has shipped with it; the `name` is display text and may change. New lures are added as new rows at the end; lookups that list the lures return them in file order, and that order is the order the picker and the Shop show them. The id `no_lure` is reserved (rule 5) and cannot be used for a row.

**3. The lure row.** A lure has these fields:

| Field | Meaning |
|---|---|
| `id`, `name` | Identity and display name |
| `blurb` | One short phrase shown in the picker under the name (what the lure is for), at most `BLURB_MAX` characters |
| `meter_reduction` | The fraction by which the lure lowers the fish's start meters (0.10 means 10% shorter). It combines with the Line's reduction by multiplication, in the Catch Roller's formula |
| `quality_bonus` | The amount added to the chance of a higher-quality catch, as a fraction of the roll (0.05 means 5 percentage points). The Catch Roller owns the quality roll and how this is used |
| `bar_size_bonus` | The fraction by which the lure widens the fish bar (0.10 means 10% wider), applied before the bar cap of Fish & Pool Data (`BAR_SIZE_MAX`, the registry constant `bar_size_max`) |
| `price` | What the Shop charges for one lure, in coins, a whole number from 1 to `LURE_PRICE_MAX` |

All three effects are 0 or more, so a lure never makes a fish harder. A lure cannot be sold back; it has no sell price.

**4. The starter roster has a flavour each.** The exact numbers are in Formulas; the intent is fixed here:

| id | Intent | Mostly helps with |
|---|---|---|
| `worm` | The cheap everyday lure. The widest fish bar for the lowest price, with little else | Following the fish: a wider bar is easier to stay on, and it suits Easy and Medium fights |
| `spinner` | The lure for long lines. The biggest cut to the start meters | Big fish and the 30 s timer: it shortens the time spent reeling, which matters most for Pike |
| `glow_bait` | The profit lure. The biggest quality bonus, at the highest price | Selling and the Fishdex: more Fine to Perfect fish, which are worth more but have a smaller bar |

Each lure is the best of the three at one effect and ahead of the others at that effect only; a lure that is no better than another one at any effect while costing the same or more would never be bought (rule 9, check V6).

**5. "No lure".** The choice "No lure" is not a table row. It is a built-in choice with the reserved id `no_lure`, whose effects are all 0 and whose price is 0. The lookup of a lure's effects accepts a real lure id or `no_lure`, so a caller never needs a special case for it. "No lure" is always allowed, with no cost and no count.

**6. Effects are inputs, not outcomes.** This system defines what each field means; the formulas that turn them into start meters, a fish bar and a quality chance belong to the Catch Roller (and the rating shown for each lure to the Difficulty Rating). Those systems receive a lure's three numbers as plain arguments, so they need no knowledge of this table's layout.

**7. Spending.** A lure is spent when the player confirms the lure picker and the cast is made, even if the fish escapes; backing out of the picker spends nothing (Scene Flow, rules 4 and 5). This system does not perform the spend: the Inventory removes one from the count of the chosen id, and does nothing for `no_lure`.

**8. Lookups.** The system exposes read-only lookups: a lure by id (real lure ids only; `no_lure` is not a lure and returns `unknown_id`); the effects of a lure id or of `no_lure` (three numbers); all lures in file order; the price of a lure id or of `no_lure` (which is 0). An id that does not exist is an error result (`unknown_id`, naming the id), never a default lure. Lookups return copies, so a caller cannot change the table.

**9. Validation.** After the table is read, one ordered validation runs and **collects every failure**:

- **V0** The table exists and is a list of records.
- **V1** Every id matches the id pattern, is unique, is not `no_lure`, and every `name` is non-empty (at least one character that is not white space) and unique in the table (compared exactly).
- **V2** Every effect is a finite number in its range (Formulas): `meter_reduction` 0 to `LURE_METER_MAX`, `quality_bonus` 0 to `LURE_QUALITY_MAX`, `bar_size_bonus` 0 to `LURE_BAR_MAX`; at least one effect is above 0 (a lure with all three at 0 fails with an empty field).
- **V3** Every `price` is a whole number from 1 to `LURE_PRICE_MAX` (a value with no fractional part counts as whole).
- **V4** Every `blurb` is non-empty (at least one character that is not white space) and at most `BLURB_MAX` characters, counting each character once and counting white space.
- **V5** The table has at least one lure.
- **V6 (warning)** A lure is *dominated* when another lure has each effect greater than or equal to its own and a price that is lower than or equal to its own, with at least one of the four comparisons (three effects and the price) strictly better (a dominated lure would never be bought). Each dominated lure is reported once, naming the first dominating lure in file order.
- **V7** Every constant of Formulas is a finite number inside its stated range, and `LURE_METER_MAX` is below 1.

Fields that the table does not define (for example a `sell_price`) are ignored. The design checks of Formulas (V6 and L3 to L5) run only when V0 to V7 report no failure. A warning or failure about a whole lure has that lure's id as its `row_id` and an empty `field`, unless it concerns one effect.

Failures and warnings are records of a stable `code`, the `table`, the `row_id`, the `field` and a `detail` text. A load with any failure returns `invalid_data`.

### States and Transitions

| State | Meaning | Entered by | Left by |
|---|---|---|---|
| Unloaded | The table has not been read | Game start | `load` |
| Ready | Every check passed (warnings allowed); lookups answer | `load` with no failure | Never |
| Invalid | One or more checks failed | `load` with a failure | A new `load` request (Retry from the boot error screen) that re-reads the file |

Lookups are answered only in Ready; otherwise they return `not_ready`, never an empty or default answer. There is no built-in fallback table: an Invalid result lists every failure and the game does not start with bad data. `load` while Ready is refused with `already_loaded`.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Catch Roller | Reads | A lure's three effects (or the zero effects of `no_lure`), passed in as arguments | This system defines what the numbers mean; the roller owns the formulas |
| Difficulty Rating | Indirect | The three effects, passed in by the lure picker so the rating can be shown for each lure | Difficulty Rating owns the rating |
| Inventory & Currency | Referenced by | Lure ids; a count per id; it removes one on a confirmed cast and never for `no_lure`; it owns the starting stock (PLAN.md gives 2 Worms) and the default lure in the Lure slot | Inventory owns counts and slots |
| Shop | Reads | Lure names, blurbs and `price`; there is no sell-back | Shop owns what it stocks and when |
| Lure Picker & Catch Result, Inventory & Equipment Screen | Read | Names, blurbs and the three effects, in file order | The screens own layout |
| Save & Load | Stores ids | A count per lure id, never values | Save owns the file |
| Scene Flow & Transitions | Provisional | An Invalid result must end boot in the BootError screen | Scene Flow's boot rule must also wait for this table (see Open Questions) |
| Fish & Pool Data | Reads values as arguments only | Lures name no species or pool types, so there is no id contract. The cap of the fish bar (`BAR_SIZE_MAX`) is its constant, and the smallest species `meter_min` is passed in as the `context` for check L5 | Fish & Pool Data owns both values |

> **→ becomes an ADR**: how the table is stored and loaded, whether the loaded tables are copied from the source, and how "read-only" is enforced in GDScript, is the same technical decision as for Fish & Pool Data (`/architecture-decision`), not for this GDD.

## Formulas

This system decides nothing at runtime, so its formulas are **validation predicates and design-time checks**. The formulas that apply a lure (start meters, the fish bar, the quality chance) belong to the Catch Roller and are only illustrated here to show what the numbers do.

**Starter lures** (the effects follow the intent of rule 4; the prices are the user's choice of a collection lure at 3 / 5 / 8 coins; all numbers are placeholders to be tuned in play):

| id | name | `meter_reduction` | `quality_bonus` | `bar_size_bonus` | `price` | `blurb` |
|---|---|---:|---:|---:|---:|---|
| `worm` | Worm | 0.05 | 0.00 | 0.30 | 3 | Cheap. Makes the fish bar wide. |
| `spinner` | Spinner | 0.30 | 0.05 | 0.10 | 5 | Cuts the line. Best for big fish. |
| `glow_bait` | Glow bait | 0.10 | 0.25 | 0.15 | 8 | Draws better quality fish. |

Each lure is the unique leader at one effect (spinner at meters 0.30 against 0.10 and 0.05; glow bait at quality 0.25 against 0.05 and 0; worm at the bar 0.30 against 0.15 and 0.10), the worm is the cheapest and glow bait the dearest, so none is dominated.

**Constants owned here**

| Constant | Value | Range | Source | Meaning |
|---|---:|---|---|---|
| `LURE_METER_MAX` | 0.50 | 0.40–0.60 | data file | The most any lure may cut the start meters. At 0.50 a 6 m Minnow reaches exactly the 3 m floor, so it cannot go higher without the floor clamping |
| `LURE_QUALITY_MAX` | 0.50 | 0.35–0.60 | data file | The most any lure may add to the quality chance. The Catch Roller still needs its own total limit for lure plus hat |
| `LURE_BAR_MAX` | 0.60 | 0.50–1.00 | data file | The most any lure may widen the fish bar |
| `BLURB_MAX` | 36 | 24–48 | data file | Characters of the one-line description; sized so the starter blurbs (31, 33 and 26 characters) fit a phone-width picker (to be checked against the real game-area width, and against translation) |
| `LURE_PRICE_MAX` | 999 | 100–9999 | data file | The highest price a lure may have; it keeps the shop and the coin display within their layout |
| `LEAD_MIN` | 0.05 | 0.02–0.10 | data file | The margin by which a lure must beat the others at its own effect (L3) |
| `HEADROOM_MIN` | 0.25 | 0.10–0.40 | data file | The share of each cap the best lure must leave unused, so later lures fit (L4) |

### L1. Effect range (check V2)

`in_range(x, cap) = isfinite(x) AND 0 ≤ x ≤ cap`  ·  a lure also needs `meter_reduction + quality_bonus + bar_size_bonus > 0`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `x` | float | any | data file | One effect value of one lure |
| `cap` | float | `LURE_METER_MAX`, `LURE_QUALITY_MAX` or `LURE_BAR_MAX` | data file | The cap of that effect |

**Output Range:** true or false; any false is a V2 failure naming the lure and the field.
**Example:** spinner meter 0.30 ≤ 0.50, true; a value of −0.05 or 0.55 is false.

### L2. Dominance (check V6)

`dominated(a, b) = ∀ e: eff[b][e] ≥ eff[a][e]  AND  price[b] ≤ price[a]  AND  at least one of these four comparisons is strict`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `eff[x][e]` | float | 0 to the cap of `e` | data file | Effect `e` (meter, quality, bar) of lure `x` |
| `price[x]` | int | ≥ 1 | data file | Price of lure `x` |

**Output Range:** true or false for each ordered pair; a true result is reported once per dominated lure (V6), naming the first dominating lure in file order. Identical lures do not dominate each other (no comparison is strict).
**Example:** a lure {meter 0.05, quality 0, bar 0.10, price 12} is dominated by the worm {0.05, 0, 0.30, 3}. The worm against the spinner: 0.05 ≥ 0.30 is false, so not dominated.

### L3. Flavour lead (warning)

For each effect `e`: `lead[e] = max_i eff[i][e] − second_max_i eff[i][e]`. Warn when `lead[e] < LEAD_MIN`, when two effects have the same lure as their leader, when the bar leader is not the cheapest lure, or when the quality leader is not the dearest. The leader of an effect is the lure with the strictly highest value; on a tie there is no leader, the lead is 0 and the check warns. "The cheapest" and "the dearest" must be strictly cheapest and strictly dearest, so a price tie warns. Every comparison of a lead or a headroom with its threshold allows a tolerance of 1e-9, so a value that equals the threshold up to rounding does not warn. The check is skipped when the table has fewer than three lures, and the skip is recorded in the load result.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `lead[e]` | float | 0 to the cap | calculated | Margin of the best lure over the second at effect `e` |
| `LEAD_MIN` | float | 0.02–0.10 | data file | The required margin |

**Output Range:** one warning per violation (`l3_flavour_lead`).
**Example:** meter lead 0.30 − 0.10 = 0.20; quality 0.25 − 0.05 = 0.20; bar 0.30 − 0.15 = 0.15; the leaders are spinner, glow bait and worm, all different; worm (3) is the cheapest and glow bait (8) the dearest, so no warning.

### L4. Cap headroom (warning)

`headroom[e] = 1 − max_i eff[i][e] / cap[e]`; warn when `headroom[e] < HEADROOM_MIN`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `headroom[e]` | float | 0–1 | calculated | The share of the cap the best lure leaves free |
| `HEADROOM_MIN` | float | 0.10–0.40 | data file | The required free share |

**Output Range:** one warning per effect below the minimum (`l4_cap_headroom`).
**Example:** meter 1 − 0.30/0.50 = 0.40; quality 1 − 0.25/0.50 = 0.50; bar 1 − 0.30/0.60 = 0.50, so no warning.

### L5. Start-meter floor (warning, takes the fish data as an argument)

`floor_ok = min_species(meter_min) × (1 − LURE_METER_MAX) ≥ METER_FLOOR`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `meter_min` | float | > 0 | Fish & Pool Data | The smallest line length of any species |
| `METER_FLOOR` | float | 3 (provisional) | Catch Roller | The least start meters a catch can have |

**Output Range:** true or false; false is a warning (`l5_meter_floor`, table `constants`, field `LURE_METER_MAX`), because the Catch Roller's floor is provisional. The smallest `meter_min` and the floor reach `load` in an optional `context` argument; when the context is absent, or a value in it is not a finite number above 0, L5 is skipped and the skip is recorded in the load result.
**Example:** `6 × (1 − 0.50) = 3.0 ≥ 3`, true with no margin.

### What the numbers do (illustration only, owned by the Catch Roller)

Start meters, fish bar and the quality shift are applied by the Catch Roller with the formulas of PLAN.md §7.4 and Fish & Pool Data F4. With the starter gear (reel 2.5 m/s, 30 s):

- **Fish bar** is `bar_size × bar_factor × (1 + bar_size_bonus)`, capped at 0.6. The worm widens it by 30% on every fish: a Perfect Perch goes from 0.140 to 0.182, a Normal Minnow from 0.30 to 0.39. The cap never binds for the starter species.
- **Start meters** are cut by the spinner: a Pike's 42.5 m becomes 29.75 m, saving about 5 s of reeling; a Perch's 22.5 m becomes 15.75 m (about 2.7 s saved). The spinner alone cannot make a Super hard Pike fair: even at 3 m the required time in the bar is 63% (Fish & Pool Data F3), so its value for Pike appears only if the rating can change with the lure (Open Questions).
- **Quality** under an illustrative base roll of 80 / 15 / 4 / 1 percent (Normal, Fine, Excellent, Perfect), where a bonus `q` moves that fraction of each tier up one tier: glow bait raises the expected sell and XP multiplier by about 6% (1.0675 to 1.13), and its larger share of Excellent and Perfect fish also shrinks the average bar by about 2%. A 0.25 bonus is worth only about 6% of a fish's price, so glow bait loses a little coin on most fish: it is a lure for XP, Perfect catches and the Fishdex, not for coins.
- **Economy at starter prices**: income is about 11 coins per cast with no lure, so a lure every cast costs about 27% (worm), 44% (spinner) or 71% (glow bait) of an average cast. "No lure" stays free, and is the best choice for coins on Easy and Medium fish; a lure pays only on Hard and Super hard fish.

**Status of the checks.** L1 (V2) and L2 (V6) use only values in this system's own table. L1 is a failure; L2, L3, L4 and L5 are **warnings**, because they are design aids and L5 depends on another system's provisional value. The `load` result lists `failures`, `warnings` and `skipped` (checks that did not run, each with its code and reason; a skip is neither a failure nor a warning). Failures and warnings are records of `code`, `table` (`lures`, or `constants` for a constant), `row_id`, `field` and `detail`, and `detail` carries a row's position counted from 0. Codes: failures `v0_structure`, `v1_identity`, `v2_effect`, `v3_price`, `v4_blurb`, `v5_empty_table`, `v7_constant`; warnings `v6_dominated`, `l3_flavour_lead`, `l4_cap_headroom`, `l5_meter_floor`; call errors `not_ready`, `unknown_id`, `already_loaded`; a load with any failure returns `invalid_data`. Failures come in the order of the checks, then file order.

## Edge Cases

**Data and loading**
- **If the table has several problems**: validation reports every failure in one result and the state is Invalid; it never stops at the first.
- **If the state is Unloaded or Invalid and anything is looked up**: the lookup returns `not_ready`. No empty list, default lure or built-in fallback is returned.
- **If `load` is requested again after Invalid** (Retry on the boot error screen): the file is read again and the earlier failures are discarded. There is no reload while the game is running, and `load` while Ready is refused with `already_loaded`.
- **If two rows share an id, an id breaks the pattern, or a row uses the id `no_lure`**: check V1 fails and names the row; neither duplicate is used.
- **If an effect is missing, not a number, infinite, negative or above its cap**: V2 fails and names the lure and field; nothing is clamped to make it pass. A lure whose three effects are all 0 also fails V2, because it would be the same as "No lure".
- **If a price is missing, 0, negative, fractional or text**: V3 fails. A price of 0 is reserved for `no_lure`.
- **If a blurb is empty, only white space, or longer than `BLURB_MAX`**: V4 fails; the text is never cut to fit.
- **If the table is empty**: V5 fails, because the Shop and the picker would have nothing to show.
- **If a caller changes a returned row or list**: the table is unaffected, because lookups return copies.

**Lookups**
- **If an id is looked up that does not exist** (an old save that names a removed lure, a typo): the lookup returns `unknown_id` naming the id, never a default lure. Removing a shipped lure breaks rule 2; Save & Load and the Inventory decide how to repair a count that names it.
- **If the effects or the price of `no_lure` are requested**: they are 0, 0, 0 and 0. `no_lure` is never in the list of lures, so the Shop never offers it.
- **If a lure list is requested twice**: the order is the file order both times.

**Using a lure**
- **If the player backs out of the picker**: nothing is spent and the pool stays (Scene Flow). This system is not involved.
- **If the fish escapes, the 30 s timer runs out, or the player chooses Give up in the pause menu**: the lure stays spent (rule 7).
- **If the player chooses "No lure"**: the catch uses zero effects and the Inventory does not change.
- **If the lure in the Lure slot is out of stock**: the Inventory decides what the picker pre-selects; "No lure" is always selectable. This system never makes an out-of-stock lure available.
- **If a lure and a hat both raise the quality chance**: the sum is the Catch Roller's to limit; each lure's bonus alone is held at or below `LURE_QUALITY_MAX` here.
- **If a lure's meter cut would take the start meters below the Catch Roller's floor**: the floor wins. The cap keeps the starter species at or above 3 m even with the strongest allowed lure (L5).
- **If a lure's bar bonus would take the fish bar above `BAR_SIZE_MAX`**: the Catch Roller caps the bar; with the starter species and lures the cap never binds, because a Normal Minnow would need a bonus of 100%.
- **If a price is changed after the game has shipped**: owned counts are unaffected and nothing is refunded; only the Shop's price changes.

**Design checks**
- **If a lure is dominated by another** (no better at anything and no cheaper): V6 warns naming both; the data stays valid.
- **If the table holds fewer than three lures**: the flavour-lead check L3 is skipped and says so in the load result; V6, L4 and L5 still run.
- **If the best lure leaves less than `HEADROOM_MIN` of a cap unused** (at the default 0.25, if it uses more than 75% of the cap): L4 warns that no room is left for a stronger future lure.
- **If a constant is outside its range, not a number or missing**: V7 fails and names the constant. A lure's blurb or price is judged against the constant as loaded, not against the default.
- **If the fish data needed by L5 is not supplied, or is not a finite number above 0**: L5 is skipped and the skip is listed; the load is otherwise unaffected.
- **If two lures tie for the highest value of an effect, or share a price**: there is no leader (or no strictly cheapest or dearest lure) and L3 warns; the data stays valid.
- **If a table row has an extra field it does not define** (for example `sell_price`): the field is ignored and never served by a lookup.

## Dependencies

**Upstream (this system needs):** none. It is a Foundation system with no build dependency and names no id of another system (lures have no species or pool-type effects).

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Catch Roller | Hard | A lure's three effects, passed in as arguments (or the zero effects of `no_lure`) | Not designed |
| Inventory & Currency | Hard | Lure ids as item definitions; names; it owns counts, the Lure slot default and the starting stock | Not designed |
| Shop | Hard | Names, blurbs and `price`; no sell-back | Not designed |
| Lure Picker & Catch Result | Hard | Names, blurbs and the three effects in file order | Not designed |
| Inventory & Equipment Screen | Hard | Names, blurbs and the effects | Not designed |
| Difficulty Rating | Indirect | The effects, passed in by the picker so a rating can be shown for each lure (an open question for that GDD) | Not designed |
| Save & Load | Indirect | Stores a count per lure id; never values | Not designed |
| Scene Flow & Transitions | Boot condition (provisional) | An Invalid result must lead to the BootError screen | Designed, needs an amendment (see Open Questions) |

**Systems index.** `design/gdd/systems-index.md` already lists Lures as a dependency of the Catch Roller, Inventory & Currency, Shop, Lure Picker & Catch Result and Inventory & Equipment Screen, so no dependency row needs to change. Difficulty Rating and Save & Load are deliberately not listed as dependents: they receive the effects as arguments, and Save stores ids only. Because none of the downstream GDDs exists yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing; it supplies the identity of each lure, and the picker, the Shop and the inventory screen draw it.

- **Each lure needs its own icon** with a clearly different silhouette (a worm, a spinner blade, a glowing bait), readable at the small size of a phone-width picker row. The table has no icon field yet (Open Questions); until the art bible exists the presentation systems use the lure `id` to pick a placeholder.
- **Effects are never shown by colour alone**: each of the three effects is shown as a short text or number (for example "Line −30%", "Quality +5%", "Bar +10%") next to a small symbol.
- **Glow bait** may carry a faint glow on its icon; that is decoration only and carries no meaning.
- **Audio**: none is specified here; the Fishing Duel and the lure picker own the cues for choosing and casting a lure.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the icon requirements are defined; after the art bible is approved, `/asset-spec system:lures` can turn them into per-asset descriptions.

## Game Feel

Choosing a lure should feel like a quick, confident decision, not a menu chore. Targets for the screens that use this data (all checked in play):

- **At most two taps** from the lure picker opening to a confirmed cast when the player keeps the default lure.
- **Three lures are told apart at a glance.** Each lure's strongest effect should be readable without opening anything: the spinner reads as "line", the glow bait as "quality", the worm as "bar". The flavour is the reason to choose one over another.
- **Spending is felt but not punishing.** A lure is used up as the cast is confirmed, with a small visible "used" cue; "No lure" is always one tap away and has no penalty, so a player with no coins never feels stuck.
- **Cheap enough to try.** With about 11 coins earned per average cast, the starter prices (3, 5 and 8) let a new player test every lure within a few catches.

## UI Requirements

None of its own: this system has no screen. It supplies the text values shown by the lure picker (name, blurb, the three effects, and the rating with each lure when the Difficulty Rating allows it), the Shop (name, blurb, price) and the Inventory & Equipment Screen. The count owned comes from the Inventory, not from here. Every effect is shown as text or a number as well as any symbol or colour, and "No lure" is always listed in the picker, first or last consistently, with the effects shown as zero. The picker's layout and flow are specified by the Lure Picker & Catch Result GDD and its UX spec; no UX flag is raised here.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/fish-and-pool-data.md` | `BAR_SIZE_MAX` (the cap of the fish bar a lure's bonus feeds into), F4 (the bar formula), F3 (required time in the bar), the species `meter_min` (context for L5), the quality tiers, and its rule 8 (Lures own the lure effects) | Reads values as arguments |
| `design/gdd/scene-flow-transitions.md` | Rules 4 and 5: the lure picker is the entry modal and backing out spends nothing; the Boot and BootError states | Provisional, needs an amendment |
| `design/gdd/systems-index.md` | Row 16 and the dependents of this system | Source |
| `PLAN.md` | §7.1 and §7.4 (the effects and where they apply), §7.3 (the picker), §8.3 (the lure examples), §9 (the lure progression) | Source of the placeholder numbers |
| `design/game-brief.md` | The MVP list: Lure slot, Shop buys lures | Source |

Registry entries owned by this system (added in the registry step): the three starter lures with their effects and prices, and the caps of the three effects.

## Acceptance Criteria

**Conventions.** **[Unit]** = gdUnit4 headless test, no scene (blocking); **[Integration]** = a test that loads the real data files together with the real Inventory, Shop, Catch Roller or Scene Flow, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory). The validator takes already-parsed tables (no file input or output), so unit tests inject them. **STARTER** is the starter data exactly as this GDD states it: the lures table (worm, spinner, glow_bait in that order), the constants `LURE_METER_MAX` 0.50, `LURE_QUALITY_MAX` 0.50, `LURE_BAR_MAX` 0.60, `BLURB_MAX` 36, `LURE_PRICE_MAX` 999, `LEAD_MIN` 0.05 and `HEADROOM_MIN` 0.25, and the `context` (smallest species `meter_min` 6, `meter_floor` 3). Every negative test starts from STARTER and changes only what the criterion names, written `STARTER with worm.price = 0`; a lure added to STARTER gets a distinct id and a distinct name. **DUD** is a valid but dominated lure: id `dud`, name Dud, blurb "Worse worm.", meter 0.05, quality 0, bar 0.10, price 4.

**Test vocabulary** (names the tests use; the storage ADR may rename them): `load(tables, context)` returns `ok`, `code`, `state`, `failures`, `warnings` and `skipped`; `get_state()`, `get_lure(id)`, `get_effects(id)`, `get_price(id)` and `all_lures()`, each returning `ok` true with a value or `ok` false with a `code` and a `subject`; and the pure predicates `in_range(x, cap)`, `has_any_effect(m, q, b)`, `is_dominated(a, b)` ("a is dominated by b"), `flavour_lead(rows, effect)` (returns `leader_id` and `lead`), `cap_headroom(rows, effect, cap)` and `floor_ok(min_meter_min, lure_meter_max, meter_floor)`. Records and ordering are those of the Status paragraph of Formulas; warnings are not asserted unless a criterion says so. Computed values are compared within 1e-9; stored values read back from a lookup are compared exactly. Criteria marked *provisional* depend on a GDD or data file that does not exist yet and are reported as skipped, never passed vacuously.

**A. Loading and state (rules 1, 8, 9; States and Transitions)**
- **AC-01 [Unit]** Given a new instance (Unloaded), when `get_lure` is called for `worm`, `get_effects` for `worm` and for `no_lure`, `get_price` for `worm` and for `no_lure`, and `all_lures`, then each returns `ok` false with code `not_ready`. No empty list, default lure or zero effects are returned, not even for `no_lure`.
- **AC-02 [Unit]** Given STARTER, when `load` is called, then `ok` is true, the state is Ready, and `failures`, `warnings` and `skipped` are all empty. Lookups now answer.
- **AC-03 [Unit]** Given `STARTER with worm.price = 0` (one failure), when loaded, then `ok` is false with code `invalid_data`, the state is Invalid and `failures` has exactly one entry. Every lookup then returns `not_ready`, including `spinner` (valid in that data) and the effects and price of `no_lure`; no table content is exposed.
- **AC-04 [Unit]** Given STARTER with `spinner.id = "Spinner"`, `glow_bait.quality_bonus = 0.55`, `worm.price = 2.5` and `glow_bait.blurb = ""`, when loaded, then `failures` has exactly four entries in this order: (`v1_identity`, `lures`, `Spinner`, `id`), (`v2_effect`, `lures`, `glow_bait`, `quality_bonus`), (`v3_price`, `lures`, `worm`, `price`), (`v4_blurb`, `lures`, `glow_bait`, `blurb`). Validation does not stop at the first failure.
- **AC-05 [Unit]** Given an Invalid state, when `load` is called with STARTER, then the state is Ready, `failures` is empty and lookups answer. Given an Invalid state, when `load` is called with `STARTER with worm.price = 0`, then the state is Invalid and `failures` holds exactly the new failure (`v3_price`, `lures`, `worm`, `price`), not the earlier ones.
- **AC-06 [Unit]** Given a Ready state, when `load` is called with `STARTER with worm.price = 99` (and again with STARTER itself), then each call returns `ok` false with code `already_loaded`; the state stays Ready, `get_price(worm)` still reads 3, and `failures`, `warnings` and `skipped` are unchanged.
- **AC-07 [Unit]** Given STARTER plus DUD appended (dominated only by the worm), when loaded, then `ok` is true and the state is Ready; `warnings` has exactly one entry (`v6_dominated`, `lures`, `dud`, empty field) whose `detail` names `worm`, and `get_lure(dud)` succeeds. A warning never makes the data Invalid.
- **AC-08 [Unit]** Each of these loads returns Invalid with a `v0_structure` failure naming table `lures`, and the validator raises no script error: no `lures` table; `lures` as a number, as text and as a dictionary; `lures` holding a row that is a number, `null` or a list (the `detail` gives the row position, and that row yields no other failure). For a missing or non-list table the `row_id` is empty.
- **AC-09 [Unit]** The data object's public methods (names not starting with an underscore) are only those of the test vocabulary: no setter, `add`, `remove`, `set_*`, `spend`, `consume`, `count`, `sell`, `unload`, `reset` or `reload` exists, and the state never returns to Unloaded. A code-review item confirms the file references no Inventory, Shop, Catch Roller, Save, Scene Flow, player or gear symbol and holds no per-lure count.

**B. Identifiers and the lure row (rules 2, 3; V1)**
- **AC-10 [Unit]** As the id of `worm`, each of `a`, `a_`, `a_1`, `x9`, `glow_bait`, `no_lure2` and `my_no_lure` is accepted (no v1 failure). Each of `Worm`, `1worm`, `_worm`, `wo-rm`, `wo rm`, the empty string, `wormé`, `worm` followed by a newline, the number 5, a missing `id` and `no_lure` returns exactly one `v1_identity` failure with field `id` naming table `lures`; for `no_lure` the `detail` says the id is reserved, even when every other field of that row is valid.
- **AC-11 [Unit]** Given `STARTER with spinner.id = "worm"`, exactly one `v1_identity` failure names `worm`, field `id` and both row positions (0 and 1). Three rows sharing one id give one failure naming all three positions. `STARTER with spinner.id = "Worm"` is not a duplicate: it gives one pattern failure.
- **AC-12 [Unit]** `worm.name` set to the empty string, `"   "`, a tab and newline, a missing `name` and the number 5 each return exactly one `v1_identity` failure with field `name`. A one-character name and `" Worm "` are accepted. Given `STARTER with spinner.name = "Worm"`, exactly one `v1_identity` failure with field `name` names both rows; `"worm"` (different case) is accepted as a different name.
- **AC-13 [Unit]** After loading STARTER, `get_lure` reads back exactly: worm (name Worm, blurb "Cheap. Makes the fish bar wide.", meter 0.05, quality 0.00, bar 0.30, price 3); spinner (Spinner, "Cuts the line. Best for big fish.", 0.30, 0.05, 0.10, 5); glow_bait (Glow bait, "Draws better quality fish.", 0.10, 0.25, 0.15, 8).
- **AC-14 [Unit]** Given STARTER rows in the order [glow_bait, worm, spinner], `all_lures` returns the ids in exactly that order, and `ok`, `failures`, `warnings` and `skipped` equal AC-02's (the verdict does not depend on row order). Given STARTER plus DUD appended, `all_lures` returns [worm, spinner, glow_bait, dud] and the first three rows are unchanged.

**C. Effects, price and blurb (rule 9; V2 to V5; L1)**
- **AC-15 [Unit]** On `spinner.meter_reduction`, each of −0.05, −0.0000001, 0.5000001, 0.55 and 1 returns exactly one `v2_effect` failure naming `lures`, `spinner`, `meter_reduction`. Each of 0, the integer 0, 0.4999999 and exactly 0.5 (equal to the cap) loads with `ok` true and no v2 failure. Nothing is clamped.
- **AC-16 [Unit]** On `glow_bait.quality_bonus`, each of −0.05, 0.5000001, 0.55 and 1 returns exactly one `v2_effect` failure naming `glow_bait`, `quality_bonus`. Each of 0, 0.4999999 and exactly 0.5 loads with `ok` true and no v2 failure.
- **AC-17 [Unit]** On `worm.bar_size_bonus`, each of −0.05, 0.6000001, 0.65 and 1 returns exactly one `v2_effect` failure naming `worm`, `bar_size_bonus`. Each of 0, 0.5999999 and exactly 0.6 loads with `ok` true and no v2 failure.
- **AC-18 [Unit]** Take `worm.quality_bonus`, `spinner.meter_reduction` and `glow_bait.bar_size_bonus` in turn. Set each to NaN, positive infinity, negative infinity, the text `"0.3"`, the text `""`, `null`, `true` and a removed key. Each case returns exactly one `v2_effect` failure naming that lure and field; the other two effects of each lure stay above 0, so no all-zero failure joins it.
- **AC-19 [Unit]** `worm` with effects (0, 0, 0), (0.0, 0, 0.0) and (−0.0, 0, 0) each returns exactly one `v2_effect` failure naming `worm` with an empty `field`. `worm` with (0.0000001, 0, 0), (0, 0.0000001, 0) and (0, 0, 0.0000001) each loads with `ok` true and no v2 failure.
- **AC-20 [Unit]** The caps come from the data, not from literals. `STARTER with LURE_METER_MAX = 0.40 and spinner.meter_reduction = 0.45` gives one `v2_effect` failure; `spinner.meter_reduction = 0.45` alone gives none. `STARTER with LURE_QUALITY_MAX = 0.35 and glow_bait.quality_bonus = 0.40` gives one failure. `STARTER with LURE_BAR_MAX = 1.00 and worm.bar_size_bonus = 0.80` gives none; the same value with `LURE_BAR_MAX` 0.60 gives one.
- **AC-21 [Unit]** On `worm.price`, each of 0, −1, 2.5, 3.0000001, `"5"`, `""`, NaN, positive infinity, negative infinity, `null`, a removed key and 1000 returns exactly one `v3_price` failure naming `worm`, `price`. Each of 1, 3.0 (a whole float), 8 and 999 (equal to `LURE_PRICE_MAX`) loads with no v3 failure. With `LURE_PRICE_MAX` 9999, 1000 is accepted.
- **AC-22 [Unit]** On `spinner.blurb`, `""`, `"   "`, `null`, the number 5 and a removed key each return exactly one `v4_blurb` failure naming `spinner`, `blurb`. A blurb of exactly 36 characters is accepted; 37 characters fails, and so does 36 characters plus a trailing space (white space counts); 36 and 37 copies of `é` are accepted and rejected (characters, not bytes); a one-character blurb is accepted. With `BLURB_MAX` 24 all three STARTER blurbs (31, 33 and 26 characters) fail; with 48 all pass. The text is never cut.
- **AC-23 [Unit]** A `lures` table of `[]` returns exactly one failure (`v5_empty_table`, `lures`, empty `row_id`, empty field) and raises no error. A table holding only `worm` loads with `ok` true, empty `warnings` and a `skipped` entry for `l3_flavour_lead`.
- **AC-24 [Unit]** Given `STARTER with DUD appended and worm.price = 0`, then `failures` is exactly [(`v3_price`, `lures`, `worm`, `price`)] and `warnings` is empty: the design checks (V6, L3, L4, L5) do not run while any of V0 to V7 fails.

**D. No lure (rule 5)**
- **AC-25 [Unit]** After loading STARTER, `get_effects(no_lure)` returns exactly meter_reduction 0, quality_bonus 0, bar_size_bonus 0, and `get_price(no_lure)` returns the integer 0, each compared exactly. After loading a table of the single lure `worm`, both still answer: "No lure" is always available.
- **AC-26 [Unit]** `all_lures` after loading STARTER has 3 entries and none has id `no_lure`. `get_lure(no_lure)` returns `unknown_id`. `STARTER with a row {id: no_lure, name: No lure, blurb: Nothing., 0.1, 0.1, 0.1, price 4}` returns exactly one `v1_identity` failure with field `id`, and no lookup serves that row.

**E. Lookups (rules 5, 8; Edge Cases)**
- **AC-27 [Unit]** `get_lure` returns `ok` true and a row with exactly seven keys for `worm`, `spinner` and `glow_bait`: `id`, `name`, `blurb`, `meter_reduction`, `quality_bonus`, `bar_size_bonus` and `price`. No `sell_price`, `count` or `owned` key exists, and `price` is an integer. Given `STARTER with worm.sell_price = 2`, the load succeeds and `get_lure(worm)` still has exactly those seven keys.
- **AC-28 [Unit]** `get_effects` returns exactly three keys (`meter_reduction`, `quality_bonus`, `bar_size_bonus`, with no id, name or price). The values are worm 0.05 / 0 / 0.30; spinner 0.30 / 0.05 / 0.10; glow_bait 0.10 / 0.25 / 0.15; `no_lure` 0 / 0 / 0. The `no_lure` call takes the same code path and signature as a real id.
- **AC-29 [Unit]** `get_price` returns worm 3, spinner 5, glow_bait 8 and `no_lure` 0.
- **AC-30 [Unit]** `all_lures` returns the ids [worm, spinner, glow_bait] on the first call and again on a second call; the rows are in file order and equal AC-13's.
- **AC-31 [Unit]** In Ready, each of the ids `ghost`, `Worm`, the empty string, `worm ` (trailing space), `null` and the number 5 returns `ok` false with code `unknown_id` from each of `get_lure`, `get_effects` and `get_price`, with a `subject` naming table `lures` and the id. `no_lure` does the same from `get_lure` only. No default lure is returned, the state stays Ready, and a repeated call gives the same result.
- **AC-32 [Unit]** Given Ready, a test changes a returned lure row (meter 0.99, name `x`), a returned effects result (for `worm` and for `no_lure`) and the list from `all_lures` (clear, append, edit an element). The next call of each then returns the original values. Changing the injected source tables after a successful load also changes no lookup.

**F. Formulas L1 to L5 and the stated intent (rules 4, 9; Formulas)**
- **AC-33 [Unit, L1]** `in_range(x, cap)` is true for (0.30, 0.50), (0, 0.50), (0.50, 0.50), (0.60, 0.60) and (−0.0, 0.50); false for (0.5000001, 0.50), (0.55, 0.50), (−0.05, 0.50), NaN, positive infinity, negative infinity, `"0.3"` and `null`, without raising an error. `has_any_effect` is false for (0, 0, 0) and true for (0.05, 0, 0.30) and (0, 0, 0.0000001).
- **AC-34 [Unit, L2]** `is_dominated(a, b)` is false for all six ordered STARTER pairs. With DUD12 = (0.05, 0, 0.10, price 12) it is true against the worm, the spinner and the glow bait, and false for the worm against DUD12. Identical lures (same four numbers) are not dominated in either direction. A copy of the spinner at price 6 is dominated by the spinner and not the reverse. (0.20, 0.05, 0.10, price 5) is dominated by the spinner and not the reverse. A lure with every effect higher but price 100 does not dominate the spinner, and the spinner is not dominated by it.
- **AC-35 [Unit, V6]** Each case loads with `ok` true. (a) `STARTER with a lure (0.20, 0.05, 0.10, price 5)` gives exactly one warning (`v6_dominated`, the new lure, `detail` naming `spinner`) and no other. (b) `STARTER with a spinner copy at price 6` gives exactly one `v6_dominated` entry naming the copy and the spinner, and `warnings` includes an `l3_flavour_lead` entry for `meter_reduction` (lead 0). (c) `STARTER with a worm copy at price 3` gives no `v6_dominated` entry, and `warnings` includes an `l3_flavour_lead` entry for `bar_size_bonus` (lead 0). (d) The STARTER load itself has no `v6_dominated` entry. A lure dominated by two others yields one entry, naming the first in file order.
- **AC-36 [Unit, L3 numbers]** On STARTER, `flavour_lead` returns meter lead 0.20 with leader `spinner`, quality lead 0.20 with leader `glow_bait`, bar lead 0.15 with leader `worm`; the load has no `l3_flavour_lead` entry and an empty `skipped`.
- **AC-37 [Unit, L3 lead]** Each of `spinner.meter_reduction` 0.14 (lead 0.04), `glow_bait.quality_bonus` 0.09 (0.04) and `worm.bar_size_bonus` 0.19 (0.04) returns exactly one warning (`l3_flavour_lead`, `lures`, the leader id, the effect field) and nothing else; the values 0.16, 0.11 and 0.21 (lead 0.06) give none. Injected `LEAD_MIN` 0.18 gives one warning (bar, lead 0.15); 0.21 gives three (meter, quality, bar); 0.10 gives none. A lead that equals `LEAD_MIN` up to rounding does not warn: `STARTER with spinner.meter_reduction = 0.375, glow_bait.meter_reduction = 0.3125 and LEAD_MIN = 0.0625` gives no meter warning, and so does a lead of 0.05 computed as 0.30 − 0.25.
- **AC-38 [Unit, L3 leaders]** `STARTER with glow_bait.meter_reduction = 0.36` (glow bait leads two effects) gives exactly one `l3_flavour_lead` warning naming `glow_bait`. `STARTER with worm.price = 6` (the bar leader is not the cheapest) gives exactly one. `STARTER with glow_bait.price = 4` (the quality leader is not the dearest) gives exactly one. A price tie for the cheapest (`spinner.price = 3`) or for the dearest (`spinner.price = 8`) gives one warning each. `worm.price = 4` and `glow_bait.price = 6` each give none. Two lures tied for the highest value of an effect give a lead of 0 and a warning.
- **AC-39 [Unit, L3 skipped]** For each of three tables (STARTER without the spinner, STARTER with only the worm, and [worm, DUD]) `ok` is true, there is no `l3_flavour_lead` entry, and `skipped` holds `l3_flavour_lead` with the reason "fewer than three lures". With [worm, DUD] and context `min_meter_min` 5.9, `warnings` is exactly (`v6_dominated`, `dud`) and (`l5_meter_floor`): V6 and L5 still run and L4 raises none. With three lures `skipped` is empty (AC-02).
- **AC-40 [Unit, L4]** On STARTER, `cap_headroom` is meter 0.40, quality 0.50, bar 0.50, and the load has no `l4_cap_headroom` entry. Each of `spinner.meter_reduction` 0.38, `glow_bait.quality_bonus` 0.38 and `worm.bar_size_bonus` 0.46 (headroom 0.24, 0.24, 0.2333) gives exactly one warning (`l4_cap_headroom`, `lures`, that lure, that field); 0.36, 0.36 and 0.44 give none. Exactly 0.375 for meter and for quality (headroom exactly 0.25) gives none. Injected `HEADROOM_MIN` 0.5 gives exactly one warning (meter 0.40; the equal values for quality and bar do not warn); 0.10 gives none. `no_lure` is not part of the maximum.
- **AC-41 [Unit, L5]** `floor_ok(min_meter_min, lure_meter_max, meter_floor)` is true for (6, 0.50, 3) (exactly 3.0, no margin), (6, 0.40, 3) and (7.5, 0.50, 3); false for (5.9, 0.50, 3), (6, 0.60, 3) and (6, 0.50, 3.1). Through `load`: STARTER gives no `l5_meter_floor` entry; context `min_meter_min` 5.9 gives exactly one warning (`l5_meter_floor`, table `constants`, field `LURE_METER_MAX`); `STARTER with LURE_METER_MAX = 0.60` gives exactly one; context `meter_floor` 3.5 gives exactly one. The load stays Ready.
- **AC-42 [Unit, intent: unique leaders]** Computed in the test from `all_lures` alone, not from L3: at `meter_reduction` the unique maximum is the spinner (0.30 against 0.10 and 0.05); at `quality_bonus` the glow bait (0.25 against 0.05 and 0); at `bar_size_bonus` the worm (0.30 against 0.15 and 0.10). The three leaders are three different lures, and no lure leads two effects.
- **AC-43 [Unit, intent: price order, no domination]** `get_price` gives worm 3 < spinner 5 < glow_bait 8, strictly. The worm is the unique cheapest lure and the bar leader; the glow bait is the unique dearest and the quality leader. `is_dominated` is false for every ordered pair of the loaded STARTER lures, and the load has no `v6_dominated` entry.

**G. Determinism**
- **AC-44 [Unit]** Loading the same source into two fresh instances gives deep-equal results for `all_lures` and for every lookup in AC-27 to AC-29; for the faulty source of AC-04 it gives an identical `failures` list in identical order. Repeating the load in one process gives the same result each time. STARTER with the keys inside each row inserted in a different order gives the same results. STARTER plus DUD with the rows listed in a different order gives the same set of warnings, ordered by file order.

**H. Constants, limits and the load inputs (rule 9; V3, V7; L5)**
- **AC-45 [Unit, V7]** Each of `LURE_METER_MAX` 0.39 and 0.61 (outside 0.40–0.60), `LURE_QUALITY_MAX` 0.34, `LURE_BAR_MAX` 0.49 and 1.01, `BLURB_MAX` 23 and 49, `LURE_PRICE_MAX` 99 and 10000, `LEAD_MIN` 0.01 and 0.11, `HEADROOM_MIN` 0.09 and 0.41, and each constant set to NaN, positive infinity, the text `"0.5"`, `null` or removed, returns exactly one `v7_constant` failure with table `constants` naming that constant, and no lookup answers. The range ends (0.40, 0.60, 24, 48, 100, 9999, 0.02, 0.10) are accepted.
- **AC-46 [Unit, L5 context]** With the context absent, with `min_meter_min` 0, −1, NaN or `"6"`, and with `meter_floor` 0, −1 or NaN, `load` on STARTER returns `ok` true with no `l5_meter_floor` warning, and `skipped` holds `l5_meter_floor` with a reason naming the missing or invalid value; all other checks still run.

**I. Cross-system contracts (all provisional until the other GDDs exist)**
- **AC-47 [Integration, provisional on the Catch Roller]** The Catch Roller takes a lure's three numbers as plain arguments, and its code references no lure table symbol (review item). With starter gear and Line reduction 0: the worm gives a Normal Minnow bar of 0.39 (from 0.30) and a Perfect Perch bar of 0.182 (from 0.14); the spinner gives a Pike's 42.5 m start meters of 29.75 and a Perch's 22.5 m of 15.75; `no_lure` effects (0, 0, 0) leave all four values unchanged (0.30, 0.14, 42.5, 22.5); a 6 m Minnow with meter_reduction 0.50 starts at 3.0 m, and with 0.55 (injected, invalid data) the Catch Roller's floor holds it at 3.0 m.
- **AC-48 [Integration, provisional on Inventory & Currency and Scene Flow]** Starting from 2 worms: confirming a cast with the worm leaves 1, a second leaves 0; confirming a cast with `no_lure` (with the worm at 0 and at 1) leaves every count unchanged and the cast proceeds; backing out of the picker changes nothing; a fish escaping, the 30 s timer running out and Give up each leave exactly one worm spent per cast (never 0, never 2); no `no_lure` count key exists in the Inventory afterwards.
- **AC-49 [Integration, provisional on Scene Flow]** In the real boot sequence, `STARTER with worm.price = 0` ends boot in the BootError screen listing (`v3_price`, `lures`, `worm`, `price`); the game does not start while the state is Invalid, and Retry calls `load` again (AC-05). Boot also waits for Ready here (Scene Flow's boot condition must be amended first).
- **AC-50 [Integration, provisional on Save & Load]** In a save fixture the lure section is a map of lure id to count, and every key resolves through `get_lure`; the fixture contains no `no_lure` key and no name, price or effect value from this table.
- **AC-51 [Integration, provisional on the Shop]** The Shop lists exactly the lures of `all_lures` in file order, with the price from `get_price`; it never offers `no_lure` and offers no sell action for any lure; after a purchase `get_price(worm)` still reads 3.
- **AC-52 [Integration, provisional on Inventory and Shop data]** Every lure id named by the Inventory data (starting stock, the Lure slot default) and the Shop stock exists in the table; a planted id `ghost_lure` fails the test and names the item. `no_lure` is accepted only as a Lure slot default, never as a stock, a count or a Shop entry. When that data does not exist yet the test is reported as skipped.
- **AC-53 [Config/Data]** Loading the shipped lure data gives `ok` true, the state Ready and empty `failures`, `warnings` and `skipped`; `all_lures` returns exactly the ids [worm, spinner, glow_bait] in that order (pinning the shipped ids until a snapshot test for rule 2 exists); the shipped values equal STARTER. This is advisory once the first tuning pass changes a value.

**Provisional coverage.** AC-47 to AC-52 depend on GDDs that do not exist yet. **Not testable as written:** rule 2 (ids never renamed or removed after shipping) is a process rule until a snapshot of shipped ids is committed (AC-53 pins today's three); a lead or headroom exactly at its threshold is testable only to the 1e-9 tolerance of L3.

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition must also wait for this table (and for Fish & Pool Data) to be Ready and end in BootError when either is Invalid (AC-49); one amendment can cover both | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | **The rating cannot change with the lure as the GDDs stand**: the rating uses challenge, quality and player power only, so the picker could show one rating for every lure, and the spinner would do little for Pike (even at 3 m, a Super hard Pike needs 63% of the time in the bar). The user chose to let a lure change the rating. A proposed formula: `challenge_eff = challenge × challenge_mult × (1 − meter_reduction) / sqrt(1 + bar_size_bonus)`, which lets the spinner drop a Normal Pike from Super hard to Hard (2.20 to 1.47) and a Normal Perch from Medium to Easy; the hooked fish's rating in the duel must use the same lure | Difficulty Rating GDD (and Catch Roller) | When they are designed |
| 3 | `quality_bonus` is defined here only as an amount added to the quality chance; how it spreads over the four tiers, the total limit for lure plus hat, the start-meter floor (3 m) and the bar cap are the Catch Roller's | Catch Roller GDD | When it is designed |
| 4 | The Inventory owns the starting stock (the economy review recommends keeping 2 Worms and not forcing a shop visit, with a one-time highlight on the lure shelf after the first sale), the Lure slot default (it must not silently spend a lure on an Easy cast) and any stack cap | Inventory & Currency GDD | When it is designed |
| 5 | Shop availability and gating (all lures from the first visit, or unlocked by level), and rounding of prices | Shop GDD | When it is designed |
| 6 | **Glow bait loses a little coin on most fish**: a 0.25 quality bonus is worth only about 6% of a fish's price, so it is a collection lure for XP, Perfect catches and the Fishdex. Accepted by the user. Re-check the prices once the Catch Roller's real quality roll exists; a lure should repay itself only on Hard and Super hard fish, and the economy review suggests pricing later lures at about 6–12% of the target species' value and under about 20% of an average cast | Economy (this GDD, later pass) | After the Catch Roller |
| 7 | A lure icon and visual identity; the table has no `icon` field yet | Art bible, then this GDD | When the art bible exists |
| 8 | `BLURB_MAX` 36 and the effect text must be checked against the real game-area width and against translation | UX spec for the lure picker | When it is specified |
| 9 | How the table is stored and loaded, whether loaded tables are copied from the source, and how "read-only" is enforced in GDScript | ADR (`/architecture-decision`) | Architecture phase |
| 10 | Rule 2 (ids never renamed or removed) can only be tested once a snapshot of shipped ids is committed | Release process | Before the first release |
| 11 | A fourth lure (the Golden fly of PLAN.md §9) is not in the MVP; the caps leave room for it (L4) | Content | Post-MVP |
| 12 | All three lures' numbers are placeholders; the worm's +30% bar matters only as much as the Reel's marker size allows, and the spinner's value depends on the rating change of question 2 | Balance pass | After play testing |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the lure table and the constants under Formulas are the knobs, each with its range.
