# Fisher – Game Plan

> Working title: **Fisher** (easy to rename later – see §2.1). A browser fishing RPG. You are a fisher on a small island, progressing Pokémon-style:
> explore, find fishing pools that appear around the island, catch fish, fill your **Fishdex**, upgrade gear, collect hats, level up.
>
> This document is the single source of truth for scope, design and build order.
> Check items off (`[x]`) as we go. Numbers in the tuning tables are **starting values** – expect to adjust them while playtesting.
>
> **Revision 3** – updated from your answers to the revision-2 questions (fish bar, level + gear, pool lifetime, lures, clock, first hat). **Everything I had to assume while doing that is listed at the very end (§13) for you to review.**

---

## 0. Confirmed decisions

| #   | Topic                             | Decision                                                                                                                                                                     |
| --- | --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D1  | Gear slots                        | **Pole** (rod), **Reel**, **Line**, **Lure**, **Hat**                                                                                                                        |
| D2  | Fishing pools in the world        | Spots in the water you can fish. Called **pools** in code/UI                                                                                                                 |
| D3  | Orientation                       | **Portrait 9:16**, playable on a phone held vertically; centred portrait column on desktop                                                                                   |
| D4  | Art                               | Retro pixel art, 16×16 tiles, top-down like old Zelda. Code-drawn placeholder pixel art first; real art can replace it later                                                 |
| D5  | Tech                              | **Vite + React 19 + TypeScript (strict) + SCSS modules**, canvas 2D for the game, React DOM for menus/HUD. Same setup as the `christmas` project                             |
| D6  | Entering a pool                   | **Not automatic.** When you are close to a pool and _able_ to fish, a prompt appears and you **press a button** (`E` / action button) to enter the fishing view              |
| D7  | Persistence                       | `localStorage`, versioned. No backend                                                                                                                                        |
| D8  | Game name                         | **Fisher** for now, built so it can be changed in one place                                                                                                                  |
| D9  | No hard area/pool gating          | **Nobody is locked out of any pool.** Each pool shows how hard it is _for you right now_ (Easy / Medium / Hard / Super hard), and you can always try it                      |
| D10 | Difficulty comes from your power  | Difficulty rating = f(**your level + all your gear**) vs the fish/pool. See §6                                                                                               |
| D11 | Pull-back depends on difficulty   | Easy / Medium: meters **just stop** when you miss the fish bar. Hard: meters **increase slowly**. Super hard: meters **increase fast**                                       |
| D12 | Pools are random, not fixed zones | Pools **spawn randomly** around the island; each kind of fish/pool has a **higher chance** in certain places and at certain times (e.g. "only north-west, at night"). See §5 |
| D13 | Pools vary in size and colour     | **Size** and **colour** vary; colour tells you what kind of fish it holds. See §4–5                                                                                          |
| D14 | Lures are consumables             | Bought in the shop, **1 used per fishing attempt**, you are **asked which lure to use** at the start of the fishing mini-game                                                |
| D15 | Hats are collectibles             | Hats give **luck**; some boost the spawn rate of certain fish and fish quality. **Many hats to collect**                                                                     |
| D16 | Fish bar size and speed           | **Bigger fish → smaller bar. Smaller fish → faster-moving bar.** A **better lure makes the bar bigger**; **Pole and Line slow the bar's movement down**                      |
| D17 | The catch is decided up front     | Species, size and **quality are rolled when you cast**, before the fight. Higher quality means a **smaller bar** (a Perfect fish is harder than a Normal one of the same kind) |
| D18 | Level + gear combine              | An XP-based **angler level** exists, and **level + all gear combine** into the player power that sets the difficulty rating (§6)                                             |
| D19 | Pull-back uses the hooked fish    | The fight's pull-back behaviour follows the **hooked fish's own rating**, not the pool's                                                                                     |
| D20 | Pools: constant count, short-lived | A **fixed number of pools** is always alive. A pool **disappears after a timeout**, or **as soon as you have fished it**; a **new one spawns a few seconds later**. A **map showing the pools** is a future feature (spawner keeps the data ready) |
| D21 | Lure is always spent              | The lure is consumed when you confirm it, **even if the fish escapes**                                                                                                       |
| D22 | Day length and clock              | **~24 real minutes per day**; the clock **only runs while you are walking around** (frozen in fishing and menus)                                                             |
| D23 | First hat                         | You start the game with a **plain yellow hat that has no stats**                                                                                                             |

---

## 1. Game overview

### 1.1 Core loop

```
Explore island → spot a pool that has spawned → check its difficulty → press the button
      ↑                                              → choose a lure → fish (skill minigame) → catch
      │                                                                                            │
      └── level up / new gear / new hats / more lures ← sell fish + XP ←───────────────────────────┘
```

### 1.2 Pokémon-style progression, translated to fishing

| Pokémon                            | Fisher                                                                                |
| ---------------------------------- | ------------------------------------------------------------------------------------- |
| Catching Pokémon                   | Catching fish with a skill minigame                                                   |
| Roaming/random encounters          | **Pools spawn randomly**, biased by place and time of day                             |
| Pokédex                            | **Fishdex** – every species, silhouette until caught, best size, best quality, count  |
| Trainer level                      | **Angler level** (XP from catches)                                                    |
| "This route is too strong for you" | Per-pool **difficulty rating** shown to you (Easy → Super hard) – you may still enter |
| Items and held items               | **Gear** in 5 slots, **lures** (consumables), **hats** (collection)                   |
| Poké Mart                          | **Tackle shop** in a village house                                                    |
| Gym leaders / badges               | _(later)_ **Tournaments**, each rewarding a badge and a gear piece/hat                |
| Legendary Pokémon                  | _(later)_ rare **boss fish** that only spawn under special conditions                 |

### 1.3 Scope of the first playable (MVP)

- One island, walkable, with grass, trees, small houses, small roads, and sea.
- Randomly spawning fishing pools of different sizes and colours, with a day/night cycle that influences what spawns.
- **3 fish sizes** to start: **Small / Medium / Large**.
- The full fishing minigame (power bar + moving fish bar + line meters + 30 s timer), with difficulty-dependent pull-back.
- Inventory: 5 gear slots + bag, lures, a small collection of hats.
- XP / level, Fishdex, fish quality, selling, one shop, save/load.

---

## 2. Technical design

### 2.1 Stack, setup and renaming the game

- `package.json` mirrors `christmas`: `react@19`, `react-dom@19`, `vite@8`, `@vitejs/plugin-react`, `sass`, `typescript@5.9`.
- Added for this project: `vitest` (unit tests for pure game logic only).
- `tsconfig.json`: copy the strict settings from `christmas`.
- `vite.config.ts`: dev server on a fixed port (proposed **3010**, `strictPort`), `build.outDir = "build"`.
- Scripts: `start`, `build` (`tsc && vite build`), `serve`, `test`.
- **Easy renaming:** the display name lives in **one place**, `.env` → `VITE_GAME_NAME=Fisher`.
  - `index.html` uses `%VITE_GAME_NAME%` for the `<title>` (Vite substitutes it at build time).
  - `src/config/gameInfo.ts` exports `GAME_NAME` (read from the env var) and is the only place UI code gets the name from (title screen, about dialog, PWA manifest later).
  - The **save key is a fixed internal id** (`"fisher-save"`), _not_ derived from the name, so renaming the game never wipes players' saves.
  - The only other rename touchpoint is the `name` field in `package.json` (cosmetic).

