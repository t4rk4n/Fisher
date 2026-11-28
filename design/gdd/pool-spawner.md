# Pool Spawner

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Pool Spawner keeps the island's fishing pools alive: always eight slots, each pool chosen by weighted chance from its type, region, the time of day and the worn hat, sized to fit its water, living two to four minutes with a ten-second flicker warning, and disappearing once fished. A new pool never appears in the camera's view, a new game guarantees one within a short walk, and a slot refills a few seconds after it empties. Its timers run only on the world's clock, its random choices are seeded for testing, and it exposes a read-only list of live pools for the entry prompt and a future map. It does not save: pools are rolled afresh at every start.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Island World & Collision, World Clock, Fish & Pool Data`

## Overview

Pool Spawner keeps the island's fishing pools alive. There are always eight pool slots: whenever a pool vanishes, its slot waits a few seconds and a new pool appears somewhere else, so the player always has something to find but must look for it. Each new pool is chosen by weighted chance from the pool types of Fish & Pool Data, biased by the region it would appear in, the time of day and the hat the player wears, and takes a size that fits the water it sits on. A pool lives two to four minutes and flickers for its last ten seconds, and a pool that has been fished disappears as soon as the player is back on the island; it never appears in the camera's view, so nothing pops into sight. On a new game one pool is guaranteed within a short walk of the start. The pools are not saved: they are rolled afresh whenever a game starts or loads. The spawner keeps all its timers on the world's own clock, so nothing changes during a duel or a menu, and it exposes a read-only list of the live pools for the entry prompt and a future map. It decides nothing about fishing: the island owns the anchors, Fish & Pool Data owns the weights, and Pool Interaction & Entry decides who can fish where.

## Detailed Design

### Core Rules

Constants and formulas are defined in Formulas.

**1. Slots.** The spawner has exactly `POOL_COUNT` (8) **slots**. Each slot is either **occupied** by one pool or **waiting** to spawn one. A slot is never lost: when its pool leaves, it waits and then spawns again, so the number of pools alive is 8 except for the short waits.

**2. A pool.** A live pool has: a unique `id` (a whole number that grows by one for each pool of this run and is never reused within a run); its **pool type** id; its **size** (`small`, `medium` or `large`) after fitting; its **anchor** id (from the island); a **lifetime** and an **age** (so a remaining time); and a state: **Live**, **Expiring** (the last `FLICKER_TIME` seconds of its life), **Used** (it has been fished) or **Fading** (it is leaving). The spawner exposes a read-only list of the live pools with, for each, its id, anchor id, tile, region, pool type, size, remaining time (`expires_in`) and whether it is used; this is what the entry prompt and a future map read.

**3. Time.** Every timer (a pool's age, a fade, a slot's wait, a retry) advances only by the published `world_dt`, so while a menu, a transition or a duel is open nothing ages, nothing spawns and no pool disappears: a pool can never vanish in the middle of a fight. A frame whose `world_dt` is 0, negative or not a finite number changes nothing.

**4. Lifetime and expiry.** When a pool spawns it gets a lifetime chosen uniformly between `LIFETIME_MIN` and `LIFETIME_MAX` (120 to 240 s). Its last `FLICKER_TIME` (10 s) are its Expiring state, which the screens show as flickering. At the end of its lifetime it starts to fade (`FADE_TIME`, 1 s) and is then removed; its slot starts a wait.

**5. Fished means gone.** When the player confirms a lure and casts, the Fishing Duel calls `mark_used(pool_id)` with the pool id it received on entry (Scene Flow rule 5; Pool Interaction & Entry only hands the pool over and never calls it). A used pool stays where it is during the duel (the world is frozen), cannot be entered or marked again, and starts to fade on the first running frame after the world resumes; its slot waits when the fade ends. Whether the fish was caught or escaped makes no difference. Backing out of the lure picker does not mark the pool.

**6. The wait.** A slot that has become empty waits a time chosen uniformly between `RESPAWN_MIN` and `RESPAWN_MAX` (3 to 8 s) and then tries to spawn.

**7. Choosing a new pool.** When a slot's wait ends the spawner builds the list of **candidates**: pairs of a pool type and a free anchor. An anchor is **free** when no live or fading pool's footprint (its fitted size, at its own anchor) overlaps the footprint of a `small` pool placed there (the island's `conflict` test), and when it is not in the **keep-out view**: the camera's `view_rect` grown by `VIEW_MARGIN` on every side, tested with the footprint box of the anchor's largest possible size (so the test is conservative). There is no separate test against the fisher: a pool's footprint is deep water without pier planks (Island), where the fisher can never stand, and the keep-out view already contains the fisher. A pair is a candidate only when the type's `water_type` equals the anchor's `waterType`. Each candidate has the weight `base_weight × region_weight × time_weight × hat_boost`, where the region and time weights are Fish & Pool Data's resolving lookups for the anchor's region and the current World Clock phase, and `hat_boost` is the multiplier the caller supplies for the worn hat (1.0 when there is none or no hat system yet). One candidate is picked by weighted random. If there is no candidate, or every weight is 0, the slot tries again after `RETRY_DELAY` (1 s), and keeps count of its failed attempts (the wait that ends a removal is not an attempt, and a slot left waiting by `start` has a count of 0): after `STALL_RELAX_ATTEMPTS` (30) failed attempts the next attempt (the 31st) uses a keep-out margin of 0 (the view itself still excludes), after twice that (the 61st) the view is ignored, and the overlap test is never relaxed; one message is logged the first time a slot relaxes in a stall (the second step does not log again). A successful spawn resets the count. A failed attempt consumes no random numbers.

**8. Choosing the size.** The size is chosen by weighted random among the sizes up to the anchor's `maxPoolSize`, using the type's size weights (a size above the anchor's maximum is not offered; if every offered size has weight 0, the smallest is used). If the pool at that size would overlap a live or fading pool, the size is **shrunk** to the largest smaller size that fits (the island's `conflict` and shrink rule); if even `small` does not fit, that anchor was not free and is not a candidate.

**9. The start of a game.** `start(seed, fisher_feet, view_rect, new_game, phase, hat_boost)` is called when a game starts (a new game, a restart or a load) with the seed, the fisher's position, the camera's view, whether it is a new game, the World Clock's current phase and the hat-boost lookup; the camera must already be placed (a `not_placed` camera makes `start` fail with `not_placed`, never ignoring the view, and a failed `start` leaves the previous state, stopped or running, exactly as it was). The pool ids start at 1 and a `start` resets the counter. It fills all eight slots at once, with no waits, before the first frame (so nothing can pop into view). Every pool follows rules 7 and 8, with one exception: on a **new game**, one pool, the **guaranteed pool**, goes in slot 0 first, on an anchor drawn uniformly from the passing anchors that have at least one positive-weight pair (index = floor(draw × count)), where **passing** means a **walking distance** from the island's player spawn tile to the anchor's shore tile is at most `START_POOL_MAX_STEPS` (15) steps (the island's shortest 4-neighbour path, the one its validation 10m already computes, which it must expose per anchor; Open Questions), ignoring the keep-out view, so a new player finds a pool within a short walk. Its type and size are chosen as in rules 7 and 8, using only types with a positive weight at that anchor; if no passing anchor has a positive-weight pair, the guarantee is dropped and a message is logged. The island guarantees a passing anchor exists (its nearest anchor is within 15 steps). The guarantee holds only at the start: that pool lives and expires like any other. On a load or a restart there is no guaranteed pool and every pool is out of view. At a start the pools are **staggered**: each initial pool, except the guaranteed one, gets an initial age chosen uniformly so that at least `START_MIN_REMAINING` (60 s) of its life remains, so the eight do not all expire together; the guaranteed pool starts with age 0. A slot for which no pool can be found at a start waits like a slot after a removal.

