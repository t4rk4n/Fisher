# Game Concept: Fisher

*Created: 2026-11-29*
*Status: Draft*

---

## Elevator Pitch

> It's a portrait browser fishing game where you roam a tiny island, find short-lived fishing pools, win a skill duel against each fish, and turn your catch into better gear, hats and a full Fishdex.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Top-down pixel fishing and collection RPG (Pokémon-style collecting, skill minigame) |
| **Platform** | Web / Browser (portrait, phone and desktop) |
| **Target Audience** | Casual browser and phone players who like collecting (see Target Player Profile) |
| **Player Count** | Single-player |
| **Session Length** | The duel is a 30 s fight; a whole catch (pool, lure, duel, result) fits 1–2 minutes; a complete session is a few catches and one upgrade |
| **Monetization** | None |
| **Estimated Scope** | Medium (about 3–4 months solo, full vision); first playable in 1–2 weeks. Estimates, to be re-checked after a prototype. |
| **Comparable Titles** | Stardew Valley (the fishing-bar minigame), Pokémon (collect and level) |

---

## Core Fantasy

You are a fisher who gets stronger by getting better. Every pool in the water is a small skill challenge with a luck-driven prize, and the thrill is winning it. The island, the gear and the Fishdex are the reward for becoming a better angler, in short sessions you can play with one thumb.

---

## Unique Hook

"It's like Pokémon, AND ALSO every encounter is a fishing skill duel." Every pool shows how hard it is for you right now (Easy / Medium / Hard / Super hard). Level and gear are the way a Hard pool turns into a Medium one, so growing stronger is something you can see.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Sensation** | 5 | Chunky pixel art, bar-and-meter feedback, short punchy duels |
| **Fantasy** | 4 | Becoming a better angler on your own island |
| **Narrative** | N/A | No story in the first game |
| **Challenge** | 1 | The duel and the difficulty rating reward skill |
| **Fellowship** | N/A | Single-player |
| **Discovery** | 2 | New pools, rare fish, qualities and hats |
| **Expression** | 6 | Gear and hat choices |
| **Submission** | 3 | No game over, calm island, short sessions |

### Key Dynamics (Emergent player behaviors)
- Players check a pool's rating and decide whether to take it now or come back stronger.
- Players chase specific fish, qualities and hats to complete the Fishdex.
- Players pick lures and gear deliberately because they change the duel.
- Players stay for "one more cast" because a failure costs only a lure.

### Core Mechanics (Systems we build)
1. Walking a small portrait island with keyboard or touch controls.
2. Pools that spawn randomly (8 always alive), weighted by region and time of day.
3. The fishing duel: power bar, fish bar, meters and a 30 s timer, with the catch rolled at cast.
4. Difficulty rating from level plus gear against the fish.
5. Gear, lures, hats, a shop, XP and level, and the Fishdex.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Choosing which pool to fish, which lure to spend, what gear to buy | Supporting |
| **Competence** | Duel skill, plus a rating that visibly drops as you grow | Core |
| **Relatedness** | No NPCs or other players in the first game | Minimal |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers**: collection, Fishdex, levels, gear tiers (primary)
- [x] **Explorers**: finding pools and rare spawns across regions and times (secondary)
- [ ] **Socializers**: not served
- [ ] **Killers/Competitors**: not served

### Flow State Design

- **Onboarding curve**: the first pools are Easy; the starter gear and a first yellow hat with no stats keep the first duels forgiving.
- **Difficulty scaling**: the rating compares your level and gear with the fish, so the challenge moves with you, and you can always try a harder pool.
- **Feedback clarity**: the rating word and badge before a duel, the bars and meters during it, a result card after it.
- **Recovery from failure**: an escaped fish costs the lure and the pool, never progress. There is no game over.

---

## Core Loop

### Moment-to-Moment (30 seconds)
The duel: hold one control to fill a power bar from the bottom (the level rises while you hold and falls when you release). The darker tip at the top of the fill must touch the moving fish bar to reel the line in, against a 30 s timer. The fish bar is never still: it drifts slowly, switches direction, then moves fast to a new spot, and it moves faster the harder the fish. The Pole sets how fast the power bar rises and falls, and the tip size depends on the fish and the gear. A hard fish drags line back out whenever the tip is off the bar. Every fish starts with 20-30 m of line. The species, size and quality were already rolled at cast, so the duel itself contains no luck and only decides whether you land the catch. The pull-back behaviour follows the hooked fish's own rating.

