# Player Character & Movement

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Player Character & Movement is the fisher the player walks around the island. It turns the player's stick or keys into smooth top-down walking at up to 60 px/s (slower with a lighter push), slides along walls with a small 10 × 6 px foot box, faces one of four directions, plays a four-frame walk animation and wears the yellow hat from the start. It owns where the fisher is and which way they face, holds that state still during menus and duels, and passes it to the camera, the pool prompt and the save. It exists so the island feels like a place the player can wander freely.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Input & Touch Controls, Island World & Collision`

## Overview

Player Character & Movement is the fisher the player walks around the island. It reads the player's move direction from the input system and turns it into steady, smooth walking across the top-down map: the farther the stick is pushed (or the keyboard held), the faster the fisher walks, up to a fixed top speed. A small box at the fisher's feet is checked against the island's walls, so the fisher slides along coasts, houses and trees instead of sticking on corners, and can walk behind the tops of trees and roofs. The fisher always faces one of four directions and plays a four-frame walk animation while moving, and wears the yellow hat from the very start. This system owns where the fisher is and which way they face, keeps that state unchanged during a duel and while a menu is open, and hands it to the camera, to the pool prompt and to the save. It decides nothing about pools, fishing or the world: the island decides where walls are, the input system decides what the player wants, and Scene Flow decides when the world runs.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. What this system owns.** The fisher's state: the **feet point** (a position in map pixels), the **facing** (`down`, `left`, `right` or `up`), the **animation state** (idle or walking, and the walk frame) and the **worn hat** (an id, display only). It owns no other game state: no inventory, no stats and no pool logic.

**2. Position and the foot box.** The fisher's position is the **feet point**: the bottom centre of a small rectangle, the **foot box**, `FOOT_W × FOOT_H` pixels (10 × 6). The box is centred horizontally on the feet point and its bottom edge is at the feet point: `box = (x − FOOT_W/2, y − FOOT_H, FOOT_W, FOOT_H)`. The foot box is the only thing tested against the island. Because it is narrower than a tile (10 against 16 px), the fisher fits through a one-tile gap with room to spare. The feet y is the `feet_y` of the island's draw-order rule, so the fisher walks behind an overhang (tree canopy, roof) whenever the feet are north of the object's baseline.

**3. When it moves.** The fisher moves only on a frame where Scene Flow reports `world_running`, and every movement and animation step uses that frame's `world_dt`, never the raw frame time. When the world is not running (a menu or picker is open, a transition is playing, or a duel is in progress) nothing changes: the position, facing and animation pose are held exactly, and movement resumes from the same state with no jump. A running frame whose `world_dt` is 0, negative or not a finite number is a **no-op frame**: nothing at all changes (position, facing, animation pose and carry, and the Idle or Walking mode are all left as they were). Only a frame with `world_dt` above 0 is evaluated. This system does not clamp `world_dt` itself (Scene Flow does, to at most `MAX_FRAME_DT`); a larger value is simply walked in more sub-steps. Movement runs once per physics frame, in the same frame as the input state it reads, and uses only the published `world_dt`; it never measures its own frame time.

**4. Reading the input.** Each running frame the fisher reads `move` from the published input state. `move` is 0 outside the Overworld context (the input system zeroes it), so no extra check is needed. A `move` that is not a vector of two finite numbers (a missing value, text, a wrong length or an infinite component) is treated as (0, 0), a `move` longer than 1 is scaled down to length 1, and a `move` shorter than `MOVE_EPS` is treated as (0, 0) (Formulas F1).

**5. Speed and direction.** The fisher walks in exactly the direction of `move`, at `WALK_SPEED × |move|` pixels per second (so a light push gives a slow walk and a full push the top speed of 60 px/s). On the keyboard `move` is always length 0 or 1 with diagonals already evened out, so the keyboard always walks at the top speed. The ground type does not change the speed: grass, sand, roads, planks, piers and shallow water are all walked at the same speed.

**6. Collision and sliding.** The island answers whether a rectangle overlaps any tile that is not walkable (or lies outside the map). The fisher's movement for a frame is split into sub-steps no longer than `MAX_STEP` pixels, so a long frame can never skip over a wall. Within each sub-step the fisher moves **along x first, then along y**, and each axis is resolved on its own:

1. Move the feet point along the axis by the sub-step.
2. If the foot box now overlaps a non-walkable tile, put the feet point back so the foot box rests exactly against the near edge of the blocking tile (flush, not a step short). The flush position always lies between the old and the trial position. The remaining sub-steps of the frame skip that axis, and the distance left over on it is discarded: it is not carried to the next frame and not moved onto the other axis.
3. The other axis is then resolved independently.

Because of this the fisher slides along a wall when walking diagonally into it (at the reduced speed along the wall that the diagonal gives, with no speed-up), stops when walking straight into it, and stands still in an inside corner. There is **no corner assistance**: walking straight at the edge of a wall or a one-tile gap with the foot box overlapping the corner stops the fisher, so a one-tile gap needs the foot box within 3 px of centred when walked into along x (a gap in a horizontal wall, since the box is 10 px wide in a 16 px gap) and within 5 px of centred when walked into along y (a gap in a vertical wall, since the box is 6 px tall); it is easy at an angle, because the fisher then slides. A rectangle that only touches a tile's edge does not overlap it (Island F1), so resting flush is never "blocked". The sub-step is shorter than a tile, so at most the one tile next to the foot box can block it, which makes the flush position well defined.

**7. Facing.** The fisher has four facings. The facing follows the **intended** direction (`move`), not the movement that actually happened, so walking into a wall still faces the wall. It changes only on a frame where `move` is not zero. While the current facing is horizontal, it switches to a vertical one only when `|move.y|` exceeds `|move.x| × FACE_SWITCH`; while it is vertical, it switches to a horizontal one only when `|move.x|` exceeds `|move.y| × FACE_SWITCH`. Otherwise it stays on its axis, with the sign of that axis's component (left for a negative x, up for a negative y). This keeps the facing steady on a keyboard diagonal and when a thumb drifts near the diagonal. A new game starts facing `down`.

**8. Animation.** The fisher is **Walking** on a frame where the feet point actually moved (the net distance over the whole frame, not the sub-steps, is more than `MOVED_EPS`), and **Idle** otherwise (so pushing against a wall without moving is Idle). Idle shows the first frame of the current facing. While Walking, the walk frame advances by the net distance walked in the frame, one frame per `STRIDE` pixels, through `WALK_FRAMES` (4) frames per facing, so a slow walk animates slowly and the feet never seem to slide. The distance carried towards the next frame is kept while walking and while Frozen, and reset when the fisher becomes Idle. Until final art exists, a placeholder with a two-frame bob is allowed: it shows the walk frame modulo 2, and the rules do not change.