**10. Randomness.** Each slot has its own seeded random stream, derived from the seed and the slot's number, so what one slot draws never depends on the timing of another slot. The same seed and the same inputs give the same lifetimes, waits and (with one slot) the same pools even when frame times differ; with several slots, spawns that fall in the same frame are handled in slot order rather than time order, so which anchor a slot picks can differ between frame sizes (this is what the tests rely on). The random values are used linearly (a lifetime is `LIFETIME_MIN + draw × (LIFETIME_MAX − LIFETIME_MIN)`, a wait likewise, an initial age `draw × (lifetime − START_MIN_REMAINING)`), and the sizes are ordered small, medium, large. The caller chooses the seed (time-based in play). A spawn draws, in this order: the pair pick, the size roll (always drawn, even when only one size is offered) and the lifetime (always drawn); a removal draws the wait once, when the fade ends; at a start, the guaranteed pool also draws its anchor first and every staggered pool draws its initial age last. A pair is picked by taking the first candidate, in the island's anchor order then Fish & Pool Data's pool-type order, whose running weight total exceeds the draw times the total weight (so a candidate of weight 0 is never picked).

**11. The pools are not saved.** The spawner has no `get_state`: a saved game stores no pool, and `start` rolls all eight afresh. The world clock is saved by its own system.

**12. What it exposes.** `pools()` (the read-only list of rule 2, in id order, with exactly the fields id, anchor id, tile, region, type, size, `expires_in` and `used`; it lists Live, Expiring and Used pools and **not** Fading ones, which are leaving and cannot be entered; a Used pool keeps its frozen remaining time and has its used flag set), `pool(id)` (`unknown_pool` for a removed, fading or never-issued id), `mark_used(id)`, and the world calls of rule 13. The `dt` of the first running frame after the world resumes counts toward a fished pool's fade. `mark_used` returns `unknown_pool` for an id that is not a live pool, `already_used` for a used pool and `not_live` for a fading one; callers cannot change a pool except through `mark_used`.

**13. Each running frame.** The caller calls `tick(world_dt, phase, view_rect, fisher_feet, hat_boost)` once per frame, after the camera and the fisher have updated, with the World Clock's current phase and `hat_boost` a lookup from pool-type id to a multiplier (1 for a type the worn hat does not affect; the Hats system will supply it). Order inside: age the pools and start fades, remove finished fades and begin waits, run the waits and spawn where a wait has ended (one spawn per slot per frame); a slot whose wait ended in the middle of a frame carries the leftover time into its next stage. Aging and removal never stop for a bad input: an unplaced camera, a `view_rect` or fisher position that is not finite, a `phase` that is not one of `PHASE_IDS`, or a boost that is not a finite number of 0 or more only **defers spawning** (the slot keeps waiting) and reports `invalid_argument` once for a run of such frames.

**14. What it does not do.** It does not decide who is near a pool or whether the player can enter (Pool Interaction & Entry), does not roll the fish (Catch Roller), does not rate a pool (Difficulty Rating), does not draw anything, and does not save.

### States and Transitions

**The spawner:**

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Stopped | No game; every call returns `not_ready` | Program start | `start` |
| Running | The eight slots are active | `start` | A new `start` (restart or load) replaces everything |

**A slot:**

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Occupied (Live) | A pool is alive | A pool spawns | The pool enters Expiring or Used |
| Occupied (Expiring) | The last `FLICKER_TIME` seconds | Remaining time ≤ `FLICKER_TIME` | The lifetime ends (to Fading), or `mark_used` (to Used) |
| Occupied (Used) | The pool was fished | `mark_used` | The world runs again (to Fading) |
| Fading | The pool is leaving | End of lifetime, or Used and the world runs | `FADE_TIME` elapses (to Waiting) |
| Waiting | The slot waits to spawn | The fade ends, or `start` finds no pool for it | The wait ends and a pool spawns (to Occupied); if no candidate, it retries every `RETRY_DELAY` |

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Island, World Clock, Fish & Pool Data, Camera and Player, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Island World & Collision | Reads | The anchor list (id, tile, region, waterType, maxPoolSize, shoreTile), the `footprint` and `conflict` functions, the player spawn tile | Island defines the data |
| World Clock | Is given | The current phase (one of `PHASE_IDS`) each frame | World Clock defines the phases |
| Fish & Pool Data | Reads | Pool types: base weight, the resolving region, time and size weight lookups, water type | Fish & Pool Data defines the tables |
| Camera & Portrait Viewport | Is given | `view_rect` each frame, for the keep-out view | Camera defines the rectangle |
| Player Character & Movement | Is given | The fisher's feet point each frame | Player defines the position |
| Scene Flow & Transitions | Is given | `world_dt` each frame (0 while frozen) | Scene Flow defines it |
| Hats | Is given (provisional) | A `hat_boost(type)` multiplier for the worn hat | Hats will define the boosts |
| Pool Interaction & Entry | Is read by | `pools()` and `pool(id)` | The spawner owns the pools, Pool Interaction owns the prompt |
| Fishing Duel | Is called by | `mark_used(id)` when the lure is confirmed, with the pool id received on entry | The spawner owns the pools, the Duel owns the cast |
| HUD & Interaction Prompt | Indirect | The remaining time and the used flag, through Pool Interaction | HUD owns the display |
| Catch Roller | Indirect | The pool's type and size, through Pool Interaction | The roller owns the odds |
| Save & Load | None | Pools are not saved | |

> **→ becomes an ADR**: how the spawner is driven each frame (an autoload, a scene node or a plain object called by the island scene), how its random generator is seeded and shared, and how the island's `conflict` function is called efficiently are architecture decisions (`/architecture-decision`).

## Formulas

Constants are data, not code, and are checked when they load. All numbers are placeholders to be tuned in play, and the pool mix below should be confirmed by a simulation over the real anchor list.

**Constants owned here**

| Constant | Default | Safe range | What breaks outside the range |
|---|---:|---|---|
| `POOL_COUNT` | 8 | 4–10 | High: more no-candidate stalls; low: little to find |
| `LIFETIME_MIN`, `LIFETIME_MAX` | 120 s, 240 s | 60–180, 120–360 | Low: pools expire before the player arrives (a coast crossing is about 15 s); high: slow turnover after a phase change |
| `FLICKER_TIME` | 10 s | 5–20 | Low: the warning is unreadable; high: most of a pool's life flickers |
| `FADE_TIME` | 1 s | 0.25–2 | |
| `RESPAWN_MIN`, `RESPAWN_MAX` | 3 s, 8 s | 1–10, 3–30 | A mean wait above 10% of the mean lifetime drops the occupancy below 90% (soft warning) |
| `RETRY_DELAY` | 1 s | 0.25–5 | |
| `VIEW_MARGIN` | 80 px (5 tiles) | 48–112 | Low: pop-in; high: the keep-out swallows the coast |
| `START_POOL_MAX_STEPS` | 15 | 15–25 | Below `FIRST_ANCHOR_WALK_MAX` the guarantee is not provable |
| `START_MIN_REMAINING` | 60 s | 30–`LIFETIME_MIN` | Low: pools expire at once after a start |
| `STALL_RELAX_ATTEMPTS` | 30 | 10–120 | Low: relaxes too early (visible pop-in); high: a long stall |

**Load rules (hard failures, each naming the key):** every constant is a finite number; `POOL_COUNT` is a whole number of at least 1 with `4 × POOL_COUNT ≤ ANCHOR_MIN` and at most the loaded map's anchor count; `LIFETIME_MIN > FLICKER_TIME + FADE_TIME` and `LIFETIME_MIN ≤ LIFETIME_MAX`; `RESPAWN_MIN ≤ RESPAWN_MAX` and all positive; `FADE_TIME` and `RETRY_DELAY` above 0; `VIEW_MARGIN ≥ 0`; `START_POOL_MAX_STEPS` a whole number of at least `FIRST_ANCHOR_WALK_MAX`; `START_MIN_REMAINING ≤ LIFETIME_MIN`; `STALL_RELAX_ATTEMPTS` a whole number of at least 1. A failed load returns `invalid_constants` naming the key and leaves the spawner Stopped. **Soft warning** (`view_margin_low`): `VIEW_MARGIN < WALK_SPEED × 1 s + ART_PAD + 6 px` (60 + 8 + 6 = 74 px: a second of walking, 8 px of ripple art (`ART_PAD`, an art-director number) and the camera's lag). Values inside the rules but outside the safe range are accepted with a `constant_range` warning.

