# Shop

> **Status**: In Review (2026-11-29, UX-spec amendment, user approved "Apply follow-ups" and "Approve all": a coin flash in progress is not restarted (Visual/Audio Requirements); the screen items of the Shop UX spec (Close at x 4, y 0, scroll controls, fixed footer, stop-line wording, stepper width) are not in this GDD and were applied to `shop-fishdex-screens.md`; 2026-11-19; `/design-review` (lean) passes 1, 2 and 3 gave NEEDS REVISION with 2, 1 and 1 blocking items, all fixed (pass 3: the door inputs); a re-review in a fresh session decides approval; CD-GDD-ALIGN skipped, Lean mode; the neighbouring-GDD amendments SA1 to SA13 are listed in Dependencies and only SA1, SA5 and SA11 are applied)
> **Author**: user + agents
> **Last Updated**: 2026-11-29
> **Last Verified**: 2026-11-19
> **Implements Pillar**: None (no pillars file; serves the brief's "turn your catch into better gear and hats" and MVP item 5, "Shop: sell fish, buy gear and lures")

## Summary

The Shop is the rules of the Tackle Shop: it pays coins for the fish in the cooler (a whole number per fish, rounded half up once, so selling one at a time or all at once pays the same) and sells the nine gear upgrades, three lures and three hats at the prices in their own tables. A bought piece or hat is worn at once with a one-tap undo, a large purchase asks for a confirm, and nothing is gated by level. It also owns the interaction at the shop door, and it exists because without it the brief's loop, "sell the catch, buy gear and lures", has no payoff and the coins and prices of three other systems are never used.

> **Quick reference** — Layer: `Feature` · Priority: `Vertical Slice` · Key deps: `Inventory & Currency, Gear & Stat Engine, Lures, Hats, Fish & Pool Data, Scene Flow & Transitions (hard); Island World & Collision, Player Character & Movement, Input & Touch Controls, Pool Interaction & Entry (soft)`

## Overview

The Shop is where the catch becomes progress. It is the rules of the Tackle Shop in the island's village: it prices every fish in the cooler and pays coins for it, and it sells the things the player can own: the nine gear upgrades (tiers 2 to 4 of Pole, Reel and Line), the three lures and the three hats. A sale turns a quality-adjusted base price into a whole number of coins per fish, rounded once per unit (half up), so selling fish one at a time or all at once pays the same. A purchase takes the price from the item's own table (Gear, Lures or Hats), is refused cleanly when the coins or the room are not there, and on success puts the new gear piece or hat on the character at once, with a one-tap way to go back to the old one.

The player meets the Shop in two places. At the shop door on the island, a prompt appears when the fisher stands in front of it, and one press opens the Shop as a screen on top of the island (the screen itself, its layout and its buttons, belong to Shop & Fishdex Screens). Inside, the player can sell one fish, a whole stack, or everything in the cooler, and can buy gear, lures and hats. The Shop never gates anything behind level: every item is listed from the first minute, and only coins decide what can be bought. It owns every sale price and the door interaction; it does not own the coins, the cooler, what is worn (the Inventory), the price or the effect of an item (the item's own table), or the XP and Fishdex of a catch.

Without it the core loop of the brief breaks at its third line: "Sell the catch, buy gear and lures" cannot happen, coins have no use, the cooler only fills, and the gear and hat prices in three other GDDs are never read. It is the one system where the player decides what a session was for: a better pole, a stack of lures, or a hat that leans the next minutes toward a rarer fish.

## Detailed Design

### Core Rules

**1. What it is.** A rules layer with no scene and almost no state. It answers two kinds of request: **selling** (what a fish pays, and selling stacks from the cooler) and **buying** (what is on sale, and buying a gear piece, a lure or a hat), and it runs the **door interaction** that opens the Shop screen. Coins, the cooler, the owned items and what is worn all stay in the Inventory; item prices and effects stay in the Gear, Lures and Hats tables; the screen belongs to Shop & Fishdex Screens. The Shop calls the Inventory's operations and reports the result as one record. It announces nothing itself: the Inventory's change announcements drive every redraw. It keeps only two small records, the **last auto-equip** (rule 8) and the **door prompt target** (rule 10), and neither is saved.

**2. Nothing is gated.** Every item the Shop can sell is listed from the first minute, whatever the level, the hour or the day (the "no hard gating" decision of Angler XP & Level). Only coins, the stack limit and "already owned" decide whether a purchase succeeds. There is no stock count, no daily rotation, no discount, no random price and no price that depends on the player. A price is the one in the item's own table, read at the moment of listing or buying.

**3. What is for sale.** `listing()` returns one entry per item, in this order: the gear pieces of the Gear table in file order, then the lures of the Lures table in file order, then the hats of the Hats table in file order. Items with a price of 0 are **not for sale and are not listed**: the three starter gear pieces and `yellow_hat`. "No lure" is never listed. With today's data that is 9 gear pieces (tiers 2 to 4 of Pole, Reel and Line), 3 lures and 3 hats, 15 entries. An entry is `{kind, id, name, price, owned, affordable, blocked}` plus, for a lure, `count` (how many the player holds) and `max_qty` (the most the player can buy now, Formulas S2), for a hat or a piece, `equipped` (true when it is the one worn), and for a gear piece, `superseded` (Formulas S6). `blocked` is the reason a purchase would be refused (`owned`, `full`, `poor` or `none`) and the two flags never stop a purchase: they only let the screen say why before the player asks. A lookup `needs_confirm(id, qty)` says whether a purchase costs at least `SHOP_CONFIRM_FRACTION` of the player's coins (Formulas S5); the screen draws the confirm and the Shop never refuses a purchase for lack of one. Blurbs, stats and effect words are read by the screen from the owning table (`get_piece`, `lures()`, `hat(id)`), not copied into the entry. `affordable` is `coins ≥ price` (for a lure, for one lure). An owned gear piece or hat stays in the list so the player can see it was bought; it shows as owned and cannot be bought again. For a lure `owned` means only "the count is at least 1": a lure can always be bought again, so it never blocks a purchase by being owned, and its `blocked` is only `full`, `poor` or `none`.

**4. What a fish pays.** The unit price of one fish is its species' `sell_price` times its quality's `sell_mult`, **rounded half up to a whole number of coins once, per unit**, and never below 1 (Formulas S1). The same function prices the cooler listing and the sale, so the price shown is the price paid. Because the rounding is per unit, `n` fish sold in one call pay exactly `n` times what one pays: selling one at a time, a stack, or everything gives the same total. The Fishdex, the XP and the quality of a caught fish are settled at the catch; selling changes none of them, and a fish in the cooler has no other use, so selling needs no confirmation.

**5. Selling.** The Shop offers three sale operations; each ends in one `sell_fish` call per stack (the Inventory's own checks decide the outcome, and its codes are passed through):
- `sell(species, quality, qty)`: sells `qty` fish of one stack. A `qty` above the stack is the Inventory's `not_enough_fish`; the Shop does not clamp it.
- `sell_stack(species, quality)`: reads the stack's count at the moment of the call and sells all of it. An unknown species or quality is `unknown_id`; a known pair with no stack is `not_enough_fish`; neither calls `sell_fish`.
- `sell_everything()`: sells every stack of the cooler, in the cooler's order (species in table order, then quality in rank order). With an empty cooler it returns `empty_cooler` and nothing changes.

A sale result is one record `{ok, code, sold: [{species, quality, qty, unit_price, payout}], total, coins_after}`, whatever the number of stacks, so the screen draws one coin flash and one total. `sell_everything` is not one atomic change: each stack is its own Inventory change. If a stack is refused (the only possible refusal in play is `coin_cap`, a payout that would take the coins above `COIN_MAX`), the operation **stops there**; the stacks already sold stay sold, the result has `ok` false, the code of the refusal, the `sold` list so far and `blocked_at: {species, quality}` naming the stack that was refused, and the unsold stacks stay in the cooler. Before starting, the Shop does not pre-check the total: the Inventory is the one place that knows the coin cap. A second press would stop at the same stack, so the Shop adds the lookup `max_sellable(species, quality)` (Formulas S4): the largest quantity of that stack that does not hit the cap, which the screen can pass to `sell`.

**6. Buying.** The Shop offers `buy_gear(id)`, `buy_lure(id, qty)` and `buy_hat(id)`, each a call to the Inventory operation of the same name (Hats amendment H1, applied, adds `buy_hat`). The Inventory's checks and codes are passed through unchanged: `not_ready`, `unknown_id`, `invalid_qty`, `already_owned`, `stack_full`, `insufficient_coins`, in the order the Inventory defines. A refused purchase changes nothing and the result says why. A purchase is final: there is no refund, no sell-back of gear, lures or hats, and no way to return an item. Gear may be bought in any order (a tier-4 piece does not need the tier-3 one). Buying a lure uses the quantity the screen passes; the Shop adds the lookup `max_qty` (rule 3) so a "Max" control needs no arithmetic of its own, and it never buys part of a request that would pass the stack limit (the Inventory refuses the whole purchase).

**7. The purchase result.** One record: `{ok, code, kind, id, qty, price_paid, coins_after, equipped}`, where `price_paid` is the whole coins taken and `equipped` is the auto-equip record of rule 8, or `null` when nothing was equipped. A refusal has `ok` false, the code, `kind`, `id` and `qty` as asked (1 for a gear piece or hat, and the value as passed for a lure, even when it is the reason for the refusal), `price_paid` 0, `coins_after` the coins now and `equipped` `null`.

**8. Auto-equip, and putting it back.** After a successful `buy_gear` or `buy_hat` the Shop equips what was bought, so the player sees the upgrade without opening the Equipment Screen:
- **Gear:** equipped only when the bought piece's tier is **higher** than the highest tier the player owned in the same slot before the purchase (the Shop reads `owned_gear()` first), which is exactly when the listing did not flag it `superseded` (Formulas S6). Buying a piece at or below the best tier owned (the player skipped a tier earlier) leaves the worn piece alone and the result says `equipped` `null`, so a purchase can never put on a piece below the best one the player owns, even when the player is wearing a lower one on purpose.
- **Hat:** always equipped (a hat is a choice of flavour, not a tier, and the player just bought it on purpose).
- **Lure:** the Shop does not equip it. The Inventory already makes a bought lure the Lure slot's lure when the slot is empty; when the slot holds another lure it stays (changing the default lure is not a purchase's job).

The auto-equip is a call to the Inventory's `equip_gear(id)` or `equip_hat(id)`. When it happens, the Shop records `last_equip = {slot, id, previous}`, with `previous` the id that was equipped (or the empty text for a hat slot that was empty), and the result carries the same record. `undo_equip()` puts `previous` back with `equip_gear` or `equip_hat`, clears the record and returns `ok`; the bought item stays owned. It is refused with `nothing_to_undo` when no record exists or when the slot no longer holds the recorded `id` (the player changed it in the Equipment Screen in between). A newer auto-equip replaces the record; a refused purchase, a lure purchase and a purchase that equips nothing leave it unchanged. The record is cleared whenever the Shop receives an Inventory announcement that names all five parts (a new game, a restart and an accepted `set_state` announce all five, the Inventory's rule 13), so no caller has to remember to clear it. The announcement reaches the Shop as the call `on_inventory_changed(parts)`, made by whatever delivers the Inventory's announcements (a signal, an event bus or polling is the architecture ADR's choice, as in the Inventory); it is the only Inventory announcement the Shop listens to. The undo costs nothing and refunds nothing.

