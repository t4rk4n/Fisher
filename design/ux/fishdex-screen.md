# UX Spec: Fishdex

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Journey Phase(s)**: unknown (no player journey map). Opened from the island to review the log of caught species.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to see how much of the log they have filled: which species they have caught, how big and how good their best is, and which they haven't found yet.** It is the collection goal made visible ("level up and fill the Fishdex"), so a glance should say how close they are to Complete and what is still missing, without any reading. If a milestone reward was waiting to be paid, they want to see it was.

If the screen didn't exist, collecting would have no scoreboard and the milestone coin rewards would arrive without explanation. If it showed too much or needed taps to read, it would stop being a quick check and become a chore.

*Sources: Shop & Fishdex Screens GDD Overview and rules 11 and 12; Fishdex GDD Overview.*

---

## Player Context on Arrival

- **When:** any time on the island. Often right after a catch that showed NEW SPECIES or NEW BEST on the result card, or when deciding which pool to try next. The first visit is after the first catch, with one species found and two still locked.
- **What they were just doing:** walking the island. The world is frozen while the Fishdex is open and there is no timer.
- **Emotional state to design for:** calm and curious, often proud after a new species. The player chose to open it.
- **What they already know:** what they just caught and roughly how many species exist.
- **Hand position:** a phone in portrait, a thumb on the Fishdex button or a finger on the F key.

---

## Navigation Position

This screen lives at: **Island (Overworld) → Fishdex (modal over the island).** It is context-dependent, reachable only on the island, and has two entry paths that do the same thing: the F key and the HUD's Fishdex button (slot 2, two pitches left of the pause button). It cannot be opened during a fight, a transition, boot or an error screen, and it never stacks on another modal.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Island, keyboard | The F key publishes `menu(fishdex)` | The log, read when the screen opens. Opening first asks the Fishdex to pay any pending milestone coins, then reads the summary and each species |
| Island, touch or mouse | The HUD's Fishdex button publishes the same `menu(fishdex)` | The same |

| Exit Destination | Trigger | Notes |
|---|---|---|
| The island | Close, Esc or the F key | Nothing is lost on exit, because the screen only reads the log. Any coins paid on opening are already in the Inventory. Nothing is remembered for the next visit |

Scene Flow accepts the open request only in the Island mode, in the Overworld context, with the modal slot empty. In any other state the request is ignored and the screen is never built. Paying the pending coins on opening is the only effect the screen has on the game.

*Sources: Shop & Fishdex Screens GDD rules 2, 9 and 11; Fishdex GDD rules 9 and 11; `design/ux/hud.md` E6.*

---

## Layout Specification

### ASCII Wireframe

Two species found and a settle line, at W 300. Quality words, counts and lengths in the wireframe are examples, not real data.

```
+------------------------------------+ y 0
|[Close]  Fishdex              2 / 3 | header, 29 px, no top inset
| +30 coins from your log            | settle line (shown once, only when it applies)
| +--------------------------------+ |
| |[~] Minnow               x12    | | discovered slot, 40 px
| |    *** Fine                    | |
| |    9.4 cm best                 | |
| +--------------------------------+ |
| |[~] Perch                 x4    | |
| |    ** Good                     | |
| |    21.0 cm best                | |
| +--------------------------------+ |
| |[.] ???                         | | locked slot: flat glyph
| |    Not caught yet              | |
| +--------------------------------+ |
|                         ( ACT )    | action button corner
+------------------------------------+ y 320
```

### Layout Zones

Internal pixels, worst case W 300 (`hit_side` 29, gap 5). One opaque panel fills the game area, so the dimmed island and the HUD status block are fully covered (the Bag and Shop decision, applied here).

| Zone | Contents | Size and position at W 300 | Notes |
|---|---|---|---|
| Z1 Header | Close (x 4–44, the word "Close"), the title "Fishdex" (x 50–92), and `discovered / total` or "Complete" right-aligned to x 176 | 29 high, from y 0 | No top inset. No coin total (decision 2026-11-29) |
| Z2 Settle area | Up to five 8 px lines: the coins paid, the coins waiting, and "All {total} species found" | From y 34, up to 40 high | Built when the screen opens and unchanged while it is open. Empty when nothing applies, and the list moves up |
| Z3 Slot list | One slot per species in the species table's order | x 4–176, from y 34 (or below Z2 plus 5) to y 265 | Slots are 40 high at pitch 44, so 4 to 5 fit. The 3 MVP species always fit |
| Z4 Scroll strip | Scroll Up (x 4–33) and Down (x 38–67) | y 287–316, 29 high | Exists only when the species outgrow Z3 (never in the MVP) |
| Z5 Action-button corner | The HUD's Confirm button | Hit square about x 127–175, y 267–315 | The list ends 2 px above it. Nothing is registered inside it |

