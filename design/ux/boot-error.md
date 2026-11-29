# UX Spec: Boot Error and Error Screens

> **Status**: Approved
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Journey Phase(s)**: unknown (no player journey map). Shown at launch, or after a failed scene switch, when the game cannot continue.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to know what went wrong, in plain words, and what they can do about it, so they can get back to playing with as little loss as possible.** When the problem is the save, they also want to know whether their progress is safe and whether erasing it is their choice and not the game's. The screen also serves whoever is testing or fixing the game: it must name the failed check or table precisely enough to fix it.

If the screen didn't exist, a failure at launch would be a blank or frozen page, and the player could not tell a broken game from a slow one or recover a save by retrying. If it were vague, a player with a damaged save might erase their progress by guessing.

*Sources: Scene Flow rules 9 and 13 and UI Requirements; Save & Load UI Requirements and States.*

---

## Player Context on Arrival

- **When:** at launch, before the island has loaded, or in the middle of play when a switch between the island and the fishing scene fails. Most players never see it.
- **What they were just doing:** opening the game, or crossing into a fishing scene. Nothing of their own caused it, and they did not choose to be here.
- **Emotional state to design for:** confused and anxious, and worried about their save. Trust is at stake, so the screen must be calm, plain and honest.
- **What they already know:** nothing about the cause. They may see a blank world behind the screen, or no world at all.
- **Hand position:** a phone in portrait with a thumb free, or a keyboard.

---

## Navigation Position

This screen lives at: **Boot → BootError** at launch, or **Island or Fishing → (a failed switch) → TransitionError** during play. It is not part of normal navigation. It is reached only by a failure and has no menu entry. The HUD is hidden, and the only other thing drawn is the action button in its Confirm state. There is no way out except the buttons below.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Boot, a data table | Any boot table (the map, Fish & Pool Data, camera constants, the XP curve, Fishdex constants, hats) loads as Invalid | A list of every failure from every Invalid table |
| Boot, a load timeout | The whole boot set isn't Ready within 5 s of hold time | The fact that it timed out |
| Boot, the save | `save_damaged`, `save_too_new`, `save_unsupported`, `storage_unavailable`, `new_game_failed`, `not_ready` or a failed save constant | The code, and for a damaged save the reason for each copy |
| A scene switch | The switch between the island and the fishing scene times out (5 s) or reports a failure | The target of the failed switch ("Fishing" or "Island") |

| Exit Destination | Trigger | Notes |
|---|---|---|
| Boot again | Retry | Reloads every boot table and the save. Progress comes from the save, so anything not yet saved is lost. Always available and repeatable |
| A new game | Start over, then the confirm "Erase and start over" (a damaged save only) | **Irreversible:** erases both save copies, then starts a new game and saves it |
| Back to the error | The confirm's Cancel | Nothing is erased |

A first launch with no save at all is not an error: it simply starts a new game. `back`, the menu keys and `nav` do nothing here.

*Sources: Scene Flow rules 2, 9, 11 and 13; Save & Load rules 7 and 8 and amendment SL1; Input & Touch Controls rule 2 (the Error context).*

---

## Layout Specification

### ASCII Wireframe

A damaged save, at W 300. Wording is an example.

```
+------------------------------------+ y 0
| Your save can't be read            | title
|                                    |
| Both copies of your save are       | plain message
| damaged. You can try again, or     |
| start over. Starting over erases   |
| the save.                          |
|                                    |
| Details                            | details block
|  current:  bad_check               |
|  previous: unreadable              |
|                                    |
|                                    |
| [ Start over ]                     | Start over (damaged save only)
| [   Retry    ]            ( ACT )  | Retry, action button corner
+------------------------------------+ y 320
```

The confirm state replaces the message and details. This sketch is **not to scale**: the buttons are drawn under the prompt, but in the zones below they sit low on the screen (y 198–261), with a gap between the prompt and the buttons:

```
| Erase your save and start a new    |
| game? This can't be undone.        |
| [ Erase and start over ]           | full width
| [ Cancel ]  <-- highlight starts   | full width, safe default
```

### Layout Zones

Internal pixels, worst case W 300 (`hit_side` 29, gap 5). One opaque panel fills the game area. There is no dim layer, because the error screens are not modals and at boot there may be no world. The HUD is hidden and only the action button shows.