### 2.2 Rendering model

- **Internal resolution: 180 × 320** (9:16). The canvas is scaled up with CSS (`image-rendering: pixelated`) to fit the screen → crisp retro pixels, cheap fill-rate, identical gameplay on every device.
- Tile size **16 px** → roughly 11 × 20 tiles visible. Camera follows the player and clamps to map edges.
- Container uses `100dvh`, `touch-action: none`, `user-select: none`, viewport meta `user-scalable=no`, so a phone does not scroll or zoom while playing.
- Static tile layers are **pre-rendered to an offscreen canvas** once; each frame blits the visible window plus animated overlays (water shimmer, tree sway, pool ripples) and the **day/night tint**.
- **React DOM overlays** at native resolution (crisp text) for: HUD, interaction prompt, lure picker, inventory, shop, Fishdex, hat collection, catch-result card. The canvas draws the world and the fishing scene (including the power bar, drawn in-canvas so it stays perfectly in sync with the sim).

### 2.3 Architecture

```
React (App, overlays, menus)
   │ reads snapshots / sends intents
Game runtime  (useGameLoop hook – fixed timestep like christmas, 1/120 s)
   │
Scene manager ── Overworld scene ─┐   (world clock, pool spawner, player, camera)
              └─ Fishing scene   ─┤   (state machine + fight sim)
                                  │   each scene = { update(dt, input), render(ctx) }
Pure logic (no React, no DOM, unit-testable):
   world, collision, pool spawner, difficulty rating, fishing sim, loot, quality, progression, stats
```

- **Pure logic modules take an injected RNG** (seeded, e.g. mulberry32) so spawning, loot rolls and the fishing sim are deterministic in tests.
- **Input layer** merges keyboard, touch joystick/buttons and (later) gamepad into one `InputState { moveX, moveY, action, hold, back, menu }`. Scenes never read raw events.
- **Game state** (`PlayerState`: position, level, xp, coins, inventory, equipment, lures, hats, fishdex, world clock, flags) is one serialisable object; the save system JSON-serialises it with a `version` field and a migration hook.
- **Data-driven content**: fish, pool types, gear, lures and hats are plain data tables in `src/data/` so adding a hat or a fish never touches engine code.

### 2.4 Proposed folder layout

```
C:\Games\Fisher
├─ PLAN.md
├─ .env                          (VITE_GAME_NAME=Fisher)
├─ index.html
├─ package.json / tsconfig.json / vite.config.ts
├─ public/                       (later: sprites, audio)
└─ src/
   ├─ main.tsx
   ├─ App.tsx                    (shell: canvas + overlays + scene switch)
   ├─ config/
   │  └─ gameInfo.ts             (GAME_NAME, SAVE_KEY, version)
   ├─ core/
   │  ├─ constants.ts            (VIEW_W=180, VIEW_H=320, TILE=16, STEP)
   │  ├─ rng.ts                  (seeded RNG)
   │  ├─ input.ts                (keyboard + touch → InputState)
   │  ├─ useGameLoop.ts          (rAF + fixed timestep)
   │  ├─ sceneManager.ts
   │  └─ save.ts                 (versioned localStorage)
   ├─ world/
   │  ├─ tiles.ts                (tile ids, solidity, sprites)
   │  ├─ islandMap.ts            (hand-authored island + regions + pool anchors)
   │  ├─ collision.ts
   │  ├─ camera.ts
   │  ├─ gameClock.ts            (time of day: dawn/day/dusk/night)
   │  ├─ poolSpawner.ts          (weighted random spawning, lifetime, despawn)
   │  ├─ overworldScene.ts
   │  └─ renderWorld.ts
   ├─ player/
   │  ├─ player.ts
   │  └─ renderPlayer.ts         (draws equipped hat)
   ├─ fishing/
   │  ├─ fishingSim.ts           (power bar, fish bar, meters, timer – PURE)
   │  ├─ fishingScene.ts         (state machine: lure pick → cast → wait → hooked → fight → result)
   │  ├─ renderFishing.ts
   │  └─ loot.ts                 (which fish bites, start meters, quality)
   ├─ data/
   │  ├─ fish.ts                 (species)
   │  ├─ poolTypes.ts            (colour, fish table, preferred regions/times)
   │  ├─ gear.ts                 (poles, reels, lines)
   │  ├─ lures.ts                (consumable lures)
   │  └─ hats.ts                 (collectible hats)
   ├─ progression/
   │  ├─ stats.ts                (computeFishingStats from gear + level + hat + lure)
   │  ├─ difficulty.ts           (player power, challenge, rating)
   │  ├─ xp.ts   fishdex.ts   quality.ts   shop.ts
   ├─ ui/
   │  ├─ Hud.tsx  Joystick.tsx  ActionButton.tsx  InteractPrompt.tsx
   │  ├─ LurePicker.tsx  InventoryPanel.tsx  FishdexPanel.tsx  HatCollection.tsx  ShopPanel.tsx
   │  ├─ CatchCard.tsx  Dialog.tsx
   │  └─ *.module.scss
   └─ *.test.ts                 (next to the pure modules)
```

### 2.5 Controls

| Action                                         | Keyboard                | Touch                                                                            |
| ---------------------------------------------- | ----------------------- | -------------------------------------------------------------------------------- |
| Move (overworld)                               | `W A S D` or arrow keys | Virtual joystick (appears where the thumb lands, bottom-left half of the screen) |
| **Interact – enter a nearby pool / shop door** | `E` / `Enter`           | Action button (bottom-right)                                                     |
| **Raise power (fishing)**                      | **Hold `Space`**        | **Hold anywhere / hold big button**                                              |
| Leave fishing / back / close menu              | `Esc`                   | Back button (top-left)                                                           |
| Inventory                                      | `I`                     | Bag icon (top-right)                                                             |
| Fishdex                                        | `F`                     | Book icon (top-right)                                                            |
| Hats                                           | `H`                     | Hat icon (top-right)                                                             |
| Pause                                          | `P`                     | Pause icon                                                                       |

Diagonal movement is normalised so it is not faster than straight movement. Key state is cleared on `blur` so a stuck key cannot keep the player walking (the reference game does the same).

---

## 3. World design (the island)

### 3.1 Map

- **64 × 64 tiles** (1024 × 1024 px). At ~60 px/s walking speed, crossing the island takes ~17 s.
- Hand-authored as an ASCII/char grid in `islandMap.ts`. Layers:
  1. **Ground**: deep water, shallow water, sand, grass, dirt road, plank road.
  2. **Objects**: trees, bushes, rocks, fences, houses, pier, signs.
  3. **Collision** derived from tile solidity (+ footprint rules for tall objects).
  4. **Markers**: player spawn, **pool anchors** (see below), shop door, house doors (decorative at first).
- **Regions** (labels used by the spawner, **not walls** – everything is reachable from the start): the island is divided into named regions such as `NW`, `N`, `NE`, `W`, `E`, `SW`, `S`, `SE`, plus special ones: `Pond` (inland), `Pier`, `Harbour`. Every tile belongs to a region.
- **Pool anchors**: a hand-placed list of valid water spots next to walkable shore (target ~40–60 around the island). Each anchor has `{ id, position, region, waterType: "sea" | "pond", maxPoolSize, shoreTile }`. A pool can only spawn on an anchor, which guarantees it is always **reachable** and never inside a solid tile.
- Later option: author in the **Tiled** editor and import JSON.