**Slot layout** (not pressable, so nothing is registered): a 16 × 16 species glyph at x 8–24, then a text column x 30–172 with three 8 px lines. Line 1 is the species name (up to 14 glyphs, longer ends in `…`) and `x{count}` right-aligned. Line 2 is the best quality as stars (9 × 9, 3 px apart) and its name. Line 3 is `{length} cm best` to one decimal. A locked slot shows the same glyph in one flat tone, `???` on line 1 and "Not caught yet" on line 2, with no count, length or quality.

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Close control | Button | The word "Close" | Yes | Back / Close (Close variant, y 0 as in the Bag and Shop) |
| C2 Title | Text | "Fishdex" | No | None |
| C3 Progress count | Text | `2 / 3`, or "Complete" when every species is found | No | None (plain text) |
| C4 Settle lines | Text | "+{n} coins from your log" and "{n} coins waiting: coin purse full" | No | Notice / Result Line (an instance, shown once) |
| C5 Completion line | Text | "All {total} species found" | No | None |
| C6 Discovered slot | Panel | Glyph, name, count, best quality, best length | No | None |
| C7 Locked slot | Panel | A flat-tone glyph, `???`, "Not caught yet" | No | State Word Instead of Colour |
| C8 Scroll controls | Buttons | An up and a down arrow with words | Yes, only when the list scrolls | Scrolling List |
| C9 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |

**Flagged for the GDD and the library (applied 2026-11-29):** Close at y 0 and the full-screen panel, the scroll strip at the bottom left, no coin total and no best-moved marker are this spec's decisions. They are now in the Shop & Fishdex Screens GDD and the Fishdex GDD. The library's Scrolling List and Back / Close have been updated.

*Sources: Shop & Fishdex Screens GDD rules 11–12; Fishdex GDD rules 9 and 11; `design/ux/interaction-patterns.md`; `design/ux/inventory-equipment-screen.md`; `design/ux/shop.md`.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | The species slots: found or not, with the best catch | The log itself |
| 2 | `discovered / total`, or "Complete" | How close the player is |
| 3 | The settle lines (coins paid or waiting) | What the opening reward did |
| 4 | The "All N species found" line | The completion note |
| 5 | Title "Fishdex" and Close | Orientation and exit |
| 6 | The scroll controls | Only when there are more species than fit |

---

## States & Variants

The screen has two states, Closed and Open. Everything shown is read once when it opens, and nothing changes while it is open, because a catch can't happen then.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Open (default) | Scene Flow opens it | The settle lines (if any), the header count and every slot, built once |
| None caught | No species discovered | Every slot is locked and the header reads `0 / 3` |
| Some caught | At least one species found | `n / 3` in the header. Found species show their best catch, the rest stay locked |
| Complete | Every species found | The header reads "Complete" instead of the count, and the line "All {total} species found" shows |
| Coins paid | Opening paid pending milestone coins | "+{n} coins from your log" (comma format) |
| Coins waiting | The coin purse was full, so coins stayed pending | "{n} coins waiting: coin purse full". If both apply, the paid line comes first. If neither does, nothing shows |
| Discovered slot | The species has been caught | Glyph, name, `x{count}`, best quality as stars and a word, best length to one decimal |
| Locked slot | Not caught yet | The same glyph in one flat tone, `???`, "Not caught yet". No count, length or quality. Not pressable |
| Bad entry | An unknown quality id, an empty name, or a refused entry | An unknown quality draws its id as the word with no stars. An empty name draws the species id. A refused entry draws that slot as locked and is logged once. The slot height never changes |
| No species | The species list is empty | The header reads `0 / 0` and never "Complete", and the list says "No species to find" |
| Not ready | The log isn't ready | One line "The log is not ready" and Close. No list, and no further Fishdex calls |
| More species than fit | The slots are taller than the list area | The scroll strip shows, and Up and Down on the keyboard scroll the list by one slot. Not needed with the MVP's 3 species |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. Close, F and Esc still work |
| Window resized | Game-area size changes | Layout rebuilt, scroll re-clamped, nothing else kept |
| Narrower than W 300 | Not a supported width | Not designed. Failures are logged and the screen still draws |
| Loading | None | Everything is read once when the screen opens |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned. Nothing here needs hover, a drag, or precision.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Close (C1) | Tap, click, `interact`, Esc or F | Touch released inside, click, `interact`, `back`, `menu(fishdex)` | Pressed look | Closes the screen |
| Slots (C6, C7) | Touch or click | Touch, click | None | Nothing. Slots are not controls and are not registered |
| Scroll Up and Down (C8) | Tap or click | Touch released inside, click | The list moves one page, keeping a slot in view | Moves the view. Drawn but not pressable at the ends. Only present when the list scrolls |
| Action button (HUD) | Press | Touch | HUD pressed look | `interact` on the highlighted control, which is Close, so it closes the screen |