| Zone | Contents | Size and position at W 300 | Notes |
|---|---|---|---|
| Z1 Title | One or two lines | x 4–176, y 6–22 | "Your save can't be read", "Something went wrong" and so on |
| Z2 Plain message | The fixed sentences for this error, up to 6 lines of 28 glyphs | y 28–76 | Says what happened, what Retry does, and what Start over would erase |
| Z3 Details block | The label "Details" and up to 11 lines of developer text | y 82–182 | The failed check, table, row, field, code or target. Longer lists end with "… and N more". The full list goes to the browser console |
| Z4 Buttons | Start over (when offered) above Retry | Start over x 4–120, y 253–282. Retry x 4–120, y 287–316 | 116 × 29, beside the action button, as the picker's CAST and the card's OK |
| Z5 Confirm area | The confirm prompt and its two buttons | Prompt y 28–56. Erase and start over x 4–176, y 198–227. Cancel x 4–176, y 232–261 | Replaces Z2, Z3 and Z4. Full-width buttons end at y 261, above the action button's rectangle. They sit low on purpose: within thumb reach, clear of the action-button rectangle, and apart from the prompt so the destructive choice is a deliberate reach. The gap y 56–198 stays empty |
| Z6 Action-button corner | The HUD's Confirm button | Hit square about x 127–175, y 267–315 | Nothing else is registered inside it |

**Keyboard.** In the Error context `nav` up and down move a highlight between the screen's buttons (Input amendment, decision 2026-11-29). It starts on Retry, and on Cancel in the confirm. `interact` presses the highlighted button. `back` and the menu keys do nothing.

**The restored-save note** is not on these screens. It is a small modal on the first island frame: the dimmed island, a plate (x 8–172, vertically centred on y 160: y 146–174 for two lines, 28 px high, or y 142–178 for three, 36 px high, which the 40% expansion of the English text may need) with one to three lines of 26 glyphs, and OK in the same strip as the picker's CAST (x 4–120, y 287–316).

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Panel | Background | An opaque panel filling the game area | No | None (the error screens are not modals) |
| C2 Title | Text | A short name for the problem | No | Error Screen |
| C3 Plain message | Text | Fixed sentences per error code | No | Error Screen (extended with a player-facing layer) |
| C4 Details block | Text | Developer text: failed checks, codes, a target | No | Error Screen (developer-facing layer) |
| C5 Retry | Button | "Retry" | Yes | Primary Action Strip (beside variant) |
| C6 Start over | Button | "Start over" | Yes, damaged saves only | **A destructive variant** (library gap) |
| C7 Confirm prompt | Text | "Erase your save and start a new game? This can't be undone." | No | Confirm Sub-State |
| C8 Erase and start over | Button | The words "Erase and start over" | Yes | Confirm Sub-State, destructive variant |
| C9 Cancel | Button | "Cancel" | Yes | Confirm Sub-State |
| C10 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |
| C11 Restored-save note | Modal | "We restored your previous save." and OK | Yes (OK) | **New: Notice Modal**, with Dim Layer and Primary Action Strip |

**Flagged for the GDDs and the library (applied 2026-11-29):** `nav` live in the Error context is in the Input GDD. The second button, the confirm and the plain-plus-details wording (SL1) are in Scene Flow rules 2, 9 and 11, and the notice modal is in rule 13. The library has the Notice Modal and a destructive button variant. Still open: SL1's flush and save-trigger parts, and the ids and roles (Scene Flow Open Question 12).

*Sources: Scene Flow rule 13; Save & Load UI Requirements and SL1; Input & Touch Controls rule 2; `design/ux/interaction-patterns.md`.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | The plain-word message: what happened and what to do | The player's whole need |
| 2 | Retry | The way forward, always available |
| 3 | The title | A one-glance name for the problem |
| 4 | Start over, only when the save is damaged | The destructive choice, kept second and clearly worded |
| 5 | The details block | For whoever is fixing it, not for the player |
| 6 | The confirm prompt, when open | It replaces the message and details until answered |

---

## States & Variants

Each variant has a title, a fixed plain message, a details block and its buttons. The plain wording is example text and the writer's call.