**9. Where it opens.** The Shop screen opens only in the Island mode, as a modal over the island (Scene Flow: the `shop` modal is refused with `wrong_mode` in the Fishing mode). Which Scene Flow flags freeze the world, hide the HUD readouts or dim them while it is open is Scene Flow's and the HUD's business; the Shop is handed only `prompt_allowed`, by the caller of `door_update` (rule 13).

**10. The shop door.** The island has exactly one `shop_door` marker and one `door_front` marker, a walkable tile in front of it (Island rule 8 and check 10f). The Shop owns the interaction at that door:
- **Reach.** The fisher's feet point is compared with the centre of the `door_front` tile. The door is **targeted** when that distance is at most `SHOP_DOOR_REACH` (1.0 tile) and is released only beyond `SHOP_DOOR_RELEASE` (1.5 tiles), the same acquire-and-release band that keeps a pool prompt from blinking (Pool Interaction rule 5). No facing is required.
- **When it runs.** Once per physics frame, after the fisher has moved **and after Pool Interaction & Entry has ticked**, so the Shop sees this frame's pool target; and only while Scene Flow reports `prompt_allowed` true, otherwise the target is cleared and no prompt is published.
- **Precedence.** A pool target always wins: while Pool Interaction & Entry has a target, the Shop **clears** its door target and publishes no door prompt, so the HUD never draws two cards and one press has one meaning. A cleared door target is re-acquired only within `SHOP_DOOR_REACH`, not from inside the release band. For this to be safe the Spawner and Island must keep every pool out of pool reach of `door_front` (the test-time contract of Formulas S3); otherwise a pool could keep the door prompt suppressed and the Shop could never be opened from that tile. When Pool Interaction has no target and the door is targeted, the Shop publishes a **door prompt record** `{kind: shop, name: "Tackle Shop"}` (HUD amendment, see Dependencies).
- **The press.** An `interact` that Pool Interaction leaves unhandled (it has no target) is the Shop's: with a door target, the Shop asks Scene Flow for `open_modal(shop)`. If Scene Flow accepts, the target and the prompt are cleared at once; if it refuses with any code other than `wrong_state` (`wrong_mode`, or a transition running), the press is dropped and the prompt stays; `wrong_state` clears the target. A press with no door target is left unhandled. Whenever the target is cleared for any reason (`prompt_allowed` false, a pool target, `wrong_state`, an accepted press), it is re-acquired only within `SHOP_DOOR_REACH`, never from inside the release band.
- **Closing** the screen is Scene Flow's `close_modal()` through the screen's back and menu buttons; the Shop has nothing to do on close.

**11. Starting up.** The Shop loads its own constants (`SALE_ROUND_EPS`, `SHOP_DOOR_REACH`, `SHOP_DOOR_RELEASE`, `SHOP_CONFIRM_FRACTION`) once at boot and checks each against its range and the door rules of Formulas S3, and also checks that its prices fit the Inventory's limit (Formulas S1, check `s1_unit_price_max`: every unit price at or below `UNIT_PRICE_MAX`). A failure ends boot in the BootError screen with every failure listed, like the other data tables. It reads the Gear, Lures, Hats and Fish & Pool tables only after each reports Ready; with any of them not Ready every operation returns `not_ready`, never a default.

**12. What it does not do.** It does not hold or change coins, owned items, what is worn or the cooler except through the Inventory's operations; does not own item prices or effects; does not draw anything; does not gate on level, time or progress; does not buy fish, sell gear, refund, discount or run events; does not award XP or Fishdex entries; and does not decide how an unhandled press is passed from one listener to the next (an architecture decision, as in Pool Interaction).