**9. The worn hat.** The fisher wears a hat that is drawn on the character. The hat is a display id set by the system that owns equipment (provisionally the Inventory) through `set_hat(id)`; a new game starts with the Yellow Hat, id `yellow_hat`, which has no stats. An empty or unknown hat id (one the equipment owner's table does not define) draws no hat and is never an error. The hat has no effect on movement.

**10. Where the fisher starts.** On a new game, and whenever a game is restarted from the boot error screen, the feet point is placed at the centre of the island's `player_spawn` tile (so the foot box lies inside that tile) and the facing is `down`. Loading a saved game places the fisher at the saved position and facing instead, but only if that state is valid: both coordinates finite, the foot box inside the map and not overlapping a non-walkable tile, and the facing one of the four. An invalid state is refused: `set_state` returns the error `invalid_state` naming the first problem found, in this order, as `feet_x`, `feet_y`, `box_outside_map`, `box_blocked` or `facing` (the facing must be exactly `down`, `left`, `right` or `up`), and itself places the fisher at the spawn instead. If the island is not Ready, `set_state` is refused with `island_not_ready` and nothing changes. A valid `set_state` leaves the fisher Idle with walk frame 0 and carry 0. A new game or a restart gives the spawn state: feet at the spawn tile centre, facing `down`, Idle, frame 0, carry 0.

**11. What it exposes.** Read-only for other systems: the feet point, the foot box, the facing, the animation state and frame, and the hat id. The Camera follows the feet point; the Pool Interaction & Entry system measures the distance from it to a pool and reads the facing; the Pool Spawner receives the position as an argument when it needs to keep pools away from the fisher. `get_state` (feet x, y and facing, and nothing else) and every other read return copies, so a caller cannot change the fisher. This system exposes no way for another system to move the fisher except the save's `set_state` and a restart to the spawn (rule 10); the only other write is the hat id (`set_hat`, rule 9).

**12. What it does not do.** No running, jumping, swimming, tools or interaction with pools: `interact` belongs to Pool Interaction & Entry. No terrain speed changes. No corner assistance beyond the sliding of rule 6. No movement while the world is not running, and none that depends on the display or the camera.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Frozen | The world is not running; everything is held | `world_running` becomes false | `world_running` becomes true |
| Idle | The world is running and the feet did not move this frame | Start (when the world is running; otherwise the fisher starts Frozen), or a running frame with `world_dt` above 0 and no movement | A running frame in which the feet move |
| Walking | The world is running and the feet moved this frame | A running frame with movement | A running frame without movement, or the world stops running |

Frozen is not a separate pose: the pose that was showing is held. The fisher is placed at the spawn on a new game and on a restart from the boot error screen, and in no other situation is it moved except by its own walking and by the save's `set_state`.

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Input and Island, which are already designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Input & Touch Controls | Reads | `move` each physics frame (Overworld context only) | Input defines the signal |
| Island World & Collision | Reads | The rectangle collision query (is the foot box blocked), the `player_spawn` marker, the tile size and map bounds | Island defines the queries |
| Scene Flow & Transitions | Reads | `world_running` and `world_dt` each frame; Scene Flow keeps the fisher's state across a duel and never moves it | Scene Flow defines the flags |
| Camera & Portrait Viewport | Is read by | The feet point (the follow target) | This system defines the state |
| Pool Interaction & Entry | Is read by | The feet point, the foot box and the facing | This system defines the state; the prompt rules belong to Pool Interaction |
| Pool Spawner | Indirect | The position is passed in as an argument when pools must avoid the fisher | Pool Spawner owns the rule |
| Save & Load | Is read by and writes | `get_state` (feet x, y and facing) and `set_state` (validated; an invalid state is refused) | Save owns the file; this system owns validation |
| Inventory & Currency, Hats | Is written by (provisional) | The id of the worn hat | The equipment owner defines the id; this system draws it |
| HUD & Interaction Prompt | None | | |

> **→ becomes an ADR**: whether the walking is built on the island's own rectangle query, as designed here, or on the engine's `CharacterBody2D`, and how the foot box and the island's tile data are exposed to it. The engine reference does not document `CharacterBody2D` movement for 2D, so this GDD specifies the behaviour independently of the engine.

## Formulas

All lengths are in map pixels. `TILE` is 16 (the registry constant `tile_size`). Rectangle edges are half-open, so a box that only touches a tile does not overlap it (Island F1). Tuning constants are data, not code, and are checked when they load (rule below); a missing or non-numeric constant is an error naming it, never a silent default.

**Constants owned here**

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `WALK_SPEED` | 60 px/s | 48–72 | data file | Below: a crossing takes over 18 s and walking feels sluggish. Above: Island's crossing time of about 15 s no longer holds and one-tile gaps are hard to aim at |
| `FOOT_W` | 10 px | 8–12 | data file | At 16 or more the fisher cannot enter a one-tile gap; at 12 only 2 px of slack remain on each side |
| `FOOT_H` | 6 px | 4–8 | data file | Above 8 the foot box no longer fits in the spawn tile |
| `MAX_STEP` | 4 px | 1–8 | data file | At 16 or more the "only the adjacent tile can block" guarantee fails; very small values cost needless queries |
| `STRIDE` | 8 px | 6–12 | data file | Below 6 the animation looks busy; above 12 the feet seem to slide; 0 divides by zero |
| `WALK_FRAMES` | 4 | 2–8 | art | Set by the art; at least 1 |
| `FACE_SWITCH` | 1.25 | 1.0–1.75 | data file | At 1.0 the facing flickers near the diagonal; above 1.75 turns feel sluggish |
| `MOVE_EPS` | 0.02 | 0–0.1 | data file | Above 0.1 the stick feels dead |
| `MOVED_EPS` | 0.001 px | 0.0001–0.05 | data file | Too small: Walking flickers at walls; too large: a slow walk reads as Idle |

**Rules the constants must satisfy (checked when they load; a failure is a hard error):** every constant is present and a finite number (otherwise the rule `missing` or `not_numeric`); `WALK_SPEED > 0`; `0 < FOOT_W < TILE` and `FOOT_W ≤ 12`; `0 < FOOT_H ≤ TILE/2`; `0 < MAX_STEP < TILE`; `STRIDE > 0`; `WALK_FRAMES` a whole number ≥ 1; `FACE_SWITCH ≥ 1`; `MOVE_EPS ≥ 0`; `MOVED_EPS > 0`. All failures are collected in the order of the constants table, as records of the constant and the rule, and the load returns `invalid_constants`; nothing is clamped or defaulted, the fisher never moves on constants that failed (a tick on such an instance reports `constants_invalid` once and does nothing), and the game starts only when Scene Flow's boot conditions include these constants (Open Questions). A value inside these rules but outside the safe range of the table is **accepted with a warning** (`constant_range`, naming the constant), because the safe range is a tuning guide, not a limit. A second warning, `cross_range`, is raised when `WALK_SPEED × MAX_FRAME_DT` is at least `TILE` (with Scene Flow's `MAX_FRAME_DT` supplied as context; shipped values give 6 against 16); this system's own sub-steps prevent tunnelling at any `world_dt`, so the warning guards Scene Flow's own rule only. `MAX_STEP` does not have to be at most `FOOT_H`: the foot box starts every sub-step unblocked and every obstacle is a full 16 px tile (Island rule 4), so the sub-step only has to be shorter than a tile.

### F1. Velocity and displacement per frame

`m = sanitise(move)`  ·  `v = WALK_SPEED × m`  ·  `d = v × world_dt`

`sanitise`: (1) if either component is not finite, `m = (0, 0)`; (2) if `max(|mx|, |my|) > 1`, divide by that maximum first (this avoids overflow in the length); (3) if `|m| > 1`, divide by `|m|`; (4) if `|m| < MOVE_EPS`, `m = (0, 0)`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `move` | vec2 | any (may be invalid) | Input | The published move vector |
| `m` | vec2 | length 0–1 | calculated | The sanitised vector |
| `WALK_SPEED` | float px/s | 48–72 | data file | Top speed |
| `MOVE_EPS` | float | 0–0.1 | data file | The smallest move that counts |
| `world_dt` | float s | 0–0.1 | Scene Flow | Frame time while the world runs |
| `v`, `d` | vec2 | `|v|` 0–60 px/s, `|d|` 0–6 px | calculated | Velocity and the frame's displacement |

**Output Range:** at the default `WALK_SPEED` and Scene Flow's default `MAX_FRAME_DT` of 0.1, `|d|` is 0 to 6 px, reached at `|m| = 1` and `world_dt = 0.1`; at 60 frames per second it is at most 1 px. At the top of the safe range (72 px/s) the worst frame is 7.2 px.
**Example:** `move` = (0.463, −0.463) (the joystick example of Input F1): `|m|` = 0.655, `v` = (27.8, −27.8) px/s, speed 39.3 px/s; at `world_dt` = 1/60, `d` = (0.463, −0.463) px. The keyboard D + W gives (0.707, −0.707) and `d` = (0.707, −0.707) px.

### F2. Sub-steps and the flush

`L = |d|`  ·  `n = 0 if L = 0, else ceil(L / MAX_STEP)`  ·  `s = d / n`. Each sub-step moves x first, then y. With `W = FOOT_W`, `H = FOOT_H`, feet (fx, fy) and the box `[fx − W/2, fx + W/2] × [fy − H, fy]`:

| Move | Entering column or row | Flush position |
|---|---|---|
| +x | `k = ceil((fx' + W/2) / 16) − 1` | `fx = 16k − W/2` |
| −x | `j = floor((fx' − W/2) / 16)` | `fx = 16(j + 1) + W/2` |
| +y | `k = ceil(fy' / 16) − 1` | `fy = 16k` |
| −y | `j = floor((fy' − H) / 16)` | `fy = 16(j + 1) + H` |

(`fx'`, `fy'` are the trial positions; use floor and ceil, never truncation.)

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `d`, `L` | vec2, float | 0–6 px | F1 | The frame's displacement and its length |
| `MAX_STEP` | float px | 1–8, below `TILE` | data file | The longest sub-step |
| `n` | int | 0–2 at the defaults | calculated | Number of sub-steps |
| `fx'`, `fy'` | float | any | calculated | Trial feet position |
| `k`, `j` | int | −1 to 64 | calculated | The column or row entered (−1 and 64 are outside the map, so blocked) |

**Output Range:** the flush lies between the old and the trial position, and the result is never inside a blocked tile. **Why only the adjacent tile can block:** the box starts each sub-step unblocked, and a sub-step is shorter than a tile, so the leading edge enters at most one new column (or row); a blocked result therefore means that tile blocks, and the flush never needs to know which tile it was.
**Examples:** *flush on +x:* feet (121, 100), `d` = (6, 0), `n` = 2, `s` = (3, 0); the first sub-step gives `fx'` = 124, right edge 129, `k` = 8, and tile (8, 6) is solid, so `fx` = 128 − 5 = 123 (the fisher moved 2 px) and x takes no more movement this frame. *flush on −y:* feet y 88, step −3: `fy'` = 85, top 79, `j` = 4, so `fy` = 16 × 5 + 6 = 86. *Left map edge:* `fx` = 6, step −3: left edge −2, `j` = −1 (outside the map, blocked), `fx` = 5. *Right map edge:* `fx'` = 1022: edge 1027, `k` = 64, `fx` = 1019.

### F3. Foot box and spawn

`box = (fx − W/2, fy − H, W, H)`  ·  `spawn_feet = (16·tx + 8, 16·ty + 8)`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `fx`, `fy` | float px | x 5–1019, y 6–1024 at the defaults | state | The feet point (the foot box lies inside the map) |
| `W`, `H` | float px | 10, 6 | data file | The foot box size |
| `tx`, `ty` | int | 0–63 | Island | The `player_spawn` tile |

**Output Range:** the box fits inside the spawn tile when `W ≤ 16` and `H ≤ 8`, with margins of (16 − W)/2 = 3 px at each side, 2 px above and 8 px below.
**Example:** spawn tile (32, 32): feet (520, 520), box (515, 514, 10, 6); `rectTiles` gives x from floor(32.19) = 32 to ceil(32.81) − 1 = 32 and y from floor(32.1) = 32 to ceil(32.5) − 1 = 32, so only tile (32, 32) is tested.

### F4. Facing with hysteresis