### 3.2 Layout sketch (not to scale)

```
 ~~~~~~~~~~~~~~~~~~~~~~~~
 ~~ NW sea ~~ N sea ~~ NE sea ~~
 ~~~~~~~ pier ═══╗ ~~~~~~
 ~~ sand ..........  ~~~
 ~~ .. forest 🌲🌲   village ⌂ ⌂ ⌂ ..~~     ⌂ = small houses
 ~~ .. 🌲🌲🌲  ══ road ══ ⌂  shop ⌂ ..~~
 ~~ .. 🌲🌲   inland pond   ..~~
 ~~ SW beach (start) ~~ S ~~ SE ~~
 ~~~~~~~~~~~~~~~~~~~~~~~~
```

- **Start**: a small house on the south-west beach.
- **Village** in the centre: 4–6 small houses, plank roads, one **Tackle Shop**.
- **Forest** to the west, **sand ring** around the island, **sea** beyond with a **pier** reaching out.
- The map edge is water (solid), so the player cannot leave the island.

### 3.3 Player movement

- 4 facings, 8-direction movement, speed ~60 px/s (tunable).
- Collision uses a small **foot box** (e.g. 10 × 6 px at the feet) so the player can walk behind tree tops and slide along walls. Axis-separated resolution (move X, resolve, move Y, resolve) – no sticking on corners.
- Walk animation: 4 frames per direction, idle frame when still. Phase 1 uses a drawn placeholder character with a 2-frame bob.
- Camera: smooth follow, clamped to map bounds.

### 3.4 Visual polish for the world

- Animated water (2–3 frame shimmer), shoreline foam, grass tufts, tree sway.
- Y-sorted drawing so the player walks **behind** trees and house roofs.
- **Day/night cycle** (see §5.4): colour tint over the world, lit windows at night.
- Optional ambience: drifting cloud shadows, small birds.

---

## 4. Fishing pools in the world

### 4.1 What a pool looks like

- A patch of **ripples/shimmer** on the water, drawn from the anchor.
- **Size**: Small / Medium / Large (visibly bigger ripple area: ~2 / 3 / 5 tiles across).
- **Colour**: tied to the **kind of fish** it holds (e.g. silver = minnows, green = reed/perch, deep blue = deep-water fish, violet = moonlit/rare). Colour is a hint, never the only signal (name + icon are shown in the prompt too).
- New pools **fade in** (sparkle) and old ones **fade out**; a pool in view that is about to disappear flickers.

### 4.2 Interacting – "close enough and able"

When the player is **within ~1.5 tiles of the shore tile** next to a pool, an **interaction prompt** appears above the action button:

```
┌──────────────────────────────┐
│ 🐟 Moonlit pool · Large      │
│ Difficulty for you:  HARD    │
│        [ E ]  Fish           │
└──────────────────────────────┘
```

- Shows: pool type name, size, **difficulty rating for this player** (§6), a small **time-left bar** (the pool will vanish when it runs out), and the button.
- **"If you are able"** means (MVP): you have a **Pole, Reel and Line equipped** (you start with these), and the pool is not mid-fade. If not able, the prompt greys out and says why ("Equip a pole first").
- Pressing the button starts the fishing scene (transition wipe). **Walking past does nothing** – no accidental entry.
- **A pool can be fished once.** It is only "used up" when you confirm a lure and cast (§7.3). If you back out at the lure picker, the pool stays.

---

## 5. Pool spawning (random, biased by place and time)

> You said: no fixed zones, more of a random chance that a certain kind of fish only/mostly spawns in e.g. the north-west and at night. This is how that is modelled.

### 5.1 Pool types

A **pool type** (data in `data/poolTypes.ts`) defines:

| Field                 | Meaning                                                                             |
| --------------------- | ----------------------------------------------------------------------------------- |
| `id`, `name`, `color` | Identity and the colour of the ripples                                              |
| `fishTable`           | Species and weights of what can bite from this pool                                 |
| `baseWeight`          | How common the type is overall                                                      |
| `regionWeights`       | Multiplier per region, e.g. `{ NW: 4, N: 1.5, Pond: 0 }` (default 1; **0 = never**) |
| `timeWeights`         | Multiplier per time-of-day phase, e.g. `{ night: 5, dawn: 1, day: 0.2, dusk: 1 }`   |
| `sizeWeights`         | Chance of Small / Medium / Large pool                                               |
| `waterType`           | `sea` or `pond` – which anchors it may use                                          |

**"Can only spawn" vs "higher chance"**: a weight of **0** in `regionWeights` or `timeWeights` means _never_; any other value just raises or lowers the chance. So both of your examples are possible per fish/pool type.

MVP pool types (placeholders, colours and numbers will be tuned):

| Pool type        | Colour | Mostly holds            | Likes                                                            |
| ---------------- | ------ | ----------------------- | ---------------------------------------------------------------- |
| **Silver shoal** | silver | Minnow, some Perch      | Anywhere, daytime                                                |
| **Reed pool**    | green  | Perch                   | Pond / west / forest side, dawn + dusk                           |
| **Deep pool**    | blue   | Perch + Pike            | North / east open sea, any time                                  |
| **Moonlit pool** | violet | Pike (some rare extras) | **North-west, strongly at night** (very rare elsewhere / by day) |

### 5.2 The spawner (`poolSpawner.ts`, pure and seeded)

```
POOL_COUNT = 8                      // always this many pools alive (tunable)

each frame the overworld runs:
    for each active pool: age += dt
        if age >= lifetime  or  pool.used (someone fished it)  → fade out, remove
    if activePools < POOL_COUNT and the respawn delay of an empty slot has elapsed:
        candidates = free anchors  (not occupied, not too close to another pool,
                                    not inside the camera view)
        for each (poolType, anchor) pair with a matching waterType:
            weight = type.baseWeight
                   × type.regionWeights[anchor.region]
                   × type.timeWeights[currentPhase]
                   × hatSpawnBoost(equippedHat, type)          // hats can raise this (§8.4)
        pick one pair by weighted random → spawn a pool of a weighted-random size
```

- **Constant count**: there are **always `POOL_COUNT` pools** (~8 to start). When one disappears, an empty "slot" starts a **respawn delay of 3–8 s**, then a new pool spawns somewhere else.
- **Lifetime**: each pool lives a random **2–4 minutes** (overworld time), with the **last ~10 s flickering** as a warning. After that it fades out.
- **Fished = gone**: the moment you confirm a lure and cast (§7.3) the pool is marked **used**; it fades out when you return to the island, whether you caught the fish or not.
- **All timers only run while you walk around the island** – they freeze in the fishing scene and in menus, exactly like the world clock (§5.4), so a pool can never vanish in the middle of a fight.
- **Never spawns in the camera view** (no visible pop-in) and never on top of the player.
- Pools are **not saved** – on load all `POOL_COUNT` pools are rolled fresh (out of view). The world clock _is_ saved.
- **Finding pools**: you have to look around. The spawner exposes a read-only list of active pools (`id`, `anchor`, `type`, `size`, `expiresAt`) so a **future map screen** (or an off-screen shimmer glint / "fish finder" gadget) can show where the pools are right now without changing the spawner.

