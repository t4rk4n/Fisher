# Systems Index: Fisher

> **Status**: Approved (system set, dependencies and priorities confirmed by the user)
> **Created**: 2026-10-27
> **Last Updated**: 2026-11-29
> **Source Concept**: design/gdd/game-concept.md (Draft, 2026-11-29; the brief and PLAN.md hold supporting detail)

---

## Overview

Fisher is a portrait 2D top-down game for browsers and phones. The player walks a small island, finds one of eight always-alive fishing pools, checks how hard it is for them, picks a lure, and wins a power-bar duel against the fish. The catch is sold to buy better gear and lures, and it earns XP and Fishdex entries. The mechanical scope is therefore two loops joined by a catch: a **world loop** (walk, spot a pool, enter) and a **duel loop** (decide the catch, fight it), with an **economy and progression layer** that feeds gear back into how hard the next duel is. Twenty-four systems cover this: 17 for the first playable and 7 more for the vertical slice. No pillars file exists, so priorities follow the core loop. Items the brief deliberately excludes (day/night tint, hat collection screen, pool map, audio, real art) are not systems here.

**What each system is for**

- **Input & Touch Controls** — One input state for keyboard (WASD/arrows, E, Space) and touch (virtual joystick, action button, hold-anywhere to raise the bar). Everything else reads it and never reads raw events.
- **Scene Flow & Transitions** *(inferred)* — Owns which scene is active (overworld, fishing duel), the transitions between them, and pausing. The island and the duel are separate scenes, so something must own the switch.
- **Player Character & Movement** — Top-down 8-direction movement with a small foot-box collision, four facings, and a walk animation. It wears the Yellow Hat from the start.
- **Island World & Collision** — The hand-authored 64×64 island: ground, objects, collision, named regions and the pool anchors the spawner uses.
- **Camera & Portrait Viewport** *(inferred)* — The 9:16 portrait stretch for web and phones, the follow camera, and clamping to the map edge.
- **World Clock** — Time of day (dawn, day, dusk, night), about 24 real minutes per day, running only on the island. It drives spawn weights; the visual tint is out of scope.
- **Pool Spawner** — Keeps 8 pools alive, picks type, size and anchor by region and time weights (plus hat boosts), expires pools after 2–4 minutes, removes a pool once fished, and respawns after a few seconds.
- **Pool Interaction & Entry** — Detects when the player is near a pool, checks they can fish (Pole, Reel and Line equipped), shows the prompt with the difficulty rating, and starts the fishing scene on the button press.
- **Fishing Duel** — The 30-second power-bar duel: a power bar that rises while held and falls on release, with a darker tip that must touch a never-still fish bar, line meters, and difficulty-dependent pull-back. It plays out a catch that was already decided.
- **Catch Roller** — Decides the whole catch when the lure is confirmed: species, individual size, quality, start meters (20–30 m for every fish), fish bar size, tier-based speed and drift, tip size, and the rating for this fish.
- **Difficulty Rating** — Combines player power (level plus all gear) with a fish's challenge into Easy / Medium / Hard / Super hard, for both pools and individual fish. It is a pure function, which avoids a loop with the Catch Roller.
- **Fish & Pool Data** *(inferred)* — The data tables for fish species and pool types: bar size, tip factor, pull-back, challenge, XP, sell price, the rating tiers' bar speed and drift, and each pool type's region and time weights.
- **Angler XP & Level** — XP from catches, the level curve, and the small level bonus that feeds player power.
- **Fishdex** — The collection log of species caught, with count, best size and best quality. Basic version only.
- **Gear & Stat Engine** — Pole, Reel and Line definitions and the pure function that combines equipped items (and the level bonus) into effective stats. It reads level as an input; until Angler XP exists the first playable runs at level 1.
- **Lures** — Consumable lures with three effects (lower start meters, quality bonus, bigger fish bar). One is spent per cast, even if the fish escapes.
- **Hats** — Hat definitions with luck, species and pool-spawn boosts and quality bonus. The Yellow Hat has no stats; 2–3 more are added for the slice.
- **Inventory & Currency** *(inferred)* — Holds equipped gear IDs, the gear bag, lure counts, owned hats, the cooler of caught fish and coins. It stores IDs only, which keeps it separate from the Gear definitions.
- **Shop** — Selling fish at quality-adjusted prices, buying gear, lures and hats (a bought piece or hat is worn at once, with an undo), and the interaction at the shop door.
- **Save & Load** — Versioned persistence of position, world clock, level and XP, Fishdex, and inventory. Pools are not saved; they are re-rolled on load.
- **HUD & Interaction Prompt** *(inferred)* — Coins, level, a clock icon and the near-pool prompt with name, size, difficulty and time left.
- **Lure Picker & Catch Result** — The screen before the duel (choose a lure, see difficulty per lure) and the card after it (species, size, quality, XP).
- **Inventory & Equipment Screen** — The five slots, the bag, and the effective-stat summary with before/after deltas when comparing gear.
- **Shop & Fishdex Screens** *(inferred)* — The player-facing screens for the Shop and the Fishdex.