**13. Calls, results and codes.** The names the tests use (the storage ADR may rename them). Every **lookup** (`listing()`, `needs_confirm(id, qty)`, `max_qty(id)`, `max_sellable(species, quality)`) returns `{ok: true, value}` or `{ok: false, code, subject}` (`not_ready`, or `unknown_id` with `subject` the id as given). A lookup of `max_qty` on an id that is not a lure is `unknown_id` (a gear or hat id is unknown to the lure lookup, as in the Inventory); `needs_confirm` with an unknown id is `unknown_id`, with a quantity that is not a whole number of at least 1 is `invalid_qty`, and with a quantity other than 1 for a gear piece or hat is `invalid_qty`; a quantity above `max_qty` is not refused, since the answer only says what the cost would be. Every **operation** (`sell`, `sell_stack`, `sell_everything`, `buy_gear`, `buy_lure`, `buy_hat`, `undo_equip`) returns one record with `ok` and `code` (`"ok"` on success). The **sale result** is `{ok, code, sold, total, coins_after}` plus `blocked_at` when a stack was refused; on any refusal `sold` is the stacks already sold (empty for `sell`, `sell_stack` and for every refusal except a `sell_everything` stopped part-way), `total` their sum (0 when none), and `coins_after` the coins now; `empty_cooler` has `ok` false. The **purchase result** is `{ok, code, kind, id, qty, price_paid, coins_after, equipped}` plus `warning` (the Inventory's code, only when an auto-equip was refused); `equipped` is `{slot, id, previous}`, or `null` when nothing was equipped. A slot is `pole`, `reel`, `line` or `hat`; an empty slot, and the `previous` of an empty slot, are the empty text `""`. `blocked` is always one of the four words `owned`, `full`, `poor` or `none` (the word "none", never `null` or `""`). The **door** has two calls: `door_update(feet, pool_targeted, prompt_allowed, door)` (once a frame, after Pool Interaction), where the caller reads `prompt_allowed` from Scene Flow and `door` from the Island and passes them in, so the Shop itself reads nothing from either; `door` is `{tile: (tx, ty), tile_size}` (the `door_front` marker and the tile size) or `null` when the Island is not Ready or has no marker. It returns `{state, record, code}` with `state` Idle or Prompting, `record` the door prompt record or `null`, and `code` `"ok"`, or `not_ready` when `door` is `null` (then `state` is Idle, `record` is `null` and any door target is cleared). The second call is `door_press()`, returning `{handled, code}` (`handled` false with no door target; otherwise true, with `code` `"ok"` or the refusal code of Scene Flow). **`load(constants, sources)`** takes the constants record and `sources` = `{gear, lures, hats, fish, unit_price_max}`, the four tables and the Inventory's `UNIT_PRICE_MAX`; if any is not Ready or absent it returns `{ok: false, code: "not_ready", state: <the state before the call>, failures: [], warnings: []}` and checks nothing. Otherwise it returns `{ok, code, state, failures, warnings}`, `code` `invalid_data` (state Invalid), `already_loaded` (checked first, while Ready) or `ok`. A failure or warning is `{code, table, row_id, field, detail}`; failure codes are `shop_constant` (a constant is missing, not a finite number, or outside the stated safe range of Formulas, which is its valid range), `shop_door_band` (Formulas S3), `s1_price_input` and `s1_unit_price_max` (Formulas S1); the warnings are `s1_quality_order` and `s1_eps_scale`. Failures are collected, never stopped at the first, in the order constants, door band, then species and quality in table order. The Shop reads `COIN_MAX`, `LURE_STACK_MAX` and `UNIT_PRICE_MAX` from the Inventory when it needs them.

### States and Transitions

| State | Meaning | Entered by | Left by |
|---|---|---|---|
| Unloaded | Constants not read | Game start | `load` |
| Ready | Constants and price limits pass; operations answer | `load` with no failure | Never |
| Invalid | One or more checks failed | `load` with a failure | A new `load` (Retry from the boot error screen) |

Operations are answered only in Ready; otherwise they return `not_ready`. Inside Ready the door has two states: **Idle** (no door target, nothing published) and **Prompting** (the door prompt record is published). Idle becomes Prompting when the fisher is within `SHOP_DOOR_REACH` of `door_front`, `prompt_allowed` is true and Pool Interaction has no target; Prompting becomes Idle when the fisher is beyond `SHOP_DOOR_RELEASE`, `prompt_allowed` becomes false, Pool Interaction acquires a target, or Scene Flow accepts `open_modal(shop)`.

### Interactions with Other Systems

All interfaces are **provisional** until the neighbouring GDDs are amended (Dependencies).

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Inventory & Currency | Calls and reads | Calls `sell_fish`, `buy_gear`, `buy_lure`, `buy_hat`, `equip_gear`, `equip_hat`; reads `coins()`, `cooler()`, `equipped()`, `owned_gear()`, `owned_hats()`, `lure_count(id)`, `hat_slot()`; is told of each change announcement, only to clear the undo record (rule 8) | Inventory owns coins, ownership, the cooler and the codes; Shop owns the prices of fish and the auto-equip rule |
| Gear & Stat Engine | Reads | `all_pieces()` and `get_piece(id)`: name, slot, tier, stats, `price` | Gear owns the table |
| Lures | Reads | `lures()`: name, blurb, `price`; "No lure" is never listed | Lures owns the table |
| Hats | Reads | `hats()`, `hat(id)`, `price(id)`: name, blurb, effects, price in file order; the effect words and "where it works" are the screen's (Hats amendment H8) | Hats owns the table |
| Fish & Pool Data | Reads | Species `sell_price` and name, quality `sell_mult` and name, species and quality order | Fish & Pool Data owns the tables |
| Island World & Collision | Is handed | The `door_front` marker (the pair of `shop_door`) and the tile size, passed in as `door` | Island owns the markers |
| Player Character & Movement | Reads | The feet point (read-only) | Player owns it |
| Scene Flow & Transitions | Is handed a flag, and calls | `prompt_allowed`, passed in with `door_update`; calls `open_modal(shop)` | Scene Flow owns modals and the flags |
| Input & Touch Controls | Reads | The one-frame `interact` press and whether it was handled | Input owns the signal |
| Pool Interaction & Entry | Reads and yields to | Whether it has a pool target (a pool target hides the door prompt); an `interact` it leaves unhandled | Pool Interaction owns pool targeting |
| HUD & Interaction Prompt | Publishes to | The door prompt record `{kind: shop, name}` | The HUD owns how it looks |
| Shop & Fishdex Screens | Called by | `listing()`, the sale lookups, `sell`, `sell_stack`, `sell_everything`, `buy_*`, `undo_equip`, `max_qty` | The screens own layout, wording and the quantity controls |
| Angler XP & Level, Fishdex | None | The Shop reads no level and no Fishdex state and awards nothing | n/a |

> **→ becomes an ADR**: how an `interact` press that one listener leaves unhandled reaches the next (Pool Interaction, then the Shop) is the same architecture decision as in Pool Interaction & Entry; it is not decided here.

## Formulas

Proposed by `systems-designer` (S1 to S4, the rounding tolerance and the door band) and `economy-designer` (the design-time numbers and the confirm threshold), both consulted in Lean mode for this section only. All figures were computed by hand by the specialists and the sums were re-checked in the main session; none was run in code. All constants live in this system's data file with a `SHOP_` or `SALE_` prefix so none can clash with another GDD's limit (the `PRICE_MAX` clash of Gear and Lures is the reason). The prices of the items themselves are **not** formulas of this system: they are the Gear, Lures and Hats tables' values, read at the moment of use.

### Constants

The **safe range** of each constant is also its valid range: a value outside it, or not a finite number, fails the load (`shop_constant`); the relation between the two door constants is the failure `shop_door_band` (S3). For `SHOP_DOOR_RELEASE` the absolute valid range is 1.0 to 2.5 (`shop_constant`); its distance from `SHOP_DOOR_REACH` is the separate `shop_door_band` check.

| Constant | Value | Safe range | Source | What it limits |
|---|---:|---|---|---|
| `SALE_ROUND_EPS` | 1e-9 | 1e-12 to 1e-6 | data file | Absorbs binary error before the half-up rounding of S1 (an exact half such as 5 × 1.1 = 5.5 can be one unit in the last place low in doubles). The error grows with the price, about 2.2e-16 times the largest unit price (below 1e-13 with today's largest, 160; about 2.2e-10 at the Inventory's default `UNIT_PRICE_MAX` of 999,999), so a safe value is at least about 4 times that: the lower bound 1e-12 is safe only while the largest unit price is under about 1,000, and the default 1e-9 only up to about 1,000,000 (see Design-time numbers). The upper bound is the nearest non-half distance to a rounding boundary (about 1e-4 at four decimals of `sell_mult`) with a margin |
| `SHOP_DOOR_REACH` | 1.0 tile | 0.75 to 1.5 | data file | How close to the `door_front` centre the door is targeted (S3). Floor 0.75 tile because 0.7071 tile (11.3 px) is the half-diagonal of a tile, so every point of `door_front` is in reach |
| `SHOP_DOOR_RELEASE` | 1.5 tiles | `SHOP_DOOR_REACH` + 0.25 to `SHOP_DOOR_REACH` + 1.0, at most 2.5 | data file | How far the fisher may drift before the door is released (S3); the same acquire-and-release band as the pool prompt's `HYSTERESIS` 0.5 |
| `SHOP_CONFIRM_FRACTION` | 0.25 | 0.10 to 0.50 | data file | A purchase whose cost is at least this share of the player's coins asks for a confirm (S5). Below 0.10 most purchases confirm; above 0.50 a mistaken "Max" on a lure stack passes unasked |

### S1. Unit price of a fish (owned by this system)

The unit_price formula is defined as:

`unit_price = max(1, floor(sell_price × sell_mult + 0.5 + SALE_ROUND_EPS))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| sell_price | int | 1 to `UNIT_PRICE_MAX` (5 to 80 today) | Fish & Pool Data (species) | The species' base price |
| sell_mult | float | finite, at least 1.0, at most four decimals | Fish & Pool Data (quality) | The quality tier's price multiplier (1.0 / 1.25 / 1.5 / 2.0 today) |
| SALE_ROUND_EPS | float | 1e-12 to 1e-6 | data file | The rounding tolerance |
| unit_price | int | 1 to `UNIT_PRICE_MAX` | calculated | Coins paid for one fish |

**Output Range:** 5 to 160 today (a Normal Minnow to a Perfect Pike); never below 1, because the `max(1, …)` is the floor. The result is a whole number, as the Inventory's `sell_fish` requires (`invalid_price` otherwise). **Load checks** (failures naming the species and quality). `s1_price_input`: every `sell_price` is a whole number of at least 1 and every `sell_mult` is finite, at least 1.0 and has at most four decimals (`round(m × 10,000) ÷ 10,000` equals `m` within `EPS` 1e-9); the tolerance argument rests on those four decimals, and Fish & Pool Data allows a `sell_price` of 0, which would otherwise reach the floor and pay 1. `s1_unit_price_max`: for every species and quality, `p × m` must be finite and `p × m + 0.5 + SALE_ROUND_EPS < UNIT_PRICE_MAX + 1` (the same as "the unit price is at most `UNIT_PRICE_MAX`", so a price exactly equal to the limit passes), **compared as floats before the floor** (a floor of 1e300 overflows an integer). With both checks passing the `max(1, …)` is unreachable and stays only as a defence. A warning `s1_quality_order` fires when a better quality pays **less** than a worse one for the same species (rounding keeps prices non-decreasing, so this can only come from bad data); two tiers paying the same is allowed. A second warning, `s1_eps_scale` (table `constants`, field `SALE_ROUND_EPS`; checked only when `SALE_ROUND_EPS` itself passed `shop_constant`), fires when `SALE_ROUND_EPS < 8.8e-16 × P`, where `P` is the largest `sell_price × sell_mult` over all species and qualities (8.8e-16 is the 4 × 2.2e-16 margin of the constant's note): the tolerance is then too small to absorb the binary error of the largest price, so an exact half could round down. It is a warning and not a failure because the range check alone already keeps the value usable for today's prices; the load still succeeds. With the default `SALE_ROUND_EPS` of 1e-9 it cannot fire, since `P` is at most `UNIT_PRICE_MAX` (999,999 by default) and 8.8e-16 × 999,999 is about 8.8e-10.
**Example:** the twelve prices today (all products are exact in binary, so the tolerance changes nothing):

| | Normal 1.0 | Fine 1.25 | Excellent 1.5 | Perfect 2.0 |
|---|---:|---:|---:|---:|
| Minnow (5) | 5 | 6.25 → **6** | 7.5 → **8** | 10 |
| Perch (20) | 20 | 25 | 30 | 40 |
| Pike (80) | 80 | 100 | 120 | 160 |

The rounding changes only the Minnow: a Fine Minnow pays 0.25 less than its exact value (−4.0%) and an Excellent one 0.5 more (+6.7%). With a quality multiplier of 1.1 the exact half 5 × 1.1 = 5.5 rounds to 6, not 5, because of the tolerance. The prices of a stack of `n` fish are `n × unit_price`, so selling `n` fish at once or one at a time pays the same.

### S2. How many lures the player can buy now (lookup `max_qty`)

The max_qty formula is defined as:

`max_qty = max(0, min(LURE_STACK_MAX − count, coins ÷ price))`, with `÷` an integer division (the floor of the quotient)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| count | int | 0 to `LURE_STACK_MAX` | Inventory (`lure_count`) | Lures of this kind held |
| coins | int | 0 to `COIN_MAX` | Inventory (`coins()`) | The funds |
| price | int | 1 to `LURE_PRICE_MAX` (3, 5, 8 today) | Lures | One lure's price; a listed lure is never priced 0 |
| LURE_STACK_MAX | int | 99 today | Inventory | The stack limit |
| max_qty | int | 0 to `LURE_STACK_MAX` | calculated | The most the player can buy in one purchase |

**Output Range:** 0 to 99. The subtraction comes first, so a count is never added to a quantity (the Inventory's own order). The outer `max(0, …)` defends against a count above the limit, which the Inventory's state checks make unreachable. The lookup is a snapshot: the Inventory re-checks at the purchase and has the final say. The listing entry also carries the reason for a 0, `blocked`: `full` (count at the limit; reported before funds, as the Inventory orders `stack_full` before `insufficient_coins`), `poor` (coins below the price), or `none`.
**Example:** worm (3): count 0 with 100 coins gives min(99, 33) = 33; count 90 with 100 coins gives min(9, 33) = 9. Spinner (5): count 10 with 24 coins gives min(89, 4) = 4. Glow bait (8): count 5 with 7 coins gives 0 (`poor`), with 8 coins gives 1; count 98 with 1,000 coins gives 1; count 99 gives 0 (`full`) whatever the coins. The dearest stack is 99 × 8 = 792 coins today and at most 98,901 at the limits, so no total overflows.

### S3. The shop door: reach with a release band

The door_reach formula is defined as:

`d = |feet − ((tx + 0.5) × TILE_SIZE, (ty + 0.5) × TILE_SIZE)|`; **acquire** when `d ≤ SHOP_DOOR_REACH × TILE_SIZE`; **retain** while `d ≤ SHOP_DOOR_RELEASE × TILE_SIZE`; **release** when `d > SHOP_DOOR_RELEASE × TILE_SIZE`. Compare squared distances.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| feet | vector (px) | on the island | Player Character & Movement | The fisher's feet point |
| (tx, ty) | tile | the `door_front` tile | Island World & Collision (marker) | The tile in front of the shop door |
| TILE_SIZE | int | 16 | Island (registry `tile_size`) | Pixels per tile |
| SHOP_DOOR_REACH, SHOP_DOOR_RELEASE | float | see Constants | data file | The acquire and the release distances in tiles |

**Output Range:** the door is targeted or not; with the defaults the acquire distance is 16 px and the release distance 24 px, a band of 8 px. **Load rules (hard failures, code `shop_door_band` for the relations):** both constants finite and inside their safe ranges (`shop_constant`); `SHOP_DOOR_RELEASE − SHOP_DOOR_REACH ≥ 0.25` within `EPS` 1e-9 on the passing side (a gap of exactly 0.25 loads, 0.2499 fails); `SHOP_DOOR_RELEASE ≤ SHOP_DOOR_REACH + 1.0` and at most 2.5. **Checks:** at the registry walk speed of 60 px/s and 60 updates a second the fisher moves 1 px a frame, and the largest frame Scene Flow allows (`max_frame_dt` 0.1 s) moves 6 px, under the 8 px band, so one frame cannot cross the whole band; crossing it at walking pace takes about 0.133 s. The band does not exist to stop step-size flicker; it stops the prompt from sliding on and off at the edge.
**Update order and precedence:** the door runs **after** Pool Interaction & Entry in the same frame, so the Shop sees this frame's pool target. A pool target **clears** the door target (it does not merely hide it): the door is re-acquired only by coming within `SHOP_DOOR_REACH`, not by being inside the band. **Test-time contract with Island and the Pool Spawner (same style as Pool Interaction F3):** no pool the Spawner can place may be in pool reach of the `door_front` tile, that is, no anchor's edge distance (in tiles, at the largest pool radius, as Pool Interaction F1 measures it) from the `door_front` tile centre is at most `CAST_REACH` (5 tiles) plus `HYSTERESIS` (0.5) = 5.5, because a pool target would suppress the door prompt there and the Shop could never be opened from that tile. The check is named `door_pool_reach` (in Island's validation, SA6) and is a soft-lock check, not a tuning value; an anchor at exactly 5.5 tiles fails and one at 5.51 passes. **Margin warning.** The hard check guarantees the door prompt at the tile centre only: a fisher on the pool-facing part of the tile (up to the half-diagonal, 0.71 tile from the centre, or anywhere within `SHOP_DOOR_REACH`) can be within pool reach of an anchor that passes it, and the pool prompt then wins. A second, advisory check `door_pool_margin` (a warning, never a failure) flags any anchor whose edge distance from the `door_front` centre is at most `CAST_REACH` + `HYSTERESIS` + `SHOP_DOOR_REACH` = 6.5 tiles, so the level designer can see where the door prompt can be pre-empted near the door; an anchor at exactly 6.5 warns and one at 6.51 does not.
**Example:** the door centre at (200, 120) px; feet at (210, 120): `d` = 10 px, inside 16, so it is acquired. The fisher steps to (222, 120): `d` = 22 px, inside 24, so it is retained. At (225, 120): `d` = 25 px, so it is released, and it is re-acquired only back at 16 px.

### S4. Sell everything: the running total and where it stops

The sell_everything formula is defined as:

`payout_k = n_k × p_k`; `T_k = Σ_{i ≤ k} payout_i`; stack `k` is refused (`coin_cap`) exactly when `payout_k > COIN_MAX − (coins_0 + T_{k−1})`; the loop stops at the first such `k`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n_k | int | 1 to `FISH_STACK_MAX` (99,999) | Inventory (`cooler()`) | The count of the k-th stack, in the cooler's order |
| p_k | int | 5 to 160 today | S1 | That stack's unit price |
| coins_0 | int | 0 to `COIN_MAX` | Inventory | The coins before the first sale |
| payout_k, T_k | int | up to 15,999,840 per stack | calculated | One stack's payout and the running total |

**Output Range:** stacks `1` to `k − 1` stay sold, stack `k` and the rest stay in the cooler; the result carries `blocked_at: {species, quality}` for stack `k`. The largest possible total is the sum of the twelve unit prices (29 + 115 + 460 = 604) times 99,999 = 60,399,396, about 60 times `COIN_MAX` and far inside the exact range of an integer, so nothing overflows; it can be reached only with a crafted save, because filling the cooler to that level needs far more play than coins allow. A **lookup** `max_sellable(species, quality) = min(n, (COIN_MAX − coins) ÷ p)` gives the screen the largest quantity that does not hit the cap, so a refused stack can be sold in part with `sell`.
**Example:** 0 coins and a full cooler: a Normal Minnow stack pays 499,995, so it sells; a Fine Minnow stack would pay 599,994 against the 500,004 of room left, so it is refused with `coin_cap`, `blocked_at` is (minnow, fine), `sold` holds one stack, and `max_sellable(minnow, fine)` is 83,334 (500,004 ÷ 6).

### S5. When a purchase asks for a confirm

The needs_confirm formula is defined as:

`needs_confirm = (price × qty) ≥ SHOP_CONFIRM_FRACTION × coins`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| price | int | 1 to the owning table's limit (`GEAR_PRICE_MAX`, `LURE_PRICE_MAX` or `HAT_PRICE_MAX`) | Gear, Lures or Hats | One item's price |
| qty | int | 1 (gear, hats) or 1 to `max_qty` (lures) | the screen | Units asked for |
| coins | int | 0 to `COIN_MAX` | Inventory | The funds before the purchase |
| SHOP_CONFIRM_FRACTION | float | 0.10 to 0.50 | data file | The threshold share |

**Output Range:** true or false. The Shop only **says** that a confirm is needed (a lookup next to `listing()`); the screen draws the confirm, and a purchase is never refused for want of one. The comparison uses whole numbers and `EPS` 1e-9, so a cost exactly at the threshold confirms. A purchase that spends all the coins always confirms (cost = coins ≥ a quarter of them).
**Example:** a bamboo pole (95) with 140 coins: 95 ≥ 35, confirm; with 1,000 coins: 95 < 250, no confirm. 33 worms (99 coins) with 100 coins: confirm; 3 worms (9 coins) with 100 coins: 9 < 25, no confirm.

### S6. Listing flags (not gating)

Two flags on a listing entry help the player decide and never block a purchase: `blocked`, the reason a purchase would be refused (`owned` for a gear piece or hat already owned, `full` for a lure at the stack limit, `poor` for coins below the price, otherwise `none`; `owned` and `full` come before `poor`, in the Inventory's check order), and, for gear, `superseded`: true for a piece **not yet owned** whose tier is at or below the highest tier the player owns in that slot (an owned piece is never superseded), so the screen can warn before an irreversible purchase that would never be equipped: rule 8 equips a bought piece exactly when it was not `superseded`. A superseded piece can still be bought.
**Example:** with `fibreglass_pole` (tier 3) owned, `bamboo_pole` (tier 2) is `superseded` and `carbon_pole` (tier 4) is not; with 100 coins `carbon_pole` is `poor`. With `fibreglass_pole` owned but `wooden_pole` worn (set in the Equipment Screen), `bamboo_pole` is still `superseded` and buying it equips nothing, while buying `carbon_pole` equips it.

### Design-time numbers (checks, not runtime rules)

- **The rounding tolerance depends on the largest unit price.** The error of `p × m + 0.5` in doubles is at most about 2.2e-16 times the result. With today's largest unit price (160) it is below 1e-13, so every `SALE_ROUND_EPS` in its range (1e-12 and up) absorbs it. The Inventory lets `UNIT_PRICE_MAX` go as high as `COIN_MAX` (9,999,999): above about 1,000,000 the error passes 2e-10 and the default 1e-9 loses its margin, so a data change that raises prices that far must raise `SALE_ROUND_EPS` with it (at most 1e-6). The load warns when the relation is broken (`s1_eps_scale`, Formula S1; AC-38a) but does not fail on it, and AC-34 tests only the range.
- **Rounding is immaterial to income.** Only the Minnow is rounded: with the quality chances 0.80 / 0.15 / 0.04 / 0.01 a Minnow pays 5.32 coins on average against 5.3375 unrounded (−0.0175 coin, −0.33%); per cast on the Pool Spawner's mix the loss is about 0.010 coin by day, 0.007 at dusk and dawn and 0.003 at night (0.02% to 0.05%). Per-unit half-up stays.
- **Average coins per cast.** From the base fish tables and the Spawner's fresh-pick mix (economy-designer, by hand): silver shoal 8.53, deep pool 46.97, reed pool 21.35, moon pool 72.59; by phase about 18.6 by day, 25.7 at dusk and dawn and 47.8 at night per landed cast. The "14 coins per cast early" of the Inventory holds (18.6 at about 75% landed). The "35 per cast after tier 4" of the Gear and Hats GDDs is **not confirmed**: a phase-weighted mean is about 29 at a 100% landing rate and about 25 at 85%, unless the player picks the deep or moon pools. The other GDDs quote 11, 14 and 11 to 35; this GDD uses **about 14 early and 25 to 35 late, and the simulation of Open Question 3 (Pool Spawner, Hats) decides**. The consequence is that the 3-hour gear arc may stretch toward 4 hours.
- **Pacing of the ladder.** Skipping to tier 4 in every slot costs 3,600 coins against 5,310 for every piece (a saving of 1,710, 32%) but delays the first upgrade: the 1,440-coin reel takes about 79 minutes at 18 coins a minute. That puts the full set at about 2.3 hours instead of 3 (hand-computed, not simulated: the hours assume income grows with each purchase, since at a flat 18 coins a minute 3,600 coins alone would take 3.3 hours; read both as an order of magnitude until the simulation of Open Question 2). It is a shortcut paid for in dry time, not a break, and needs no rule beyond "no gating" (rule 2). The reel-first route is the intended cheapest one (Gear Open Question 7).

## Edge Cases

`systems-designer` was not consulted for this section (Lean mode). Review manually before production.

**Loading and the data**

- **If an operation arrives before `load` has succeeded** (Unloaded or Invalid), or while the Gear, Lures, Hats or Fish & Pool tables are not Ready: `{ok: false, code: "not_ready"}`; never an empty listing, a default price or a neutral answer.
- **If `load` is called while Ready**: `already_loaded`; nothing changes. **If it is called again from Invalid** (Retry on the boot error screen): the constants are re-read and every check runs again.
- **If a constant is missing, not finite, or outside its range, or `SHOP_DOOR_RELEASE − SHOP_DOOR_REACH` is below 0.25**: `invalid_data` with every failure collected, state Invalid, and boot ends in the BootError screen. Nothing is clamped.
- **If any unit price would exceed `UNIT_PRICE_MAX`** (a species `sell_price` or quality `sell_mult` raised past it): the load fails with `s1_unit_price_max` naming the species and quality, so the problem is found at boot and not at the first sale.
- **If a better quality pays less than a worse one for the same species**: a load warning `s1_quality_order`; the load still succeeds.
- **If `SALE_ROUND_EPS` is too small for the largest price** (below 8.8e-16 times the largest `sell_price × sell_mult`): a load warning `s1_eps_scale`; the load still succeeds and nothing is changed.

**The listing**

- **If the player owns every item that can be bought once, or has no coins**: the listing is still returned in full, each entry carrying its `blocked` reason; no "sold out" state is invented and no entry is removed.
- **If the Hats table holds only `yellow_hat`** (it loads, Hats AC-30): the listing has no hat entries and no error.
- **If a price in a table changes after the game shipped**: the listing shows the new price, owned items are unaffected and nothing is refunded (the same rule as Gear, Lures and Hats).
- **If an item has a price of 0** (the three starter gear pieces and `yellow_hat`): it is never listed; `buy_*` on it is the Inventory's `already_owned`.

**Selling**

- **If the cooler is empty and `sell_everything` is called**: `empty_cooler`, nothing changes. `sell_stack` or `sell` on a stack that does not exist is the Inventory's `not_enough_fish`.
- **If `qty` is 0, negative, fractional or not a number**: the Inventory's `invalid_qty`; nothing is sold. If `qty` is above the stack: `not_enough_fish`; the Shop does not sell what is there.
- **If the species or quality is unknown**: `unknown_id`, passed through.
- **If a sale would take the coins above `COIN_MAX`**: `coin_cap` for that stack; in `sell_everything` the loop stops there and reports `blocked_at` (Formulas S4); stacks already sold stay sold. This is unreachable in normal play (about 366 hours of hoarding) and is tested with a crafted state.
- **If the last fish of a stack is sold**: the stack's entry leaves the cooler in the same Inventory change (the Inventory's rule), and the next listing no longer shows it.
- **If the same sale is asked twice in a row** (a double tap): the first call sells, the second finds a smaller or missing stack and returns `not_enough_fish`; no fish is sold twice.
- **If fish are sold while the Fishdex has them as entries**: the Fishdex is not touched; its counts and bests record catches, not the cooler.
- **While the Shop is open the cooler and the coins change only through the Shop's own calls**: the Shop is a modal in the Island mode, and no catch can arrive while it is open.

**Buying**

- **If the coins equal the price**: allowed, the coins end at 0 (the Inventory's rule), and the purchase asks for a confirm (S5).
- **If the item is already owned** (gear, hat) **or the lure stack is full**: `already_owned` or `stack_full`; nothing is taken. The listing's `blocked` field says so before the player asks.
- **If a lure request would pass the stack limit** (`count + qty` above `LURE_STACK_MAX`): the whole purchase is refused with `stack_full`; nothing is bought in part. `max_qty` tells the screen the largest quantity that fits.
- **If the coins do not cover the price**: `insufficient_coins`; nothing changes.
- **If the player has skipped tiers and buys an older piece** (a tier-2 pole with the tier-3 pole owned): the purchase succeeds, nothing is equipped, the result has `equipped` `null`, and the listing had flagged it `superseded`. **If the player wears a lower piece than the best owned** (tier 3 owned, tier 1 worn) **and buys the tier-2 pole**: the same, nothing is equipped and the worn tier-1 pole stays; the basis is the best tier owned, not the worn one.
- **If a lure is bought while the Lure slot is empty**: the Inventory selects it (its rule 7); the Shop equips nothing. **If the slot holds another lure**: it stays.
- **If a purchase succeeds but the auto-equip call is refused** (it cannot be, because the item was just bought and exists, but the case is handled): the purchase stands, the result is `ok` with `equipped` `null` and a `warning` naming the Inventory's code, and the failure is logged once.
- **If the Shop is asked to buy while its screen is not open**: the Shop does not know about the screen and does not refuse; the Inventory stays valid either way. Only the screens call these operations.
- **If the player buys a hat while wearing another**: the new hat is worn and `last_equip.previous` is the old one; `undo_equip` puts it back. **If no hat was worn**: `previous` is the empty text and the undo empties the slot again.

**Undo**

- **If `undo_equip` is called with no record, twice in a row, or after the player changed that slot in the Equipment Screen**: `nothing_to_undo`; nothing changes.
- **If a second purchase auto-equips something else before an undo**: the record is replaced, so only the latest auto-equip can be undone.
- **If a new game, a load or a restart happens**: the record is cleared.
- **If the undone item is bought gear**: it stays owned and in the bag; only the equipped piece changes.

**The shop door**

- **If the fisher is exactly at the reach distance** (16 px from the `door_front` centre): the door is acquired (the comparison is "at most"); at the release distance it is retained and one pixel past it released.
- **If a pool and the door are both in reach**: the pool wins and the door target is cleared (Core Rule 10); a pool never sits in reach of `door_front` if the test-time contract of S3 holds.
- **If `prompt_allowed` is false** (a transition, a modal, or the re-entry cooldown after a return from fishing): no door prompt and no target; the cooldown therefore applies to the door as to pools.
- **If Scene Flow refuses `open_modal(shop)`** (`wrong_mode`, a transition running): the press is dropped and the prompt stays; with `wrong_state` the target is cleared.
- **If the Island markers are missing or the Island is not Ready**: the caller passes `door` `null` and `door_update` answers `not_ready` with state Idle and no record; no door is invented and no prompt shown. Selling and buying are unaffected.
- **If a touch player sees the Shop prompt**: the action button must be Ready, as for a pool; this needs the HUD amendment of Dependencies, because the HUD reads only the pool prompt record today.

**New game**

- **At a new game** the coins are 0 and the cooler is empty, so every purchase in the listing is `poor` and selling is the only way to a first purchase; with the first catch the Shop is fully usable.

## Dependencies

**Upstream (this system needs):** Inventory & Currency (hard: every sale, purchase and equip goes through it), Gear & Stat Engine, Lures and Hats (hard, each for its own sales; the Shop lists what is there), Fish & Pool Data (hard: species `sell_price`, quality `sell_mult`), Scene Flow & Transitions (hard for the door: `open_modal(shop)` and the `prompt_allowed` flag), Island World & Collision (soft: the door markers and the tile size), Player Character & Movement (soft: the feet point), Input & Touch Controls (soft: the `interact` press) and Pool Interaction & Entry (soft: it has first claim on `interact` and on the prompt). **Downstream:** Shop & Fishdex Screens (hard for the screen) and HUD & Interaction Prompt (reads the door prompt record).

| System | Direction | Strength | What flows | Status of the other GDD |
|---|---|---|---|---|
| Inventory & Currency | Depends on | Hard | `sell_fish`, `buy_gear`, `buy_lure`, `buy_hat`, `equip_gear`, `equip_hat`; reads of coins, cooler, owned items and slots | Designed; `buy_hat` added and the Shop row updated (SA1 applied 2026-11-19) |
| Gear & Stat Engine | Depends on | Hard for gear sales | `all_pieces()`, `get_piece(id)`: name, slot, tier, stats, price | Designed; its Shop row says "Not designed" (SA3) |
| Lures | Depends on | Hard for lure sales | `lures()`: name, blurb, price | Designed; its Shop row says "Not designed" (SA4) |
| Hats | Depends on | Hard for hat sales | `hats()`, `hat(id)`, `price(id)` | Designed (APPROVED 2026-11-19); H8 is this GDD and the Hats text is reconciled (SA5 applied 2026-11-19) |
| Fish & Pool Data | Depends on | Hard | Species `sell_price` and name, quality `sell_mult` and name, orders | Designed; its Open Question 6 (price rounding) is closed here (SA2) |
| Scene Flow & Transitions | Depends on | Hard for the door | Reads `prompt_allowed`; calls `open_modal(shop)` | Designed; Open Question 5 (door owner) is closed here (SA7) |
| Island World & Collision | Depends on | Soft | `shop_door`, `door_front` markers, `tile_size` | Designed; Open Question 9 is closed here; needs a door contract (SA6) |
| Player Character & Movement | Depends on | Soft | The feet point (read-only) | Designed; no amendment |
| Input & Touch Controls | Depends on | Soft | The `interact` press and whether it was handled | Designed; Open Question 6 is closed here (SA8) |
| Pool Interaction & Entry | Depends on | Soft | Whether it has a target; an unhandled `interact` | Designed; its rule 7 names "a future shop door" (SA9) |
| HUD & Interaction Prompt | Depended on by | Soft | The door prompt record; the action button Ready | Designed; reads only the pool prompt record today (SA10) |
| Shop & Fishdex Screens | Depended on by | Hard for the screen | The listing, the lookups and every operation | Not designed (SA13) |
| Angler XP & Level, Fishdex, Catch Roller | None | None | The Shop reads no level, no Fishdex state and no roll | n/a |
| Save & Load | Indirect | None | Stores the Inventory only; the Shop's undo record and door target are never saved | Not designed |

### Amendments to other GDDs (SA1, SA5 and SA11 applied; the rest deferred)

**Naming.** "Amendment SAn" is a change to another GDD and "Formula Sn" a formula of this document. SA1 and SA5 were applied on 2026-11-19, after the first review; the others are deferred to the Core-layer review, with `producer` coordinating the propagation (coordination rule 4). Until each is applied, the Shop's ACs that need that neighbour stay provisional.

- **SA1, Inventory & Currency (applied 2026-11-19).** `buy_hat` is Hats amendment H1 (not repeated). Replace "Shop (Not designed)" rows with Designed; note that after a purchase the Shop calls `equip_gear` or `equip_hat`, so a purchase can announce `coins` and `gear` or `hats` in separate changes; add the Shop's `s1_unit_price_max` load check to its `UNIT_PRICE_MAX` note (the Shop requires every unit price to fit); close the "rounding is the Shop's" remark with a pointer to Formula S1.
- **SA2, Fish & Pool Data.** Close the price half of Open Question 6: price rounding is per unit, half up, with `SALE_ROUND_EPS` (Formula S1). Add to the quality-tier validation: `sell_mult` is finite, at least 1.0, with at most four decimals (the rounding tolerance depends on it). Its Shop row becomes Designed.
- **SA3, Gear & Stat Engine.** Its Shop row becomes Designed; AC-59 is no longer skipped on the Shop; state the auto-equip rule (a bought piece is equipped only when its tier is higher) and the `superseded` flag. Its Open Question 9 wording "35 coins per cast" points to this GDD's design-time numbers (unconfirmed, about 25 to 35).
- **SA4, Lures.** Its Shop row becomes Designed. Add an Open Question: at the shipped prices `glow_bait` costs 57% of a 14-coin cast (23% of a 35-coin one) and lifts the average sale multiplier only from 1.0675 to about 1.132 (+6%); it breaks even only near 133 coins per cast, so the "profit lure" label of its rule 4 is false by these numbers. Resolve by relabelling it, lowering its price toward 3 to 4 or raising its `quality_bonus`; a Lures decision, not the Shop's.
- **SA5, Hats (applied 2026-11-19).** Close amendment H8 and Open Question 2 (wear on purchase): the Shop auto-equips a bought hat with a one-tap undo. Reword Hats AC-49 and its Edge Cases so that "no auto-wear" is about the Inventory's `buy_hat`, and the Shop then equips the hat by calling `equip_hat` (the two statements agree only when read that way). The Shop's hat text (name, blurb, effect words, "new pools" for `moon_cap`) is the screen's, as H8 says. Also applied: Hats H8 and AC-58 now keep owned hats in the Shop's list, marked owned (rule 3), where they said owned hats are left out. The second `/design-review` (2026-11-19) found two more stale lines that said the opposite and corrected them: Hats Dependencies row for the Shop and its repeated-purchase edge case, and the Inventory's edge case that said pieces and a batch can pay differently (they cannot, Formula S1).
- **SA6, Island World & Collision.** Close Open Question 9: the Shop owns the interaction at `shop_door`. Add a validation check (test-time contract) that no pool anchor's edge, at the largest pool radius, is within `CAST_REACH` plus `HYSTERESIS` of the `door_front` tile, so a pool target can never suppress the door prompt from that tile (Formula S3). Also an advisory warning `door_pool_margin` at 6.5 tiles (Formula S3). `door_front` must also be 4-adjacent to `shop_door` (its Open Question 8), since the Shop treats the pair as one place.
- **SA7, Scene Flow & Transitions.** Close Open Question 5: the Shop requests `open_modal(shop)`; the `shop` modal already exists. List the refusal codes of `open_modal` (`wrong_mode`, `transition_running`, `modal_open`) and say whether `wrong_state` applies in Boot and the error states: Scene Flow defines `wrong_state` for `enter_fishing` only, and Core Rule 10 relies on it for `open_modal`. The boot waits for the Shop's load (after Gear, Lures, Hats and Fish & Pool Data are Ready) and an Invalid result ends in BootError (the shared boot amendment).
- **SA8, Input & Touch Controls.** Close Open Question 6: the Shop handles an `interact` that Pool Interaction leaves unhandled. Add the Shop's row to its dependents (soft).
- **SA9, Pool Interaction & Entry.** Rule 7's "a future shop door" becomes the Shop; its target takes precedence and clears the door target; the Shop ticks after it in the same frame.
- **SA10, HUD & Interaction Prompt.** Add a second prompt record, `{kind: shop, name}`: a card with the name and no rating badge or timer, shown only while Pool Interaction has no target; the action button is Ready while either record exists (rule 7 follows the prompt record today, so a touch player would see a dimmed button at the door).
- **SA11, Systems index.** Row 19: path `design/gdd/shop.md`; dependencies add Input & Touch Controls (soft), Scene Flow & Transitions, Pool Interaction & Entry (soft) and Player Character & Movement (soft); status Designed. The enumeration text ("Selling fish at quality-adjusted prices and buying gear and lures") adds hats and the door interaction.
- **SA12, Fishdex.** Its Open Question 3 (reward sizes against the Shop's pacing) is answered by the design-time numbers here; its Open Question 4 (a purchase as a retry point for pending coins) stays open and is noted in this GDD's Open Questions.
- **SA13, Shop & Fishdex Screens (when designed).** Draws `listing()` with the `blocked` reason and the `superseded` warning; the quantity controls from `max_qty` and `max_sellable`; the confirm when `needs_confirm` is true; the result line with "Put back" from `undo_equip`; one coin flash and one total per sale result; the effect words and "where it works" for hats.

## Visual/Audio Requirements

This system draws and plays nothing. It names what other systems draw and leaves everything else to them.

- **The door prompt card** is drawn by the HUD from the record `{kind: shop, name: "Tackle Shop"}`: the same card, chip and plate look as the pool prompt, with the name as words and no rating badge or timer (Amendment SA10). Colour never carries the meaning alone.
- **The shop door** on the island (one `shop_door` marker with a walkable `door_front` tile) is drawn by the Island's art; it must read as a door to a shop at 16 × 16, not only by colour.
- **Item icons** for the 15 listed items (nine gear pieces, three lures, three hats) and for fish in the cooler are the screens' and their owners' art; the hat icons are the Hats GDD's four 16 × 16 glyphs. No new art is needed for the Shop's rules.
- **Coin flash.** One flash on the HUD's coin readout per sale or purchase result (the HUD's `coin_flash_time`), not one per stack of a Sell all. A flash already running is not restarted by a new result (the Shop screen's UX spec, 2026-11-29).
- **Audio**: none is specified. A sale, purchase and refusal cue belongs to the audio work later (the Inventory and Hats GDDs say the same).

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production.

## Game Feel

The Shop is where the loop pays off, so its targets are about reading and effort, not timing (checked in the first playtest; AC criteria are in Acceptance Criteria):

- **A sale pays at once and says how much.** The coins change and flash in the same frame as the press, and a Sell all shows one total, never a list of twelve small ones. The price shown beside a fish is exactly the price paid (Formula S1 prices the listing and the sale with one function).
- **A small purchase is one tap; a large one is two.** A purchase under `SHOP_CONFIRM_FRACTION` of the player's coins (25%) has no confirm; at or above it, one confirm. The price and the effect are visible before the tap, and a refused purchase says why in words (`blocked`) before it is tried.
- **A mistake can be taken back where it hurts most.** A bought hat, or a gear piece above everything owned in its slot, is worn at once and "Put back" undoes the swap for free. A purchase itself is never undone, and the screen warns (`superseded`) before the one purchase that can never be worn.
- **Nothing is hidden behind progress.** The whole list is visible from the first minute; the player with no coins sees every price and learns what to sell for. The design accepts that early on every purchase is out of reach, and the first catch is the cure.
- **Selling cannot be regretted.** A fish has no other use, the Fishdex is not touched, and so selling asks no confirmation.
- **The door is found, not searched for.** The prompt appears at 1 tile from the door and does not blink at its edge (the 0.5-tile band), and one press opens the Shop.

## UI Requirements

None of its own: this system has no screen. It supplies, for Shop & Fishdex Screens, `listing()` (name, price, owned, affordable, `blocked`, lure `count` and `max_qty`, gear `superseded`, hat and piece `equipped`), the sale lookups (the cooler with unit prices and stack totals, `max_sellable`), `needs_confirm`, the operations `sell`, `sell_stack`, `sell_everything`, `buy_gear`, `buy_lure`, `buy_hat` and `undo_equip`, and the result records. The screen owns layout, the Sell and Buy views, the quantity controls, the confirm dialog and the wording of every refusal. Every refusal and every flag must be shown as words, never colour alone. 📌 **UX Flag — Shop**: the Shop screen (the cooler and Sell all, the buy list with its flags, the quantity control for lures, the confirm, the purchase result line with "Put back") belongs in `design/ux/shop.md`; run `/ux-design` for it before epics are written, together with the Fishdex half of Shop & Fishdex Screens.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/inventory-currency.md` | `sell_fish`, `buy_gear`, `buy_lure`, `equip_gear`, `equip_hat`, the check orders, `coin_cap`, `COIN_MAX`, `UNIT_PRICE_MAX`, `LURE_STACK_MAX`, rule 7 and F1 to F3 | Reads the contract; amendments SA1 and (Hats H1) `buy_hat` |
| `design/gdd/gear-stat-engine.md` | `all_pieces()`, `get_piece`, tiers, prices, `GEAR_PRICE_MAX`, tier budgets, Open Questions 7 and 9 | Reads the table; amendment SA3 |
| `design/gdd/lures.md` | `lures()`, prices, `LURE_PRICE_MAX`, rule 4 ("the profit lure") | Reads the table; amendment SA4 |
| `design/gdd/hats.md` | `hats()`, `hat(id)`, `price(id)`, amendments H1 and H8, Open Questions 2 and 4 | Reads the table; amendment SA5 |
| `design/gdd/fish-and-pool-data.md` | Species `sell_price`, quality `sell_mult`, Open Question 6 | Reads the tables; amendment SA2 |
| `design/gdd/scene-flow-transitions.md` | `open_modal(shop)`, `prompt_allowed`, the `shop` modal, Open Question 5, the boot amendment | Calls and reads; amendment SA7 |
| `design/gdd/island-world-collision.md` | `shop_door`, `door_front`, `tile_size`, Open Questions 8 and 9, rule 7 anchors | Reads markers; amendment SA6 |
| `design/gdd/pool-interaction-entry.md` | Rules 4, 5 and 7 (reach, hysteresis, the unhandled press), `CAST_REACH`, `HYSTERESIS` | Yields to it; amendment SA9 |
| `design/gdd/hud-interaction-prompt.md` | The prompt card and the action button states | Publishes a record to it; amendment SA10 |
| `design/gdd/input-touch-controls.md` | The `interact` press, Open Question 6 | Reads; amendment SA8 |
| `design/gdd/player-character-movement.md` | The feet point, `walk_speed` | Reads |
| `design/gdd/fishdex.md` | Open Questions 3 and 4 | Pointer; amendment SA12 |
| `design/gdd/systems-index.md` | Row 19 and its dependents | Source; correction SA11 |
| `design/game-brief.md` | MVP item 5 ("Shop: sell fish, buy gear and lures") and the build order | Source |

Registry entries for this system (added at the registry step of this skill): the constants `sale_round_eps`, `shop_door_reach`, `shop_door_release` and `shop_confirm_fraction`. Formula S1 is not registered as a formula entry: its inputs are the registered species and quality values.

## Acceptance Criteria

Drafted by `qa-lead` against Core Rules 1 to 13, the States, Formulas S1 to S6, the Edge Cases and the Dependencies (Lean mode: the only specialist review of this section). Its 18 gaps in the GDD (return shapes and codes, the door calls, the `sell_stack` order, lure `owned`, `superseded`, the S1 boundary and unvalidated inputs, the load failure shape, the undo lifecycle) were fixed in the GDD before this list was finalised. Nothing here has been run: every test is unwritten.

**Conventions.** **[Unit]** = a gdUnit4 headless test with fake tables and a spy Inventory, no scene (blocking). **[Integration]** = a test with the real data files and the real Inventory, Gear, Lures and Hats, or a documented playtest (blocking). **[Integration, provisional (X)]** = depends on an amendment not yet applied (SA1 to SA13, Hats H1) or a GDD not yet designed (Shop & Fishdex Screens, Save & Load); reported as skipped, never as passed. **[UI, provisional]** = a retained screenshot in `production/qa/evidence/` of each screen touched. "Formula Sn" is a formula of the Formulas section, "Amendment SAn" a change to another GDD.

**Test vocabulary** (the storage ADR may rename it; Core Rule 13): `load(constants, sources)`; lookups `listing()`, `needs_confirm(id, qty)`, `max_qty(id)`, `max_sellable(species, quality)`; operations `sell`, `sell_stack`, `sell_everything`, `buy_gear`, `buy_lure`, `buy_hat`, `undo_equip`; door calls `door_update(feet, pool_targeted, prompt_allowed, door)` and `door_press()`; and `on_inventory_changed(parts)`. The pure function `unit_price(sell_price, sell_mult)` is exposed for tests. **UNCH** (a refusal changed nothing) means the Inventory's `get_state()` deep-equals the snapshot taken before the call, the announcement log has not grown and `last_equip` is the same. **Fixtures.** **SHOP-STARTER**: gear prices bamboo_pole 95, fibreglass_pole 360, carbon_pole 960, geared_reel 145, ball_bearing_reel 540, pro_reel 1,440, nylon_line 120, braided_line 450, fluorocarbon_line 1,200 (the three starters are priced 0; the nine total 5,310); lures worm 3, spinner 5, glow_bait 8; hats yellow_hat 0, angler_cap 150, clover_hat 450, moon_cap 1,200; species minnow 5, perch 20, pike 80; qualities normal 1.0, fine 1.25, excellent 1.5, perfect 2.0; constants `SALE_ROUND_EPS` 1e-9, `SHOP_DOOR_REACH` 1.0, `SHOP_DOOR_RELEASE` 1.5, `SHOP_CONFIRM_FRACTION` 0.25; the Inventory's `COIN_MAX` 999,999, `LURE_STACK_MAX` 99, `FISH_STACK_MAX` 99,999, `UNIT_PRICE_MAX` 999,999; `TILE_SIZE` 16. **BASE** is the state after `new_game()`. A negative test starts from SHOP-STARTER or BASE and changes only what it names. **FISH-MIX**: BASE with the cooler minnow/normal 3, minnow/fine 2, perch/excellent 4, pike/perfect 1. **NEAR-CAP**: coins 999,899 with minnow/normal 2, perch/perfect 3, pike/normal 1. **FULL-MINNOW**: coins 0 with minnow/normal 99,999 and minnow/fine 99,999. **SKIP-TIER**: BASE with fibreglass_pole owned and equipped and coins 1,000. **Tolerances:** ids, codes and whole numbers compare exactly; a Dictionary compares as an exact key set; computed floats compare within `EPS` 1e-9; no random generator is used.

**A. Core rules**

- **AC-01 [Unit] (R1, R11, States)** Unloaded, or loaded with any one of the Gear, Lures, Hats or Fish tables not Ready (each in turn), every lookup and operation returns `{ok: false, code: "not_ready"}`; no empty listing, no default price. A `load` with a table not Ready returns `not_ready` and the state it was in.
- **AC-02 [Unit] (R1, R12)** A spy shows the Shop's only Inventory mutators are `sell_fish`, `buy_gear`, `buy_lure`, `buy_hat`, `equip_gear` and `equip_hat`, and that it emits no announcement of its own. A static test reads the Shop script's code (comments and strings excluded), splits each identifier into words on underscores and case changes, and fails on any word equal to `level`, `xp`, `clock`, `fishdex` or `refund` and on any identifier equal to `sell_gear` (so `expected_total` and `export` pass); the public methods are exactly the test vocabulary (the lookups, the operations, `load`, `door_update`, `door_press`, `on_inventory_changed` and `unit_price`).
- **AC-03 [Unit] (R2, R3)** `listing()` at 0 coins returns 15 entries in this order: gear bamboo_pole, fibreglass_pole, carbon_pole, geared_reel, ball_bearing_reel, pro_reel, nylon_line, braided_line, fluorocarbon_line; lures worm, spinner, glow_bait; hats angler_cap, clover_hat, moon_cap. wooden_pole, basic_reel, cotton_line, yellow_hat and "no lure" are absent. Raising the fake bamboo_pole price to 100 changes the next listing and refunds nothing.
- **AC-04 [Unit] (R3)** At 140 coins in BASE, bamboo_pole is `{owned: false, affordable: true, blocked: "none", equipped: false, superseded: false}`; carbon_pole is `affordable: false, blocked: "poor"`; worm has `count` 2 and `max_qty` 46; a lure entry's `owned` is true at count 2 and false at count 0 and a lure never has `blocked: "owned"`; a hat entry has `equipped` and no `count`.
- **AC-05 [Unit] (R4, R5)** On FISH-MIX, `sell(perch, excellent, 3)` gives `sold: [{perch, excellent, 3, 30, 90}]`, `total` 90, `coins_after` 90 and one fish left. `sell(perch, excellent, 5)` gives `not_enough_fish`, `sold` empty, `total` 0, UNCH (no clamping).
- **AC-06 [Unit] (R5)** On FISH-MIX, `sell_stack(minnow, normal)` sells all 3 (total 15). `sell_everything()` returns `ok` true, four records in order minnow/normal, minnow/fine, perch/excellent, pike/perfect (`payout` 15, 12, 120, 160), `total` 307 and an empty cooler, with no `blocked_at`; the spy shows exactly one `sell_fish` call per stack. `sell_stack(pike, fine)` (no stack) is `not_enough_fish` and `sell_stack(ghost, fine)` is `unknown_id`, neither calling `sell_fish`.
- **AC-07 [Unit] (R5, S4)** On NEAR-CAP, `sell_everything()` returns `ok` false, `coin_cap`, `sold` holding minnow/normal only, `total` 10, `coins_after` 999,909 and `blocked_at` (perch, perfect); perch/perfect 3 and pike/normal 1 stay in the cooler. The loop stops at the first refusal although pike/normal (80) would fit the 90 coins of room.
- **AC-08 [Unit] (R5)** An empty cooler with `sell_everything()` returns `ok` false, `empty_cooler`, UNCH.
- **AC-09 [Unit] (R6, R7)** BASE with 1,000 coins: `buy_gear(bamboo_pole)` returns `ok` true, `code` "ok", kind `gear`, qty 1, `price_paid` 95, `coins_after` 905. With 94 coins it returns `insufficient_coins`, `price_paid` 0, kind, id and qty (1) as asked, `coins_after` 94 and `equipped` `null`, UNCH. With 95 coins it succeeds and the coins end at 0.
- **AC-10 [Unit] (R6)** On BASE with 1,000 coins each of these is UNCH, with `price_paid` 0, `coins_after` 1,000 and `qty` as passed (even 2.5 or `"3"`): `unknown_id` for `buy_gear` with `ghost_pole`, `""` and null; `invalid_qty` for `buy_lure(worm, q)` with q = 0, −1, 2.5 and `"3"`; `already_owned` for `buy_gear(wooden_pole)` and `buy_hat(yellow_hat)` (also at 0 coins); `stack_full` for worm at 99 (also at 0 coins) and for worm at 1 with qty 99 (the whole purchase is refused); `buy_lure(ghost_bait, 0)` is `unknown_id` (the order).
- **AC-11 [Unit] (R2, R6)** Nothing is gated and nothing is refunded: with 960 coins `buy_gear(carbon_pole)` succeeds without tier 3 and the coins end at 0, at any level and at any hour. No sell-back or refund operation exists.
- **AC-12 [Unit] (R8)** BASE with 100 coins: `buy_lure(spinner, 1)` puts spinner in the Lure slot (the Inventory's rule) and the result has `equipped` `null`; a following `buy_lure(worm, 1)` leaves the slot on spinner; `last_equip` is unchanged by both.
- **AC-13 [Unit] (R8)** BASE with 2,000 coins: `buy_gear(bamboo_pole)` returns `equipped` `{slot: "pole", id: "bamboo_pole", previous: "wooden_pole"}` and the pole is worn; `buy_gear(carbon_pole)` then returns `{pole, carbon_pole, previous: bamboo_pole}` and replaces the record.
- **AC-14 [Unit] (R8, Edge)** On SKIP-TIER, `buy_gear(bamboo_pole)` succeeds, `equipped` is `null`, fibreglass_pole stays worn and `last_equip` is unchanged; the `listing()` before the purchase had `superseded: true` for it, and `superseded: false` for the owned fibreglass_pole and for carbon_pole. On MIXED-WORN (SKIP-TIER with coins 1,100, then `equip_gear(wooden_pole)`, so fibreglass_pole is owned and wooden_pole is worn), `buy_gear(bamboo_pole)` succeeds, `equipped` is `null`, wooden_pole stays worn and the listing had `superseded: true` for it; `buy_gear(carbon_pole)` then returns `equipped` `{slot: "pole", id: "carbon_pole", previous: "wooden_pole"}`.
- **AC-15 [Unit] (R8, Edge)** `buy_hat(clover_hat)` with 450 coins while yellow_hat is worn: clover_hat is worn and `equipped` is `{hat, clover_hat, previous: yellow_hat}`. With the Hat slot empty, `previous` is `""` and `undo_equip()` empties the slot again.
- **AC-16 [Unit] (R8)** After the first purchase of AC-13, `undo_equip()` returns `ok` true, wooden_pole is worn, bamboo_pole is still owned and the coins are unchanged; a second call is `nothing_to_undo`, as is a call on a fresh Shop and a call after the slot was changed by `equip_gear` in between. After two purchases only the latest can be undone. A refused purchase, a lure purchase and a purchase that equips nothing leave `last_equip` unchanged. `on_inventory_changed(parts)` with all five parts (a new game, a restart, an accepted `set_state`) clears it; with fewer parts it does not.
- **AC-17 [Unit] (R8, Edge)** With a fake Inventory whose `equip_gear` refuses after a successful buy, the result is `ok` true with `equipped` `null` and a `warning` naming the Inventory's code; one log entry is written and the purchase stands.
- **AC-18 [Unit] (R10, S3)** `door` is `{tile: (12, 7), tile_size: 16}`, so the `door_front` centre is (200, 120) px; `prompt_allowed` true, no pool target; every call below passes the same `door`. Feet at (210, 120): `{state: Prompting, record: {kind: "shop", name: "Tackle Shop"}}`. At (222, 120): still Prompting. At (225, 120): Idle, no record. Back at (222, 120): stays Idle. At (216, 120) (d = 16 px): acquired. From Prompting, 24 px is retained and 24.01 px is released. The result is the same for every facing.
- **AC-19 [Unit] (R10)** A pool target in the same frame clears the door target and publishes no door record, so the HUD never has two records; after the pool target ends, a fisher at 20 px stays Idle and is acquired only at 16 px or less. With `prompt_allowed` false the target is cleared and nothing is published, and after it turns true again acquisition is again only within 16 px.
- **AC-20 [Unit] (R10)** The door press: Prompting with an unhandled `interact` calls `open_modal(shop)` once and returns `{handled: true, code: "ok"}`; on acceptance the target and prompt are cleared at once; `wrong_mode` and a transition-running refusal return `{handled: true, code: <that code>}` and leave the prompt and target in place; `wrong_state` clears the target; with no door target, or while a pool target exists, `door_press()` returns `{handled: false}` and calls nothing. The `wrong_mode` case is reached with a spy that refuses, since the real island door cannot be pressed in the Fishing mode.
- **AC-21 [Unit] (R10, Edge)** With `door` `null` (the Island markers missing or the Island not Ready), `door_update` returns `{state: Idle, record: null, code: "not_ready"}` and clears any door target, while `listing` and `buy_*` still work; buying with no screen open is not refused.
- **AC-22 [Unit] (R9, R12)** A static test of the Shop script's code finds no read of Scene Flow or Island state (`prompt_allowed` and `door` arrive as parameters of `door_update`) and exactly one Scene Flow call, `open_modal`; how an unhandled press is passed on is an ADR item and is not tested here. A provisional [Integration] check (Amendment SA7) confirms the `shop` modal is refused with `wrong_mode` in the Fishing mode.
- **AC-23 [Unit] (R13)** Lookups return `{ok: true, value}` or `{ok: false, code, subject}`: `needs_confirm("ghost", 1)` and `max_qty("bamboo_pole")` are `unknown_id` naming the id; `needs_confirm("worm", 0)`, `needs_confirm("worm", 2.5)` and `needs_confirm("bamboo_pole", 2)` are `invalid_qty`; `needs_confirm("worm", 200)` is `ok` (a quantity above `max_qty` is not refused). `listing()` called twice is deep-equal, announces nothing, and editing the returned list changes nothing in the next call.

**B. Formulas**

- **AC-24 [Unit, S1]** The twelve unit prices are exactly Minnow 5 / 6 / 8 / 10, Perch 20 / 25 / 30 / 40, Pike 80 / 100 / 120 / 160; each equals the `unit_price` passed to `sell_fish` and the price in the cooler listing.
- **AC-25 [Unit, S1]** `unit_price(5, 1.1)` is 6, `unit_price(5, 1.0999)` is 5, `unit_price(5, 1.1001)` is 6, `unit_price(20, 1.15)` is 23 and `unit_price(5, 1.15)` is 6; the defensive floor: `unit_price(1, 0.4)` is 1 (reachable only by calling the function directly, since the load refuses it).
- **AC-26 [Unit, S1, R4]** minnow/fine ×8 ends at 48 coins whether sold by `sell(…, 8)`, eight calls of quantity 1, `sell_stack` or `sell_everything` (not 50); minnow/excellent ×3 pays 24 (not 22.5).
- **AC-27 [Unit, S2]** `max_qty` (worm, spinner, glow_bait): worm count 0 with 100 coins is 33; worm 90 with 100 is 9; spinner 10 with 24 is 4; glow_bait 5 with 7 is 0 (`blocked: "poor"`) and with 8 is 1; glow_bait 98 with 1,000 is 1; glow_bait 99 is 0 (`blocked: "full"`) at any coins, including 0.
- **AC-28 [Unit, S3]** The S3 example of AC-18 with the squared-distance comparison; `SHOP_DOOR_REACH` 1.0 and `SHOP_DOOR_RELEASE` 1.5 give 16 px and 24 px; with `SHOP_DOOR_REACH` 1.5 and `SHOP_DOOR_RELEASE` 2.5 the acquire distance is 24 px and the release distance 40 px.
- **AC-29 [Unit, S4]** On FULL-MINNOW, `sell_everything()` returns `coin_cap`, `sold` holding minnow/normal (99,999 at 5 = 499,995), `total` 499,995 and `blocked_at` (minnow, fine); `max_sellable(minnow, fine)` is 83,334; `sell(minnow, fine, 83334)` succeeds and the coins end at exactly 999,999 (a payout equal to the room is allowed); 83,335 is `coin_cap`, UNCH.
- **AC-30 [Unit, S5]** `needs_confirm`: bamboo_pole (95) at 140 coins is true and at 1,000 false; 33 worms (99) at 100 coins is true and 3 worms (9) false; at 100 coins a cost of 25 is true (exactly the threshold) and 24 false; a cost equal to the coins is true; at 0 coins it is true. A purchase is never refused for want of a confirm.
- **AC-31 [Unit, S6]** With fibreglass_pole owned, bamboo_pole is `superseded` and carbon_pole is not, and with 100 coins carbon_pole is `poor`. Precedence: owned gear at 0 coins is `owned`, a worm stack of 99 at 0 coins is `full`, unowned gear at 0 coins is `poor`.

**C. Validation (R11, R13)**

- **AC-32 [Unit]** SHOP-STARTER loads `ok` true, state Ready, with empty `failures` and `warnings`; a second `load` returns exactly `{ok: false, code: "already_loaded", state: "ready", failures: [], warnings: []}` and changes nothing.
- **AC-33 [Unit]** Each constant that is NaN, infinite, the text `"0.25"` or missing gives exactly one `shop_constant` failure (table `constants`, `field` the constant); nothing is clamped.
- **AC-34 [Unit]** Boundaries (loads / fails just outside): `SALE_ROUND_EPS` 1e-12 and 1e-6 / 9e-13 and 1.1e-6 (a range check with today's prices; the price scaling of Design-time numbers is not enforced); `SHOP_DOOR_REACH` 0.75 (with `SHOP_DOOR_RELEASE` 1.5) and 1.5 (with 2.0) / 0.7499 (with 1.5) and 1.5001 (with 2.0), each failing once with `shop_constant`; `SHOP_DOOR_RELEASE` 1.0 (with `SHOP_DOOR_REACH` 0.75) and 2.5 (with 1.5) / 0.9999 (with 0.75) and 2.5001 (with 1.5), each failing `shop_constant` and also `shop_door_band` (the gap is then 0.2499 and 1.0001); `SHOP_CONFIRM_FRACTION` 0.10 and 0.50 / 0.0999 and 0.5001. The band: reach 1.0 with release 1.25 loads and release 1.2499 gives one `shop_door_band` failure; reach 1.0 with release 2.0 loads and release 2.0001 gives one `shop_door_band` failure; reach 1.5 with release 2.5 loads and release 2.6 fails `shop_constant` and, with a gap of 1.1, `shop_door_band`.
- **AC-35 [Unit]** `STARTER with SHOP_DOOR_REACH = 0.5, SHOP_DOOR_RELEASE = 0.6, SHOP_CONFIRM_FRACTION = 0.6 and pike.sell_price = 600000` returns `invalid_data`, state Invalid, with exactly these failures in this order: (`shop_constant`, `SHOP_DOOR_REACH`), (`shop_constant`, `SHOP_DOOR_RELEASE`), (`shop_constant`, `SHOP_CONFIRM_FRACTION`), (`shop_door_band`), (`s1_unit_price_max`, pike, perfect). Every operation then returns `not_ready`; a `load` from Invalid with SHOP-STARTER gives Ready.
- **AC-36 [Unit, S1]** `s1_price_input`: a `sell_price` of 0, −1, 2.5 or `"5"`, and a `sell_mult` of 0.9, NaN, +INF, `"1.25"` or 1.00001 (five decimals) each give exactly one failure naming the species or quality; 1.1 and 1.2345 load.
- **AC-37 [Unit, S1]** `s1_unit_price_max` with `UNIT_PRICE_MAX` 1,000: price 500 with multiplier 2.0 (a unit price of exactly 1,000) loads; price 501 with 2.0 fails naming that species and quality; the check is a float comparison before the floor, so `sell_price` 1e300 fails (`s1_unit_price_max`, and also `s1_price_input` if it arrives as a float) with no overflow or script error.
- **AC-38 [Unit, S1]** A quality that pays less than a worse one for the same species gives exactly one `s1_quality_order` warning and `ok` stays true; two tiers paying the same give none.
- **AC-38a [Unit, S1]** `s1_eps_scale`: with `pike.sell_price` 400,000 (largest price 800,000, so the warning threshold is about 7.04e-10) and `UNIT_PRICE_MAX` 999,999, `SALE_ROUND_EPS` 5e-10 loads with `ok` true and exactly one `s1_eps_scale` warning (table `constants`, field `SALE_ROUND_EPS`), and `SALE_ROUND_EPS` 8e-10 and the default 1e-9 give none. SHOP-STARTER with `SALE_ROUND_EPS` 1e-12 (largest price 160, threshold about 1.4e-13) gives none. A `SALE_ROUND_EPS` outside its range still fails `shop_constant` and gives no `s1_eps_scale` warning.

**D. Edge cases**

- **AC-39 [Unit, listing]** With everything owned and 0 coins the listing still has 15 entries, each with its `blocked`; with a Hats table of only yellow_hat it has 12 entries and no error; after `new_game()` every entry is `poor` or `none` as its price and coins say.
- **AC-40 [Unit, selling]** Each of these is UNCH: `sell` with `qty` 0, −1, 2.5, `"3"` and NaN (`invalid_qty`); a ghost species or quality (`unknown_id`); `sell_everything()` on an empty cooler (`empty_cooler`).
- **AC-41 [Unit, selling]** A repeated `sell_stack` is `not_enough_fish` and no fish is sold twice; selling the last fish of a stack removes it from the next listing; no Fishdex, XP or level call is made.
- **AC-42 [Unit, buying]** `buy_lure(worm, 99)` at worm 1 is `stack_full` and buys none; `buy_lure(spinner, 1)` with 2 coins is `insufficient_coins`, UNCH.

**E. Cross-system**

- **AC-43 [Integration]** With the real Inventory and tables: selling FISH-MIX makes one Inventory change per stack, each naming `coins` and `cooler`; a gear purchase announces `coins` and `gear` and its auto-equip announces `gear`; a refusal announces nothing; the nine gear prices sum to 5,310 and the three hats to 1,800; buying pro_reel, carbon_pole and fluorocarbon_line with no earlier tiers costs 3,600 and each is auto-equipped.
- **AC-44 [Integration]** `buy_hat` is an Inventory operation that does not wear the hat; the Shop then calls `equip_hat`, and Hats AC-49 and the Shop's Rule 8 agree when read that way.
- **AC-45 [Integration, provisional (Amendment SA7)]** The Shop reads `UNIT_PRICE_MAX` from the Inventory; an Invalid Shop table ends boot in BootError listing every failure; Retry re-reads the data; the boot loads the Shop after Gear, Lures, Hats and Fish & Pool Data.
- **AC-46 [Integration, provisional (Amendments SA8, SA9, SA10)]** The door prompt record reaches the HUD, the action button is Ready while it exists, and an `interact` that Pool Interaction leaves unhandled reaches `door_press()`; the `shop` modal opens in the Island mode and is refused with `wrong_mode` in the Fishing mode.
- **AC-47 [Integration, provisional (Amendment SA6)]** The soft-lock contract `door_pool_reach`: for every anchor the Spawner can place, the edge distance (tiles, largest radius) from the `door_front` centre is greater than `CAST_REACH` 5 plus `HYSTERESIS` 0.5 = 5.5; an injected anchor at exactly 5.5 fails and one at 5.51 passes. The advisory `door_pool_margin` warns for an anchor at exactly 6.5 and not at 6.51, and never fails the check.
- **AC-48 [UI, provisional (Shop & Fishdex Screens)]** Retained screenshots in `production/qa/evidence/`: the listing at 0 coins and with items owned (the `owned`, `blocked` and `superseded` cues as words, not colour alone); the confirm; the sale result (one coin flash, one total); the "Put back" control after a purchase; the door prompt card; and, at a touch size, the action button Ready at the door.
- **AC-49 [UI, provisional (Shop & Fishdex Screens), playtest]** At least 4 of 5 testers, shown the listing at 0 coins, can say which item they could buy first after selling a Perch; after an auto-equip, at least 4 of 5 find and use "Put back" when asked to undo it (Game Feel; Open Question 9).
- **AC-50 [Integration, provisional (Shop & Fishdex Screens, HUD)] (Game Feel)** With the real Inventory and HUD on FISH-MIX: `sell` and `sell_everything` each leave the HUD's coin readout equal to `coins_after` on the frame the press is processed and start the coin flash exactly once (one `coin_flash_time` of 0.4 s; a restart inside the same frame counts as one), with the screen showing one total; a purchase does the same, and its auto-equip (an announcement naming only `gear` or `hats`) adds no second flash.

## Open Questions

| # | Question | Owner | Resolve by |
|--:|---|---|---|
| 1 | **`glow_bait` is a coin trap.** At 8 coins it costs 57% of a 14-coin cast (23% of a 35-coin one) and lifts the average sale multiplier from 1.0675 to about 1.132 (+6%); it breaks even only near 133 coins per cast, so Lures rule 4's "profit lure" label is false. `worm` and `spinner` pay only through landing rate, and on Minnow and Perch they lose coins unless the fight is already Hard. Relabel, re-price toward 3 to 4, or raise its `quality_bonus` | economy-designer (Lures owner) | Lures balance pass |
| 2 | **The "35 coins per cast" is unconfirmed.** A phase-weighted mean is about 29 at a 100% landing rate and about 25 at 85%, unless the player chooses deep or moon pools; the GDDs quote 11, 14 and 11 to 35. If it is 25, the 3-hour gear arc is nearer 4 hours. Run the Pool Spawner simulation (its Open Question 3, Hats Open Question 3) and write one agreed figure in Inventory F5, Gear Open Question 9 and Fishdex F1 | systems-designer | Before the Pool Spawner is implemented |
| 3 | **The late-game coin sink.** After about 4 hours coins have little to buy (100,000 to 270,000 idle). Options: a repeatable high-price lure (a "Golden fly", 40 to 60 coins, the only option that scales with the hoard; its `quality_bonus` must stay within `LURE_QUALITY_MAX` 0.50, so about 0.50 and not 0.60), cosmetic trophy hats (6 to 8 at 1,000 to 5,000 each, about 15,000 in all; Hats V6 requires one flavour, so this needs a Hats rule for a no-effect hat), or tier 5 gear (about 9,000 to 10,000 for the set, the most design work). Recommendation of the economy review: the Golden fly plus trophy hats. Not decided here | economy-designer, game-designer | Balance pass after the first playtest (also Inventory Open Question 5, Hats Open Question 4) |
| 4 | **The confirm threshold is untested.** `SHOP_CONFIRM_FRACTION` 0.25 is sized to catch a "Max" on a lure stack and a tier-4 piece; too low annoys, too high misses a mistake. Playtest how often it fires and whether players regret a purchase | ux-designer | First playtest |
| 5 | **Where the shop door soft-lock check lives.** Formula S3 needs a contract that no pool is in reach of `door_front`; Island owns the anchors and the markers, the Spawner owns pool size. Proposed: a validation check in Island at the largest pool radius (SA6). Confirm the owner | level-designer, lead-programmer | When the island is authored |
| 6 | **Priority.** The brief lists the Shop as MVP item 5 and as step 5 of the build order, while the systems index lists it as Vertical Slice; without it nothing spends coins (Gear's prices are unused). Confirm the priority, or ship the MVP with a stripped Shop (sell fish and buy the nine gear pieces first) | producer | Sprint planning |
| 7 | **A purchase as a retry point for the Fishdex's pending coins** (Fishdex Open Question 4): a purchase frees room under `COIN_MAX`. Unreachable in normal play; a one-line `settle()` call after a purchase would add it. Not decided | lead-programmer | Architecture |
| 8 | **How a press that one listener leaves unhandled reaches the next** (Pool Interaction, then the Shop). The same architecture decision as in Pool Interaction & Entry | lead-programmer | `/architecture-decision` |
| 9 | **Only the latest auto-equip can be undone.** A player who buys a hat and then a pole in one visit can put back the pole, not the hat. Accepted for now; a stack of undos would need the screen to show them | ux-designer | First playtest |
| 10 | **Quantity steps for lures** (1, 5, 10, Max) and the layout of the Sell view belong to the screens; this GDD gives only `max_qty` and `max_sellable` | ux-designer | Shop screen UX spec |
| 11 | **Deferred neighbour amendments.** SA2, SA3, SA4, SA6, SA7, SA8, SA9, SA10 and SA12 are not applied (SA13 waits for the screens GDD); until they are, those neighbours do not know about the Shop and the matching ACs stay provisional. SA10 (the HUD's shop prompt) and SA6 (the door checks) gate the door | producer | Core-layer review |