Let `ax = |m.x|`, `ay = |m.y|`, `K = FACE_SWITCH`, with `m` from F1. If `m = (0, 0)` the facing is unchanged. If the facing is horizontal: it becomes `down` (m.y > 0) or `up` when `ay > ax × K`, otherwise `right` (m.x > 0) or `left`. If the facing is vertical: it becomes `right` (m.x > 0) or `left` when `ax > ay × K`, otherwise `down` (m.y > 0) or `up`. Both comparisons are strict, so an exact tie keeps the facing; in the "otherwise" branch the kept axis's component is never 0.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `m` | vec2 | length 0–1 | F1 | The intended direction |
| `K` | float | 1.0–1.75 | data file | The switch ratio |
| `facing` | enum | down, left, right, up | state | The result |

**Output Range:** at `K` = 1.25 the facing never switches within ±6.3° of the diagonal (38.7° to 51.3° from the x axis).
**Examples:** *keyboard D then W*, starting `down`: D gives (1, 0), so `right`; adding W gives (0.707, −0.707), and 0.707 > 0.884 is false, so it stays `right`. *W then D:* `up`, then (0.707, −0.707) stays `up`: the first key pressed wins, and releasing it hands the facing to the other key. *Joystick drift:* from `right`, (0.5, 0.7) switches to `down` because 0.7 > 0.625; (0.55, 0.65) stays `right` if it came from `right` (0.65 < 0.6875) and stays `down` if it came from `down` (0.55 < 0.8125).

### F5. Walk frame from distance

Each running frame, with `dist` the net distance the feet moved: if `dist > MOVED_EPS`: `acc += dist`, `steps = floor(acc / STRIDE)`, `acc −= steps × STRIDE`, `frame = (frame + steps) mod WALK_FRAMES`; otherwise `acc = 0` and `frame = 0` (Idle). The animation rate is speed divided by `STRIDE`.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `dist` | float px | 0–6 | calculated | Net distance moved this frame |
| `acc` | float px | 0 to `STRIDE` | state | The carry towards the next frame |
| `STRIDE` | float px | 6–12 | data file | Pixels per frame |
| `WALK_FRAMES` | int | 2–8 | art | Frames per facing |
| `MOVED_EPS` | float px | 0.0001–0.05 | data file | The threshold for "moved" |
| `frame` | int | 0 to `WALK_FRAMES − 1` | state | The walk frame |

**Output Range:** `steps` is 0 or 1 whenever `acc + dist < 2 × STRIDE`, which holds at the default speed and a 0.1 s frame (`dist` at most 6, `STRIDE` at least 6); at 72 px/s the worst frame is 7.2 px and `steps` can reach 2, which the formula handles correctly.
**Example:** at full speed (60 px/s) the rate is 7.5 frames per second and a four-frame cycle takes 0.533 s (32 px); at half speed 3.75 frames per second and 1.067 s. With `acc` = 7.5 and `dist` = 1: `steps` = 1, `acc` = 0.5, and the frame goes from 1 to 2.

### F6. Design-time numbers (checks, not runtime rules)