| State / Variant | Trigger | Title and plain message (examples) | Details block | Buttons |
|---|---|---|---|---|
| Boot data invalid | A boot table loads as Invalid | "The game couldn't start". "Some game data didn't load. Try again. If it keeps failing, the game needs a fix." | Every failure: code, table, row, field | Retry |
| Boot timed out | The boot set isn't Ready after 5 s | "The game is taking too long". "Loading didn't finish. Try again." | "Timed out after 5 s" | Retry |
| Save damaged | Both copies are unreadable | "Your save can't be read". "Both copies of your save are damaged. You can try again, or start over. Starting over erases the save." | Each copy and its reason | Retry, Start over |
| Save too new or unsupported | `save_too_new` or `save_unsupported` | "Your save needs a newer game". "This save was made by a different version. Update the game and try again. Clearing this site's data is the only other way out, and it erases the save." | The version numbers | Retry |
| Storage blocked | `storage_unavailable` | "Your browser is blocking storage". "The game can't save here. Private mode or a browser setting may be blocking storage. Change it and try again." There is no play-without-saving mode | The storage error | Retry |
| Not ready | `not_ready` | "Still starting up". "The game isn't ready yet. Try again." | The code | Retry |
| New game failed | `new_game_failed` | "Couldn't start a new game". "Starting a new game failed. Try again." After Start over: "Your save was erased, but a new game couldn't start. Try again." | The code | Retry |
| Erase failed | `erase_failed` after Start over | The damaged-save screen with the added line "Erasing failed. Try again." | The code and reasons | Retry, Start over |
| Save constant failed | A Save & Load constant is invalid | "The game couldn't start". "A setting for saving is wrong. Try again." | The constant's name | Retry |
| Transition error | A switch times out or fails | "Something went wrong". "The game couldn't switch to {Fishing or Island}. Retry reloads your last save." | The target and "timed out after 5 s" | Retry |
| Confirming | Start over was pressed | "Erase your save and start a new game? This can't be undone." The highlight starts on Cancel | None | Erase and start over, Cancel |
| Long details | More failures than fit | The first 11 lines, then "… and N more". The full list goes to the browser console | | |
| Unknown code | An error code the screen doesn't know | "Something went wrong. Try again." | The code | Retry |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. Retry stays | | |
| Window resized | Game-area size changes | Layout rebuilt, the highlight kept | | |
| Restored-save note | The previous copy was used because the current one was damaged | A modal on the first island frame: "We restored your previous save." with OK. Some recent progress may be missing | | OK |
| Not an error | A first launch with no save, or one copy missing while the other loads | A new game starts. No screen and no notice | | |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned. Only `interact`, `pick` and (new) `nav` are live in the Error context.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Retry (C5) | Tap, click, `interact` while highlighted, or the action button (always, on the main screen) | Touch released inside, click, `interact` | Pressed look | Returns to Boot: reloads every boot table and the save. Repeatable any number of times |
| Start over (C6) | Tap, click or `interact` while highlighted | Touch released inside, click, `interact` | Pressed look | Opens the confirm. Nothing is erased yet |
| Erase and start over (C8) | Tap, click or `interact` while highlighted | The same | Pressed look | Erases both copies, starts a new game and saves it |
| Cancel (C9) | Tap, click or `interact` while highlighted | The same | Pressed look | Closes the confirm. Nothing is erased |
| Highlight | `nav` up and down | W or S, Up or Down | The highlight moves one button, with no wrap | Starts on Retry, and on Cancel in the confirm |
| Action button (HUD) | Press | Touch | HUD pressed look | **On the main screen it always presses Retry, whatever is highlighted. In the confirm it always presses Cancel, whatever is highlighted.** It never follows the keyboard highlight, so it can never open the confirm or press Erase, even after a keyboard player moved the highlight and a later touch brought the action button back |
| Restored-save note OK (C11) | Tap, click, E, Enter or Esc | Touch, click, `interact`, `back` | Pressed look | Closes the note |

`back`, `menu` and Esc do nothing on the error screens, and a touch outside every button does nothing. A mouse never produces `interact`, so the buttons are the mouse's way in. In the confirm only Erase, Cancel and the action button respond. Erase fires from exactly these inputs: a tap or click released inside its own button, or `interact` (E or Enter) while the keyboard highlight is on it. The action button and every other touch or click can't erase the save.

---

## Data Requirements

This screen reads results and writes only through Start over. It owns no game state, only the highlight and whether the confirm is open.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Boot table results: code, table, row id, field | Scene Flow, from each boot table | Read | Once, when the screen opens. Includes the map's failed check and subject |
| The kind of error and the target of a failed switch | Scene Flow | Read | "Fishing" or "Island" |
| The load result: code, source, warnings, notice, or the code with a reason per copy | Save & Load (`start()`) | Read | Codes: `save_damaged`, `save_too_new`, `save_unsupported`, `storage_unavailable`, `new_game_failed`, `not_ready`, `save_constant`, `erase_failed` |
| `restored_previous` notice | Save & Load (`start()`) | Read | Shown once by the note on the first island frame |
| Erase both copies and start a new game | Save & Load (`start_over()`) | Write | The only write. Irreversible |
| `action_visible`, touch state | Input | Read | For the HUD's button and the pressed look |

