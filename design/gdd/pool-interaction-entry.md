# Pool Interaction & Entry

> **Status**: In Review (revised 2026-11-07 after the first design review; awaiting re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-07
> **Last Verified**: 2026-11-03
> **Implements Pillar**: none (no pillars file exists; follows the core loop in design/game-brief.md)

## Summary

Pool Interaction & Entry is the link between walking the island and fishing. When the fisher's feet are within 5 tiles of a live pool's edge, it picks the nearest pool, shows a prompt with the pool's kind, size, difficulty rating for the player (with a "?" if a harder fish may bite) and time left, and on the button press asks Scene Flow to start the fishing scene with that pool. It never blocks a pool for being too hard and never marks a pool as fished (the Fishing Duel does), and it exists so the world loop and the duel loop become one game.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Player Character & Movement, Pool Spawner, Difficulty Rating, Catch Roller, Inventory & Currency, Scene Flow & Transitions, Input & Touch Controls, Island World & Collision (soft), Angler XP & Level (soft, provisional)`

## Overview

Pool Interaction & Entry is the step between walking and fishing. Every frame the island is running, it looks at where the fisher stands and at the pools the Pool Spawner lists, and decides whether one of them is close enough to fish. When one is, it shows the prompt (the pool's kind and size, its difficulty rating for the player right now, a "?" when a harder fish may bite, and the time it has left) and waits for the `interact` press. The press asks Scene Flow to start the fishing scene with that pool. If the fisher walks away, the pool expires, or the pool is already used, the prompt goes away. The player's only decision here is whether to step up to a pool and press the button; the system itself never blocks a pool because it is too hard, since the rating is information. It owns who may enter a pool and when ("near"), the content of the prompt, and the hand-off of a pool to the duel (the Fishing Duel, not this system, marks the pool as fished when a cast is confirmed: rule 10). Without it, the player would walk past pools they could never fish, and the world loop and the duel loop would stay two separate games.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. What it owns.** The **target**: at most one pool id the prompt is about, or none. It also owns the **prompt record** published for the HUD (rule 8) and the decision to start the fishing scene. It owns no pool, no rating rule, no inventory and no transition: the pools belong to the Pool Spawner, the rating to Difficulty Rating, the equipped gear to the Inventory and the scene switch to Scene Flow.

**2. When it runs.** Once per physics frame, after the fisher has moved and the Pool Spawner has ticked, so the feet point and the pool list are both this frame's. It does nothing while Scene Flow reports `prompt_allowed` false: the target is cleared and no prompt is published (the world is frozen, a modal or a transition is running, or the re-entry cooldown after a return is still counting). Clearing also forgets the retained target (rule 5): on the first frame the prompt is allowed again, a pool is acquired only if it is within `CAST_REACH`, not within the extra `HYSTERESIS` band.

**3. Which pools are candidates.** A pool is a candidate when the Pool Spawner lists it (`pools()`), its `used` flag is false, and the fisher's feet are in reach of it (rule 4). A used pool is never a candidate, so a pool the player has just fished cannot be entered again while it fades. Pool ids are unique and never reused (Pool Spawner AC-47), so a remembered id can never match a different pool.

**4. The reach.** The fisher's **feet point** is compared with the pool's **centre** (the centre of its anchor tile) and its **radius** (from its `size`: small, medium or large). The **edge distance** is the distance from the feet to the pool's edge, never below 0. A pool is in reach when its edge distance is at most `CAST_REACH` (5 tiles); no facing is required and the fisher may stand in shallow water or on land. `CAST_REACH` is wider than a short cast on purpose: Island allows an anchor up to `ANCHOR_SHORE_MAX` tiles from its nearest walkable tile, and the reach must cover that anywhere on the shore tile, so that **every pool the Spawner can place can be fished from somewhere**. This is a test-time contract with Island (Formulas F1).

**5. One target, and it does not flicker.** The target is the candidate with the smallest edge distance; ties go to the smaller distance to the pool's centre, then to the lowest pool id. The current target is **retained** while it is still listed and not used and its edge distance is at most `CAST_REACH` plus `HYSTERESIS` (0.5 tile), unless another candidate is closer by more than `HYSTERESIS`. So a pool is acquired at `CAST_REACH` and released only beyond `CAST_REACH + HYSTERESIS`, and standing on the border of the reach or between two pools does not make the prompt blink or switch. With no candidate and no retained target, there is no target. When the previous target is gone (expired, removed, used) the target is simply the best candidate.

**6. Can the fisher fish?** A target is shown only if the inventory reports a Pole, a Reel and a Line equipped. Gear slots are never empty (Inventory rule 5), so this is a defensive check that cannot fail in play. If it does fail (a corrupt state), there is no target, the player sees no message, and the failure is logged once until it clears.

**7. The press.** When `interact` is published on a frame with a target, this system asks Scene Flow to start the fishing scene with that pool: `enter_fishing(pool)`, where `pool` is the Spawner's current record of it, exactly as `pool(id)` returns it (`id`, `anchor_id`, `tile`, `region`, `type`, `size`, `expires_in`, `used`). The press is **handled** only when there is a target; with no target this system leaves it unhandled so whoever else listens (a future shop door) can act on it (how an unhandled press is passed on is an architecture decision, see the ADR note under Interactions). If Scene Flow accepts, the target and the prompt are cleared at once. If it refuses, nothing else happens: the press is dropped and the prompt stays, except that `unknown_pool` (the pool vanished that frame) and `wrong_state` clear the target. A press that was sent to Scene Flow is **handled** whatever the answer: it is never passed on to another listener after a refusal. There is no player-facing message, since the refusals (a transition running, a modal open, the re-entry cooldown) are states the prompt already hides.

**8. The prompt record.** While there is a target, this system publishes one record for the HUD to draw: the pool id, its **type** (id and name), its **size** (id and name), its **rating** (tier id, name and colour, and the `uncertain` flag that shows "?"), the **time left** (`expires_in` in seconds, read fresh every frame), and an **expiring** flag (true when `expires_in` is at or below the Spawner's `FLICKER_TIME`). The record exists only while the system is Prompting, which already means a press would be accepted, so it carries no "can enter" flag. With no target it publishes none. The HUD owns how it looks; this system owns what it says.

**9. The rating.** The rating is `rate_pool` over the **adjusted fish table** that the Catch Roller's `table_for(pool type, pool size, hat)` returns (the pool type's table after the pool-size and hat rarity shift, so the prompt rates the same weights as the lure picker and the roll), with **No lure** and the player power `P` from the Gear & Stat Engine. `P` is `compute(equipped ids, level)`: the equipped ids come from the Inventory, and the **level is read from Angler XP & Level** (**provisional**: 1 until that system exists, the same stand-in the Gear & Stat Engine uses). The Gear & Stat Engine does not hold the level; it only takes it as an argument. The `hat` is the worn hat's effects (`rarity_shift`, `quality_bonus`): the worn hat's id is read from the Inventory's Hat slot, and Hats maps it to the effects, both 0 for no hat, for the Yellow Hat, and until Hats is designed (**provisional**). While a pool is the target, `P` is worked out each frame (a pure function of the equipped ids and the level, so no announcement from the Inventory or Angler XP is needed), and the rating is computed when a pool becomes the target, when the target switches to another pool, or when `P` or the worn hat's effects differ from those of the cached rating; otherwise the cached rating is kept. **The cache is cleared together with the target**, whenever the target is lost or cleared for any reason (rules 2, 5 and 7). A pool that is acquired again, for example after a modal closes or after the re-entry cooldown, is therefore always rated afresh with the current `P` and hat, and no rating is ever carried across an Idle period. It is never recomputed from the clock or the fisher's position. The prompt always rates with No lure; the lure picker shows how each lure changes it. If the call fails (`not_ready`, or a bad id), the prompt is shown **without a rating** (the rating is information and never blocks, Difficulty Rating rule 8), and the failure is logged once. Entering is still allowed.

**10. Marking a pool as fished.** This system **never** calls `mark_used`. The Fishing Duel does it when the player confirms a lure, using the pool id it received on entry (Scene Flow rule 5), so a pool is spent only by a cast and never by backing out. On return to the island this system finds the pool used (not a candidate) or still alive after a back-out (a candidate again once Scene Flow's cooldown has passed). The Pool Spawner now says the same (amendment A1, applied 2026-11-03: its rule 5, Interactions and Dependencies rows, AC-50 and open question 8 name the Fishing Duel as the caller). This system also never spends a lure, picks a lure, awards anything or reads the Fishdex.

**11. What it does not do.** It never blocks a pool because it is too hard, never moves the fisher or turns it to face the water, never plays a cast animation, never draws the prompt, joystick or action button (the HUD does), and never keeps pools or ratings across a save: its only state is the target, and Save & Load does not store it.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Idle | No target; nothing published | Start; or the target is lost or cleared | A candidate exists and `prompt_allowed` is true |
| Prompting | A target is set; the prompt record is published | A candidate exists and `prompt_allowed` is true and the gear check passes | `prompt_allowed` becomes false; the target is no longer retained (beyond `CAST_REACH + HYSTERESIS`, used, expired or removed); the gear check fails; or `enter_fishing` is accepted |

Within Prompting the target changes without leaving the state when another candidate is closer by more than `HYSTERESIS` (rule 5); the rating is then recomputed for the new target. There is no state while the fishing scene runs: the world is frozen and `prompt_allowed` is false, so the system is Idle until Scene Flow resumes the island and the re-entry cooldown ends.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Player Character & Movement, Pool Spawner, Difficulty Rating, Inventory & Currency, Scene Flow & Transitions and Input & Touch Controls, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Player Character & Movement | Reads | The feet point, each frame | Player defines the position |
| Pool Spawner | Reads | `pools()` (id, anchor_id, tile, region, type, size, expires_in, used) and its `FLICKER_TIME` | Spawner owns the pools |
| Island World & Collision | Reads (constants) | `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX`, for the reach and its test-time contract | Island defines them |
| Fish & Pool Data | Reads | The pool type's name, the size names, and the rating tier names and colours | Fish & Pool Data defines the tables |
| Catch Roller | Calls | `table_for(pool type, pool size, hat)`, the adjusted fish table for `rate_pool` | Catch Roller defines the table |
| Hats (provisional) | Reads | The effects of the worn hat id, `rarity_shift` and `quality_bonus`, 0 until Hats exists | Hats will define them |
| Difficulty Rating | Calls | `rate_pool(fish table, No lure, P)` | Difficulty Rating defines the rating |
| Gear & Stat Engine | Calls | `compute(equipped ids, level)` for the player power `P`; the level is an argument, supplied by Angler XP & Level (below) | Gear defines `P` |
| Inventory & Currency | Reads | The equipped Pole, Reel and Line (for the defensive check, and as the arguments to `compute`) and the worn hat's id (Hat slot) | Inventory owns the gear and the Hat slot |
| Input & Touch Controls | Reads | `interact`, live only in the Overworld context | Input defines the signal |
| Scene Flow & Transitions | Calls and reads | Calls `enter_fishing(pool)`; reads `prompt_allowed` | Scene Flow defines both |
| Fishing Duel | Hands a pool to | The pool record on entry; the Duel marks it used (rule 10) | Duel owns the cast and `mark_used` |
| HUD & Interaction Prompt | Is read by | The prompt record (rule 8) | The HUD owns the layout; this system owns the content |
| Angler XP & Level | Reads | `get_level()` each physics frame, the `level` argument of `compute`; 1 until Angler XP & Level is built (it is a Vertical Slice system) | Angler XP & Level defines the level (designed 2026-11-17; amendment X9 there) |

> **→ becomes an ADR**: whether this system is a node in the island scene or a plain object, how it is called each frame in relation to the Spawner tick, and how the prompt record reaches the HUD (a signal or a read) are architecture decisions (`/architecture-decision`).

## Formulas

### Constants

| Constant | Value | Safe range | Source | Affects |
|---|---|---|---|---|
| `TILE_SIZE` | 16 px | fixed | Island (registry `tile_size`) | Tile to pixel conversion |
| `POOL_RADIUS` | small 1.0, medium 1.5, large 2.5 tiles | fixed | Island (registry `pool_radius_*`) | The edge of a pool |
| `ANCHOR_SHORE_MAX` | 5 tiles | 4–7 (Island's range), but see the coupling below | Island data file | Only the contract in F3 |
| `CAST_REACH` | 5 tiles (80 px) | `ANCHOR_SHORE_MAX` + 0.7071 − 1 or more, up to 7 | data file | How far from the water the prompt appears |
| `HYSTERESIS` | 0.5 tile (8 px) | 0.25–1.0 | data file | How sticky the target is |
| `FLICKER_TIME` | 10 s | fixed | Pool Spawner | The expiring flag |

**Coupling.** `CAST_REACH ≥ ANCHOR_SHORE_MAX + 0.7071 − 1` must hold, and the data load asserts it (F3). With `CAST_REACH` 5 that means `ANCHOR_SHORE_MAX` of 4 or 5 only; Island's 6 and 7 need a `CAST_REACH` of 6 or 7 (7 leaves 0.29 tile of slack, like the default).

### F1. Edge distance and reach

The edge_distance formula is defined as:

`centre = ((tx + 0.5) · TILE_SIZE, (ty + 0.5) · TILE_SIZE)` · `R = POOL_RADIUS[size] · TILE_SIZE` · `d = |feet − centre|` · `e = max(0, d − R)` · `in_reach(e) = e ≤ CAST_REACH · TILE_SIZE`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| tx, ty | int | 0–63 | Pool Spawner (`pool.tile`) | The pool's anchor tile |
| size | text | small, medium, large | Pool Spawner (`pool.size`) | Sets the radius |
| feet | 2D float, px | inside the 1024 × 1024 map | Player Character & Movement | The fisher's feet point |
| d | float, px | 0 or more | calculated | Distance from the feet to the pool centre |
| R | float, px | 16, 24 or 40 | calculated | The pool's radius |
| e | float, px | 0 or more | calculated | Edge distance; 0 when the feet are over the pool |

**Output Range:** `e` is 0 or more; `in_reach` is a boolean, true at exactly the limit (inclusive). **Example:** a medium pool on tile (20, 30) has centre (328, 488) and R = 24. Feet at (418, 488): d = 90, e = 66, in reach. Feet at (433, 488): d = 105, e = 81, out of reach (the limit is 80). The same feet and a small pool (R = 16): e = 89, out; a large pool (R = 40): e = 65, in. Feet at (388, 548): d = 84.85, e = 60.85, in reach.

### F2. The target, with hysteresis

The target formula is defined as:

`C = { p listed by pools(), not used, e_p ≤ CAST_REACH · TILE_SIZE }` (the candidates) · `K = C, plus the previous target t if it is still listed, not used and e_t ≤ CAST_REACH · TILE_SIZE + HYSTERESIS · TILE_SIZE` (the retained set) · `best = the member of K with the smallest e, ties to the smaller d, then the lowest id` · `target = t if t is in K and not (e_best < e_t − HYSTERESIS · TILE_SIZE); otherwise best; none if K is empty`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| C | set of pool ids | 0–8 members | calculated | The candidates this frame (in reach) |
| K | set of pool ids | 0–8 members | calculated | C plus the retained previous target |
| t | pool id or none | — | the previous frame's target | The sticky pool |
| e_p, e_t, e_best | float, px | 0 or more | F1 | Edge distances |
| d | float, px | 0 or more | F1 | Distance to the pool centre, for ties only |
| HYSTERESIS | float, tiles | 0.25–1.0 | data file | The switch and release margin |

**Output Range:** the target is one pool id from K or none. A new pool can take the target from `t` only by being closer by **more than** `HYSTERESIS · TILE_SIZE` (strictly), so A-to-B and B-to-A cannot both hold at once and the target cannot flip-flop. The reach border has an 8 px dead band (acquire at 80 or less, release above 88). The result does not depend on the order of `pools()`. **Example:** (limit 80 px, margin 8 px) the target A is at e = 85 (retained, because 85 ≤ 88). A new pool B comes in reach at e = 79: it does not take over (79 is not below 85 − 8 = 77). At e = 76 it does (76 < 77). If A reaches e = 89, it leaves K and B, if in reach, is the target. Two pools with no previous target both at e = 50 and d = 66 and 74: the first wins by the smaller d; at equal d the lower id wins. **Testing note:** compare squared distances for the reach checks, or use axis-aligned integer pixels, since equality at 80 and 88 px is fragile in floating point.

### F3. Reachability contract (test time, not a runtime rule)

The reachability formula is defined as:

`need(a) = sqrt(d2(a, shoreTile(a))) + √2/2 − POOL_RADIUS[small]` · the contract holds when `max over all anchors a of need(a) ≤ CAST_REACH`. It is asserted when the data loads (a failure names the anchor and the data load fails; it never changes the reach at runtime).

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| d2(a, shoreTile(a)) | int, tiles² | 0–`ANCHOR_SHORE_MAX`² | Island (shoreTile rule) | Squared distance from the anchor to its shore tile |
| √2/2 | float, tiles | 0.7071 | constant | The farthest a feet point can be from the shore tile's centre (its corner) |
| POOL_RADIUS[small] | float, tiles | 1.0 | Island | The smallest pool, the worst case, since a pool can always be shrunk to small |

**Output Range:** `need(a)` is at most `ANCHOR_SHORE_MAX + 0.7071 − 1.0`. **Example:** with `ANCHOR_SHORE_MAX` 5 and an anchor at d2 = 25, need = 5 + 0.7071 − 1 = 4.7071 tiles, at most 5 (slack 0.29 tile, 4.7 px). With `ANCHOR_SHORE_MAX` 6 and an anchor at d2 = 36, need = 5.7071, and the contract fails at `CAST_REACH` 5: the reach must then be raised to 6 or more. The bound is an upper bound on the true need (for the (3, 4) offset at d2 = 25 the true worst corner gives 4.7009), and it does not depend on where in the tile the fisher can really stand. `need` is negative for an anchor at d2 = 0 (−0.29), which is harmless inside the maximum. With `CAST_REACH` 5 it holds for `ANCHOR_SHORE_MAX` 4 (need 3.71) and 5 (4.71) and fails for 6 (5.71) and 7 (6.71); at 7 only a `CAST_REACH` of 7 passes.

## Edge Cases

*`game-designer` and `systems-designer` were not consulted for Detailed Design and Edge Cases: Lean mode. Review manually before production.*

"Logged once" means one log entry for one episode of the condition; the entry is armed again when the condition clears.

**Pools and targeting**

- **If the Pool Spawner is not ready (`pools()` returns `not_ready`)**: no target, nothing published, and the failure is logged once until `pools()` answers again.
- **If two pools are at the same edge distance**: the smaller distance to the centre wins, then the lower id (F2). The result never depends on the order of `pools()`.
- **If the fisher is inside two overlapping pool circles** (the Spawner never relaxes its overlap test, so this should not happen): both have an edge distance of 0 and the tie rule above decides.
- **If the target pool expires, is removed or becomes used while the prompt is shown**: it is not in `pools()` (or is used) on that frame, so the prompt is gone on the same frame and no message is shown. A press on that frame is not consumed.
- **If a pool the fisher is standing near is already used** (just fished, fading): it is not a candidate and no prompt appears for it. If another pool is in reach, that one is the target.
- **If the fisher moves along the border of the reach**: the target is acquired at an edge distance of 80 px or less and kept until it passes 88 px (F2), so the prompt does not blink.
- **If the feet point is not a finite pair of numbers**: no target for that frame, nothing is published, and the failure is logged once until it clears.
- **If the fisher is loaded or placed by a new game, a load or a restart**: the target is cleared and worked out again from the first frame, so no id from before can be retained.

**The press**

- **If `interact` is pressed on the frame a pool first comes in reach**: the target is worked out first (rule 2), so the press is accepted for that pool.
- **If `interact` is pressed with no target**: it is not consumed and nothing happens here.
- **If `enter_fishing` is accepted**: the target and the prompt are cleared in the same frame, so a second press (Input coalesces presses of a frame) cannot start a second entry.
- **If `enter_fishing` is refused** (`transition_running`, `modal_open`, `already_fishing` or `reprompt_blocked`): the press is dropped and the prompt stays; these cases normally cannot happen, because `prompt_allowed` is false in them and the system is Idle. `unknown_pool` or `wrong_state` clear the target and are logged once.
- **If the fisher returns after backing out of the lure picker (`cancelled`)**: the pool was not marked used (rule 10), so it is a candidate again once Scene Flow's re-entry cooldown (0.5 s of world time) has passed; the fisher stands where they stood, so the prompt returns for the same pool after the cooldown.
- **If the fisher returns after a `caught` or `escaped` outcome**: the pool is used and fading, so it is not a candidate; the prompt shows only for another pool in reach, after the cooldown.
- **If a modal (the inventory screen, the pause menu) is opened and closed on the island**: the world is frozen while it is open, so the system is Idle; on the first running frame after it closes the prompt returns for a pool in reach and the rating is computed afresh with the current `P` and hat (the target was cleared, so no cached rating exists: rule 9). There is no cooldown here, because the cooldown follows only a return from the fishing scene.

**The rating and the prompt**

- **If the gear or level changes while no pool is the target**: nothing is computed until a pool becomes the target, and then the rating uses the current `P`. The gear, the level and the worn hat can only change while a modal has frozen the world, when the system is Idle and holds no cached rating, so the first rating after the change is computed on re-acquisition. If `P` or the hat's effects change while the system is Prompting by any other route, the rating is recomputed on that frame because they differ from the cached ones (rule 9).
- **If `table_for` or `rate_pool` fails** (`not_ready`, an unknown pool type or size, an invalid hat, an unknown species in the pool type's table, an invalid power): the prompt is shown with no rating and no "?", the failure is logged once for that pool, and entering is still allowed (Difficulty Rating rule 8).
- **If the pool's type is unknown to Fish & Pool Data**: the prompt shows the raw id text in place of the name, the rating fails as above, and entering is still allowed; the Duel then decides what to do with the pool.
- **If the pool's size is not small, medium or large**: its radius is unknown, so the reach cannot be worked out; the pool is never a candidate and the failure is logged once for that pool. (The Spawner only produces the three sizes, so this is a data-bug guard.)
- **If the equipped Pole, Reel or Line is missing**: no target and no prompt, no message, logged once until it clears (rule 6).
- **If `expires_in` is at or below `FLICKER_TIME`**: the record's `expiring` flag is true (boundary included) so the HUD can pulse the time. The pool itself stays enterable until the Spawner removes it.
- **If the world is running but the fisher is walking fast past several pools**: the target follows F2 each frame; the rating is recomputed on each acquisition, which is a pure function of the pool type and `P`, so it does not cost the frame.

**Boundaries of the design**

- **If a pool is placed 5 tiles from its shore tile** (the farthest Island allows): it is still in reach from the shore tile's centre (F3). If `ANCHOR_SHORE_MAX` is raised without raising `CAST_REACH`, the data load fails the contract naming the anchor, so an unfishable pool can never ship.
- **If a pool is on the far side of an obstacle** (a wall or a building between the fisher and the water): it is in reach if the distance says so. The reach does not check for a clear line, since a cast goes over the obstacle; the Island's layout keeps this rare and it is not treated as a bug.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Player Character & Movement | Hard | The feet point each frame | Designed (Player Interactions row names this system) |
| Pool Spawner | Hard | `pools()` and its `FLICKER_TIME` | Designed (interface provisional until this GDD; amendment A1) |
| Difficulty Rating | Hard | `rate_pool` with No lure and `P` | Designed (Interactions row names this system) |
| Gear & Stat Engine | Hard | `compute` for the player power `P` | Designed |
| Fish & Pool Data | Hard | The pool type's name, the size names, the rating tier names and colours | Designed |
| Catch Roller | Hard (amendment A5) | `table_for(pool type, pool size, hat)` | Designed |
| Hats | Data contract (provisional) | The worn hat's `rarity_shift` and `quality_bonus`, 0 by default | Not designed |
| Angler XP & Level | Soft (level 1 until it is built) | `get_level()` each physics frame for `compute` | Designed (amendment X9 applied 2026-11-17) |
| Inventory & Currency | Hard | The equipped Pole, Reel and Line (a defensive check, and the arguments to `compute`) and the worn hat's id (Hat slot) | Designed |
| Scene Flow & Transitions | Hard | `enter_fishing(pool)` and the `prompt_allowed` flag | Designed (Interactions row names this system) |
| Input & Touch Controls | Hard | The `interact` press in the Overworld context | Designed |
| Island World & Collision | Soft | `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX`, for the reach and the F3 contract | Designed (amendment A2) |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| HUD & Interaction Prompt | Hard | The prompt record (rule 8) | Not designed |
| Fishing Duel | Data contract | The pool record handed over on entry; the Duel marks the pool used | Not designed |
| Lure Picker & Catch Result | Indirect | The pool's type and size, through the Duel | Not designed |
| Catch Roller | Indirect | The pool's type and size, through the Duel | Not designed |

**Amendments to designed GDDs:**

- **A1, Pool Spawner** (applied 2026-11-03): rule 5, the Interactions and Dependencies rows, AC-50 and open question 8 said that Pool Interaction & Entry calls `mark_used` on a confirmed cast. They now say that **the Fishing Duel** does (Scene Flow rule 5), and that this system only reads `pools()`/`pool(id)`. `mark_used` is never called by this system.
- **A2, Island World & Collision** (applied 2026-11-03): its Interactions, Dependencies and Cross-References rows said Pool Interaction reads a pool's `shoreTile` through the Pool Spawner. They now say it reads `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX`, and both `ANCHOR_SHORE_MAX` rows carry the F3 coupling `CAST_REACH ≥ ANCHOR_SHORE_MAX + 0.7071 − 1`.
- **A3, Systems index** (applied): row 8 also lists Gear & Stat Engine and Fish & Pool Data, which this system calls directly, and now Catch Roller.
- **A5, from the Catch Roller GDD** (applied 2026-11-03): the prompt rates with the Catch Roller's adjusted fish table, `table_for(pool type, pool size, hat)`, not the pool type's raw table, so it agrees with the lure picker and the roll (Core Rule 9, AC-57 to 59). The hat effects are 0 until Hats exists.
- **A4, Scene Flow**: no change; its `prompt_allowed` and `enter_fishing` rows already match. Scene Flow's shared boot amendment (wait for all data tables) is unaffected.
- **A6, pending (found by the 2026-11-07 design review; not yet applied to the other GDDs):** (a) **Fish & Pool Data**: add this system as a reader of the pool type name, the size name and the rating tier name and colour in its Interactions and Dependencies tables. (b) **Player Character & Movement**: its Interactions row says this system reads the feet point, the foot box and the facing; it reads the feet point only. (c) **Gear & Stat Engine**: its Interactions row names `compute`'s `slot_empty` as the "able to fish" signal; this system uses the Inventory's `equipped()` as the defensive check and calls `compute` only for `P`. (d) **Angler XP & Level**, when designed: it must expose the level this system reads. (e) **Player Character & Movement and Inventory & Currency** both claim the worn hat id (Player: "display only"; Inventory: the Hat slot, which this system reads); resolve in `/review-all-gdds`.

## Visual/Audio Requirements

This system draws and plays nothing itself. It supplies the target and the prompt record, and what the island view and the HUD draw from them is:

- **A target marker on the pool.** The targeted pool gets a ring or corner brackets around its disc (the pool's radius plus a few pixels), drawn above the pool's own ripples, so the player can tell which pool the prompt is about when two are in reach. It is code-drawn for the MVP, readable at the 180 × 320 view, and does not rely on colour alone (a shape and a slow pulse, not the colour of the pool or of the rating).
- **No marker for a pool that is not the target.** Pools keep the Spawner's markers (ripples, flicker in the last 10 seconds); this system adds nothing to them.
- **The prompt** is drawn by the HUD (UI Requirements): text and a rating badge in the rating's colour, with the "?" and the time left. The expiring state is a visible pulse of the time, not a colour change alone.
- **The fisher does not turn or animate for a cast.** No cast pose exists in the MVP (Player rule 12); the wipe to the fishing scene starts at the press.
- **Audio.** None is specified here; a soft cue when a pool becomes the target and a "cast" sound on the press belong to a later audio pass.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the marker requirement is defined; after the art bible is approved, `/asset-spec system:pool-interaction-entry` can turn it into a per-asset description.

## Game Feel

- **There is always a next thing to press.** Because the prompt appears up to 5 tiles from a pool's edge (about half the screen width), a pool comes with its prompt before the player is "on" it, so walking toward a shimmer ends in an offer rather than a search for the exact spot.
- **Press near a pool and something happens; press away and nothing does.** `interact` with no target is simply unhandled, so mashing the button on the island never produces an error, a sound or a delay.
- **No blinking, no snapping.** The prompt does not flicker on the border of the reach (a 0.5-tile dead band) and does not jump between two pools unless the new one is clearly closer; the target marker makes the choice visible.
- **One press, one entry.** The wipe starts on the tick the press is accepted (Scene Flow), the prompt vanishes at once, and a second press in the same moment does nothing.
- **Difficulty is advice, not a gate.** The rating colours the prompt, but a "Super hard" pool can be fished like any other; the player decides whether to try it.
- **Coming back is calm.** After a return the prompt waits about half a second (Scene Flow's cooldown) and then returns for a pool that was only backed out of, so the button that closed the lure picker cannot immediately re-enter the same pool.
- **A fished pool is gone.** It stops being offered the moment it is used and fades; the player never sees a prompt for a pool they have just spent.

All of this is checked in play on a phone, and the reach and margin are tuned in data (Open Questions 6).

## UI Requirements

This system has no screen of its own. It publishes the **prompt record** (Core Rules 8) and the HUD draws it:

- **Contents.** The pool's kind (the type name) and size name, the rating badge (name and colour, with a "?" next to it when `uncertain`), and the time left (from `expires_in`, formatted by the HUD, pulsing when `expiring`). With no rating (a failed `rate_pool`), the badge is omitted.
- **One prompt at a time**, near the fisher or at a fixed place on the HUD (the HUD decides), readable at the 180 × 320 view and one-handed on a phone.
- **The action button.** On touch, the on-screen action button publishes `interact`; this system only reads the press. Whether the HUD dims or hides the button when there is no target is the HUD's choice.
- **No message for refusals.** The prompt simply stays or goes; no "you cannot fish here" text exists.

> **📌 UX Flag — Pool Interaction & Entry**: This system has UI requirements. In Phase 4 (Pre-Production), run `/ux-design` to create a UX spec for the HUD prompt (it will be authored with the HUD & Interaction Prompt) **before** writing epics. Stories that reference this UI should cite `design/ux/hud.md`, not this GDD directly.

## Cross-References

| This document references | Source GDD | Element referenced | Nature |
|---|---|---|---|
| `pools()`, the pool record fields, `FLICKER_TIME`, ids never reused | `design/gdd/pool-spawner.md` | Core Rule 5, Interactions table, AC-47, AC-50 | Data dependency; amendment A1 applied (the Duel calls `mark_used`) |
| `TILE_SIZE`, the pool radii, `ANCHOR_SHORE_MAX`, the `shoreTile` rule | `design/gdd/island-world-collision.md` | Formulas F3 and the anchor table | Data dependency; amendment A2 |
| `enter_fishing(pool)`, `prompt_allowed`, `REPROMPT_COOLDOWN`, the refusal codes, `leave_fishing` outcomes | `design/gdd/scene-flow-transitions.md` | Core Rules 5, Formulas F2 | State trigger and rule dependency |
| `rate_pool` with No lure, "never blocks" | `design/gdd/difficulty-rating.md` | Core Rules 6 and 8 | Rule dependency |
| `compute` and the player power `P` | `design/gdd/gear-stat-engine.md` | Player power | Data dependency |
| Gear slots never empty | `design/gdd/inventory-currency.md` | Core Rule 5 | Rule dependency |
| `interact` in the Overworld context | `design/gdd/input-touch-controls.md` | Core Rules 1 and 2 | Ownership handoff |
| The feet point | `design/gdd/player-character-movement.md` | Core Rule 1 | Data dependency |
| Pool type name, size names, rating tier names and colours | `design/gdd/fish-and-pool-data.md` | Pool type, size and rating tier tables | Data dependency |
| `table_for` (the adjusted fish table the prompt rates with) and the hat effects | `design/gdd/catch-roller.md` | Core Rule 5, F1 | Data dependency; amendment A5 applied |

## Acceptance Criteria

*Drafted by `qa-lead` against Core Rules, Formulas and Edge Cases; gaps they found were fixed in the GDD before writing (Lean mode: the only specialist review of this section).*

**Conventions.** **[Unit]** is a headless gdUnit4 test of the system with every collaborator injected and no scene; it is blocking. **[Integration]** uses a real collaborator (the real Scene Flow cooldown, the real Island data). **[Integration, provisional]** needs a system with no GDD yet and is reported as skipped, never passed vacuously. **[UI, manual]** is a retained screenshot or documented playtest in `production/qa/evidence/`, provisional on the HUD GDD.

**Fixtures and mocks.** The test calls one frame step with the feet point, the pool list, `prompt_allowed`, the `interact` press and `P`; no real clock is read. **POOLS** is a stub `pools()` (id, tile, size, type, expires_in, used) with a `not_ready` mode. **SF** is a Scene Flow stub with a scripted `prompt_allowed` and `enter_fishing` result (accepted, or refused with a code) that counts calls and records the pool argument. **RATE** is a `rate_pool` stub that records its arguments and call count and can fail. **TABLE** is a `table_for` stub that returns a scripted adjusted table, records its arguments and can fail. **GEAR** gives the equipped Pole, Reel and Line and a `compute` stub returning `P` that records its `level` argument. **LEVEL** is a stub of the angler level from Angler XP & Level (1 until that system exists) that a test can change. **HAT** gives the worn hat's id (Inventory Hat slot) and the effects it maps to (no hat is `{0, 0}`). **DATA** is a Fish & Pool Data stub for the pool type names, the size names and the rating tier names and colours. **SPAWN_SPY** counts `mark_used` calls. **LOG** is a log spy. **INPUT** records whether the press was handled. Constants: `TILE_SIZE` 16 px, radii 16 / 24 / 40 px, `CAST_REACH` 80 px, `HYSTERESIS` 8 px, `FLICKER_TIME` 10 s. **Reference pool M**: medium, tile (20, 30), centre (328, 488), R 24. Feet are axis-aligned integer pixels, so 80 and 88 are exact; reach checks compare squared distances.

**A. Reach (rule 4; F1)**
- **AC-01 [Unit]** Given pool M, when feet are (418, 488), then the edge distance is 66 px and the pool is in reach; at (433, 488) it is 81 px (out); the same feet with a small pool give 89 (out) and with a large pool 65 (in).
- **AC-02 [Unit]** Given pool M, when feet are (432, 488), then the edge distance is exactly 80 px and the pool is in reach (inclusive); at (433, 488) it is out.
- **AC-03 [Unit]** Given the same tile and feet 96 px from the centre, then the small (edge 80), medium (72) and large (56) pools are all in reach; at 97 px the small pool (81) is out and the medium (73) is in.
- **AC-04 [Unit]** Given pool M and feet at (388, 548), then d is 84.85, the edge distance is 60.85 and the pool is in reach.
- **AC-05 [Unit]** Given feet at the centre (328, 488) and at (340, 488), then the edge distance is 0 for both (never negative) and the pool is a candidate.
- **AC-06 [Unit]** Given the same feet point, when the fisher's facing and the terrain under the feet change, then the reach result is identical (neither is an input).
- **AC-07 [Unit]** Given `CAST_REACH` injected as 6 tiles, then pool M at an edge distance of 96 px is in reach; with the default 5 it is out (the value comes from data, not a literal).

**B. Candidates (rule 3)**
- **AC-08 [Unit]** Given pool M at edge distance 0, when `used` is true, then it is never the target, even with no other pool; when `used` is false and it is listed, it is a candidate; when it is absent from `pools()`, it is not.
- **AC-09 [Unit]** Given pool id 7 was the target and is removed, when a new pool with id 8 appears on the same tile, then id 8 is evaluated as a fresh candidate and id 7 is never retained.

**C. Target and hysteresis (rule 5; F2)**
- **AC-10 [Unit]** Given no previous target and pools A (e = 60) and B (e = 40) in reach, then the target is B.
- **AC-11 [Unit]** Given no previous target and two pools both at e = 50, one small (d = 66) and one medium (d = 74), then the target is the one with d = 66.
- **AC-12 [Unit]** Given equal e and equal d, then the lower pool id is the target.
- **AC-13 [Unit]** Given three or four pools, when `pools()` is returned in every permutation, then the target is the same in all of them.
- **AC-14 [Unit]** Given no previous target, when a pool is at e = 81, then there is no target; at e = 80 it becomes the target.
- **AC-15 [Unit]** Given target A, when its e is 85 or 88, then A is kept; at e = 89 with no other candidate there is no target (Idle).
- **AC-16 [Unit]** Given target A at e = 85 and a new in-reach pool B, then B at 79 and at 77 does not take over (77 is not below 85 − 8); B at 76 becomes the target.
- **AC-17 [Unit]** Given A at e = 60 and B at 52, then A stays (the difference is exactly 8); at B = 51 the target switches to B. Alternating A and B within 8 px of each other for 100 frames gives 0 switches.
- **AC-18 [Unit]** Given the fisher moves along the reach border (A's e over seven frames: 79, 81, 79, 85, 82, 88, 86), then A is the target on every frame, with 0 transitions to Idle and a prompt record on every frame.
- **AC-19 [Unit]** Given target A, when A expires, is removed or becomes used, then on that same frame the target is the best remaining candidate, or none.

**D. Gating (rules 2 and 6; States)**
- **AC-20 [Unit]** Given a pool at e = 0 and `prompt_allowed` false, when frames run (one with `interact` pressed), then the state is Idle, no record is published and `enter_fishing` is never called; on the first frame with it true the state is Prompting.
- **AC-21 [Unit]** Given target A at e = 85 (retained), when `prompt_allowed` is false for one frame and then true, then there is no target after the resume (the memory was cleared and 85 is beyond the acquire distance); at e = 79 the target returns.
- **AC-22 [Unit]** Given the Pole, Reel or Line is missing (each tested alone), then there is no target, nothing is published, a press does not call `enter_fishing`, and one log entry is written however many frames it lasts; when the gear is restored the prompt returns and the log is armed again.
- **AC-23 [Unit]** Given the feet move so pool M first comes in reach on a frame with `interact` pressed, then `enter_fishing` is called once with M's record.

**E. The press (rule 7; Edge Cases)**
- **AC-24 [Unit]** Given a target, when `interact` is pressed, then SF receives exactly one `enter_fishing` whose argument equals the Spawner's `pool(id)` record for that pool field for field (`id`, `anchor_id`, `tile`, `region`, `type`, `size`, `expires_in`, `used`), and INPUT reports the press handled.
- **AC-25 [Unit]** Given no target, when `interact` is pressed, then `enter_fishing` is not called and INPUT reports the press not handled (left for another listener).
- **AC-26 [Unit]** Given SF accepts, then on that frame the target is cleared and the record is none, and a second press on that frame makes no second call (call count 1).
- **AC-27 [Unit]** Given SF refuses with each of `transition_running`, `modal_open`, `already_fishing` and `reprompt_blocked`, then the press is dropped, the target and the record are unchanged, the state stays Prompting, no player-facing message is emitted and INPUT reports the press handled (it is not passed on).
- **AC-28 [Unit]** Given SF refuses with `unknown_pool` or `wrong_state`, then the target is cleared, the failure is logged once and INPUT reports the press handled.
- **AC-29 [Unit]** Given the target expires, is removed or becomes used on the frame of the press, then `enter_fishing` is not called and the press is not handled.

**F. Prompt record (rule 8)**
- **AC-30 [Unit]** Given a target with a known type, size and a rating, then the record has exactly these fields: the pool id, the type id and name, the size id and name, the rating tier id, name and colour and `uncertain`, `expires_in`, and `expiring`; it has no "can enter" field.
- **AC-31 [Unit]** Given `expires_in` supplied as 30.0, 29.9 and 29.8 on three frames, then the record shows exactly those values, one per frame.
- **AC-32 [Unit]** Given `expires_in` of 10.01, 10.0 and 9.99, then `expiring` is false, true and true; with `FLICKER_TIME` injected as 5, a value of 7 gives false.
- **AC-33 [Unit]** Given no target (Idle), then no record is published; a record exists only in the state Prompting.

**G. Rating (rule 9; Difficulty Rating rule 8)**
- **AC-34 [Unit]** Given a target, then RATE is called with the adjusted table that TABLE returns for that pool's type and size and the worn hat, No lure and `P` from GEAR, and the record copies the tier id and `uncertain` from the result, and the tier's name and colour from DATA for that tier id (the RATE result carries the id only).
- **AC-35 [Unit]** Given a target held for 100 frames with moving feet and changing `expires_in`, then RATE is called once; it is called again after `P` changes (a gear change or a LEVEL change, each tested, and `compute` receives the new `level`), and once more when the target switches to another pool. When the target is then cleared (for example `prompt_allowed` false for one frame) and the same pool is acquired again with `P` and the hat unchanged, RATE is called once more (the cache is cleared with the target).
- **AC-36 [Unit]** Given `P` changes while there is no target, then there is no RATE call until a pool becomes the target, and then exactly one call using the new `P`.
- **AC-37 [Unit]** Given RATE fails (`not_ready`, an unknown species, an invalid power; each tested), then the prompt is shown with no rating and no "?", one log entry is written for that pool, and a press still calls `enter_fishing`.
- **AC-38 [Unit]** Given the pool type is unknown to Fish & Pool Data, then the record shows the raw type id in place of the name, the rating fails as in AC-37 and the press is still accepted.
- **AC-39 [Unit]** Given RATE returns Super hard with `uncertain` true for a pool in reach, then the pool is still the target and the press still calls `enter_fishing` (difficulty never blocks).

**H. Hand-off and re-prompt (rule 10; Scene Flow)**
- **AC-40 [Unit]** Given a full run (acquire, press, accepted, a simulated return with the pool used or unused, re-acquire), then SPAWN_SPY records 0 `mark_used` calls from this system.
- **AC-41 [Unit]** Given the pool is used after a `caught` or `escaped` return and the cooldown is over, then it is not a candidate even at e = 0; a second pool in reach becomes the target.
- **AC-42 [Integration]** Given the real Scene Flow, dt = 1/16, a 0.5 s cooldown, and a return with `cancelled` and the pool unused, then there is no prompt through the 7th tick after the return tick; from the 8th tick the prompt returns for the same pool without the fisher moving.
- **AC-43 [Integration, provisional]** Given the Fishing Duel exists, when the player confirms a lure, then the Duel calls `mark_used` with the pool id it received on entry; backing out of the lure picker does not call it.
- **AC-44 [Unit]** Given a modal is opened and closed with `prompt_allowed` false while it was open and no cooldown, then the prompt returns on the first running frame for a pool in reach and RATE is called exactly once on that frame (the target was cleared, so the pool is rated afresh), using the new `P` if the gear or the level changed meanwhile.

**I. Scope and lifecycle (rule 11; Edge Cases)**
- **AC-45 [Unit]** Given any sequence of frames, then the system never writes the feet position, a facing or an animation, never calls RATE with a lure, and keeps nothing in the save snapshot (the snapshot is identical with and without an active target).
- **AC-46 [Unit]** Given a target at e = 85 and then a new game, a load or a restart, then the target is cleared and worked out afresh on the first frame (at e = 85 there is no target; at e = 79 there is).

**J. Boundary cases (Edge Cases)**
- **AC-47 [Unit]** Given `pools()` returns `not_ready`, then there is no target and nothing is published, with one log entry however many frames it lasts; when it answers again, targeting resumes and the log is armed again.
- **AC-48 [Unit]** Given feet of NaN, +inf, −inf or a missing component, then there is no target and nothing is published for that frame, with one log entry; a finite point on the next frame restores normal behaviour.
- **AC-49 [Unit]** Given the feet are inside two overlapping pool circles (both e = 0), then the smaller centre distance wins, then the lower id.
- **AC-50 [Unit]** Given a wall tile between the feet and a pool at e = 60, then the pool is the target and no collision or line-of-sight query is made.
- **AC-51 [Unit]** Given a pool whose size is not small, medium or large, then it is never a candidate, a pool of a valid size at the same position is unaffected, and one log entry is written for the bad pool.

**K. Reachability contract (F3)**
- **AC-52 [Unit]** Given `ANCHOR_SHORE_MAX` 5 and an anchor at d2 = 25, then need is 4.7071 tiles and the contract holds (slack 0.29); an anchor at d2 = 0 gives need −0.2929 and one at d2 = 16 gives 3.71.
- **AC-53 [Unit]** Given `CAST_REACH` 5, then `ANCHOR_SHORE_MAX` 6 (d2 = 36, need 5.7071) and 7 (need 6.71) make the data load fail naming the anchor; with `CAST_REACH` 6 the value 6 passes and 7 fails; with `CAST_REACH` 7 the value 7 passes. The assertion never changes the runtime reach.
- **AC-54 [Integration]** Given the real Island data, then every anchor has need at most `CAST_REACH`; and for a small pool whose anchor is (3, 4) tiles from its shore tile, feet at the far corner of that tile (8, 8 px from its centre, away from the anchor) give an edge distance of about 75.2 px and the pool is in reach.

**L. Prompt presentation (the HUD owns the look)**
- **AC-55 [UI, manual, provisional on the HUD GDD]** Given the fisher stands within reach of a medium pool with `uncertain` true, then a retained screenshot in `production/qa/evidence/` shows the pool's kind and size, the rating name and colour, the "?" and the time left; a second screenshot at `expires_in` 9 s shows the expiring state.
- **AC-56 [UI, manual, provisional on the HUD GDD]** Given the fisher walks along the reach border (80 to 88 px) for 10 s on a phone, then the recorded log of the prompt-visible flag shows 0 changes from true to false and back during the walk, and the documented playtest note says so (advisory evidence for AC-18).

**M. The adjusted table (Core Rule 9; amendment A5)**
- **AC-57 [Unit]** Given TABLE scripted to return perch 1.8, pike 3.2 for (deep_pool, large, hat {0.10, 0}) and perch 2.1, pike 2.9 for the same pool with NOHAT, then RATE receives exactly those tables in each case, and TABLE is called with the pool's type, its size and the hat; the raw pool-type table is never passed to RATE.
- **AC-58 [Unit]** Given the worn hat's effects change while a modal is open (a modal closes with another hat worn), then on the first running frame, when the pool is acquired again, TABLE and RATE are called once with the new hat and the record's rating is the new one. Given the hat's effects change while the pool stays the target (injected directly), TABLE and RATE are called again on that frame. With an unchanged hat and `P` and the target held, neither is called again.
- **AC-59 [Unit]** Given TABLE fails (`not_ready`, `unknown_pool_type`, `unknown_pool_size`, `invalid_hat`; each tested), then RATE is not called, the prompt is shown with no rating and no "?", one log entry is written for that pool, and a press still calls `enter_fishing`.

## Open Questions

| # | Question | Owner | Resolve by |
|---|---|---|---|
| 1 | ~~**Amendment A1.** The Pool Spawner names this system as the caller of `mark_used`; it must name the Fishing Duel~~ **Applied 2026-11-03** (Spawner rule 5, Interactions and Dependencies rows, AC-50, open question 8). The Fishing Duel GDD must now call `mark_used` once per confirmed cast | Fishing Duel GDD | When it is designed |
| 2 | ~~**Amendment A2.** Island's rows say Pool Interaction reads `shoreTile` through the Spawner; add the `CAST_REACH` coupling~~ **Applied 2026-11-03** (Island Interactions, Dependencies and Cross-References rows, and both `ANCHOR_SHORE_MAX` rows). The data-load assertion itself is still open (question 3) | Island GDD | Done |
| 3 | **The data-load assertion for F3** (reachability) needs a home: the Island data loader or a test over the real map; and a place for the `CAST_REACH` value (a data file read by this system) | Architecture (ADR) and Island | Architecture phase |
| 4 | ~~**Which weights the prompt rates with.**~~ **Resolved 2026-11-03 (amendment A5):** the prompt rates with the Catch Roller's adjusted table, `table_for(pool type, pool size, hat)`, the same table the lure picker and the roll use. The hat effects are provisional until Hats is designed | Catch Roller GDD | Done |
| 5 | **How an unhandled `interact` press reaches the next listener** (the future shop door): a signal, a dispatcher, or a priority order. Input's own open question on shop-door ownership is the same one | ADR, Input GDD | Before the Shop |
| 6 | **Playtest the reach (5 tiles) and the margin (0.5 tile) on a phone.** With 8 pools on the map, a second pool is probably in reach about a fifth of the time or more; if the target marker does not settle it, the alternative is a 4-tile reach with `ANCHOR_SHORE_MAX` 4 (an Island amendment, whose own note warns about large anchors at 4) | game-designer, playtest | Prototype |
| 7 | **A pool behind a wall or a building** is in reach by distance alone. Probably fine for a cast, but check the island layout and playtest | level-designer | Island content |
| 8 | **Frame order**: this system must run after the fisher moves and the Spawner ticks, and before the next frame's requests are processed | ADR | Architecture phase |
| 9 | **The HUD decides** where the prompt sits, whether the action button dims when there is no target, and how the time is formatted | HUD & Interaction Prompt GDD | When it is designed |
| 10 | **The target marker's owner**: the island view (from the target id this system publishes) or the HUD layer | HUD GDD, Island view | When the HUD is designed |
| 11 | **An unknown pool type or size** is handled defensively here (raw id text, no rating, or never a candidate); what the Duel does with such a pool is undefined | Fishing Duel GDD | When it is designed |
