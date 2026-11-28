# Hats

> **Status**: Designed (2026-11-17; pending an independent `/design-review` in a fresh session; CD-GDD-ALIGN skipped, Lean mode; revised after the first `/design-review` (NEEDS REVISION, 4 blocking items fixed; a re-review in a fresh session decides approval); the neighbouring-GDD amendments H1 to H11 are listed in Dependencies and H1, H5 and H8 are applied)
> **Author**: user + agents
> **Last Updated**: 2026-11-17
> **Last Verified**: 2026-11-17
> **Implements Pillar**: None (no pillars file; serves the brief's "turn your catch into better gear and hats")

## Summary

Hats is the read-only table of the hats the player can own and wear, and the one place that says what each does. Every hat has a single flavour (it pulls the pool spawner toward the night pool, shifts bites toward rarer fish, or raises the chance of a better-quality fish); the Yellow Hat is the free starter with no effect, and three more are bought in the Shop for 150, 450 and 1,200 coins. It gives the coins from selling fish a second thing to buy after the gear and lets the player lean a session toward a rarer or better catch, and it never gates a pool, a lure or a duel.

> **Quick reference** — Layer: `Foundation` · Priority: `Vertical Slice` · Key deps: `Fish & Pool Data (pool-type ids at load, by argument)`

## Overview

Hats is the read-only table of the hats the player can own and wear, and the one place that says what each hat does. The player wears one hat at a time. A hat changes the fishing in exactly one way, its **flavour**: it pulls the pool spawner toward one kind of pool (a spawn boost), it shifts bites toward rarer fish (luck), or it raises the chance of a better-quality fish (quality). The Yellow Hat, worn from the first minute, has no effect and no price; the three other hats of this version are bought in the Shop with coins, one for each flavour.

The system is pure data and pure lookups, with no scene and no state of its own. It holds each hat's id, name, price, flavour and the numbers of that flavour. It answers three questions for other systems and nothing else: what the worn hat adds to the Catch Roller (`rarity_shift` and `quality_bonus`, both 0 for a hat without that flavour), what multiplier it gives each pool type in the Pool Spawner (`hat_boost`, 1 for a type it does not touch), and what a hat is called and costs (for the Shop and the Inventory screen). What the player owns and wears stays in the Inventory, which stores hat ids only; what a hat draws as on the character belongs to Player Character & Movement, which only needs the id.

The player feels hats as a small choice. A hat is not needed to fish and never gates a pool, a lure or a duel, but it gives the coins from selling fish a second thing to buy after the gear, and it lets the player lean a session toward the rare night pike, a rarer catch or a better-quality fish. Without it the Inventory has no Hat slot to fill (the Inventory cannot start in the game without this table) and the brief's "turn your catch into better gear and hats" has only half its sentence. Species boosts, which the systems index first mentioned, are left out: the rarity shift already moves bites toward rarer species, and the Catch Roller has no input for a species-specific boost.

## Detailed Design

### Core Rules

**1. Data only.** This system holds a table and answers lookups. It does not record which hats the player owns or wears, does not sell a hat, and does not apply an effect to a catch or a spawn. The table is loaded once at boot, validated (rule 10) and never changed while the game runs.

**2. Identifiers.** Every hat has an `id`: lowercase letters, digits and underscores, starting with a letter, unique in the table. The id is what the Inventory and the save store (a set of owned ids and the worn id), so an id is **never renamed, reused or removed** once the game has shipped with it; the `name` is display text and may change. The **first row is the starter hat, `yellow_hat`**, which the Inventory and Player Character & Movement already name. New hats are added as new rows at the end; the lookup that lists the hats returns them in file order, and that order is the order the Shop and the Inventory screen show them. "No hat" is not a row: it is the empty text or `null`, the same value the Inventory's Hat slot uses for none (rule 6).

**3. The hat row.** A hat has these fields:

| Field | Meaning |
|---|---|
| `id`, `name` | Identity and display name |
| `blurb` | One short phrase shown under the name in the Shop and the Inventory screen (what the hat is for), at most `HAT_BLURB_MAX` characters |
| `rarity_shift` | The luck effect: the amount added to the Catch Roller's rarity shift `r` (0.10 moves 10% of each rarity tier's weight up one tier). 0 for a hat without the luck flavour |
| `quality_bonus` | The amount added to the Catch Roller's quality bonus `q` (0.05 is 5 percentage points). 0 for a hat without the quality flavour |
| `pool_boosts` | A map from pool-type id to a multiplier above 1 that scales that type's weight in the Pool Spawner's choice of a new pool. Empty for a hat without the spawn flavour |
| `price` | What the Shop charges, in coins, a whole number from 1 to `HAT_PRICE_MAX`; 0 only for `yellow_hat`, which is not for sale |

Every effect is 0 or more (an empty map counts as 0), and a boost is above 1, so a hat never lowers a fish's odds of a rarer tier, a quality chance or any pool type's weight. That guarantee is about weights, not shares: the Pool Spawner normalises, so boosting one pool type lowers the share of every other type (Formulas H4), and a `moon_cap` worn with starter gear trades pools that gear can win for pools it cannot. Wearing no hat is the baseline. A hat cannot be sold back and has no sell price.

**4. One flavour per hat.** Each hat other than the starter has exactly one of the three effect groups non-neutral (`pool_boosts` non-empty, `rarity_shift` above 0, or `quality_bonus` above 0) and the other two neutral, so the player can read what a hat does from its name and blurb, and the roster can be balanced one flavour at a time. The exact numbers are in Formulas; the intent is fixed here:

| id | Flavour | Intent | Mostly helps with |
|---|---|---|---|
| `yellow_hat` | none | The starter. Free, owned and worn from a new game, no effect | Nothing: the baseline everything else is measured against |
| `moon_cap` | spawn | Pulls the Pool Spawner toward the `moonlit_pool`, the violet night pool whose fish table is mostly Pike | Dusk, dawn and night, when that pool can appear at all (by day it stays rare even boosted); reaching the night Pike for the Fishdex. Useful only with gear that can win a Super hard Pike |
| `clover_hat` | luck | A rarity shift: more of the bites in a pool are the pool's rarer species | Only pools whose fish table has more than one rarity tier: today the `deep_pool` and the `moonlit_pool`, where it means more Pike (the starter data has no rare species). It changes nothing in the `silver_shoal` or the `reed_pool` |
| `angler_cap` | quality | A quality bonus: more Fine to Perfect fish | More stars, more XP and better Fishdex bests; the gain in coins is small (about 1.7% of a fish's sell price), so it is not an income hat |

The ids `clover_hat` and `angler_cap` are proposals, as are the names; they become permanent when the game ships with them (rule 2). The three flavours are each best at a different thing, so no hat is better than another at everything (check V9 below warns about the opposite case). The effects are small by design; the Shop text must say where each hat works (Amendment H8).

**5. Effects are inputs, not outcomes.** This system defines what each field means; the formulas that turn `rarity_shift` and `quality_bonus` into a bite table and a quality chance belong to the Catch Roller, and the formula that turns `pool_boosts` into a pool's weight belongs to the Pool Spawner. Both receive a hat's numbers as plain arguments, so neither needs to know this table's layout (each GDD already says so). The effect of a hat on the shown difficulty rating exists only through the Catch Roller's `table_for` (the worn hat's `rarity_shift` changes which fish can bite, so the pool tile's rating and the lure picker use the same adjusted table); this system does nothing for the rating itself.

**6. Wearing is the Inventory's.** The player owns any number of hats and wears **one or none**. The Inventory holds the owned ids and the Hat slot, enforces that the worn hat is owned, and announces a change of the `hats` part. This system does not track what is worn. "No hat" (the empty text or `null`) is a legal state: it has zero effects and an empty boost map, exactly like `yellow_hat`, so no caller needs a special case for it. A hat with an effect changes the next catch and the next spawn only; it never changes a catch plan already made or a pool already on the island (the Spawner chooses a pool's type when the pool is created, the Roller rolls once per cast). **Who passes the worn hat on:** the Inventory is passive and calls nobody. The scene that owns the Player and the island (the Overworld glue, Amendment H6) listens to the Inventory's `hats` announcement and, on every announcement, at a new game and after a load, calls `set_hat(id)` on the Player, reads `effects(id)` for the Catch Roller's request and `pool_boosts(id)` for the Spawner's `hat_boost`, so the drawn hat and the rated hat cannot differ.

**7. Buying.** A hat is bought in the Shop with coins. The price is flat and unconditional: this table's `price`, with no level gate, discount or other pricing source. The Shop decides what it lists and when. The Inventory performs the purchase as one atomic change, in the way `buy_gear(id)` does for gear: `buy_hat(id)` reads the price from this table at call time, and the checks run in this order, first failure wins: the inventory is Active (`not_ready`), the id exists (`unknown_id`), the hat is not owned already (`already_owned`), the coins cover the whole price (`insufficient_coins`); on success the coins go down by the price and the id is added. Spending the last coin is legal. `yellow_hat` (price 0) is owned from a new game and cannot be lost, so `buy_hat(yellow_hat)` is `already_owned` and the Shop never lists it. There is no sell-back and no way to lose a hat. A price changed after the game shipped refunds nothing and applies to later purchases only. A hat granted by `grant_hat` (a future Fishdex reward) is owned without a purchase and its price is then irrelevant. The Inventory's `buy_hat` operation (amendment H1, applied) adds the id and does not wear the hat, as with a bought gear piece; the Shop then wears it by calling `equip_hat`, with a one-tap undo (Shop rule 8, which closes Open Question 2).

**8. Lookups.** The system exposes read-only lookups, each of which returns a copy so a caller cannot change the table:

- `hat(id)`: the whole row of a real hat id (an unknown id, or "no hat", is not a row and returns `unknown_id`);
- `effects(id_or_none)`: `{rarity_shift, quality_bonus}`, the two numbers the Catch Roller takes, for a real id or for "no hat" (both 0);
- `pool_boosts(id_or_none)`: the `pool_boosts` map for a real id or for "no hat" (the empty map), for the Pool Spawner's `hat_boost` argument; a pool type not in the map is not boosted (the Spawner treats it as 1);
- `hats()`: all rows in file order;
- `price(id)`: the price of a real id (0 for `yellow_hat`).

Every lookup returns `{ok: true, value}` (`value` is the row, the record `{rarity_shift, quality_bonus}`, the map, the list of rows in file order, or the price as a whole number) or `{ok: false, code, subject}`. An id that does not exist (or is not text) is `unknown_id` with `subject` the id as given, converted to text, never a default hat; a `StringName` id is read as its `String`; the caller treats the effect as absent. The Inventory only ever holds known ids, so this matters for an old save or a removed id.

**9. Scale of the effects.** The effects are deliberately small next to the lures and the pool-size shift: they add to those in the Catch Roller's capped sums. The table limits are derived so that a hat is never cut off by a cap: `HAT_RARITY_MAX` is at most `RARITY_SHIFT_MAX` minus the largest pool-size `rarity_shift` (0.50 − 0.30 = 0.20), and `HAT_QUALITY_MAX` is at most `QUALITY_BONUS_MAX` minus `LURE_QUALITY_MAX` (0.60 − 0.50 = 0.10) (Formulas H1). Those inputs belong to other GDDs, so the load takes them as a `context` argument and warns when they no longer hold (a lowered cap would silently truncate hats); without the context that check is skipped and the result says so. `HAT_BOOST_MAX` is sized from the Pool Spawner's mix for the moon pool only (Formulas H4); a boost on any other pool type needs its own H4 check before it ships (Open Question 12).

**10. Validation.** After the table is read, one ordered validation runs and **collects every failure**:

- **V0** The table exists and is a list of records.
- **V1** Every id matches the id pattern and is unique (one failure per duplicated id: its `row_id` is that id and its `detail` lists the 0-based positions of every row that shares it); every `name` is non-empty (at least one character that is not white space) and unique in the table (compared exactly, so a name with surrounding spaces or another case is a different name); the first row's id is `yellow_hat` (if it is not, one failure with the first row's id as `row_id`, field `id` and a `detail` naming `yellow_hat`). A `StringName` id is read as its `String`.
- **V2** Every `rarity_shift` and `quality_bonus` is a finite number in its range (Formulas): `rarity_shift` 0 to `HAT_RARITY_MAX`, `quality_bonus` 0 to `HAT_QUALITY_MAX`.
- **V3** Every `pool_boosts` is a map whose keys are strings and whose values are finite numbers above 1 and at most `HAT_BOOST_MAX`; an empty map is valid.
- **V4** Every `price` is a whole number (a value with no fractional part counts as whole): `yellow_hat` is 0 and every other hat is from 1 to `HAT_PRICE_MAX`.
- **V5** Every `blurb` is non-empty (at least one character that is not white space) and at most `HAT_BLURB_MAX` characters, counting each character once and counting white space.
- **V6** The one-flavour rule: `yellow_hat` has all three effect groups neutral; every other hat has exactly one non-neutral group. A hat with none fails with an empty `field` and the `detail` "no flavour"; a hat with two or more fails with an empty `field` and a `detail` that lists the non-neutral groups in the order `rarity_shift`, `quality_bonus`, `pool_boosts`. V6 is not run for a row that has a V2 or V3 failure, so one fault in one field (including a fault in a neutral field, such as a `quality_bonus` of NaN on `moon_cap`) never produces a second failure.
- **V7** The table has at least one hat (the starter), and every constant of Formulas is a finite number inside its stated range.
- **V8** Every pool-type id named in any `pool_boosts` exists in Fish & Pool Data (the load takes the list of pool-type ids as an argument; the same check is Fish & Pool Data's AC-52). A hat naming a type that does not exist fails the load rather than boosting nothing (one failure per unknown key, the `detail` naming it; compared exactly, so `Moonlit_pool` is unknown). A map that failed V3 is skipped. If `pool_type_ids` is not a list (Fish & Pool Data is not Ready), nothing is checked and `load` is refused (see the load call below); an empty list is a list, and then every key is unknown.
- **V9 (warning)** A hat is *dominated* when another hat has each effect at least as high and a price at most as high, with at least one of those comparisons strictly better; for `pool_boosts` the comparison is made per pool type, with a type missing from a map counting as 1. Each dominated hat is reported once, naming the first dominating hat in file order. It is a warning because later tiers of one flavour are expected (each dearer and stronger) and the roster of this version has one hat per flavour.
- **V10 (warning, code `v10_boost_scope`)** One hat's `pool_boosts` names every pool type of Fish & Pool Data with the same factor, or two hats have the same non-empty `pool_boosts` map: equal factors on every type leave the shares unchanged, because the Spawner normalises, so the hat does nothing; an identical map is a duplicate hat. Empty maps are not compared (`yellow_hat`, `angler_cap` and `clover_hat` all have one).

Fields the table does not define (for example a `sell_price`) are ignored.

**The load call and its result.** `load(rows, pool_type_ids, context)`:

- `rows` is the parsed data file, `{hats: [...], constants: {...}}`; `constants` holds the eight constants of Formulas.
- `pool_type_ids` is the list of Fish & Pool Data's pool-type ids. `null`, absent or not a list means Fish & Pool Data is not Ready: `load` returns `{ok: false, code: "not_ready"}` with empty `failures`, `warnings` and `skipped`, checks nothing, and the state does not change (it stays Unloaded, or Invalid if the call came from Invalid; the `state` in the result reports it).
- `context` is a Dictionary with the keys `RARITY_SHIFT_MAX`, `QUALITY_BONUS_MAX`, `LURE_QUALITY_MAX` and `max_size_rarity_shift`. The ceiling check H1 is **skipped** when `context` is not a Dictionary, lacks a key, or has a value that is not a finite number (text such as `"0.5"` included); `load` still succeeds and `skipped` names the check.
- The result is `{ok, code, state, failures, warnings, skipped}`: `code` is `invalid_data` when any of V0 to V8 fails (state Invalid), `already_loaded` when called while Ready, otherwise `ok` is true and the state is Ready. A `skipped` entry is `{code, reason}`.
- A failure or warning is a record `{code, table, row_id, field, detail}`: `table` is `hats` or `constants`; `row_id` is the hat's id as given (empty for the whole table or a constant); `field` is the field's name or empty when the record concerns a whole hat. **Codes:** failures `v0_structure`, `v1_identity`, `v2_effect`, `v3_boost`, `v4_price`, `v5_blurb`, `v6_flavour`, `v7_empty_table`, `v7_constant`, `v8_pool_type`; warnings `h1_cap_slack`, `h5_dominated` (V9), `h5_flavour_lead`, `h5_cap_headroom`, `v10_boost_scope`.
- **Order:** failures by check number V0 to V8, then row order, then field order within a row (`id`, `name`, `rarity_shift`, `quality_bonus`, `pool_boosts`, `price`, `blurb`); warnings in the order `h1_cap_slack` (rarity, then quality), `h5_dominated`, `h5_flavour_lead`, `h5_cap_headroom` (these two grouped by effect in the order rarity, quality, boost, and within one effect in file order; `h5_dominated` in file order of the dominated hat), `v10_boost_scope`. Validation never stops at the first failure.
- **Missing values:** a missing key, `null` or a wrong type is a failure of that field's check; it is never read as 0 or as an empty map. A constant that fails V7 is reported by V7 only, and a check that needs it is not run for that constant. The design checks (H1, H5, V9, V10) run only when V0 to V8 report no failure.
- **Tolerance:** a computed number meets a limit when it is within `EPS` of it on the passing side, with `EPS` = 1e-9 (a constant of the design, not a tuning knob). It is needed because `0.60 − 0.50` is `0.09999999999999998` in doubles, so the shipped data would otherwise raise a false cap warning.
- **Counting:** V5 counts Unicode code points (the `length()` of a GDScript `String`), once each, white space included. Ids and names have no length limit of their own.

- **Other result shapes:** every `load` result has the six keys. `not_ready` is `{ok: false, code: "not_ready", state: <the state before the call: "unloaded" or "invalid">, failures: [], warnings: [], skipped: []}`. `already_loaded` is `{ok: false, code: "already_loaded", state: "ready", failures: [], warnings: [], skipped: []}` and is checked first, so a call while Ready is `already_loaded` whatever `pool_type_ids` is.
- **Structure (V0):** `rows` not a Dictionary, `rows.hats` missing or not a list, or `rows.constants` missing or not a Dictionary each give one `v0_structure` failure (table `hats` or `constants`) and that part is checked no further; a row that is not a Dictionary fails for that row only, naming its position.
- **Details:** positions in a `detail` are 0-based indexes into the `hats` list. `v7_empty_table` is reported before `v7_constant`. V1 reports, per row, in this order: id pattern, duplicate id, name, then the first-row rule.
- **Text rules:** an id must match `[a-z][a-z0-9_]*` as a whole (a trailing newline or any other character fails). "White space" is what GDScript `strip_edges()` removes (space, tab, newline, carriage return), so a name or blurb of only those is empty. The `subject` of `unknown_id` for a `null` or `""` id is the empty text.
- **Copies and helpers:** `load` copies the rows and constants it keeps, so changing `rows` afterwards changes no lookup. The helpers used by tests are `flavour_lead(rows, effect)` returning `{leader_id, strength}` and `cap_headroom(rows, effect, ceiling)` returning the headroom of the best hat, where `effect` is `rarity_shift`, `quality_bonus` or `pool_boosts` (the boost measured as `B_max − 1`, against `HAT_BOOST_MAX − 1`).

A failure or warning about a whole hat has an empty `field`. A load with any failure returns `invalid_data`.

**11. What it does not do.** It does not store ownership or the worn hat, spend or grant coins, draw the hat on the character, choose what the Shop stocks, run any roll, or boost any species directly (a hat's luck is the rarity shift only; a species-specific boost is out of this version, Open Question 1).

### States and Transitions

| State | Meaning | Entered by | Left by |
|---|---|---|---|
| Unloaded | The table has not been read | Game start | `load` |
| Ready | Every check passed (warnings allowed); lookups answer | `load` with no failure | Never |
| Invalid | One or more checks failed | `load` with a failure | A new `load` request (Retry from the boot error screen), after the boot has re-read and re-parsed the data file |

Lookups are answered only in Ready; otherwise they return `not_ready`, never an empty or default answer. There is no built-in fallback table: an Invalid result lists every failure and the game does not start with bad data, because the Inventory cannot start without this table. `load` while Ready is refused with `already_loaded`.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs are amended (Dependencies).

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Inventory & Currency | Referenced by; reads | Hat ids, the id `yellow_hat` (owned and worn at a new game), the price at purchase (`buy_hat`, amendment H1); it validates the worn hat against the owned set and stores ids only | Inventory owns ownership and the slot; this system owns the table |
| Catch Roller | Reads | `effects(worn)`: `rarity_shift` and `quality_bonus`, passed in as arguments (0 and 0 for no hat) | This system defines what the numbers mean; the roller owns the formulas and the caps |
| Pool Spawner | Reads | `pool_boosts(worn)`: a map of pool-type id to multiplier, passed as the `hat_boost` argument of `start` and `tick`. The caller reads it when the hat changes (the Inventory announces the `hats` part) and passes the same map each frame, so no lookup runs per frame | This system defines the multipliers; the Spawner owns how they scale a weight |
| Shop | Reads | `hats()`, `hat(id)`, `price(id)`: names, blurbs, effects and prices in file order; it does not list `yellow_hat`, and it keeps an owned hat in the list marked as owned (Shop rule 3) | Shop owns what it stocks and when |
| Inventory & Equipment Screen | Reads | Names, blurbs and effects of the owned hats, in file order, for the five-tile paper-doll and the hat picker | The screen owns layout |
| Player Character & Movement | Indirect | The worn hat id, set by the Overworld glue (rule 6) through `set_hat(id)`; no Hats lookup is needed to draw it, and an id the table does not define draws no hat | Player Character owns the drawing |
| Fish & Pool Data | Checked against | The pool-type ids a hat names (V8, test AC-52 there); it also names rarity tiers and species that a hat's effect works on indirectly, but this table names no species | Fish & Pool Data owns the ids |
| Fishdex | Possible later | A hat as a milestone reward through `grant_hat(id)` (Fishdex Open Question 7); nothing in this version | Fishdex owns its milestones |
| Save & Load | Stores ids | The owned ids and the worn id (in the Inventory part), never an effect or a price | Save owns the file |
| Scene Flow & Transitions | Provisional | An Invalid result must end boot in the BootError screen, and the boot must wait for this table (the shared boot amendment) | Scene Flow owns the boot |

> **→ becomes an ADR**: how the table is stored and loaded, and how "read-only" is enforced in GDScript, is the same technical decision as for Fish & Pool Data, Gear and Lures (`/architecture-decision`), not for this GDD.

## Formulas

Proposed by `systems-designer` (effect sizes, ceilings, spawn boost) and `economy-designer` (prices), both consulted in Lean mode for this section only, and adopted with the user's choices of 2026-11-17. The sums of the Catch Roller and the Pool Spawner were recomputed in the main session and match. All constants live in this system's data file with a `HAT_` prefix so none can clash with another GDD's limit (the `PRICE_MAX` clash of Gear and Lures is the reason). Hat effects are inputs: H2 to H4 are illustrations of formulas that other GDDs own, and H1, H5 and H6 are this system's own checks.

### The shipped roster (the data these formulas were sized on)

| id | name | flavour | effect | price | blurb (at most `HAT_BLURB_MAX` characters) |
|---|---|---|---|---:|---|
| `yellow_hat` | Yellow Hat | none | none | 0 | Your trusty starter hat. |
| `angler_cap` | Angler's Cap | quality | `quality_bonus` 0.07 | 150 | More Fine or better fish |
| `clover_hat` | Clover Hat | luck | `rarity_shift` 0.15 | 450 | More Pike in deep pools |
| `moon_cap` | Moon Cap | spawn | `pool_boosts` `{moonlit_pool: 3.0}` | 1,200 | Brings out the moon pool |

The file lists them in this order: the starter first (rule 2), then by price, so the Shop shows a ladder. Names, blurbs and the ids other than `yellow_hat` are proposals until the game ships (rule 2). The three effect values are the user's choice among a proposal, a bolder set at the ceilings (no cap headroom) and a weaker one (an `angler_cap` tied with the spinner); `moon_cap`'s 3.0 stays provisional until the Pool Spawner simulation of Open Question 3 is run. A blurb is one line of at most 24 characters: at the HUD's 6 px per glyph that is 144 px, which fits beside a 16 px icon on the 180 px view; the effect line and the "where it works" text are separate lines owned by the Shop and the screens (Amendments H8 and H9).

### Constants

| Constant | Value | Safe range | Source | What it limits |
|---|---:|---|---|---|
| `HAT_RARITY_MAX` | 0.20 | 0.10 to 0.20 | data file | Largest hat `rarity_shift` (V2). Derived: `RARITY_SHIFT_MAX` 0.50 − largest pool-size `rarity_shift` 0.30 |
| `HAT_QUALITY_MAX` | 0.10 | 0.05 to 0.10 | data file | Largest hat `quality_bonus` (V2). Derived: `QUALITY_BONUS_MAX` 0.60 − `LURE_QUALITY_MAX` 0.50 |
| `HAT_BOOST_MAX` | 5.0 | 3.0 to 5.5 | data file | Largest `pool_boosts` multiplier (V3). Sized for the **moon pool**: H4 keeps the other types at 20% or more of fresh picks at night. It is not a per-type guarantee (a boost of 5.0 on `silver_shoal` would give it 93% by day), so a boost on any other type needs its own H4 check before it ships (Open Question 12) |
| `HAT_PRICE_MAX` | 9,999 | 2,000 to 99,999 | data file | Largest hat price (V4); the same limit as `GEAR_PRICE_MAX`; 8.3 times the dearest shipped hat, so later tiers at 3 to 5 times a price fit |
| `HAT_BLURB_MAX` | 24 | 16 to 25 | data file | Characters of the one-line description (V5): at 6 px per glyph (HUD `GLYPH_W`) 24 characters are 144 px, which fits beside a 16 px icon on the 180 px view; above about 25 it no longer fits one line |
| `LEAD_MIN_HAT` | 0.05 | 0.02 to 0.10 | data file | The least strength the best hat of a rarity or quality flavour must have, so the effect can be noticed (H5) |
| `LEAD_MIN_HAT_BOOST` | 0.5 | 0.25 to 1.0 | data file | The same minimum for the boost, measured on `B − 1` (H5) |
| `HEADROOM_MIN_HAT` | 0.25 | 0.10 to 0.40 | data file | Share of each ceiling the best hat must leave unused; a warning that fires on purpose when a ladder reaches the ceiling, as the signal to raise the ceiling (and the Catch Roller cap) before adding tiers (H5) |

### H1. Effect ranges and ceilings (checks V2, V3, V7; warning `h1_cap_slack`)

The hat_range formula is defined as:

`in_range(x, cap) = isfinite(x) and 0 ≤ x ≤ cap`; for a boost `isfinite(b) and 1 < b ≤ HAT_BOOST_MAX`. Ceiling condition (checked when the `context` is given): `HAT_RARITY_MAX ≤ RARITY_SHIFT_MAX − max_size(rarity_shift)` and `HAT_QUALITY_MAX ≤ QUALITY_BONUS_MAX − LURE_QUALITY_MAX`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| x | float | any | hat row | A hat's `rarity_shift` or `quality_bonus` |
| b | float | any | hat row | One value of a hat's `pool_boosts` |
| HAT_RARITY_MAX, HAT_QUALITY_MAX, HAT_BOOST_MAX | float | see Constants | data file | The ceilings |
| RARITY_SHIFT_MAX, QUALITY_BONUS_MAX, LURE_QUALITY_MAX, max_size(rarity_shift) | float | 0.50, 0.60, 0.50, 0.30 today | Catch Roller, Lures, Fish & Pool Data, passed in as `context` | The inputs of the ceiling condition |

**Output Range:** true or false per value; a false value is a V2 or V3 failure naming the hat and the field. The ceiling condition is a **warning**, skipped and said so in the result when the `context` is absent or has a non-finite value, never silently passed.
**Example:** `clover_hat` 0.15 ≤ 0.20 is in range. With `RARITY_SHIFT_MAX` 0.50 and a largest pool-size shift of 0.30 the slack is exactly 0.20, so no warning; with `RARITY_SHIFT_MAX` lowered to 0.40 the slack is 0.10 below `HAT_RARITY_MAX` and the warning fires, because a hat of 0.15 would be cut off in a large pool.

### H2. Effect on the bite table (owned by Catch Roller F1)

The hat_bite_shift formula is defined as:

`r = min(RARITY_SHIFT_MAX, rs_pool + rs_hat)`; for a table with two rarity tiers, `uncommon_share = (M_u + M_c × r) / (M_c + M_u)`; while the cap does not bind, `gain = rs_hat × M_c / (M_c + M_u)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| rs_hat | float | 0 to `HAT_RARITY_MAX` | hat row | The worn hat's `rarity_shift` |
| rs_pool | float | 0, 0.15, 0.30 | Fish & Pool Data (pool size) | The pool size's rarity shift |
| M_c, M_u | float | above 0 | pool type's fish table | Summed weight of the common and the uncommon species |
| uncommon_share, gain | float | 0 to 1 | calculated | The uncommon species' share of bites and the hat's gain |

**Output Range:** `gain` is 0 for a table with one tier or with only one rarity present. The share never exceeds 100% because the lower tier keeps a fraction `1 − r` of its weight; the largest values with a hat at `HAT_RARITY_MAX` in a large pool (r exactly at the cap) are deep 70% and moonlit 90%.
**Example:** `deep_pool` (perch 3, pike 2), `clover_hat` 0.15: small pool 40.0% to 49.0%, medium 49.0% to 58.0%, large 58.0% to 67.0% (always +9.0 points, since the cap is not reached, largest r 0.45). `moonlit_pool` (pike 4, perch 1): 80.0% to 83.0%, 83.0% to 86.0%, 86.0% to 89.0% (+3.0). `silver_shoal` and `reed_pool` have one tier or one species: +0. Large `deep_pool` with the hat: perch 3 × 0.55 = 1.65, pike 2 + 3 × 0.45 = 3.35.

### H3. Effect on the quality chances (owned by Catch Roller F2)

The hat_quality formula is defined as:

`q = min(QUALITY_BONUS_MAX, q_lure + q_hat)`; chances `p'_0 = p_0(1 − q)`, `p'_1 = p_1(1 − q) + p_0 q`, `p'_2 = p_2(1 − q) + p_1 q`, `p'_3 = p_3 + p_2 q` (Catch Roller F2); the expected sell or XP multiplier `E = 1.0675 + 0.2575 × q`, where `0.2575 = p_0(m_1 − m_0) + p_1(m_2 − m_1) + p_2(m_3 − m_2)` with the base chances 0.80 / 0.15 / 0.04 / 0.01 and the multipliers 1.0 / 1.25 / 1.5 / 2.0

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| q_hat | float | 0 to `HAT_QUALITY_MAX` | hat row | The worn hat's `quality_bonus` |
| q_lure | float | 0 to 0.50 | Lures | The chosen lure's `quality_bonus` |
| q | float | 0 to 0.60 | calculated | The fraction of each tier's chance moved up one tier |
| p_i | float | 0.80, 0.15, 0.04, 0.01 | Catch Roller data (`BASE_QUALITY_CHANCE`) | Base chance of quality tier i |
| m_i | float | 1.0, 1.25, 1.5, 2.0 | Fish & Pool Data (quality `sell` and `xp` multipliers, equal today) | Value multiplier of tier i |
| E | float | 1.0675 to 1.2220 | calculated | Expected sell or XP multiplier of one fish |

**Output Range:** `E` is linear in `q`: it runs from 1.0675 (q 0) to 1.2220 (q 0.60); a hat alone adds 0 to +0.0258 (`HAT_QUALITY_MAX` 0.10). With a hat at `HAT_QUALITY_MAX` and a lure at its maximum the cap is reached exactly (0.60) and nothing is cut.
**Example:** `angler_cap` 0.07 alone: chances 0.744 / 0.1955 / 0.0477 / 0.0128, `E` 1.0855 against 1.0675 (+1.7%); a Fine fish is 30% more likely (0.150 to 0.1955) and a Perfect one 28% (0.010 to 0.0128). With glow bait (0.25): q 0.32, chances 0.544 / 0.358 / 0.0752 / 0.0228, `E` 1.1499 against 1.1319 (+1.6%). With a spinner (0.05): q 0.12, `E` 1.0984.

### H4. Spawn share with a boost (owned by Pool Spawner F2)

The boosted_share formula is defined as:

`share = B × W_t / (B × W_t + W_o)` (0 when both sums are 0), with `W_t` the summed `base × region × time` weight of the boosted type over the free candidate anchors and `W_o` the same sum over every other type; the ceiling `HAT_BOOST_MAX ≤ [s / (1 − s)] × W_o / W_t` at the worst phase, with `s` = 0.80

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| B | float | above 1 to `HAT_BOOST_MAX` | hat row (`pool_boosts`) | The multiplier for the boosted pool type (1 for a type not in the map) |
| W_t | float | 0 or more | Pool Spawner F2 (weights of fresh picks) | Summed weight of the boosted type |
| W_o | float | 0 or more | Pool Spawner F2 | Summed weight of all other types |
| s | float | 0.80 | constant (design target) | The highest share the boosted type may reach in any phase, so the other types keep at least 20% |

**Output Range:** below 1 for any finite `B`, and 0 when `W_t` is 0 (a boost never revives a type whose weight is 0 at an anchor, in a phase or in its base). It rises with `B` and the others' shares fall: every other type's share is multiplied by `(W_t + W_o) / (B × W_t + W_o)` (0.5448 at night with B 3), and the others' combined share is `W_o / (B × W_t + W_o)`. These are the shares of one fresh pick on an empty island (the Spawner's own convention, with its assumed 4.5 north-west, 13.5 north/north-east/east, 22.5 other sea and 3.5 pond anchors); live occupancy depends on which anchors are free and needs the simulation of Open Question 3. With the Spawner's average of about 7.6 live pools and about 4.5 north-west anchors, the baseline night mix already wants about 3.2 moonlit pools and `B` 3 wants about 5.2, so the north-west anchors saturate and the overflow lands on other sea anchors at 0.5 × `B`.
**Example** (`moonlit_pool`, `W_t` and `W_o` from the Spawner's weights): night `W_t` 108, `W_o` 150.5; dusk and dawn 10.8 and 237.5; day 2.16 and 332.75.

| Phase | no hat | B = 2 | **B = 3 (`moon_cap`)** | B = 4 | B = 5 (`HAT_BOOST_MAX`) |
|---|---:|---:|---:|---:|---:|
| Day | 0.645% | 1.28% | **1.91%** | 2.53% | 3.1% |
| Dusk and dawn | 4.35% | 8.34% | **12.0%** | 15.4% | 18.5% |
| Night | 41.8% | 58.9% | **68.3%** | 74.2% | 78.2% |

At night with `B` 3 the other types fall from silver 23.5%, deep 31.3%, reed 3.4% to 12.8%, 17.1% and 1.8%. The ceiling at night is 4 × 150.5 / 108 = 5.57, so `HAT_BOOST_MAX` is 5.0. With about 7.6 live pools, `moon_cap` gives about 0.9 live moonlit pools at dusk and dawn (0.33 without) and 0.15 by day (0.05): the moon pool stays rare by day. The hat is a pool-**creation** effect: pools already on the island keep the type they had. A pool lives 120 to 240 s (the Spawner's `LIFETIME_MIN` and `LIFETIME_MAX`) unless it is fished first, so for the first minute or two after a swap most pools on the island are still ones created before it; the exact turnover is part of the simulation of Open Question 3.

### H5. Design checks (warnings: dominance, flavour lead, headroom, duplicates)

The hat_checks formula is defined as:

`dominated(a, b) = for every effect e: eff[b][e] ≥ eff[a][e], price[b] ≤ price[a], and at least one of these strict` (a boost map is compared per pool type, a missing key counting as 1) · `strength[e] = max_i eff[i][e]` (for the boost, `B_max − 1` of the hat's largest boost): the best hat of a flavour must be at least this strong, so a ladder of one flavour never warns · `headroom[e] = 1 − eff_max[e] / ceiling[e]` (for the boost, `1 − (B_max − 1) / (HAT_BOOST_MAX − 1)`)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| eff[i][e] | float | 0 to ceiling (a boost from 1) | hat row | Effect e of hat i |
| strength[e] | float | 0 to ceiling | calculated | The value of the best hat at effect e (for the boost, its excess over 1) |
| LEAD_MIN_HAT, LEAD_MIN_HAT_BOOST | float | 0.02 to 0.10; 0.25 to 1.0 | data file | The least strength of the best hat (rarity and quality; boost excess) |
| HEADROOM_MIN_HAT | float | 0.10 to 0.40 | data file | The required unused share of the ceiling |

**Output Range:** the warnings `h5_dominated` (check V9), `h5_flavour_lead` and `h5_cap_headroom`, each naming the hat; none stops the load. For the boost, a hat's value is its largest boost over its map (`B_max`, 1 for an empty map) and its strength is `B_max − 1`. `h5_flavour_lead` (the code keeps its name) fires when the best hat of an effect is weaker than the minimum, naming that hat; it judges each flavour by its own best hat, so a ladder of one flavour (a second, stronger tier), a tie and a copy of the best hat never raise it. An effect that no hat has (all 0, or all maps empty) has no best hat and raises no warning. `h5_cap_headroom` judges the best hat against the ceiling: a ladder that reaches the ceiling warns on purpose, as the signal to raise the ceiling before adding more tiers. Comparisons use `EPS` (rule 10): a strength or a headroom exactly at its minimum passes.
**Example:** strengths 0.15 (rarity), 0.07 (quality) and an excess of 2.0 on the boost against the minima 0.05, 0.05 and 0.5; headroom 0.25, 0.30 and 0.50 against 0.25 (the warning fires only below the minimum, so `clover_hat` at exactly 0.25 passes). An `angler_cap` of 0.08 would have a headroom of 0.20 and fire `h5_cap_headroom`. No hat dominates another: each has an effect the others lack, and `yellow_hat` has none.

### H6. Price check (design-time, not validated at load)

The hat_payback formula is defined as:

`payback_min = price / (gain_per_cast × CASTS_PER_MIN)`, with `gain_per_cast = avg_base_sell × 0.2575 × q_hat` for the quality hat; `≈ 38.4 × rs_hat × deep_share` for the luck hat, where `38.4 = 0.6 × (85.4 − 21.4)` (a deep-pool cast moves `0.6 × rs_hat` of its bites from perch to pike, and a pike is worth 85.4 coins against 21.4 for a perch at the average quality multiplier 1.0675); and `≈ (extra share of casts in the moon pool) × (72.6 − 35)` for the spawn hat (a moon-pool cast is worth about 72.6 coins against the average cast's 35, a difference of 37.6)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| price | int | 1 to `HAT_PRICE_MAX` | hat row | What the hat costs |
| avg_base_sell | float | about 32.8 | assumption (35 coins per cast after tier 4 ÷ 1.0675) | Average sell value of a cast at Normal quality |
| CASTS_PER_MIN | float | about 1.3 | assumption (Gear and Lures pacing) | Casts per minute of play |
| deep_share | float | about 0.25 | assumption | Share of casts made in `deep_pool` (a player fishing only deep pools has 1.0) |

**Output Range:** minutes of play for the hat to pay for itself; it is a design aid, not a rule. **Estimates with these assumptions:** `angler_cap` 0.07 gains about 0.59 coins per cast, 0.77 per minute, payback about 195 min (it never pays back inside the gear arc: a trophy purchase); `clover_hat` 0.15 gains about 5.8 coins per deep cast, 1.4 per cast over a mixed island, payback about 240 min (about 60 min if only deep pools are fished); `moon_cap` moves extra casts into the moon pool by phase (H4: +1.3 points of fresh picks by day, +7.7 at dusk and dawn, +26.5 at night, a mean of 11.8 over equal thirds of the day), each worth 37.6 coins more than the average cast, at 1.3 casts per minute: 0.62, 3.74 and 12.95 coins per minute by phase, a mean of 5.77, so a payback of about 208 min at the mean and about 93 min if worn only at night; it pays only with gear that can win a Super hard Pike, and the figures are an upper bound because the north-west anchors saturate (Open Question 3). Percent figures use the post-gear income of 45.5 coins per minute (35 per cast × 1.3): `moon_cap` adds +12.7% at the mean and up to +28% at night, and up to +30% together with `angler_cap` (0.77 coins per minute). At the phase means nothing pays back fast enough to distort the gear pacing; the night figure for `moon_cap` is the first thing the simulation of Open Question 3 must confirm.
**Example (the ladder):** at about 30 coins per minute (the Gear GDD's average over its 3-hour arc, used here for the mid-game), `angler_cap` (150) is affordable after 5 min of income, `clover_hat` (450) after 15 and `moon_cap` (1,200) after 40. The prices are chosen to sit beside the tier-2, tier-3 and tier-4 gear (95 to 145, 360 to 540, 960 to 1,440), so each gear tier has a hat as a second goal; how far into a session each is really bought depends on what the player buys first. The three hats cost 1,800 coins. **Gear total:** the 12 pieces cost 5,310 coins (poles 1,415, reels 2,125, lines 1,770; the tier budgets 120 / 450 / 1,200 sum to 1,770 and the full tier sets cost 360, 1,350 and 3,600), so gear plus hats is 7,110, about 4 hours at 30 coins per minute. The hats do not soak the late-game stock of 100,000 to 270,000 idle coins (1.8% and 0.7%); that sink stays open (Open Question 4).

## Edge Cases

`systems-designer` was not consulted for this section (Lean mode). Review manually before production.

**Loading and the table**

- **If a lookup arrives before `load` has succeeded** (Unloaded or Invalid): `{ok: false, code: "not_ready"}`; never an empty, default or neutral answer. The game does not start, because the Inventory cannot start without this table.
- **If `load` is called while Ready**: `already_loaded`; nothing changes. **If it is called again from Invalid** (Retry on the boot error screen): the file is re-read and every check runs again.
- **If the table has any failure of V0 to V8**: `load` returns `invalid_data` with every failure collected (not only the first), and the state is Invalid. A hat that fails is not partly loaded; there is no fallback table and no built-in `yellow_hat` (the boot error screen shows the failures).
- **If `load` is given no list of pool-type ids, or Fish & Pool Data is not Ready**: V8 cannot run, so the load is refused with `not_ready`, never passed as if the ids had been checked. The refusal changes nothing, and the `state` in its result is the state the system was in before the call (`unloaded` or `invalid`). The boot loads Fish & Pool Data first (the shared boot amendment).
- **If the `context` for the ceiling check is absent or has a non-finite value**: the load still succeeds, and its result lists `h1_cap_slack` as **skipped**, so a check that did not run is not mistaken for one that passed.
- **If the first row is not `yellow_hat`, or `yellow_hat` has a price above 0 or an effect**: V1, V4 or V6 fails. **If a hat other than the starter has a price of 0, a fractional price (150.5), or a price above `HAT_PRICE_MAX`**: V4 fails; a price with no fractional part (150.0) counts as whole.
- **If a hat has two flavours (for example a `rarity_shift` and a `pool_boosts` map), or none**: V6 fails, naming the groups, so a hat the player cannot read from its blurb never loads.
- **If a boost is 1, below 1, not finite, not a number, or its key is not a string; or `rarity_shift` or `quality_bonus` is negative, not finite or above its ceiling**: V2 or V3 fails and nothing is clamped or rounded.
- **If a `pool_boosts` key is a pool type Fish & Pool Data does not have**: V8 fails at load, not at runtime, so a misspelt id is found before the game ships. At runtime the Spawner ignores an unknown key in any case (its AC-16).
- **If two hats share an id or a name, or a name is only white space**: V1 fails (names compare exactly).
- **If the table has only the Yellow Hat**: it loads (V7 needs at least one hat); the Shop then has nothing to sell and shows no hats.
- **If a hat is added later**: it is a new row at the end, never reusing an id (rule 2); V9 and V10 may warn if it dominates or duplicates another, and the warning does not stop the load. A removed id breaks an old save, which the Inventory's `set_state` refuses (an unknown hat id), so ids are never removed.

**Lookups**

- **If an id is not in the table, or is not a string** (a number, a boolean): `hat`, `effects`, `pool_boosts` and `price` return `{ok: false, code: "unknown_id"}` naming the id. The caller treats the effect as absent: the Catch Roller gets `{0, 0}` and the Spawner gets an empty map, so the fisher fishes as with no hat; the game is not stopped.
- **If the id is the empty text or `null` ("no hat")**: `effects` returns `{rarity_shift: 0, quality_bonus: 0}` and `pool_boosts` returns the empty map, both with `ok` true; `hat` and `price` return `unknown_id` (it is not a row).
- **If a caller changes the result of a lookup**: nothing changes in the table; every lookup returns a copy.

**Wearing and effects**

- **If the worn hat is `yellow_hat` or none**: the Catch Roller and the Spawner run exactly as they would without this system (identity: `r = rs_pool`, `q = q_lure`, every pool type's boost 1).
- **If `clover_hat` is worn in a pool whose fish table has one rarity tier** (`silver_shoal`: minnow and perch, both common; `reed_pool`: perch only): the table is unchanged and so is the rating. In `deep_pool` and `moonlit_pool` it shifts bites and can change the pool's shown rating, because the pool tile and the lure picker use the Catch Roller's single adjusted table with the worn hat (`table_for`).
- **If a lure and a hat together ask for more than the Catch Roller's cap**: the Roller caps the total and the plan records the capped value; the hat is never refused. With the shipped lures the largest quality total is 0.32 (`angler_cap` 0.07 with glow bait 0.25) against the cap 0.60, and the largest rarity total is 0.45 against 0.50, so no cap is reached; a cap is reached only with a lure at `LURE_QUALITY_MAX`, which no shipped lure has (the fixture lure of AC-21 and AC-52).
- **If a hat is changed while a duel is running or a pool is targeted**: a duel cannot be changed (it is modal); the catch plan already rolled keeps the effects it was rolled with (rule 6). A hat changed on the island affects the next cast's roll and the next pool the Spawner creates.
- **If the player wears `moon_cap` while walking and changes to another hat before casting**: allowed and accepted. A spawn hat acts when a pool is created, and `clover_hat` and `angler_cap` act when the cast is rolled, so one pool seen under `moon_cap` can be fished under another hat. The cost is a menu swap, the gain at most about +30% income at night in the idealised mix (Formula H6), and it rewards attentive play; no rule locks the hat (the lock option is Open Question 5).
- **If a hat is changed**: pools already on the island keep their type; the new hat's effect reaches only pools created afterwards. A pool lives 120 to 240 s unless it is fished first, so for the first minute or two most pools on the island are still ones created before the change and `moon_cap` does not show its effect at once. The Shop text and the Inventory screen say "new pools" for the spawn hat.
- **If a boosted pool type has no free anchor**: its candidates are just fewer; the draw falls to the other types and nothing breaks. A boost multiplies a weight and never creates a candidate, so it cannot make a pool spawn where its region, phase or base weight is 0.
- **If `moon_cap` is worn by day**: the moon pool stays rare (0.64% of fresh picks without the hat, 1.9% with it); the hat is for dusk, dawn and night.
- **If `moon_cap` is worn with starter gear**: the spawn mix moves toward `moonlit_pool`, whose Pike a starter-gear fisher cannot win (Super hard), and away from the pools that gear can win. The hat is allowed; it is the player's choice, and the Shop text says what it does. It is priced at the tier-4 level (1,200) so that it is bought when gear can win the fight.

**Buying**

- **If the player buys a hat with exactly its price in coins**: allowed, the coins end at 0 (rule 7).
- **If a hat that is already owned is bought again, or `yellow_hat` is bought**: `already_owned`; nothing is taken (the Inventory's check order, rule 7). The Shop does not list `yellow_hat`; it keeps an owned hat in the list marked as owned, and the purchase is refused (Shop rule 3).
- **If the coins do not cover the price**: `insufficient_coins`; nothing changes.
- **If a price is changed after the game shipped**: nothing is refunded to a player who already bought the hat; the new price applies to later purchases.
- **If a price were above the Inventory's `COIN_MAX`** (999,999): the hat could never be bought. The safe ranges overlap (`COIN_MAX` from 9,999, `HAT_PRICE_MAX` up to 99,999), so this can happen with each constant valid on its own; the Inventory's cross-check `HAT_PRICE_MAX ≤ COIN_MAX` (Amendment H1) refuses such a pair at boot.
- **If `grant_hat` gives a hat that is not bought** (a future Fishdex reward): it is owned with no purchase and its price is irrelevant; granting an owned hat succeeds and changes nothing (the Inventory's rule).

## Dependencies

**Upstream (this system needs):** Fish & Pool Data (hard at load, passed in as an argument: the list of pool-type ids that V8 checks; with it not Ready the load is refused, so the boot loads it first). Nothing else: the effects reach the Catch Roller and the Pool Spawner as plain arguments, so neither is a build dependency (the systems-index rows for the Catch Roller and the Pool Spawner already say so). The ceiling check (Formula H1) takes four constants of the Catch Roller, Lures and Fish & Pool Data as a `context` argument, so it adds no build dependency either; it is skipped and reported when the context is absent.

| System | Direction | Strength | What flows | Status of the other GDD |
|---|---|---|---|---|
| Fish & Pool Data | Depends on | Hard at load (by argument) | The list of pool-type ids (V8); the largest pool-size `rarity_shift` for the `context` | Designed; its Hats rows say "Not designed" and its AC-52 is skipped until this exists (H4) |
| Inventory & Currency | Depended on by | Hard (the Inventory cannot start without the table) | Hat ids, `yellow_hat`, `price(id)` at `buy_hat`; the worn hat id | Designed; `buy_hat` added and Hats no longer "provisional" (H1 applied 2026-11-19) |
| Catch Roller | Depended on by (arguments only) | Soft | `effects(worn)`: `rarity_shift`, `quality_bonus` | Designed; names the two fields as its own proposal (H2) |
| Pool Spawner | Depended on by (arguments only) | Soft | `pool_boosts(worn)` as `hat_boost` | Designed; says Hats "will define the boosts" (H3) |
| Fishing Duel | Depended on by (arguments only) | Soft | The worn hat's `effects` go into its roll request (0 until Hats exists), handed over by the Overworld glue (rule 6) | Designed; calls Hats "provisional" and "Not designed" (H11) |
| Pool Interaction & Entry | Depended on by (arguments only) | Soft | `effects(worn)` for the pool tile's rating through `table_for`; it re-rates when the hat changes | Designed; same "Not designed" rows (H11) |
| Lure Picker & Catch Result | Depended on by (arguments only) | Soft | The worn hat's effects in the picker's context | Designed; same "Not designed" rows (H11) |
| Shop | Depended on by | Hard for hat sales | `hats()`, `hat(id)`, `price(id)` | Designed (`shop.md`); H8 applied there |
| Inventory & Equipment Screen | Depended on by | Hard for the hat tile and picker | Names, blurbs, effects of owned hats in file order | Not designed (H9) |
| Player Character & Movement | Indirect | None | The worn id arrives from the Overworld glue (rule 6) by `set_hat(id)`; four hat looks are needed (Visual/Audio) | Designed; names `yellow_hat` and `set_hat` (no amendment) |
| Lures, Gear & Stat Engine | Context only | None | `LURE_QUALITY_MAX` for the Formula H1 context; the Gear tier budgets and prices for Formula H6 | Designed; Lures needs a safe-range note and a blurb-width note (H10); the gear-total wording belongs to the Fishdex (H7) |
| Fishdex | Possible later | None in this version | A hat as a milestone reward via `grant_hat` (its Open Question 7) | Designed; wording amendment H7 |
| Save & Load | Indirect | None | Stores the Inventory's hat ids; never a Hats value | Not designed |
| Scene Flow & Transitions | Indirect | Soft | The boot waits for this table and stops on an Invalid result (shared amendment H6) | Designed |

### Amendments to other GDDs (H1, H5 and H8 applied)

**Naming.** In this GDD "Amendment Hn" (H1 to H11, below) is a change to another GDD and "Formula Hn" (H1 to H6) is a formula of the Formulas section; a bare "(H4)" in a Dependencies row means the amendment. **Schedule.** H1 to H4, H7, H10 and H11 are applied before the Core layer is reviewed (H1, H5 and H8 are already applied; H8 lives in `shop.md`) (the Inventory cannot start in the game without H1 and the table; the Catch Roller, Spawner and Fish & Pool Data contradict this GDD, as "provisional" or "Not designed", until then). H6 goes in with the next Scene Flow amendment. H8 and H9 are written into the Shop and Inventory & Equipment Screen GDDs when they are designed. Until they are applied, the Hats ACs that need a neighbour stay provisional.

- **H1, Inventory & Currency (applied 2026-11-19).** Add `buy_hat(id)` beside `buy_gear` and `buy_lure`: it reads the price from the Hats table at call time and runs the checks in this order, first failure wins: `unknown_id`, `already_owned`, `insufficient_coins`; on success one atomic change takes the coins and adds the id, announces `coins` and `hats`, and does **not** wear the hat (as with a gear piece; the Shop wears it with a separate `equip_hat` call, Shop rule 8). Replace "Hats (provisional)" in the rules, interactions and dependency rows with this table; close its Open Question 2 (the Hats table exists, ids `yellow_hat`, `moon_cap`, `clover_hat`, `angler_cap`); add `buy_hat` to the test vocabulary, the `not_ready` list and the property tests; and note in its Open Question 5 that the three hats take 1,800 coins and do not soak the late stock (Open Question 4 here). Also: `buy_hat`'s checks begin with `not_ready` (as `buy_gear`'s do: `not_ready`, `unknown_id`, `already_owned`, `insufficient_coins`); `set_state` and `new_game` keep `yellow_hat` in the owned set (an owned set without it is `invalid_state`, so `buy_hat(yellow_hat)` is always `already_owned`); and a boot cross-check refuses a `HAT_PRICE_MAX` above `COIN_MAX`, as it does for the gear and lure price limits.
- **H2, Catch Roller.** The hat-effect names `rarity_shift` and `quality_bonus` stop being provisional; its Hats row becomes Designed. In the safe-range notes of `RARITY_SHIFT_MAX` and `QUALITY_BONUS_MAX` add the condition that a hat is not cut off: `RARITY_SHIFT_MAX ≥ 0.30 + HAT_RARITY_MAX` and `QUALITY_BONUS_MAX ≥ LURE_QUALITY_MAX + HAT_QUALITY_MAX` (the current notes allow equality with the lure's maximum, at which the hat adds nothing).
- **H3, Pool Spawner.** Its Hats rows (interactions, dependencies) and Open Question 5 are closed: the hat supplies `pool_boosts(worn)` (a map, boosts above 1) as `hat_boost`; a hat acts on pools created after it is worn. Add the simulation of Open Question 3 here to its test plan.
- **H4, Fish & Pool Data.** Its Hats rows change from "Not designed" to Designed; its AC-52 (every id a hat names exists) is run by Hats V8 and stops being skipped; it names the reader of the pool-type ids.
- **H5, Systems index.** Row 17: path `design/gdd/hats.md`, dependencies "Fish & Pool Data (pool-type ids at load, by argument)", status Designed; rows 18, 19 and 23 keep their Hats dependency.
- **H6, Scene Flow & Transitions.** The shared boot amendment also covers the Hats table. The scene that owns the Player and the island (the Overworld glue of rule 6) listens to the Inventory's `hats` announcement and, on every announcement, at a new game and after a load, calls `set_hat(id)` on the Player, reads `effects(id)` for the Catch Roller request and `pool_boosts(id)` for the Spawner's `hat_boost`; the Player GDD's "provisionally the Inventory" is then closed.
- **H7, Fishdex and Gear & Stat Engine (wording).** The gear total is 5,310 coins (poles 1,415, reels 2,125, lines 1,770), not 1,770: the sum of the three tier budgets (120 + 450 + 1,200) is 1,770, and the full tier sets cost 360, 1,350 and 3,600. Fishdex F1 says the 90-coin Fishdex is "about 5% of the roughly 1,770 coins of tiers 2 to 4" and sizes `FISHDEX_BOUND_WARN` 440 as 25% of that; the true shares are 1.7% and 8.3%, which makes the Fishdex reward smaller than stated, so the conclusion stands and only the wording and the rationale of the 440 change. The "about 3 hours" of Gear is the time for gear only (the Gear GDD does not itself state 1,770; only the Fishdex does).
- **H8, Shop (applied in `shop.md`).** Lists `hats()` in file order except `yellow_hat`, with owned hats kept in the list and marked owned, shows the name, blurb, effect and price before buying (the screen reads them from this table), says which pool types each hat works in (`clover_hat`: deep and moon pools; `moon_cap`: new pools, mostly dusk, dawn and night), calls `buy_hat`, and wears the bought hat by calling `equip_hat` with a one-tap undo (Shop rule 8, closing Open Question 2).
- **H9, Inventory & Equipment Screen (when designed).** Shows the Hat tile and a hat picker from the owned ids, with `hat(id)` names and blurbs, and an empty tile for none; the call is `equip_hat`.
- **H10, Lures.** Its `LURE_QUALITY_MAX` safe range (0.35 to 0.60) reaches 0.60, which leaves a hat no room: add that it must not exceed `QUALITY_BONUS_MAX − HAT_QUALITY_MAX` (0.50 today). Its `BLURB_MAX` 36 is 216 px at 6 px per glyph, wider than the 180 px view, so the picker must wrap the blurb or the limit must come down.
- **H11, Fishing Duel, Pool Interaction & Entry, Lure Picker & Catch Result.** Their "Hats (provisional)" and "Not designed" rows become Designed; the worn hat's `effects(id)` reaches each of them from the Overworld glue (rule 6), with `{0, 0}` used when the lookup returns `unknown_id`; Pool Interaction & Entry re-rates the targeted pool when the worn hat changes (its existing rule).

## Visual/Audio Requirements

This system draws and plays nothing; it names four things that other systems draw.

- **Four hat looks on the character**, drawn by Player Character & Movement from the worn id: the Yellow Hat, the Moon Cap, the Clover Hat and the Angler's Cap. Each must read on the 16 × 16 retro fisher in all four facings (down, left, right, up) and be told apart from the others by **shape or mark, not by colour alone** (AC-63): for example a plain round brim and crown (Yellow Hat), a crescent mark on a dark cap (Moon Cap), a clover-leaf mark (Clover Hat) and a visor cap with a small hook or fish mark (Angler's Cap). The colours below are only a hint, since the pool types already own violet (moon pool) and green (reed pool): the Moon Cap leans violet, the Clover Hat green, the Angler's Cap blue-grey and the Yellow Hat yellow.
- **Four 16 × 16 icons** for the Shop list, the Inventory & Equipment Screen's Hat tile and the hat picker, the same glyphs as on the character, with the name beside them as words so nothing is colour alone. An empty Hat tile (no hat) is drawn as an empty tile, never a gap.
- **No new art in the MVP**: the placeholder hat glyphs are code-drawn, like every other sprite of this version. Real art waits for the art bible.
- **Audio**: none is specified here. A purchase cue belongs to the Shop and the audio work later.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the four hat looks and icons are defined only as requirements; after the art bible is approved, `/asset-spec system:hats` can turn them into per-asset descriptions.

## Game Feel

A hat is a small choice that is never needed. Its targets are about reading, not timing, and are checked in the first playtest (AC-62):

- **The player can say what a hat does.** The Shop and the Inventory screen state the effect and where it works in plain words (for example "more Pike in deep and moon pools"), before buying and while wearing. After wearing a hat for ten casts a player asked "what does it do?" answers right (Open Question 6).
- **The effect is felt over a session, not in one cast.** `angler_cap` moves a Fine fish from 15% to about 19.5% of catches and `clover_hat` moves the Pike share by 3 to 9 points; neither is visible in a single catch. The design accepts that and does not promise a per-cast change.
- **A hat never lowers the odds, but it can steer.** No hat lowers a catch's odds, a quality chance or a pool type's weight, and no hat is needed to fish or enter a pool. Two hats can still point the player at harder fish: `clover_hat` moves bites toward Pike and `moon_cap` toward the moon pool, which a fisher with starter gear cannot win; a hat in the wrong place (a `clover_hat` in the `silver_shoal`, a `moon_cap` by day) does nothing. The Shop text says what each hat does, so the choice is the player's.
- **Buying is a milestone.** The three prices (150, 450, 1,200) arrive beside the tier-2, tier-3 and tier-4 gear, so each gear tier has a hat as a second goal; the price is shown before buying and nothing is taken for a refused purchase.
- **A hat change is quick and quiet.** One `equip_hat` gives exactly one announcement of the `hats` part and no scene transition (AC-64); the spawn hat's delay (new pools only, one to two minutes) is said in the Shop text so `moon_cap` does not feel broken.

Hats is not a flashy system: with three of them the choice is small and the long pull of the collection depends on how many hats later content adds (Open Questions 4 and 8).

## UI Requirements

None of its own: this system has no screen. It supplies, for the Shop, `hats()`, `hat(id)` and `price(id)` (name, blurb, effects, price, in file order), and for the Inventory & Equipment Screen the same lookups for the owned hats, with the empty text for none. The screens own the layout, the wording of the effect text, the hat picker and the purchase flow. The HUD does not show the worn hat. 📌 **UX Flag — Hats**: the Shop's hat list (name, blurb, effect words, price, owned state) and the Inventory screen's Hat tile and hat picker belong in `design/ux/shop.md` and `design/ux/inventory-equipment-screen.md`; run `/ux-design` for them before epics are written.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/inventory-currency.md` | The Hat slot and owned hats, `equip_hat`, `grant_hat`, `yellow_hat`, the `buy_gear` check order, Open Questions 2 and 5, `COIN_MAX` | Reads the contract; amendment H1 adds `buy_hat` and closes its Open Question 2 |
| `design/gdd/catch-roller.md` | F1 (rarity shift), F2 (quality), `RARITY_SHIFT_MAX`, `QUALITY_BONUS_MAX`, the provisional `rarity_shift` and `quality_bonus` arguments, `table_for` | Supplies the two effect numbers; amendment H2 |
| `design/gdd/pool-spawner.md` | F2 weights, the `hat_boost` argument and its AC-16, the pool-turnover figures, Open Question 5 | Supplies `pool_boosts`; amendment H3 |
| `design/gdd/fish-and-pool-data.md` | The pool-type ids and their weights, rarity tiers, quality multipliers, size shifts, AC-52 | Reads the ids; check V8; amendment H4 |
| `design/gdd/fishing-duel.md`, `design/gdd/pool-interaction-entry.md`, `design/gdd/lure-picker-catch-result.md` | Their provisional Hats rows; the worn hat's effects handed to the roll, the pool tile's rating and the picker | Readers of `effects`; amendment H11 |
| `design/gdd/lures.md` | The table, validation and formula style this GDD follows; `LURE_QUALITY_MAX`, `BLURB_MAX`, `LEAD_MIN`, `HEADROOM_MIN` | Precedent and context for Formulas H1 and H5 |
| `design/gdd/gear-stat-engine.md` | Tier budgets (120 / 450 / 1,200), the 12 gear prices, `GEAR_PRICE_MAX` | Context for the hat prices (Formula H6); wording amendment H7 |
| `design/gdd/player-character-movement.md` | Rule 9 (the worn hat, `set_hat`, `yellow_hat`) | Draws the hat from the id; no amendment |
| `design/gdd/fishdex.md` | Open Question 7 (a hat as a reward), F1 (the gear total) | Possible later source of `grant_hat`; wording amendment H7 |
| `design/gdd/scene-flow-transitions.md` | The shared boot amendment | Pointer (Amendment H6) |
| `design/gdd/systems-index.md` | Row 17 and its dependents | Source; correction (Amendment H5) |
| `design/game-brief.md` | The MVP list ("the Yellow Hat plus 2-3 simple hats") and the out-of-scope "hat collection screen and 30+ hats" | Source |

Registry entries for this system (added 2026-11-17 in `design/registry/entities.yaml`): the items `yellow_hat`, `moon_cap`, `clover_hat`, `angler_cap` and the constants `hat_rarity_max`, `hat_quality_max`, `hat_boost_max`, `hat_price_max`. `HAT_BLURB_MAX`, `LEAD_MIN_HAT`, `LEAD_MIN_HAT_BOOST` and `HEADROOM_MIN_HAT` are internal to this system and are not registered.

## Acceptance Criteria

Drafted by `qa-lead` against Core Rules 1 to 11, the States, Formulas H1 to H6, the Edge Cases and the Dependencies (Lean mode: the only specialist review of this section). Its 16 gaps in the GDD (the `load` signature and result, the failure codes, the lookup shapes, the cascade and ordering rules, the float tolerance, V6, V8 and V10, the H5 definitions, id handling and code-point counting) were fixed in the GDD before this list was finalised; five of its arithmetic findings were corrected in Formulas and Edge Cases.

**Conventions.** **[Unit]** = a gdUnit4 headless test with no scene and no file I/O (blocking). **[Integration]** = a test with the real data files and the real Inventory, Shop, Catch Roller, Pool Spawner or Scene Flow, or a documented playtest (blocking). **[Integration, provisional]** = depends on an amendment not yet applied (Amendment H1 to H9) or a GDD not yet designed (Shop, Inventory & Equipment Screen, Save & Load); reported as skipped, never as passed. **[Config/Data]** = smoke check. UI screenshots are retained in `production/qa/evidence/`. "Formula Hn" is a formula of the Formulas section and "Amendment Hn" a change to another GDD.

**Test vocabulary** (the storage ADR may rename it): `load(rows, pool_type_ids, context)` returns `{ok, code, state, failures, warnings, skipped}` (rule 10); lookups `hat(id)`, `effects(id_or_none)`, `pool_boosts(id_or_none)`, `hats()`, `price(id)` return `{ok: true, value}` or `{ok: false, code, subject}`; "no hat" is `null` or `""`. **STARTER** is the roster of Formulas: `yellow_hat` (Yellow Hat, 0, no effect, price 0), `angler_cap` (Angler's Cap, `quality_bonus` 0.07, 150), `clover_hat` (Clover Hat, `rarity_shift` 0.15, 450), `moon_cap` (Moon Cap, `pool_boosts` `{moonlit_pool: 3.0}`, 1200), the blurbs of Formulas, and `rows.constants` = `HAT_RARITY_MAX` 0.20, `HAT_QUALITY_MAX` 0.10, `HAT_BOOST_MAX` 5.0, `HAT_PRICE_MAX` 9999, `HAT_BLURB_MAX` 24, `LEAD_MIN_HAT` 0.05, `LEAD_MIN_HAT_BOOST` 0.5, `HEADROOM_MIN_HAT` 0.25; `pool_type_ids` = [silver_shoal, reed_pool, deep_pool, moonlit_pool]; `context` = {RARITY_SHIFT_MAX 0.50, QUALITY_BONUS_MAX 0.60, LURE_QUALITY_MAX 0.50, max_size_rarity_shift 0.30}. A negative test starts from STARTER and changes only what it names (`STARTER with clover_hat.price = 0`); an added row gets a distinct id and name. **CLOVER_COPY**: `clover_cap`, Clover Cap, `rarity_shift` 0.15, price 500. **MOON_TWIN**: `moon_twin`, Moon Twin, `{moonlit_pool: 3.0}`, price 1200. **Reference oracles** are written in the test file from the formulas as stated here and never call production code (`bite_share`, `quality_chances`, `expected_multiplier`, `spawn_share`, `boost_ceiling`, `payback_min`); the production formulas belong to the Catch Roller and the Pool Spawner (group E). Pure predicates `in_range(x, cap)`, `boost_in_range(b, max)`, `ceiling_ok(hat_max, shared_cap, other)`, `is_dominated(a, b)`, `flavour_lead(rows, effect)`, `cap_headroom(rows, effect, ceiling)` are exposed for tests. **Tolerances:** ids, codes, whole numbers and stored values compare exactly; a Dictionary compares as an exact key set; computed numbers compare within `EPS` 1e-9 (limits are met within `EPS` on the passing side; `EPS` applies only to computed values, the H1 and H5 comparisons and the oracles, while a stored value read from a lookup compares exactly); a percentage quoted from Formulas compares after rounding to its printed decimals; no random generator is used. A failing load leaves the system Invalid, and every lookup then returns `not_ready`.

**A. Core rules**

- **AC-01 [Unit] (R1, States)** Given a new instance (Unloaded), `hat("moon_cap")`, `effects("moon_cap")`, `effects(null)`, `effects("")`, `pool_boosts("moon_cap")`, `pool_boosts(null)`, `hats()` and `price("moon_cap")` each return `{ok: false, code: "not_ready"}`; no empty list, neutral effect or default hat, not even for "no hat".
- **AC-02 [Unit] (R1, R10)** Given STARTER, `load` returns `ok` true, state Ready, and `failures`, `warnings` and `skipped` all empty (the cap check passes with the shipped context only because of `EPS`); lookups now answer.
- **AC-03 [Unit] (R1, R5, R11)** The public methods are only `load` and the five lookups and the pure predicates; none of `add`, `remove`, `set_*`, `buy`, `sell`, `grant`, `equip`, `own`, `wear`, `spend`, `unload`, `reset`, `reload` exists. A code-review item confirms the script references no Inventory, Shop, Catch Roller, Pool Spawner, Save, Player or rating symbol and holds no owned or worn field.
- **AC-04 [Unit] (States)** Given Invalid (from `STARTER with clover_hat.price = 0`), `load(STARTER)` gives Ready and empty `failures`. Given Invalid, `load` with `STARTER with angler_cap.price = 0` gives exactly one failure (`v4_price`, `hats`, `angler_cap`, `price`) and not the earlier one. Given Ready, `load` (with STARTER or a changed table) returns exactly `{ok: false, code: "already_loaded", state: "ready", failures: [], warnings: [], skipped: []}`, also when `pool_type_ids` is `null`; `price("moon_cap")` is still 1200 and the lists are unchanged.
- **AC-05 [Unit] (R2, V1)** As the id of `clover_hat`, each of `a`, `a_`, `a_1`, `x9`, `my_hat_2` is accepted; each of `Clover`, `1hat`, `_hat`, `hat-1`, `hat 1`, the empty text, `hatè`, `hat` plus a newline, the number 5, `null` and a missing `id` gives exactly one `v1_identity` failure (table `hats`, field `id`).
- **AC-06 [Unit] (R2, V1)** `STARTER with clover_hat.id = "angler_cap"` gives one `v1_identity` failure (`row_id` `angler_cap`, `detail` lists positions 1 and 2); `Angler_cap` is not a duplicate (one pattern failure). For rows [angler_cap, yellow_hat, clover_hat, moon_cap], and for rows with no `yellow_hat`, there is exactly one `v1_identity` failure for the first-row rule, with the first row's id as `row_id`, field `id` and a `detail` naming `yellow_hat`.
- **AC-07 [Unit] (R2)** After STARTER, `hats()` returns the ids exactly [yellow_hat, angler_cap, clover_hat, moon_cap]. Given a fifth valid hat appended, the first four are unchanged and the fifth is last. Given the order [yellow_hat, moon_cap, clover_hat, angler_cap], `hats()` returns that order and the load succeeds (the verdict does not depend on price order).
- **AC-08 [Unit] (R2, R6, R8)** `hat(null)`, `hat("")`, `price(null)` and `price("")` return `unknown_id`. `effects(null)` and `effects("")` return `ok` true with exactly {rarity_shift 0, quality_bonus 0}; `pool_boosts(null)` and `pool_boosts("")` return `ok` true with the empty map.
- **AC-09 [Unit] (R3)** `hat(id)` returns exactly the STARTER rows, each with exactly seven keys (`id`, `name`, `blurb`, `rarity_shift`, `quality_bonus`, `pool_boosts`, `price`), each `price` a whole number. `STARTER with moon_cap.sell_price = 600` loads and `hat("moon_cap")` still has exactly those seven keys.
- **AC-10 [Unit] (R3, R6)** `effects("yellow_hat")` equals `effects(null)` and `pool_boosts("yellow_hat")` equals `pool_boosts(null)`. Over every hat and every pool type, `rarity_shift` ≥ 0, `quality_bonus` ≥ 0 and the boost (1 for a missing type) ≥ 1.
- **AC-11 [Unit] (R4)** In STARTER `yellow_hat` has no non-neutral group, `angler_cap` only `quality_bonus`, `clover_hat` only `rarity_shift`, `moon_cap` only `pool_boosts`; for every ordered pair of the three non-starter hats the first has at least one effect strictly greater than the second (a boost compared per type, a missing type counting as 1): the measurable form of "no hat is better than another at everything".
- **AC-12 [Unit] (R8, Edge)** In Ready, each of `ghost_hat`, `Moon_cap`, `moon_cap ` (trailing space), the number 5 and `true` returns `{ok: false, code: "unknown_id", subject: <the id as text>}` from `hat`, `effects`, `pool_boosts` and `price`; no default hat is returned and the state stays Ready. A `StringName` `&"moon_cap"` gives the same result as the `String`.
- **AC-13 [Unit] (R8, Edge)** Editing a returned row (including `moon_cap`'s nested map: add a key, change 3.0), a returned `effects` record, a returned `pool_boosts` map, or the list from `hats()` (clear, append, edit an element) changes nothing in the next call; changing the injected `rows` after a successful load changes no lookup.
- **AC-14 [Unit] (R3, R7)** `price` returns 0, 150, 450 and 1200 for the four hats as whole numbers; the three non-starter prices strictly increase in file order and total 1800.

**B. Formulas**

- **AC-15 [Unit, Formula H1]** `in_range(x, 0.20)` is true for 0.15, 0, 0.20, and false (no error raised) for 0.2001, −0.0001, NaN, +INF, −INF, `"0.15"`, `null`, `true`. `boost_in_range(b, 5.0)` is true for 1.0001, 3.0, 5.0 and false for 1, 1.0, 0.5, 0, −3, 5.0001, NaN, +INF, `"3"`, `null`. `ceiling_ok(hat_max, shared_cap, other)` is true for (0.20, 0.50, 0.30) and (0.10, 0.60, 0.50) (the latter only within `EPS`) and false for (0.20, 0.40, 0.30), (0.10, 0.55, 0.50), (0.10, 0.60, 0.5000001).
- **AC-16 [Unit, Formula H1 via load]** Each of these `context` changes gives `ok` true and exactly one warning (`h1_cap_slack`, table `constants`, empty `row_id`, `field` as shown) and no other: `RARITY_SHIFT_MAX` 0.40 and `max_size_rarity_shift` 0.35 (field `HAT_RARITY_MAX`); `QUALITY_BONUS_MAX` 0.55 and `LURE_QUALITY_MAX` 0.55 (field `HAT_QUALITY_MAX`). `RARITY_SHIFT_MAX` 0.50 and 0.60 give none; 0.40 together with `QUALITY_BONUS_MAX` 0.55 gives two warnings, rarity first. All four hats still answer.
- **AC-17 [Unit, Formula H1 skipped]** With `context` absent, `null`, `{}`, a list, STARTER's context with any one key removed, or set to NaN, +INF, −INF or the text `"0.5"`, `load` returns `ok` true, no `h1_cap_slack` warning, and `skipped` holds exactly one entry (code `h1_cap_slack`, a reason). With the full context `skipped` is empty.
- **AC-18 [Unit, Formula H2, oracle]** With `rs_hat` from `effects("clover_hat")`: `deep_pool` (perch 3, pike 2) pike share 0.400 to 0.490 (small), 0.490 to 0.580 (medium), 0.580 to 0.670 (large), gain 0.09 each; a large `deep_pool` with the hat gives perch 1.65 and pike 3.35; `moonlit_pool` (perch 1, pike 4) 0.800 to 0.830, 0.830 to 0.860, 0.860 to 0.890, gain 0.03 each.
- **AC-19 [Unit, Formula H2 limits]** A table with one rarity tier (`silver_shoal`, `reed_pool`) gives gain 0 and raises no division error; a hat at `HAT_RARITY_MAX` 0.20 in a large pool gives r exactly 0.50: `deep_pool` 0.70 and `moonlit_pool` 0.90; with `RARITY_SHIFT_MAX` 0.40 a large `deep_pool` with `clover_hat` gives r 0.40 and share 0.64, not 0.67.
- **AC-20 [Unit, Formula H3, oracle]** `angler_cap` alone (q 0.07) gives chances 0.744 / 0.1955 / 0.0477 / 0.0128 (sum 1) and `E` 1.085525 (1.0855 to four places) against 1.0675, a gain between 1.65% and 1.75%; a Fine fish is 1.3033 times as likely and a Perfect 1.28 times; `E(q)` equals both `1.0675 + 0.2575 q` and the direct sum of chance × multiplier.
- **AC-21 [Unit, Formula H3 combinations and cap]** With glow bait q 0.32: 0.544 / 0.358 / 0.0752 / 0.0228, `E` 1.1499 against 1.1319 (+1.59%); spinner q 0.12: `E` 1.0984; `HAT_QUALITY_MAX` 0.10 with a fixture lure at `LURE_QUALITY_MAX` 0.50 (no shipped lure has one) gives q exactly 0.60 (nothing cut): 0.32 / 0.54 / 0.106 / 0.034, `E` 1.2220; q 0.65 is capped to 0.60; for q in {0, 0.07, 0.12, 0.25, 0.32, 0.60} every chance is at least 0 and the four sum to 1.
- **AC-22 [Unit, Formula H4, oracle]** `spawn_share(B, W_t, W_o)` rounded to the printed decimals: day (2.16, 332.75) 0.645 / 1.28 / 1.91 / 2.53 / 3.1 for B 1 to 5; dusk and dawn (10.8, 237.5) 4.35 / 8.34 / 12.0 / 15.4 / 18.5; night (108, 150.5) 41.8 / 58.9 / 68.3 / 74.2 / 78.2. It returns 0 when `W_t` is 0 (also at B 5.0) and 0 without a division error when both sums are 0; B is read from `pool_boosts("moon_cap")`, giving 3.0.
- **AC-23 [Unit, Formula H4 others and day]** At night with B 3 every other type's share is multiplied by 258.5 / 474.5 = 0.5448 (±1e-4): silver 23.5 gives 12.8, deep 31.3 gives 17.1, reed 3.4 gives 1.8 (each within 0.1 point) and the four shares sum to 100% within `EPS`; by day with `moon_cap` the moon-pool share is at most 2.0% (1.91%): the measurable form of "stays rare by day".
- **AC-24 [Unit, Formula H4 ceiling]** `boost_ceiling(108, 150.5, 0.80)` is 5.5741 (±1e-4); `HAT_BOOST_MAX` 5.0 is at most that; the night share is 78.2% at B 5.0, 79.8% at B 5.5 (below 0.80) and 80.07% at B 5.6 (above it), confirming the top of the safe range 5.5.
- **AC-25 [Unit, Formula H5, dominance]** `is_dominated` is false for all 12 ordered pairs of STARTER hats; true for CLOVER_COPY against `clover_hat` and for (rarity 0.10, price 450) against `clover_hat`; false both ways for identical copies (0.15, 450) and for (0.20, 600) against `clover_hat`; `{moonlit_pool: 2.0}` is dominated by `{moonlit_pool: 3.0}` at an equal price; `{moonlit_pool: 3.0}` and `{deep_pool: 3.0}` do not dominate each other (a missing key counts as 1).
- **AC-26 [Unit, Formula H5, lead]** On STARTER `flavour_lead` gives rarity leader `clover_hat` strength 0.15, quality leader `angler_cap` strength 0.07 and boost leader `moon_cap` strength (`B_max − 1`) 2.0, and the load has no `h5_flavour_lead`; a second, stronger tier of one flavour (a `clover_hat_2` of 0.20) or a copy of the best hat gives none. Each of `angler_cap.quality_bonus` 0.04, `clover_hat.rarity_shift` 0.04 and `moon_cap` boost 1.4 (excess 0.4) gives exactly one `h5_flavour_lead` warning (that hat, that field) and nothing else; quality 0.05 and boost 1.5 (excess exactly 0.5) give none. Injected `LEAD_MIN_HAT` 0.08 gives one warning (quality 0.07) and 0.02 gives none. An effect no hat has (all maps empty) has no leader and no warning.
- **AC-27 [Unit, Formula H5, headroom]** On STARTER `cap_headroom` is rarity 0.25, quality 0.30 and boost 0.50 (within `EPS`) and there is no `h5_cap_headroom`. Each of `angler_cap.quality_bonus` 0.08 (0.20), `clover_hat.rarity_shift` 0.16 (0.20) and `moon_cap` boost 4.1 (0.225) gives exactly one warning; quality 0.075 and boost 4.0 (headroom exactly 0.25) give none. Injected `HEADROOM_MIN_HAT` 0.5 gives exactly two warnings (rarity, quality; the boost at 0.50 passes) and 0.10 gives none.
- **AC-28 [Unit, Formula H6, oracle; design aid]** `payback_min`: `angler_cap` gain 0.5912 per cast and 195.2 min (±0.5); `clover_hat` 450 / (1.44 × 1.3) = 240.4 min mixed and 60.1 min deep-only; `moon_cap` gains 0.62 / 3.74 / 12.95 coins per minute by phase (day, dusk and dawn, night) and a mean of 5.77, so 208.0 min at the mean and 92.6 min at night (±0.5); at 30 coins per minute 150, 450 and 1200 take 5, 15 and 40 minutes; the three hats cost 1800. H6 is not checked at load: `STARTER with angler_cap.price = 9999` loads `ok` true with no price warning.

**C. Validation**

- **AC-29 [Unit, V0]** Each of these loads gives Invalid with a `v0_structure` failure (table `hats`) and no script error: no `rows`, `rows` a number, text or list; `rows.hats` missing or not a list; `rows.constants` missing or not a Dictionary (table `constants`); a row that is a number, `null` or a list (the `detail` gives the 0-based position and the row gives no other failure).
- **AC-30 [Unit, V7 table]** `rows.hats = []` gives exactly one failure (`v7_empty_table`, `hats`, empty `row_id` and `field`) and no script error. A table holding only `yellow_hat` loads `ok` true and `hats()` returns that one row with no design warning.
- **AC-31 [Unit, V1 names]** `clover_hat.name` set to `""`, `"   "`, a tab and a newline, the number 5 or removed gives exactly one `v1_identity` failure (field `name`); a one-character name and `" Yellow Hat "` are accepted; `clover_hat.name = "Angler's Cap"` gives one failure naming both rows; `"angler's cap"` (another case) is accepted.
- **AC-32 [Unit, V2 ranges]** On `clover_hat.rarity_shift` each of −0.0001, 0.2001, 0.25 and 1 gives exactly one `v2_effect` failure (`hats`, `clover_hat`, `rarity_shift`); exactly 0.20 loads with one warning (`h5_cap_headroom`, `clover_hat`); 0.0001 loads with one `h5_flavour_lead` warning. On `angler_cap.quality_bonus` each of −0.01, 0.1001 and 1 fails the same way and exactly 0.10 loads with one `h5_cap_headroom` warning. Nothing is clamped or rounded.
- **AC-33 [Unit, V2 types, cascade]** On `clover_hat.rarity_shift` and on `angler_cap.quality_bonus` in turn, each of NaN, +INF, −INF, `"0.15"`, `""`, `null`, `true` and a removed key gives exactly one `v2_effect` failure for that hat and field and no `v6_flavour` failure (V6 is not run for a row with a V2 or V3 failure). The same holds for a fault in a neutral field: `moon_cap.quality_bonus` = NaN, `clover_hat.quality_bonus` removed and `yellow_hat.rarity_shift` = `"0"` each give exactly one `v2_effect` failure, and `clover_hat.pool_boosts` removed gives exactly one `v3_boost` failure, with no `v6_flavour` failure in any of them.
- **AC-34 [Unit, V3]** On `moon_cap.pool_boosts = {moonlit_pool: x}` each of x = 1, 1.0, 0.5, 0, −3, NaN, +INF, −INF, `"3"`, `null`, `true`, 5.0001 gives exactly one `v3_boost` failure (`moon_cap`, `pool_boosts`); 1.0001 loads with an `h5_flavour_lead` warning; 5.0 loads with an `h5_cap_headroom` warning; a key that is not text (the number 5, `null`) fails; `pool_boosts` a list, a number, `null` or missing fails; `clover_hat.pool_boosts = {}` is valid; `moon_cap` with `{moonlit_pool: 3.0, deep_pool: 2.0}` loads with no failure.
- **AC-35 [Unit, V4]** On `clover_hat.price` each of 0, −1, 450.5, 450.0000001, `"450"`, `""`, NaN, +INF, −INF, `null`, removed and 10000 gives exactly one `v4_price` failure (`clover_hat`, `price`); each of 1, 9999 and 450.0 loads, and `price("clover_hat")` for 450.0 returns the whole number 450. With `HAT_PRICE_MAX` 99999, 10000 loads. `yellow_hat.price` 1 fails naming `yellow_hat`; 0.0 loads.
- **AC-36 [Unit, V5]** On `angler_cap.blurb` each of `""`, `"   "`, `null`, the number 5 and removed gives exactly one `v5_blurb` failure; a blurb of exactly 24 characters loads, 25 fails (the limit is `HAT_BLURB_MAX` 24), 24 plus a trailing space fails (white space counts), 24 and 25 copies of `é` load and fail (code points, not bytes), one character loads. The shipped blurbs have 24, 24, 23 and 24 characters: with `HAT_BLURB_MAX` 23 exactly three failures (`yellow_hat`, `angler_cap`, `moon_cap`; `clover_hat` loads); with 24 or 25 none; with 16, the lowest valid value, all four fail. `hat(id)` returns the blurb unchanged, never cut.
- **AC-37 [Unit, V6 none or one]** Each of `clover_hat.rarity_shift = 0`, `moon_cap.pool_boosts = {}`, `angler_cap.quality_bonus = 0.0` gives exactly one `v6_flavour` failure (that row, empty `field`, `detail` "no flavour") and nothing else; `yellow_hat.rarity_shift = 0.05` gives one `v6_flavour` failure for the starter.
- **AC-38 [Unit, V6 two or more]** `clover_hat` plus `quality_bonus` 0.05 gives one `v6_flavour` failure with `detail` listing `rarity_shift, quality_bonus`; plus `pool_boosts {moonlit_pool: 2.0}`, `rarity_shift, pool_boosts`; `moon_cap` plus `rarity_shift` 0.05 and `quality_bonus` 0.05, all three groups in that order; `field` is empty in each.
- **AC-39 [Unit, V8]** `moon_cap.pool_boosts = {moonlit_pool: 3.0, moonpool: 2.0}` gives exactly one `v8_pool_type` failure (`moon_cap`, `pool_boosts`, `detail` naming `moonpool`); `Moonlit_pool` fails (case); a `pool_type_ids` list without `moonlit_pool` gives one failure for `moon_cap`; two unknown keys in one map give two failures; `pool_type_ids = []` gives `moon_cap` one failure.
- **AC-40 [Unit, V8 input]** With `pool_type_ids` `null`, absent or not a list, `load` returns exactly `{ok: false, code: "not_ready", state: "unloaded", failures: [], warnings: [], skipped: []}`, checks no row (a table that also has failures reports none), and the state stays Unloaded, so lookups return `not_ready`; called from Invalid, the same call returns `state: "invalid"` and the state stays Invalid.
- **AC-41 [Unit, V7 constants]** Each of NaN, +INF, the text `"0.2"` and a removed value, for each of the eight constants, gives exactly one `v7_constant` failure (table `constants`, `row_id` empty, `field` the constant). Out of range (fails) and boundary (loads with no `v7_constant`): `HAT_RARITY_MAX` 0.0999, 0.2001 / 0.10, 0.20; `HAT_QUALITY_MAX` 0.0499, 0.1001 / 0.05, 0.10; `HAT_BOOST_MAX` 2.99, 5.51 / 3.0, 5.5; `HAT_PRICE_MAX` 1999, 100000 / 2000, 99999; `HAT_BLURB_MAX` 15, 26 / 16, 25; `LEAD_MIN_HAT` 0.0199, 0.1001 / 0.02, 0.10; `LEAD_MIN_HAT_BOOST` 0.2499, 1.0001 / 0.25, 1.0; `HEADROOM_MIN_HAT` 0.0999, 0.4001 / 0.10, 0.40 (rows may fail other checks at a boundary; a check that needs a failed constant is not run for it).
- **AC-42 [Unit, collect all, order]** `STARTER with angler_cap.id = "Angler"`, `clover_hat.rarity_shift = 0.25`, `moon_cap.price = 1200.5`, `moon_cap.blurb = ""` and `moon_cap.pool_boosts = {moonpool: 3.0}` returns `invalid_data` with exactly five failures in this order: (`v1_identity`, `hats`, `Angler`, `id`), (`v2_effect`, `hats`, `clover_hat`, `rarity_shift`), (`v4_price`, `hats`, `moon_cap`, `price`), (`v5_blurb`, `hats`, `moon_cap`, `blurb`), (`v8_pool_type`, `hats`, `moon_cap`, `pool_boosts`).
- **AC-43 [Unit, checks gated]** `STARTER with CLOVER_COPY appended and angler_cap.price = 0` returns exactly one failure (`v4_price`, `hats`, `angler_cap`, `price`) and no `h1_cap_slack`, `h5_*` or `v10_boost_scope` warning: the design checks do not run while V0 to V8 fail.
- **AC-44 [Unit, V9 and V10 never invalidate]** `STARTER with CLOVER_COPY` gives `ok` true and Ready with exactly one warning, `h5_dominated` (`clover_cap`, empty field, `detail` naming `clover_hat`); `hat("clover_cap")` succeeds. `STARTER with MOON_TWIN` gives `ok` true with exactly one warning, `v10_boost_scope` (identical map), and no `h5_dominated` (equal effect and price, nothing strictly better). A hat whose map names all four pool types with one factor gives one `v10_boost_scope`; with unequal factors none. STARTER gives no `v10_boost_scope` although three hats have the empty map. A hat dominated by two others is reported once, naming the first dominating hat in file order: with the rows `clover_hat` (0.15, 450), `clover_x` (0.18, 450) and `clover_cap` (0.15, 500) the warnings are exactly (`h5_dominated`, `clover_hat`, naming `clover_x`), (`h5_dominated`, `clover_cap`, naming `clover_hat`) and (`h5_cap_headroom`, `clover_x`, `rarity_shift`, headroom 0.10), in that order.

**D. Edge cases**

- **AC-45 [Unit, Invalid]** From the Invalid state of AC-04 each lookup returns `not_ready`, including `hat("yellow_hat")`, `price("yellow_hat")`, `effects(null)` and `pool_boosts(null)`; no table content is exposed and there is no built-in `yellow_hat`.
- **AC-46 [Unit, ceilings]** `STARTER with clover_hat.rarity_shift = 0.20, angler_cap.quality_bonus = 0.10, moon_cap boost 5.0` loads `ok` true with empty `skipped` and exactly three `h5_cap_headroom` warnings in the order rarity, quality, boost (`clover_hat`, `angler_cap`, `moon_cap`) and no `h1_cap_slack` (this needs `EPS`).
- **AC-47 [Config/Data]** The shipped hats data file parses and loads against the real Fish & Pool Data pool-type ids: Ready, no failures. A retained `shipped_hat_ids` list must stay present and unrenamed (rule 2); skipped (reported, not passed) until the game first ships.

**E. Cross-system** (all provisional until the amendments are applied)

- **AC-48 [Integration]** `buy_hat` runs its checks in order and each refusal leaves the Inventory UNCHANGED with no announcement: `unknown_id` for `ghost_hat`, `""`, `null`, `Clover_Hat` even with 0 coins; `already_owned` for `yellow_hat` with 0 coins and for an owned `angler_cap` with 0 coins; `insufficient_coins` for `clover_hat` with 449 coins.
- **AC-49 [Integration]** With 450 coins `buy_hat(clover_hat)` returns ok: coins 0, `clover_hat` owned, `coins` and `hats` announced, the worn slot unchanged (the Inventory's `buy_hat` does not wear the hat; the Shop's separate `equip_hat` call does, Shop rule 8); a second call returns `already_owned` with coins 0.
- **AC-50 [Integration]** A spy shows `buy_hat` reads `price(id)` from Hats at call time and keeps no copy: with a second Hats instance where `clover_hat.price` is 460 a later purchase costs 460 and an earlier one is not refunded. With Hats not Ready `buy_hat` returns `not_ready`, UNCHANGED.
- **AC-51 [Integration]** `grant_hat(moon_cap)` adds the id with coins unchanged; granting an owned hat succeeds and changes nothing.
- **AC-52 [Integration, provisional (Amendment H2)]** With `effects(worn)` passed to the real Catch Roller: `angler_cap` with no lure gives q 0.07 and the chances of AC-20; `clover_hat` in `deep_pool` gives the shares of AC-18; in `silver_shoal` and `reed_pool` the table equals the no-hat table; `yellow_hat`, no hat and an unknown id (the caller passes `{0, 0}`) give equal plans; `angler_cap` with a fixture lure of 0.50 (no shipped lure has one) gives q 0.57; with `QUALITY_BONUS_MAX` 0.55 the plan records 0.55 and the hat is not refused.
- **AC-53 [Integration, provisional (Amendment H2)]** The pool tile's rating and the lure picker use the same `table_for` table with the worn hat: `clover_hat` in `deep_pool` changes the rating exactly as the table changes, and in `silver_shoal` does not change it.
- **AC-54 [Integration, provisional (Amendment H3)]** `pool_boosts("moon_cap")` passed as `hat_boost` gives the day, dusk and night shares of AC-22 from the Spawner's own weights; `{}` equals no hat; an unknown key is ignored (Pool Spawner AC-16).
- **AC-55 [Integration, provisional (Amendment H3, Open Question 3)]** A hat changed while a pool is targeted leaves the rolled catch plan with its old effects and the next cast uses the new hat; pools already on the island keep their type. The Pool Spawner simulation of Open Question 3 (real anchor list, `POOL_COUNT` 8, about 10,000 world-seconds per phase, B in 1 to 5, 20 fixed seeds, results compared as means; the "no random generator" rule is for unit tests) is run and passes its bar: at least 1.5 non-moonlit pools alive at night with B 5, and a moonlit gain of at least 2 times at dusk and dawn with B 3; its result replaces the Formula H4 "live pool" figures.
- **AC-56 [Integration, provisional (Amendment H4)]** With the real pool-type list, a planted `ghost_pool` in a hat's `pool_boosts` fails V8 and names the hat; Fish & Pool Data AC-52 stops being skipped.
- **AC-57 [Integration, provisional (Player Character & Movement)]** After `equip_hat` the Overworld glue (rule 6) calls `set_hat(id)` on the Player, also at a new game and after a load, and passes the same id's `effects` and `pool_boosts` on; `""`, `null` and `no_such_hat` draw no hat and the Player's error list stays empty.
- **AC-58 [Integration, provisional (Shop & Fishdex Screens), UI]** The Shop lists `hats()` in file order without `yellow_hat` and keeps owned hats in the list marked as owned (Shop rule 3): with only `yellow_hat` owned [angler_cap, clover_hat, moon_cap], none marked owned; after buying `clover_hat` the same three, `clover_hat` marked owned; with all owned the same three, all marked owned, and no error. Each entry shows name, blurb, effect and price; the `clover_hat` text contains "deep" and "moon", the `moon_cap` text "new pools". A screenshot of the screen is retained.
- **AC-59 [Integration, provisional (Amendment H9), UI]** The Hat tile and picker show the owned hats in file order with `hat(id)` names and blurbs and an empty tile for none; a screenshot is retained.
- **AC-60 [Integration, provisional (Amendment H6)]** An Invalid Hats table ends boot in BootError, which lists every failure; Retry re-reads the data; the boot loads Fish & Pool Data before Hats and waits for the Hats table.
- **AC-61 [Integration, provisional (Save & Load)]** A save holds only the owned ids and the worn id, with no effect or price key; a loaded save with an unknown hat id is refused by the Inventory `set_state`.
- **AC-62 [Integration, provisional (Amendments H8 and H9), playtest]** Shown only a hat's name and blurb and asked to pick one of three descriptions (a pool type appears more often, rarer fish bite, better-quality fish), at least 4 of 5 testers pick the right one for all three hats; after ten casts with a hat worn, at least 4 of 5 testers say what it does (Open Question 6).
- **AC-63 [Integration, provisional (hat art), UI]** Retained screenshots in `production/qa/evidence/` at 1× and 4× of the four hats in all four facings (16 images each size); from a greyscale crop at least 4 of 5 testers match each hat to its Shop icon.
- **AC-64 [Integration, provisional (Amendment H9)]** One `equip_hat` gives exactly one announcement naming `hats` only and no scene transition (the transition count is unchanged).

## Open Questions

| # | Question | Owner | Resolve by |
|--:|---|---|---|
| 1 | **Species boost.** Left out of this version: the rarity shift already pulls toward rarer species and the Catch Roller has no input for a species-specific boost. If hats should favour one species, the Catch Roller needs a new argument and cap | game-designer | When more species exist |
| 2 | **Resolved 2026-11-19.** The Inventory's `buy_hat` does not wear the hat; the Shop wears it with `equip_hat` and offers a one-tap undo (Shop rule 8). Left for the first playtest: whether an automatic swap annoys a player who wears a hat for its flavour (Shop Open Question 9) | ux-designer | First playtest |
| 3 | **`moon_cap` x3 is provisional.** The numbers use the Spawner's fresh-pick mix, not live occupancy; with about 4.5 north-west anchors the north-west saturates. Run the Pool Spawner over the real anchor list with `POOL_COUNT` 8, about 10,000 world-seconds per phase and B in 1 to 5; record the live moonlit pools, the share off the north-west anchors and the non-moonlit pools alive. Pass bar: at least 1.5 non-moonlit pools alive at night with B 5, and a moonlit gain of at least 2 times at dusk and dawn with B 3. It also confirms or revises the night income gain of Formula H6 (idealised +28% of post-gear income) | systems-designer | Before the Pool Spawner is implemented |
| 4 | **Late-game coin sink.** The three hats take 1,800 coins, 34% of the 5,310 gear cost, and only 0.7% to 1.8% of the 100,000 to 270,000 idle coins of a long session. After about 4 hours coins have nothing to buy. Options: second hat tiers at 3 to 5 times the price (V9 and rule 2 allow them), a per-cast Golden fly lure (soaks the flow, not the stock), a tier 5, cosmetics. Not decided here | economy-designer, game-designer | Shop GDD balance pass (Inventory Open Question 5) |
| 5 | **Hat lock.** Free swapping lets a player wear `moon_cap` while walking and another hat before casting (about +30% income at most, at night, in the idealised mix). Accepted for now; a lock while a pool is targeted or a duel is on would need an Inventory and Scene Flow rule | game-designer | After the first playtest |
| 6 | **Can a player feel a hat?** `angler_cap` and `clover_hat` change odds by a few points, with no visible per-cast change. Playtest: after ten casts, can players say what their hat does? If not, decide whether the card, the Inventory screen or the HUD shows the active effect | ux-designer | First playtest |
| 7 | **`angler_cap` is small.** +1.7% of a fish's sell price and a payback of about 195 min: it is a stars and XP hat. A bigger bonus needs `QUALITY_BONUS_MAX` raised from 0.60 to about 0.70 in the Catch Roller (its safe range is 0.5 to 0.8), which also raises `HAT_QUALITY_MAX` to 0.20 | systems-designer (Catch Roller owner) | Balance pass |
| 8 | **Content depth.** Three hats make a short ladder and a hat collection screen with 30+ hats is out of scope. How many hats does the Vertical Slice ship, and are second tiers of each flavour the plan? | game-designer | Vertical Slice content plan |
| 9 | **Names, ids and blurbs.** `moon_cap`, `clover_hat`, `angler_cap`, their names and blurbs are proposals; ids become permanent when the game ships with them (rule 2) | game-designer | Before the first release |
| 10 | **Hat art.** Four code-drawn hat looks and icons, readable in four facings and not by colour alone; real art waits for the art bible | art-director | After the art bible |
| 11 | **Amendments H1 to H11** are listed in Dependencies and only H5 (the index row) is applied; H1 (`buy_hat`) is needed before the Shop and H7 (the gear total of 5,310, not 1,770) corrects the Fishdex wording | producer | Before the Core layer is reviewed |
| 12 | **Boost cap per pool type.** `HAT_BOOST_MAX` 5.0 is sized for the moon pool at night; a boost on `silver_shoal`, `reed_pool` or `deep_pool` would need its own H4 check (the ceiling for `silver_shoal` by day is about 1.5), or a per-type ceiling at load once such a hat exists | systems-designer | Before a second spawn hat is designed |
| 13 | **MVP versus Vertical Slice.** The Inventory (MVP) hard-depends on this table, while the index lists Hats as Vertical Slice. A table with only `yellow_hat` loads (AC-30): ship that in the MVP and the other three hats in the Vertical Slice, or move the Priority | producer | Sprint planning |
