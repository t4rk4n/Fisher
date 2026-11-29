# UX Spec: Fishing Duel HUD

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-28
> **Journey Phase(s)**: unknown (no player journey map). Arrives from the lure picker; leaves to the result card.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to land the fish they just cast for, within 30 seconds, using one thumb.** While it runs they need three things at a glance, without reading: where the marker is against the fish, whether they are gaining or losing line, and how much time is left. Everything else on the screen is secondary.

If the screen didn't exist, the game would have a world to walk and a pool to pick but nothing to play. If it were hard to read, a player would lose fish they could have caught, because the fight rewards reacting to the fish's position and the pull on the line, not remembering rules.

*Sources: `design/gdd/fishing-duel.md` Overview, Game Feel ("One thumb", "Pressure is readable").*

---

## Player Context on Arrival

- **When:** every fishing duel. The first time is early on the island, after the player first reaches a pool and presses the action button.
- **What they were just doing:** choosing a lure in the picker, seeing its difficulty rating (with a `?` when a harder fish may bite) and pressing CAST. The lure is already spent and the pool is already marked used.
- **Emotional state to design for:** focused and moderately time-pressured, calm at the start (the first seconds are free) and tense if the fish pulls hard. The player chose to be here.
- **Hand position:** a phone held in portrait, most often with one thumb resting on the screen. The hold works anywhere outside the HUD buttons, so no precise target is needed.
- **What they already know:** the fish's rating from the picker. This screen shows the hooked fish's own rating, which includes its quality.

---

## Navigation Position

This screen lives at: **Island → (wipe) → Fishing mode → lure picker (entry modal) → Duel, in the Fighting state.** The result card then opens over it, and a wipe returns to the island. It is context-dependent: reachable only after the picker's cast succeeds, never from a menu. There is one entry path.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Lure picker | CAST confirmed and the cast succeeds (roll, lure spent, pool marked used), then the picker closes | The catch plan (species, quality, length, rating), the lure used, the pool, the gear stats |

| Exit Destination | Trigger | Notes |
|---|---|---|
| Result card | The meters reach 0 (caught) or the timer reaches 30 s (lost). The card opens on that same tick | The outcome is already applied: fish stored, XP awarded. The card is dismissible at any time |
| Pause menu | `back`, `menu(pause)` or focus loss during the fight | The fight freezes exactly where it stopped. Resume returns here |
| Island (no card) | Give up in the pause menu | Irreversible: the lure and pool are spent, nothing is awarded, no card is shown |

The picker's `back` (cancel) happens before this screen is shown. Nothing is spent and the pool stays.

*Sources: `design/gdd/fishing-duel.md` rules 2–4, 11 and 12; Scene Flow rules 4, 5, 7 and 8.*

---

## Layout Specification

### ASCII Wireframe

```
+------------------------------------+ y 0
| Species ****    | 0:24       | || | | Z1 top strip, Z7 pause
| [Hard o ooo]    |            |     |
|====time bar======================= | Z2, y 33-37
| +------+ | pool name  ~          | | Z4 readouts (x 48-172)
| |  []  | | METERS 12.4 m          |
| |  ##  | | [#######------]        |
| | ##   | | REELING >>>            |
| |      | |                        |
| |      | |  water view:           | | Z5
| |      | |  line, ripples         |
| |      | |  HOLD TO REEL          |
| |      | |                        |
| +------+ |                  ( ACT )| | Z6 action button
+------------------------------------+ y 320
```

### Layout Zones

Internal pixels of the 180×320 view, worst case W 300. Arrangement A: bar left, readouts right (decision 2026-11-28).

| Zone | Contents | Extent | Notes |
|---|---|---|---|
| Z1 Top strip | Line 1: species name, quality stars, timer digits (16 px). Line 2: rating badge | x 4–145, y 2–32 | Nothing right of x 145, so it stays clear of the pause rectangle |
| Z2 Time bar | 4 px bar draining left to right | x 0–180, y 33–37 | Below the pause rectangle (y ≤ 29) |
| Z3 Power panel | The 24 px power bar (one bar length = 240 px) with the marker bracket (32 px wide) and the fish bar | x 2–42, y 40–284 | Far from the right thumb and from the action button |
| Z4 Readout panel | Pool name and shape, meters number (12 px digits) and gauge, status word with chevrons | x 48–172, y 40–112 | Opaque dark plate |
| Z5 Water view | Backdrop, the line, ripples, the "HOLD TO REEL" hint | x 48–172, y 116–262 | No readouts, only the hold hint. Ends 5 px above the action-button rectangle |
| Z6 Action button | Reel glyph, pressed look | Input F6 position (hit square about x 127–175, y 267–315 at W 300) | Nothing else registered inside it |
| Z7 Pause button | The HUD spec's slot 0 | x 151–180, y 0–29 at W 300 | Nothing within 6 px of it (duel GDD) |