### Short-Term (5-15 minutes)
Walk to a live pool, read its rating, press the button, choose a lure, duel, then (from the Vertical Slice) sell and buy. Pools time out or vanish once fished, so there is always another to find.

### Session-Level (30-120 minutes)
A few catches and one upgrade is a complete session. From the Vertical Slice, a natural stop is spending coins on a new piece of gear or finishing a Fishdex entry; in the MVP it is a catch landed.

### Long-Term Progression
Level and gear raise your power, turning Hard pools into Medium. The Fishdex tracks species, best size and best quality; hats give luck and spawn boosts. The first game has 3 fish species and a few simple hats.

### Retention Hooks
- **Curiosity**: rare pools by region and time of day, unseen fish, new hats.
- **Investment**: gear, level and Fishdex progress, kept in a save.
- **Social**: none.
- **Mastery**: harder pools, better quality fish, a rating that keeps shifting as you grow.

---

## Game Pillars

### Pillar 1: Skill decides, luck spices
Luck decides which fish you meet; skill decides whether you land it. The roll is made before the fight, and the fight itself contains no luck.

*Design test*: if a feature lets luck decide the result of a fight that is already under way, change it.

### Pillar 2: Always another cast
Failure costs a lure and a fish, never progress, and there is no game over.

*Design test*: between two penalties, choose the one that makes the player want to cast again.

### Pillar 3: Know your odds
Every pool shows how hard it is for you now, and nobody is locked out of anything.

*Design test*: show the rating; never hide the content.

### Pillar 4: Fill the Dex
Collecting is the long goal, so rewards add a visible entry or upgrade rather than just a bigger number.

*Design test*: between two rewards, choose the one that adds a collectible.

### Pillar 5: One thumb, one minute
Portrait, one-handed, a whole catch (pool, lure, duel, result) in 1–2 minutes.

*Design test*: if a feature needs two hands, or pushes a catch past 2 minutes, cut or shrink it.

Pillars 1 and 2 pull against each other on purpose: they hold the challenge-and-relaxation balance.

### Anti-Pillars (What This Game Is NOT)

- **NOT a game with a game over or lost progress**: it would break *Always another cast*.
- **NOT a game with gated pools or areas**: it would break *Know your odds*.
- **NOT an idle or auto-fishing game**: it would break *Skill decides, luck spices*.
- **NOT a world with NPCs, quests, weather, tournaments or more islands (in the first game)**: it would break *One thumb, one minute* and the timeline.

---

## Visual Identity Anchor: Pocket Pixel Shore

**Visual rule**: chunky 16×16 top-down pixels where whatever you can catch is the brightest thing on screen.

**Supporting principles**
1. **Phone-size legibility.** A pool, prompt or bar must read at a glance on a small portrait view. *Design test*: if it doesn't, enlarge or simplify it.
2. **Colour is information first.** Pool colour tells you the fish kind, and ratings always come with a word, so colour is never the only signal. *Design test*: if a colour carries meaning, pair it with a label.
3. **Calm world, loud rewards.** The island uses a restrained cool palette; saturated colour is kept for pools, catches, rating badges and rare hats. *Design test*: if it is not collectible or actionable, mute it.

**Colour philosophy**: cool and quiet for the world, warm and saturated for things to collect. Art is code-drawn placeholders first.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Stardew Valley | The fishing-bar minigame | No farming or NPCs; the fight is shaped by a visible difficulty rating | Shows a fishing skill minigame can carry a game |
| Pokémon | The collect-and-level loop, the Dex | Collecting happens through fishing duels, not battles | Shows collecting plus visible power growth keeps players returning |

**Non-game inspirations**: none recorded. Add them before the art bible if there are any.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | Not defined; to be validated |
| **Gaming experience** | Casual |
| **Time availability** | Short sessions: a whole catch takes 1–2 minutes, one-handed |
| **Platform preference** | Browser and phone, portrait |
| **Current games they play** | Stardew Valley and Pokémon-style collecting games |
| **What they're looking for** | A Pokémon-style collecting game built on fishing |
| **What would turn them away** | Losing progress, a game over, long unbroken sessions, two-handed play |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot 4.7.2 with GDScript, the developer's choice; Compatibility renderer for web export |
| **Key Technical Challenges** | Three unverified web-export behaviours: stopping browser scroll, zoom and navigation on keys and gestures; save storage and page-hide write safety; whether the map data file ships in the web export. No Web export preset exists yet. |
| **Art Style** | Pixel (16×16, top-down) |
| **Art Pipeline Complexity** | Low (code-drawn placeholders first) |
| **Audio Needs** | Minimal (none in the first game; calm ambient waves later) |
| **Networking** | None |
| **Content Volume** | One island, 3 fish species, 8 live pools, the yellow hat plus 2–3 simple hats |
| **Procedural Systems** | Pool spawning, weighted by region and time of day |

