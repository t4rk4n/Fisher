# Inventory & Currency

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-19 (Shop amendment SA1 and Hats amendment H1 applied: `buy_hat`, hat price limit)
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Inventory & Currency is the player's bag: their coins, the gear they own and wear, how many of each lure they carry and which one is the default, the hats they own and wear, and the cooler of caught fish kept as a count for each species and quality until they are sold. It stores only ids and counts and never a price or a stat, changes only through all-or-nothing operations (a purchase takes the coins and gives the item together), starts a new game with the starter gear, two Worms, the Yellow Hat and no coins, and can give its whole state to the save and take it back after checking it. The Shop prices, the Gear & Stat Engine turns what is equipped into stats, and the screens only show and ask.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Gear & Stat Engine, Lures, Hats`

## Overview

Inventory & Currency is the player's bag: it records everything the player owns and what they are using. That is the coins; the gear pieces they own and which Pole, Reel and Line are equipped; how many of each lure they carry and which lure is the default; the hats they own and the one they wear; and the cooler, where caught fish wait, kept as a count for each species and quality, until they are sold. It stores only ids and counts, never numbers from the gear, lure or fish tables, so those tables stay the single source of every stat and price. Every change goes through one operation that checks the rules and either does everything or nothing: a purchase takes the coins and adds the item together, a sale removes the fish and adds the coins together, and a lure is removed only when a cast is confirmed. It starts a new game with the starter gear, two Worms, the Yellow Hat and no coins, and it can hand its whole state to the save and take it back after checking it. It decides no prices and no stats: the Shop prices, the Gear & Stat Engine turns the equipped pieces into numbers, and the screens only show and ask.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. What it holds.** The inventory is one record of five parts, all ids and whole numbers:

| Part | Content |
|---|---|
| Coins | A whole number from 0 to `COIN_MAX` |
| Gear | The set of gear piece ids owned (each id at most once), and the three equipped pieces: one Pole, one Reel and one Line |
| Lures | A count for each lure id owned (1 to `LURE_STACK_MAX`; a lure with no entry counts as 0, so adding a lure to the table later never invalidates a saved game), and the **Lure slot**: the id of the default lure, or none |
| Hats | The set of hat ids owned, and the **Hat slot**: the id of the hat worn, or none |
| Cooler | A count for each pair of species id and quality id (1 or more, at most `FISH_STACK_MAX`); a pair with no fish has no entry |

"None" for the Lure slot and the Hat slot is the empty text or `null`; the reserved id `no_lure` is never stored. It holds no stat, price, name or effect: those come from the Gear, Lures, Hats and Fish & Pool Data tables by id. Lookups return copies, so a caller cannot change the inventory except through the operations below.

**2. Every change is an atomic operation.** The inventory changes only through the named operations of rules 6 to 10 and `set_state` (rule 12). An operation checks every condition first; if one fails it returns an error naming the condition and changes **nothing**; if all pass it makes every part of the change together and announces one change (rule 13). A refused operation announces nothing. No operation leaves the inventory in a state that rule 11 forbids.

**3. Fish are kept as stacks.** The cooler counts caught fish by species and quality, with no limit in play: the player is never forced to sell. (`FISH_STACK_MAX` exists only so a number stays valid; it cannot be reached in play.) A fish's length is not kept: selling pays by species and quality only, and the Fishdex records bests at the moment of the catch.

**4. The starting state.** A new game, and a restart from the boot error screen, set: coins 0; the three starter pieces (`wooden_pole`, `basic_reel`, `cotton_line`) owned and equipped; `STARTER_WORMS` (2) Worms; the Lure slot **empty**; the Yellow Hat (`yellow_hat`) owned and worn; an empty cooler. The Lure slot starts empty so the starting Worms are not spent on easy fish by a silent default; the player chooses to use one.

**5. Gear slots are swapped, never emptied.** The Pole, Reel and Line slots always hold an owned piece of the right slot: equipping replaces the piece, and there is no operation that leaves a gear slot empty. So "able to fish" is always true; the check that Pool Interaction & Entry makes is a defensive one. The Lure slot and the Hat slot may be empty. Pieces that are replaced stay in the gear bag (there is no selling gear back in the MVP), and the bag holds at most the pieces of the Gear table (twelve in the MVP).

**6. Equipping.** `equip_gear(id)` makes an owned piece the equipped piece of its slot; `equip_lure(id)` sets the Lure slot to a lure with a count of at least 1, or to none; `equip_hat(id)` sets the Hat slot to an owned hat, or to none. Equipping what is already equipped succeeds and changes nothing; `equip_lure` and `equip_hat` accept the empty text, `null` and (for the lure) `no_lure` as "none", which empties the slot. Equipping an id that does not exist is `unknown_id`, one that is not owned (or a lure with none left) is `not_owned`, and a gear id that is not a gear piece is `unknown_id`.

**7. Buying.** `buy_gear(id)` takes the piece's price from the Gear table, `buy_hat(id)` takes the hat's price from the Hats table (`price(id)`, read at call time) and `buy_lure(id, qty)` takes `qty` times the lure's price from the Lures table; the Shop decides what is on sale and calls these. The checks run in the order of Formulas F1 and the first failure wins: the id exists (`unknown_id`; an id of another table given to a buy operation, such as a lure id given to `buy_gear`, is also unknown), the quantity is a whole number of at least 1 (`invalid_qty`; `buy_hat` takes no quantity, it is always 1), a piece or hat is not owned already (`already_owned`), a lure count would not pass `LURE_STACK_MAX` (`stack_full`; the whole purchase is refused, nothing is bought in part), and the coins cover the whole price (`insufficient_coins`). On success the coins go down by the price and the item is added, as one change. A bought piece or hat is added to the bag and is **not** equipped by this operation: the Shop wears it afterwards with its own `equip_gear` or `equip_hat` call (Shop rule 8), so a purchase and its auto-equip are two separate announced changes (`coins` and `gear` or `hats`, then `gear` or `hats`). A bought lure **is** made the Lure slot's lure when the Lure slot is empty (so a player who has bought a lure on purpose has it pre-selected); when the slot already holds a lure it is left alone. A new game still starts with the slot empty.

**8. Spending a lure.** `consume_lure(id)` removes one lure of that id and is called when the player confirms the lure picker, even if the fish later escapes; backing out of the picker never calls it. It needs a count of at least 1 (`none_left`); equipping a lure that has none left is `not_owned`. Choosing "No lure" never calls it (the reserved id `no_lure` is accepted and changes nothing). When the lure that is in the Lure slot reaches a count of 0, the Lure slot becomes empty in the same change.

**9. The default lure.** `default_lure()` is the id the lure picker pre-selects: the Lure slot's lure if its count is at least 1, otherwise none ("No lure"). It never offers a lure that is out of stock.

