# Island World & Collision

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None (no pillars file exists yet)

## Summary

Island World & Collision defines Fisher's fixed 64 × 64 tile island: its ground, objects and markers, which tiles the player can walk on (deep water is solid, shallow water is walkable), the 12 named regions, and the pool anchors where fishing pools may appear. It is the single source of truth that lets the player, camera and pool spawner agree about the same world, and a numbered validation guarantees every pool is always reachable and never inside a wall. The player only sees it as a small, readable island bounded by sea.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

Island World & Collision defines the physical island the player lives on: a hand-authored 64 × 64 tile map of ground, objects and markers, and the rules for where the player can and cannot walk. It is the single source of truth for what any point on the island is: walkable or solid, which named region it belongs to, and where fishing pools may appear. That is how the Player, the Camera and the Pool Spawner all agree about the same world.

Players never use it directly. They feel it as an island small enough to cross in about 15 seconds, readable at a glance in portrait, and bounded by sea. It exists because the whole game is "walk, spot a pool, enter": without a fixed, validated map, pools could spawn out of reach or inside walls, and walking would have no edges. Implementation choices (the engine's tile-layer node versus a custom map, authoring in Tiled) are not decided here and become an ADR.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. The map.** The island is one fixed grid of `MAP_W × MAP_H` tiles (64 × 64), each `TILE` pixels square (16 px, in the 180×320 internal render), so the map is 1024 × 1024 px. A tile is addressed by integer coordinates (x, y), origin at the top-left, y growing downward. The map is hand-authored and fixed: there is no procedural generation and nothing about the terrain changes at runtime. The map is data held in a file separate from code, and it is validated (rule 10) before the game uses it.

**2. Layers.** Every tile has the following.

| Layer | Content |
|---|---|
| Ground | Exactly one ground type per tile |
| Objects | At most one *solid* object cell per tile; *overhang* cells may overlap other cells; an object may cover several tiles |
| Markers | Zero or more named points (rule 8) |
| Region | Exactly one region label, derived (rule 6) |

**3. Ground types and walkability.**

| Ground type | Walkable | Notes |
|---|---|---|
| Deep water | No | The map's outer border is deep water; pools spawn only here |
| Shallow water | **Yes** | The player may wade in it; it forms the band between sand and deep water |
| Sand | Yes | The ring around the island |
| Grass | Yes | |
| Dirt road | Yes | |
| Plank road | Yes | Village roads |
| Pier planks | Yes | Walkable planks laid over deep water |

**4. Objects and solidity.** An object is a set of footprint cells. Each cell is either *solid* or *overhang*.

| Object | Solid cells | Overhang cells |
|---|---|---|
| Tree | The trunk cell | The canopy cells (the player walks behind them) |
| Bush, rock, fence, sign | All footprint cells | None |
| House | All footprint cells, including the wall at the door | The roof cells that rise above the footprint |

A tile is **walkable** only if its ground is walkable and it holds no solid object cell. A cell outside the map is never walkable. No solid object cell may stand on a deep-water tile (overhang cells may extend over water); the pier is ground (pier planks), not an object. Overhang cells block nothing. Solid cells block entirely: a tile is a full 16 × 16 square, with no partial or curved collision shapes.

**Draw order.** Each object has a baseline: the bottom edge of a tree's trunk cell, or of the lowest footprint row of a house or other object. An object's overhang cells are drawn over the player when the bottom of the player's foot box is north of (above) the baseline, and behind the player otherwise; at equality the player is drawn over the object. This is a pure rule, `overhang_in_front(feet_y, baseline_y) = feet_y < baseline_y`. How the renderer sorts to achieve it is an implementation decision.

**5. Collision query.** This system answers, for any axis-aligned rectangle in pixel coordinates (for example the player's foot box), whether it overlaps any non-walkable tile. It also answers whether a single tile is walkable. Moving, sliding along walls and resolving corners belong to Player Character & Movement; this system only reports where the walls are.

**6. Regions.** Every tile has exactly one region. Regions are labels for the Pool Spawner and never block movement.
1. Three authored override areas, **Pier**, **Harbour** and **Pond**, are each a set of tiles. Where areas overlap, the priority is Pier, then Harbour, then Pond.
2. Every other tile takes its region from the 3 × 3 grid of compass sectors (Formulas F2): NW, N, NE / W, Center, E / SW, S, SE.
3. The full set of region identifiers is **NW, N, NE, W, Center, E, SW, S, SE, Pond, Pier, Harbour**. This list is the shared vocabulary: any system that names a region (for example the pool-type weights in Fish & Pool Data) must use exactly these identifiers.
4. A pool's region is the region of its anchor tile.

**7. Pool anchors.** An anchor is an authored point where a pool may exist. Fields:

| Field | Meaning |
|---|---|
| `id` | Unique, stable text identifier, never renumbered |
| `tile` | The anchor's tile; it must be deep water |
| `region` | Derived from `tile` by rule 6 |
| `waterType` | Derived: `sea` if the anchor's deep water is 4-connected to the deep-water border of the map, otherwise `pond` |
| `maxPoolSize` | Derived: the largest of small, medium, large whose footprint (Formulas F3) lies entirely on deep water with no solid object or pier |
| `shoreTile` | The walkable tile nearest the anchor tile |

An anchor must satisfy all of these (checked in rule 10): the distance to its `shoreTile` is at most `ANCHOR_SHORE_MAX`; the `shoreTile` is reachable from the player spawn; its `maxPoolSize` is at least small; and no two anchors are closer than `ANCHOR_MIN_SPACING`. The map has between `ANCHOR_MIN` and `ANCHOR_MAX` anchors. Every compass region that contains sea, and the Pier, has at least `REGION_MIN_ANCHORS`; the Pond has at least `POND_MIN_ANCHORS`. At least `LARGE_ANCHOR_MIN` anchors have a `maxPoolSize` of large, and at least `MEDIUM_PLUS_ANCHOR_MIN` have medium or large, so every pool size can actually spawn. The Pool Spawner must still check at runtime that a new pool's footprint does not overlap a live pool, and shrinks it to the largest size that fits (Formulas F5), because anchors only 3 tiles apart can overlap when large. Because anchors are on deep water and the shore tile is walkable, a pool can never overlap ground the player can walk on, and is always fishable from somewhere reachable. The shore tile may be sand or shallow water. A compass region *contains sea* when it holds at least one deep-water tile that is 4-connected to the map's deep-water border. This system exposes the anchor list in file order and provides the pure `footprint` and `conflict` functions (Formulas F3, F5); shrinking a pool to fit is the Pool Spawner's job. Anchor ids are never removed or renumbered once they exist; new anchors may be added.

**8. Markers.** The marker types are: `player_spawn` (exactly one; a walkable, reachable tile on the south-west beach), `shop_door` and `door_front` (one pair for the Tackle Shop; `door_front` is a walkable tile in front of the door), `house_door` (decorative in the MVP, no interaction), and the pool anchors of rule 7. Who handles interaction at `shop_door` is an Open Question.

**9. Content brief.** The authored island must contain at least:
- A sand ring around the land, a shallow-water band outside it (at least 1 tile is enforced by rule 10; 2 tiles is recommended so the shore is readable), and a deep-water band beyond that (about 5 tiles on a straight coast leaves room for a large pool, Formulas F3; the anchor counts in rule 7 enforce this indirectly), with a solid border at least `EDGE_RING` tiles thick at the map edge so the player cannot leave the island.
- An inland pond with a deep-water core (so pond anchors exist), with shallow water and sand or grass around it.
- A village in the centre of 4 to 6 small houses joined by plank roads, including the Tackle Shop.
- A forest in the west (judged by manual review), dirt roads between areas, and a pier of pier planks on the north side whose longest straight run of planks is at least `PIER_MIN_LEN` tiles.
- A harbour area authored as the Harbour region, with at least one Harbour tile 4-adjacent to a pier plank. It has no minimum anchor count; whether pool types use it is an Open Question.
- The player spawn on a sand tile of the SW region (the south-west beach), with the first anchors within a short walk so a pool can be found quickly (rule 10m).

**10. Validation.** Before the map is accepted, these checks run in the order below, and the first violation stops validation. Within one check, tiles are examined in row-major order and anchors in file order (spacing: in id order). Every check returns a result holding `ok`, a stable error `code`, the check number and the `subject` (a tile or an anchor id). It never raises an exception or relies on an assertion, because assertions are stripped from release exports.
- **10a** The file is readable and well formed, and every ground, object and marker identifier in it is known; an unknown identifier is an error.
- **10b** The map is exactly `MAP_W × MAP_H`.
- **10c** The outer `EDGE_RING` tiles are deep water, and no pier plank lies in them.
- **10d** Every tile of the Pier, Harbour and Pond override areas is inside the map.
- **10e** There is exactly one `player_spawn`, and its tile is walkable.
- **10f** There is exactly one `shop_door`, with a `door_front` that is walkable and holds no solid object.
- **10g** Every walkable tile is connected to the spawn tile by 4-neighbour steps (a link that is only diagonal does not count). This also guarantees that every `door_front` and every shore tile is reachable.
- **10h** No tile holds more than one solid object cell, and no solid object cell stands on a deep-water tile.
- **10i** No sand, grass or road tile is 4-adjacent to a deep-water tile (pier planks are exempt), so a band of shallow water at least 1 tile thick separates land from deep water.
- **10j** For every anchor, in file order: its id is unique, its tile is deep water, its `maxPoolSize` is not none, its `shoreTile` is within `ANCHOR_SHORE_MAX`, an anchor in the Pond area derives `waterType` `pond`, and an anchor in the Pier area derives `sea`.
- **10k** The counts: anchors in total between `ANCHOR_MIN` and `ANCHOR_MAX`; each region minimum of rule 7; at least `LARGE_ANCHOR_MIN` anchors that fit a large pool and `MEDIUM_PLUS_ANCHOR_MIN` that fit medium or large; and `ANCHOR_MIN` at least 4 times the Pool Spawner's `POOL_COUNT`.
- **10l** No two anchors are closer than `ANCHOR_MIN_SPACING`, checked in id order; a failure names both ids.
- **10m** The shortest 4-neighbour path from the spawn tile to the nearest anchor's `shoreTile`, counted in steps between adjacent tiles, is at most `FIRST_ANCHOR_WALK_MAX`.

Tuning constants are checked against their safe ranges when they load (see Formulas), not as part of map validation. Constants injected by tests bypass that range check.

### States and Transitions

The map never changes after it loads, so it has few states.

| State | Enters when | Leaves when |
|---|---|---|
| Unloaded | Start | The island scene asks for the map |
| Validating | The map data is read | Validation passes (to Ready) or fails (to Invalid) |
| Ready | Validation passes | The island scene is unloaded (back to Unloaded) |
| Invalid | Validation fails, or the file is missing, unreadable or malformed | A new load is requested (back to Unloaded); until then the island scene must not start |

Queries (walkability, anchors, regions, bounds, the spawn marker) are answered only in Ready. In any other state a query is an error, not a silent default. The pure helper functions of Formulas (tile and pixel conversion, footprints, the spacing and conflict tests) take their inputs as arguments and are not gated by the state. No fallback map is ever substituted for an Invalid one.

### Interactions with Other Systems

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Player Character & Movement | Reads from this system | Walkability and the rectangle collision query; the `player_spawn` marker | This system defines the queries |
| Camera & Portrait Viewport | Reads from this system | Map size in tiles and pixels, for clamping | This system defines the queries |
| Pool Spawner | Reads from this system | The anchor list (id, tile, region, waterType, maxPoolSize, shoreTile) in file order, the region of any tile, and the pure `footprint` and `conflict` functions | This system defines the data |
| Fish & Pool Data | Shares a vocabulary | Pool-type region weights use the region identifiers in rule 6; a test checks every weight key against this list | This system owns the identifiers |
| Pool Interaction & Entry | Reads (constants only) | `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX`, for the prompt reach and its test-time contract; it does not use `shoreTile` | This system defines the constants |
| Scene Flow & Transitions | Loads this system | Asks for the map when the island scene loads; refuses to start the island on Invalid | Scene Flow owns the load, this system owns validation |

None of these systems has a GDD yet, so every interface above is **provisional**. The systems index lists Fish & Pool Data and Pool Interaction & Entry without a dependency on this system; see Dependencies.

## Formulas

> Constants marked `data file` are tuning or validation values and live in external config, never hardcoded. Tile and pixel units are the 180×320 internal render. Distances between tiles are measured between tile centres. To keep tests exact, squared distances are compared as whole numbers (no square roots). The tuning data must contain every constant it defines; a missing, unknown or wrongly typed key is an error naming the key, never a silent default.

**Constants.**

| Constant | Default | Safe range | Source | Used for |
|---|---|---|---|---|
| `TILE` | 16 px | fixed | constant | Tile edge |
| `MAP_W`, `MAP_H` | 64 tiles | fixed | constant | Map size |
| `EDGE_RING` | 2 tiles | 2–3 | data file | Solid deep-water border |
| `PIER_MIN_LEN` | 6 tiles | 5–10 | data file | Longest straight run of pier planks |
| `ANCHOR_MIN`, `ANCHOR_MAX` | 40, 60 | 32–48, 50–80 | data file | Total anchors |
| `ANCHOR_MIN_SPACING` | 3 tiles | 2–5 | data file | Distance between anchors |
| `ANCHOR_SHORE_MAX` | 5 tiles | 4–7, but `CAST_REACH` (Pool Interaction & Entry, 5 tiles) must stay at least `ANCHOR_SHORE_MAX + 0.7071 − 1`, so only 4 or 5 work at the default reach | data file | Maximum distance anchor to shore tile |
| `REGION_MIN_ANCHORS` | 4 | 3–6 | data file | Per sea-facing compass region and the Pier |
| `POND_MIN_ANCHORS` | 3 | 2–4 | data file | Pond |
| `LARGE_ANCHOR_MIN` | 6 | 4–10 | data file | Anchors that fit a large pool |
| `MEDIUM_PLUS_ANCHOR_MIN` | 12 | 8–20 | data file | Anchors that fit medium or large |
| `FIRST_ANCHOR_WALK_MAX` | 15 tiles | 10–25 | data file | Walk from spawn to the nearest shore tile |
| `R[small/medium/large]` | 1.0 / 1.5 / 2.5 | small 1.0–1.4, medium 1.5–1.99, large 2.25–2.8 | data file | Pool footprint radii in tiles |

`ANCHOR_MIN` must stay at least 4 times the number of pools alive at once (the Pool Spawner's `POOL_COUNT`, 8, so at least 32).

### F1. Tile and pixel conversion, collision rectangle, map size, crossing time

The tile_geometry formulas are defined as:

`tileRect(tx, ty) = Rect(tx·TILE, ty·TILE, TILE, TILE)` · `tileCentre(tx, ty) = ((tx + 0.5)·TILE, (ty + 0.5)·TILE)` · `pixelToTile(px, py) = (floor(px / TILE), floor(py / TILE))` · `rectTiles(x, y, w, h) = [floor(x/TILE) .. ceil((x+w)/TILE) − 1] × [floor(y/TILE) .. ceil((y+h)/TILE) − 1]` · `blocked(rect) = any tile in rectTiles(rect) is outside the map or not walkable` · `mapPx = (MAP_W·TILE, MAP_H·TILE)` · `crossTime = spanTiles·TILE / WALK_SPEED`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| tx, ty | int | 0–63 | calculated | Tile coordinates, origin top-left, y down |
| px, py | float | any | calculated | Pixel coordinates; out-of-map values are legal inputs and give "not walkable" |
| x, y, w, h | float | w, h > 0 | calculated | Query rectangle, such as the player's foot box |
| WALK_SPEED | float | provisional 60 px/s | Player Character & Movement GDD (not yet designed) | Walking speed |
| spanTiles | int | 1–64 | calculated | Walkable extent along the crossing axis: first to last tile that is not deep water |
| crossTime | float | seconds | calculated | Time for a straight crossing |

**Output Range:** tile indices are 0–63; anything outside is non-walkable and is never clamped. `mapPx` is 1024 × 1024. A rectangle that only touches a tile's edge does not overlap it (the `ceil(...) − 1` form). Use floor, not truncation, for negative pixels: truncation would send −3 px to tile 0 instead of tile −1.
**Example:** a foot box (x 100, y 200, w 8, h 6) covers tile x from floor(6.25) = 6 to ceil(6.75) − 1 = 6, and tile y from floor(12.5) = 12 to ceil(12.875) − 1 = 12, so only tile (6, 12) is tested. With x = 124 the box spans 124–132 and straddles tiles 7 and 8. Tile (6, 12) has its origin at (96, 192) and its centre at (104, 200). Crossing: the full 1024 px width at 60 px/s is 17.1 s, but the walkable span with a 5-tile deep band on each side is 54 tiles = 864 px = 14.4 s (about 15 s). Seventeen seconds applies only to the full map width.

### F2. Region of a tile

The region formula is defined as:

`X1 = floor(MAP_W / 3)` · `X2 = MAP_W − X1` (the same for y with `MAP_H`) · `col(x) = (x ≥ X1 ? 1 : 0) + (x ≥ X2 ? 1 : 0)` · `row(y)` likewise · `compass(x, y) = GRID[row(y)·3 + col(x)]` with `GRID = [NW, N, NE, W, Center, E, SW, S, SE]` · `region(x, y) = Pier if (x, y) in PierSet, else Harbour if in HarbourSet, else Pond if in PondSet, else compass(x, y)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| X1, X2 | int | 21, 43 | calculated | First tile of the middle and right sectors on x |
| col, row | int | 0–2 | calculated | Sector indices |
| GRID | string[9] | fixed | constant | Region identifiers, the shared vocabulary |
| PierSet, HarbourSet, PondSet | tile sets | any | data file (the map) | Authored override areas |
| region | string | one of 12 identifiers | calculated | Exactly one per tile; a position outside the map is an error, not a default |

**Output Range:** always exactly one of NW, N, NE, W, Center, E, SW, S, SE, Pond, Pier, Harbour. Columns are x 0–20 (21 tiles), 21–42 (22 tiles) and 43–63 (21 tiles), and the rows are the same, so the grid is mirror-symmetric about 31.5. Corner sectors are 21 × 21 = 441 tiles, edge sectors 22 × 21 = 462 and Center 22 × 22 = 484.
**Example:** (8, 30) → col 0, row 1 → W. (21, 10) → N. (42, 42) → Center. (43, 43) → SE. A tile in both PierSet and HarbourSet → Pier. The override areas replace the compass region, so an anchor in the Pier area counts toward Pier and not toward N. PierSet and PondSet must therefore include deep-water tiles, or those regions would have no anchors.

### F3. Pool footprint and maximum pool size

The pool_footprint formulas are defined as:

`footprint(a, s) = { (ax + i, ay + j) : i, j integers, i² + j² ≤ R[s]² }` · `maxPoolSize(a) = the largest s in {small, medium, large} such that every tile of footprint(a, s) is deep water, not pier planks, holds no solid object, and is inside the map; otherwise none`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| a | tile | a deep-water tile | data file (the map) | The anchor tile |
| s | enum | small, medium, large | constant | Pool size |
| R[s] | float | 1.0 / 1.5 / 2.5 | data file | Radius in tiles from the anchor tile centre |
| i, j | int | −3 to 3 | calculated | Tile offsets |
| maxPoolSize | enum | none, small, medium, large | calculated | Largest size that fits; `none` makes the anchor invalid |

**Output Range:** footprints contain 5, 9 and 21 tiles. Each size contains the smaller ones, so "largest that fits" is well defined. The squared limits are exact in floating point (1.0, 2.25, 6.25).

| Size | R | Offsets included | Tiles | Across |
|---|---|---|---|---|
| small | 1.0 | the centre and its 4 edge neighbours | 5 | 3 |
| medium | 1.5 | the full 3 × 3 block | 9 | 3 |
| large | 2.5 | the 5 × 5 block without its 4 corners (±2, ±2) | 21 | 5 |

**Example:** anchor (8, 30), deep water for x ≤ 10 except that (10, 31) is shallow. Large includes offset (2, 1), which is tile (10, 31): 4 + 1 = 5 ≤ 6.25, and it is shallow, so large fails. Medium covers x 7–9, y 29–31, all deep, so it passes. `maxPoolSize` is medium (9 tiles). **Note:** small and medium are both 3 tiles across and differ only in shape; footprint size is a step function of R², so each radius must stay inside its step. The sizes 5, 9 and 21 tiles hold only within the safe ranges: at R = 2.0 a medium pool becomes 13 tiles, and at R = 2.83 a large pool becomes 25 (33 at R = 3.0).

### F4. Shore tile and shore-distance validity

The shore_tile formulas are defined as:

`d2(a, t) = (ax − tx)² + (ay − ty)²` · `W(a) = { t walkable : |tx − ax| ≤ S and |ty − ay| ≤ S }` with `S = ANCHOR_SHORE_MAX` · `shoreTile(a) = the tile of W(a) with the smallest d2, ties broken by the lowest ty, then the lowest tx` · `shoreValid(a) = W(a) is not empty and d2(a, shoreTile(a)) ≤ ANCHOR_SHORE_MAX²`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| a, t | tile | in the map | data file / calculated | The anchor and a candidate tile |
| d2 | int | 0–50 inside the window | calculated | Squared distance between tile centres, in tiles² |
| ANCHOR_SHORE_MAX | int | 4–7 (default 5); raising it above 5 requires raising `CAST_REACH` in Pool Interaction & Entry (F3 there) | data file | Maximum distance anchor to shore, in tiles |
| W(a) | tile set | up to 121 tiles | calculated | Walkable candidates in the (2S + 1)² window |

**Output Range:** when valid, `d2` is 0–25, and by the footprint rule it is at least 2. If `W(a)` is empty the anchor is invalid and validation names it. Walkable includes shallow water and pier planks, so the shore tile is normally the outermost shallow tile or a pier plank, and the shallow-band thickness does not change the result. The tie-break is deterministic whatever the data order; it favours the north-west, which is harmless because `shoreTile` is a reference tile, not a place to stand.
**Example:** anchor (8, 30) from F3: tile (10, 31) is walkable with d2 = 5 and (11, 30) has d2 = 9, so the shore tile is (10, 31), at distance √5 ≈ 2.24, which is valid. If (8, 27) and (11, 30) were both walkable with d2 = 9, the tie-break picks (8, 27) because its y is lower.
**Large-pool consistency:** a large footprint ends at 2.5 tiles, so the nearest walkable tile of a large anchor is at least √8 ≈ 2.83 tiles away (offset (±2, ±2)) or 3 tiles on an axis. With the limit at 5, a large anchor has about 2.2 tiles of slack. Do not set `ANCHOR_SHORE_MAX` below 4, or large anchors can only sit on a razor-thin line along a straight coast.

### F5. Anchor spacing and runtime footprint conflicts

The anchor_spacing formulas are defined as:

`spacingOK(a, b) = d2(a, b) ≥ ANCHOR_MIN_SPACING²` for every pair of different anchors · `conflict(a, sa, b, sb) = footprint(a, sa) ∩ footprint(b, sb) is not empty` (used at runtime by the Pool Spawner)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| ANCHOR_MIN_SPACING | int | 2–5 (default 3) | data file | Minimum distance between anchors, in tiles |
| d2 | int | 0 and up | calculated | As in F4 |
| sa, sb | enum | small, medium, large | calculated | The sizes actually spawned |

**Output Range:** at most 60 · 59 / 2 = 1,770 pairs are checked; the result is boolean. A failure names both anchor ids.
**Example:** (10, 30) and (13, 30): d2 = 9 ≥ 9, so they pass. (10, 30) and (11, 32): d2 = 5 < 9, so they fail and both ids are reported. Two large footprints share no tile only when d2 ≥ 25, so anchors 3 tiles apart can host overlapping large pools. Medium pairs never overlap at spacing 3 and small pairs never do, so the runtime `conflict` check is needed for large pools and for large with medium. When a candidate conflicts with a live pool, the Pool Spawner shrinks it to the largest size that does not conflict.

## Edge Cases

*`systems-designer` not consulted — Lean mode. Review manually before production.* Each entry names the exact condition and its resolution.

**Loading and validation**
- **If a query arrives while the map is Unloaded, Validating or Invalid**: it is an error that names the state; it never returns a default such as "walkable". The island scene must not start on Invalid.
- **If the map file is missing, unreadable or not exactly `MAP_W × MAP_H`**: the map becomes Invalid and the load reports the file and the mismatch. No fallback map is substituted.
- **If validation finds several problems**: the first violation fails the load and is reported with its rule number and the tile or anchor id; fixing it and reloading reveals the next.
- **If an edit to the map leaves an anchor's tile no longer deep water, its shore tile unreachable, or its shore farther than `ANCHOR_SHORE_MAX`**: validation fails and names the anchor id. There is no runtime repair.
- **If two anchors share an id, or are closer than `ANCHOR_MIN_SPACING`**: validation fails and names both.
- **If an anchor's deep water is connected to the sea but the anchor lies in the Pond area (or the reverse for the Pier)**: validation fails; the pond must be enclosed.
- **If more than one solid object cell occupies a tile, a solid cell stands on deep water, or a solid object sits on `door_front`**: validation fails and names the tile. Overhang cells may overlap each other and may extend over water.
- **If sand, grass or road touches deep water without a shallow band**: validation fails and names the tile.
- **If the number of anchors is outside `ANCHOR_MIN`–`ANCHOR_MAX`, or a region lacks its minimum anchors, or too few anchors fit large or medium pools**: validation fails and says which count is short.

**Queries**
- **If a collision rectangle lies partly or wholly outside the map**: it is blocked; positions are never clamped into the map.
- **If a rectangle only touches a tile's edge**: it does not overlap that tile.
- **If a rectangle has a width or height of 0 or less, or any value that is not a finite number (NaN or infinity)**: it is an invalid query and returns an error result.
- **If a rectangle is larger than the map**: it is blocked at once, because it extends outside the map, without examining tiles.
- **If a region is requested for a position outside the map**: it is an error, not a default region.
- **If a tile lies in more than one override area**: Pier wins over Harbour, which wins over Pond.

**Walking, water and objects**
- **If the player stands in shallow water next to a pool**: allowed; shallow water is ordinary walkable ground. Whether it slows the player is decided by the Player GDD (Open Questions).
- **If the player's feet are north of a tree's or house's baseline**: the overhang cells are drawn over the player; nothing blocks movement.
- **If a walkable corridor is exactly one tile wide**: this system counts it as connected; whether the player's foot box fits through it is decided by the Player GDD. The content brief avoids one-tile corridors except at doors (Open Questions).
- **If the player tries to leave the map**: the solid border stops them; there is no wrap-around.

**Pools and anchors**
- **If `maxPoolSize` is none for an anchor**: the anchor is invalid and validation fails.
- **If two live pools' footprints overlap**: the Pool Spawner prevents it at spawn time by shrinking the new pool to the largest size that fits (Formulas F5); this system only supplies the footprint.
- **If a shore tile is a pier plank**: valid; planks are walkable, and a pool beside the pier is fished from the pier.

## Dependencies

**Upstream: none.** This is a Foundation system. Its only external dependency is the engine, whose tile-layer and 2D collision features are an implementation choice; the engine reference documents `TileMapLayer` as the replacement for `TileMap` but not its physics-layer API, so no rule here relies on either (Open Questions).

**Downstream.** *Hard* means the consumer cannot function without this system; *soft* means it uses a shared fact or an indirect path.

| System | Nature | Data interface | GDD status |
|---|---|---|---|
| Player Character & Movement | Hard | Walkability and the rectangle collision query; the `player_spawn` marker | Not designed |
| Camera & Portrait Viewport | Hard | Map size in tiles and pixels, for clamping | Not designed |
| Pool Spawner | Hard | The anchor list and the region of any tile | Not designed |
| Fish & Pool Data | Test-time contract (not a build dependency) | The region identifiers, used as keys of the pool-type weights; a test checks every key against the rule 6 list | Not designed |
| Pool Interaction & Entry | Soft | `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX` (the prompt reach must satisfy `CAST_REACH ≥ ANCHOR_SHORE_MAX + 0.7071 − 1`, asserted when the data loads) | Designed |
| Scene Flow & Transitions | Soft | Asks for the map when the island scene loads and refuses to start on Invalid | Not designed |
| Shop (door interaction) | Soft | The `shop_door` and `door_front` markers | Not designed |

**Systems index.** `design/gdd/systems-index.md` has been updated so that Pool Interaction & Entry, Scene Flow & Transitions and Shop list this system as a soft dependency. Fish & Pool Data is deliberately **not** listed as a dependent: adding it would move it from the Foundation layer to Core and re-layer the Pool Spawner, Difficulty Rating and everything above them. Its use of the region identifiers is a test-time contract (a test checks its keys), not a build-order dependency. Because none of these GDDs exists yet, every interface above is **provisional**.

## Visual/Audio Requirements

*`art-director` not consulted — Lean mode. Review manually before production.*

- **Tiles.** Code-drawn placeholder pixel tiles at 16 × 16 for every ground type and object, replaced by real art in the art pass without changing identifiers.
- **Readable at a glance.** Deep water, shallow water and sand must differ clearly in colour and pattern; shallow water must look wadeable and deep water must not. Pier planks must be visibly different from water and from plank roads. Every solid object must look solid (trunk, rock, fence, house wall) and nothing that looks solid may be walkable.
- **Polish (not MVP-blocking).** Two to three frames of water shimmer, shoreline foam, grass tufts and a gentle tree sway.
- **Draw order.** The overhang rule in Core Rules applies: canopies and roofs are drawn over the player when the player's feet are north of the object's baseline.
- **Not here.** Pools are drawn by the Pool Spawner; the day/night tint is out of scope for the MVP.
- **Audio.** None required for the MVP; ambient waves are a later addition.

> 📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:island-world-collision` to produce per-asset visual descriptions, dimensions and generation prompts from this section.

## Game Feel

- **Visual and collision agree.** The player should never be blocked by something that looks walkable, nor walk through something that looks solid. This is the main feel target of this system, and it is why collision uses whole tiles with no partial shapes.
- **Predictable edges.** Walls are full tiles, so how the player slides along them is decided by one rule in Player Character & Movement, not by irregular shapes here.
- **Scale.** The island is crossed in about 15 seconds of walking (provisional until the Player GDD fixes the speed): small enough that nothing feels far away, large enough that pools have to be looked for.
- **Wading.** Shallow water is walkable and should look wet; in the MVP it does not change walking speed (Open Questions).
- **Judged on a phone.** Readability of tile types is checked at the real phone size, not only in a desktop window.

## UI Requirements

None. This system has no player-facing interface. The pool prompt belongs to Pool Interaction & Entry and the HUD to the HUD & Interaction Prompt system. No UX flag is raised.

## Cross-References

| Referenced | What this GDD takes or provides | Nature |
|---|---|---|
| `design/gdd/systems-index.md` | Pool Interaction & Entry, Scene Flow & Transitions and Shop are listed as soft dependents; Fish & Pool Data is a test-time contract only | Index updated |
| Player Character & Movement (not designed) | Reads the collision query and spawn; decides foot-box width against one-tile corridors, wall sliding, and any shallow-water slowdown | Provisional interface |
| Camera & Portrait Viewport (not designed) | Reads the map size to clamp; the 180×320 view is 11.25 × 20 tiles, so the camera must clamp or void shows at the edge | Provisional interface |
| Pool Spawner (not designed) | Reads the anchor list, regions, and the pure `footprint` and `conflict` functions; owns `POOL_COUNT` (8) and shrinking a pool to fit | Provisional interface |
| Fish & Pool Data (not designed) | Must use the 12 region identifiers; its size weights must be satisfiable by `LARGE_ANCHOR_MIN` and `MEDIUM_PLUS_ANCHOR_MIN` | Provisional interface |
| Pool Interaction & Entry | Reads `TILE_SIZE`, the pool radii and `ANCHOR_SHORE_MAX`; owns the interaction distance (`CAST_REACH`, 5 tiles from a pool's edge) and the coupling `CAST_REACH ≥ ANCHOR_SHORE_MAX + 0.7071 − 1` | Designed |
| Scene Flow & Transitions (not designed) | Loads and unloads the map; must not start the island on Invalid | Provisional interface |
| Shop (not designed) | Uses the `shop_door` and `door_front` markers | Provisional interface |
| `docs/engine-reference/godot/deprecated-apis.md`, `breaking-changes.md` | `TileMapLayer` replaces `TileMap` (4.3) | Engine fact |
| `docs/engine-reference/godot/modules/physics.md`, `rendering.md` | 2D physics unchanged; Compatibility renderer for the web | Engine fact |
| `PLAN.md` §3 | Source of the map size, regions, anchors and layout | Source |
| `design/game-brief.md` | MVP items 1 and 2 | Source |

## Acceptance Criteria

**Conventions.** Test types: **[Unit]** = gdUnit4 headless (BLOCKING gate); **[Integration]** = multi-system test or documented playtest (BLOCKING); **[Visual]** = retained screenshots plus sign-off under `production/qa/evidence/` (BLOCKING); **[Manual]** = retained evidence, ADVISORY unless stated. Unit tests build maps with a fixture builder that produces a valid 64 × 64 baseline; each validation test breaks exactly one thing. Tests inject constants explicitly, and injected values bypass the safe-range check (which is tested only in AC-53). Every fallible operation returns a result with `ok`, a stable `code`, the check number and the `subject`; tests assert on those, never on message text alone. Integer results are exact; `crossTime` uses a tolerance of 1e-4; edge-touch cases use multiples of 0.25 so float32 values are exact. Unless stated: `TILE` 16, map 64 × 64, `ANCHOR_SHORE_MAX` 5, `ANCHOR_MIN_SPACING` 3, R = 1.0 / 1.5 / 2.5. Criteria marked *provisional* depend on a GDD that does not exist yet and are not passed vacuously.

**A. Geometry (F1)**
- **AC-01 [Unit]** `pixelToTile(−3, 5)` = (−1, 0); `(15.75, 16)` = (0, 1); `(−0.25, 0)` = (−1, 0).
- **AC-02 [Unit]** `tileRect(6, 12)` = Rect(96, 192, 16, 16) and `tileCentre(6, 12)` = (104, 200).
- **AC-03 [Unit]** The foot box (100, 200, 8, 6) tests only tile (6, 12); (124, 200, 8, 6) tests tiles 7 and 8 in x.
- **AC-04 [Unit]** The rectangle (0, 0, 16, 16) tests only tile (0, 0); it does not overlap tiles (1, 0) or (0, 1).
- **AC-05 [Unit]** On a grid-level fixture with validation bypassed: (−0.25, 0, 8, 8) is blocked; (1016, 1016, 8, 8) on walkable tiles is not blocked; (1020, 1020, 8, 8) is blocked.
- **AC-06 [Unit]** A rectangle with width or height ≤ 0, or any NaN or infinite value, returns an error result and raises no exception.
- **AC-07 [Unit]** `crossTime` with spanTiles 54 and WALK_SPEED 60 = 14.4 s; with 64 = 17.0667 s; `mapPx` = (1024, 1024). WALK_SPEED and spanTiles are injected.

**B. Ground and objects**
- **AC-08 [Unit]** Each of the 7 ground types has the walkable flag of Core Rule 3 (table-driven).
- **AC-09 [Unit]** A tree's trunk is solid and its canopy is not; bush, rock, fence and sign cells are solid; every house footprint cell is solid and its roof overhang is not.
- **AC-10 [Unit]** Walkable ground plus a solid cell is not walkable; walkable ground plus only an overhang cell is walkable; deep water plus an overhang cell is not walkable.
- **AC-11 [Unit]** Tiles (−1, 0), (64, 0), (0, −1) and (0, 64) are not walkable.
- **AC-12 [Unit]** Two overhang cells on one tile validate; two solid cells on one tile fail check 10h naming the tile; a solid cell on deep water fails 10h; an overhang cell over deep water validates.

**C. Draw order**
- **AC-13 [Unit]** `overhang_in_front(feet_y, baseline_y)` is true when feet_y < baseline_y and false when equal or greater; a tree trunk on tile (5, 5) has baseline y = 96 and a house whose lowest footprint row is row 11 has baseline y = 192.
- **AC-14 [Visual]** Screenshots for a tree and a house with the player's feet north of, at, and south of the baseline show the overhang over the player, behind the player, and behind the player respectively; signed off by `art-director`.

**D. Regions (F2)**
- **AC-15 [Unit]** On both axes: index 20 → sector 0; 21 and 42 → sector 1; 43 → sector 2.
- **AC-16 [Unit]** (8, 30) → W; (21, 10) → N; (42, 42) → Center; (43, 43) → SE; (0, 0) → NW; (63, 63) → SE.
- **AC-17 [Unit]** With no override areas the tile counts are 441 per corner sector, 462 per edge sector and 484 for Center, summing to 4096.
- **AC-18 [Unit]** A tile in Pier and Harbour → Pier; Harbour and Pond → Harbour; Pier and Pond → Pier; all three → Pier; Pond only → Pond.
- **AC-19 [Unit]** A region request outside the map returns an error result; the set of region identifiers is exactly the 12 in rule 6.
- **AC-20 [Unit]** Every anchor's `region` equals the region of its tile.
- **AC-21 [Integration, provisional on Fish & Pool Data]** Every region key used in the pool-type weights is one of the 12 identifiers.

**E. Footprints and anchors (F3–F5)**
- **AC-22 [Unit]** Footprints have 5, 9 and 21 tiles and are nested; large includes (±2, ±1) and (±1, ±2) and excludes (±2, ±2). Parametrised over the safe-range ends: small R 1.0 and 1.4 → 5; medium 1.5 and 1.99 → 9; large 2.25 and 2.8 → 21. Outside them: medium at 2.0 → 13; large at 2.83 → 25.
- **AC-23 [Unit]** On a fixture anchor (8, 30): fully deep → large; one shallow tile at offset (2, 1) → medium; at (1, 1) → small; at (1, 0) → none and the anchor is invalid naming its id; a solid object cell at (10, 31), or a pier plank at (10, 31), gives medium (large would include that tile); an anchor built outside validation at (1, 30) gives medium (large would reach the off-map tile (−1, 30)).
- **AC-24 [Unit]** `shoreTile` for anchor (8, 30) with walkable tiles x ≥ 11 and (10, 31) → (10, 31), d2 = 5; with only (8, 27) and (11, 30) walkable → (8, 27) (lowest y); with only (6, 30) and (10, 30) walkable → (6, 30) (lowest x); an offset of (3, 4), d2 = 25, is found at `ANCHOR_SHORE_MAX` 5 and not found at 4; the window clips at the map edge; an empty window makes the anchor invalid naming its id.
- **AC-25 [Unit]** `shoreValid` is true at d2 = 25 and false at d2 = 26 with `ANCHOR_SHORE_MAX` 5.
- **AC-26 [Unit]** Anchors (10, 30) and (13, 30) pass (d2 = 9); (12, 32) and (10, 30) fail (d2 = 8); (10, 30) and (11, 32) fail (d2 = 5); two ids on the same tile fail; each failure names both ids.
- **AC-27 [Unit]** For every pair of sizes and every offset from −6 to 6 on each axis: large/large footprints are disjoint exactly when d2 ≥ 25; medium/medium and small/small never overlap at spacing 3; small/small are disjoint exactly when d2 ≥ 5; large/medium and large/small at d2 = 9 overlap.
- **AC-28 [Unit]** Deep water 4-connected to the border → `sea`; an enclosed deep body → `pond`; a body linked to the border only diagonally → `pond`; a deep channel separated from the border by shallow water → `pond`; a deep body closed partly by pier planks → `pond`.
- **AC-29 [Unit]** A compass region with no sea-connected deep tile has no anchor minimum; one with at least one has `REGION_MIN_ANCHORS`.

**F. Validation (rule 10)** — each test starts from the valid baseline and breaks one thing; the result must name the check and the subject.
- **AC-30 [Unit]** The unmodified baseline fixture passes validation.
- **AC-31 [Unit]** 10a: a missing, unreadable or malformed file, and an unknown ground, object or marker identifier, each fail.
- **AC-32 [Unit]** 10b: a map of the wrong size fails and names the dimensions.
- **AC-33 [Unit]** 10c: an edge-ring tile that is not deep water fails; a pier plank in the edge ring fails.
- **AC-34 [Unit]** 10d: an override-area tile outside the map fails.
- **AC-35 [Unit]** 10e: zero spawn markers, two spawn markers, and a non-walkable spawn tile each fail.
- **AC-36 [Unit]** 10f: zero or two `shop_door` markers, a non-walkable `door_front`, and a solid object on `door_front` each fail.
- **AC-37 [Unit]** 10g: a walkable tile enclosed by solid cells fails and names the tile; a link that is only diagonal fails; a one-tile-wide corridor passes.
- **AC-38 [Unit]** 10h: see AC-12.
- **AC-39 [Unit]** 10i: sand, grass or road 4-adjacent to deep water fails and names the tile; pier planks beside deep water pass; a one-tile shallow band passes.
- **AC-40 [Unit]** 10j: a duplicate id, a non-deep anchor tile, `maxPoolSize` none, a shore farther than `ANCHOR_SHORE_MAX`, a Pond-area anchor deriving `sea`, and a Pier-area anchor deriving `pond` each fail and name the anchor.
- **AC-41 [Unit]** 10k: total anchors at `ANCHOR_MIN` − 1 fail, at `ANCHOR_MIN` pass, at `ANCHOR_MAX` pass, at `ANCHOR_MAX` + 1 fail; each regional minimum, the large count and the medium-or-larger count fail one below their limit; `ANCHOR_MIN` below 4 × `POOL_COUNT` fails.
- **AC-42 [Unit]** 10l: a spacing violation fails and names both anchor ids, in id order.
- **AC-43 [Unit]** 10m: a nearest-shore path of exactly `FIRST_ANCHOR_WALK_MAX` steps passes and one more fails; the nearest anchor is the minimum over all anchors.
- **AC-44 [Unit]** Check order: a fixture violating 10g and 10l reports 10g even when the 10l fault is earlier in tile order; after the fault is fixed, a new load starts from Unloaded and reports the next violation.

**G. States**
- **AC-45 [Unit]** In Unloaded and Invalid every gated query (walkable, blocked, region, anchors, bounds, spawn) returns an error result naming the state; in Ready it answers; a spy hook shows a query during validation returns an error naming Validating; the pure helpers are not gated.
- **AC-46 [Unit]** Transitions Unloaded → Validating → Ready, Validating → Invalid on failure, Invalid → Unloaded on a new load, and Ready → Unloaded on unload; the map exposes no mutating operation.
- **AC-47 [Unit]** An Invalid load reports that the island may not start.
- **AC-48 [Integration, deferred, blocked on the Scene Flow GDD]** The island scene does not start when the map is Invalid.

**H. Anchor and marker data**
- **AC-49 [Unit]** The anchor list exposes exactly `id`, `tile`, `region`, `waterType`, `maxPoolSize` and `shoreTile`, in file order, identically on every load.
- **AC-50 [Unit]** Every id in a committed manifest of released anchor ids is still present; added anchors are allowed.
- **AC-51 [Unit]** A `house_door` marker has no effect on validation or queries.

**I. Tuning data**
- **AC-52 [Unit]** The default data loads and equals the constants table in Formulas.
- **AC-53 [Unit]** For every tuning key, the low and high safe-range ends (inclusive) are accepted and a value just outside fails naming the key; a missing key, an unknown key and a wrongly typed value each fail naming the key.

**J. Content and integration (the shipped map)**
- **AC-54 [Integration]** The shipped island map passes validation with the real constants file. This gates the map-authoring story, not the framework story.
- **AC-55 [Integration]** On the shipped map: 4 to 6 houses including exactly one Tackle Shop; the longest straight run of pier planks is at least `PIER_MIN_LEN`; at least one Harbour tile is 4-adjacent to a pier plank; the spawn is a sand tile in the SW region.
- **AC-56 [Visual]** Screenshots show the sand ring, the forest in the west, the village, the pond and the pier; signed off by `art-director` and `level-designer`.
- **AC-57 [Manual]** The exported web build loads the map file and reaches Ready, with a retained log or screenshot. Whether the map data file is included in the web export is **unverified** and must be checked (Open Questions).

**K. Performance (deterministic work bounds, not wall-clock timing)**
- **AC-58 [Unit]** `blocked(rect)` examines at most the tiles of `rectTiles ∩ map`: an 8 × 6 foot box examines at most 4 tiles, and a rectangle larger than the map is blocked with zero tile probes (asserted with a probe counter).
- **AC-59 [Unit]** Validation visits at most 8 × 4096 tiles in total (one spawn flood-fill, one sea flood-fill, never one per anchor), and pairwise spacing checks never exceed N(N − 1) / 2 and run only after the count check passes.
- **AC-60 [Manual, ADVISORY]** Validation time on a web export is measured and the result retained; there is no pass threshold until a load-time budget exists (Open Questions).

**Provisional coverage.** AC-21 and AC-48 depend on GDDs that do not exist yet. AC-55 and AC-56 cannot run until the island is authored. AC-57 depends on web-export behaviour the engine reference does not document.

## Open Questions

No sprint or milestone dates exist yet, so targets are stated relative to the workflow.

| # | Question | Owner | Target |
|---|---|---|---|
| 1 | Implement the map with `TileMapLayer` or a custom data structure? The `TileSet` physics-layer API, tile collision shapes and y-sorting are NOT SOURCEABLE from the engine reference | godot-specialist | ADR in `/create-architecture` |
| 2 | Map authoring format (a text grid, Tiled import, or the engine's editor) and where the data file lives; is a non-resource data file included in the web export? UNVERIFIED (AC-57) | godot-specialist | ADR in `/create-architecture` |
| 3 | Does shallow water slow the player? | game-designer | Player Character & Movement GDD |
| 4 | Foot-box width against one-tile-wide corridors; the content brief avoids them except at doors | game-designer | Player Character & Movement GDD |
| 5 | The camera must clamp to the map; confirm how much of the deep-water border may show | game-designer | Camera & Portrait Viewport GDD |
| 6 | Should pool types use the Harbour region, and how large is it? | game-designer | Fish & Pool Data GDD |
| 7 | Validation checks only global anchor counts. Should rare pool types (for example one that only spawns in the north-west at night) require large-capable anchors in their region? | systems-designer | Fish & Pool Data GDD |
| 8 | Should validation require `door_front` to be 4-adjacent to `shop_door`? It is currently a gap | level-designer | When the island is authored |
| 9 | Who handles interaction at `shop_door`? (Also open in the Input GDD) | game-designer | When the Shop GDD is authored |
| 10 | Load-time budget for map validation on a phone browser; AC-60 has no threshold without one | producer | Before the first sprint plan |
| 11 | Implementation test seams the architecture must provide: pure static functions with injected constants; a grid object usable without the Ready state; separate parse, validate and file-read steps; a result type with code, check and subject; a constants object with a separate range validator; a probe counter and a spy hook; a fixture builder; a committed manifest of released anchor ids | lead-programmer | ADR in `/create-architecture` |