### F1. Occupancy and spawn rate

`C = L̄ + F + W̄` · `ρ = L̄ / C` · `n̄ = N × ρ` · `S = 60 × N / C` per minute (with `L̄` the mean lifetime, `F` the fade, `W̄` the mean wait). With fishing at a cast rate `c` per world-second, each live pool is removed at the rate `h = c / n`, the expected time a pool is alive is `E[T] = 1/h − e^(−a·h) × (1 − e^(−d·h)) / (d·h²)` (lifetime uniform on `[a, b]`, `d = b − a`), and `n = N / (1 + (W̄ + F) / E[T])`, `S = n / E[T]` (solved by iteration).

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `N` | int | 4–10 | `POOL_COUNT` | Slots |
| `L̄` | float s | 90–270 | (`LIFETIME_MIN` + `LIFETIME_MAX`) / 2 | Mean lifetime |
| `F` | float s | 0.25–2 | `FADE_TIME` | The fade |
| `W̄` | float s | 1–20 | (`RESPAWN_MIN` + `RESPAWN_MAX`) / 2 | Mean wait |
| `c` | float per s | 0 or more | assumption | Cast rate in **world time** (the duel freezes the clock) |
| `ρ`, `n̄`, `S` | float | ρ in (0.9, 1) at the defaults | calculated | Occupancy, mean pools alive, spawns per minute |

**Output Range:** `ρ` is about 0.965 at the defaults. **Example:** `C` = 180 + 1 + 5.5 = 186.5 s, `ρ` = 0.965, `n̄` = 7.72, `S` = 2.57 per minute. With one cast every 46 s: `h` = 0.00284, `E[T]` = 139.8 s, `n̄` = 7.64 and `S` = 3.28 per minute (1.30 fished, 1.98 expiring; about 40% of pools get fished); if 20 s of the 46 s are duel, the world-time interval is about 26 s and `n̄` = 7.58, `S` = 3.9. Without fishing a pool survives to `t` with probability 1 for `t ≤ 120`, `(240 − t) / 120` for `120 < t ≤ 240`, 0 after. A phase change re-rolls nothing: the share of pools still from the old phase is about 0.67 at 60 s, 0.33 at 120 s, 0.08 at 180 s and 0 at 240 s, so the shorter dawn and dusk (240 s each) always show a blend; day and night (480 s) reach their full mix.

### F2. Candidate weight and pick

`w(t, a) = [t.water_type = a.waterType] × [a is free] × base(t) × region_weight(t, a.region) × time_weight(t, phase) × hat_boost(t)` and `P(t, a) = w(t, a) / Σ w` over every candidate pair; the draw is `u × Σ w` and the first candidate in order whose running total exceeds it is picked.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `base`, region and time weights | float | 0 or more | Fish & Pool Data (resolving lookups) | A type's weights (the region default or 1 when not listed) |
| `hat_boost` | float | 0 or more, finite | caller | The worn hat's multiplier (1 by default) |
| `u` | float | 0 up to but not including 1 | the slot's random stream | One draw |
| `w`, `Σ w` | float | 0 or more | calculated | A pair's weight and the total (0 means no candidate) |

**Output Range:** the starter maximum weight is 20. **Examples:** night in a north-west sea anchor: silver 3 × 1 × 0.5 = 1.5, deep 2 × 0.5 × 1 = 1.0, moonlit 1 × 4 × 5 = 20, reed filtered out (pond water): total 22.5, so 6.7%, 4.4%, 88.9%. Night in the pond: reed 5 × 1 × 0.5 = 2.5, the only type, 100%. Day in the south: silver 6, deep 1.0, moonlit 0.01: 85.6%, 14.3%, 0.14%. **Island-wide mix of a fresh pick** (assuming about 4.5 north-west, 13.5 north and north-east and east, 22.5 elsewhere and 3.5 pond anchors, 44 in all): day silver 72.6%, deep 24.2%, moonlit 0.6%, reed 2.6%; night 23.5%, 31.3%, 41.8%, 3.4%; dawn and dusk 48.9%, 32.6%, 4.3%, 14.1%. (The Fish & Pool Data Game Feel text is reworded to these.)

### F3. Size roll and shrink

`P(s) = size_weight(s) / Σ over the offered sizes` where the offered sizes are those up to the anchor's `maxPoolSize` (if the total is 0, `small`); then, from the rolled size downward, the first size `s'` for which no live or fading pool conflicts with a pool of size `s'` at this anchor (the island's `conflict`, footprint intersection, using the live pools' fitted sizes) is used.

**Variables:** `size_weight` (float, 0 or more, Fish & Pool Data); `maxPoolSize` (small to large, the anchor); the footprint test (bool, Island F5). **Output Range:** one of small, medium or large, never above `maxPoolSize`; the free test uses `small`, so the loop always ends. **Example:** moonlit_pool (sizes 2 / 4 / 4) at a max-medium anchor: small 2/6 = 1/3, medium 4/6 = 2/3; at a max-large anchor 0.2 / 0.4 / 0.4. At the island's minimum spacing (3 tiles) medium-medium and small-small never overlap; large-large overlaps below distance 5, large-medium at offsets (3,0), (3,1) and (3,2), large-small at (3,0) and (3,1); a shrink therefore needs a large roll and a live neighbour within 4 tiles, an estimated 2 to 4% of spawns (about one every 6 to 20 minutes; to be confirmed by a simulation).

### F4. Keep-out test

`keepout(a) = rect_intersects_view(box(a), VIEW_MARGIN)` where `box(a)` is the square centred on the anchor's tile centre with half-width `(floor(R[maxPoolSize]) + 0.5) × 16` px (24 px for small and medium, 40 px for large). **Variables:** the view rectangle (Camera F6, 180 × 320), the margin (48–112 px). **Output Range:** a boolean, conservative because it uses the largest possible size. **Example:** with the `view_rect` at position (430, 392) (its top-left, 180 × 320) and a large anchor at tile (41, 33) (centre (664, 536), box (624, 496, 80, 80)), margin 80: 624 < 690, so it is in the keep-out (and at margin 0 it is out: 624 < 610 is false). With margin 80 the keep-out zone is 340 × 480 px, about 15.5% of the map (5.5% with margin 0); a new pool stays unseen for about (80 − 8 − 6) / 60 = 1.1 s of walking.

### F5. The start