**Cross-tier note.** Gear & Stat Engine (MVP) takes the player's level as an input, but Angler XP & Level is a Vertical Slice system. The Gear GDD defines level as a parameter with a default of 1 and, since amendment X1 (2026-11-17), obtains the level bonus from the pure function `level_bonus_for` that the Angler XP GDD defines. In the first playable that function is a stub returning 0, which is exact at level 1, so MVP does not wait on the slice; the real function arrives with Angler XP & Level.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Input & Touch Controls | Core | MVP | Approved | design/gdd/input-touch-controls.md | — |
| 2 | Scene Flow & Transitions (inferred) | Core | MVP | In Review | design/gdd/scene-flow-transitions.md | Input & Touch Controls, Island World & Collision (soft) |
| 3 | Player Character & Movement | Core | MVP | Needs Revision | design/gdd/player-character-movement.md | Input & Touch Controls, Island World & Collision |
| 4 | Island World & Collision | Core | MVP | Designed | design/gdd/island-world-collision.md | — |
| 5 | Camera & Portrait Viewport (inferred) | Core | MVP | Designed | design/gdd/camera-portrait-viewport.md | Island World & Collision |
| 6 | World Clock | Core | MVP | Designed | design/gdd/world-clock.md | — |
| 7 | Pool Spawner | Gameplay | MVP | Designed | design/gdd/pool-spawner.md | Island World & Collision, World Clock, Fish & Pool Data |
| 8 | Pool Interaction & Entry | Gameplay | MVP | Needs Revision | design/gdd/pool-interaction-entry.md | Player Character & Movement, Pool Spawner, Difficulty Rating, Catch Roller (adjusted fish table), Gear & Stat Engine, Fish & Pool Data, Inventory & Currency, Scene Flow & Transitions, Input & Touch Controls, Island World & Collision (soft) |
| 9 | Fishing Duel | Gameplay | MVP | Needs Revision | design/gdd/fishing-duel.md | Catch Roller, Difficulty Rating (through the plan), Gear & Stat Engine, Scene Flow & Transitions, Input & Touch Controls, Pool Spawner, Inventory & Currency, Lures, Angler XP & Level (soft until built; the `award` call and `get_level()`, amendment X2) |
| 10 | Catch Roller | Gameplay | MVP | Needs Revision | design/gdd/catch-roller.md | Fish & Pool Data, Difficulty Rating, Gear & Stat Engine (data contract), Lures (data contract); the hat effects arrive as arguments, so no dependency on Hats |
| 11 | Difficulty Rating | Gameplay | MVP | Needs Revision | design/gdd/difficulty-rating.md | Fish & Pool Data, Gear & Stat Engine |
| 12 | Fish & Pool Data (inferred) | Gameplay | MVP | Needs Revision | design/gdd/fish-and-pool-data.md | — |
| 13 | Angler XP & Level | Progression | Vertical Slice | Needs Revision | design/gdd/angler-xp-level.md | — (species xp and the two multipliers arrive as plain numbers) |
| 14 | Fishdex | Progression | Vertical Slice | Approved | design/gdd/fishdex.md | Fish & Pool Data, Inventory & Currency (soft; Catch Roller is indirect only) |
| 15 | Gear & Stat Engine | Economy | MVP | Needs Revision | design/gdd/gear-stat-engine.md | Angler XP & Level (its pure function `level_bonus_for`; the level is an argument, and a stub returning 0 stands in until Angler XP & Level is built, amendment X1) |
| 16 | Lures | Economy | MVP | Needs Revision | design/gdd/lures.md | — |
| 17 | Hats | Economy | Vertical Slice | Approved | design/gdd/hats.md | Fish & Pool Data (pool-type ids at load, by argument) |
| 18 | Inventory & Currency (inferred) | Economy | MVP | Needs Revision | design/gdd/inventory-currency.md | Gear & Stat Engine, Lures, Hats, Fish & Pool Data |
| 19 | Shop | Economy | Vertical Slice | Approved | design/gdd/shop.md | Inventory & Currency, Gear & Stat Engine, Lures, Hats, Fish & Pool Data, Scene Flow & Transitions, Island World & Collision (soft), Player Character & Movement (soft), Input & Touch Controls (soft), Pool Interaction & Entry (soft) |
| 20 | Save & Load | Persistence | Vertical Slice | In Review | design/gdd/save-load.md | Player Character & Movement, World Clock, Angler XP & Level, Fishdex, Inventory & Currency, Scene Flow & Transitions |
| 21 | HUD & Interaction Prompt (inferred) | UI | MVP | Approved | design/gdd/hud-interaction-prompt.md | Pool Interaction & Entry, Scene Flow & Transitions, Input & Touch Controls, Inventory & Currency, Camera & Portrait Viewport, World Clock (soft), Fish & Pool Data (through the prompt record), Angler XP & Level (soft until built; `level`, `level_progress` and the MAX state, amendment X3) |
| 22 | Lure Picker & Catch Result | UI | MVP | Needs Revision | design/gdd/lure-picker-catch-result.md | Fishing Duel, Catch Roller, Lures, Inventory & Currency, Difficulty Rating, Fish & Pool Data, Input & Touch Controls, Scene Flow & Transitions, HUD & Interaction Prompt (soft, badge look and action-button rectangle), Angler XP & Level (soft until built; `xp`, `levels_gained` and `level_after`, amendment X4), Fishdex (soft, provisional) |
| 23 | Inventory & Equipment Screen | UI | Vertical Slice | Approved | design/gdd/inventory-equipment-screen.md | Inventory & Currency, Gear & Stat Engine, Lures, Hats, Input & Touch Controls, Scene Flow & Transitions, Angler XP & Level (soft; `get_level()` for `compute` and "Lv N"), Fish & Pool Data (soft; pool names for the hat words), HUD & Interaction Prompt (soft; the Bag button and the action-button rectangle), Shop & Fishdex Screens (soft; shared strings) |
| 24 | Shop & Fishdex Screens (inferred) | UI | Vertical Slice | Approved | design/gdd/shop-fishdex-screens.md | Shop, Fishdex, Input & Touch Controls, Scene Flow & Transitions, Inventory & Currency, Fish & Pool Data, HUD & Interaction Prompt (soft) |