**Update frequency:** everything is read once when the screen opens. An error is final until Retry. **Null handling:** an unknown code shows "Something went wrong. Try again." with the code in the details. Missing details omit the block. The screen never blocks Retry. The warnings `player_reset` and `fishdex_dropped` are not shown (Open Questions).

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Retry | `pick` (id `retry`) to Scene Flow | **Persistent consequence:** Scene Flow discards live island state and Save & Load restarts and reloads, so progress since the last save is lost |
| Start over | none (opens the confirm) | — |
| Erase and start over | `start_over()` to Save & Load | **Persistent and irreversible:** erases both save copies, starts a new game and saves it. Flag for the architecture team |
| Cancel | none | — |
| OK on the restored-save note | none (Scene Flow closes the modal) | — |

---

## Transitions & Animations

- **Enter:** the error screen cuts in on the frame the failure is known. The wipe does not play into it. There is no animation.
- **Exit:** Retry hands back to Boot and Scene Flow's normal boot follows. Start over, once erased, starts a new game and goes to the island. Cancel returns to the error screen on the same frame.
- **Timers:** none on the screens. The 5 s switch timeout causes an error but is not shown. Nothing auto-dismisses, and the restored-save note has no timer.
- **Motion:** none, so there is nothing for Reduce flashing to change. The details block is static.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard: `nav` moves the highlight between buttons (new), and E or Enter presses the highlighted one
- [x] The screen's own nav order replaces Tab: Retry then Start over (or Erase then Cancel in the confirm), with no wrap
- [x] Focus is visible at all times: a heavier outline plus a drawn triangle
- [x] The screen captures all input, so focus cannot leave it
- [x] Esc, I, F, P and Space do nothing here. Esc never quits the game
- [x] `nav` is live in the Error context: the Input GDD now has it, so every button is reachable by keyboard (Open Questions 2)

**Mouse**
- [x] Every button is at least 48 CSS px, with at least 8 CSS px between them
- [x] A click presses a button. A click on the action button does nothing
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and nothing scrolls

**Touch**
- [x] Every target is at least 48 CSS px
- [x] Everything is achievable with one hand in portrait
- [x] No swipe, drag or long-press gestures

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | W/S or Up/Down move the highlight, E or Enter presses it. Esc does nothing (in the Input GDD) |
| Text contrast | All text on one opaque panel at 4.5:1 or better |
| Minimum text size | One pixel font at 1×, 6 × 8 px glyphs, nothing smaller |
| Colour independence | Nothing on these screens uses colour to carry meaning. See the audit below |
| Reduced motion | Nothing moves, so there is nothing to reduce |
| Flash limits | No flashing, pulsing or flicker |
| One-hand play | One tap to Retry. Erasing takes two taps and a deliberate choice |
| Timed input | No timer. The 5 s switch timeout is a cause of an error, not a UI timer |
| Reading time | Nothing auto-dismisses, and the restored-save note has no timer |
| Pause anywhere | Not pausable: nothing is running on these screens (a recorded restriction) |
| Screen reader | NOT SOURCEABLE on a Web export. All state is plain text |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Start over against Retry | The risky choice against the safe one | The words, the position (Start over is above Retry), and a two-step confirm |
| Erase against Cancel | The destructive choice against the safe one | The words "Erase and start over" and "Cancel", and the highlight starting on Cancel |
| Highlighted button | The current selection | A heavier outline and a drawn triangle |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Plain message | Up to 6 lines of 28 glyphs. The longest English text ("needs a newer game") fills all 6 | **HIGH PRIORITY.** +40% needs about 8 lines. Shorten the sentences or allow more lines |
| Title | Up to 2 lines of 28 glyphs. "Your browser is blocking storage" is 32 | Medium. +40% is 45 glyphs, still 2 lines |
| Erase and start over button | 172 px wide. English is 120 px | Medium. +40% is 168 px, which just fits |
| Start over and Retry buttons | 116 px wide. English "Start over" is 60 px | Low |
| Confirm prompt | "Erase your save and start a new game? This can't be undone." is 59 glyphs, 3 lines | Low. The area has room for 8 lines |
| Restored-save note | "We restored your previous save." is 31 glyphs, 2 lines. At +40% (43 glyphs) it may take 3 lines, and the plate grows to 36 px | Low |
| Details block | 28 glyphs per line, up to 11 lines | Developer text. It is not translated, and long identifiers are cut with `…` |