### 5.3 Pool size and what it does

Pools are single-use, so size is about **what you get**, not how many casts you get:

| Size   | Effect on the catch (applied in §7.6)                                           |
| ------ | ------------------------------------------------------------------------------- |
| Small  | Baseline                                                                        |
| Medium | Shifts bite weights a little toward less common fish                            |
| Large  | Shifts bite weights more toward less common fish and slightly larger individuals |

### 5.4 Day/night cycle (`gameClock.ts`)

- A **world clock** with 4 phases: **dawn (5–8)**, **day (8–18)**, **dusk (18–21)**, **night (21–5)**.
- A full day lasts **~24 real minutes** (1 real minute ≈ 1 game hour; tunable). Shown in the HUD as a clock/sun-moon icon.
- The overworld gets a colour tint per phase; the fishing scene sky and water follow the same phase.
- The clock runs in the overworld; it is **frozen while in the fishing scene and in menus** so nothing important changes while you fight a fish.
- The clock is **part of the save**.

---

## 6. Difficulty rating (Easy / Medium / Hard / Super hard)

> You said: calculate a score from **level + gear**, show how hard it is for the player, but never block entering.

### 6.1 The numbers

- **Player power** `P` – one number that is **1.0 for a brand-new player with starter gear**:

```
gearScore  = combine( poleControlIndex, reelSpeedIndex, meterReductionIndex,
                      pullBackResistIndex, barSlowIndex, markerGripIndex )          // each 1.0 = starter
P          = gearScore × (1 + levelBonusPerLevel × (level − 1))                     // e.g. +2 % per level
```

Each index is the effective stat from §7.1 divided by the starter value. **Level and all gear combine** into `P` (D18). The **hat** does not change `P` (it only changes luck, spawns and quality). The **lure** is chosen per cast, so it is *not* part of the base `P`; instead the lure picker shows the **difficulty with each lure applied** (§7.3).

- **Fish challenge** `C` – a hand-authored number per species in `data/fish.ts` (Minnow 0.5, Perch 1.0, Pike 1.8 to start), nudged for **that specific fish**: its rolled start-meters inside its range and its **quality** (a higher-quality fish has a smaller bar, so roughly **+8 % per quality step**).
- **Ratio** `R = C / P`:

| R           | Rating         | Pull-back when you are _outside_ the fish bar |
| ----------- | -------------- | --------------------------------------------- |
| < 0.75      | **Easy**       | Meters **stop** (no loss)                     |
| 0.75 – 1.25 | **Medium**     | Meters **stop** (no loss)                     |
| 1.25 – 1.75 | **Hard**       | Meters **increase slowly**                    |
| ≥ 1.75      | **Super hard** | Meters **increase fast**                      |

- The **pull-back speed** itself is still reduced by your Reel and Line (§7.1), so upgrading gear helps twice: it lowers the rating and softens the penalty if you still get it.
- **Reward scales with risk**: XP multiplier ×1 / ×1.1 / ×1.3 / ×1.6 for Easy / Medium / Hard / Super hard (tunable).

### 6.2 What the player sees

- **On the interaction prompt**: the **pool's rating** = based on the weighted average challenge of the fish in its table (so a pool of mostly small fish reads Easy even if a rare big one could appear). Optionally a "?" marker if the table contains something far harder than the rating.
- **In the lure picker**: the same pool rating recomputed **for each lure** (a better lure can drop it a tier).
- **During the fight**: the **hooked fish's own rating** (D19) decides the pull-back behaviour (a rare big fish in an Easy pool can still fight like a Hard one). The rating is shown with a small badge on the fight HUD so the player understands why meters are/aren't dropping back.
- Colours for the badges: green / yellow / orange / red, **plus the word** (not colour alone).

### 6.3 Test and tuning