---

## Categories

| Category | Description | Systems |
|----------|-------------|---------|
| **Core** | Foundation systems everything depends on | Input & Touch Controls, Scene Flow & Transitions, Player Character & Movement, Island World & Collision, Camera & Portrait Viewport, World Clock |
| **Gameplay** | The systems that make the game fun | Pool Spawner, Pool Interaction & Entry, Fishing Duel, Catch Roller, Difficulty Rating, Fish & Pool Data |
| **Progression** | How the player grows over time | Angler XP & Level, Fishdex |
| **Economy** | Resource creation and consumption | Gear & Stat Engine, Lures, Hats, Inventory & Currency, Shop |
| **Persistence** | Save state and continuity | Save & Load |
| **UI** | Player-facing information displays | HUD & Interaction Prompt, Lure Picker & Catch Result, Inventory & Equipment Screen, Shop & Fishdex Screens |

Audio, Narrative and Meta categories are omitted: audio is out of scope, there is no story, and onboarding is not yet planned.

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha milestone | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Beta / Release | Design as needed |

Nothing is currently assigned to Alpha or Full Vision: every system in the brief's MVP list is either in the first playable (17) or the vertical slice (7). Deferred items (hat collection screen and 30+ hats, pool map, audio, day/night tint, real art) will be added as systems when they are scheduled.

---

## Dependency Map

### Foundation Layer (no dependencies)

1. **Input & Touch Controls** — one input state for keyboard and touch; nothing else is possible without it
2. **Island World & Collision** — the map, regions and pool anchors that the world and spawner stand on
3. **World Clock** — time of day, a pure counter other systems read
4. **Fish & Pool Data** — the species and pool-type tables everything about catches reads
5. **Lures** — consumable definitions (pure data)
6. **Hats** — hat definitions (pure data)
7. **Angler XP & Level** — pure level and XP rules

### Core Layer (depends on foundation)