`pass(a) = walk_steps(spawn, a.shoreTile) ≤ START_POOL_MAX_STEPS` (the island's shortest 4-neighbour path length). On a new game the guaranteed pool takes slot 0, then slots 1 to 7 fill in order.

**Variables:** `walk_steps` (whole number of steps, from the island); `START_POOL_MAX_STEPS` (15 to 25). **Output Range:** at least one anchor passes, because the island's validation 10m requires the nearest anchor to be within `FIRST_ANCHOR_WALK_MAX` (15) steps and `START_POOL_MAX_STEPS ≥ 15`. **Example:** an anchor 12 steps from the spawn passes (a walk of at least 3.2 s at 60 px/s); 20 steps fails. The nearest anchor is at most 15 steps, 4.0 s of walking at 60 px/s; the chosen one can be farther in time only up to 15 steps. The guaranteed pool is inside the initial view for roughly 30 to 50% of the passing anchors (the view reaches 5.6 tiles east and west, 8 north and 12 south of the fisher); that is accepted, because `start` fills the pools before the first frame, so nothing pops in, and a pool in view is a good welcome.

### F6. Timers

`remaining = lifetime − age`; **Expiring** when `remaining ≤ FLICKER_TIME` (the boundary is included); **Fading** when `age ≥ lifetime` (or after a fished pool's world resumes); **removed** when `fade_elapsed ≥ FADE_TIME`; a slot **spawns** when `wait_left ≤ 0`, and any overshoot becomes the next stage's elapsed time.

**Variables:** `age`, `fade_elapsed`, `wait_left` (float seconds, `age` 0 or more); `lifetime` (120 to 240, one draw); `world_dt` (finite above 0). **Output Range:** the state is Live, Expiring, Used or Fading. **Example:** lifetime 150 s: Expiring at age 140.0, Fading at 150.0, removed at 151.0; a wait of 5 s drawn then, so it spawns at 156.0. At a start, a staggered pool's initial age is uniform in `[0, lifetime − START_MIN_REMAINING]`.

## Edge Cases

**Starting**
- **If a call is made before `start`**: it returns `not_ready` and changes nothing.
- **If the camera is not placed at `start`**: `start` fails with `not_placed`; the view is never ignored.
- **If `start` is called again** (a restart or a load): everything is replaced and re-rolled from the new seed; no pool survives.
- **If no passing anchor has a positive-weight pair on a new game**: the guarantee is dropped and a message is logged; the pools are rolled normally.
- **If a slot cannot be filled at a start**: it waits (a wait is drawn) and retries like any slot.

**Spawning**
- **If no candidate exists** (every free anchor in the view or in overlap, or every weight 0): the slot retries every `RETRY_DELAY`; from 30 failed attempts the margin is dropped, from 60 the view is ignored, and the overlap test is never relaxed; a failed attempt draws no random numbers.
- **If a pool type's water type matches no anchor**: it is never a candidate (a sea type never meets the pond).
- **If the rolled size does not fit beside a live pool**: it is shrunk to the largest size that fits; if even `small` does not fit, the anchor is not a candidate.
- **If the weights of a pool type are all 0 for the phase and region**: it is never picked there.
- **If the phase changes**: nothing is re-rolled; pools of the old phase live out their lifetime, so dawn and dusk always show a blend.
- **If two slots spawn in the same frame**: each uses its own random stream, and the second sees the first (spawns are handled one at a time in slot order).

**Fishing and expiry**
- **If a pool is fished** (`mark_used`): it stays during the duel, cannot be entered or marked again, and fades on the first running frame afterwards; the slot waits when the fade ends, caught fish or not.
- **If a pool expires while the player is next to it**: it flickers for its last 10 seconds first, then fades; nothing expires during a duel or a menu.
- **If `mark_used` names an unknown id, a used pool or a fading pool**: `unknown_pool`, `already_used` or `not_live`; nothing changes.
- **If the player backs out of the lure picker**: `mark_used` is never called and the pool stays.

**Inputs**
- **If `world_dt` is 0, negative or not finite**: nothing changes.
- **If the camera is unplaced, the view or the fisher position is not finite, the phase is not one of `PHASE_IDS`, or a hat boost is not a finite number of 0 or more**: aging and removal continue and only spawning is deferred; `invalid_argument` is reported once for the run of frames.
- **If the constants are wrong**: the load fails with a named key and the spawner stays Stopped.
- **If the world is frozen for a long time**: nothing happens; when it resumes every timer continues from where it was.

**Saving**
- **If the game is saved and loaded**: no pool is saved; `start` rolls all eight afresh, out of view (no guaranteed pool).

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Island World & Collision | Hard | The anchor list, `footprint` and `conflict`, the player spawn tile, and (new) the walking distance from the spawn to each anchor's shore tile | Designed (the walking distance is an amendment: its validation 10m already computes it) |
| World Clock | Hard | The current phase (`PHASE_IDS`) | Designed |
| Fish & Pool Data | Hard | Pool types and the resolving weight lookups | Designed |
| Camera & Portrait Viewport | Indirect | `view_rect`, passed in each frame | Designed |
| Player Character & Movement | Indirect | The fisher's feet point, passed in each frame | Designed |
| Scene Flow & Transitions | Indirect | `world_dt`, passed in each frame | Designed |
| Hats | Indirect (provisional) | A hat-boost lookup, passed in; 1 by default, so there is no dependency on the table | Not designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Pool Interaction & Entry | Hard | `pools()`, `pool(id)` | Designed |
| Fishing Duel | Hard | `mark_used(id)` | Not designed |
| HUD & Interaction Prompt | Indirect | The remaining time and used flag, through Pool Interaction | Not designed |
| Catch Roller | Indirect | The pool's type and size, through Pool Interaction | Not designed |
| A future pool map | Hard (future) | The read-only list | Not designed |
| Save & Load | None | Pools are not saved | |

**Systems index.** `design/gdd/systems-index.md` lists this system's dependencies as Island World & Collision, World Clock, Fish & Pool Data and Hats. **Hats should be dropped**: its boost arrives as an argument, and Hats is a Vertical Slice system that this MVP system should not wait for. Pool Interaction & Entry already lists this system as a dependency. Because the downstream GDDs do not exist yet, every interface here is **provisional**.

## Visual/Audio Requirements

This system draws and plays nothing. It supplies what the island view draws for each pool:

- **A pool marker** at its anchor: ripples in the pool type's colour (silver, green, blue, violet), sized by the pool's size (a disc of radius 1.0, 1.5 or 2.5 tiles), readable at the 180 × 320 view and in the day and night tint.
- **Flicker** for the last 10 seconds of a pool's life (the Expiring state), with a clearly visible on-and-off pulse that does not rely on colour alone.
- **Fade** in and out over `FADE_TIME` (1 second): a new pool fades in (it is out of view, so the player seldom sees it) and a removed pool fades out; a fished pool fades out when the player is back.
- **Audio.** None is specified here; a soft ripple or splash cue for spawning and fading belongs to a later audio pass.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production.

## Game Feel

- **There is always something to find, but you must look.** With eight pools on a 64 × 64 map the player nearly always has a pool within a short walk, yet none is placed in view, so finding one is a small discovery.
- **No pop-in.** A new pool appears at least about a second's walk beyond the screen edge, and at a game's start everything is placed before the first frame.
- **A fair first minute.** On a new game one pool is within about 15 steps of the start, so a new player finds a pool in seconds.
- **A pool is a short window, not a trap.** It lives 2 to 4 minutes and flickers for the last 10 seconds, so the player is warned; it never vanishes during a fight or a menu.
- **A fished pool is gone, and a new one follows soon.** About 40% of pools get fished at one cast every 46 seconds, and a replacement appears within 3 to 8 seconds of a slot emptying.
- **The island changes with the time of day.** Night brings more moonlit pools in the north-west, dawn and dusk the pond's reed pools, and the mix drifts over a few minutes rather than switching.

## UI Requirements

None of its own: this system has no screen. It supplies, through its read-only list, each pool's remaining time, used flag, type and size to the entry prompt (with Pool Interaction & Entry and the HUD) and to a future pool map. The prompt shows the flicker state as text or a symbol as well as a visual pulse. No UX flag is raised here.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/island-world-collision.md` | Rule 7 (anchors and their fields), F3 and F5 (the footprint, the conflict test, the shrink rule), rule 10k (`ANCHOR_MIN` at least four times the pool count), rule 10m (`FIRST_ANCHOR_WALK_MAX`) and the player spawn; the new per-anchor walking distance | Reads |
| `design/gdd/world-clock.md` | `PHASE_IDS` and the phase boundaries; `world_dt` | Is given |
| `design/gdd/fish-and-pool-data.md` | Core rule 5 (the pool types, the resolving lookups, water types, sizes) and the Game Feel pool mix (reworded to this system's numbers) | Reads |
| `design/gdd/camera-portrait-viewport.md` | F6 (`view_rect` and `rect_intersects_view` with a margin) | Is given |
| `design/gdd/player-character-movement.md` | The fisher's feet point; the walking speed behind the 74 px margin check | Is given |
| `design/gdd/scene-flow-transitions.md` | `world_dt` and the frozen states during menus, transitions and duels | Is given |
| `design/gdd/systems-index.md` | Row 7 and the dependents of this system | Source |
| `PLAN.md` | §5.1 to §5.4 (pool types, the spawner, pool size, the cycle) | Source |

Registry entries owned by this system (added in the registry step): `pool_count`, `view_margin`, `lifetime_min` and `lifetime_max`, which the HUD, Pool Interaction and the island's anchor count depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = headless gdUnit4 test of the seeded state holder with injected fakes, no scene (blocking); **[Integration]** = loads the real Fish & Pool Data file or the real Island data, or a documented playtest (blocking); **[Config/Data]** = static or smoke check (advisory). Criteria marked *provisional* depend on a GDD that does not exist yet and are reported as skipped, never passed vacuously.

**Fixtures.** **STARTER** is the Fish & Pool Data pool-type table in the order silver_shoal, reed_pool, deep_pool, moonlit_pool, with the water, base, region, time and size weights of that GDD. **CONSTS** are the defaults of the Formulas table; `PHASE_IDS` is [dawn, day, dusk, night]. **ISLE48** is a fake island: an 8 × 6 grid with id = 8r + c and tile (10 + 3c, 10 + 3r); ids 0 to 43 are sea (max large, region S unless a criterion says otherwise) and ids 44 to 47 are pond (max medium); shoreTile equals tile, the spawn tile is (7, 10), `walk_steps` is 3(c + r) + 3 (fifteen anchors have c + r ≤ 4 and pass at 15 steps), `ANCHOR_MIN` is 40 and `FIRST_ANCHOR_WALK_MAX` is 15. The fake footprint and conflict are discs of radius 1.0 / 1.5 / 2.5 tiles for small / medium / large; two pools conflict when the centre distance is strictly less than the sum of the radii; a tile centre is 16k + 8 px. **FAR** is the view Rect2(−2000, −2000, 180, 320); **V0** is Rect2(430, 392, 180, 320); **ALL** is Rect2(0, 0, 2000, 2000); **ONE** is the empty boost map (every boost 1). **BASE** is the starting point of negative tests: STARTER, CONSTS, ISLE48, `start(seed 1, fisher (0, 0), FAR, new_game false, day)`, ONE, dt 0.5; negative tests change only what they name. Small fake islands (PAIR-ISLE with anchors P and Q, ISLE-4, OVERLAP5, ISLE-P, MIX88) are defined where used.

**Test vocabulary** (the ADR may rename it): `load(constants, island)` returns `ok`, `key`, `warnings` (each with `key` and `code`); `start(seed, fisher_feet, view_rect, new_game, phase, hat_boost)`, `tick(world_dt, phase, view_rect, fisher_feet, hat_boost)`, `pools()`, `pool(id)` and `mark_used(id)` return `ok` and `code`. Test-only seams: `slot_of(id)`, `slot_state(slot)`, `fail_count(slot)`, `wait_left(slot)` and `debug(id)` (lifetime, age); `reports()` for `invalid_argument` and a log capture; `weights_at(anchor, phase, boost)` returns (type, weight) in canonical order; `size_odds(type, max)` returns the three size probabilities; `SCRIPT(slot, [u…])` replaces a slot's stream with a recording stream and `draws(slot)` returns labelled draws (anchor, pair, size, lifetime, age, wait); `first_draw(slot)` returns the first value of a slot's derived stream. Value maps (linear, Core rule 10): lifetime = 120 + 120u, wait = 3 + 5u, initial age = u × (lifetime − 60); the pair and size picks take the first item whose running total strictly exceeds u × total. **Tolerances:** codes, states and booleans exactly; times within 1e-9 (across frame sizes within 1e-6); weights within 1e-9; shares quoted in percent within 0.001 pp for pure sums and within the stated pp for statistical tests; long-run means within the stated bands (about 4 standard errors); a draw `u` is never placed within 1e-6 of a boundary unless the product is dyadic and exact. Statistical tests are tagged slow and use fixed seeds.

**A. Constants and load rules (rule 1; Formulas)**
- **AC-01 [Unit]** CONSTS with ISLE48 loads with `ok` true, no failure and no warning. Counts against `ANCHOR_MIN` 40: `POOL_COUNT` 10 loads (4 × 10 ≤ 40), 11 fails naming `POOL_COUNT`; with `ANCHOR_MIN` 31 `POOL_COUNT` 8 fails, with 32 it loads; with a 7-anchor island `POOL_COUNT` 8 fails (8 > 7) and 7 loads. `POOL_COUNT` 8.5, 0, −1 and NaN each fail naming `POOL_COUNT`; `POOL_COUNT` 1 loads with a `constant_range` warning. A failed load returns `invalid_constants` and leaves the spawner Stopped.
- **AC-02 [Unit]** Lifetime rules, one change at a time from `FLICKER_TIME` 20 and `FADE_TIME` 2 (sum 22): `LIFETIME_MIN` 22 fails naming `LIFETIME_MIN`, 22.01 loads with a `constant_range` warning; `LIFETIME_MIN` 200 with `LIFETIME_MAX` 150 fails, equal values 150 and 150 load; `START_MIN_REMAINING` 120 loads with `LIFETIME_MIN` 120, and 120.01 fails.
- **AC-03 [Unit]** Positivity and whole-number rules, each failure naming its key: `RESPAWN_MIN` 4 with `RESPAWN_MAX` 3 fails (equal values load); `RESPAWN_MIN` 0 and −1 fail; `FADE_TIME` 0 and `RETRY_DELAY` 0 fail, `FADE_TIME` 0.0001 loads with a `constant_range` warning; `VIEW_MARGIN` −0.1 fails, 0 loads with a `constant_range` warning; `START_POOL_MAX_STEPS` 14 and 14.5 fail, 15 and 25 load, 26 loads with a warning; with `FIRST_ANCHOR_WALK_MAX` 20, `START_POOL_MAX_STEPS` 15 fails; `STALL_RELAX_ATTEMPTS` 0 and 1.5 fail, 1 loads with a warning.
- **AC-04 [Unit]** `constant_range` boundaries: each key gives no warning at the safe-range edge and one warning naming the key just outside it, with `ok` true (inside edge / outside): `POOL_COUNT` 4 / 3 and 10 / 11 (11 only with `ANCHOR_MIN` 48); `LIFETIME_MIN` 60 / 59.99 and 180 / 180.01; `LIFETIME_MAX` 120 / 119.99 and 360 / 360.01; `FLICKER_TIME` 5 / 4.99 and 20 / 20.01; `FADE_TIME` 0.25 / 0.24 and 2 / 2.01; `RESPAWN_MIN` 1 / 0.99 and 10 / 10.01; `RESPAWN_MAX` 3 / 2.99 and 30 / 30.01; `RETRY_DELAY` 0.25 / 0.24 and 5 / 5.01; `VIEW_MARGIN` 48 / 47.99 and 112 / 112.01; `START_POOL_MAX_STEPS` 25 / 26; `START_MIN_REMAINING` 30 / 29.99; `STALL_RELAX_ATTEMPTS` 10 / 9 and 120 / 121.
- **AC-05 [Unit]** The `VIEW_MARGIN` soft check (`view_margin_low`, threshold 74 px) is separate from `constant_range`: 80 gives neither warning; 48 gives `view_margin_low` and no `constant_range`; 60 is inside the safe range and still gives `view_margin_low`. For every constant, NaN, ±inf, `"8"`, `null` and a removed key fail naming that key; after any failed load the spawner is Stopped (`start` and `tick` return `not_ready`).

**B. Start (rules 9 and 10; F5)**
- **AC-06 [Unit]** Before any `start`, `tick`, `pools`, `pool(1)` and `mark_used(1)` each return `ok` false with `not_ready`; state, draws and log are unchanged. `start` with an unplaced camera returns `not_placed` and the spawner stays Stopped (`tick` still returns `not_ready`, no pool exists, the view is never ignored); a `start` that fails while Running leaves the running game exactly as it was. A valid `start` returns `ok` true.
- **AC-07 [Unit]** BASE with no tick: `pools()` already holds 8 entries on 8 distinct anchors, ids 1 to 8 consecutive, every `expires_in` in [60, 240]. After 100 s of ticks and one `mark_used`, `start(seed 2)` gives 8 pools equal in every field to a fresh instance started with seed 2 (ids restart at 1); no earlier pool survives.
- **AC-08 [Unit]** The guaranteed pool, `new_game` true on ISLE48 with FAR: over 2000 seeds slot 0's pool has `expires_in` equal to its lifetime (age 0) and sits on one of the 15 passing anchors (`walk_steps` ≤ 15), each chosen 133 ± 45 times. With `walk_steps` overridden to A = 15, B = 16 and every other anchor 40, 200 of 200 seeds pick A; with `START_POOL_MAX_STEPS` 25 both A and B occur.
- **AC-09 [Unit]** The keep-out is ignored for the guaranteed pool only, and only positive-weight pairs count: with view ALL and `new_game` true, `pools()` holds exactly 1 pool (slot 0, on a passing anchor, inside the view) and slots 1 to 7 are Waiting each with a wait drawn; with `new_game` false and view ALL, `pools()` is empty and 8 slots are Waiting. On ISLE-P with passing anchor A (waterType lake, no type matches) and passing anchor B (sea), over 200 seeds the guaranteed pool is always on B; with A as the only passing anchor the guarantee is dropped, one message is logged, and 8 normal pools are rolled with none on A.
- **AC-10 [Unit]** Staggered ages, using SCRIPT: slot 0 (guaranteed) draws anchor 0, pair 0, size 0, lifetime 0.25, so lifetime 150 and `expires_in` 150.0, and draws no age; slots 1 to 7 draw pair 0, size 0, lifetime 0.25, then age u 0, 0.5 and 0.9999999999, giving `expires_in` 150.0, 105.0 and at least 60.0 (60.00000000 ± 1e-6). Over 1000 real seeds every non-guaranteed initial pool has `expires_in` ≥ 60 − 1e-9 and the spread max − min of the 8 values exceeds 1 s in at least 999 seeds; with `START_MIN_REMAINING` 30, `expires_in` ≥ 30. A slot dropped from the guarantee is staggered like the others.
- **AC-11 [Unit]** Load and restart, `new_game` false: over 500 seeds and 5 view positions (test RNG seeded) at `VIEW_MARGIN` 80, all 8 pools have an anchor box (F4) outside the view grown by 80, and no pool has `expires_in` equal to its lifetime. With `new_game` true, slots 1 to 7 are also outside; only slot 0 may be inside.

**C. Candidates and the weight (rule 7; F2)**
- **AC-12 [Unit]** `weights_at(anchor, phase, ONE)` in canonical order: night in a north-west sea anchor: silver 1.5, deep 1.0, moonlit 20.0 (total 22.5, shares 6.667 / 4.444 / 88.889%), reed absent; night in the pond: reed 2.5 only (100%); day in a south sea anchor: silver 6, deep 1, moonlit 0.01 (total 7.01, shares 85.592 / 14.265 / 0.143%). On a pond-only island over 1000 seeds only reed is ever picked; reed is never listed on a sea anchor.
- **AC-13 [Unit]** Lookups (within 1e-9): day: deep at N, NE and E 4.0, deep at S and NW 1.0, moonlit at NW 0.4, at S 0.01; dawn: silver 3.0, moonlit at NW 2.0, at S 0.05, reed in the pond 10.0; night: silver 1.5. Scripted pick at night NW with draw = u × 22.5: u 0.06 gives silver, 0.07 gives deep, 0.11 gives deep, 0.12 gives moonlit.
- **AC-14 [Unit]** Zero weights: day, S, boost {silver_shoal: 0} gives weights [0, 1, 0.01]; u = 0.0 picks deep and over 10000 seeds silver is never picked. With every boost 0 there is no candidate: the slot keeps retrying, no pool appears, and no `invalid_argument` is reported (0 is valid).
- **AC-15 [Unit]** The strict running-total pick with exact dyadic values: day, S, boosts {silver_shoal 0.5, deep_pool 1, moonlit_pool 0} gives weights 3 / 1 / 0, total 4; u 0.7499 gives silver and u 0.75 gives deep (3.0 is not exceeded by 3); the largest u below 1 gives deep and never moonlit. Two S anchors X (id 0) and Y (id 1) at day give candidates X-silver 6, X-deep 1, Y-silver 6, Y-deep 1 (total 14): u 0.25 gives X-silver, 0.5 gives Y-silver (draw 7.0 is not exceeded), 0.9375 gives Y-deep; listing Y before X in the island's anchor order reverses the order of the picks.
- **AC-16 [Unit]** `hat_boost` scales the weight: day, S, boost {moonlit_pool 100} gives weights [6, 1, 1.0], shares 75.0 / 12.5 / 12.5%; boost {deep_pool 2} gives [6, 2, 0.01]; boost {silver_shoal 0.5} gives [3, 1, 0.01]; a type missing from the map uses 1.0, and a key for an unknown pool type is ignored.

**D. Size and shrink (rule 8; F3)**
- **AC-17 [Unit]** `size_odds` renormalised over sizes up to the anchor's `maxPoolSize` (within 1e-9): moonlit_pool max small [1, 0, 0], max medium [1/3, 2/3, 0], max large [0.2, 0.4, 0.4]; silver_shoal max medium [2/3, 1/3, 0]; reed_pool max medium [5/9, 4/9, 0]. Scripted: moonlit at max medium, u 0.33 gives small (0.33 × 6 = 1.98 < 2) and u 0.34 gives medium; large is never offered over 10000 seeds. With moonlit sizes injected as (0, 0, 5) at max medium, small is used; the size is drawn once even for max-small anchors.
- **AC-18 [Unit]** Shrink, on PAIR-ISLE: slot 0 places a live pool of a given fitted size at P; slot 1 then rolls large on silver_shoal (u 0.95, draw 9.5 > 9) at Q. Result by neighbour and offset Q − P: large (4,0) gives medium (distance 4 is not < 4); large (3,3) medium; large (3,2) small; large (5,0) large; medium (3,0) medium; small (3,0) medium. A neighbour rolled large but fitted to medium counts as medium: a following large roll at (3,0) gives medium, not small. A rolled small never shrinks.
- **AC-19 [Unit]** If even small does not fit, the anchor is not a candidate: with a live large at offset (3,0) or (3,1), Q is not free (small conflicts at distances 3 and 3.16, below 3.5); the slot draws no pick or size and `fail_count` is 1. With a free third anchor R at distance ≥ 5, 200 of 200 seeds place the pool at R.

**E. Keep-out (rule 7; F4)**
- **AC-20 [Unit]** Box half-widths 24 px (max small and medium) and 40 px (max large), at `VIEW_MARGIN` 80 with V0 (grown rect x 350..690, y 312..872): tile (45,30), centre 728: small and medium out (left 704), large in (left 688); tile (19,30), centre 312: small and medium out (right 336), large in (right 352); tile (30,17), centre y 280: small out (bottom 304), large in (bottom 320); tile (30,56), centre y 904: small out (top 880), large in (top 864).
- **AC-21 [Unit]** Worked example with V0 as the `view_rect` position: the large anchor at tile (41,33) has box x 624..704, y 496..576; it is in the keep-out at margin 80 (624 < 690) and at margin 48 (624 < 658) and out at margin 12 (right edge 622) and at margin 0 (right edge 610). Tile (45,30) large flips with `VIEW_MARGIN` 48 (out), 80 (in) and 112 (in), so the constant is read from data. A candidate in the band between the view and the margin is skipped at margin 80 and allowed at margin 0.
- **AC-22 [Unit, property]** 300 seeds on ISLE48, `VIEW_MARGIN` 80, 600 s at dt 0.5, the view moved every 30 s by a seeded test RNG (seed 11): at every spawn frame, excluding the guaranteed pool and any slot with `fail_count` ≥ 30, the new pool's anchor box does not intersect that frame's view grown by 80 (0 violations), and at least 100 spawn frames had an anchor inside the keep-out, so the test is not vacuous.

**F. Timers and lifecycle (rules 3, 4 and 13; F6)**
- **AC-23 [Unit]** Value maps via SCRIPT: lifetime u 0 / 0.25 / 0.5 / 0.9999999999 gives 120.0 / 150.0 / 180.0 / below 240; wait u 0 / 0.4 / 0.9999999999 gives 3.0 / 5.0 / below 8. Over 20000 real spawns every lifetime is in [120, 240) with mean 180 ± 1.0, and every wait is in [3, 8) with mean 5.5 ± 0.1.
- **AC-24 [Unit]** The boundaries of the worked example: lifetime 150, age 0, dt 0.5. At t = 139.5 the pool is Live (`expires_in` 10.5); at 140.0 Expiring (`expires_in` 10.0, boundary included); at 149.5 Expiring; at 150.0 Fading (age ≥ lifetime) and at 150.5 still Fading; at 151.0 removed (`fade_elapsed ≥ 1.0` is inclusive): `pool(id)` fails with `unknown_pool` and the slot is Waiting. A Fading pool is not listed by `pools()`.
- **AC-25 [Unit]** Continuing AC-24: one wait is drawn at t = 151.0 (u 0.4, wait 5.0); the slot is Waiting at 155.5 (`wait_left` 0.5); a new pool exists at the 156.0 tick with age 0.0 and `expires_in` equal to its lifetime.
- **AC-26 [Unit]** Leftover carry at dt 0.7, same pool: the fade starts at the frame at 150.5 (overshoot 0.5); the pool is removed at 151.2 and `wait_left` becomes 4.8; the spawn frame is 156.1 with age 0.1 ± 1e-9, and the expiry time (frame time + `expires_in`) equals 156.0 + lifetime. A single `tick(20)` on a slot with `wait_left` 3.0 spawns exactly one pool with age 17.0.
- **AC-27 [Unit]** `world_dt` of 0, −0.5, NaN, +inf or −inf leaves `pools()`, every slot state, `wait_left`, `fail_count` and fade progress deep-equal, draws no random number and reports no `invalid_argument`; 10000 ticks of dt 0, with slots in Expiring, Fading and Waiting, change nothing, and the next dt 0.5 continues from the same values.
- **AC-28 [Unit]** Two slots whose waits end in one frame are handled in slot order: start with view ALL and `new_game` false, so both slots wait (u 0, wait 3.0), then move to FAR. Two mutually conflicting anchors give exactly 1 pool, in slot 0, while slot 1 has `fail_count` 1 and stays Waiting; two non-conflicting anchors P and Q (u 0 for both) give slot 0 at P and slot 1 at Q.

**G. Fished (rule 5; rule 12)**
- **AC-29 [Unit]** `mark_used` on a Live pool, and on an Expiring pool (age 145 of 150), returns `ok` true: the pool is listed with `used` true, the slot state is Used, and `expires_in` is unchanged by the call; after 60 ticks of dt 0 the pool is still listed, `expires_in` is unchanged and the slot is still Used.
- **AC-30 [Unit]** The first `tick(0.25)` after the freeze puts the pool in Fading (that frame's dt counts toward the fade): `expires_in` never decreased while it was Used; the pool is removed 1.0 s of running time after that first frame began; exactly one wait draw is made, in the removal frame and in none before it, and the slot then waits, whether a fish was caught or not.
- **AC-31 [Unit]** Each returns `ok` false and leaves state deep-equal with no draw: `mark_used` on a never-issued id and on a removed id gives `unknown_pool`; a second `mark_used` on a Used pool gives `already_used`; `mark_used` on a Fading pool (expired, or Used then resumed) gives `not_live`.

**H. No candidate and stall (rule 7; Edge Cases)** (fixture ISLE-4: four anchors 3 tiles apart, `ANCHOR_MIN` 4, `POOL_COUNT` 1; start with FAR and scripted age 0; use `mark_used`, resume, and let the fade end at T0 with a scripted wait of 3.0; attempt k happens at T0 + 3 + (k − 1))
- **AC-32 [Unit]** With all four anchors inside ALL, `fail_count` is 1 at T0 + 3.0 and 1 at T0 + 3.5, 2 at T0 + 4.0 and 11 at T0 + 13.0; no random number is drawn between the wait draw and the success.
- **AC-33 [Unit]** Relaxing in steps, in two runs: anchors only in the margin band (outside the view, inside view + 80): the 30th failed attempt is at T0 + 32.0 and there is no pool at T0 + 32.5; the 31st, at T0 + 33.0, succeeds with margin 0. Anchors inside the view itself: no pool at T0 + 62.5 and `fail_count` 60; the 61st attempt, at T0 + 63.0, succeeds (view ignored); attempts 31 to 60 still reject an anchor inside the view. With `STALL_RELAX_ATTEMPTS` 10 the successes are at attempts 11 and 21.
- **AC-34 [Unit]** The overlap test is never relaxed, on OVERLAP5 (20 anchors in 4 mutually conflicting clusters of 5, `POOL_COUNT` 5, `ANCHOR_MIN` 20): start with `new_game` false, FAR, ages 0 and scripted lifetimes of 150; slot 4 finds nothing and waits; over 119 s its `fail_count` is at least 100 and `pools()` still holds exactly 4 pools, after both relaxations are active.
- **AC-35 [Unit]** After the success at attempt 31, `fail_count` is 0; on the next stall the band anchor is rejected again at attempt 1 (no pool at T1 + 3.0). After 70 attempts of one stall the log holds exactly one relax message per slot, none was logged before attempt 31, and the step that ignores the view logs nothing more.

**I. Invalid inputs (rule 13)**
- **AC-36 [Unit]** Slot A has an Expiring pool that fades this frame and slot B is Waiting with the wait ending this frame. Each invalid `tick(0.5)` below (all else valid) satisfies all four checks: A advances exactly as in AC-24; B spawns nothing and draws nothing; B's `fail_count` stays 0; B spawns on the first later valid tick. The inputs: camera unplaced; `view_rect` with a NaN or +inf component; `fisher_feet` with a NaN or inf component; phase `"noon"`, `""`, `null` or `"Day"`; boost −0.1, NaN, +inf, −inf, or the text `"2"`.
- **AC-37 [Unit]** Ten consecutive invalid frames give exactly 1 `invalid_argument`; one valid frame and then another invalid frame gives a second report (2 in total); valid frames never report; a bad `world_dt` (AC-27) reports nothing.

**J. Randomness (rule 10)**
- **AC-38 [Unit]** Same seed, same inputs, same results: two instances with seed 5 have identical `pools()` (all fields, ids included) at 100 s and 1000 s under the same fishing script; seed 6 differs in at least one pool at start; `first_draw(0..7)` of seed 5 are 8 distinct values and equal in a second instance; changing a finite `fisher_feet` changes no pool; slot 3's draw values over 600 s are identical whether or not `mark_used` hits slot 5's pool at t = 10 (when slot 3 is not stalled).
- **AC-39 [Unit]** Frame-size independence, `POOL_COUNT` 1, ISLE48, FAR, no fishing, 3000 s at dt 1/60, 1/30 and 0.1: the spawn sequence (anchor, type, size) is identical element by element (at least 15 spawns), and expiry times (frame time + `expires_in` at the spawn frame) agree within 1e-6.
- **AC-40 [Unit]** The same with `POOL_COUNT` 8 over 2000 s (about 85 spawns): per slot, the sequence of expiry times agrees across the three dt within 1e-6; anchors and types are not compared (same-frame spawns are processed in slot order).
- **AC-41 [Unit]** Draw order, with the recording stream: a spawn draws exactly [pair, size, lifetime], and the size is drawn even when only small is offered; a failed attempt draws nothing; a removal draws exactly one wait, in the frame the fade ends; a new-game start draws [anchor, pair, size, lifetime] for slot 0 and [pair, size, lifetime, age] for slots 1 to 7; a load or restart start draws [pair, size, lifetime, age] for all 8; a slot with no pool at start draws [wait] only.

**K. Steady-state numbers (F1; F2 Output Range; Edge Cases)** (common setup: ISLE48, FAR, `POOL_COUNT` 8, dt 0.5, a 2000 s warm-up discarded; "alive" means Live + Expiring + Used; analytic values C = 186.5 s, ρ = 0.96515, n̄ = 7.7212, S = 2.5737 per minute)
- **AC-42 [Unit, slow]** No fishing, 100000 s, 2 seeds: n̄ = 7.721 ± 0.03 (ρ = 0.9651 ± 0.004, in (0.9, 1)) and S = 2.574 ± 0.05 per minute.
- **AC-43 [Unit, slow]** Fishing: a test RNG (seed 99) picks a uniformly random Live or Expiring pool and calls `mark_used` every 46 s of world time (analytic h = 0.0028437, E[T] = 139.86 s, n̄ = 7.645, S = 3.280): n̄ = 7.645 ± 0.04 and S = 3.28 ± 0.10 per minute; casts 1.304 ± 0.01 per minute, expiries 1.98 ± 0.10 per minute, fished share of removals 39.8% ± 1.5 pp; a cast every 26 s gives n̄ = 7.578 ± 0.04 and S = 3.89 ± 0.12.
- **AC-44 [Unit, slow]** Freezing changes nothing: the 46 s run for 20000 s, with 40 ticks of dt 0 after every cast, yields exactly the same sequence of pools (ids, anchors, types, sizes) as the run without the freeze.
- **AC-45 [Unit, slow]** Phase blend: 400 seeds, warm-up 2000 s at night, then the phase switched to day at t0: the next tick re-rolls nothing (pool ids, types and sizes identical); the mean share of alive pools spawned before t0 is 0.667 / 0.333 / 0.083 (each ± 0.04) at t0 + 60 / 120 / 180 and exactly 0 at t0 + 240.

**L. Pool mix (F2)**
- **AC-46 [Unit]** MIX88 has 88 anchors (NW 9, N 9, NE 9, E 9, S 45, pond 7; the GDD's 44-anchor mix doubled), all max large and spaced 3 tiles apart. Pure sums over all anchors, silver / deep / moonlit / reed: day 486 / 162 / 4.32 / 17.5, total 669.82, giving 72.56 / 24.19 / 0.64 / 2.61%; night 121.5 / 162 / 216 / 17.5, total 517, giving 23.50 / 31.33 / 41.78 / 3.38%; dawn and dusk 243 / 162 / 21.6 / 70, total 496.6, giving 48.93 / 32.62 / 4.35 / 14.10%. Statistical: 50000 `start` calls per phase with `POOL_COUNT` 1, FAR and `new_game` false; the first-pool type shares are within ±1.0 pp of these figures, which round to the Fish & Pool Data Game Feel values.

**M. The read-only list (rules 2 and 12)**
- **AC-47 [Unit]** Each `pools()` entry has exactly the keys `id`, `anchor_id`, `tile`, `region`, `type`, `size`, `expires_in` and `used`; `tile` and `region` equal the island anchor's data; entries are in ascending id order; over 20000 s with 8 slots each new id is the previous maximum + 1 and no id repeats, even after its pool is removed; every size is at most the anchor's `maxPoolSize`; `expires_in` of a running pool falls by exactly `world_dt` per tick and stays ≥ 0.
- **AC-48 [Unit]** Copies: mutating the returned array and entries (`used` = true, `size` = "large", clearing the array) changes nothing; a second `pools()` and `pool(id)` equal the earlier snapshot, and `mark_used` on that pool still returns `ok` true.

**N. Save (rule 11)**
- **AC-49 [Unit]** The public API has no `get_state` or other save method. After 300 s of play, `start(seed X, new_game false)` gives the same 8 pools as the first `start(seed X)`: nothing carries over.

**O. Cross-system contracts**
- **AC-50 [Integration, provisional]** The Fishing Duel, with a mock caller: `mark_used` is called exactly once per confirmed cast (the lure confirmed) and never when the lure picker is backed out; after a back-out the pool is still Live or Expiring with its `expires_in` unchanged, and it can be entered again. Pool Interaction & Entry never calls `mark_used` (its AC-40).
- **AC-51 [Integration, provisional]** HUD and prompt: they read `expires_in` and `used` through `pools()` and `pool(id)`; the flicker shows exactly when `expires_in ≤ FLICKER_TIME` (boundary included), and a Used pool cannot be entered.
- **AC-52 [Config/Data, review item]** Scene Flow: the spawner script has no `_process`, no `_physics_process`, no `Time.*`, no `OS.get_ticks*` and no own delta; its only clock is the `world_dt` argument of `tick`.
- **AC-53 [Integration, provisional until the Island amendment]** The real Island data exposes `walk_steps` per anchor; the nearest anchor is at most 15 steps and `START_POOL_MAX_STEPS ≥ 15`; with the real island, 200 new-game seeds always give a guaranteed pool at `walk_steps ≤ 15`.
- **AC-54 [Integration]** The real Fish & Pool Data STARTER file and the real Island load with no Hats, Inventory or Scene Flow node present; run 1000 s with `hat_boost` `{}`: no `invalid_argument`, and `weights_at` equals the fixtures of AC-12 and AC-13; an empty boost map equals every boost 1.0.

**Not testable as written:** the guaranteed pool being in the initial view for 30 to 50% of passing anchors, the shrink share of 2 to 4% of spawns, and the keep-out map share of 15.5% and 5.5% (the map size is not fixed here); they need a simulation over the real anchor list.

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | **Island amendment:** the island must expose, per anchor, the walking distance (the 4-neighbour shortest path in steps) from the player spawn to its shore tile; its validation 10m already computes it for the nearest anchor | Island GDD amendment | Before the spawner is implemented |
| 2 | Systems index: drop Hats from this system's dependencies (the hat boost arrives as an argument) | Systems index (this GDD's registry step) | With this GDD |
| 3 | The pool-mix shares (day 73% silver, night 42% moonlit, and so on) were computed for an assumed 44 anchors; confirm by a simulation over the real anchor list, and retune weights (for example deep_pool's north and east weight) if the island should feel different; the guaranteed-pool-in-view share and the shrink share also need that simulation | Balance pass, then this GDD | After the island map exists |
| 4 | How the spawner is driven each frame, how the per-slot random streams are derived from the seed and slot, and the test seams (slot state, draws, log) | ADR (`/architecture-decision`) | Architecture phase |
| 5 | The Hats system must supply the `hat_boost` lookup (a multiplier per pool type); until then it is 1 | Hats GDD | When it is designed |
| 6 | The pool art (ripple size and colour, flicker, fade) and the 8 px art padding behind the margin check | Art bible | When it exists |
| 7 | A pool map or fish finder (a future feature) will read the pool list; it must not leak pools that are not discovered if "finding pools" is to stay a game | Design | When it is planned |
| 8 | Pool Interaction & Entry owns who may enter a pool and the "near" rule (designed: feet within 5 tiles of the pool's edge). **The Fishing Duel**, not Pool Interaction, must call `mark_used` exactly once per confirmed cast and never on back-out (Scene Flow rule 5; resolved by amendment A1 of Pool Interaction & Entry) | Fishing Duel GDD | When it is designed |
| 9 | Scene Flow's shared boot amendment (the constants must load before the spawner starts) | Scene Flow GDD amendment | Before Scene Flow is implemented |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the constants table under Formulas lists every knob with its safe range, and what breaks outside it.