All player-facing strings go through `tr()`. Messages are whole sentences with a slot only for the target ("Fishing" or "Island") and the version numbers.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The error screen appears on the frame the failure is known, with the title, message, details and buttons already drawn.
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps, every button is clear of the action button's rectangle, and the plain message and title fit without cutting a word.
- [ ] **Variants.** Each failure shows its own title and plain message. A damaged save shows Retry and Start over. Every other variant shows Retry only.
- [ ] **Retry.** Retry returns to Boot and reloads the tables and the save. It can be pressed any number of times.
- [ ] **Start over.** Start over opens the confirm with the highlight on Cancel. Cancel erases nothing. "Erase and start over" erases both copies and starts a new game. A touch anywhere else in the confirm does nothing.
- [ ] **Action button.** On the main screen the action button always presses Retry, and in the confirm it always presses Cancel, whatever the keyboard highlight is on. Even with the highlight on Start over or Erase and a touch then bringing the action button back, it never opens the confirm and never erases. Erase fires only from a tap or click released inside its own button, or E or Enter while it is highlighted.
- [ ] **Keyboard.** Up and Down (or W and S) move the highlight between the buttons with no wrap. E or Enter presses the highlighted button. Esc, I, F, P and Space do nothing.
- [ ] **Details.** The details block lists the failed check, code or target. More than 11 lines end with "… and N more".
- [ ] **Not an error.** A first launch with no save starts a new game and shows no error screen.
- [ ] **Restored-save note.** When the previous copy was used, "We restored your previous save." appears once on the first island frame. OK, E, Enter or Esc closes it, and it doesn't reappear on the next launch.
- [ ] **Accessibility.** The risky and safe buttons are distinguishable by words and position in a greyscale capture. Text measures 4.5:1 against the panel. Every button is at least 48 CSS px.
- [ ] **Evidence captured.** Screenshots of: a boot data failure, a damaged save, the Start over confirm, too new, storage blocked, a transition error, and the restored-save note.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | RESOLVED 2026-11-29 (Input amendment applied: `nav` live in the Error context, highlight starts on Retry, Cancel in the confirm). The full SS4 press state and an `action_pressed` read remain Input Open Question 18 | Input | Done |
| 3 | RESOLVED 2026-11-29, partly (SL1's second button, the confirm and the plain-plus-details wording are applied to Scene Flow rules 2, 9 and 11; SL1's flush and save-trigger parts are NOT applied) | game-designer | Done |
| 4 | RESOLVED 2026-11-29, partly (Notice modal added to Scene Flow rule 13; Notice Modal and destructive button variant added to the library). Ids and roles are still open as Scene Flow Open Question 12 | game-designer, ux-designer | Done |
| 5 | The warnings `player_reset` and `fishdex_dropped` are not shown, and a notice after repeated write failures isn't decided (Save & Load Open Question 3) | game-designer | Before epics |
| 6 | The player wording is example text. A writer must finalise it within 28 glyphs per line. The longest message fills all 6 lines, so +40% needs a plan | writer | Before localization |
| 7 | A flipped bit in the save version shows "needs a newer game", and the only way out is clearing the site's data (Save & Load Open Question 9, accepted) | game-designer | Accepted |
| 8 | Retry discards progress since the last save. The TransitionError text says so. Consider an autosave before entering the fishing scene | game-designer | Before epics |
| 9 | RESOLVED 2026-11-29 (Error Screen pattern rewritten for the plain message plus details block, and `nav`). Was: library said "developer-facing" | ux-designer | Done |
| 10 | The details block shows 11 lines and sends the full list to the console. Confirm that suffices for fixing boot data failures | lead-programmer | Before epics |
| 11 | Right-click behaviour on the error screens is not defined | Input | Before epics |
| 12 | Roles for Start over, Erase and Cancel are not defined (library Open Question 8). Retry is id `retry`, role `confirm` | Input, game-designer | Before epics |
| 13 | Start over and Erase are persistent and irreversible. Flagged for the architecture team | technical-director | ADR |
| 14 | The pressed look on screen buttons needs the press-down state (SS4) | Input, ui-programmer | Before the Vertical Slice |
| 15 | RESOLVED 2026-11-29 (accessibility-requirements.md updated). Was: update matrix rows for Scene Flow and Save & Load | ux-designer | Done |
| 16 | Contrast figures and the pixel font's glyphs are unverified | ux-designer | Before the Polish gate |