1. **Player Character & Movement** — depends on: Input & Touch Controls, Island World & Collision
2. **Camera & Portrait Viewport** — depends on: Island World & Collision
3. **Gear & Stat Engine** — depends on: Angler XP & Level for its pure function `level_bonus_for` (the level is an argument; a stub returning 0 stands in until that system is built; it also produces player power for Difficulty Rating)
4. **Inventory & Currency** — depends on: Gear & Stat Engine, Lures, Hats (item definitions, by ID), Fish & Pool Data (species and quality ids)
5. **Difficulty Rating** — depends on: Fish & Pool Data, Gear & Stat Engine (the level reaches it through player power, so no direct dependency on Angler XP & Level)
6. **Pool Spawner** — depends on: Island World & Collision, World Clock, Fish & Pool Data (the hat boost arrives as an argument, so no dependency on Hats)
7. **Scene Flow & Transitions** — depends on: Input & Touch Controls (it sets the input context), Island World & Collision (soft, it loads the map)

### Feature Layer (depends on core)

1. **Pool Interaction & Entry** — depends on: Player Character & Movement, Pool Spawner, Difficulty Rating, Catch Roller (adjusted fish table), Gear & Stat Engine, Fish & Pool Data, Inventory & Currency, Scene Flow & Transitions, Input & Touch Controls, Island World & Collision (soft, tile size, pool radii and the shore limit)
2. **Catch Roller** — depends on: Fish & Pool Data, Difficulty Rating (Gear & Stat Engine, Lures and the hat effects are arguments, so no build dependency on them)
3. **Fishing Duel** — depends on: Catch Roller, Difficulty Rating, Gear & Stat Engine, Scene Flow & Transitions, Input & Touch Controls, World Clock (soft, sky), Angler XP & Level (soft until built; the `award` call and `get_level()`)
4. **Fishdex** — depends on: Fish & Pool Data, Inventory & Currency (soft; the Catch Roller is indirect only)
5. **Shop** — depends on: Inventory & Currency, Gear & Stat Engine, Lures, Hats, Fish & Pool Data, Scene Flow & Transitions, Island World & Collision (soft, door marker), Player Character & Movement (soft, feet point), Input & Touch Controls (soft, `interact`), Pool Interaction & Entry (soft, it has first claim on `interact`)

### Presentation Layer (depends on features)

1. **HUD & Interaction Prompt** — depends on: Pool Interaction & Entry, Scene Flow & Transitions, Input & Touch Controls, Inventory & Currency, Camera & Portrait Viewport, World Clock (soft), Fish & Pool Data (through the prompt record), Angler XP & Level (soft, provisional)
2. **Lure Picker & Catch Result** — depends on: Fishing Duel, Catch Roller, Lures, Inventory & Currency, Difficulty Rating, Fish & Pool Data (display names, quality stars, rating badges), Input & Touch Controls, Scene Flow & Transitions, HUD & Interaction Prompt (soft), Angler XP & Level (soft until built), Fishdex (soft, provisional)
3. **Inventory & Equipment Screen** — depends on: Inventory & Currency, Gear & Stat Engine, Lures, Hats, Input & Touch Controls, Scene Flow & Transitions, Angler XP & Level (soft), Fish & Pool Data (soft), HUD & Interaction Prompt (soft), Shop & Fishdex Screens (soft, shared strings)
4. **Shop & Fishdex Screens** — depends on: Shop, Fishdex, Input & Touch Controls, Scene Flow & Transitions

### Polish Layer (depends on everything stateful)

1. **Save & Load** — depends on: Player Character & Movement, World Clock, Angler XP & Level, Fishdex, Inventory & Currency

