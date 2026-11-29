# Game Brief: Fisher

> Pillars and MVP scope are governed by `design/gdd/game-concept.md`.

**One-sentence pitch:** Roam a tiny island to find short-lived fishing pools, win a power-bar duel with each fish, and turn your catch into better gear and hats.

## Core loop
- Walk the island, spot a pool and check its difficulty rating for you (Easy / Medium / Hard / Super hard).
- Press the button, choose a lure, and win the power-bar duel against the fish.
- Sell the catch, buy gear and lures, and gain XP and Fishdex entries.
- Repeat with harder pools as gear and level turn them from Hard into Medium.

## Player goal & fail state — what "working" looks like
- Goal: level up and fill the Fishdex by catching bigger and rarer fish; a session feels complete after a few catches and one upgrade.
- A duel is lost when the 30 s timer runs out: the fish escapes, the pool is gone and the lure is spent. There is no game over.

## MVP — what must exist to be the game
1. Walkable portrait island: keyboard and touch controls, camera, collision.
2. Pools: 8 always alive, spawn weighted by region and time, single-use, button prompt showing the difficulty rating.
3. The fishing duel: lure picker, catch decided at cast (species, size, quality), power bar, fish bar, meters and a 30 s timer, pull-back by difficulty. 3 fish to start.
4. Starter Pole, Reel and Line, 2 Worms and the cooler: caught fish are kept, nothing is sold yet.

## Vertical Slice — after the MVP, makes it a complete game
5. Shop: sell fish, buy gear and lures.
6. Hats: the Yellow Hat plus 2–3 simple hats.
7. XP and level, and a basic Fishdex.
8. Save and load.

## Out of scope — not building this
- Day/night tint (the clock still drives spawn weights), the hat collection screen and 30+ hats, the pool map.
- Audio, real art (code-drawn placeholders only), PWA.
- Tournaments and boss fish, more islands, NPCs and quests, weather.

## Build order
1. Island and walking (portrait stage, controls, camera, collision).
2. Pool spawner, entry prompt and difficulty rating (placeholder stats).
3. The fishing duel, built and tuned separately from the world.
4. Gear, lures and inventory.
5. Shop, then XP / quality / Fishdex.
6. Save and load.

---
**Who it's for / what they feel:** Casual browser and phone players who like Pokémon-style collecting and short skill duels (a 30 s fight, 1–2 minutes per catch), played one-handed in portrait.

**Art & audio direction:** Retro 16×16 top-down pixel art (code-drawn placeholders first); calm ambient wave sounds later.

**Reference game:** Stardew Valley — the MVP keeps its fishing-bar minigame, plus Pokémon's collect-and-level loop; no farming or NPCs.
