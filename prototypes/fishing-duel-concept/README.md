# Fishing Duel Concept Prototype

PROTOTYPE - NOT FOR PRODUCTION. Throwaway code: never import it from `src/`, and rewrite it from scratch if the concept is proven.

**Date**: 2026-11-29 · **Engine**: Godot 4.7.2 (GDScript) · **Status**: concluded - PROCEED (see [REPORT.md](REPORT.md))

## Hypothesis

> If the player holds one control to raise a marker and keeps it over a moving fish bar, the fight will feel like a tense skill contest that rewards practice. We will know this is true if (a) win rate rises with practice on the same fish, (b) the three difficulties feel clearly different (about 90% / 50% / 20% wins for a new player), and (c) after losing, the player wants to cast again.

**Riskiest assumption (tested first):** the one-control marker is fun and not just button mashing.

## How to run

Open `prototypes/fishing-duel-concept/` in Godot 4.7.2 and press F5, or:

```powershell
& "C:/Games/Godot/Godot_v4.7.2-stable_win64_console.exe" --path C:/Games/Fisher/prototypes/fishing-duel-concept
```

Controls: **Space** or **left mouse button** (hold) raises the marker, releasing lets it fall. Space or a click also casts. **1 / 2 / 3** pick Minnow / Perch / Pike, **Q** cycles quality, **P** cycles player power.

Every duel is appended to `user://duels.csv` (path printed in the console on start). Columns: `time, species, quality, power, tier, ratio, start_meters, result, duration_s, in_bar_pct, recast_delay_s`.

Headless difficulty check (a tracking bot, not a measure of fun): `... --headless --path <dir> -- --bot`

## What is simulated

The starter-gear numbers from the Duel GDD (rise 0.75, fall 0.60, marker 0.10, reel speed 2.5), the three species and four qualities from the registry, the rating tier as in the Catch Roller (ratio = challenge x quality x 0.95 worm / sqrt(P)), the 30 s timer, meters that drain on overlap and refill by the pull-back off the bar, and a fish bar that moves to a target, dwells, then moves on.

Simplified: start meters are random between the species' min and max; P is a selectable number that shifts only the rating; plain random in place of the seeded stream; fixed worm lure.

## Findings

**Playtest 1 (user, 2026-11-29, first build):** "feels good". Requested changes, applied in build 2:
- Line length the same for every fish: random 20-30 m (was 6-55 m by species).
- Fish bar speed much less forgiving and rising with difficulty: Easy 0.55, Medium 0.80, Hard 1.10, Super hard 1.50 bar lengths/s (was Minnow 0.55, Perch 0.35, Pike 0.20, so small fish moved most).
- The marker became a power bar filled from the bottom, rising while held and falling on release, with a darker tip at the top. The tip size depends on fish and gear (0.10 starter x Minnow 1.0 / Perch 0.8 / Pike 0.6). The line only drains while the dark tip touches the fish bar.

**Bot check, build 2** (tracker with no prediction, 0.2 s reaction, 100 duels each): Easy 100%, Medium 98-100%, Hard 20% (0% with a 0.5 s reaction), Super hard 0%. The bot only lags the fish's current position and does not anticipate, so a human may do much better on the fast fish. Treat it as a rough ceiling check, not a prediction.

**Playtest 2 (user, builds 2 and 3):** the hard fish (Pike) was almost impossible because its pull-back is too strong, fixable by gear and number tuning; the fish bar rested still too much. Build 3 changed that: the fish bar drifts slowly while resting (0.05 / 0.07 / 0.10 / 0.14 bar lengths/s by tier), switches direction once, then makes the fast move. The Medium fish felt "not too hard and not too easy". After build 3: "much better now", crediting the drifting bar, the power bar with the dark tip, and the new fish speeds and 20-30 m line.

**Verdict: PROCEED** (hypothesis CONFIRMED by the tester; one internal tester, so practice gain and distinct difficulties still need a fresh player). Full report: [REPORT.md](REPORT.md). Numbers are to be tuned later per fish, gear and lure, and gear must be able to make the power bar faster or slower.
