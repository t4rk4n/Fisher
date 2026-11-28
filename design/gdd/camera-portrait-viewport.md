# Camera & Portrait Viewport

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None defined (no pillars file; designed from the game brief and PLAN.md)

## Summary

Camera & Portrait Viewport decides what part of the game the player sees and how big it is. The game is always a fixed 9:16 view of 180 × 320 pixels, scaled up to the largest size that fits any phone or window with crisp pixels and plain bars around it. On the island, a follow camera keeps the fisher a little above the middle of the view, easing after them with a short lag and never showing anything outside the map. It also defines the one whole-pixel rule that keeps the world and the fisher from shimmering, and tells the input, the HUD and the pool spawner how big and where the view is.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Island World & Collision`

## Overview

Camera & Portrait Viewport decides what part of the game the player sees and how big it is on the screen. The game is always drawn in a fixed portrait view of 180 × 320 pixels (9:16), so a phone held upright, a tall phone and a desktop window all show exactly the same amount of world; the view is scaled up as far as it fits, centred, with plain bars at the sides or top and bottom, and crisp pixels. On the island a follow camera keeps the fisher near the middle of that view, easing after them with a short lag and never showing anything outside the map. The fighting view is the same portrait view, fixed in place. This system owns the scaling and layout of the game area, the camera's position, and the one rule for snapping drawing to whole pixels; it tells the input system and the HUD how big the game area is, and tells the Pool Spawner which part of the map is on screen. It decides nothing about what is in the world: the island owns the map, the player owns the fisher, and the screens own their content.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. Two jobs.** (a) The **portrait viewport**: the fixed-size game area and how it is scaled and placed on the display. (b) The **follow camera** on the island: which 180 × 320 part of the map is shown. Everything else about the screen (the HUD, the touch controls, the wipe) is drawn by other systems inside the game area this system defines.

**2. The game area.** The game is always laid out in a logical view of exactly `VIEW_W × VIEW_H` internal pixels (180 × 320, a ratio of exactly 9:16). Nothing of the world is ever drawn outside this view, and no device shows more or less of it: the view is the same on every screen. One internal pixel is one world pixel (one tile is 16 internal pixels, so the view is 11.25 × 20 tiles).

**3. Scaling to the display.** The system is given the **available area** in CSS pixels: the width and height of the browser's usable client area, less any safe-area inset the platform reports (for a notch or a rounded corner), together with the position of its top-left corner in client coordinates (zero without insets). The whole display outside the game area, including the inset regions, is filled with the bar colour by this system. Positions everywhere (the game area's origin and the touch positions) are in the same client coordinates. The view is scaled by one uniform factor, the largest that fits: `scale = min(available width / 180, available height / 320)`. Any real value is allowed (the scale is not rounded to a whole number), so the game is as large as the screen allows. The scaled view, the **game area**, is `180 × scale` by `320 × scale` CSS pixels and is centred in the available area; the rest is a plain bar colour (pillarbox bars at the sides or letterbox bars at top and bottom). The game area is never stretched out of ratio and never crops the view.

**4. Crisp pixels.** The game area is drawn with nearest-neighbour filtering, never smoothed. At a scale that is not a whole number some internal pixel columns or rows are one device pixel wider than their neighbours; this is accepted (the user chose largest-size over perfectly even pixels). Evenness is judged in device pixels (`scale` times the device pixel ratio): on a phone at a device scale of 4 to 6.5 the difference is 25% to 17%; at a device scale below 2 (desktop at the ratio 1 and a small window) it is more visible. A device scale below `SCALE_WARN_DEVICE` (2) only produces a debug warning (`scale_low`, logged when the layout changes into that condition, not every frame): the full view is still drawn at the computed scale, never cropped. The layout takes the device pixel ratio as an optional input (1 when absent) only to evaluate this warning; the scale itself is in CSS pixels. The plain bar colour is a placeholder black until the art bible sets it.

**5. Resize, rotation and invalid sizes.** The layout is recomputed whenever the available area changes (window resize, orientation change, browser toolbar showing or hiding). The game area stays portrait 9:16 in every case: a landscape window gets pillarbox bars and a small game area, and there is no rotate prompt in the MVP. An available area is **valid** when its width and height are finite numbers of at least `MIN_AREA_PX` (1). An invalid area (for example a minimised window) is ignored and the previous layout is kept; if there is no previous layout yet (the very first one), no game area is published, the input system and the screens are told there is none, and the layout is tried again on the next size change. Recomputing the layout never changes the world, the camera or the fisher.

**6. What the others are told.** The system publishes the **game area** (its origin and size in CSS pixels and the `scale`). The input system uses the game area's width as its `W` and height as its `H` (so `H = W × 16 / 9`); the HUD and the screens anchor inside it. A conversion from a CSS-pixel position to an internal-pixel position, `(position − origin) / scale`, is provided, and a position outside the game area (on the bars) converts to a value outside 0 to 180 or 0 to 320, never clamped.

**7. The follow camera.** The island scene has a camera that tracks the fisher. It is described by a **camera position** `cam`: the map-pixel position of the top-left of the view, which is a pair of unrounded floating-point numbers. The view is the rectangle of `VIEW_W × VIEW_H` map pixels with its top-left at `cam`. The camera does not aim at the exact middle: the fisher's feet point is held at a fixed place on the screen, `FOLLOW_ANCHOR_X` of the width (0.5) and `FOLLOW_ANCHOR_Y` of the height (0.40), a little above the centre so more of the world ahead of a fisher walking north is visible above the thumbs, so the **target** is `feet − (VIEW_W × FOLLOW_ANCHOR_X, VIEW_H × FOLLOW_ANCHOR_Y)`. The vertical anchor is 0.40: the thumbs cover about the bottom 60% of a phone screen (the joystick zone starts at 40% of the height), so at 0.40 the fisher stands on the edge of that zone with the body above it. The value is a tuning default to be confirmed on a real phone (0.40 to 0.45).

**8. Smooth follow.** Each running frame the camera eases towards the target: it covers a fraction `1 − exp(−world_dt / FOLLOW_TAU)` of the remaining distance on each axis, so the movement is independent of the frame rate, never overshoots, and slows down as it arrives. While the fisher walks steadily the camera trails by a small, nearly constant distance (about `speed × FOLLOW_TAU`: 5.5 px at full speed and 60 frames per second, 3.5 px at 10 frames per second, never more than 6). On each axis, when the remaining distance is less than `CAMERA_SETTLE_EPS` (0.01 px) the camera sets itself exactly on the target, so a camera at rest is always exactly on its target. It uses only the published `world_dt`: a frame whose `world_dt` is 0, negative or not a finite number changes nothing, and while the world is not running (a menu, a transition, a duel) the camera holds exactly where it was.

**9. Clamping to the map.** The target is clamped so the whole view stays inside the map: `cam.x` from 0 to `map width in pixels − VIEW_W` and `cam.y` from 0 to `map height in pixels − VIEW_H` (the map is 1024 × 1024). The camera is always between two clamped values, so it stays inside the map; the clamp is applied again after every update only to remove floating-point error. The deep-water border of the map may be shown right up to the edge, and no further inset is applied (this answers Island's Open Question 5). The clamp **does bind**: the fisher can walk to about 37 to 987 px in x and 38 to 992 px in y, but the camera holds still beyond 90 or 934 px in x and beyond 128 or 832 px in y, so near the north and south coasts the fisher stands lower or higher on the screen than the anchor (at the south edge at about 0.90 of the height, inside the thumb zone). If a map were smaller than the view on an axis, the camera is placed so the map is centred on that axis and the rest of the view shows the bar colour; the shipped 1024 × 1024 map never does.

**10. Jumping to the target.** The camera has no lag when the fisher is placed rather than walked: `snap_to_target` puts the camera exactly on the clamped target, and is called when the island scene starts, after a new game or a restart, and after the fisher's position is loaded or reset. `snap_to_target` works in any state, including Held (a game loaded or reset from the pause menu), and is not blocked by a `world_dt` of 0. As a safeguard, on a running frame the camera also jumps to the clamped target whenever its straight-line distance to it is more than `SNAP_DIST` (200 px, compared as squares, strictly greater), so a missed call or an unexpected teleport never causes a long glide.

**11. One rule for whole pixels.** The camera position is kept as unrounded floats. For drawing, everything that is placed on the map is drawn at `round_half_up(world position) − round_half_up(cam)` per axis, where `round_half_up(v) = floor(v + 0.5)`: the **same** rounding is used for the camera and for every sprite, so the camera and the things in the world never move against each other by a pixel. Tiles sit on whole pixels already. The fisher's and the pools' logic positions are never rounded (Player rule 12 and Formulas); the draw order sorts by the unrounded feet y. `round_half_up` is `floor(v + 0.5)`, not the engine's `round()`, which rounds half away from zero (the two differ only for negative values). Things that are not on the map (the HUD, prompts and the wipe) are placed at whole internal positions with no camera; a prompt that hangs over a pool or the fisher uses the map rule above; the fight view uses the same formula with `cam` = 0.

**12. The fight view.** The fishing duel is drawn in the same 180 × 320 game area with the same scaling, centring, nearest-neighbour filtering and whole-pixel rule, but it has no follow or clamp: its view is fixed. This system lays out the area for it and does nothing else for it.

**13. What it exposes.** The `view_rect` (the map rectangle currently shown: `cam` rounded as in rule 11, 180 wide and 320 high) for the Pool Spawner, which keeps new pools out of view (it adds its own margin); the camera position for the renderer; the game area, the scale and the CSS-to-internal conversion (rule 6). The fisher's feet point is passed in as an argument each frame, so the camera has no dependency on the Player system. While the camera is Unplaced there is no view: asking for the `view_rect`, or using `point_in_view` or `rect_intersects_view`, is an error (`not_placed`), not an empty or whole-map answer. A margin that is negative or not finite, or a point or rectangle with a non-finite value, is the error `invalid_argument`. A non-finite feet point is ignored for that frame, in `snap_to_target` as well as on a running frame (the camera is unchanged and the error `invalid_feet` is reported once for a run of invalid frames); a finite feet point outside the map is used as given and the clamp handles it. `snap_to_target` with the island not Ready is refused with `island_not_ready`; from Unplaced it makes the camera Following when the world is running and Held when it is not.

**14. Order within a frame.** The camera updates in the same physics frame, after the fisher has moved (the fisher's sub-steps and wall resolution are finished) and before drawing, using the fisher's final feet point, so the view is never a frame behind the fisher. (If the camera ran before the fisher moved, the lag would be 1 px larger at 60 frames per second.) The wiring is an architecture decision.

**15. What it does not do.** No zoom, no screen shake, no look-ahead, no cinematic moves, no drawing of the HUD, the touch controls, the day and night tint or the transition wipe, and no change of the 9:16 ratio for any device.

### States and Transitions

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Unplaced | No island and no target yet; there is no island view (the boot and error screens still use the game area) | Game start, or the island scene is unloaded | `snap_to_target` is called with the island Ready |
| Following | The island is shown and the camera eases to the target | `snap_to_target`, or `world_running` becoming true while placed | `world_running` becomes false (to Held), or the island scene is unloaded (to Unplaced) |
| Held | The island is placed but the world is not running (a menu or picker is open, a transition is playing, or a duel is in progress); the camera does not move | `world_running` becomes false | `world_running` becomes true; `snap_to_target` still works and stays Held |

The **layout** (rules 2 to 6) has no states: it is recomputed on every change of the available area, in every state. During a duel the island scene is kept, so the camera stays Held and unchanged, and the fight view is fixed at `cam` = 0 (rule 12).

### Interactions with Other Systems

All interfaces are **provisional** until the other GDDs exist, except those with Island, Player, Scene Flow and Input, which are designed.

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Island World & Collision | Reads | The map size in pixels, for clamping | Island defines the queries |
| Player Character & Movement | Is given | The feet point each frame, as an argument | Player defines the state |
| Scene Flow & Transitions | Reads | `world_running` and `world_dt` each frame; the wipe is drawn over the game area by Scene Flow | Scene Flow defines the flags |
| Input & Touch Controls | Is read by | The game area width and height as `W` and `H` (CSS pixels); the CSS-to-internal conversion | This system defines the layout |
| HUD & Interaction Prompt, the screens | Are read by | The game area and the scale, to anchor and size what they draw | This system defines the layout; they own their content |
| Pool Spawner | Is read by | The `view_rect`, so new pools are kept off screen | This system defines the rectangle; the spawner owns the margin and the rule |
| Fishing Duel | Is used by | The same scaled, centred game area with no follow | This system lays it out |
| Island renderer and sprites | Are read by | The camera position and the shared rounding rule | This system defines the rule |

> **→ becomes an ADR**: how the scaling is done in the engine (the project's stretch mode, a `Camera2D` with smoothing and limits, or the camera written as designed here), how the browser's usable area and safe-area insets reach the game, and how touch coordinates are converted to CSS pixels (Input Open Question 2). The engine reference gives only the new-project stretch defaults and nothing on 2D camera smoothing, limits or web scaling, so this GDD specifies the behaviour independently of the engine.

## Formulas

Notation: `R(v) = floor(v + 0.5)` (round half up). `VIEW = (VIEW_W, VIEW_H) = (180, 320)`. `cam` is the map-pixel position of the view's top-left. "Calculated" means calculated by this system. Tuning constants are data, not code, and are checked when they load.

**Constants owned here**

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `VIEW_W`, `VIEW_H` | 180, 320 | fixed whole numbers | data file | Art, tiles and every screen assume them; the ratio must be exactly 9:16 |
| `FOLLOW_ANCHOR_X` | 0.5 | 0.4–0.6 | data file | Off-centre feels wrong; at 0 or 1 the fisher is on the edge |
| `FOLLOW_ANCHOR_Y` | 0.40 | 0.30–0.55 | data file | Below 0.30 the fisher sees little ahead and sits near the top; above 0.55 the fisher hides under the thumbs |
| `FOLLOW_TAU` | 0.10 s | 0.05–0.30 | data file | Below 0.05 the follow is rigid; above 0.30 the lag exceeds 18 px (a fifth of the 90 px side margin); 0 divides by zero |
| `SNAP_DIST` | 200 px | 100–400 | data file | Too low: normal frames snap; above 1024 the safeguard is off |
| `CAMERA_SETTLE_EPS` | 0.01 px | 0.001–0.1 | data file | Below the float resolution (about 0.0001 at 1024) it does nothing; at 0.5 or more it causes visible hops |
| `MIN_AREA_PX` | 1 | 1–10 | data file | Below 1 the scale is degenerate |
| `SCALE_WARN_DEVICE` | 2.0 | 1.0–3.0 | data file | Only the debug warning threshold for a small device scale |

**Rules the constants must satisfy (checked when they load; a failure is a hard error).** Every constant must be present and a finite number (rules `missing` and `not_numeric`), and: `VIEW_W` and `VIEW_H` are whole numbers above 0 (`view_not_whole`); `VIEW_H × 9 = VIEW_W × 16`, reported against `VIEW_H` (`view_ratio`); `0 < FOLLOW_ANCHOR_X < 1` and `0 < FOLLOW_ANCHOR_Y < 1` (`anchor_bounds`); `FOLLOW_TAU ≥ 0.001` (`tau_min`); `SNAP_DIST > 0` (`snap_dist_positive`); `0 < CAMERA_SETTLE_EPS < 0.5` (`settle_eps_range`); `MIN_AREA_PX ≥ 1` (`min_area_min`); `SCALE_WARN_DEVICE > 0` (`scale_warn_positive`). Every failure is collected, in the order of the constants table, as a record of the constant and the rule; the load returns `invalid_constants`, nothing is clamped or defaulted, and the game does not start (Open Questions). A value inside these rules but outside the safe range is **accepted with a warning** (`constant_range`, naming the constant). A further warning, `snap_dist_low`, is raised when `SNAP_DIST` is below `8 × 72 × FOLLOW_TAU` (57.6 at the default; 72 is the Player's top `WALK_SPEED` and 8 the frames of travel the safeguard must outlast). The formulas below are written with `VIEW_W`, `VIEW_H` and the map size as symbols; the examples use the shipped 180 × 320 and 1024, and another whole 9:16 pair is allowed by the load rules but the art and the screens assume 180 × 320.

### F1. Scale, game area and conversion

`valid = isfinite(Wa) and isfinite(Ha) and Wa ≥ MIN_AREA_PX and Ha ≥ MIN_AREA_PX`  ·  `scale = min(Wa / 180, Ha / 320)`  ·  `area = (180 × scale, 320 × scale)`  ·  `bar = (max(0, (Wa − area.w) / 2), max(0, (Ha − area.h) / 2))`  ·  `origin = inset_origin + bar`  ·  `internal = (css − origin) / scale`  ·  `css = origin + internal × scale`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `Wa`, `Ha` | float CSS px | finite, at least `MIN_AREA_PX` (else ignored) | platform | The available area after safe-area insets |
| `inset_origin` | vec2 CSS px | 0 or more | platform | The top-left of the available area in client coordinates |
| `scale` | float | above 0 | calculated | CSS pixels per internal pixel |
| `area` | vec2 CSS px | `180 × scale`, `320 × scale` | calculated | The game area; its width and height are published to Input as `W` and `H` (`H = W × 16 / 9`) |
| `bar` | vec2 CSS px | 0 or more | calculated | The bar thickness on each side; one axis is 0 unless the area is exactly 9:16 |

**Output Range:** `scale` has no upper limit. An invalid area is ignored (rule 5). A position on the bars converts to a value outside 0 to 180 or 0 to 320 and is never clamped.
**Examples:**

| Available area | Limiting axis | `scale` | Game area | Bars |
|---|---|---:|---|---|
| 390 × 844 | width | 2.1667 | 390 × 693.33 | 75.33 top and bottom |
| 360 × 800 | width | 2.0000 | 360 × 640 | 80 top and bottom |
| 412 × 915 | width | 2.2889 | 412 × 732.44 | 91.28 top and bottom |
| 375 × 667 | width | 2.0833 | 375 × 666.67 | 0.17 top and bottom |
| 1920 × 1080 | height | 3.375 | 607.5 × 1080 | 656.25 left and right |
| 844 × 390 (landscape) | height | 1.21875 | 219.4 × 390 | 312.3 left and right |
| 100 × 100 (tiny) | height | 0.3125 | 56.25 × 100 | 21.9 left and right |
| 0 × 844, NaN, infinite, negative | none | none | ignored | none |

A touch at CSS (195, 700) on the 390 × 844 phone converts to internal ((195 − 0) / 2.1667, (700 − 75.33) / 2.1667) = (90, 288.3). *Unevenness* (device pixels, at the device pixel ratio 1, 2 and 3): at 2.1667, 30 columns of 3 px and 150 of 2 px (one in six wide); at a device scale of 4.33, 60 of 5 and 120 of 4; at 6.5, 90 of 7 and 90 of 6 (17% difference, the realistic phone case).

### F2. Target and clamp

`raw = feet − (VIEW_W × AX, VIEW_H × AY)`  ·  `clampAxis(t, M, V) = (M − V) / 2 if M < V, else clamp(t, 0, M − V)`  ·  `target = (clampAxis(raw.x, 1024, 180), clampAxis(raw.y, 1024, 320))`

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `feet` | vec2 px | finite, inside the map | Player (argument) | The fisher's feet point |
| `AX`, `AY` | float | 0 to 1 (exclusive) | data file | `FOLLOW_ANCHOR_X`, `FOLLOW_ANCHOR_Y` |
| `M` | float px | above 0 | Island | The map size on the axis (1024) |
| `target` | vec2 | x 0 to 844, y 0 to 704 | calculated | The clamped goal of the camera |

**Output Range:** the target lies in the ranges shown. A non-finite `feet` ignores the frame (rule 13).
**Examples:** feet (520, 520): raw (430, 392), unclamped, and the fisher is drawn at (90, 128). Feet (40, 1000): raw (−50, 872) gives target (0, 704), and the fisher is drawn at (40, 296), 0.925 of the height. A 160 × 200 map: `cam` = (−10, −60), centred, with the rest of the view in the bar colour.

### F3. Smoothing step

`f = 1 − exp(−world_dt / FOLLOW_TAU)`  ·  `cam = cam + (target − cam) × f` on each axis  ·  then, if `|target − cam| < CAMERA_SETTLE_EPS` on an axis, `cam = target` on that axis.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `world_dt` | float s | 0 to 0.1 (0 changes nothing) | Scene Flow | Frame time while the world runs |
| `FOLLOW_TAU` | float s | 0.05–0.30 | data file | The follow time constant |
| `f` | float | 0 to below 1 | calculated | The fraction of the distance covered this frame |

**Output Range:** `f` is 0, 0.1535, 0.2835, 0.6321 and 0.9933 at `world_dt` 0, 1/60, 1/30, 0.1 and 0.5 (`FOLLOW_TAU` 0.10); the camera never overshoots. After a stop, 95% of the gap is covered in `FOLLOW_TAU × ln 20` = 0.30 s (about 18 frames), 99% in 0.46 s.
**Steady-state lag** for a target moving at speed `v`, with the camera updating after the fisher moves (rule 14): `v × world_dt / (exp(world_dt / FOLLOW_TAU) − 1)`, which approaches the continuous `v × FOLLOW_TAU` = 6 px as `world_dt` falls: 5.514 px at 1/60, 5.753 px at 1/120, 5.055 px at 1/30 and 3.492 px at 0.1 (at 60 px/s; exactly 5.513882, 5.753472, 5.055453 and 3.491860). If the camera updated before the fisher moved the lag would be 6.514 px at 1/60. The step response is exactly frame-rate independent; the lag of a moving target varies by about 2 px between 10 and 120 frames per second, which is invisible.
**Example:** the fisher stops with the camera 5.5 px behind: after 18 frames of 1/60 s the gap is under 0.3 px, and it settles exactly once it is under 0.01 px.

### F4. Snap

`dist² = (target.x − cam.x)² + (target.y − cam.y)²`  ·  on a running frame, if `dist² > SNAP_DIST²`: `cam = target`, otherwise ease (F3)  ·  `snap_to_target(feet)`: `cam = target(feet)`, with no rounding, and the state becomes Following (or stays Held).

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `SNAP_DIST` | float px | 100–400 | data file | The jump distance |
| `dist²` | float | 0 or more | calculated | The squared straight-line distance from the camera to the clamped target |

**Output Range:** a straight-line (Euclidean) test compared as squares with a strict `>` against the clamped target (a per-axis test would let a diagonal 190 + 190 glide of 268.7 px pass). **Example:** the fisher teleports 300 px: `dist²` = 90 000 > 40 000, so the camera jumps.

### F5. The shared rounding rule

`R(v) = floor(v + 0.5)`  ·  `draw = R(world) − R(cam)` for anything placed on the map, per axis.

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `world` | float px | any finite | calculated | A map position (a sprite, a tile corner, a pool) |
| `cam` | float px | 0 to 844 (x), 0 to 704 (y) | calculated | The camera position |
| `draw` | int px | about −16 to 196 (x) | calculated | The position inside the view |

**Output Range:** `R(0.5)` = 1, `R(1.5)` = 2, `R(−0.5)` = 0, `R(−1.5)` = −1, `R(−0.6)` = −1. The engine's `round()` would give −1 for −0.5, so `floor(v + 0.5)` is used. At the map's size (up to 1024) float precision is exact.
**Why nothing jitters:** `draw` is the difference of two integers, so when the camera steps by whole pixels every static object moves by the same whole number, and tiles at whole positions keep their positions. **What would jitter:** rounding the difference for sprites (a sprite at 100.4 against a tile at 100 shifts 1 px against it for about 40% of every pixel of camera travel); using different rules for parts of one entity (a body with `R` and a shadow with `floor` shear by 1 px every 0.5 px of walking); drawing the camera with `floor` while `view_rect` uses `R` (a 1 px mismatch in half the positions). A fisher walking slowly shows a 1 px wobble against the screen once per world pixel of travel (a step every 2.5 frames at 0.4 px per frame), which is normal for pixel art and cannot be removed while the camera has lag.

### F6. The view rectangle and design numbers

`view_rect = (R(cam.x), R(cam.y), 180, 320)` (exactly the drawn region)  ·  `point_in_view(p) = vx ≤ p.x < vx + 180 and vy ≤ p.y < vy + 320`  ·  `rect_intersects_view(r, m) = r.x < vx + 180 + m and r.x + r.w > vx − m and r.y < vy + 320 + m and r.y + r.h > vy − m` (finite `m` of 0 or more, strict, so a touching edge is outside).

**Variables:**
| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `vx`, `vy` | int px | 0–844, 0–704 | calculated | The top-left of `view_rect` |
| `r` | rect px | finite | caller | A map rectangle (for example a pool footprint) |
| `m` | float px | 0 or more | caller | The margin the caller wants (the spawner's) |

**Output Range:** a boolean. **Example:** `cam` = (430, 392), a pool (620, 500, 16, 16): with `m` = 0, 620 < 610 is false, so it is outside the view; with `m` = 16, 620 < 626, so it is inside.
**Design numbers (checks, not runtime rules):** the view is 11.25 × 20 tiles, and up to 13 × 21 tiles are drawn at any offset. From the anchor at 60 px/s the fisher walks to a point now at the view edge in: north 128 px = 2.13 s, south 192 px = 3.20 s, west or east 90 px = 1.50 s, the north-west corner 156.5 px = 2.61 s (a spawn margin `m` adds `m / 60` s). The fisher can reach feet x 37–987 and y 38–992 at the extremes (the 2-tile solid border is 32 px, the foot box 10 × 6): the camera holds still when the fisher is nearer than 90 px to the west edge or to the east edge (x), or nearer than 128 px to the north edge or 192 px to the south edge (y), so the clamp binds near all four coasts, and at the south extreme the fisher is drawn at 0.90 of the height (y 288). The shipped map's `player_spawn` should be checked against the clamp (informational).

## Edge Cases

**The display**
- **If the available area is not valid** (not finite, or below `MIN_AREA_PX`): it is ignored and the previous layout is kept. If there is no previous layout (the first call), no game area is published until a valid one arrives.
- **If the window is resized or the device is rotated while playing**: the layout is recomputed; the camera, the world and the fisher are untouched. A touch that is already down keeps the sizes it started with (Input rule).
- **If the window is landscape or very wide**: the game area stays portrait 9:16, in the middle, with wide bars; there is no rotate prompt in the MVP.
- **If the scale is very small** (a device scale below `SCALE_WARN_DEVICE`, or below 1): the full view is still drawn at the computed scale and a debug warning is logged; the view is never cropped, and thin lines and small text may be hard to read.
- **If a safe-area inset is larger than the window** (no width or height left): the area is invalid and is ignored.
- **If the browser zoom or the device pixel ratio is not 1**: the layout works in CSS pixels, so it is unchanged; only the device scale (`scale × ratio`) changes how even the pixels look.
- **If the area is exactly 9:16**: both bars are 0 and the game area fills it.

**The camera**
- **If the fisher is near a map edge**: the target is clamped, so the camera holds still and the fisher moves towards the screen edge; the view never shows anything outside the map.
- **If the fisher's feet are not finite**: the frame is ignored, the camera is unchanged, and an error is reported once.
- **If `world_dt` is 0, negative or not finite**: nothing changes (a no-op frame) and no error is reported; a larger `world_dt` than usual only makes the camera cover more of the gap (up to 0.9933 at 0.5 s), never overshoot.
- **If the world stops running** (a menu, a transition, a duel): the camera stays Held and exactly as it was; on resume it continues from the same place.
- **If the fisher is placed or the game is loaded**: `snap_to_target` puts the camera on the target at once, with no glide, also while Held.
- **If the camera is more than `SNAP_DIST` from the target on a running frame**: it jumps to the target.
- **If the camera is less than `CAMERA_SETTLE_EPS` from the target on an axis**: it sets itself exactly on the target on that axis.
- **If the map is smaller than the view on an axis**: the map is centred on that axis and the rest of the view shows the bar colour; this never happens with the shipped map.
- **If `view_rect` is requested while the camera is Unplaced**: the error `not_placed` is returned.
- **If the camera constants are wrong**: the load fails with `invalid_constants` and nothing runs.

**Drawing**
- **If a coordinate is negative** (a sprite partly outside the map, a small map): `round_half_up` is used, so −0.5 becomes 0, not −1.
- **If a prompt hangs over a pool or the fisher**: it uses `R(world) − R(cam)`; the HUD and the wipe use whole internal positions with no camera.
- **If the fisher walks slowly**: the sprite steps by one pixel against the screen once per pixel of travel; this is accepted.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Island World & Collision | Hard | The map size in pixels, for clamping | Designed (matches Island rule 1 and F1, and its Interactions row) |
| Player Character & Movement | Indirect | The fisher's feet point, passed in as an argument each frame, so there is no dependency on it | Designed (matches Player rule 11 and its Dependencies row) |
| Scene Flow & Transitions | Indirect | `world_running` and `world_dt`, supplied by the game loop | Designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Input & Touch Controls | Indirect | The game area's width and height as `W` and `H` (CSS pixels), and the conversion to internal pixels | Designed (its Open Question 2 about the touch coordinate space is answered here only as far as the layout; the conversion of engine touch events is an ADR) |
| Pool Spawner | Hard | The `view_rect` | Not designed |
| HUD & Interaction Prompt, the screens | Indirect | The game area and the scale, to anchor and size their drawing | Not designed |
| Fishing Duel | Indirect | The scaled game area and the whole-pixel rule | Not designed |
| Island renderer | Hard | The camera position and the rounding rule | Not designed |

**Systems index.** `design/gdd/systems-index.md` lists this system's dependency on Island World & Collision and nothing else, so no row needs to change. The Pool Spawner needs the camera's `view_rect` but is deliberately not listed as depending on it: the rectangle is passed in as an argument, as the World Clock's `world_dt` is. The fisher's position reaches the camera the same way, so Player Character & Movement is not listed either. Because the downstream GDDs do not exist yet, their interfaces are **provisional**.

## Visual/Audio Requirements

- **The game area** is a 9:16 rectangle drawn with nearest-neighbour filtering and no smoothing. Outside it the display is a single plain bar colour (a placeholder black until the art bible sets it), including any safe-area inset; no world content, glow or shadow is ever drawn on the bars.
- **No void.** On the island the view never shows anything outside the map (the deep-water border may show at the very edge). A map smaller than the view would show the bar colour, which the shipped map never does.
- **Whole pixels.** Everything on the map is drawn at whole internal pixels by the shared rule (`round_half_up(world) − round_half_up(cam)`); the camera and every sprite use it, so nothing shimmers against the tiles. Tiles are at whole positions.
- **The wipe** between the island and the fight is drawn by Scene Flow over the game area; whether it also covers the bars is Scene Flow's decision.
- **Audio.** None; the camera makes no sound.

`art-director` was not consulted: Lean mode. Review manually before production.

## Game Feel

- **Gentle, never floaty.** The camera trails the fisher by about 5.5 px at full speed (a tenth of a second behind), so starts and stops are softened but the fisher never drifts towards the screen edge; after a stop the view settles in about 0.3 seconds.
- **No jitter.** The camera and the fisher share one rounding rule, so the world and the fisher move together without shimmer; a slow walk shows an ordinary one-pixel step every few frames.
- **No glide after a jump.** Placing the fisher (a new game, a load, a restart) puts the view in place at once.
- **Room to see ahead.** The fisher stands at 40% of the height, on the edge of the zone the thumbs cover, so about 128 px (more than two seconds of walking) is visible to the north and 192 px to the south. Near the coasts the camera stops and the fisher moves towards the edge of the screen instead; at the south extreme the fisher is drawn at 90% of the height.
- **A steady frame.** The game is the same size and shape on every phone and window (a letterboxed 9:16 area, as large as fits); pixels are crisp, and on a window that does not match a whole scale some pixel rows are slightly wider, which is accepted.

## UI Requirements

None of its own: this system draws no screen, widget or prompt. It publishes the game area (its origin, size and scale) that the HUD, the touch controls and the screens are laid out in, and the conversion from CSS to internal pixels. The HUD and the screens must keep their controls inside the game area, anchored to its edges and respecting any safe-area inset, and must not draw on the bars. No UX flag is raised.

## Cross-References

| Document | What is referenced | Nature |
|---|---|---|
| `design/gdd/island-world-collision.md` | Rule 1 and F1 (the map is 64 × 64 tiles of 16 px, 1024 × 1024 px), its Open Question 5 (how much of the deep-water border may show, answered here), the border of `EDGE_RING` tiles | Reads |
| `design/gdd/player-character-movement.md` | Rule 11 (the feet point as the follow target), the Pixel snapping paragraph and Open Question 6 (one shared rounding rule, defined here), `WALK_SPEED` (the lag and the walking times) | Is given |
| `design/gdd/input-touch-controls.md` | The "Units" paragraph (`W` and `H` in CSS pixels, one internal pixel is `W / 180` CSS pixels, the 9:16 area stays letterboxed on resize) and its Open Question 2 (the touch coordinate space) | Is read by |
| `design/gdd/scene-flow-transitions.md` | `world_running` and `world_dt` (F3), the wipe, the Boot and BootError states | Reads |
| `design/gdd/systems-index.md` | Row 5 and the dependents of this system | Source |
| `PLAN.md` | §2.2 (the 180 × 320 internal resolution and scaling) and §3.3 (smooth follow, clamped to the map) | Source |

Registry entries owned by this system (added in the registry step): `view_width`, `view_height`, `follow_anchor_y`, `follow_tau` and `snap_dist`, which the other GDDs' screens and pool rules depend on.

## Acceptance Criteria

**Conventions.** **[Unit]** = gdUnit4 headless test of pure functions or objects, no scene (blocking); **[Integration]** = a test that runs this system with the real Island, Scene Flow, Input or Player, or a documented playtest (blocking); **[Config/Data]** = smoke check (advisory); **[Visual/Feel]** = a screenshot or recording of the running game retained in `production/qa/evidence/` plus lead sign-off (blocking). A parse check is not a run. Tests inject the available area, the device pixel ratio, the map size, the feet point, `world_running`, `world_dt` and the constants.

**Fixtures.** **DEFAULTS** = `VIEW_W` 180, `VIEW_H` 320, `FOLLOW_ANCHOR_X` 0.5, `FOLLOW_ANCHOR_Y` 0.40, `FOLLOW_TAU` 0.10, `SNAP_DIST` 200, `CAMERA_SETTLE_EPS` 0.01, `MIN_AREA_PX` 1, `SCALE_WARN_DEVICE` 2.0. **MAP** = 1024 × 1024 px. **CENTRE** = feet (520, 520), whose target is cam (430, 392). **f1** = 0.15351827510938598 (the factor at `world_dt` 1/60). **WALK** = a feet point that moves +1 px in x per frame (60 px/s at 1/60). Every negative test starts from DEFAULTS and changes only what the criterion names, written `DEFAULTS with FOLLOW_TAU = 0`. "Place" means `snap_to_target(CENTRE)` with the island Ready and `world_running` true.

**Test vocabulary** (names the tests use; the ADR may rename them): `load_constants(table)` returns `ok`, `code`, `failures` and `warnings`; `layout(area_w, area_h, inset_origin, dpr)` returns the published game area (`origin`, `w`, `h`, `scale`) or none; `css_to_internal(p)` and `internal_to_css(p)`; the camera object with `snap_to_target(feet)`, `tick(feet, world_running, world_dt)`, `cam()`, `state()` (`unplaced`, `following`, `held`), `view_rect()`, `point_in_view(p)`, `rect_intersects_view(r, m)` and `errors()`; and the pure functions `target(feet, map_w, map_h)`, `smoothing_factor(dt, tau)` and `r(v)` (`round_half_up`). Codes: failures `invalid_constants` with rules `missing`, `not_numeric`, `view_not_whole`, `view_ratio`, `anchor_bounds`, `tau_min`, `snap_dist_positive`, `settle_eps_range`, `min_area_min`, `scale_warn_positive`; warnings `constant_range`, `snap_dist_low`, `scale_low`; errors `not_placed`, `invalid_argument`, `invalid_feet`, `island_not_ready`.

**Tolerances.** Computed values are compared within 1e-9; snaps, settles, integer results and zero bars are compared exactly; the steady-state lag of a walking target is compared within 1e-6 after 600 frames. Criteria marked *provisional* depend on a GDD, code or decision that does not exist yet and are reported as skipped, never passed vacuously.

**A. Loading and constants (Formulas: constants and load rules)**
- **AC-01 [Unit]** Given DEFAULTS, `load_constants` returns `ok` true with empty `failures` and `warnings`. Each of these single changes also loads with `ok` true and no failures: `FOLLOW_ANCHOR_X` 0.4 and 0.6; `FOLLOW_ANCHOR_Y` 0.30 and 0.55; `FOLLOW_TAU` 0.05 and 0.30; `SNAP_DIST` 100 and 400; `CAMERA_SETTLE_EPS` 0.001 and 0.1; `MIN_AREA_PX` 1 and 10; `SCALE_WARN_DEVICE` 1.0 and 3.0.
- **AC-02 [Unit]** Each of these returns `ok` false, code `invalid_constants` and exactly one failure naming the constant and rule: `VIEW_W` 180.5 (`view_not_whole`) and 0 (`view_not_whole`); `VIEW_H` 321 and `VIEW_W` 181 (`view_ratio`, reported against `VIEW_H`); `FOLLOW_ANCHOR_X` or `_Y` 0 and 1 and −0.1 (`anchor_bounds`); `FOLLOW_TAU` 0.0009 and 0 and −1 (`tau_min`); `SNAP_DIST` 0 and −1 (`snap_dist_positive`); `CAMERA_SETTLE_EPS` 0 and 0.5 (`settle_eps_range`); `MIN_AREA_PX` 0.5 (`min_area_min`); `SCALE_WARN_DEVICE` 0 (`scale_warn_positive`). `FOLLOW_TAU` 0.001 and `FOLLOW_ANCHOR_X` 0.0000001 load with no failure. Nothing is clamped or defaulted.
- **AC-03 [Unit]** Each of the constants removed returns exactly one failure naming it with rule `missing`; each set to `null`, `"1"`, `true`, NaN, positive infinity, negative infinity or an empty list returns exactly one failure naming it with rule `not_numeric`. `VIEW_W` 90 with `VIEW_H` 160 loads with `ok` true (any whole 9:16 pair is allowed).
- **AC-04 [Unit]** Values inside the load rules but outside the safe range load with `ok` true and exactly one `constant_range` warning naming the constant, and the camera then works: `FOLLOW_ANCHOR_X` 0.3; `FOLLOW_ANCHOR_Y` 0.29 and 0.6; `FOLLOW_TAU` 0.04 and 0.4; `SNAP_DIST` 90 and 500 (500 warns `constant_range` only; 90 also warns `snap_dist_low`); `CAMERA_SETTLE_EPS` 0.0005 and 0.2; `SCALE_WARN_DEVICE` 0.5. `snap_dist_low`: at `FOLLOW_TAU` 0.10, `SNAP_DIST` 57 raises it and 58 does not (57.6); at `FOLLOW_TAU` 0.30, `SNAP_DIST` 170 raises it (172.8) and 173 does not.
- **AC-05 [Unit]** With two or more broken constants (for example `FOLLOW_TAU` 0 and `SNAP_DIST` −1), `failures` lists every failure in the order of the constants table, and a camera built on them never moves and reports `invalid_constants` on use; nothing runs on defaulted constants.

**B. Layout (rules 2 to 6; F1)**
- **AC-06 [Unit]** `layout(Wa, Ha, (0, 0), 1)` gives `scale`, game area and bars exactly: 390 × 844 → 2.1666666667, 390 × 693.3333333333, bars (0, 75.3333333333); 360 × 800 → 2.0, 360 × 640, (0, 80); 412 × 915 → 2.2888888889, 412 × 732.4444444444, (0, 91.2777777778); 375 × 667 → 2.0833333333, 375 × 666.6666666667, (0, 0.1666666667); 1920 × 1080 → 3.375, 607.5 × 1080, (656.25, 0); 844 × 390 → 1.21875, 219.375 × 390, (312.3125, 0); 100 × 100 → 0.3125, 56.25 × 100, (21.875, 0). The published `origin` is `inset_origin + bar`, and the width and height published to Input equal `area.w` and `area.h` with `h = w × 16 / 9`.
- **AC-07 [Unit]** An area of exactly 9:16 (180 × 320, 360 × 640) gives zero bars on both axes (exactly 0, not noise). With `inset_origin` (44, 20) and a 390 × 800 area, the origin is (44, 20 + bar y) in the same client coordinates as the touch events.
- **AC-08 [Unit]** Invalid areas are ignored: NaN, positive infinity, negative infinity, 0, −1, 0.9999 (below `MIN_AREA_PX` 1) for either side. After a valid layout, each leaves the published layout exactly as it was. On the very first call each publishes nothing (none), and a later valid area then publishes normally. `MIN_AREA_PX` 10 ignores a 9.99 × 800 area.
- **AC-09 [Unit]** Conversion. On the 390 × 844 layout, `css_to_internal((195, 700))` is (90, 288.3076923077), and `internal_to_css` of that returns (195, 700) within 1e-9; `css_to_internal(origin)` is (0, 0) and of `origin + (area.w, area.h)` is (180, 320). A position on the top bar, (195, 30), converts to (90, −20.923) (below 0, not clamped); a position on the left bar of the 1920 × 1080 layout, (100, 500), converts to a negative x.
- **AC-10 [Unit]** Resizing and rotating recompute the layout and nothing else: a placed camera and a placed fisher are bit-identical before and after `layout` is called with new areas (390 × 844, then 844 × 390, then 390 × 844); the landscape layout is the portrait game area with side bars and never wider than 9:16.
- **AC-11 [Unit]** The device scale warning. With `dpr` 1 and the 390 × 844 area (device scale 2.1667) there is no `scale_low` warning; with the 100 × 100 area (0.3125) there is exactly one; calling the layout again with the same area adds none; with `dpr` 2 the 100 × 100 area (0.625) still warns and a 200 × 400 area (scale 1.1111, device scale 2.2222) does not. The full 180 × 320 view is published in every case (never cropped). The warning is provisional on a place to log it (skipped until the logging seam exists).
- **AC-12 [Unit]** Pixel unevenness is derived from the scale: at `dpr` 1 and scale 2.1666667, 180 internal columns cover 390 device pixels as 30 columns of 3 and 150 of 2; at `dpr` 2 (4.3333333) as 60 of 5 and 120 of 4; at `dpr` 3 (6.5) as 90 of 7 and 90 of 6.

**C. Target and clamp (rules 7, 9; F2)**
- **AC-13 [Unit]** `target(CENTRE)` is (430, 392) and the fisher's screen position `feet − target` is (90, 128). Feet (40, 1000): raw (−50, 872), target (0, 704), screen position (40, 296) (0.925 of the height). Feet (1000, 40): target (844, 0). Feet (1000, 1000): target (844, 704). Feet (40, 40): target (0, 0). Feet exactly at (90, 128) gives (0, 0) and (934, 832) gives (844, 704) (the clamp edges); (89, 127) gives the same as (90, 128).
- **AC-14 [Unit]** A map smaller than the view centres on the axis: with a 160 × 200 map and feet (80, 100) the target is (−10, −60); with a 160 × 400 map the x target is −10 and the y target is clamped in 0 to 80. The remaining view shows the bar colour.
- **AC-15 [Unit]** With `FOLLOW_ANCHOR_X` 0.4 and `FOLLOW_ANCHOR_Y` 0.45, `target(CENTRE)` is (448, 376). Whatever the feet and anchors, the target is within x 0 to 844 and y 0 to 704 (property test over random feet, including outside the map).
- **AC-16 [Unit]** Non-finite feet (NaN or infinite in either value, a missing value, text) on a running frame and in `snap_to_target` leave the camera and its state unchanged and report `invalid_feet` exactly once for a run of invalid calls; a valid call after them works, and the next invalid call reports again. Finite feet outside the map (−500, 5000) are accepted and clamped.

**D. Smoothing (rule 8; F3)**
- **AC-17 [Unit]** `smoothing_factor(dt, 0.10)` is 0, 0.15351827510938598, 0.2834686902, 0.6321205588 and 0.9932620530 for `dt` 0, 1/60, 1/30, 0.1 and 0.5. A placed camera with the target moved by 100 px in x covers f1 × 100 = 15.351827510938598 px after one tick of 1/60, and never passes the target (property test over random targets and `dt` up to 0.5).
- **AC-18 [Unit]** Frame-rate independence of the step response: from a placed camera, two ticks of 1/120 end within 1e-9 of one tick of 1/60, and six ticks of 1/60 within 1e-9 of one tick of 0.1, for a target moved by (100, 80).
- **AC-19 [Unit]** After the target stops with a gap of 5.5 px, 18 ticks of 1/60 leave a gap of 0.2738 (within 1e-3, below 5% of 5.5) and 17 ticks leave 0.3235 (above 5%); 28 ticks leave a gap below 1% of 5.5 (0.0517, within 1e-3 of 5.5 × exp(−28/6)); and the camera sets itself exactly on the target on tick 38 (the gap was 0.01154 after tick 37), with the position then exactly equal to the target and unchanged by further ticks.
- **AC-20 [Unit]** Steady-state lag with WALK (the target moves 60 px/s): after 600 ticks the lag is 5.513882463 px at `dt` 1/60, 5.753471820 at 1/120, 5.055452946 at 1/30 and 3.491860241 at 0.1 (each within 1e-6, the target moving `60 × dt` per tick, camera updated after the target moves); with the camera updated before the target moves at 1/60 the lag is 6.513882463. The lag never exceeds 6.
- **AC-21 [Unit]** No-op frames: `world_dt` 0, −0.016, NaN, positive infinity and negative infinity leave `cam()` bit-identical (and skip the settle), report no error, and a following valid tick continues normally. A `world_dt` of 0.5 is applied (factor 0.9933).
- **AC-22 [Unit]** While Held (`world_running` false), 100 ticks with any feet and any `world_dt` leave `cam()` bit-identical and the state `held`; on `world_running` true the next tick eases from the same place.

**E. Snap (rule 10; F4)**
- **AC-23 [Unit]** `snap_to_target(feet)` puts `cam()` exactly on `target(feet)` (no rounding: feet (520.3, 520.3) gives (430.3, 392.3)), the state becomes `following` when `world_running` is true, and it works in every state including Held (state stays `held`) and with `world_dt` 0.
- **AC-24 [Unit]** The safeguard, on a running frame with the camera at (430, 392): a target at distance exactly 200 (feet (720, 520): raw (630, 392)) eases and does not snap; a target at 200.0001 snaps (the camera equals the target exactly); a diagonal target (190, 190) away (268.7 px) snaps; a target at distance 199 eases; while Held none of these snaps. The distance is measured to the clamped target (feet far outside the map clamp first).
- **AC-25 [Unit]** `snap_to_target` with the island not Ready (Unloaded, Validating, Invalid) is refused with `island_not_ready`, the camera stays Unplaced and unchanged. From Unplaced with `world_running` false it makes the camera `held`; with true, `following`.

**F. The rounding rule (rule 11; F5)**
- **AC-26 [Unit]** `r(v)`: 0.5 → 1, 1.5 → 2, 2.5 → 3, −0.5 → 0, −1.5 → −1, −0.6 → −1, 0.49 → 0, 0.0 → 0, 1023.5 → 1024. It equals `floor(v + 0.5)` and differs from the engine's `round()` at −0.5 (`round` gives −1); a code-review item confirms `round()`, `roundi()` and `snappedf` are not used for drawing.
- **AC-27 [Unit, property]** For a camera sweeping from (430, 392) in steps of 0.1 px and static map objects at integer and at fractional positions (100, 100.4, 100.6), the drawn positions `r(w) − r(cam)` of any two static objects differ by a constant integer (`r(w1) − r(w2)`) at every step, so nothing shifts against anything else. A test that draws sprites with `r(w − cam)` fails this property (the counterexample: a sprite at 100.4 against a tile at 100 shifts for part of every pixel of camera travel).
- **AC-28 [Unit]** A fisher walking 0.4 px per frame with the camera following shows its drawn position change by 1 px on average every 2.5 frames and never by more than 1 px between frames in steady state; the fisher's logic position is never rounded (Player AC-55).

**G. The view rectangle (rule 13; F6)**
- **AC-29 [Unit]** After Place, `view_rect()` is (430, 392, 180, 320). With `cam` (430.5, 392.4) it is (431, 392, 180, 320). `point_in_view` is true at (430, 392) and (609.99, 711.99) and false at (610, 392), (430, 712) and (429.99, 400).
- **AC-30 [Unit]** `rect_intersects_view((620, 500, 16, 16), m)` with the camera at (430, 392): `m` 0 is false (620 < 610 fails); `m` 10 is false (620 < 620 fails); `m` 10.0001 is true; `m` 16 is true. A rectangle touching the edge (x + w = vx, x = vx + 180) is outside for `m` 0. Negative, NaN or infinite `m`, and a rectangle with a non-finite value, return the error `invalid_argument`.
- **AC-31 [Unit]** While Unplaced, `view_rect`, `point_in_view` and `rect_intersects_view` return `not_placed` (never an empty or whole-map rectangle); after the island is unloaded the camera is Unplaced again and they return `not_placed` again.

**H. States and order (States and Transitions; rule 14)**
- **AC-32 [Unit]** State machine: a new camera is `unplaced`; Place makes it `following`; `world_running` false makes it `held` and true makes it `following`; unloading the island scene makes it `unplaced`; a duel (world not running, the island kept) leaves it `held` with `cam()` bit-identical across 600 frames; `snap_to_target` while `held` stays `held`. A tick while Unplaced changes nothing.
- **AC-33 [Unit]** Order. With the fisher moving +1 px per frame at 1/60 and the camera updated after it moves, the steady lag is 5.5139 px; the test fails if the camera is updated before the fisher (6.5139). The camera holds no reference to the Player module (code review); the feet point is an argument.

**I. Design numbers (F6)**
- **AC-34 [Config/Data]** Computed from the shipped constants, within 1e-9 of the exact quotient: walking time from the anchor at 60 px/s to the view edge: north 128 / 60 = 2.1333 s, south 192 / 60 = 3.2 s, west and east 90 / 60 = 1.5 s, north-west √(90² + 128²) / 60 = 2.6078 s; the clamp thresholds x 90 and 934 and y 128 and 832; at the south extreme (feet y 992) the fisher is drawn at y 288 (0.90 of the height); the view is 11.25 × 20 tiles and 13 × 21 tiles are drawn at most.
- **AC-35 [Config/Data]** On the shipped map, the `player_spawn` target is computed and reported (informational: whether the clamp binds at the spawn), and the fisher's reachable extremes (feet x 37 to 987, y 38 to 992) all give a view inside the map.

**J. Determinism and drawing outside the map**
- **AC-36 [Unit]** A scripted 600-tick walk with mixed `world_dt` values, a Held period and two `snap_to_target` calls run on two fresh cameras gives, after every tick, an identical `cam()` and `state()` (exact equality), and gives the same result after `reset` and a rerun.
- **AC-37 [Unit, provisional on the HUD and wipe]** Things that are not on the map (HUD, prompts, the wipe) are placed at whole internal positions with no camera, and a prompt hanging over a pool uses `r(world) − r(cam)`; the fight view draws with `cam` = (0, 0). Skipped until those systems exist.

**K. Visual and feel (retained evidence)**
- **AC-38 [Visual/Feel]** Screenshots from the running game, saved as `production/qa/evidence/camera-[case]-[date].png` with lead sign-off: a phone portrait window 390 × 844 (bars above and below, the view filling the width); a desktop window 1920 × 1080 (bars left and right); a landscape window 844 × 390 (small game area, side bars); the nearest-neighbour crispness at a non-whole scale (no smoothed edges); the bar colour with no world content outside the game area.
- **AC-39 [Visual/Feel]** Screenshots with the fisher at the anchor mid-island (at about 40% of the height), and at the map's four edges showing no void outside the map and the deep-water border at most at the very edge. A screen recording of the island walk, retained, shows the follow with no jitter between the fisher and the tiles.
- **AC-40 [Visual/Feel, provisional on a notched device]** On a device or emulation with a safe-area inset, the game area sits inside the inset and the inset regions show the bar colour. Skipped until such a device is tested.
- **AC-41 [Visual/Feel]** A playtest note, retained, records whether the vertical anchor 0.40 (against 0.45) puts the fisher clear of the thumb on a real phone, with the decision and the value written into the constants (Open Questions).

**L. Cross-system contracts (provisional until the other system exists)**
- **AC-42 [Integration, provisional on Input code]** The input system's `W` and `H` equal the published game area width and height after every layout, including after a resize during an active touch (the active touch keeps its old values; the next touch uses the new).
- **AC-43 [Integration, provisional on the Pool Spawner]** The spawner receives `view_rect` as an argument and keeps new pools out of the view plus its own margin; the camera has no reference to the spawner.
- **AC-44 [Integration, provisional on Scene Flow code]** The camera reads `world_running` and `world_dt` from Scene Flow's published values only (no own delta, code review), holds during a duel round trip and is bit-identical on return.
- **AC-45 [Integration]** With the real Island data, the map size used for clamping equals 1024 × 1024 (`tile_size` 16 × 64 tiles), and a map of another size changes the clamp bounds to `size − 180` and `size − 320`.
- **AC-46 [Integration, provisional on Player code]** With the real Player walking across the island, the fisher is drawn at the same screen position (within the follow lag) as the camera's target, the camera lags 5.5 px at 60 frames per second, and the fisher is never drawn outside the game area.

**Provisional coverage.** AC-11's logging half, AC-37, AC-40 and AC-42 to AC-46 are skipped until their code or devices exist. **Not testable as written:** how the follow *feels* (judged in AC-39 and AC-41); the touch event coordinate conversion in the engine (an ADR).

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Scene Flow's Boot condition must wait for this system's constants (`invalid_constants` ends boot in BootError) as well as the other data tables; one amendment can cover all of them | Scene Flow GDD amendment | Before Scene Flow is implemented |
| 2 | How the engine scales the 180 × 320 view (the project's stretch mode, a `Camera2D` with smoothing and limits, or the camera as designed), how the browser's usable area, safe-area insets and device pixel ratio reach the game, and how touch events are converted to CSS pixels (Input Open Question 2). The engine reference gives only the new-project stretch defaults | ADR (`/architecture-decision`) | Architecture phase |
| 3 | The vertical anchor 0.40 (against 0.45) and the lag `FOLLOW_TAU` 0.10 s are playtest values: confirm on a real phone that the fisher is clear of the thumb and that the follow feels right (AC-41) | Playtest, then this GDD | After the first playable |
| 4 | The bar colour is a placeholder black; the art bible may choose another | Art bible | When it exists |
| 5 | Whether the transition wipe also covers the bars, and the camera's relation to Scene Flow's frame order (the camera must update after the fisher in the same frame) | Scene Flow GDD, and the ADR | When either is revised |
| 6 | There is no rotate prompt: a landscape window shows a small portrait game area with wide bars; consider a hint after play testing | Design | After play testing |
| 7 | The scale of a small desktop window can fall below a device scale of 2 (a debug warning only); decide whether to set a minimum window size for the web page | Design and the web page | Before the web export |
| 8 | Pools and prompts that hang over the map use `round_half_up(world) − round_half_up(cam)`; the Pool Spawner and the HUD GDDs must say so, and the Pool Spawner owns its off-screen margin around `view_rect` | Pool Spawner and HUD GDDs | When they are designed |
| 9 | Screen shake, zoom and any look-ahead were left out of the MVP on purpose | Design | After play testing |

**Tuning Knobs** are not authored as a separate section at the `standard` tier: the constants table under Formulas lists every knob with its safe range, and what breaks outside it.