**Bottleneck systems** (many others depend on them, so design them carefully): Input & Touch Controls (9 dependents), Island World & Collision (3 hard, 3 soft; Fish & Pool Data checks its region ids by a test-time contract, not a build dependency), Fish & Pool Data, Gear & Stat Engine, Inventory & Currency, Catch Roller, Difficulty Rating.
**Leaf systems** (nothing depends on them, so they can be designed last): Save & Load, Shop & Fishdex Screens, Lure Picker & Catch Result, Inventory & Equipment Screen.

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | Input & Touch Controls | MVP | Foundation | game-designer, godot-specialist | S |
| 2 | Island World & Collision | MVP | Foundation | level-designer, game-designer | L |
| 3 | Scene Flow & Transitions | MVP | Core | game-designer, godot-specialist | S |
| 4 | World Clock | MVP | Foundation | systems-designer | S |
| 5 | Fish & Pool Data | MVP | Foundation | systems-designer, economy-designer | M |
| 6 | Lures | MVP | Foundation | economy-designer | S |
| 7 | Player Character & Movement | MVP | Core | game-designer, godot-specialist | M |
| 8 | Camera & Portrait Viewport | MVP | Core | godot-specialist | S |
| 9 | Gear & Stat Engine | MVP | Core | systems-designer | M |
| 10 | Inventory & Currency | MVP | Core | systems-designer, economy-designer | M |
| 11 | Difficulty Rating | MVP | Core | systems-designer | M |
| 12 | Pool Spawner | MVP | Core | systems-designer, level-designer | M |
| 13 | Pool Interaction & Entry | MVP | Feature | game-designer | S |
| 14 | Catch Roller | MVP | Feature | systems-designer | M |
| 15 | Fishing Duel | MVP | Feature | game-designer, systems-designer | L |
| 16 | HUD & Interaction Prompt | MVP | Presentation | ux-designer | S |
| 17 | Lure Picker & Catch Result | MVP | Presentation | ux-designer | L |
| 18 | Angler XP & Level | Vertical Slice | Foundation | systems-designer | S |
| 19 | Hats | Vertical Slice | Foundation | economy-designer, systems-designer | M |
| 20 | Fishdex | Vertical Slice | Feature | game-designer | S |
| 21 | Shop | Vertical Slice | Feature | economy-designer | M |
| 22 | Inventory & Equipment Screen | Vertical Slice | Presentation | ux-designer | M |
| 23 | Shop & Fishdex Screens | Vertical Slice | Presentation | ux-designer | M |
| 24 | Save & Load | Vertical Slice | Polish | game-designer, godot-specialist | M |

Effort estimates: S = 1 session, M = 2–3 sessions, L = 4+ sessions. The Fishing Duel was prototyped on 2026-11-29 (verdict PROCEED, `prototypes/fishing-duel-concept/REPORT.md`).

---

## Circular Dependencies

None found. Two near-cycles were resolved by contract and must be honored in the GDDs:

- **Inventory & Currency ↔ Gear & Stat Engine.** Inventory stores items that Gear defines, and the stat engine reads the equipped items. Resolution: Gear is a pure function over equipped item definitions passed in by the caller, and Inventory holds IDs only.
- **Catch Roller ↔ Difficulty Rating.** The roller needs a rating, and the rating needs the rolled quality and meters. Resolution: Difficulty Rating is a pure function of (fish challenge, quality, start meters, player power) that the roller calls after rolling. The pool-level rating uses only the pool's fish table and never calls the roller.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|------------------|------------|
| Fishing Duel | Design | The game rides on how the bar feels. The 2026-11-29 prototype proved the feel for one tester on keyboard and mouse; still open: Hard and Super hard pull-back at starter gear, a fresh player, and phone touch | A second, fresh tester; a phone test in the web-export spike; tune pull-back by gear, fish and lure |
| Difficulty Rating | Design | One number from level, gear and fish challenge must feel fair across the whole progression | Pure function with a printed balance table (fish × gear × level); tunable thresholds |
| Pool Spawner | Design | Weighted random with a fixed count and single-use pools can feel empty, repetitive or unfair | Simulation tests of the weights (region and time) and of the constant count |
| Island World & Collision | Scope | Hand-authoring a 64×64 map and 40–60 anchors is the largest content task in the MVP | Start with a small test map and grow it; validate anchors automatically |
| Input & Touch Controls | Technical | Virtual joystick and hold-anywhere on phone browsers via the Godot web export | Early web-export smoke test on a real phone; the pinned 4.7 `VirtualJoystick` node is a candidate to verify |
| Camera & Portrait Viewport | Technical | The 9:16 stretch and pixel scaling must behave on desktop and phone browsers | Early web-export smoke test; Compatibility renderer for WebGL 2 |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 24 |
| Design docs started | 24 |
| Design docs reviewed | 2 |
| Design docs approved | 2 |
| MVP systems designed | 17/17 |
| Vertical Slice systems designed | 7/7 |

---

## Next Steps

- [x] Review and approve this systems enumeration
- [ ] Design MVP-tier systems first (use `/design-system [system-name]`), starting with Input & Touch Controls
- [x] Prototype the Fishing Duel with `/prototype` to validate the bar feel (2026-11-29, PROCEED)
- [x] Amend the four duel GDDs (Catch Roller, Fishing Duel, Gear & Stat Engine, Fish & Pool Data) and the registry from the prototype report (2026-11-29)
- [ ] Run `/design-review` on each completed GDD
- [ ] Run `/gate-check technical-setup` when MVP systems are designed
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production