**Keyboard:** the highlight sits on Close for the whole visit, because it is the only control the keyboard needs. `nav` up and down scroll the list by one slot when it scrolls and do nothing when everything fits. The scroll controls are never in the nav order. Only F opens or closes the screen, and I and P do nothing while it is open. A click on the action button does nothing.

---

## Data Requirements

This screen reads the Fishdex and calls only `settle()`. It owns no game state, only the scroll position.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Coins paid and coins pending | Fishdex (`settle()`) | Write, indirectly | Called once on open. It pays pending milestone coins into the Inventory and returns the amounts. Returns `not_ready` before the tables load |
| Discovered count, total, complete, pending coins | Fishdex (`get_summary()`) | Read | Once on open |
| The species ids in order | Fishdex (`species_order()`) | Read | Catchable species, in the species table's order |
| Per species: discovered, count, best length, best quality | Fishdex (`get_entry(id)`) | Read | Once on open. Zero and empty while undiscovered |
| Species names and the species glyph, quality words and stars | Fish & Pool Data | Read | Names arrive translated |
| `action_visible`, touch state | Input | Read | For the HUD's button and the pressed look |

**Null handling:** a missing or refused value draws its neutral form, is logged once and never blocks Close or the F key. See the States table for "The log is not ready", "No species to find" and the bad-entry rules. The UI never edits the Fishdex or the Inventory directly. There are no per-frame reads.

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Open the screen | `menu(fishdex)` to Scene Flow, then `settle()` to the Fishdex | **Persistent:** `settle()` pays any pending milestone coins into the Inventory. Flag for the architecture team |
| Scroll | none | — |
| Close | none from the screen. Scene Flow closes the modal and announces `modal_closed` | **Persistent:** Save & Load autosaves, which keeps any coins paid on opening |

---

## Transitions & Animations

- **Enter and exit:** the screen appears whole when Scene Flow opens it, with the settle lines already drawn, and disappears on the frame it closes. There is no animation.
- **In-screen changes:** none, apart from the scroll in whole pages and the pressed look on Close and the scroll controls (provisional, pending Input amendment SS4).
- **No coin flash:** there is no coin readout on this screen (decision 2026-11-29).
- **Timers and auto-dismiss:** none. The settle lines stay as long as the screen is open.
- **Motion:** none, so there is nothing for Reduce flashing to change.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard: `interact` or Esc or F closes, and `nav` scrolls the list when it scrolls
- [x] The screen has one control for the keyboard, Close, so its nav order is Close alone, and the scroll controls are not in the order
- [x] Focus is visible at all times: Close carries a heavier outline plus a drawn triangle
- [x] The screen captures all input as a modal, so focus cannot leave it
- [x] Esc closes the screen and never quits the game

**Mouse**
- [x] Close and the scroll controls are at least 48 CSS px, with at least 8 CSS px between them
- [x] A click on Close closes the screen. A click on the action button does nothing
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and the list scrolls by its two buttons

**Touch**
- [x] Close and the scroll controls are at least 48 CSS px
- [x] Everything is achievable with one hand in portrait
- [x] No swipe, drag or long-press gestures

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | F, E, Enter or Esc closes. W/S or Up/Down scroll when needed |
| Text contrast | All text on one opaque panel at 4.5:1 or better |
| Minimum text size | One pixel font at 1×, 6 × 8 px glyphs, nothing smaller |
| Colour independence | See the audit below |
| Reduced motion | Nothing moves, so there is nothing to reduce |
| Flash limits | No flashing, pulsing or flicker |
| One-hand play | One tap to close |
| Timed input | No timer anywhere |
| Reading time | The settle lines have no timer and stay as long as the screen is open |
| Screen reader | NOT SOURCEABLE on a Web export. All state is plain text |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Locked slot | Not caught yet | `???` and "Not caught yet", and a flat-tone glyph |
| Best quality | How good the best catch was | Filled against hollow stars, and the quality word |
| Complete | Every species found | The word "Complete" and the line "All N species found" |
| Close highlight | The one control | A heavier outline and a drawn triangle |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Header count ("Complete") | 48 px, right-aligned from x 128, with the title ending at x 92 | **HIGH PRIORITY.** 11 glyphs is 66 px, starting at x 110, and the +40% title ends near x 110. They would touch |
| Close label | The word "Close" in a 40 px control | **HIGH PRIORITY.** 7 glyphs is 42 px |
| Settle line, coins waiting | 28 glyphs per line. "999,999 coins waiting: coin purse full" is 38 and wraps to 2 lines | Medium. +40% is 53 glyphs, 2 lines |
| Completion line ("All 3 species found") | 28 glyphs | Medium. +40% wraps to 2 lines, which still fits the 40 px settle area (up to 5 lines) |
| Species name | 14 glyphs, longer ends in `…`, beside `x{count}` up to 5 glyphs | Medium |
| Quality word | 10 glyphs beside the stars | Low. 14 glyphs still fits |
| "Not caught yet" | 14 glyphs of a 23-glyph column | Low |
| `{n} cm best` | One decimal and a unit | Use the locale's decimal separator and unit text |