**10. Fish and coins.** `add_fish(species, quality)` adds one fish to its cooler stack when a catch is confirmed. If the stack is at `FISH_STACK_MAX` it is refused with `stack_full` and that fish is not kept (the catch's XP and Fishdex entry do not depend on the cooler and still count, and the result card tells the player that kind of fish cannot be carried); this cannot happen in play. `sell_fish(species, quality, qty, unit_price)` removes `qty` fish from a stack (`not_enough_fish` if it holds fewer) and adds `qty × unit_price` coins in the same change, where the Shop supplies the whole-number unit price (a whole number from 1 to `UNIT_PRICE_MAX`, `invalid_price` otherwise; the Shop owns prices and rounds once per unit, so selling in pieces pays the same as selling in one batch, Shop Formula S1); a sale that would take the coins above `COIN_MAX` is refused (`coin_cap`) and nothing is sold; a stack that reaches 0 loses its entry in the same change. `grant_coins(n)` (an integer of at least 1, otherwise `invalid_amount`), `grant_gear(id)`, `grant_hat(id)` and `grant_lure(id, qty)` (`qty` an integer of at least 1, otherwise `invalid_qty`) add a reward (a Fishdex milestone, a quest); their checks run in the order not ready, unknown id, bad amount, cap, and a granted lure does not change the Lure slot (only a purchase selects a lure). `consume_lure`, `add_fish` and `sell_fish` with an id that is not in its table return `unknown_id`. Granting a piece or a hat that is already owned succeeds, changes nothing and announces nothing, and the result says nothing changed; a grant that would pass a cap (`coin_cap`, `stack_full`) is refused whole, and the system that granted it keeps the reward pending and decides when to retry. There is no operation that removes coins except a purchase, and none that removes a piece or a hat.

**11. Always valid.** After every operation and after `set_state`: coins are whole numbers from 0 to `COIN_MAX`; every id is a known id of its table (gear in the Gear table, lures in the Lures table, hats in the Hats table, species and quality in Fish & Pool Data); the three equipped pieces are owned and each in its own slot; the Lure slot is none or a lure with a count of at least 1; the Hat slot is none or an owned hat; every count is a whole number within its limit; no cooler entry has a count of 0.

**12. Saving and loading.** `get_state` returns the whole inventory as a plain record of ids and numbers, with owned gear, hats and lure counts listed in the order of their tables and cooler entries by species (table order) then quality (rank), so the same inventory always gives the same record. `set_state(state)` replaces the inventory with a state **only if** it passes every check of rule 11 and the shapes of rule 1 (the ordered checks and subject tokens are in Formulas F4; lure counts in a state are sparse, a lure that is absent counts as 0); otherwise it is refused with `invalid_state` naming the first problem and the inventory is left **exactly as it was**. `get_state` answers only while Active. It never repairs a state, drops an unknown id or fills in a default: what to do with a state that is refused (a new game, an error screen) is Save & Load's decision. A state that names an id no longer in a table is refused, which should not happen because those ids are never removed.

**13. Change announcements.** After each successful operation the inventory announces one change naming which parts changed (coins, gear, lures, hats, cooler), so the HUD and the screens can redraw; an accepted `set_state` and a new game announce all five parts. A refused operation, an operation that changes nothing and a refused `set_state` announce nothing.

**14. What it does not do.** It does not price anything, take a level or XP, compute stats (callers pass the equipped ids and the level to `compute`), decide what the Shop stocks, record Fishdex entries, drop or sell gear, or limit the cooler. It never reads or stores a number from the item tables.

### States and Transitions

The inventory has one record and is always valid, so it has few states:

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Uninitialised | No game has started; every operation returns `not_ready` | Program start | A new game, or an accepted `set_state` |
| Active | The record exists and is valid; operations answer | A new game, or an accepted `set_state` | A restart from the boot error screen (back to a new game's Active state) |

An operation or read in Uninitialised returns `not_ready` and changes nothing (`get_state` included); only `new_game` and `set_state` are allowed there, and they return `tables_not_ready` if the Gear, Lures, Hats or Fish & Pool Data table is not Ready (this is reported before any `invalid_state`), because every id is checked against them. `new_game` takes the starter piece ids from the Gear table's starters and the starter hat id from the Hats table; a refused `new_game` or `set_state` leaves an Active inventory exactly as it was. The Hats table is designed (`hats.md`), so the inventory can start once it is Ready.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Gear & Stat Engine, Lures, Hats and the Shop, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Gear & Stat Engine | Reads | Piece ids, slot and tier, and price, to validate ids and price purchases; the starter ids. Callers pass `equipped()` to its `compute` | Gear defines the tables |
| Lures | Reads | Lure ids and prices; the reserved id `no_lure` | Lures defines the table |
| Hats | Reads | Hat ids; the `yellow_hat` id; the price of a hat at `buy_hat`. Hats defines the table and the effects | Hats defines the table |
| Fish & Pool Data | Reads | Species and quality ids, to validate the cooler | Fish & Pool Data defines the ids |
| Shop | Is called by | `buy_gear`, `buy_lure`, `buy_hat`, `sell_fish`, and `equip_gear` and `equip_hat` for the auto-equip after a purchase; it reads `coins()`, `cooler()`, `equipped()`, `owned_gear()`, `owned_hats()`, `lure_count()` and `hat_slot()` | Shop owns what is on sale and every price |
| Lure Picker & Catch Result, Fishing Duel | Is called by | `consume_lure` at the picker's confirm; `add_fish` when a catch is confirmed; `default_lure()` and `lures()` for the picker | Those systems own the flow |
| Fishdex | Is called by | `grant_coins`, `grant_gear`, `grant_hat` for milestone rewards | Fishdex owns the milestones |
| Inventory & Equipment Screen | Is called by and reads | Every read; `equip_gear`, `equip_lure`, `equip_hat` | The screen owns layout and flow |
| HUD & Interaction Prompt | Reads | `coins()` and the change announcements | HUD owns the display |
| Pool Interaction & Entry | Reads | `equipped()`, as a defensive "able to fish" check | Pool Interaction owns the prompt |
| Save & Load | Is called by | `get_state` and `set_state` | Inventory owns validation; Save owns the file and what to do on a refusal |
| Scene Flow & Transitions | Provisional | Boot waits for the item tables to be Ready before the inventory starts | Scene Flow's boot rule |
| Angler XP & Level | None | The level is not stored here | |

> **→ becomes an ADR**: how the state is stored, how the change announcements reach the screens (a signal, an event bus or polling), and how "atomic" is enforced in GDScript are architecture decisions (`/architecture-decision`), not for this GDD.

## Formulas

The system mostly holds state, so its formulas are limits, arithmetic and validation. All values are whole numbers. A number that arrives from a save is checked finite first, then whole and within 2^53 (a floating-point value above 2^53 is "whole", so "whole" alone is not enough), then against its limit, and only then used as an integer; NaN and infinity fail at the finite step. Numbers passed to the operations (`qty`, `unit_price`, `n`) must be integers by type: 2.0 is not accepted there, while a whole float inside a loaded save is (a JSON file stores every number as a float). Every operation checks a quantity against a count or limit **before** it multiplies, and written as a subtraction (`qty ≤ limit − count`), so no product can overflow. Tuning constants are data, not code, and are checked when they load.

**Constants owned here**

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `COIN_MAX` | 999,999 | 9,999–9,999,999 | data file | Below 9,999 the dearest gear can never be afforded; at 99,999 a hoarder reaches it after 37 to 91 hours and sales are then refused; above 9,999,999 the coin display crowds a 180 px screen |
| `LURE_STACK_MAX` | 99 | 20–999 | data file | 99 is about 76 minutes of one lure on every cast and fits an "x99" badge; a full worm stack costs 297 coins, a full glow bait stack 792 |
| `FISH_STACK_MAX` | 99,999 | 9,999–999,999 | data file | A technical safety only: one stack would need 99,999 casts (over 1,200 hours) so the "no limit" rule holds in play |
| `STARTER_WORMS` | 2 | 0 to `LURE_STACK_MAX` | data file | Above the stack limit makes a new game invalid; 0 removes the first-lure moment |
| `UNIT_PRICE_MAX` | `COIN_MAX` | 1 to `COIN_MAX` | data file | A larger value lets a payout overflow before the cap check. The Shop refuses to load if any unit price exceeds it (its `s1_unit_price_max`); above about 1,000,000 the Shop's `SALE_ROUND_EPS` must be raised with it (Shop Formula S1) |

**Load-time cross-checks (hard failures):** the Gear table's price limit (`GEAR_PRICE_MAX`, 9,999) is at most `COIN_MAX`; the Hats table's price limit (`HAT_PRICE_MAX`, 9,999) is at most `COIN_MAX`; the Lures table's price limit (`LURE_PRICE_MAX`, 999) times `LURE_STACK_MAX` is at most `COIN_MAX` (999 × 99 = 98,901 today); `STARTER_WORMS ≤ LURE_STACK_MAX`; and every constant is a whole number (finite, inside its range). The constants load returns `invalid_constants` with one record per failure, `{check, name}`, where `check` is `constant` or `cross_check` (the cross-check names are `gear_price_limit`, `lure_price_limit`, `hat_price_limit` and `starter_worms`); after a failed load the inventory stays Uninitialised and `new_game` returns `constants_invalid`. The two tables' price limits are named `GEAR_PRICE_MAX` and `LURE_PRICE_MAX` (renamed 2026-11-17 from a shared `PRICE_MAX`, a name clash found by `/consistency-check`).

**Integer safety.** 2^53 is 9,007,199,254,740,992 and a GDScript integer is 64-bit; every cap is at most 1,000,000, and the largest derived value (99,999 fish × 160 coins) is 15,999,840, so coins plus a payout stay under 17 million, a billion times below 2^53.

### F1. Purchase

`total = price × qty` (for a piece or a hat, `qty` is 1 and `total = price`); coins after = `coins − total`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `price` | int | piece 1–9999, hat 1–9999, lure 1–999 | Gear, Hats or Lures table | The unit price |
| `qty` | int | 1 to `LURE_STACK_MAX − count` | caller | Lures bought |
| `count` | int | 0–99 | inventory | The current stack |
| `coins` | int | 0 to `COIN_MAX` | inventory | The funds |
| `total` | int | 1–98,901 | calculated | The cost, computed only after the checks below pass |

**Checks, in order; the first failure wins and nothing changes:** (1) the inventory is Active (`not_ready`); (2) the id is in its table (`unknown_id`); (3) `qty` is an integer (not a float, boolean or text) of at least 1 (`invalid_qty`; skipped for `buy_hat`, which has no quantity); (4) gear and hats only: the piece or hat is not owned (`already_owned`); (5) lures only: `qty ≤ LURE_STACK_MAX − count` (`stack_full`; a full stack is a permanent condition, so it is reported before the funds); (6) `coins ≥ total` (`insufficient_coins`).
**Examples:** 3 worms with 8 coins (total 9): `insufficient_coins`, nothing changes. A bamboo pole with 95 coins: coins 0, the piece is in the bag and not equipped. A moon cap with 1,200 coins: coins 0, the hat is owned and not worn (the Shop then wears it). With 1 worm in the bag, buying 98 (294 coins) succeeds (99); buying 99 is `stack_full` (100 > 99). Quantity 2.5, 2.0 (a float), 0, `"3"`: `invalid_qty`. Quantity 1,000,000,000: `stack_full`, and no multiplication is done. With the Lure slot empty, a successful lure purchase sets the slot to that lure.

### F2. Sale

`payout = qty × unit_price`; coins after = `coins + payout`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `qty` | int | 1 to the stack count (at most 99,999) | caller | Fish sold |
| `unit_price` | int | 1 to `UNIT_PRICE_MAX` (the real range is 5 to 160) | Shop | The price of one fish |
| `stack` | int | 1–99,999 | inventory | The fish held |
| `payout` | int | 5 to about 16 million | calculated | The coins gained |

**Checks, in order:** (1) `not_ready`; (2) the species and quality ids exist (`unknown_id`); (3) `qty` is an integer of at least 1 (`invalid_qty`); (4) `unit_price` is an integer from 1 to `UNIT_PRICE_MAX` (`invalid_price`; 0 would delete fish for nothing, so it is refused, and a "discard fish" feature would be its own operation); (5) `qty ≤ stack` (`not_enough_fish`, including a missing stack); (6) `payout ≤ COIN_MAX − coins` (`coin_cap`).
**Examples:** 5 Normal Perch at 20 with 40 coins: payout 100, coins 140, the stack goes from 7 to 2. At 999,900 coins, selling 2 Fine Pike at 100 is `coin_cap` and nothing is sold. Selling 8 Fine Minnow at 6 pays 48, and the Shop pays the same 48 whether it sells them in one call or one at a time, because it rounds the price once per unit (Shop Formula S1).

### F3. Stack arithmetic

`add_fish(s, q)`: `n' = n + 1`, requires `n < FISH_STACK_MAX` (`stack_full`); a missing entry is `n = 0` and is created. `consume_lure(id)`: requires `c ≥ 1` (`none_left`); `c' = c − 1`; if `c' = 0` the entry is removed, and if the Lure slot holds `id` the slot becomes none in the same change; `no_lure` is a successful no-op with no announcement. `default_lure()`: the Lure slot's lure if its count is at least 1, otherwise none (a defensive fallback, since rule 11 makes it unreachable).
**Examples:** Perch at Normal goes from 4 to 5; at 99,999 it is `stack_full`. With 2 worms and the slot on worm: after the first consume the count is 1 and the slot is unchanged; after the second the entry is removed and the slot is none, with one lures announcement. With 1 worm and the slot on spinner: the worm entry is removed and the slot stays spinner.

### F4. Validation of a state (`invalid_state`)

The result is `{code: invalid_state, subject, id, detail}`. The first problem is the first failing check in the order below; within a check the first offending id in ascending text order is reported (a save's key order never decides it).

| # | Subject token | Test |
|---|---|---|
| 1 | `state.shape` | A record with exactly the parts `coins`, `gear`, `lures`, `hats`, `cooler`, each of the right container type |
| 2 | `coins.whole` | Finite, then whole (and `abs ≤ 2^53`) |
| 3 | `coins.range` | 0 to `COIN_MAX` (so 1,000,000 and 1e300 are `coins.range`, and 5.5 or NaN are `coins.whole`) |
| 4 | `gear.owned.id` | Every owned entry is a known gear id |
| 5 | `gear.owned.duplicate` | No id appears twice |
| 6 | `gear.equipped.shape` | Has pole, reel and line, each a text value |
| 7 | `gear.equipped.id` | Each is a known gear id |
| 8 | `gear.equipped.slot` | Each is in its own slot |
| 9 | `gear.equipped.owned` | Each is in the owned set |
| 10 | `lures.count.id` | Every key is a known lure id |
| 11 | `lures.count.whole` | Whole |
| 12 | `lures.count.range` | 1 to `LURE_STACK_MAX` (an entry of 0 is refused: counts are sparse) |
| 13 | `lures.slot.id` | None, or a known lure id (`no_lure` is not a valid stored value) |
| 14 | `lures.slot.stock` | The slot's lure has a count of at least 1 |
| 15 | `hats.owned.id` | Known hat ids, then `hats.owned.duplicate` |
| 16 | `hats.slot.owned` | None, or an owned hat id |
| 17 | `cooler.key` | Species and quality are both known |
| 18 | `cooler.count.whole` | Whole |
| 19 | `cooler.count.zero` | At least 1 |
| 20 | `cooler.count.range` | 1 to `FISH_STACK_MAX` |

**Example:** a state with `coins` 5, equipped pole `bamboo_pole` not in the owned set, and a Perch entry with count 0 fails at check 9 with subject `gear.equipped.owned` and id `bamboo_pole`; the cooler problem of check 19 is never reached.

### F5. Design-time numbers (checks, not runtime rules)

Over 100 hours at 1.3 casts a minute (7,800 casts), a player earns about 109,200 coins at 14 per cast and 273,000 at 35. The sinks total 6,894 coins (all gear 5,310; a 99-stack of each lure 1,584), so after about 4 hours coins have almost nothing to buy and a long session holds 100,000 to 270,000 idle coins (Open Questions). `COIN_MAX` is 145 times the whole sink; a hoarder at 35 coins per cast needs about 366 hours to reach it. The two starting Worms last 2 casts if used on every cast (about 1.5 minutes) and one average first cast pays for 3 more. 999,999 is 6 or 7 characters, about 52 px of the 180 px width with a coin icon at a 6 px advance (the font is not chosen yet).

## Edge Cases

**Starting and the tables**
- **If an operation is called before a game has started**: it returns `not_ready` and changes nothing; only `new_game` and `set_state` are allowed.
- **If the Gear, Lures, Hats or Fish & Pool Data table is not Ready**: `new_game` and `set_state` return `tables_not_ready` and the inventory stays Uninitialised.
- **If the player restarts from the boot error screen**: the inventory is set to the new-game state, replacing whatever it held.

**Buying**
- **If several buy conditions fail at once**: the first of F1's order is reported (not ready, unknown id, bad quantity, already owned, stack full, not enough coins).
- **If a lure id is given to `buy_gear`, or a piece id to `buy_lure`**: `unknown_id`.
- **If the quantity is 0, negative, fractional, text, a boolean or a float such as 2.0**: `invalid_qty`.
- **If a purchase would take a lure stack past `LURE_STACK_MAX`**: the whole purchase is refused; nothing is bought in part.
- **If the player buys a lure while the Lure slot is empty**: the slot becomes that lure; if it already holds a lure, it is left alone.
- **If the player buys a piece they own**: `already_owned`; the coins are untouched.
- **If a purchase leaves exactly 0 coins**: it succeeds; coins never go below 0.

**Using a lure**
- **If the lure in the Lure slot runs out**: the slot becomes empty in the same change, so the picker pre-selects "No lure".
- **If a lure that is not in the Lure slot runs out**: the slot is unchanged.
- **If a lure with no stock is equipped**: `not_owned`; if it is consumed, `none_left`.
- **If the player confirms the picker with "No lure"**: nothing is consumed and nothing is announced.
- **If the player backs out of the picker**: `consume_lure` is never called.

**Fish and coins**
- **If a stack reaches `FISH_STACK_MAX` and another fish of that kind is caught**: `add_fish` is refused with `stack_full` and that fish is not kept; the XP and the Fishdex entry still count and the result card says so (unreachable in play).
- **If more fish are sold than are held, or a stack is missing**: `not_enough_fish`; nothing is sold.
- **If a sale would take the coins above `COIN_MAX`**: `coin_cap`; nothing is sold.
- **If a sale's unit price is 0, negative, fractional, text or above `UNIT_PRICE_MAX`**: `invalid_price`.
- **If a stack is sold down to 0**: its entry is removed in the same change.
- **If the same fish are sold in pieces or in one batch**: the payout is the same, because the Shop rounds the price once per unit and the Inventory pays `qty × unit_price` (Shop Formula S1).

**Equipping and rewards**
- **If the equipped piece is equipped again**: it succeeds and nothing changes.
- **If a gear id that is not a piece is equipped**: `unknown_id`; an unowned piece is `not_owned`.
- **If the player tries to leave a gear slot empty**: there is no such operation.
- **If a reward is granted that is already owned** (a piece or a hat): it succeeds, nothing changes, nothing is announced; a coin or lure grant past a cap is refused whole and the granting system keeps it pending.
- **If a hat id is empty**: the Hat slot is none; an unknown hat id is `unknown_id`.

**Saving and loading**
- **If a saved state breaks any rule**: `set_state` is refused with `invalid_state` naming the first problem (F4's order) and the inventory is exactly as it was; nothing is repaired, dropped or defaulted.
- **If a saved state lacks a lure that was added to the table later**: it is valid (counts are sparse, a missing lure is 0).
- **If a saved state names an id that has since been removed from a table**: it is refused; ids are never removed, so this signals corruption.
- **If a number in a state is not finite, not whole or out of range**: refused at F4's coin and count checks.
- **If a state's keys come in a different order**: the result is the same; the first problem reported does not depend on key order.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Gear & Stat Engine | Hard | Piece ids, slot, tier, price; the starter ids | Designed (matches its rules 3, 4 and 5 and its Interactions row) |
| Lures | Hard | Lure ids and prices; `no_lure` | Designed (matches its Interactions row) |
| Hats | Hard | Hat ids, the `yellow_hat` id and the price at `buy_hat` | Designed (`hats.md`); the inventory cannot start in the game until the table is Ready |
| Fish & Pool Data | Hard (to add to the systems index) | Species and quality ids, to validate the cooler | Designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Shop | Hard | `buy_gear`, `buy_lure`, `buy_hat`, `sell_fish`, `equip_gear`, `equip_hat`, `coins()`, `cooler()`, `lure_count()` and the owned and equipped reads | Designed (`shop.md`) |
| Pool Interaction & Entry | Hard | `equipped()` as a defensive "able to fish" check | Not designed |
| Lure Picker & Catch Result | Hard | `default_lure()`, `lures()`, `consume_lure`, `add_fish` | Not designed |
| Inventory & Equipment Screen | Hard | Every read, and the three `equip_*` operations | Not designed |
| HUD & Interaction Prompt | Hard | `coins()` and the change announcements | Not designed |
| Fishdex | Indirect | The `grant_*` operations for milestone rewards | Not designed |
| Save & Load | Hard | `get_state` and `set_state` | Not designed |
| Scene Flow & Transitions | Boot condition (provisional) | The item tables must be Ready before the inventory starts | Designed, needs an amendment (Open Questions) |

**Systems index.** `design/gdd/systems-index.md` lists this system's dependencies as Gear & Stat Engine, Lures and Hats; **Fish & Pool Data must be added** (the cooler's ids are checked against it; it is a Foundation system, so the layering does not change). The index already lists Pool Interaction & Entry, Shop, Save & Load, HUD, Lure Picker & Catch Result and Inventory & Equipment Screen as dependents. Fishdex is deliberately not listed as a dependent: it calls the `grant_*` operations, which are arguments of its own milestones. Because the downstream GDDs do not exist yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing. What it exposes for the screens to draw:

- **Coins** as a whole number up to 999,999 (6 digits, 7 with a thousands separator), with a coin icon; the HUD must fit it in the 180 px width (about 52 px at a 6 px glyph advance).
- **Counts** as a small "x" badge up to "x99" on a lure, and a count on each cooler stack (up to five digits).
- **The equipped slots** (Pole, Reel, Line, Lure, Hat) as a paper-doll of five tiles; an empty Lure or Hat slot shows an empty tile, never a gap.
- **Audio.** None here; the Shop and the screens own purchase, sale and equip sounds.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production.

## Game Feel

- **Nothing is ever lost or half-done.** Every change is all-or-nothing, so a purchase never takes coins without giving the item, and a sale never removes fish without paying; a refused action changes nothing and says why.
- **The bag follows the player's intent.** Buying a lure when none is selected makes it the default, so a lure bought on purpose is used; the starting Worms are never spent unasked.
- **Never stuck.** "No lure" is always available and gear can always be swapped, so a player with no coins and no lures can still fish.
- **No clutter pressure.** The cooler never fills and there is no bag limit to manage, so selling is a choice for coins, not a chore.
- **Immediate feedback.** A change is announced once, so the coin total and the counts update the moment the operation succeeds.

## UI Requirements

None of its own: this system has no screen. It supplies the data and the change announcements for the HUD (the coin total), the Inventory & Equipment Screen (the five equipped slots, the gear bag, the lure counts, the owned hats and the cooler, with equip actions), the Shop and the lure picker (counts, the default lure, "No lure"). Every refusal has a stable code the screen turns into a plain message (for example `insufficient_coins` as "Not enough coins" and `stack_full` as "You can carry 99"). The layout and flow belong to those systems' UX specs; no UX flag is raised here.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/gear-stat-engine.md` | Rules 3 to 6 (the pieces, starters, the swap-not-empty slots, `compute` with the equipped ids), its price limit, the pacing and the "no sell-back in the MVP" recommendation | Reads |
| `design/gdd/lures.md` | Rule 7 (spending), the picker default, the starter lure prices and price limit, `no_lure`, the starting stock and the empty-slot rule | Reads |
| `design/gdd/fish-and-pool-data.md` | The species and quality ids and the sell values the Shop will use | Reads |
| `design/gdd/scene-flow-transitions.md` | Rules 4 and 5 (the lure is spent at the picker's confirm; backing out spends nothing), the Boot and BootError states | Provisional, needs an amendment |
| `design/gdd/player-character-movement.md` | The `yellow_hat` id and `set_hat`, which the equipped Hat slot feeds | Related |
| `design/gdd/systems-index.md` | Row 18 and the dependents of this system | Source |
| `PLAN.md` | §8.1 to §8.5 (slots, the data model, lures, hats, the inventory UI) and §9 | Source |

Registry entries owned by this system (added in the registry step): `coin_max`, `lure_stack_max`, `fish_stack_max`, `starter_worms` and `unit_price_max`, which the Shop, the HUD and Save & Load depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = headless gdUnit4 test of the inventory state holder with the item tables injected as fakes, no scene (blocking); **[Integration]** = a test with the real tables and the real Inventory, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory). Group K is *provisional* (those GDDs do not exist yet) and is reported as skipped, never passed vacuously. This system has no visual or UI criteria. All values are whole numbers, so every comparison is exact.

**Fixtures.** **TABLES**: the Gear, Lures, Hats and Fish & Pool tables, all Ready. Gear: wooden_pole 0, bamboo_pole 95, fibreglass_pole 360, carbon_pole 960 (poles), basic_reel 0, geared_reel 145 (reels), cotton_line 0, nylon_line 120 (lines), with a price limit of 9999. Lures: worm 3, spinner 5, glow_bait 8, with a price limit of 999. Hats: yellow_hat 0, moon_cap 1,200, with a price limit of 9999. Species minnow, perch, pike; qualities normal, fine, excellent, perfect. **CONST**: `COIN_MAX` 999,999; `LURE_STACK_MAX` 99; `FISH_STACK_MAX` 99,999; `STARTER_WORMS` 2; `UNIT_PRICE_MAX` 999,999. **BASE** is the state after `new_game()`. **BAG** is a state loaded with `set_state`: coins 140; gear owned wooden_pole, bamboo_pole, basic_reel, geared_reel, cotton_line, equipped wooden_pole, basic_reel, cotton_line; lures worm 2, spinner 1, slot none; hats owned yellow_hat, moon_cap, worn yellow_hat; cooler perch/normal 7, pike/fine 3. **COOL** is `BASE with coins 40 and cooler perch/normal 7`. Every negative test starts from a named base and changes only what it names, written `BASE with coins = 95`.

**Test vocabulary** (the storage ADR may rename it): operations `new_game`, `set_state(s)`, `get_state`, `equip_gear`, `equip_lure`, `equip_hat`, `buy_gear(id)`, `buy_hat(id)`, `buy_lure(id,qty)`, `consume_lure(id)`, `default_lure()`, `add_fish(sp,q)`, `sell_fish(sp,q,qty,unit_price)`, `grant_coins(n)`, `grant_gear(id)`, `grant_hat(id)`, `grant_lure(id,qty)`; each returns `{ok, code, changed}` (`changed` is false for a successful no-op); reads `coins()`, `equipped()`, `owned_gear()`, `lure_count(id)`, `lures()`, `lure_slot()`, `owned_hats()`, `hat_slot()`, `cooler()`; `announcements()` is the log of announced part sets (`coins`, `gear`, `lures`, `hats`, `cooler`); `none` means `""` or `null`; **UNCHANGED** means `get_state()` deep-equals the snapshot taken before the call and the announcement log has not grown; id lists are compared as sets unless a criterion says otherwise; `load_constants(CONST, gear_price_limit, lure_price_limit, hat_price_limit)` returns `ok`, `code` and `failures` with `{check, name}`. **TABLE-LIMITS-LOW** is a gear price limit of 100, a lure price limit of 1 and a hat price limit of 100, so the cross-checks do not trip in boundary tests. Codes are those of the GDD, plus `invalid_constants`, `constants_invalid`, `invalid_amount` and the cross-check names `gear_price_limit`, `lure_price_limit`, `hat_price_limit` and `starter_worms`.

**A. Starting state (rules 4, 13; States and Transitions)**
- **AC-01 [Unit]** Given TABLES, `new_game()` returns ok true and `get_state()` is exactly: coins 0; gear owned {wooden_pole, basic_reel, cotton_line}, all three equipped; lures {worm: 2} (no entry for spinner or glow_bait), slot none; hats owned {yellow_hat}, worn yellow_hat; cooler empty. `coins()` is 0, `lure_count(worm)` 2, `lure_count(spinner)` 0, `default_lure()` none.
- **AC-02 [Unit]** `new_game()` announces exactly one change naming all five parts, and `set_state(get_state())` is accepted straight afterwards. From a played state (BAG plus a purchase, moon_cap worn, slot spinner, non-empty cooler), a second `new_game()` restores the AC-01 state exactly and announces all five once.
- **AC-03 [Unit]** For each of the four tables not Ready in turn (the others Ready), `new_game()` and `set_state(BAG state)` each return `tables_not_ready`; the inventory stays Uninitialised (`buy_gear(bamboo_pole)` then returns `not_ready`) and nothing is announced. With all four Ready the same calls succeed. A refused `new_game` or `set_state` on an Active inventory is UNCHANGED.
- **AC-04 [Unit]** Before any game, each of these returns ok false with `not_ready` and announces nothing: `equip_gear(wooden_pole)`, `equip_lure(worm)`, `equip_hat(yellow_hat)`, `buy_gear(bamboo_pole)`, `buy_hat(moon_cap)`, `buy_lure(worm,1)`, `consume_lure(worm)`, `default_lure()`, `add_fish(perch,normal)`, `sell_fish(perch,normal,1,20)`, `grant_coins(5)`, `grant_gear(bamboo_pole)`, `grant_hat(moon_cap)`, `grant_lure(worm,1)`, `get_state()`, and the reads `coins()`, `equipped()`, `cooler()`. The same calls with `ghost` ids and qty 0 also return `not_ready` (checked first). A later valid `new_game()` still works.

**B. Constants and load cross-checks (Formulas: Constants, Load-time cross-checks)**
- **AC-05 [Unit]** With TABLE-LIMITS-LOW and `UNIT_PRICE_MAX` equal to `COIN_MAX`, each constant at its range ends loads with ok true and no failure: `COIN_MAX` 9,999 and 9,999,999; `LURE_STACK_MAX` 20 and 999; `FISH_STACK_MAX` 9,999 and 999,999; `STARTER_WORMS` 0 and 99 (at `LURE_STACK_MAX` 99); `UNIT_PRICE_MAX` 1 and `COIN_MAX`.
- **AC-06 [Unit]** Just outside the range gives ok false, `invalid_constants` and at least one `constant` failure naming it: `COIN_MAX` 9,998 and 10,000,000; `LURE_STACK_MAX` 19 and 1000; `FISH_STACK_MAX` 9,998 and 1,000,000; `STARTER_WORMS` −1 and 100 (at 99); `UNIT_PRICE_MAX` 0 and 1,000,000 (at `COIN_MAX` 999,999). A non-whole value (`COIN_MAX` 99,999.5) also fails.
- **AC-07 [Unit]** For each of the five constants set to NaN, positive infinity, negative infinity, `"99"`, `null` and a removed key, `load_constants` returns ok false and a `constant` failure naming it, with no script error; `new_game()` then returns `constants_invalid` and the inventory stays Uninitialised.
- **AC-07a [Unit]** The hat price cross-check: a hat price limit equal to `COIN_MAX` loads with ok true; a hat price limit above `COIN_MAX` returns ok false, `invalid_constants` and one `cross_check` failure named `hat_price_limit`.
- **AC-08 [Unit]** Cross-checks, each failing with a `cross_check` entry of that name (`UNIT_PRICE_MAX` equal to `COIN_MAX`; gear limit 9,999 unless stated): `gear_price_limit`: limit 9,999 with `COIN_MAX` 9,999 passes; limit 10,000 with 9,999 fails. `lure_price_limit`: `COIN_MAX` 98,901 with limit 999 and `LURE_STACK_MAX` 99 passes (999 × 99); `COIN_MAX` 98,900 fails; with `COIN_MAX` 98,901, `LURE_STACK_MAX` 100 (99,900) fails and limit 1000 (99,000) fails. `starter_worms`: 20 with `LURE_STACK_MAX` 20 passes, 21 with 20 fails, 99/99 passes, 100/99 fails.
- **AC-09 [Config/Data]** The shipped constants file with the real table limits loads with ok true and no failures (999 × 99 = 98,901 ≤ 999,999; 9,999 ≤ 999,999; 2 ≤ 99).
- **AC-10 [Unit]** The limits come from the data, not from literals. With `COIN_MAX` 20,000, `LURE_STACK_MAX` 20, `FISH_STACK_MAX` 9,999, `UNIT_PRICE_MAX` 500 and `STARTER_WORMS` 0, 5 and 20 in turn, `new_game()` gives worm count none, 5 and 20 (no entry for 0). `grant_coins(20000)` from 0 is ok and `grant_coins(20001)` is `coin_cap`; from worm 2, `buy_lure(worm,18)` is ok (20) and `buy_lure(worm,19)` is `stack_full`; `add_fish` on a 9,998 stack is ok and on 9,999 is `stack_full`; `sell_fish` at unit price 500 passes the price check and at 501 is `invalid_price`.

**C. Equip (rules 5, 6)**
- **AC-11 [Unit]** From BAG, `equip_gear(bamboo_pole)` returns ok true, `changed` true; `equipped()` is (bamboo_pole, basic_reel, cotton_line); all five pieces stay owned; one announcement names `gear` only. `equip_gear(geared_reel)` then changes only the reel; `equip_gear(wooden_pole)` swaps the pole back and bamboo_pole stays owned. Coins, lures, hats and cooler equal the snapshot after each call.
- **AC-12 [Unit]** From BAG, each of these returns ok false, UNCHANGED, with `equipped()` still three non-empty ids: `equip_gear(ghost_pole)`, `equip_gear(worm)`, `equip_gear(yellow_hat)` and `equip_gear("")` return `unknown_id`; `equip_gear(carbon_pole)` and `equip_gear(nylon_line)` (valid, not owned) return `not_owned`. `equip_gear(wooden_pole)` while equipped returns ok true, `changed` false, UNCHANGED.
- **AC-13 [Unit]** From BAG (slot none), `equip_lure(worm)` returns ok, slot worm, counts unchanged (worm 2, spinner 1), one announcement naming `lures` only; `equip_lure(spinner)` sets slot spinner; `equip_lure("")`, `equip_lure(null)` and `equip_lure(no_lure)` set slot none, one `lures` announcement each. `equip_lure(worm)` while the slot is worm, and `equip_lure("")` while the slot is none, return ok true, `changed` false, UNCHANGED.
- **AC-14 [Unit]** From BAG, `equip_lure(glow_bait)` (valid, count 0) returns `not_owned`; `equip_lure(ghost_bait)` and `equip_lure(bamboo_pole)` return `unknown_id`; each is UNCHANGED. After the last worm is consumed, `equip_lure(worm)` returns `not_owned`.
- **AC-15 [Unit]** From BAG, `equip_hat(moon_cap)` returns ok, hat slot moon_cap, both hats still owned, one announcement naming `hats` only; `equip_hat("")` and `equip_hat(null)` give slot none and both hats stay owned; `equip_hat(yellow_hat)` from none wears it; `equip_hat` of the hat already worn returns ok true, `changed` false, UNCHANGED.
- **AC-16 [Unit]** `equip_hat(ghost_hat)` returns `unknown_id`; from BAG with only yellow_hat owned, `equip_hat(moon_cap)` returns `not_owned`; each is UNCHANGED.

**D. Buy (rule 7, F1; checks in order, the first failure wins)**
- **AC-17 [Unit]** Check 2, `unknown_id` (BASE with coins 1000): `buy_gear(ghost_pole)`, `buy_gear(worm)`, `buy_gear("")`, `buy_gear(null)`, `buy_lure(ghost_bait,1)`, `buy_lure(bamboo_pole,1)`, `buy_lure(yellow_hat,1)`; `buy_lure(ghost_bait,0)` is also `unknown_id` (the order against check 3). Each is UNCHANGED.
- **AC-18 [Unit]** Check 3, `invalid_qty` (BASE with coins 1000): `buy_lure(worm,q)` for q = 0, −1, 2.5, 2.0 (a float), `"3"`, true, null, NaN; each UNCHANGED.
- **AC-19 [Unit]** Check 4, `already_owned`: `BASE with coins 1000`: `buy_gear(wooden_pole)` and `buy_gear(basic_reel)` return `already_owned` with coins 1000. `BASE with coins 190`: `buy_gear(bamboo_pole)` is ok (coins 95); a second call returns `already_owned` with coins 95. `BASE with coins 0`: `buy_gear(wooden_pole)` returns `already_owned`, not `insufficient_coins`.
- **AC-20 [Unit]** Check 5, `stack_full` (the whole purchase refused): `BASE with worm 99 and coins 0`: `buy_lure(worm,1)` returns `stack_full`, not `insufficient_coins`. `BASE with worm 1 and coins 1000`: quantity 99 returns `stack_full` (1 + 99 = 100 > 99), and so do 1,000,000,000 and the integer 9,200,000,000,000,000,000 (no overflow); the float 9.2e18 returns `invalid_qty`. `BASE with worm 1 and coins 294`: quantity 98 is ok (worm 99, coins 0). `BASE with worm 1 and coins 300`: quantity 99 returns `stack_full`, coins 300, worm 1.
- **AC-21 [Unit]** Check 6, `insufficient_coins`, nothing changes and nothing is bought in part: 3 worms with 8 coins (total 9) is refused, with 9 coins it is ok (coins 0, worm 5); `buy_gear(bamboo_pole)` with 94 coins is refused, with 95 coins ok with coins exactly 0; `buy_lure(worm,1)` with 2 coins and `buy_lure(glow_bait,1)` with 0 coins are refused.
- **AC-22 [Unit]** Several failures at once report the first in F1's order: ghost id and qty 0 while Uninitialised: `not_ready`; ghost_bait with qty 0: `unknown_id`; worm with qty 0, worm 99, coins 0: `invalid_qty`; an owned piece with coins 0: `already_owned`; worm 99, qty 1, coins 0: `stack_full`; worm 1, qty 99, coins 0: `stack_full`; worm qty 3 with coins 0: `insufficient_coins`.
- **AC-23 [Unit]** A bought piece is not equipped: from `BASE with coins 100`, `buy_gear(bamboo_pole)` returns ok, coins 5, `owned_gear()` includes bamboo_pole, `equipped()` still has wooden_pole, and one announcement names exactly `coins` and `gear`. From `BASE with coins 1000`, `buy_gear(geared_reel)` leaves coins 855 and `buy_gear(nylon_line)` leaves 735, neither equipped. `BASE with coins 960`: `buy_gear(carbon_pole)` leaves coins exactly 0 and the pole unequipped.
- **AC-24 [Unit]** A bought lure goes into an empty Lure slot only: `BASE with coins 100`: `buy_lure(spinner,1)` sets slot spinner, spinner 1, coins 95; then `buy_lure(worm,1)` leaves the slot spinner, worm 3, coins 92. `BASE with slot worm`: `buy_lure(spinner,1)` leaves slot worm. A refused `buy_lure(spinner,1)` at coins 0 leaves the slot none. Each success announces one change naming `coins` and `lures`.
- **AC-25 [Unit]** Refused purchases are atomic: every refusal in AC-17 to AC-22 is UNCHANGED and announces nothing. Prices are read from the table at call time: with the fake worm price changed from 3 to 4, `BASE with coins 11` `buy_lure(worm,3)` returns `insufficient_coins` and with 12 coins it is ok with coins 0; with the fake bamboo_pole price changed from 95 to 100, 99 coins is refused and 100 coins leaves coins 0.
- **AC-25a [Unit]** `buy_hat(id)` (rule 7, Hats amendment H1; TABLES moon_cap 1,200), checks in order, each refusal UNCHANGED with no announcement: `not_ready` before any game; `unknown_id` for `ghost_hat`, `""`, `null`, `worm` and `bamboo_pole`, even at 0 coins; `already_owned` for `yellow_hat` at 0 coins and for an owned moon_cap at 0 coins; `insufficient_coins` for moon_cap at 1,199 coins. `BASE with coins 1200`: `buy_hat(moon_cap)` returns ok, coins 0, moon_cap owned, the Hat slot still `yellow_hat`, and one announcement naming exactly `coins` and `hats`; a second call returns `already_owned`. With the fake moon_cap price changed from 1,200 to 1,300, 1,299 coins is refused and 1,300 coins leaves coins 0 (the price is read at call time).

**E. Using lures (rules 8, 9; F3)**
- **AC-26 [Unit]** `BASE with worm 2 and slot worm`: `consume_lure(worm)` returns ok, worm 1, slot worm, one announcement naming `lures` only. A second `consume_lure(worm)` removes the worm entry (`lures()` has no worm key) and makes the slot none in one change with exactly one `lures` announcement; `default_lure()` is none; `get_state()` then passes a `set_state` round trip (no zero entry is stored). With worm 1, spinner 1, slot spinner, consuming worm removes the worm entry and the slot stays spinner. With worm 2, spinner 1, slot spinner, consuming worm gives worm 1 and the slot stays spinner. With slot none and worm 2, consuming worm gives worm 1 and the slot stays none.
- **AC-27 [Unit]** `consume_lure(no_lure)` returns ok true, `changed` false, UNCHANGED, nothing announced, with worm 2 and with no lures owned. With no lures, `consume_lure(worm)` returns `none_left`; in BAG, `consume_lure(glow_bait)` returns `none_left`; a third consume after AC-26's two returns `none_left`; `consume_lure(ghost_bait)` returns `unknown_id`. Each is UNCHANGED.
- **AC-28 [Unit]** `default_lure()`: slot worm with worm 2 returns worm; slot spinner with spinner 1 returns spinner; slot none with worm 2 returns none; right after the slot's last lure is consumed it returns none. It never changes state or announces. (The fallback inside it is unreachable through the public API and is covered by a review item.)

**F. Cooler and sale (rule 10; F2, F3)**
- **AC-29 [Unit]** `add_fish`: on BASE, `add_fish(perch,normal)` returns ok, cooler {perch/normal: 1}, one announcement naming `cooler` only; a second call gives 2; `add_fish(perch,fine)` adds a separate entry 1 and perch/normal stays 2. From perch/normal 4 the call gives 5. At 99,998 it gives 99,999 (ok); at 99,999 it returns `stack_full` with the stack still 99,999, UNCHANGED. `add_fish(ghost_fish,normal)` and `add_fish(perch,ghost_quality)` return `unknown_id` and are UNCHANGED.
- **AC-30 [Unit]** Sale checks 1 to 3 on COOL: `unknown_id`: (ghost_fish,normal,1,20), (perch,ghost_quality,1,20). `invalid_qty`: qty 0, −1, 2.5, 2.0, `"3"`, true, NaN, with price 20. Each is UNCHANGED, coins 40 and stack 7.
- **AC-31 [Unit]** Check 4, `invalid_price` on COOL (qty 1): unit_price 0, −1, 2.5, 20.0 (a float), `"20"`, NaN and 1,000,000 (`UNIT_PRICE_MAX` + 1), each UNCHANGED. Price 1 is accepted: coins 41, stack 6. Price 999,999 passes this check and fails later as `coin_cap` when the coins leave no room.
- **AC-32 [Unit]** Check 5, `not_enough_fish` on COOL: qty 8 at price 20 is refused; a missing stack (pike,fine,1,20) is refused; the integer 9,200,000,000,000,000,000 at price 160 is refused with no overflow; each UNCHANGED. Qty 7 (the whole stack) succeeds: coins 180, no perch/normal entry.
- **AC-33 [Unit]** Check 6, `coin_cap`, with cooler pike/fine 3: coins 999,900, `sell_fish(pike,fine,2,100)` returns `coin_cap`, coins 999,900 and stack 3; coins 999,800, the same sale: `coin_cap`; coins 999,799, the same sale: ok, coins exactly 999,999, stack 1.
- **AC-34 [Unit]** Several sale problems at once, the first in order wins (on COOL): Uninitialised plus ghost: `not_ready`; ghost species, qty 0, price 0: `unknown_id`; valid ids, qty 0, price 0: `invalid_qty`; qty 1, price 0, missing stack (pike,fine): `invalid_price`; qty 8, price 20, coins 999,990: `not_enough_fish`, not `coin_cap`.
- **AC-35 [Unit]** Worked sale: `COOL`, `sell_fish(perch,normal,5,20)` returns ok, coins 140, stack 2, one announcement naming `coins` and `cooler`. Then `sell_fish(perch,normal,2,6)` returns ok, coins 152, `cooler()` has no perch/normal key (removed in the same change, one announcement), and `set_state(get_state())` is accepted.
- **AC-36 [Unit]** The inventory pays exactly `qty × unit_price` and never rounds. With cooler minnow/fine 8 and coins 0: `sell_fish(minnow,fine,8,6)` gives coins 48, and eight calls of qty 1 at 6 also give 48; a unit price 6.25 is `invalid_price`, so the only rounding is the Shop's per-unit rounding (Shop Formula S1). Every refusal in AC-30 to AC-34 is UNCHANGED, announces nothing, and leaves coins and stack unmodified.

**G. Grants (rule 10)**
- **AC-37 [Unit]** `grant_coins`: from BASE, `grant_coins(100)` returns ok, coins 100, one announcement naming `coins` only. At coins 999,900, `grant_coins(100)` returns ok, coins 999,999; `grant_coins(101)` and the integer 9.2e18 return `coin_cap`, UNCHANGED. n = 0, −1, 2.5, 2.0, `"5"`, NaN return `invalid_amount`, UNCHANGED.
- **AC-38 [Unit]** From BASE, `grant_gear(carbon_pole)` returns ok true, `changed` true; the piece is owned and not equipped; one announcement names `gear`. `grant_hat(moon_cap)` returns ok, owned, slot still yellow_hat, one `hats` announcement. `grant_gear(ghost_pole)`, `grant_gear(worm)` and `grant_hat(ghost_hat)` return `unknown_id`, UNCHANGED. Granting an already-owned piece or hat (`grant_gear(wooden_pole)`, `grant_hat(yellow_hat)`, `grant_gear(carbon_pole)` a second time) returns ok true, `changed` false, UNCHANGED, no announcement.
- **AC-39 [Unit]** `grant_lure`: from BASE, `grant_lure(spinner,3)` gives spinner 3, coins unchanged, the Lure slot unchanged (none), one `lures` announcement. At worm 98, `grant_lure(worm,1)` gives 99; at worm 98, `grant_lure(worm,2)` returns `stack_full` and the whole grant is refused (worm 98, UNCHANGED). `grant_lure(ghost_bait,1)` returns `unknown_id`; qty 0 and 2.5 return `invalid_qty`; each UNCHANGED. The check order is not ready, unknown id, bad amount, cap.

**H. State save and load (rules 11, 12; F4)**
`BAG-state` means the `get_state()` shape of BAG. Every `invalid_state` case below is `set_state(BAG-state with <change>)`, returns ok false with code `invalid_state`, and is UNCHANGED (AC-50). Subject token and id are asserted as written.
- **AC-40 [Unit]** On BAG, `get_state()` has exactly the five keys `coins`, `gear`, `lures`, `hats`, `cooler`, matches the BAG fixture (lures {worm 2, spinner 1}, no glow_bait entry) and lists gear, hats and lure counts in table order and the cooler by species then quality; it holds only integers, text, arrays and dictionaries (no float, no name, price or stat). Mutating the returned value leaves the next `get_state()` unchanged. Uninitialised, `get_state()` returns `not_ready`.
- **AC-41 [Unit]** Check 1, `state.shape`: the state is null, 5 or `[]`; the `cooler` key is missing; an extra key `xp`; `gear` is a list; `lures` is a number.
- **AC-42 [Unit]** Checks 2 and 3: `coins.whole`: coins 5.5, NaN, positive and negative infinity. `coins.range`: −1, −999,999, 1,000,000, 1e300. Coins 0, 999,999 and 5.0 are accepted (5.0 becomes the integer 5).
- **AC-43 [Unit]** Checks 4 to 9, with ids: `gear.owned.id`: owned plus `ghost_pole` (id `ghost_pole`); plus `worm` (id `worm`). `gear.owned.duplicate`: bamboo_pole twice (id `bamboo_pole`). `gear.equipped.shape`: equipped without `reel`; line 5; pole `null`. `gear.equipped.id`: pole `ghost_pole`; pole `""` (id empty). `gear.equipped.slot`: pole `basic_reel` (owned) (id `basic_reel`). `gear.equipped.owned`: pole `carbon_pole` (known, right slot, not owned) (id `carbon_pole`).
- **AC-44 [Unit]** Checks 10 to 14, with ids: `lures.count.id`: counts plus `ghost_bait: 1`; plus `wooden_pole: 1`. `lures.count.whole`: worm 2.5; spinner NaN; worm `"2"`. `lures.count.range`: worm 0, −1, 100, 1e300 and the float 9.2e18 (whole, then out of range), each with id `worm`; worm 1, 99 and 2.0 are accepted. `lures.slot.id`: slot `ghost_bait`; slot `no_lure`; slot `""` and `null` are accepted. `lures.slot.stock`: slot glow_bait with counts {worm 2, spinner 1}; slot worm with counts {spinner 1}.
- **AC-45 [Unit]** Checks 15 to 20, with ids: `hats.owned.id`: owned plus `ghost_hat`. `hats.owned.duplicate`: moon_cap twice. `hats.slot.owned`: slot moon_cap with owned [yellow_hat]; slot `ghost_hat`; slot `""` and `null` are accepted. `cooler.key`: (ghost_fish, normal); (perch, ghost_quality). `cooler.count.whole`: perch/normal 2.5, NaN, `"2"`. `cooler.count.zero`: perch/normal 0 and −1. `cooler.count.range`: perch/normal 100,000 and 1e300; 99,999 and 1 are accepted.
- **AC-46 [Unit]** With several problems the first check in order wins, and F4's worked example holds: `BASE with coins 5, equipped pole bamboo_pole (not owned) and perch/normal 0` gives `gear.equipped.owned` with id `bamboo_pole`. Adjacent pairs report the earlier check: coins −1 plus owned `ghost_pole`: `coins.range`; coins 5.5 plus owned `ghost_pole`: `coins.whole`; owned `ghost_pole` plus equipped pole `ghost_pole`: `gear.owned.id`; slot glow_bait (no stock) plus moon_cap duplicated: `lures.slot.stock`; hats `ghost_hat` plus perch/normal 0: `hats.owned.id`; perch/normal 0 plus pike/fine 100,000: `cooler.count.zero`.
- **AC-47 [Unit]** The first problem does not depend on key order. Within a check the first offending id in ascending text order is reported, for owned lists, lure counts, hats and cooler keys: unknown ids `zz_pole` and `aa_pole` (also `zz_bait`/`aa_bait` and `zz_cap`/`aa_cap`) in either insertion order both report the `aa_*` id. A valid BAG-state with the top-level keys reversed is accepted and `get_state()` equals BAG.
- **AC-48 [Unit]** JSON round trip: BAG-state through `JSON.stringify` and `JSON.parse_string` (every number becomes a float, such as 140.0 and 2.0) is accepted. After it, `coins()` is 140 with `typeof` int, `lure_count(worm)` is 2 with `typeof` int, and `get_state()` equals BAG. Floats 1e300, NaN and ±inf give the tokens of AC-42, AC-44 and AC-45 with no script error (coins 1e300: `coins.range`; worm 1e300: `lures.count.range`; worm NaN: `lures.count.whole`; cooler NaN: `cooler.count.whole`; cooler 1e300: `cooler.count.range`).
- **AC-49 [Unit]** Sparse lure counts: BAG-state with lures {} and slot none is accepted and `lure_count(worm)` is 0. A state with only a worm entry is accepted. A state without a lure that the table later gained (a fake `firefly` added to Lures) is accepted and `lure_count(firefly)` is 0. A worm entry of 0 is refused (`lures.count.range`, id `worm`).
- **AC-50 [Unit]** A refused `set_state` leaves the inventory exactly unchanged: one representative state for each of the 20 checks, from an Active BAG, returns `invalid_state`; `get_state()` deep-equals the snapshot; nothing is repaired, dropped or defaulted (the ghost id is still absent, not trimmed); nothing is announced. From Uninitialised the inventory stays Uninitialised (`buy_gear(bamboo_pole)` returns `not_ready`).
- **AC-51 [Unit]** An accepted `set_state(BAG-state)`, from BASE or from Uninitialised, returns ok, `get_state()` equals BAG, and exactly one announcement names all five parts (also when the state equals the current one). From Uninitialised, operations then answer. Mutating the caller's dictionary afterwards leaves the inventory unchanged.

**I. Invariants and atomicity (rules 2, 11, 13)**
- **AC-52 [Unit, property]** With fixed seeds 1 to 20, each run is `new_game()` plus 400 operations drawn from every operation with mixed valid and invalid arguments (ids valid, ghost, wrong table, `""`; qty 0, −1, 1, 2.5, 3, 99, 1e9; unit prices 0, 5, 20, 160, 1e6). After each operation an independent checker verifies all of rule 11 (coins whole and in range; every id known; equipped pieces owned and in their own slots; Lure slot none or stock at least 1; Hat slot none or owned; every count whole and within its limit; no zero cooler entry). Also: ok false means UNCHANGED; ok true with `changed` true means exactly one announcement whose parts equal the parts of `get_state()` that actually changed; `changed` false means no announcement. Each run ends with `set_state(get_state())` accepted.
- **AC-53 [Unit, property]** In the same runs, coins fall only on a successful `buy_gear`, `buy_hat` or `buy_lure`, and by exactly price × qty; coins rise only by a sale (qty × unit_price) or `grant_coins(n)`; the final coins equal grants + sales − purchases from the test's own model and are never negative; the owned gear and hat sets never shrink; no equipped gear slot is ever empty. Worked case: from 0 coins, sell 5 Perch at 20 (+100), then buy bamboo_pole (−95): coins 5.

**J. Purity and ownership (rules 1, 5, 10, 14)**
- **AC-54 [Unit + review]** The inventory stores no stat, price or name: a review item confirms the script reads no price, name or stat field except in the buy and sell operations at call time; changing every fake table price and name between calls leaves `get_state()` byte-identical; every lookup is a copy (mutating the result of `equipped()`, `owned_gear()`, `lures()`, `owned_hats()` or `cooler()` leaves the next call unchanged).
- **AC-55 [Unit + review]** By reflection the public mutators are exactly: `new_game`, `set_state`, the three `equip_*`, `buy_gear`, `buy_hat`, `buy_lure`, `consume_lure`, `add_fish`, `sell_fish` and the four `grant_*`. No method name contains `remove`, `unequip`, `discard`, `drop`, `spend`, `set_coins` or `sell_gear`. Only the buys reduce coins (confirmed by AC-53).

**K. Cross-system contracts (provisional; skipped until those GDDs exist)**
- **AC-56 [Integration, provisional]** The Shop changes the inventory only through `buy_gear`, `buy_lure`, `buy_hat`, `sell_fish`, `equip_gear` and `equip_hat` (a spy shows no other mutator calls). Fishdex milestones use `grant_coins`, `grant_gear` and `grant_hat`; a refused `coin_cap` grant stays pending in Fishdex and is retried later.
- **AC-57 [Integration, provisional]** Lure Picker: confirm calls `consume_lure(id)` exactly once; back-out and "No lure" make zero calls. Catch Result: calls `add_fish` once per confirmed catch; when it returns `stack_full`, XP and the Fishdex entry still count and the result card says that kind cannot be carried. Pool Interaction: calls `equipped()` and nothing that mutates.
- **AC-58 [Integration, provisional]** Save & Load: a save written from `get_state()` and read back is accepted by `set_state`; on `invalid_state` Save & Load chooses the next step and the inventory is untouched. Scene Flow: boot does not call `new_game()` until all four tables are Ready. HUD: the coin display redraws after each announcement naming `coins` (buy, sell, grant) and not after a refused operation.

**Provisional coverage.** Group K is skipped until its GDDs exist. The Hats table does not exist yet (Open Questions); until it does the inventory cannot start in the game, and the tests use the fake table. **Not testable as written:** the `default_lure` fallback (unreachable through the public API; a review item).

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition must wait for the item tables (Gear, Lures, Hats, Fish & Pool Data) to be Ready before the inventory starts; one amendment can cover all the data tables and constants | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | **Resolved 2026-11-19.** The Hats GDD exists (`hats.md`: ids `yellow_hat`, `moon_cap`, `clover_hat`, `angler_cap`) and `buy_hat` is added here (Hats amendment H1). Hats is still a Vertical Slice system in the index but a dependency of an MVP system | Hats GDD | Done |
| 3 | Systems index: Fish & Pool Data must be added to this system's dependencies (row 18 and the dependency-map line) | Systems index (this GDD's registry step) | With this GDD |
| 4 | **Resolved 2026-11-17.** The Gear and Lures GDDs both named their price limit `PRICE_MAX` (9,999 and 999); they are now `GEAR_PRICE_MAX` and `LURE_PRICE_MAX`, and both are registered | Gear and Lures GDDs | Done |
| 5 | Economy: after the gear is complete (about 3 hours) a player holds 100,000 to 270,000 idle coins over a long session; sinks (a Golden fly lure, a tier 5, cosmetics, second hat tiers) are open; the three hats take only 1,800 coins and do not soak the late stock (Hats Open Question 4) | Shop and Hats GDDs, Economy | Balance pass after the first playtest |
| 6 | A reward refused for a cap (`coin_cap`, `stack_full`) is kept pending by the system that granted it (Fishdex, quests); those GDDs must say when they retry | Fishdex GDD and later | When designed |
| 7 | Fish lengths are not kept (stacks by species and quality); if a later feature needs each fish's size (a record fish, a sell-by-size price), the cooler would have to change | Design | If such a feature is added |
| 8 | How the state is stored, how change announcements reach the screens (a signal, an event bus or polling), how "atomic" is enforced in GDScript, and the test seams (the `default_lure` fallback is unreachable through the public API) | ADR (`/architecture-decision`) | Architecture phase |
| 9 | The state has no version field; the save system (Save & Load) must version it and handle new tables, since sparse lure counts already keep old saves valid when a lure is added | Save & Load GDD | When it is designed |
| 10 | The inventory screen's tabs, the cooler list and sell flow, and the paper-doll layout | UX specs for the Inventory & Equipment Screen and the Shop | When they are specified |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the constants under Formulas are the knobs, each with its range.
