<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Is a one-control power-bar duel (hold to raise, release to fall, keep the dark tip on a moving fish bar) fun and skill-based? -->
<!-- Date: 2026-11-29 -->

# Concept Prototype Report: Fishing Duel

> **Date**: 2026-11-29
> **Prototype Path**: Engine (Godot 4.7.2, GDScript)
> **Concept File**: design/gdd/game-concept.md

---

## Hypothesis

If the player holds one control to raise a power level and keeps it on a moving fish bar, they will feel a tense skill contest that rewards practice, evidenced by (a) win rate rising with practice on the same fish, (b) the three difficulties feeling clearly different (about 90% / 50% / 20% wins for a new player), and (c) wanting to cast again after a loss.

---

## Riskiest Assumption Tested

That the one-control hold-and-release marker is fun and not just button mashing. It proved out: the tester said it "feels good" on the first build and "much better now" after three rounds of changes.

---

## Approach

A throwaway Godot project (`duel.gd`, one scene) simulating the duel with the Duel GDD's starter-gear numbers (rise 0.75, fall 0.60, reel speed 2.5), the three species and four qualities from the registry, the rating tier as in the Catch Roller, a 30 s timer, and meters that drain while the marker overlaps the fish bar. It logs every duel to a CSV and includes a headless tracking bot and a screenshot mode.

**Path chosen:** Engine
**Reason for path:** the hypothesis is about how the marker feels, and browser latency would distort that.

**Shortcuts taken (intentional):**
- No island, pools, lure picker (fixed worm), shop, inventory, save, XP, audio, art, result card or pause menu.
- Start meters, fish bar sizes and speeds hardcoded; plain random instead of the seeded stream.
- Player power P is a selectable number that shifts only the rating, not the bar.
- Keyboard and mouse only; touch not tested.

---

## Result

Three builds, played by one tester:

- **Build 1** (marker of fixed size, speed by species, meters 6-55 m): "feels good". Hard fish (Pike) "almost impossible to catch as it pulls back too much", fixable by gear and number tweaks. Requested changes: line length similar for every fish (20-30 m), much less forgiving fish speed that rises with difficulty, and the marker changed into a power bar filled from the bottom with a darker tip whose size depends on fish and gear and which only counts when it touches the fish bar.
- **Build 2** (those changes): tester then asked that the fish bar never rest still.
- **Build 3** (fish bar drifts slowly while "resting", switches direction once, then makes the fast move): tester picked all three changes (drifting bar, power bar with dark tip, fish speeds and 20-30 m line) as why it was "much better now".

**Best moment:** the Medium fish (Perch): "it felt good, not too hard and not too easy".
**Worst moment:** the hard fish was almost impossible because it pulls back too much.
**Duel log (21 duels, builds not tagged in the log):** Minnow (Easy) 4 of 4 caught; Perch (Medium) 9 of 10; Perch at power 2.0 (Easy) 1 of 1; Pike (Super hard) 3 of 5, with the one duel on the final speeds lost (41% on bar). Medium catches took 7-15 s with 51-94% of the time on the bar.
**Bot check (build 3):** a tracker with no prediction and a 0.2 s reaction wins 100% of Easy and Medium duels, 24% on one Hard case and 0% of Super hard. It lags the fish's current position and does not anticipate, so it is only a rough ceiling check.

---

## Metrics