---

## Risks and Open Questions

### Design Risks
- The duel's feel is proven only for one internal tester: a throwaway prototype (3 builds, 21 logged duels) was confirmed and rated PROCEED (`prototypes/fishing-duel-concept/REPORT.md`). Practice gain and the Hard tier still need a fresh player, and touch and phone feel are untested. The 24 GDDs were written before the prototype and 7 need amending.
- Hard and Super hard pull-back is too strong for starter gear. Gear, fish and lure scaling must fix it, and all duel numbers are starting values to tune.
- The difficulty rating and the luck/skill balance need tuning, and four core GDDs still need revision.

### Technical Risks
- Web-export input suppression, save storage and map data inclusion are unverified (see Technical Considerations).

### Market Risks
- Fishing and collecting minigames are a crowded space, and browser games are hard to get discovered.

### Scope Risks
- 24 GDDs and 9 UX specs against a stated "weeks" timeline; 11 GDDs are Needs Revision and each revision ripples through many dependents.
- The scope tiers below are estimates, not measured velocity.

### Open Questions
- Is the duel fun for a fresh player and on a phone? Answered for one internal tester on keyboard and mouse (`prototypes/fishing-duel-concept/REPORT.md`, PROCEED). A second tester and a touch test on a real phone are still open.
- Which MVP list governs, the brief's or the systems index's? This document settles it: MVP is the core loop; Shop, XP, Fishdex, hats and save/load are Vertical Slice. The brief and the index must be updated to match.
- Do the three web-export risks hold on a real phone? A web-export spike answers it.

---

## MVP Definition

**Core hypothesis**: players find the skill duel fun enough to repeat, with the pool rating and the catch roll making each cast feel worth taking.

**Required for MVP**:
1. A walkable portrait island with keyboard and touch controls, camera and collision.
2. 8 always-alive pools that spawn weighted by region and time, with a button prompt that shows the difficulty rating.
3. The fishing duel: lure picker, catch rolled at cast, power bar, fish bar, meters, a 30 s timer and pull-back by difficulty, with 3 fish.
4. Starter gear, 2 Worms and the cooler: caught fish are kept and nothing is sold yet (selling and buying arrive with the Shop in the Vertical Slice).

**Explicitly NOT in MVP** (deferred to the Vertical Slice and later):
- The Shop (selling fish, buying gear, lures and hats), XP and level, the Fishdex, hats, and save/load. Coins and upgrades do not exist in the MVP, so the difficulty rating stays fixed there.
- Day/night tint, the hat collection screen and 30+ hats, the pool map.
- Audio, real art, PWA, tournaments, boss fish, more islands, NPCs, quests and weather.

### Scope Tiers (if budget/time shrinks)

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | One island, 3 fish | Core loop only | 1–2 weeks |
| **Vertical Slice** | One complete island | Core + shop, XP, Fishdex, hats, save | about 3–4 weeks in total |
| **Alpha** | More fish, pools and hats | All features, rough | months |
| **Full Vision** | Complete content | Hat screen, map, polish | months; beyond the stated "weeks" timeline |

All timelines are unsourced estimates, not measured velocity. Replace them after a duel prototype and `/estimate`.

---

## Next Steps

- [ ] Run `/design-review design/gdd/game-concept.md`
- [x] Prototype the duel (`/prototype fishing duel`): PROCEED, see `prototypes/fishing-duel-concept/REPORT.md`
- [ ] Spike the web export on a real phone (input suppression, save storage, map data in the export)
- [ ] Write the art bible (`/art-bible`) from the Visual Identity Anchor
- [x] Re-run `/gate-check` for Concept → Systems Design: CONCERNS accepted, stage is now Systems Design
- [x] Update `design/game-brief.md` and `design/gdd/systems-index.md` so both use the MVP list above
- [ ] Amend the GDDs the prototype changed (fishing-duel, catch-roller, gear-stat-engine, fish-and-pool-data, registry, systems index), then revise the other Needs Revision GDDs