Both reserved rectangles stay clear, which satisfies the HUD GDD's check V10.

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Power bar, marker, fish bar | Custom | Hollow bracket marker (chevrons inside while held), solid fish bar with a fish glyph | No (the hold works anywhere outside the HUD buttons) | **New: Power Bar** |
| C2 Meters gauge | Gauge | Number in metres, a bar full at the start meters and draining to 0, chevrons | No | **New: Progress Bar** (the library's open gap) |
| C3 Status word | Text | REELING, SLIPPING or STEADY | No | Reuses State Word Instead of Colour |
| C4 Timer and time bar | Number plus bar | `M:SS` digits and a draining bar | No | Progress Bar (new) |
| C5 Rating badge | Chip plus word | Tier word, chip shape, 1–4 pips | No | Rating Badge (extended with pips) |
| C6 Species and quality | Text plus stars | Species name, filled and hollow stars | No | None (plain text) |
| C7 Pool name and shape | Text plus glyph | Pool name, an optional shape per pool type | No | None |
| C8 Pause button | Icon button | Two-bar glyph | Yes | Top-Strip Icon Button |
| C9 Action button | Round button | Reel glyph, held look | Yes (hold) | Pressed Look, HUD E7 Hold state |
| C10 Backdrop | Static scene | Water bands in the pool's tint, the line, 2–3 ripple rings | No | None |
| C11 Hold hint | Text | "HOLD TO REEL", pulsing at 1 Hz before the first press | No | New cue (Reduce flashing applies) |

**Flagged for the pattern library:** Power Bar and Progress Bar are new patterns. The GDD's two small inconsistencies are carried to Open Questions: it says "no scaling" but also asks for a "one-frame 1.2× pop" on the timer at 5 s, and it doesn't say where the line is anchored.

*Sources: `design/gdd/fishing-duel.md` Visual/Audio and UI Requirements; `design/ux/hud.md` Layout Zones rule 5; Input F6.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | Marker against the fish bar on the power bar | It is the game: the thumb reacts to it |
| 2 | Meters gauge and number, plus the status word | Whether the player is gaining or losing line |
| 3 | Timer digits and the time bar | The 30 s deadline |
| 4 | Rating badge: tier word, chip shape and 1–4 pips | How hard this fish is |
| 5 | Species name and quality stars (shown from the start, decision 2026-11-28) | Context; doesn't change what the thumb does |
| 6 | Pool name and its shape | Identity of the water; the backdrop tint never carries it alone |
| 7 | Held indicator | Confirms the press registered (the action button's pressed look and the chevrons in the marker, decision 2026-11-28) |

---

## States & Variants

The screen is a read-only view of the duel session while it is Fighting. Every animation runs on duel time, so it freezes with `duel_running`.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Fighting (default) | The picker closes and the cast succeeds | Marker, fish bar, gauge and timer live |
| Free start | Meters pinned at the start value M0 while off the bar | Status STEADY, straight line, no chevrons, no warning tint |
| Reeling | Marker overlaps the fish bar | Marker fills solid, line taut, gauge ticks down with chevrons marching toward the rod (2 px steps every 0.5 s), status REELING |
| Slipping | Off the bar and the meters rising | Marker hollow, line sags into a 3 px curve, gauge refills with chevrons marching away, status SLIPPING and a "+" by the number |
| Steady | Off the bar with nothing happening (no pull-back, or pinned at M0) | STEADY, straight line, no chevrons |
| Low meters | Meters under 20% of M0 | The last gauge segment gets a 1 px highlight, no flashing |
| Held | `hold` true | Chevrons inside the marker, action button pressed. Not held: neither |
| Before the first press | No press yet in this fight | "HOLD TO REEL" pulses at 1 Hz. It is removed for the rest of the fight at the first press |
| Timer above 10 s | | White digits, plain time bar |
| Timer at 10 s or less | | Amber digits with a 1 px underline, and the time bar's last 10 s hatched |
| Timer at 5 s or less | | Adds a 2 px box around the digits and one frame of inverted digits once a second (decision 2026-11-28: no scale pop) |
| Paused, modal or hitch | `duel_running` false | Everything holds still, no tween across a zero frame time. After a resume the action button shows unpressed until a fresh press |
| Outcome (caught or lost) | Meters reach 0 or the timer reaches 30 s | On the outcome tick the duel hides its readouts (top strip, time bar, power bar, readout panel and hold hint) and keeps only the frozen backdrop and line under the result card (decision 2026-11-29, `catch-result-card.md`). The card owns the banner and the 0.5 s reveal. The duel draws no banner or catch flash (decision 2026-11-28) |
| Reduce flashing on | Player setting | "HOLD TO REEL" solid, chevrons and ripples static, the timer inversion steady from 5 s |
| Error | None on this screen | A failed roll keeps the picker open (the picker owns the message), before this screen shows |
| Loading, empty | None | No data is fetched. The plan exists before the fight starts |
| Keyboard last device | Key press or real mouse click | The action button hides (HUD rule 10). The hold hint stays |

---

## Interaction Map

Mapping interactions for touch (primary) and keyboard, with a mouse as a keyboard-class device. Gamepad is not planned.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Hold (anywhere) | Press and keep down | A touch anywhere in the game area not on a HUD button, left mouse button, or Space | Marker chevrons, action button pressed (touch only) | `hold` true while at least one such touch remains. The marker rises at its rise rate, otherwise it falls |
| Action button (C9) | Press and keep down | Touch that begins on it | Pressed look | Counts as `hold` until that touch ends, even if the finger slides off |
| Pause button (C8) | Tap | Touch released inside its square, or click | Pressed look | `menu(pause)`: Scene Flow opens the pause menu |
| Pause (keyboard) | Press | P or Esc | None | Same pause menu |
| Focus loss | Browser loses focus | System | The fight freezes | Scene Flow opens the pause menu |

A second finger down while holding changes nothing. Releasing every touch sets `hold` false. A touch that begins on the pause button never counts as `hold`. The pause menu is operated with Highlight and Nav (W and S or Up and Down move, `interact` applies), so a keyboard player can reach Give up. This closes the duel GDD's Open Question 7. Nothing on this screen needs hover, a drag, or precision.

---

## Data Requirements

This screen is read-only. It owns no game state, only an animation clock and the last meters value, which it keeps to tell that the meters are rising.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Marker position and size, fish bar position and size | Fishing Duel snapshot and plan | Read | Every tick |
| Meters `m` and start meters M0 | Duel snapshot and plan | Read | `m` is read every tick. M0 is fixed for the fight. The status word and chevron direction come from the change in `m` between ticks, so no pull-back value is needed |
| Elapsed time and `DUEL_TIME` | Duel snapshot | Read | Read every tick. Time left is `DUEL_TIME − elapsed`. The rounding for the display is open (Open Questions) |
| Hooked fish's rating (tier, word, colour, pips) | Catch plan, via Fish & Pool Data | Read | Fixed for the fight, read once when the screen starts. Includes its quality |
| Species name and quality | Catch plan, Fish & Pool Data names | Read | Fixed for the fight, read once. Names arrive translated |
| Pool name and type | The pool record | Read | Fixed for the fight, read once |
| `hold` | Input & Touch Controls | Read | Once per tick |
| `duel_running`, `duel_dt` | Scene Flow | Read | Freeze and clamped frame time |
| `action_visible`, pressed state | Input | Read | For the action button |

**Null handling:** a missing value draws its neutral form, is logged once and never stops the fight (HUD rule 13). A missing rating omits the badge and pips. A missing name leaves its slot empty. The UI never writes to the duel, the Inventory or the pool.

---

## Events Fired

No analytics events are defined for the MVP in any GDD. The events below are game-state calls.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Press and release the hold | none (the `hold` signal only) | — |
| Open the pause menu | `menu(pause)` or `back` to Scene Flow | — |
| Resume | none (Scene Flow closes the modal) | — |
| Give up | `leave_fishing(escaped)` | **Persistent**: the lure and pool were already spent, nothing is awarded |
| The fight ends (not a player action) | `add_fish(species, quality)`, `award(...)`, the Fishdex record, then the result card opens | **Persistent**: stored fish, XP and Fishdex. All applied before the card opens. Flag for the architecture team |

---

## Transitions & Animations

- **Enter:** the screen appears instantly when the picker closes and the cast succeeds. Scene Flow's wipe has already finished and the HUD was hidden during it. The fight starts on the first running tick.
- **Exit:** on the outcome tick the duel hides its readouts and the result card opens over the frozen backdrop. Dismissing it calls `leave_fishing(outcome)` and Scene Flow's wipe covers the HUD. Give up leaves through the same wipe with no card.
- **State-change animations:**
  - Chevrons march in 2 px steps every 0.5 s and never flash.
  - Two or three ripple rings move under 1 Hz.
  - The line is taut when reeling and sags into a 3 px curve when slipping.
  - The timer inverts for one frame once a second at 5 s or less.
  - "HOLD TO REEL" pulses at 1 Hz before the first press.
  - The marker and fish bar move 1:1 with their positions, rounded to whole pixels, with no tween and no trail.
- **Pause:** the whole screen holds still, with pulses and ripples frozen.
- **Motion sensitivity:** the backdrop is static apart from the ripples and the camera never moves. With Reduce flashing on, the chevrons, ripples and pulses stop (see States).

---

## Input Method Completeness Checklist

Gamepad is not a supported input (technical preferences), so its block is dropped. Items that don't apply to this screen are marked N/A with the reason, and unticked items are in Open Questions.

**Keyboard**
- [x] Every action available by touch or mouse is available by keyboard: hold is Space, pause is P or Esc, and Give up is reached in the pause menu with W/S and `interact`
- [x] Esc opens the pause menu and never quits the game
- [x] N/A Tab order, visible focus and focus trap: nothing on this screen takes keyboard focus. The pause menu is a modal that owns input and uses Highlight and Nav

**Mouse**
- [x] Clickable hit target (the pause button) is at least 48 CSS px
- [x] Left button held counts as `hold`. Hover states are N/A by design (no hover interactions)
- [ ] Right-click behaviour is not defined in the Input GDD (Open Questions)
- [x] N/A Scroll wheel: there are no scrollable zones

**Touch**
- [x] The pause and action buttons are at least 48 CSS px
- [x] Everything is achievable with one thumb in portrait (hold anywhere)
- [ ] Edge swipes and browser long-press on a hold-anywhere screen are not specified (Open Questions)

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | Space to hold, P or Esc to pause, W/S and `interact` in the pause menu |
| Text contrast | All text on opaque dark panels at 4.5:1 or better. The marker frame and the fish bar are at least 3:1 against the bar panel. Yellow and orange rating chips use dark text. The amber timer digits are checked on their panel (Open Questions) |
| Minimum text size | 8 px for primary labels, 7 px for secondary text, and 12–16 px digits for the meters and timer |
| Colour independence | See the audit below |
| Reduced motion | Reduce flashing on: the hold hint is solid, chevrons and ripples are static, and the timer inversion is steady from 5 s |
| Flash limits | The hold hint pulses at 1 Hz, the timer inverts for one frame once a second, and nothing else flashes. Under the 3 per second guidance (recalled, unverified). No full-screen flash exists |
| One-hand play | Hold anywhere, with one thumb |
| Timed input | The fight is a fixed 30 s. There is no extension or assist. This is a recorded limitation (accessibility file) |
| Screen reader | NOT SOURCEABLE on a Web export. Not specified |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Rating chip colour | Difficulty | Tier word, chip shape, 1–4 pips |
| Reeling or slipping | Gaining or losing line | Solid or hollow marker, taut or sagging line, chevron direction, the status word |
| Timer amber | Time running out | Underline, hatched time bar, a box at 5 s, one-frame inversion |
| Pool tint | Which water | The pool name and an optional shape per type |
| Quality | Fish quality | Filled against hollow stars |
| Low meters | Close to landing | A 1 px highlight on the last gauge segment |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Species name (Z1 line 1) | 12 glyphs, longer ends in `…` | **HIGH PRIORITY.** A 17-glyph name would run into the stars and timer. Truncate with `…` |
| Rating badge (tier word plus chip plus pips) | The word up to 10 glyphs (for example "Super hard") | **HIGH PRIORITY.** About 94 of the 96 px available. Tier names are fixed by Fish & Pool Data, so their translations must fit or drop the pips |
| Pool name | 14 glyphs, longer ends in `…` | Medium. The panel has room for about 19 |
| Status words (REELING, SLIPPING, STEADY) | 8 glyphs | Low. The panel is 124 px wide |
| "HOLD TO REEL" | 12 glyphs, one line | Low. A 17-glyph version still fits the 124 px water view |
| Meters (`12.4 m`) | Number plus a unit | Use the locale's decimal separator |
| Timer | `M:SS` | Locale-neutral digits |

All visible strings go through `tr()`.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The screen appears on the frame the picker closes. Over one full 30 s fight at W 390 on the target phone, at least 95% of frames take 16.7 ms or less (60 fps), and the marker never skips a position. The figure is provisional until the duel's performance budget is set (duel GDD Open Question 15).
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps the pause button's rectangle or the action button's rectangle, nothing is drawn on the letterbox bars, and the readout panel ends above the action button.
- [ ] **Core loop.** Holding (touch anywhere outside the buttons, Space or the left mouse button) raises the marker on the same frame and releasing lets it fall. A touch on the pause button never holds. The marker never leaves the bar.
- [ ] **Status.** Over the fish bar the status reads REELING and the gauge falls. Off the bar with the meters rising it reads SLIPPING with a "+", and the chevrons march away. Off the bar with the meters at their start value it reads STEADY.
- [ ] **Timer.** At 10 s or less the digits are amber with an underline and the time bar's last 10 s are hatched. At 5 s or less a box appears and the digits invert for one frame each second.
- [ ] **Information shown.** Species name, quality stars, a rating badge (word, shape and pips), the pool name and the held cue are visible from the start of the fight.
- [ ] **Pause.** The pause button, P, Esc and a focus loss each open the pause menu and freeze everything. Resume continues exactly where it stopped, and the action button shows unpressed until a fresh press.
- [ ] **Outcome.** When the meters reach 0 or the timer reaches 30 s, the result card opens on that tick over a frozen backdrop. The duel's timer, meters, bars and readouts are no longer visible, and it draws no banner or flash of its own.
- [ ] **Navigation.** Give up is reachable by keyboard and returns to the island with no card. The picker's Back, before the fight, spends nothing.
- [ ] **Missing data.** A missing rating omits the badge and pips, a missing name leaves its slot empty, and the fight carries on.
- [ ] **Accessibility.** In a greyscale capture reeling, slipping and steady are distinguishable. With Reduce flashing on there is no pulsing, marching or ripple movement. Text measures 4.5:1 against its panel with a contrast tool.
- [ ] **Evidence captured.** Screenshots of: the free start, reeling, slipping, low meters, the timer at 10 s and at 5 s, the hold hint, and the paused state.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | New patterns Power Bar and Progress Bar (and a pip variant of Rating Badge) need adding to the library, and the hold hint is a new cue | ux-designer | Next library edit |
| 3 | Where is the line anchored (rod to marker, rod to fish bar)? The GDD doesn't say | art-director, game-designer | Before asset specs |
| 4 | How is the time left rounded for the digits (round up, like the HUD card)? | game-designer | Before epics |
| 5 | Right-click behaviour during the duel is not defined | Input | Before epics |
| 6 | Edge swipes and long-press on a hold-anywhere screen, in a browser. NOT SOURCEABLE | technical-director | ADR |
| 7 | Apply this spec's decisions to the duel GDD: no scale pop, the card owns the outcome, species and stars shown, the hold cue (closes Duel Open Questions 7, 8, 16 and 17) | game-designer | Before epics |
| 8 | Reduce flashing now also covers chevrons, ripples and the hold hint. Update the HUD spec, accessibility file and library | ux-designer | Next edits |
| 9 | The accessibility matrix row for the Fishing Duel moves from Not Started to Partial | ux-designer | Next edit |
| 10 | Check the amber timer digits against their panel for 4.5:1 | ux-designer | Before the Polish gate |
| 11 | The fixed 30 s timer is an accepted accessibility limitation. Revisit at the Vertical Slice gate | producer | Vertical Slice gate |
| 12 | The fight-end events (`add_fish`, `award`, the Fishdex record) are persistent and flagged for the architecture team | technical-director | ADR |
| 13 | The performance criterion's 16.7 ms and 95% figures are a proposal, to be confirmed with the duel's performance budget (duel GDD Open Question 15) | lead-programmer, producer | Architecture phase |