| Quantity | Expression | Value at 60 px/s |
|---|---|---|
| Island crossing (54 tiles) | 864 / `WALK_SPEED` | 14.4 s (Island's "about 15 s") |
| Full map width | 1024 / `WALK_SPEED` | 17.1 s |
| Nearest pool (`FIRST_ANCHOR_WALK_MAX`, 15 tiles) | 15 × 16 / `WALK_SPEED` | 4.0 s (10 tiles 2.7 s, 25 tiles 6.7 s) |
| Screen width / height | 180 / 60, 320 / 60 | 3.0 s / 5.3 s |
| Worst frame displacement | `WALK_SPEED × MAX_FRAME_DT` | 6 px |

`FIRST_ANCHOR_WALK_MAX` is a tile count (Island rule 10m, default 15), not a time. A path is never shorter than its tile count in steps, but diagonal walking and straight lines shorten the real walk and detours lengthen it. **No tunnelling:** a single unsubdivided step could skip a tile only if its length were at least `TILE` plus the box thickness (22 px on y, 26 px on x); the worst frame is 6 px, so tunnelling is impossible even without sub-steps (up to 220 px/s at a 0.1 s frame), and the sub-steps add a further margin. **One-tile gap:** along x it has 16 − 10 = 6 px of slack (± 3 px of alignment), along y 10 px.

**Pixel snapping.** The logic position is kept as unrounded floats and never rounded (at 0.4 px per frame a rounded position would never move). The renderer and the camera snap to whole pixels with one shared rule, and the draw order sorts by the unrounded `feet_y`. "Moved" is always compared with `MOVED_EPS`, never with equality.

## Edge Cases

**Input and frame time**
- **If `move` has a component that is not a number or infinite**: the fisher treats `move` as (0, 0) for that frame and does not move; the facing is unchanged.
- **If `move` is longer than 1**: it is scaled down to length 1 before use (F1), so the speed never exceeds `WALK_SPEED`.
- **If `move` is shorter than `MOVE_EPS`**: it counts as (0, 0): no movement, no facing change and no Walking frame.
- **If `world_dt` is 0, negative, not a number or infinite**: nothing changes that frame (a negative or invalid value is treated as 0); Scene Flow's clamp keeps it at most 0.1 s, and movement never uses its own frame time.
- **If the world stops running in the middle of a walk** (a menu opens, a duel starts): the fisher stops where it is, the pose and the animation carry are held, and nothing is lost; when the world runs again it continues from the same state.
- **If the input context changes while a direction is held**: the input system zeroes `move` (it clears held inputs on every context change), so the fisher stops at once and does not walk off when the world resumes.

**Collision**
- **If the fisher walks straight into a wall**: it stops flush against it and is Idle; the facing follows the direction pushed, so it faces the wall.
- **If the fisher walks diagonally into a wall**: it slides along the wall at the speed that the free axis gives (about 0.7 of the top speed for a 45° push), with no speed-up.
- **If both axes are blocked** (an inside corner): the fisher stands still and is Idle.
- **If the fisher walks head-on at a one-tile gap and its foot box overlaps the corner** (more than 3 px off-centre): it stops at the corner; there is no corner assistance in the MVP. At an angle it slides into the gap.
- **If a frame is long** (up to the clamped 0.1 s, 6 px at full speed, or longer if Scene Flow's clamp is raised): it is split into sub-steps no longer than `MAX_STEP`, so a wall is never skipped. In free space and along an unbroken wall the result equals walking the same distance in short frames; at the end of a wall or at a corner it can differ by up to one frame's displacement, because the distance left over on a blocked axis is discarded. This small frame-rate dependence is accepted.
- **If the foot box touches a tile edge exactly** (flush against a wall, or at the left or right map border): it is not blocked, because a rectangle that only touches does not overlap (Island F1); the fisher can walk away from the wall again.
- **If the foot box is already overlapping a non-walkable tile or the map border at the start of a running frame with `world_dt` above 0** (which the island's rules and the save's validation should make impossible): the fisher does not move that frame, whatever `move` is, reports the error `stuck` (subject `feet`) once, and again only after a frame start in which the box was free; it keeps its state and is never pushed out by guesswork. The check does not run on no-op or Frozen frames. A new game or a restart from the boot error screen places it at the spawn.
- **If the island is not Ready when the fisher would move** (not loaded, or Invalid): the fisher does not move, the facing and animation are left unchanged, and the error `island_not_ready` naming the island state is reported once for that period (again if the island becomes Ready and then not Ready again); no fallback map is used.
- **If the flush would put the fisher behind its start position on an axis**: it cannot, because the flush lies between the old and the trial position (F2).

**State, saving and spawning**
- **If a saved state has a coordinate that is not a number or infinite, a foot box outside the map or overlapping a wall, or a facing that is not one of the four**: `set_state` refuses it with `invalid_state` naming the problem, and the fisher is placed at the spawn (rule 10). This also covers a save made before the map was edited.
- **If a saved position puts the foot box exactly against a wall or the map border**: it is valid, because touching is not overlapping.
- **If the fisher returns from a duel**: its position, facing and animation are exactly as they were; it is never moved to a different tile, and Scene Flow's re-entry cooldown (not this system) prevents an instant new prompt.
- **If the spawn marker is missing**: the island is Invalid (Island rule 10e) and the game does not start, so this system never has to invent a spawn.

**Facing and animation**
- **If `move` is a perfect diagonal** (keyboard, two keys): the facing keeps its current axis; the first key pressed wins, and releasing it hands the facing to the other key.
- **If the stick is held still after a turn**: the facing stays; it changes only when the stick moves across the switch ratio (F4).
- **If the fisher taps a direction and stops** (a few pixels): the walk distance carried towards the next frame is reset when it becomes Idle, so a very short tap never animates; this is accepted.
- **If the fisher becomes Idle against a wall**: the animation returns to the first frame of its facing at once (a visible pop is accepted).
- **If the world is frozen during a walk**: the carry towards the next frame is kept, so the animation continues smoothly when the world resumes.

**The hat**
- **If the hat id is empty or unknown**: no hat is drawn and nothing is reported as an error; the fisher otherwise behaves normally.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Input & Touch Controls | Hard | The `move` vector each physics frame in the Overworld context | Designed (matches Input rule 1 and rule 8, which leave the speed scaling and the four facings to this GDD) |
| Island World & Collision | Hard | The rectangle collision query, the `player_spawn` marker, the tile size and the map bounds | Designed (matches Island rules 3 to 5 and 8, and F1) |
| Scene Flow & Transitions | Indirect | `world_running` and `world_dt`, supplied by the game loop; Scene Flow keeps the state across a duel | Designed (matches its Interactions row for this system) |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Pool Interaction & Entry | Hard | The feet point, the foot box and the facing | Not designed |
| Save & Load | Hard | `get_state` and `set_state` (feet x and y, facing) | Not designed |
| Camera & Portrait Viewport | Indirect | The feet point, passed in as the follow target, so the camera needs no dependency on this system | Not designed |
| Pool Spawner | Indirect | The position, passed in as an argument when pools must keep away from the fisher | Not designed |
| Inventory & Currency, Hats | Provisional | They set the id of the worn hat; this system only draws it | Not designed |

**Systems index.** `design/gdd/systems-index.md` already lists this system's dependencies (Input & Touch Controls, Island World & Collision) and lists Pool Interaction & Entry and Save & Load as dependents, so no row needs to change. Scene Flow is deliberately not listed as an upstream dependency: it supplies `world_running` and `world_dt` as arguments, as it does for the World Clock and the Pool Spawner. The Camera and the Pool Spawner receive the position as an argument for the same reason, so they need no dependency either. Because the downstream GDDs do not exist yet, their interfaces are **provisional**.

## Visual/Audio Requirements

- **The fisher sprite.** A small top-down character, about one tile wide and one and a half tiles tall, readable at the 180 × 320 internal resolution. It needs idle and four-frame walk cycles for each of four facings (`down`, `left`, `right`, `up`), 20 frames in all, plus a hat anchor point for each frame so the hat follows the head bob. The foot box (10 × 6 px) sits at the character's feet, centred under the body; the art is drawn so the feet are at the bottom edge of the foot box.
- **The Yellow Hat** is drawn on the head from the start, and is visible in all four facings and every walk frame. A different hat id replaces it with another sprite; an unknown id draws none.
- **Draw order.** The fisher is drawn behind tree canopies and roof cells while the feet are north of the object's baseline and in front of them otherwise (Island rule; at equality the fisher is in front). The renderer sorts by the unrounded feet y and snaps sprite and camera to whole pixels with one shared rule.
- **Placeholder art** is allowed until the art bible exists: a two-frame bob that shows the walk frame modulo 2.
- **Audio.** None is specified here. Footstep sounds, if wanted, are driven by the walk-frame changes and belong to a later audio pass.

`art-director` and `audio-director` were not consulted: Lean mode. Review manually before production. 📌 **Asset Spec** — the sprite requirements are defined; after the art bible is approved, `/asset-spec system:player-character-movement` can turn them into per-asset descriptions.

## Game Feel

Walking is the first thing the player does, so it has to feel direct and forgiving. Targets (checked in play, tuned in data):

- **Instant and snappy.** The fisher's speed follows the stick or the keys straight away, with no acceleration, inertia or sliding after letting go: it starts and stops on the frame the input does. This is the old-Zelda feel the brief asks for. A light push gives a slow, precise walk.
- **Never frustrating.** The fisher slides along coasts, fences and house walls instead of stopping dead, and cannot get stuck on a corner. A head-on walk into a one-tile gap stops at its corner when more than 3 px off-centre, and playtests must check that doors, piers and tree gaps are not annoying (Open Questions).
- **A pace that fits the screen.** 60 px/s crosses the 180 px screen width in 3 seconds and the island in about 15, and moves exactly one pixel per frame at 60 frames per second, so it looks clean in pixel art. The nearest pool is about 4 seconds from the start.
- **A steady facing.** The fisher does not flicker between facings on a keyboard diagonal or when a thumb drifts near the diagonal; the first key pressed wins.
- **The feet look right.** The walk frame advances with distance, so a slow walk animates slowly and the feet do not seem to slide; a very short tap does not animate.
- **Depth.** Walking behind tree canopies and roofs gives the island its depth; the switch happens at the object's baseline, with no flicker.

## UI Requirements

None of its own: this system has no screen, widget or prompt. The on-screen joystick and action button are drawn by the HUD and read by the input system, not by this system. No UX flag is raised.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/input-touch-controls.md` | Rule 1 (the `move` signal), rule 8 (this GDD decides speed scaling and the four facings), Formulas F1 and F4 (the joystick and keyboard vectors), and the clearing of held inputs on a context change | Reads |
| `design/gdd/island-world-collision.md` | Rules 3 to 5 (walkable ground, solid objects and overhangs, the rectangle collision query), rule 8 (`player_spawn`), the draw-order rule `overhang_in_front`, F1 (`blocked(rect)`, `tile_size`, `rectTiles`, `crossTime` with `WALK_SPEED`), rule 10m (`FIRST_ANCHOR_WALK_MAX`) | Reads |
| `design/gdd/scene-flow-transitions.md` | `world_running` and `world_dt` (F3, `MAX_FRAME_DT`), the state preserved across a duel, the Boot and BootError states, and its rule that a movement using its own delta would bypass the clamp | Reads |
| `design/gdd/systems-index.md` | Row 3 and the dependents of this system | Source |
| `PLAN.md` | §3.3 (the foot box, speed, facings and animation) | Source of the starter numbers |
| `design/game-brief.md` | The MVP list: walk the island | Source |

Registry entries owned by this system (added in the registry step): `walk_speed`, `foot_box_width` and `foot_box_height`, which Island's crossing time and spawn checks depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = gdUnit4 headless test, no scene (blocking); **[Integration]** = a test that runs this system together with the real Input, Island data or Scene Flow, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory); **[Visual/Feel]** = a screenshot of the running game retained in `production/qa/evidence/` plus lead sign-off (blocking). A parse check is not a run: the screenshot is taken from the launched game. The movement logic is tested without a scene. Each test injects a fake island (a hand-written walkability grid answering `blocked(rect)` by the real Island F1 rule: `rectTiles`, half-open edges, outside the map is blocked), a `move` vector and a `world_dt` for each frame, and the constants.

**Fixtures.** **DEFAULTS** = `WALK_SPEED` 60, `FOOT_W` 10, `FOOT_H` 6, `MAX_STEP` 4, `STRIDE` 8, `WALK_FRAMES` 4, `FACE_SWITCH` 1.25, `MOVE_EPS` 0.02, `MOVED_EPS` 0.001, with `TILE` 16 and Scene Flow's `MAX_FRAME_DT` 0.1 as context. **OPEN** = a 64 × 64 map, every tile walkable, `player_spawn` tile (32, 32). `OPEN + solid {...}` marks the listed tiles solid. **E-WALL** = OPEN with column 20 solid on every row. **GAP** = OPEN with row 8 solid on every column except column 10. `R` = 0.7071067811865476. A *tick* is `tick(move, world_running, world_dt)`; a bare "tick" or "RUN n" means `world_running` true and `world_dt` 1/60 unless stated. "Start (x, y, facing)" means a valid `set_state`. Every negative test starts from DEFAULTS or OPEN and changes only what the criterion names, written `DEFAULTS with FOOT_W = 13`.

**Test vocabulary** (names the tests use; the architecture ADR may rename them): `load_constants(table, TILE, max_frame_dt)` returns `ok`, `code`, `failures` and `warnings`; `tick(move, world_running, world_dt)`; `reset_to_spawn()`; `set_state(s)` returns `ok`, `code` and `subject`; `set_hat(id)`; `get_state()` returns `x`, `y` and `facing`; read-outs `feet()`, `foot_box()`, `facing()`, `mode()` (`frozen`, `idle` or `walking`), `anim()` (`frame` and `carry`), `hat_id()` and `hat_visible()`; `errors()` returns the reported error records (`code`, `subject`) since creation; `last_frame()` returns `m`, `d`, `n`, `s` and `dist`; and the pure functions `sanitise(move, move_eps)`, `sub_steps(L, MAX_STEP)` and `advance_walk(acc, frame, dist, STRIDE, WALK_FRAMES, MOVED_EPS)`. The fake island exposes `state` (Unloaded, Validating, Ready or Invalid), a mutable grid, a log of the rectangles queried and the real `overhang_in_front`. `anim().carry`, `last_frame()`, `errors()` and the query log are test seams for the lead programmer to provide.

**Codes.** The GDD names `invalid_state` (subjects `feet_x`, `feet_y`, `box_outside_map`, `box_blocked`, `facing`), `stuck` (subject `feet`), `island_not_ready`, `invalid_constants` (failure records `constant` and `rule`; rules `missing`, `not_numeric`, `walk_speed_positive`, `foot_w_range`, `foot_w_max`, `foot_h_range`, `max_step_range`, `stride_positive`, `walk_frames_min`, `walk_frames_whole`, `face_switch_min`, `move_eps_range`, `moved_eps_range`), `constants_invalid`, and the warnings `constant_range` and `cross_range`. One failure record is reported per broken rule.

**Tolerances.** Computed values are compared within 1e-9; flush positions, spawn positions and values read back unchanged are compared exactly; an expected position from an accumulated walk (AC-29) is compared within 1e-6. Expected values marked *derived* were computed by QA from the F2 table or the rules, not copied from a GDD example. Tie tests use exactly representable numbers (0.4 × 1.25 = 0.5 in IEEE doubles). Criteria marked *provisional* depend on a GDD, code or decision that does not exist yet and are reported as skipped, never passed vacuously.

**A. Loading and constants (Formulas: constants and the rules they satisfy)**
- **AC-01 [Unit]** Given DEFAULTS, when loaded, then `ok` is true, `failures` and `warnings` are empty, and each constant reads back exactly (60, 10, 6, 4, 8, 4, 1.25, 0.02, 0.001). Each single change to DEFAULTS at an end of the safe range also loads with `ok` true and no failures or warnings: `WALK_SPEED` 48 and 72; `FOOT_W` 8 and 12; `FOOT_H` 4 and 8; `MAX_STEP` 1 and 8; `STRIDE` 6 and 12; `WALK_FRAMES` 2 and 8; `FACE_SWITCH` 1.0 and 1.75; `MOVE_EPS` 0 and 0.1; `MOVED_EPS` 0.0001 and 0.05.
- **AC-02 [Unit]** Each of these changes to DEFAULTS returns `ok` false, code `invalid_constants`, and exactly one failure naming the constant and rule: `FOOT_W` 12.0000001 and 13 (`foot_w_max`); `FOOT_W` 0 and −1 (`foot_w_range`); `FOOT_H` 8.0000001 and 9 (`foot_h_range`); `FOOT_H` 0 and −1 (`foot_h_range`); `MAX_STEP` 0, −1, 16, 16.0000001 and 20 (`max_step_range`); `STRIDE` 0 and −1 (`stride_positive`); `WALK_FRAMES` 0 and −1 (`walk_frames_min`) and 2.5 (`walk_frames_whole`); `FACE_SWITCH` 0.9999999, 0.5 and 0 (`face_switch_min`); `WALK_SPEED` 0 and −1 (`walk_speed_positive`); `MOVE_EPS` −0.01 (`move_eps_range`); `MOVED_EPS` 0 and −1 (`moved_eps_range`). `FOOT_W` 16 and 20 break both `foot_w_range` (not below `TILE`) and `foot_w_max` and return two failures, both naming `FOOT_W`. Nothing is clamped or defaulted.
- **AC-03 [Unit]** For each of the nine constants in turn, DEFAULTS with it removed returns exactly one failure naming that constant with rule `missing`; DEFAULTS with it set to `null`, to the text `"60"`, to `true`, to NaN, to positive infinity, to negative infinity or to an empty list returns exactly one failure naming it with rule `not_numeric`. In every case `ok` is false with code `invalid_constants`.
- **AC-04 [Unit]** The constants are data, not literals. With `WALK_SPEED` 48 (valid), one tick of move (1, 0) gives dx 0.8. With `FOOT_W` 12 and `FOOT_H` 8, `foot_box()` at spawn is (514, 512, 12, 8). `MAX_STEP` 8 gives `sub_steps(6, 8)` = 1 and `MAX_STEP` 1 gives 6. With `STRIDE` 12, 30 ticks of (1, 0) end at `frame` 2 and `carry` 6.0. With `MOVE_EPS` 0.1, move (0.09, 0) does not move and (0.1, 0) moves d = 0.1 px per tick. A code-review item confirms the movement code holds no literal gameplay value (60, 10, 6, 4, 8, 1.25, 0.02, 0.001).
- **AC-05 [Unit]** A value that satisfies the rules but lies outside the safe range loads with `ok` true and exactly one `constant_range` warning naming the constant, and the fisher then moves normally: `WALK_SPEED` 40 and 100; `FOOT_W` 7; `FOOT_H` 3; `MAX_STEP` 0.5, 9 and 15.9999999; `STRIDE` 5 and 13; `WALK_FRAMES` 1 and 9; `FACE_SWITCH` 1.8; `MOVE_EPS` 0.11; `MOVED_EPS` 0.06 and 0.00005. `cross_range`: with `max_frame_dt` 0.25, `WALK_SPEED` 72 (18 ≥ 16) gives one `cross_range` warning, `WALK_SPEED` 60 (15) gives none; shipped values (60 and 0.1) give none.
- **AC-06 [Unit]** With two or more broken constants (for example `FOOT_H` 9 and `STRIDE` 0), `failures` lists every failure in the order of the constants table, `ok` is false, and a tick on that instance does not move the fisher and reports `constants_invalid` once; nothing runs on silently defaulted constants.
- **AC-07 [Config/Data]** Loading the shipped constants file gives `ok` true, empty `failures` and `warnings`, and values equal to DEFAULTS (advisory once the first tuning pass changes a value). *Provisional on the shipped map:* with it loaded, the foot box at `reset_to_spawn()` is not blocked and lies inside the `player_spawn` tile.

**B. Spawn and state (rules 1, 2, 10, 11; F3; States and Transitions)**
- **AC-08 [Unit]** Given OPEN and DEFAULTS, a new instance and `reset_to_spawn()` both give feet exactly (520, 520); `foot_box()` exactly (515, 514, 10, 6), inside the tile rectangle (512, 512, 16, 16) with margins 3 left, 3 right, 2 above and 8 below; facing `down`, mode idle, `frame` 0, `carry` 0, and `errors()` empty. Spawn tile (0, 0) gives feet (8, 8) and box (3, 2, 10, 6); tile (63, 63) gives feet (1016, 1016) and box (1011, 1010, 10, 6). With `FOOT_W` 12 and `FOOT_H` 8 at tile (32, 32) the box (514, 512, 12, 8) is inside the tile. After the fisher has walked, turned and animated (RUN 40 of (−1, 0) then 20 of (0, 1)), `reset_to_spawn()` returns exactly the state above, including facing `down`.
- **AC-09 [Unit]** `get_state()` has exactly the keys `x`, `y` and `facing` (spawn: 520, 520, `down`; after RUN 30 of (1, 0): 550, 520, `right`) and no `frame`, `mode` or `hat` key. Changing the returned value does not change the fisher, and the next call returns the original values. After every tick of a 60-tick mixed walk, `foot_box()` equals (x − 5, y − 6, 10, 6) and `feet()` equals (x, y).
- **AC-10 [Unit]** `set_state` accepts, returning `ok` true and then `get_state()` equal to the input exactly, each of: (520, 520, `up`) and each of the four facings; flush against the border: (5, 200, `left`), (1019, 200, `right`), (200, 6, `up`) and (200, 1024, `down`); flush against a wall: with `OPEN + solid {(8, 6)}`, (123, 100, `right`) (box right edge 128 touches); with `OPEN + solid {(2, 4)}`, (40, 86, `up`) (box top 80 touches). After each, the mode is idle with `frame` 0 and `carry` 0. Touching is not overlapping.
- **AC-11 [Unit]** From a fisher standing at (300, 300) facing `left`, each of these returns `ok` false with code `invalid_state` and the stated `subject`, and afterwards `get_state()` is exactly the spawn state (520, 520, `down`) with mode idle (`set_state` itself places the fisher at the spawn): `feet_x` or `feet_y` set to NaN, positive infinity, negative infinity, the text `"520"`, `null` or missing (subject `feet_x` or `feet_y`); a box outside the map (subject `box_outside_map`): (4.9999, 200), (1019.0001, 200), (200, 5.9999), (200, 1024.0001), (−10, 200) and (200, 2000); a box overlapping a wall (subject `box_blocked`): with `OPEN + solid {(8, 6)}`, (123.0001, 100), (125, 100) and (130, 100); with `OPEN + solid {(2, 4)}`, (40, 85.9999); and, with valid coordinates (520, 520), a facing of `north`, the empty string, `Up`, `DOWN`, `null`, the number 5, `true` or missing (subject `facing`). With several problems the first in the order `feet_x`, `feet_y`, `box_outside_map`, `box_blocked`, `facing` is named: (NaN, 5000, `north`) names `feet_x`; (200, 2000, `north`) names `box_outside_map`.
- **AC-12 [Unit]** The public methods are those of the test vocabulary. The only methods that change the state are `tick`, `set_state`, `reset_to_spawn` and `set_hat`. No `set_position`, `teleport`, `move_to`, `set_facing`, `push` or `knockback` exists. A code-review item confirms the file references no Inventory, stats, pool or fishing symbol, and that the foot box is the only thing sent to the island query.

**C. When it moves (rule 3; Edge Cases: input and frame time)**
- **AC-13 [Unit]** With OPEN, a fisher that has walked RUN 12 of (1, 0) (x 532, `frame` 1, `carry` 4.0) and then receives 120 ticks with `world_running` false: for each of the input pairs (move (1, 0), `world_dt` 1/60), ((0, −1), 0.1), ((0.7, 0.7), 0.05), ((NaN, NaN), 0.016) and ((0, 0), 0), `get_state()`, `anim()`, `facing()` and `foot_box()` are bit-identical to before, `mode()` is `frozen`, and `errors()` is unchanged. A positive `world_dt` while `world_running` is false does not move the fisher.
- **AC-14 [Unit]** A running frame whose `world_dt` is 0, −0.016, −0.1, NaN, positive infinity or negative infinity is a no-op frame: with move (1, 0), and again with (0, −1) from facing `down`, x, y, facing, mode, `frame` and `carry` are exactly unchanged and `errors()` is empty (a negative or invalid `world_dt` is treated as 0 and is not an error). `world_dt` 0.1 is accepted unchanged: move (1, 0) gives d = (6, 0), `n` 2, `s` (3, 0).
- **AC-15 [Unit]** After the walk in AC-13 and 100 frozen ticks, one running tick of (1, 0) at 1/60 gives x exactly 533.0 (no jump), `carry` 5.0, `frame` 1 and mode walking. The next running tick with move (0, 0) gives idle, `frame` 0 and `carry` 0 (the carry is kept while Frozen and reset on the first running frame without movement).
- **AC-16 [Unit]** Only the supplied `world_dt` drives time. 60 ticks of (1, 0) with `world_dt` 1/60, executed back to back in milliseconds of wall-clock time, move x by exactly 60.0 (within 1e-9), and 60 ticks with `world_dt` 1/30 move it by 120.0. A code-review item confirms the movement code reads no `delta`, `Time` or OS tick.
- **AC-17 [Unit]** Starting from `frame` 1 and `carry` 4.0 (AC-13), a running tick with move (1, 0) and `world_dt` 0 (a no-op frame) keeps `frame` 1, `carry` 4.0, the pose, the mode and the facing, even when `move` would turn the fisher (move (0, −1) from facing `right` leaves facing `right`); the same holds for a negative and an invalid `world_dt`. A tick with `world_dt` above 0 and move (0, 0) then gives idle, `frame` 0 and `carry` 0.

**D. Input handling (rules 4, 5; F1)**
- **AC-18 [Unit]** `sanitise(move, move_eps)` with `move_eps` 0.02 returns: (NaN, 0.5), (0.5, NaN), (inf, 0), (0, −inf) and (NaN, NaN) all (0, 0); a missing value, the text `"1"`, `null` and a vector of the wrong length (one or three components) all (0, 0); (3, 4) gives (0.6, 0.8) (the max-norm step divides by 4 to (0.75, 1.0), then the length step divides by 1.25); (1e200, 1e200) gives (R, R) and (1e308, −1e308) gives (R, −R) with no overflow and no error; (−5, 0) gives (−1, 0) and (1.0000001, 0) gives (1, 0); (1, 1) gives (R, R) and (0.9, 0.9) gives (R, R) (length step only); (0.3, 0.4) is unchanged; (0.02, 0) is unchanged (a length equal to `MOVE_EPS` is not below it); (0.019999, 0) and (0.01, 0.01) give (0, 0). With `move_eps` 0.1, (0.09, 0) gives (0, 0) and (0.1, 0) is unchanged; with `move_eps` 0, (0.0000001, 0) is unchanged. Through `tick` at 1/60: move (3, 4) from (520, 520) gives (520.6, 520.8), so |d| is 1.0 and not 1.25; a NaN or infinite move leaves position, facing and mode unchanged; |d| never exceeds 1 + 1e-9 for any of these vectors.
- **AC-19 [Unit]** GDD worked example: move (0.463, −0.463) at `world_dt` 1/60 gives `last_frame().m` (0.463, −0.463) (|m| 0.6548 within 1e-4), v (27.78, −27.78), speed 39.29 and d (0.463, −0.463), each within 1e-9, ending at feet (520.463, 519.537) (the GDD rounds these to 27.8 and 39.3; the test uses the exact values). Keyboard: move (R, −R) gives d (0.7071067812, −0.7071067812) with |d| = 1.0, so the speed is 60 px/s; move (1, 0), (0, −1), (−1, 0), (0, 1) and (R, R) each give |d| = 1.0 per tick, so the keyboard always walks at top speed.
- **AC-20 [Unit]** Speed is `WALK_SPEED × |move|`. Move (0.5, 0) gives d (0.5, 0) per tick and x = 550.0 after 60 ticks (half of the 60 px for (1, 0)). Move (0, 0.25) gives 15.0 px after 60 ticks.
- **AC-21 [Unit]** The speed does not depend on the ground type. A strip of walkable tiles with one tile each of grass, sand, road, planks, pier and shallow water (ids per Island rule 2), walked with (1, 0) over 96 ticks, gives dx = 1.0 (within 1e-9) on every tick on every type. A code-review item confirms the island query receives only a rectangle and returns walkability, so the movement code never sees a ground type.

**E. Collision (rule 6; F2; Edge Cases: collision)**
- **AC-22 [Unit]** `sub_steps(L, 4)`: 0 gives 0; 0.4 gives 1 and 4 gives 1; 4.0000001 gives 2, 6 gives 2 and 8 gives 2; 8.0000001 gives 3 and 22 gives 6. Also `sub_steps(6, 1)` gives 6 and `sub_steps(6, 8)` gives 1. Through `tick`: move (1, 0) at `world_dt` 0.1 gives `last_frame()` `n` 2 and `s` (3, 0); at 1/60 it gives `n` 1; move (0, 0) gives `n` 0. Every `L / n` is at most `MAX_STEP + 1e-9`.
- **AC-23 [Unit]** GDD example, flush on +x. Given `OPEN + solid {(8, 6)}` and start (121, 100, `right`), one tick of (1, 0) at `world_dt` 0.1 gives feet exactly (123, 100). The fisher moved 2 px (`last_frame().dist` 2.0), not 3 or 6, and y is exactly 100, so the leftover distance did not move onto the other axis. A second tick of (1, 0) at 1/60 leaves (123, 100) with `dist` 0: resting flush is not blocked, and it is Idle. After clearing tile (8, 6) in the fake grid, a tick of (1, 0) at 1/60 gives x = 124.0 exactly, so the discarded leftover was not carried to the next frame.
- **AC-24 [Unit]** One tick at `world_dt` 0.1 gives: GDD example, flush on −y: `OPEN + solid {(2, 4)}`, start (40, 88, `up`), move (0, −1) gives feet (40, 86) exactly; derived, flush on +y: `OPEN + solid {(2, 7)}`, start (40, 110, `down`), move (0, 1) gives (40, 112); derived, flush on −x: `OPEN + solid {(6, 6)}`, start (118, 100, `left`), move (−1, 0) gives (117, 100).
- **AC-25 [Unit]** On OPEN, one tick at `world_dt` 0.1: GDD left edge: start (6, 200, `left`), move (−1, 0) gives (5, 200); GDD right edge: start (1018, 200, `right`), move (1, 0) gives (1019, 200), and start (1019, 200) stays (1019, 200) with `dist` 0 and Idle (the trial position 1022 gives `k` = 64); derived top: start (200, 7, `up`), move (0, −1) gives (200, 6); derived bottom: start (200, 1023, `down`), move (0, 1) gives (200, 1024). No result raises `stuck` or any error.
- **AC-26 [Unit]** Straight into a wall, and an inside corner. Given E-WALL and start (300, 500, `down`), RUN 60 of (1, 0): x is 315.0 on tick 15 (box edge 320 touches column 20) and exactly (315, 500) on every tick from 16 to 60 (no creeping or jitter); from tick 16 on, mode is idle, facing is `right`, `frame` is 0 and `carry` is 0; ticks 1 to 15 are walking. With E-WALL plus row 31 solid on every column and start (315, 496, `right`) (a valid start), RUN 60 of (R, R) leaves exactly (315, 496), idle, facing `right`, `errors()` empty.
- **AC-27 [Unit]** Sliding along a wall. Given E-WALL and start (315, 500, `right`), RUN 60 of (R, R): x stays exactly 315 and y = 500 + 60R = 542.4264068712 (within 1e-9); each tick moves dy = 0.7071067812, which is 0.7071 of the speed a straight push gives and never 1.0 (no speed-up); mode is walking on every tick, facing stays `right`, and after 60 ticks `frame` is 1 and `carry` 2.4264068712. Also, with E-WALL, start (315, 500), RUN 60 of (R, −R) gives (315, 457.5735931288). With `OPEN + row 10 solid on every column` and start (500, 182, `up`) (flush: 16 × 11 + 6), RUN 60 of (R, −R) gives (542.4264068712, 182).
- **AC-28 [Unit]** One-tile gap, head-on. Given GAP and start (168 + off, 200, `up`), RUN 100 of (0, −1): off 0, +3 and −3 end at (168, 100), (171, 100) and (165, 100); they pass, and x is exactly unchanged (no sideways correction). Off +3.5 ends exactly at (171.5, 150) and off −3.5 at (164.5, 150), flush below row 8 (16 × 9 + 6); both are Idle and facing `up`. No corner assistance. Derived, along x: with column 20 solid except row 10 and start (200, 171 + off, `right`), RUN 150 of (1, 0): off 0, +5 and −5 end at (350, 171 + off), and off +5.5 and −5.5 end at (315, 176.5) and (315, 165.5).
- **AC-29 [Unit]** Diagonal approach slides into the gap (reference values from an independent simulation of rule 6 and F2). Given GAP, start (150, 160, `right`), RUN 60 of (R, −R). After the stated tick, feet are, within 1e-6: tick 15 (160.6066017178, 150.0); tick 21 (164.8492424049, 150.0); tick 22 (165.5563491861, 149.2928932188); tick 30 (171.0, 143.6360389693); tick 53 (171.0, 127.3725830020); tick 60 (175.9497474683, 122.4228355337). On no tick is the foot box blocked, and on every tick where the box overlaps rows 128 to 144, fx is at most 171.
- **AC-30 [Unit]** A long frame equals short frames where no corner is involved. One tick at `world_dt` 0.1 and six ticks at 1/60 end within 1e-9 of each other for move (1, 0), (0, −1), (R, R), (0.463, −0.463) and (−3, 4) on OPEN; the same holds for AC-23's straight run into a flat wall (both give 123) and for a slide along an unbroken wall (E-WALL from (315, 500) with (R, R): both give (315, 504.2426406871)). The long frame reports `n` 2 and each short frame `n` 1. Not asserted: corners and wall ends (AC-31).
- **AC-31 [Unit]** The blocked axis stays skipped for the rest of the frame, and the resulting frame-rate dependence at a wall's end is accepted. Given a wall of tiles (20, 0) to (20, 29) only and start (315, 484, `right`), one tick of (R, R) at `world_dt` 0.1 (`n` 2, `s` about (2.12, 2.12)) ends at x exactly 315 and y = 484 + 6R = 488.2426406871: in sub-step 1, x is blocked and flushed and y passes the end of the wall; in sub-step 2 the x axis is skipped although the wall no longer overlaps the box. Six ticks at 1/60 from the same start end at (317.1213203436, 488.2426406871); the test records this difference and does not require equality.
- **AC-32 [Unit]** Touching an edge is not blocked, and the fisher can walk away at once. One tick at 1/60 gives: from (123, 100) with `OPEN + solid {(8, 6)}`, move (−1, 0) gives (122, 100), and move (0, 1) gives (123, 101); from (5, 200) on OPEN, move (1, 0) gives (6, 200); from (1019, 200), move (−1, 0) gives (1018, 200); from (40, 86) with `OPEN + solid {(2, 4)}`, move (0, 1) gives (40, 87).
- **AC-33 [Unit, property]** The fisher is never inside a blocked tile. SMALL = a 12 × 12 map with about 25 percent of tiles solid, chosen by a fixed-seed generator written in the test, with three different fixed seeds. The start is the first walkable tile centre in row-major order. Run 5000 ticks with a fixed-seed sequence of directions, magnitudes 0 to 1.5 (including some NaN) and `world_dt` from {1/60, 1/30, 0.05, 0.1, 0}. After every tick: the island query on the foot box is false; the new x moved by at most |d.x| + 1e-9 in the direction of d.x or not at all, and likewise for y (the flush lies between the old and the trial position, never behind the start); the feet are within x 5 to 187 and y 6 to 192; `n × MAX_STEP` is at least L and L / n is at most `MAX_STEP + 1e-9`; `errors()` is empty. Repeat with `MAX_STEP` 8 and `WALK_SPEED` 72, and with `MAX_STEP` 1.
- **AC-34 [Unit]** `stuck`. Given OPEN at the spawn state with tile (32, 32) then made solid in the fake grid (the foot box now overlaps it), RUN 10 of (1, 0): feet stay exactly (520, 520), and `errors()` holds exactly one record with code `stuck` and subject `feet`; ticks 2 to 10 add none. The same happens with move (0, 0) (the check does not depend on `move`). No-op frames (`world_dt` 0) and ticks with `world_running` false add no `stuck`. After clearing the tile and one free frame (x moves by 1.0), making it solid again and ticking adds exactly one more `stuck` (two in total). The fisher is never pushed out.
- **AC-35 [Unit]** The island is not Ready. For each island state Unloaded, Validating and Invalid, RUN 10 of (1, 0): feet, facing and animation stay exactly as before, and `errors()` holds exactly one record with code `island_not_ready` naming the state; ticks 2 to 10 add none. When the island becomes Ready, the next tick moves x by 1.0; if it then becomes not Ready again, exactly one more `island_not_ready` is reported. `set_state` with a valid state while the island is not Ready returns `ok` false with code `island_not_ready` and changes nothing. No fallback map is used.
- **AC-36 [Unit]** No tunnelling. With a wall one tile thick (row 20 solid on every column, y 320 to 336), `WALK_SPEED` 72 and `world_dt` 0.1 (7.2 px per frame, `n` 2): from every start fy in {337, 337.5, …, 345}, RUN 10 of (0, −1) ends at fy 342 (flush, 336 + 6) and never below 336. With column 20 solid and starts fx in {300, …, 315}, RUN 10 of (1, 0) at 72 px/s ends at 315. The extreme case `WALK_SPEED` 220 at 0.1 s (22 px per frame, `n` 6, outside the safe range so a `constant_range` warning is expected) from fy 345 ends at 342.
- **AC-37 [Unit]** A `world_dt` above the usual clamp is walked in more sub-steps. With `world_dt` 0.5 at 60 px/s and move (1, 0) (d = 30 px, `n` 8, `s` (3.75, 0)): from OPEN start (500, 500) the fisher ends at (530, 500); with `OPEN + solid {(8, 6)}` and start (121, 100, `right`) it ends at (123, 100). No clamp is applied and no error is reported.

**F. Facing (rule 7; F4)**
- **AC-38 [Unit]** Facing transitions, from start (520, 520, facing) with a tick at 1/60 per input. Keyboard from `down`: D gives `right`; then (R, −R) stays `right` (0.7071 > 0.8839 is false); then W alone (0, −1) gives `up`. W gives `up`; then (R, −R) stays `up`; then D alone gives `right`. From each of the four facings, move (1, 0), (−1, 0), (0, 1) and (0, −1) gives `right`, `left`, `down` and `up` (16 cases). From each facing, the diagonals keep the axis and take the sign of that axis's component (derived from F4): from `down` or `up`: (R, R) gives `down`, (R, −R) gives `up`, (−R, R) gives `down`, (−R, −R) gives `up`; from `left` or `right`: (R, R) gives `right`, (−R, R) gives `left`, (R, −R) gives `right`, (−R, −R) gives `left`.
- **AC-39 [Unit]** Joystick drift and ties. From `right`: (0.5, 0.7) gives `down` (0.7 > 0.625); (0.55, 0.65) stays `right` (0.65 < 0.6875). From `down`: (0.55, 0.65) stays `down` (0.55 < 0.8125). After (0.5, 0.7) gives `down`, (0.55, 0.65) stays `down`. From `down`: (0.7, 0.5) gives `right` (0.7 > 0.625). Mirrored: from `left`, (−0.5, −0.7) gives `up` and (−0.55, −0.65) stays `left`. Exact ties keep the facing: (0.4, 0.5) from `right` stays `right`; (0.5, 0.4) from `down` stays `down`. With `FACE_SWITCH` 1.0, (0.5, 0.5) from `right` stays `right` and from `down` stays `down`.
- **AC-40 [Unit]** A zero move keeps the facing and the position. From each of the four facings, move (0, 0), (0.01, 0.01), (0.019999, 0), (NaN, 1), (0, inf) and (inf, inf) leave `facing()` and feet unchanged, with mode idle.
- **AC-41 [Unit]** The facing follows the intention while blocked. Given E-WALL and start (315, 500, `down`), a tick of (1, 0) gives facing `right` with feet exactly (315, 500) and mode idle. With the row-10 wall and start (500, 182, `right`), a tick of (0, −1) gives facing `up` and the position unchanged. During the slide of AC-27 the facing stays `right`.
- **AC-42 [Unit]** The dead band. With `FACE_SWITCH` 1.25 and move (0.9 cos t, 0.9 sin t), where t is the angle from the x axis towards +y: from `right`, t = 51.0 degrees stays `right` and t = 51.5 gives `down`; from `down`, t = 39.0 stays `down` and t = 38.5 gives `right`; each case mirrored into the other three quadrants gives the mirrored facing. With `FACE_SWITCH` 1.75, (0.5, 0.85) from `right` stays `right` and (0.5, 0.88) gives `down`. Flicker: from `right`, eight alternating ticks (0.5, 0.51), (0.51, 0.5), … give `down, right, down, right, down, right, down, right` with `FACE_SWITCH` 1.0 and eight times `right` with 1.25.

**G. Animation (rule 8; F5)**
- **AC-43 [Unit]** `advance_walk(acc, frame, dist, …)` with `STRIDE` 8, `WALK_FRAMES` 4 and `MOVED_EPS` 0.001, results as (acc, frame): (7.5, 1, 1) gives (0.5, 2) (the GDD example); (0, 0, 8) gives (0, 1); (0, 3, 8) gives (0, 0), the wrap; (0, 0, 7.9999) gives (7.9999, 0); (3, 0, 6) gives (1, 1); (7.9, 0, 6) gives (5.9, 1); (5, 2, 0) gives (0, 0), and (5, 2, 0.001) gives (0, 0) (not greater than `MOVED_EPS`); (5, 2, 0.0010001) gives (5.0010001, 2). With `STRIDE` 2: (0, 0, 6) gives (0, 3) and (0, 0, 5) gives (1, 2). With `WALK_FRAMES` 2: (0, 1, 8) gives (0, 0). With `WALK_FRAMES` 1: (0, 0, 40) gives (0, 0). With `WALK_FRAMES` 8: (0, 7, 8) gives (0, 0).
- **AC-44 [Unit]** The animation rate. On OPEN, 60 ticks of (1, 0) at 1/60 (60 px): `frame` changes 7 times, ends at `frame` 3 with `carry` 4.0 (7.5 frames per second). 60 ticks of (0.5, 0) (30 px): `frame` changes 3 times, ends at `frame` 3 with `carry` 6.0 (3.75 frames per second). 33 ticks of (1, 0) end at `frame` 0 with `carry` 1.0, and 66 ticks of (0.5, 0) do the same (one full four-frame cycle of 32 px plus 1 px).
- **AC-45 [Unit]** Idle resets, and a short tap never animates. Idle at rest shows `frame` 0 for each of the four facings. After RUN 12 of (1, 0) (`frame` 1, `carry` 4.0), one tick with move (0, 0) gives idle, `frame` 0, `carry` 0. A tap of RUN 7 of (1, 0) (7 px) never leaves `frame` 0 (`carry` reaches 7.0); the next tick with (0, 0) gives idle and `carry` 0.
- **AC-46 [Unit]** Walking only when the net distance is more than `MOVED_EPS`. Move (1, 0) with `world_dt` 1.5e-5 (d = 0.0009) moves x to 520.0009 (the position still advances, unrounded) but gives mode idle, `frame` 0, `carry` 0; with `world_dt` 0.0011/60 (d = 0.0011) it gives mode walking and `carry` 0.0011. With `MOVED_EPS` 0.05, d = 0.04 is idle and d = 0.06 is walking. The flush frame of AC-23 reports `last_frame().dist` 2.0 (the net distance, not the sub-step 3 or the unflushed 6), mode walking, `frame` 0 and `carry` 2.0; the next frame (`dist` 0) is idle with `carry` 0. In AC-26, tick 15 is walking and every tick from 16 is idle with `frame` 0. During the slide of AC-27 each frame's `dist` is 0.7071067812 and mode is walking. With the placeholder two-frame bob, the shown frame is `frame` modulo 2.
- **AC-47 [Visual/Feel]** Retained screenshots from the running game: a contact sheet of idle (frame 0) and the walk frames 0 to 3 for each of the four facings, saved as `production/qa/evidence/player-walk-sheet-[date].png`, plus a screenshot of the held pose after a freeze (a menu open mid-step). Lead sign-off. With placeholder art the sheet shows that the right frame index is drawn per facing, not final art quality; it is verified against rule 8 only.

**H. Design numbers (F6, checks and not runtime rules)**
- **AC-48 [Config/Data]** Computed in the test from the shipped constants and Island's 54-tile span, each within 1e-9 of the exact quotient: island crossing 864 / `WALK_SPEED` = 14.4 s; map width 1024 / 60 = 17.0667 s; 15 tiles 240 / 60 = 4.0 s; 10 tiles 2.6667 s; 25 tiles 6.6667 s; screen 180 / 60 = 3.0 s and 320 / 60 = 5.3333 s; worst frame `WALK_SPEED` × 0.1 = 6.0 px; one four-frame cycle 32 / 60 = 0.5333 s (1.0667 s at half speed); the one-tile gap slack along x 16 − `FOOT_W` = 6 px and along y 16 − `FOOT_H` = 10 px; the no-tunnelling thresholds `TILE` + `FOOT_H` = 22 px (y) and `TILE` + `FOOT_W` = 26 px (x); and the worst frame 6 is less than 22.
- **AC-49 [Config/Data]** The cross-check with Scene Flow: the shipped `WALK_SPEED` times Scene Flow's shipped `MAX_FRAME_DT` is below `TILE` (60 × 0.1 = 6 < 16 passes, no `cross_range` warning). Informational: at `WALK_SPEED` 72 with `MAX_FRAME_DT` 0.25 the product is 18 and the warning is raised (AC-05).

**I. Draw order and the hat (rules 2, 9; Pixel snapping)**
- **AC-50 [Integration]** The fisher's draw-order key is the unrounded feet y. With the real Island rule `overhang_in_front(feet_y, baseline_y)` (Island AC-13), `feet_y` equals the feet y exactly (95.6 stays 95.6, not 96). For a tree trunk on tile (5, 5), baseline 96: `feet_y` 95.6 and 95.99 give true (the canopy is in front, the fisher behind it); `feet_y` 96.0 and 96.4 give false (the fisher is drawn over, so equality draws the fisher over); a fisher flush south of the trunk (start (88, 110, `up`) with `OPEN + solid {(5, 5)}`, RUN 20 of (0, −1)) ends at y exactly 102 and gets false. For a house with baseline 192: `feet_y` 191.5 gives true and 192 gives false.
- **AC-51 [Unit]** The hat. After `set_hat("")`, `set_hat("no_such_hat")` and `set_hat(null)`, `hat_visible()` is false, `errors()` is empty, and the fisher behaves normally. A 60-tick walk with and without a hat ends at identical feet, facing and animation, so the hat has no effect on movement. At a new game and after `reset_to_spawn()`, `hat_id()` is `yellow_hat`. Which other ids count as known is the equipment owner's table (provisional on Inventory & Currency and Hats).
- **AC-52 [Visual/Feel]** Retained screenshots: the Yellow Hat drawn on the fisher facing each of the four directions and in one walk frame each (`production/qa/evidence/player-hat-[facing]-[date].png`), and a fisher with an empty hat id and no hat drawn. Lead sign-off.
- **AC-53 [Visual/Feel]** Retained screenshots with a canopy of a tree whose baseline is y 96 and the fisher behind it at `feet_y` 95.6, and in front of it at `feet_y` 96.4 (`production/qa/evidence/player-canopy-behind-[date].png` and `player-canopy-front-[date].png`). Lead sign-off.

**J. Determinism and pixel snapping**
- **AC-54 [Unit]** Determinism. A scripted 600-tick input (every vector and `world_dt` class used above, with frozen frames mixed in) run on two fresh instances gives, after every tick, an identical `get_state()`, `anim()` and `errors()` (exact equality, not a tolerance). Running it, calling `reset_to_spawn()` and running it again gives the same final state. Ticking two instances interleaved gives the same result as ticking each alone.
- **AC-55 [Unit]** The logic position is never rounded. Move (0.4, 0) at 1/60 (d = 0.4): after tick 1, `get_state().x` is 520.4 (within 1e-9), never 520 or 521. After 25 ticks x is 530.0 and mode was walking on every tick; `carry` is 2.0 and `frame` 1 after those 25 ticks (10 px is one step of 8).

**K. Cross-system contracts (provisional until the other system exists)**
- **AC-56 [Integration, provisional on the Camera GDD]** The follow target equals the feet point exactly each frame (unrounded). Rounding to whole pixels is done by the shared renderer and camera rule, not by this system.
- **AC-57 [Integration, provisional on the Pool Interaction and Pool Spawner GDDs]** Pool Interaction reads the feet point, `foot_box()` and facing without being able to change them, and a spy shows no write. The Pool Spawner receives the position as an argument, and its code holds no reference to this system.
- **AC-58 [Integration, provisional on Save & Load]** A round trip through the save fixture: `get_state()`, save, a fresh instance and `set_state` give an identical x, y and facing. Each refusal case of AC-11 (including a save made before the map was edited so that the box now overlaps a wall) returns `invalid_state` and places the fisher at the spawn. The save holds no animation or hat key.
- **AC-59 [Integration, provisional until Scene Flow code exists]** With the real Scene Flow flags: walk 20 ticks, enter a duel (`world_running` false, `world_dt` 0) for 600 frames, return. Position, facing, `frame` and `carry` after the return are bit-identical to just before the duel, and the first running frame continues from the same state with no jump. The fisher is never on a different tile; the re-entry cooldown is Scene Flow's job, not this system's.
- **AC-60 [Integration, provisional until Input code exists]** With the real Input: hold W in the Overworld, so `move` is (0, −1) and the fisher walks. Change the context to Modal: the published `move` is (0, 0) on that frame and stays zero. Return to the Overworld with W still held: `move` stays (0, 0) until W is released and pressed again (Input clears held inputs on every context change), so after 60 running ticks the fisher has not moved from where it stopped. After releasing and pressing W again, it walks.

**Provisional coverage.** AC-56 to AC-60, the shipped-map half of AC-07 and the equipment half of AC-51 are skipped until their GDDs or code exist. **Not testable as written:** any "feels good" walking quality (Game Feel is judged in play); the walk animation look beyond rule 8 (AC-47 tests the frame index only); frame-rate independence at corners and wall ends (AC-31 records the accepted difference).

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition must wait for this system's constants (`invalid_constants` ends boot in BootError) as well as the map, Fish & Pool Data and Lures; one amendment can cover all of them | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | Island's F1 still calls `WALK_SPEED` "not yet designed" and its example uses a foot box 8 px wide; it should cite this GDD (60 px/s, 10 × 6) | Island GDD amendment | With the next Island edit |
| 3 | Scene Flow's test AC-56 (`WALK_SPEED × MAX_FRAME_DT` below `TILE`) can fail at the far ends of both safe ranges (72 × 0.25 = 18); this system warns (`cross_range`) and its own sub-steps prevent tunnelling, so decide whether Scene Flow keeps the rule or the ranges are narrowed | Scene Flow and this GDD | When either is tuned |
| 4 | **Corner assistance.** There is none in the MVP: a head-on walk into a one-tile gap stops at the corner when more than 3 px off-centre (5 px along y). Playtest piers, tree gaps and fences with the joystick; add a small nudge toward the gap centre if it annoys | Playtest, then this GDD | After the first playable |
| 5 | The equipment owner needs a `set_hat(id)` interface and a table of known hat ids; `yellow_hat` is the starting id | Inventory & Currency and Hats GDDs | When they are designed |
| 6 | The Camera follows the unrounded feet point and, with the renderer, snaps to whole pixels by one shared rule; the Camera GDD must state it | Camera & Portrait Viewport GDD | When it is designed |
| 7 | Whether the prompt for a pool needs the fisher to face it, or only to be near it (the distance rule and the shore tile belong to Pool Interaction & Entry); this GDD only exposes the feet point, foot box and facing | Pool Interaction & Entry GDD | When it is designed |
| 8 | The fisher's art: 20 frames, a hat anchor per frame, and the sprite size; placeholder until the art bible exists | Art bible, then this GDD | When the art bible exists |
| 9 | How the movement is built in the engine (the island's own rectangle query, as designed, or `CharacterBody2D`), which tick it runs in, and the test seams (`last_frame`, `errors`, the query log) | ADR (`/architecture-decision`) | Architecture phase |
| 10 | The frame-rate dependence at the end of a wall or at a corner (a long frame can end up to one frame's displacement from short frames) is accepted; revisit if it is visible | Playtest | After the first playable |
| 11 | There is no automatic recovery from `stuck`; it should be impossible by the island's rules and the save's validation, so revisit only if it ever shows in play | This GDD (later pass) | If it occurs |
| 12 | A run or sprint, terrain speed changes and footstep audio were left out of the MVP on purpose (the user chose the same speed on every ground type) | Design | After play testing |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the constants table under Formulas lists every knob with its safe range, and what breaks outside it.