All visible strings go through `tr()`. The settle lines are whole patterns with a number slot.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The screen appears whole on the frame it opens, with the settle lines already drawn.
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps, the slot list ends above the action button's rectangle, and no control is registered inside that rectangle.
- [ ] **Open and close.** The F key and the Fishdex button open it only on the island, never during a fight, a transition or an error screen. Close, Esc, F and the action button close it, I and P do nothing, and nothing is remembered the next time.
- [ ] **Header.** It shows `n / 3`, and "Complete" with the line "All 3 species found" when every species has been caught. With no species it shows `0 / 0` and "No species to find", never "Complete".
- [ ] **Discovered slot.** A caught species shows its glyph, name, `x{count}`, its best quality as stars and a word, and its best length to one decimal in cm.
- [ ] **Locked slot.** An uncaught species shows a flat-tone glyph, `???` and "Not caught yet", with no count, length or quality, and nothing happens when it is tapped.
- [ ] **Settle lines.** Opening with pending milestone coins shows "+{n} coins from your log" and, after closing, the HUD readout (or the Bag or Shop header) has risen by that amount, because this screen has no coin total. With a full coin purse it shows "{n} coins waiting: coin purse full". With nothing pending no settle line shows and the list moves up.
- [ ] **Not ready.** If the log isn't ready, the screen shows only "The log is not ready" and Close.
- [ ] **Bad data.** An unknown quality shows its id with no stars, an empty name shows the species id, and no slot changes height.
- [ ] **Keyboard.** Close is highlighted when the screen opens. E, Enter, Esc or F closes it. With more species than fit, W/S or Up/Down scroll the list by one slot.
- [ ] **Accessibility.** In a greyscale capture a locked slot and a discovered slot are distinguishable by words and stars. Text measures 4.5:1 against the panel. Close and the scroll controls are at least 48 CSS px.
- [ ] **Evidence captured.** Screenshots of: no species found, some found, Complete, a settle line, both settle lines, and the not-ready state.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | RESOLVED 2026-11-29 (Shop & Fishdex Screens GDD amended for Close at y 0, the full-screen opaque panel, scroll strip, no coin total, `nav` scrolling with the highlight on Close, and 40 px slots) | game-designer | Done |
| 3 | RESOLVED 2026-11-29 (Fishdex GDD Game Feel line corrected; no best-moved marker). Was: GDD said the screen "shows which best moved" | game-designer | Done |
| 4 | RESOLVED 2026-11-29 (library Scrolling List and Back / Close updated: Fishdex scroll and keyboard variants, Back/Close y 0 exceptions) | ux-designer | Done |
| 5 | RESOLVED 2026-11-29 (library Dim Layer rewritten and the HUD spec's modal row updated: the opaque full-screen panel covers the HUD status block) | ux-designer | Done |
| 6 | The list design suits about 5 species. Revisit a grid with a detail panel when there are more (GDD Open Question 6) | game-designer | Before more species ship |
| 7 | The "coins waiting" line is 38 glyphs with a 6-digit amount and wraps to 2 lines. Shorten the wording if it should stay on one | writer | Before localization |
| 8 | The settle wording "from your log" may be confusing next to the card's "+N coins" on a new species. Have a writer review both | writer | Before localization |
| 9 | Right-click behaviour on the Fishdex is not defined | Input | Before epics |
| 10 | The GDD names no control ids or roles and no `tr()` keys. The count's width for `x9,999` is unspecified (GDD Open Question 8) | Input, ui-programmer | Before epics |
| 11 | The HUD's Fishdex button and its signal name `menu_fishdex` depend on an Input amendment (HUD Open Question 3). The pressed look on Close needs the press-down state (SS4) | Input, ui-programmer | Before epics |
| 12 | Opening calls `settle()`, which pays coins. Opening is persistent and Close triggers an autosave. Flagged for the architecture team. A completion banner outside the screen isn't specified (Fishdex GDD Open Question 6) | technical-director | ADR |
| 13 | Contrast figures and the pixel font's glyphs are unverified | ux-designer | Before the Polish gate |
| 14 | RESOLVED 2026-11-29 (the Fishdex scroll and keyboard variants are recorded in the library). Was: highlight stays on Close and `nav` scrolls the list | ux-designer | Done |