| Metric | Value |
|--------|-------|
| Path used | Engine |
| Iterations to playable | 1 (ran first time, no errors); 2 further design iterations after tester feedback |
| Prototype duration | about 1 hour build and iterate |
| Playtesters | 1 internal (the developer, who saw every build; not a first-impression tester) / 0 external |
| Feel assessment | "feels good"; Medium tier "not too hard and not too easy"; Hard "almost impossible" from pull-back; fish bar resting still felt wrong until it drifted |
| Hypothesis verdict | CONFIRMED (tester's call) |

Signals: (b) distinct difficulties is supported for Easy / Medium versus Super hard and not yet for Hard (almost no Hard duels logged). (a) practice gain is not shown by the log (Perch times show no downward trend, builds are mixed). (c) the tester came back after every loss within 20-34 s, mostly while changing fish settings, so this is weak support. Only the tester's judgement confirms the overall verdict; these signals need a second tester.

---

## Recommendation: PROCEED

The riskiest assumption held: the one-control power-bar duel feels good, and the Medium tier already sits in the right place. The concerns are numbers (Hard and Super hard pull-back is too strong for starter gear, to be tuned through gear, fish and lure), not the mechanic. CD-PLAYTEST skipped in Lean mode, so no creative-director review applies. Evidence is one tester, so practice gain and distinct difficulties still need a fresh player.

---

## If Proceeding

**Core tuning values discovered (starting values, to be tuned per fish, gear and lure):**
- Line (start meters): a random 20-30 m for every fish, replacing the size-based 6-55 m.
- Fish bar speed by rating tier: Easy 0.55, Medium 0.80, Hard 1.10, Super hard 1.50 bar lengths/s, replacing species speeds (Minnow 0.55, Perch 0.35, Pike 0.20) and the rule that small fish are faster.
- Resting drift: 0.05 / 0.07 / 0.10 / 0.14 bar lengths/s by tier, one direction, one switch mid-rest, then the fast move. The fish bar is never still.
- Power bar: filled from the bottom, rises 0.75 while held and falls 0.60 when released (starter pole). The darker tip is 0.10 (starter reel) times a fish factor (Minnow 1.0, Perch 0.8, Pike 0.6); the line drains at 2.5 m/s only while the tip touches the fish bar.
- Pull-back at Hard and Super hard is too strong for starter gear.

**Design requirement from the tester:** gear must make the power bar move faster or slower (the Pole's rise and fall rates, already in the Gear GDD), and the tip size depends on fish and gear; numbers get tuned later per fish, gear and lure.

**Assumptions confirmed:** hold-and-release with one control is satisfying; no pull-back on Easy and Medium works; the 30 s timer fits (Easy 3-12 s, Medium 7-15 s, Pike up to 29 s).
**Assumptions disproved:** a fish bar that rests still feels wrong; size-based line length (6-55 m) makes fish feel too different; Hard and Super hard are unwinnable with starter gear at the original pull-back.
**Emergent mechanics:** none beyond the above.

**GDD amendments this implies (not yet applied):**
- `design/gdd/fishing-duel.md`: rules 6-10 (marker becomes power level plus dark tip; the tip-touch rule; resting drift; start meters).
- `design/gdd/catch-roller.md`: F3, F4, F5 (start meters, bar speed by tier, tip size).
- `design/gdd/gear-stat-engine.md`: `marker_size` becomes the tip base size.
- `design/gdd/fish-and-pool-data.md`: per-species `bar_speed` and `meter_min` / `meter_max`, plus a new tip factor.
- `design/registry/entities.yaml`: the affected constants (`meter_floor`, `start_meters`, `fish_dwell_*`, `starter_reel_speed`).
- `design/gdd/game-concept.md`: Core Loop wording.
- `design/gdd/systems-index.md`: statuses of the touched GDDs.

> Note: touch input, the phone feel and the web export were not tested here; the technical director's web-export spike still stands.

**Next steps:**
1. `/design-review design/gdd/game-concept.md`
2. `/gate-check`
3. Amend the GDDs above (`/design-review` each after), then `/design-system` for anything new
4. `/map-systems` is already done: the systems index exists

---

## If Pivoting

Not applicable (verdict PROCEED).

---

## If Killing

Not applicable (verdict PROCEED).

---

## Lessons Learned

- **What assumptions were broken by actually building this?**
  The GDD's fish speeds (small fish faster) felt too forgiving, a resting fish bar felt dead, and start meters from 6 to 55 m made fish feel too different. The player wanted the marker to read as a power level with a darker tip.

- **What surprised us that didn't show up in the brainstorm?**
  The tester redesigned the marker into a power bar within the first sessions; this is a bigger design change than any number tweak, and it affects Gear, the Catch Roller and the Duel GDD.

- **What would we test differently next time?**
  Tag each duel with a build id in the log, use a fresh tester for first-impression data, test touch on a phone, and vary gear and lures to see the effect on the bar.

---

> *Prototype code location: `prototypes/fishing-duel-concept/`*
> *This code is throwaway. Never refactor into production.*