A unit test prints a table of **every fish × a few gear sets × levels → rating** so balance mistakes are visible immediately. Rule of thumb that the tests check: an **Easy/Medium** fish must be catchable while being _outside_ the fish bar up to ~40 % of the 30 s (since meters don't go back, only time matters).

---

## 7. Fishing mode design

### 7.1 Gear stats – every piece has more than one effect

| Slot                              | Effects (all go into the stat engine, `progression/stats.ts`)                                                                                                                                                                            |
| --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Pole**                          | **Power bar speed**: how fast the bar **rises** when you hold and how fast it **falls** when you release (more control) · **fish-bar slow-down** (the fish bar moves slower)                                                             |
| **Reel**                          | **Reel speed** (m/s that the meters drop while you are in the fish bar) · **pull-back reduction** (how much the fish can pull the line out) · **power-bar grip** (size of your power marker on the bar → easier to overlap the fish bar) |
| **Line**                          | **Meter reduction** (lowers the meters you must pull in, applied to the fish's range) · **pull-back reduction** (how much the fish can pull back) · **fish-bar slow-down** (the fish bar moves slower)                                    |
| **Lure** _(consumable, see §8.3)_ | **Starting-meters reduction** (lowers the fish's starting range) · **fish quality bonus** · **bigger fish bar**                                                                                                                          |
| **Hat** _(collectible, see §8.4)_ | **Luck** · **spawn-rate boost for certain fish/pool types** · **quality bonus** (hat-specific mixes)                                                                                                                                     |

Effective stats = base defaults + sum/product of all equipped pieces + the level bonus, in one pure function `computeFishingStats(...)` used by the sim, the difficulty rating and the UI preview.

### 7.2 Fishing view

Portrait scene (180 × 320), bottom to top:

```
┌────────────────────┐
│  sky + clouds      │  top ~25 %   (sun/dusk/stars follow the world clock)
│ ───── horizon ──── │
│  distant sea       │
│   ~ ~ ~ ~ ~        │
│      ◎ pool ripple │  pool colour + size, fish silhouette moves under the surface
│       │            │
│       │ line       │  bobber & line, in perspective (line gets shorter)
│  ~ ~ ~│~ ~ ~ ~     │
│  near water        │
│        ╲ rod       │
│         🧍 player   │  bottom: back view of the character holding the rod, wearing the hat
│  [ power bar ][fish]│  bars + meters + timer + difficulty badge
└────────────────────┘
```

- The equipped **hat** and **pole** are visible on the character.
- Transition: quick wipe/zoom from the overworld.

### 7.3 Fishing state machine

```
 Enter (button press near pool)
   → LurePicker  (choose a lure you own, or "No lure"; shows the difficulty with each lure)
        ├─ Esc / back  → leave, nothing spent, the pool stays
        └─ Confirm     → the lure is consumed, the pool is marked USED, and THE CATCH IS DECIDED
                         (species, individual size, quality, start meters, bar size and speed – §7.6)
   → Cast → Waiting (bite delay ~1–4 s; the fish is already chosen, this is only suspense)
   → Hooked (silhouette size revealed, "!" appears, rating badge shown)
   → Fight (30 s countdown) ─┬─ meters reach 0 → Caught  → result card (species, size, quality, XP)
                             └─ timer reaches 0 → Escaped → "It got away…"
   → Result → back to the island (the pool fades out)
```

- **One attempt per pool.** There is no "cast again" – a new pool will spawn a few seconds after this one vanishes (§5.2).
- The **lure is consumed when you confirm it**, even if the fish gets away (D21).

### 7.4 The fight minigame (your spec, made precise)

Three things on screen: **power bar**, **fish bar** on that bar, **line meters**, plus a **30 s timer**.

- **Power bar** – a vertical bar that fills bottom → top.
  - While **Space/touch is held**, the power marker **rises**; when released it **falls**. The player "rides" the marker up and down to follow the fish bar. (Same feel as Stardew Valley's fishing bar.)
  - Rise/fall speed comes from the **Pole**; the marker's thickness comes from the **Reel**.
- **Fish bar** – a coloured **segment on the same power bar** that **moves up and down** by itself. Both its size and its speed come from the **already-decided catch** (§7.6):
  - **Size**: **bigger fish → smaller bar**. The fish's **quality shrinks it further** (a Perfect Perch has a smaller bar than a Normal Perch). A better **lure makes it bigger**.
    `barSize = species.barSize × qualityFactor × (1 + lure.barSizeBonus)`, with `qualityFactor` Normal 1.0 · Fine 0.9 · Excellent 0.8 · Perfect 0.7, capped at a maximum (e.g. 60 % of the bar).
  - **Speed**: **smaller fish → faster bar**. The **Pole and Line slow it down**.
    `barSpeed = species.barSpeed × (1 − pole.barSlow) × (1 − line.barSlow)`, never below ~40 % of the species speed.
- **Line meters** – a number like `37 m` and a bobber that visibly moves toward you.
  - Each species has a **meter range** (min–max). The start value is placed inside that range by the fish's **individual size roll** (a bigger individual = more meters) and then **lowered by the Line and the Lure**:

    `startMeters = lerp(range.min, range.max, sizeRoll) × (1 − line.meterReduction) × (1 − lure.meterReduction)`, never below a small minimum (e.g. 3 m).

  - **While the power marker overlaps the fish bar**, meters count down at the **Reel's reel speed**.
  - **While outside the fish bar** → depends on the **fish's difficulty rating** (§6): Easy/Medium: meters **stay**; Hard: meters **increase slowly**; Super hard: **increase fast**. The increase rate = species pull-back × tier factor × (1 − reel.pullBackReduction) × (1 − line.pullBackReduction), and meters never go above the starting value.
  - `0 m` → **caught**.

- **Timer** – 30 s. `0 s` → fish **escapes**.
- **Feedback**: bar glows and the screen shakes slightly while reeling in, bobber splashes, the line reddens while meters are being lost, haptic `navigator.vibrate` on mobile (optional, setting).

#### Simulation per fixed step (`fishingSim.ts`, pure)

```
power  += (holding ? stats.riseRate : -stats.fallRate) * dt ; clamp 0..1
zone.center → moves toward zone.target at plan.barSpeed (bar-lengths per second);
              new target every plan.retargetEvery; zone stays fully inside 0..1
inZone  = marker [power ± stats.markerSize/2] overlaps zone [center ± plan.barSize/2]
meters += inZone ? -stats.reelSpeed * dt
                 : +pullBackRate(tier, fish, stats) * dt        // 0 for Easy/Medium
         clamp 0..startMeters
time   -= dt
caught  = meters <= 0      escaped = time <= 0
```

### 7.5 Initial fish (3 sizes)

| Size       | Species (placeholder) | Bar size (Normal) | Bar speed (bar-lengths/s) |   Meter range | Base pull-back | Challenge C |  XP | Sell |
| ---------- | --------------------- | ----------------: | ------------------------: | ------------: | -------------: | ----------: | --: | ---: |
| **Small**  | Minnow                |          **30 %** |             **0.55** fast |  **6 – 12 m** |        0.6 m/s |     **0.5** |  10 |    5 |
| **Medium** | Perch                 |          **20 %** |          **0.35** medium  | **15 – 30 m** |        1.0 m/s |     **1.0** |  30 |   20 |
| **Large**  | Pike                  |          **12 %** |            **0.20** slow  | **30 – 55 m** |        1.6 m/s |     **1.8** |  80 |   80 |

Bigger fish = smaller bar and slower movement; smaller fish = bigger bar but it darts around fast (D16). Quality then shrinks the bar (§7.7), lures enlarge it, Pole and Line slow it.

Starter gear (P = 1.0): reel speed **2.5 m/s**, no meter reduction, no pull-back reduction, no bar slow-down.
→ Minnow = **Easy**, Perch = **Medium**, Pike = **Super hard** for a new player (min 12–22 s of pure reeling, a tiny bar, strong pull-back even though the bar itself moves slowly) – you _can_ try it, but gear and levels are what make it fair. Each size becomes several species later (e.g. Small: Minnow, Sardine · Medium: Perch, Trout · Large: Pike, Tuna) plus rare/boss fish.

### 7.6 Deciding the catch up front (`loot.ts`)

The catch is rolled **once, when you confirm the lure** (§7.3), and returned as a plain object that the fight just plays out – the fight never rolls anything itself:

```ts
interface PlannedCatch {
  speciesId: string;
  sizeRoll: number;        // 0..1, individual size within the species (also shown in cm/kg)
  quality: 0 | 1 | 2 | 3;  // Normal, Fine, Excellent, Perfect
  startMeters: number;     // after Line + Lure
  barSize: number;         // after quality + Lure
  barSpeed: number;        // after Pole + Line
  rating: "easy" | "medium" | "hard" | "superHard";   // for THIS fish and THIS player (D19)
}
```

Steps:

1. Take the pool type's **fish table** (weights).
2. Multiply weights by **luck** (shifts weight from common toward uncommon fish), by the **hat's species boost** if it names a fish in the table, and by the **pool size** bonus (§5.3). Time-of-day multipliers on individual fish may also apply. → weighted pick = **species**.
3. Roll **sizeRoll** (a larger pool slightly raises it) and **quality** (§7.7).
4. Compute `startMeters`, `barSize`, `barSpeed` (§7.4) and the **rating** (§6).
5. **No gear-based filtering** – nothing is excluded because of your gear; difficulty is expressed only through the rating.

Because the catch is known before the fight: results are **reproducible with a seed** (tests), the result card can show exactly what you were fighting, and **quality can influence the fight itself** (§7.7).

### 7.7 Fish quality

- Quality tiers: **Normal → Fine ★ → Excellent ★★ → Perfect ★★★**.
- **Rolled at cast time**: chance = base + **lure quality bonus** + **hat quality bonus**. (There is no "fight performance" bonus any more, because the quality is already known before the fight.)
- **A higher quality shrinks the fish bar** (×1.0 / 0.9 / 0.8 / 0.7), so a Perfect fish is **harder to catch than a Normal one of the same kind** – and it is worth more.
- Quality also multiplies **sell price and XP** (e.g. ×1 / ×1.25 / ×1.5 / ×2) and nudges the fish's challenge `C` for the rating (§6.1). The Fishdex remembers your best quality per species.

---

## 8. Inventory, lures and hats

### 8.1 Slots

| Slot     | Role                                                                                                          | Starter                                                       |
| -------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- |
| **Pole** | Power bar speed, fish-bar slow-down                                                                           | Wooden Pole                                                   |
| **Reel** | Reel speed, pull-back reduction, marker grip                                                                  | Basic Reel                                                    |
| **Line** | Meter reduction, pull-back reduction, fish-bar slow-down                                                      | Cotton Line                                                   |
| **Lure** | **Default lure** shown in the slot (count visible); you still **choose at the start of each fishing attempt** | _(empty)_ – start with a couple of free Worms                 |
| **Hat**  | Luck, spawn boosts, quality                                                                                   | **Yellow Hat** – plain, **no stats**, given at the start      |

### 8.2 Data model (TypeScript sketch)

```ts
type Slot = "pole" | "reel" | "line" | "lure" | "hat";

interface GearStats {
  riseRate?: number;
  fallRate?: number; // pole
  reelSpeed?: number;
  markerSize?: number; // reel
  meterReduction?: number; // line (0..1)
  pullBackReduction?: number; // reel + line (0..1 each)
  fishBarSlow?: number; // pole + line (0..1 each): slows the fish bar
}
interface GearItem {
  id: string;
  name: string;
  slot: "pole" | "reel" | "line";
  tier: number;
  stats: GearStats;
  price: number;
}

interface Lure {
  id: string;
  name: string;
  meterReduction: number; // 0..1, lowers the fish's starting meters
  qualityBonus: number; // added to the quality roll
  barSizeBonus: number; // 0..1, makes the fish bar bigger
  price: number;
}
interface Hat {
  id: string;
  name: string;
  rarity: "common" | "uncommon" | "rare" | "legendary";
  luck?: number;
  qualityBonus?: number;
  speciesBoost?: Record<string /*fishId*/, number>; // multiplies that fish's bite weight
  poolSpawnBoost?: Record<string /*poolTypeId*/, number>; // multiplies that pool type's spawn weight
  source: "shop" | "drop" | "quest" | "fishdex" | "secret";
  price?: number;
  spriteId: string;
}

interface Inventory {
  equipped: {
    pole: string;
    reel: string;
    line: string;
    hat: string | null;
    lure: string | null; /* default */
  };
  gearBag: string[]; // owned poles/reels/lines
  lures: Record<string, number>; // lureId → count (consumable)
  hats: string[]; // owned hats (collection)
  cooler: CaughtFish[]; // caught fish waiting to be sold
  coins: number;
}
```

### 8.3 Lures (consumables)

- **Bought in the shop**, stack in the bag with a count.
- **At the start of every fishing attempt** a small picker lists the lures you own (with counts and their effects) plus **"No lure"**; the default is the one in the Lure slot.
- **1 lure is used per attempt** (consumed when you confirm).
- Each lure has three effects: **lowers the fish's starting meters**, **adds fish-quality chance** and **makes the fish bar bigger** (e.g. Worm: −8 % m, +0 quality, +5 % bar; Spinner: −18 % m, +5 %, +10 % bar; Glow bait: −25 % m, +12 %, +15 % bar).
- No lure = full meters, no quality bonus, normal bar – always possible, so you are never stuck with 0 coins and 0 lures.
- **The lure is spent even if the fish escapes** (D21).

### 8.4 Hats (collection)

- **Luck**: shifts bite weights toward rarer fish.
- **Species/pool boosts**: some hats raise the **bite chance of specific fish** _and/or_ the **spawn chance of specific pool types** (e.g. "Moon Cap: Moonlit pools ×2 spawn rate").
- **Quality bonus**: some hats nudge the quality roll.
- **Your first hat** is the **Yellow Hat** (`yellow-cap`): you own and wear it from the start, it is plain and has **no stats** (common). It makes the collection start non-empty and shows the hat slot works.
- **Collectible**: many hats, mixed rarities. You wear one at a time. A **Hat collection screen** (`H`) shows owned hats and silhouettes of unknown ones with hints on how to get them (completion count, like the Fishdex).
- **How to get hats** (all data-tagged with `source`): shop (rotating stock), **drops from rare/boss catches**, **Fishdex milestones**, villager quests, secret spots on the island, tournaments later.
- **Cheap to make many**: hats are drawn from tiny pixel-art definitions (palette + shape) over the character sprite, so adding a hat is one data entry + a few pixel rows. MVP: **~6 hats**. Long-term target: **30+**.

### 8.5 Inventory UI (React overlay)

- **5 slot tiles** at the top (paper-doll), **gear bag grid** below, **stat summary** showing the _effective_ numbers (bar speed, reel speed, meter reduction, pull-back resistance, luck, quality) and your **power P**.
- Tap an item → shows stats **with green/red deltas vs the equipped item** → _Equip_.
- Tabs: **Gear · Lures · Hats · Cooler**.
- Opens with `I`; pauses the world.

---

## 9. Progression

- **Angler level**: XP from each catch (species XP × quality × risk multiplier from §6.1). Suggested curve `xpToNext(n) = 60 + 40·n^1.4`. Each level adds a small bonus to **player power P** (about +2 % per level) – so **level and all your gear combine** into the number that decides how hard things are.
- **Fishdex**: grid of all species; unknown ones are silhouettes. Tracks count, best size and best quality. Completing sets gives rewards (coins / hats / gear).
- **Economy**: sell fish (quality-priced) at the shop; buy better gear, **lures** and hats. Gear is the main lever for making hard fish fair.
- **Gear tier examples** (to be filled in `data/gear.ts`):
  - Pole: Wooden → Bamboo → Fibreglass → Carbon
  - Reel: Basic → Geared → Ball-bearing → Pro
  - Line: Cotton → Nylon → Braided → Fluorocarbon
  - Lure: Worm → Spinner → Glow bait → Golden fly
- **Later**: tournaments (badges), boss fish with special spawn conditions, weather, more islands, daily quests from villagers.

---

## 10. Build order

Each phase ends with something you can run and judge. **Part A is the world, as you asked; Part B is the fishing mode.**

### Part A – World and movement

#### Phase 1 – Project setup and walking around

- [ ] Scaffold Vite + React + TS + SCSS (config style from `christmas`); `yarn start` on the chosen port.
- [ ] **Game name in one place**: `.env` `VITE_GAME_NAME`, `index.html` `%VITE_GAME_NAME%`, `config/gameInfo.ts`; fixed internal save key.
- [ ] Portrait stage: 180×320 canvas, scaled to fit, letterboxed on desktop, no scroll/zoom on mobile.
- [ ] Fixed-timestep game loop, `Scene` interface, scene manager with an Overworld scene.
- [ ] Input layer: keyboard WASD/arrows, `blur` reset, normalised diagonals.
- [ ] Tile system + a **small test map** (grass, sand, water, trees) with collision.
- [ ] Player placeholder sprite, 4 facings, walk bob, foot-box collision with axis-separated resolution; wears the plain **Yellow Hat** from the start.
- [ ] Camera follow + clamp.
- [ ] Debug overlay (toggle with backtick): FPS, player tile + region, collision boxes.
- [ ] Unit tests: collision resolution, diagonal normalisation, camera clamp.

**Done when:** you can walk around a small map with keyboard, cannot walk into water or trees, and it runs at 60 fps on a phone-sized viewport.

#### Phase 2 – The island, regions, clock and the first pools

- [ ] Author the full **64×64 island** (`islandMap.ts`): sand ring, sea, grass, forest, inland pond, village, roads, pier.
- [ ] **Regions** (NW, N, NE, W, E, SW, S, SE, Pond, Pier, Harbour) and **pool anchors** (~40–60) in the map data.
- [ ] Tile art (code-drawn pixel tiles): grass variants, sand, animated water, dirt/plank road, trees, bushes, rocks, fences, small houses, pier.
- [ ] Y-sorted rendering; offscreen pre-render of the static layer.
- [ ] Mobile controls: virtual joystick + action button (pointer events, multi-touch safe).
- [ ] **World clock + day/night tint** (`gameClock.ts`), HUD clock icon, saved.
- [ ] **Pool rendering** in 3 sizes and several colours; a **dev-only way to spawn a chosen pool at a chosen anchor** (the real spawner comes in Phase 5).
- [ ] **Interaction prompt**: near a pool shows name · size · placeholder difficulty · `[E] Fish`; pressing opens a **placeholder "Fishing view coming soon" scene** with a back button (proves the button-press entry and the scene switch).
- [ ] Basic HUD: coins/level placeholders, bag/book/hat icons (inert).
- [ ] Save/load of player position and world clock (first use of `save.ts`).
- [ ] Unit tests: map validity (spawn walkable; every anchor has a reachable shore tile, lies in water, belongs to a region).

**Done when:** the island looks like an island, you can wander it on desktop and phone, see it get dark at night, see sample pools of different sizes/colours, and enter one by pressing the button.

### Part B – Fishing mode

#### Phase 3 – Fishing scene visuals and lure picker

- [ ] Fishing scene: sky (follows the clock), horizon, sea, pool ripple in the pool's colour/size, player at the bottom (back view) with rod, bobber and line in perspective.
- [ ] Wipe/zoom transition; leaving places the player back on the shore tile with a short re-prompt cooldown.
- [ ] **Lure picker** overlay (stubbed with 2 fake lures + "No lure").
- [ ] State machine skeleton: lure pick (Esc = leave, pool untouched; confirm = pool marked used) → cast → waiting → hooked (placeholder fish) → back to the island, where the used pool fades out.
- [ ] Idle animations: water shimmer, bobber bob, clouds, gulls.

**Done when:** pressing the button at a pool gives a convincing fishing view, you pick a lure, cast, wait for a bite and can leave.

#### Phase 4 – The fight minigame

- [ ] `fishingSim.ts` as a **pure module** that takes a **`PlannedCatch`** (§7.6) and plays it out: power bar + marker, moving fish bar (`barSize`, `barSpeed`), meters, 30 s timer, win/lose. Rolls nothing itself.
- [ ] Temporary `rollCatch` for testing (fixed species/quality by dev switch) so Normal vs Perfect (smaller bar) can be compared.
- [ ] **Difficulty tiers drive pull-back**: Easy/Medium stop, Hard slow increase, Super hard fast increase (hard-coded starter stats + a dev switch to force a tier).
- [ ] Fight HUD: vertical power bar with the fish bar, meters readout, timer, rating badge, feedback (glow, shake, line colour).
- [ ] Input: Space hold on desktop, hold-anywhere on touch.
- [ ] Bobber moves toward the player as meters drop; fish silhouette thrashes.
- [ ] Result screens: **Caught** card and **Got away**.
- [ ] The 3 fish from §7.5: bigger fish = smaller + slower bar, smaller fish = bigger + faster bar; meter ranges.
- [ ] Unit tests: determinism with a fixed seed, **a Perfect fish's bar is smaller than a Normal one of the same species**, bar stays within 0..1, meters clamp, win/lose, **no pull-back on Easy/Medium**, rising meters on Hard/Super hard, Easy/Medium fairness check.
- [ ] Tuning pass on phone and desktop.

**Done when:** a full cast → bite → fight → catch/escape loop is fun for all 3 sizes, and the pull-back clearly changes between tiers.

#### Phase 5 – Fish data, pool types, spawner and difficulty rating

- [ ] `data/fish.ts`, `data/poolTypes.ts` as the single source of truth (colour, fish table, region/time weights).
- [ ] **`poolSpawner.ts`**: **constant `POOL_COUNT` pools**, weighted spawn by region × time × (later hat), random lifetime (2–4 min, flicker warning), **removed when fished**, 3–8 s respawn delay, fade in/out, never spawns in view; timers frozen outside the overworld; exposes a read-only list of active pools for a future map.
- [ ] `progression/difficulty.ts`: player power P, challenge C, rating, pool rating; shown on the prompt and fight HUD.
- [ ] `loot.ts`: **`rollCatch`** decides the whole `PlannedCatch` at cast time (species, size, quality, meters, bar size/speed, rating).
- [ ] Caught fish go to the **cooler**.
- [ ] Tests: spawner distribution (e.g. Moonlit pool appears in NW at night far more often than elsewhere; weight 0 never spawns), **pool count stays constant**, a fished pool is replaced after the delay, difficulty table.

**Done when:** pools appear randomly in believable places and times, each shows a sensible rating for you, and different pool types give visibly different fish.

### Part C – Inventory and progression

#### Phase 6 – Gear, lures, hats and the stat engine

- [ ] `data/gear.ts`, `data/lures.ts`, `data/hats.ts` (a few of each); `progression/stats.ts` computes effective stats.
- [ ] Inventory overlay with tabs (Gear · Lures · Hats · Cooler), stat deltas, equip/unequip; **Hat collection** screen.
- [ ] Fight and rating read the **real** effective stats; the lure picker shows real lures (with the difficulty per lure), consumes 1 even if the fish escapes, and applies meter reduction, quality bonus and bigger fish bar; Pole and Line slow the fish bar; the character shows the worn hat and pole.
- [ ] Hat luck / species boost / pool spawn boost wired into loot and spawner.
- [ ] Persist inventory and equipment.

**Done when:** a better pole/reel/line, a lure and a hat measurably change the fight, the rating and what shows up – and it survives a reload.

#### Phase 7 – Progression and economy

- [ ] XP, angler level, HUD level bar, level-up banner; level contributes to P.
- [ ] Fish **quality** (tiers, rolls, price/XP multipliers).
- [ ] Fishdex panel with silhouettes, counts, best size and quality.
- [ ] Tackle shop in a village house: sell fish, buy gear, **lures**, and (rotating) **hats**; more hats from drops/Fishdex milestones.
- [ ] Balance pass using the rating table and fairness tests.

**Done when:** there is a complete reason to keep playing: catch → sell → buy lures/gear/hats → turn Super hard pools into Medium ones.

### Part D – Polish and release

#### Phase 8 – Polish

- [ ] Audio: waves, footsteps, cast, reel loop, catch jingle, level-up (muted until first tap, mute toggle saved).
- [ ] Art pass (sprite sheets replace code-drawn tiles; keep tile ids).
- [ ] More hats and fish species; special-condition rare/boss fish.
- [ ] Tutorial hints on first launch (move, press button at a pool, hold Space).
- [ ] Settings: sound, haptics, left-handed controls, reduced shake.
- [ ] Performance: 60 fps on a mid-range phone; DPR cap 2.
- [ ] Accessibility: focus styles, never colour alone (pool colours have names/icons, rating has text).
- [ ] PWA (manifest + icons, name from `GAME_NAME`) for portrait full-screen on the home screen.
- [ ] `yarn build` + static hosting (same Dockerfile/nginx pattern as `christmas` if wanted).

#### Backlog (post-MVP ideas)

**A map screen showing where the pools are right now** (the spawner already exposes the active-pool list for it), tournaments + badges, boss fish with special spawn conditions, weather, more islands by boat, villager NPCs with quests, fish with special behaviours (zigzag, fake-outs), a fish-finder gadget, bait crafting, achievements, photo mode.

---

## 11. Testing and verification

- **Unit tests (`vitest`)** only for pure logic: collision, camera, map/anchor validation, clock, **spawner distribution**, **difficulty rating**, fishing sim, loot, quality, XP, stat computation, save migration.
- **Manual checklist per phase**, in the browser at **390×844** (phone) and desktop: keyboard and touch both work, no scroll/zoom on mobile, no console errors, tab-away does not leave a key stuck.
- A balance table test prints **fish × gear set × level → rating** and fairness numbers to catch balance mistakes early.
- The folder is not a git repo yet – I would `git init` in Phase 1 and commit per phase (tell me if you'd rather not).

## 12. Risks and how we handle them

| Risk                           | Mitigation                                                                                                   |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------ |
| Fishing feel is the whole game | Phase 4 is isolated, pure and tuneable; constants in one file; a tuning pass is planned                      |
| Players can't find pools       | Pools spawn out of view but in sensible places, visible shimmer, optional off-screen glint/fish finder later |
| Rating feels wrong/unfair      | One formula in one file + a printed balance table; tunable thresholds                                        |
| Touch controls feel bad        | Pointer-event joystick with dead zone, large hit areas, test on a real phone in Phase 2                      |
| Art becomes a blocker          | Code-drawn placeholder art; tile ids and hat definitions are data so real art drops in                       |
| Scope creep                    | MVP defined in §1.3; the rest is backlog                                                                     |
| Browser audio autoplay rules   | Audio starts only after the first user gesture                                                               |
| Save-format changes            | `version` field + migration function from day one                                                            |

---

## 13. ⚠ Assumptions I made in this revision – please review

Your answers to the revision-2 questions are now part of **§0 as D16–D23**. These are the places where I still had to interpret or fill in a gap.

### A. How I interpreted your latest answers

1. **Fish bar speed.** "Smaller fish = faster bar" is modelled as a per-species **bar speed** (Minnow 0.55 · Perch 0.35 · Pike 0.20 bar-lengths per second). Speed (plus how often it picks a new target) is the only movement property – I removed the earlier "darting" idea for large fish.
2. **What changes the fish bar.** **Lure → bigger bar** (+5 / +10 / +15 % for Worm / Spinner / Glow bait). **Pole and Line → slower bar**, each with its own `fishBarSlow`; they multiply, and the speed never drops below ~40 % of the species speed. The **Reel and the Hat do not touch the fish bar** (the Reel only affects your own marker thickness, speed and pull-back).
3. **Quality and bar size.** Quality shrinks the bar by **×1.0 / 0.9 / 0.8 / 0.7** (Normal / Fine / Excellent / Perfect). Those numbers are mine. A higher quality also raises the fish's challenge `C` by about **+8 % per step**, so a Perfect fish can be rated one tier harder than a Normal one of the same kind, and it is worth more (price and XP ×1 / 1.25 / 1.5 / 2).
4. **"Decide what fish the user catches" = at the moment you confirm the lure.** The whole `PlannedCatch` (species, size, quality, meters, bar size/speed, rating) is rolled then – **not** when the pool spawns, and not when the fish bites. So your lure and hat choice influence the roll, and the bite wait is only suspense. *Consequence:* the pool itself does not "contain" a specific fish you could inspect beforehand; you only see the pool type, size and its average difficulty.
5. **"If you fish, it disappears."** A pool is **used up when you confirm a lure and cast**, whether you catch the fish or not. If you back out at the lure picker, **nothing is spent and the pool stays**. There is no "cast again" and the old per-pool cast counts (3 / 5 / 8) are gone.
6. **Pool size** therefore only affects *what you can get* (Medium/Large shift weights toward less common fish; Large also slightly bigger individuals). It no longer affects casts or lifetime.
7. **"A set number of pools"** = **8 alive at all times** (tunable), also at night. I removed my earlier "more pools at dusk/night".
8. **"A certain timer"** = each pool lives a random **2–4 minutes** of overworld time, with the **last ~10 seconds flickering**. **"A few seconds" respawn** = a random **3–8 s** delay per empty slot. The replacement never spawns in view, so it will appear *somewhere else*, not on the same spot.
9. **Pool timers only run while you walk around** (frozen in fishing and menus), like the world clock (D22), so a pool never vanishes mid-fight.
10. **Level + gear.** Level adds about **+2 % per level** to player power `P`; gear is the dominant part. The **hat does not count** in `P`; the **lure is not in the base `P`** but the lure picker shows the rating *with each lure*. I also added the new bar-slow and marker-grip stats to the gear score.
11. **Yellow Hat**: id `yellow-cap`, common rarity, no stats, owned and worn from the start, drawn on the character already in Phase 1.
12. **Map**: not in the MVP. I only made sure the pool spawner exposes a read-only list of active pools (`id`, anchor, type, size, `expiresAt`) so a map (or fish-finder / glint) can be added later without redesign. It is listed in the backlog.

### B. Still my assumptions from revision 2 (you did not object, but did not confirm either)

* **Reel** = reel speed + pull-back reduction + **marker grip** (thickness of your power marker); **Pole** = power bar rise/fall speed (+ fish-bar slow-down now).
* **Line** and **Lure** reduce meters by **percentages**, each fish has a **min–max meter range**, and the individual size roll places the fish inside it.
* **Difficulty thresholds** (R < 0.75 Easy · < 1.25 Medium · < 1.75 Hard · else Super hard), **challenge values** (Minnow 0.5 · Perch 1.0 · Pike 1.8) and **pull-back multipliers** are placeholders. Starter gear ⇒ Minnow Easy, Perch Medium, Pike Super hard.
* **Risk/reward XP multiplier** by rating (×1 / 1.1 / 1.3 / 1.6).
* **Pool colour = kind of fish** (not difficulty); pool types **Silver shoal, Reed pool, Deep pool, Moonlit pool** are invented placeholders.
* **Pools spawn only on authored anchors**, never in view, and are **not saved** (re-rolled on load). The **world clock is saved**.
* **"Able to fish"** = Pole + Reel + Line equipped; lures optional ("No lure" is always allowed). The **Lure slot** holds the default selection and you start with **2 free Worms**.
* **Hats**: one at a time; sources = shop, rare drops, Fishdex milestones, quests, secrets; hats can boost bite chance of a fish and spawn chance of a pool type; no "+seconds"; MVP ~6 hats, long-term 30+.
* **Day phases**: dawn 5–8, day 8–18, dusk 18–21, night 21–5; a day is ~24 real minutes.
* **No hard gating** anywhere; all numbers (prices, XP curve, bar sizes, speeds, counts, lifetimes) are starting values to tune by playing.

### C. Open questions

1. **Pool decides its fish when you cast** (mine) – or **when it spawns**, so the pool is a fixed "mystery fish" the player could e.g. peek at with a future gadget?
2. Is **8 pools alive** with a **2–4 minute** lifetime a good start (the island is only ~17 s to cross)?
3. Should **Medium/Large pools** really shift toward rarer fish (item 6), or should size stay cosmetic?
4. **Perfect fish are harder (smaller bar) but worth ×2** – is that the trade-off you want, or should quality only be a reward?
5. Are **2 free Worms** a good start, and should the **first shop visit** be forced (tutorial) so the player learns to buy lures?