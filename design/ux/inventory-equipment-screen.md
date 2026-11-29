# UX Spec: Bag (Inventory & Equipment Screen)

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Journey Phase(s)**: unknown (no player journey map). Opened from the island to check or change gear, lure and hat.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to see what they have equipped and to change a piece with confidence: a pole, reel, line, lure or hat.** Before committing, they want to know what the change does: the seven fight stats with their change shown as a signed number, the overall Power, and for a lure or hat what it does and where it works. Changing should take two taps, and a mis-tap should be harmless.

If the screen didn't exist, the gear and lures the player buys would have nowhere to be put on, and the Shop's purchases would feel pointless. If it hid the effect of a change, the player would equip blind and the difficulty rating they rely on would stop making sense.

*Sources: Inventory & Equipment Screen GDD Overview and rules 1, 4 and 7–10.*

---

## Player Context on Arrival

- **When:** any time on the island. Typically after buying something at the Shop, before heading to a hard pool, or just to check progress. The first time is after the first purchase.
- **What they were just doing:** walking the island. The world is frozen while the Bag is open and there is no timer.
- **Emotional state to design for:** calm and curious, often pleased after a purchase. The player chose to open it and wants to compare and decide.
- **What they already know:** what they just bought and the difficulty rating of the pool they are heading for.
- **Hand position:** a phone in portrait, a thumb on the Bag button or a finger on the keyboard (I).

---

## Navigation Position

This screen lives at: **Island (Overworld) → Bag (modal over the island).** It is context-dependent, reachable only on the island, and has two entry paths that do the same thing: the I key and the HUD's Bag button (slot 1, left of the pause button). It cannot be opened during a fight, a transition, boot or an error screen. It never stacks on another modal.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Island, keyboard | The I key publishes `menu(inventory)` | The equipped gear, lure and hat, the owned items, the coin total and the angler level, read once when the screen opens |
| Island, touch or mouse | The HUD's Bag button publishes the same `menu(inventory)` | The same |

| Exit Destination | Trigger | Notes |
|---|---|---|
| The island | Close, Esc or the I key closes the screen. Scene Flow then announces `modal_closed`, which lets Save & Load autosave | Any change is already applied when the player pressed Equip, so nothing is lost on exit. A previewed but unequipped item is simply dropped. Nothing is remembered for the next visit: slot, scroll position and preview all reset |

Scene Flow accepts the open request only in the Island mode, in the Overworld context, with the modal slot empty. In any other state the request is ignored and the screen is never built.

*Sources: Inventory & Equipment Screen GDD rules 2, 4 and 12; Scene Flow rule 8; `design/ux/hud.md` E5.*

---

## Layout Specification

### ASCII Wireframe

A gear slot with the second row highlighted, at W 300 (3 rows visible). Item names in the wireframe are examples, not the real roster.

```
+------------------------------------+ y 0
|[Close]  Bag              (o) 1,234 | header, 29 px, no top inset
| [Pole][Reel][Line][Lure][ Hat ]    | five slot tiles, 29 x 29
|  =====                             | selected tile: frame + underline
| Pole: Bamboo Pole                  | slot caption
| +--------------------------------+ |
| |  [ ] Bamboo Pole      Worn     | | list: 3 rows visible
| |      Tier 1                    | |
| +--------------------------------+ |
| |> [ ] Carbon Pole               | | highlighted row (preview)
| |      Tier 2                    | |
| +--------------------------------+ |
| |  [ ] ...                       | |
| Power 1.06 (+0.06)        Lv 5     | footer: Power line
| Rise 1.2 (+0.1)                    | effect panel, 7 lines for gear
| Fall 0.9                           |
| Reel speed 2.5 (+0.3)              |
| ...                                |
| [Equip][ ^ ][ v ]        ( ACT )   | action strip, action button corner
| Equipped Bamboo Pole               | result line, up to 2 lines
+------------------------------------+ y 320
```

### Layout Zones

Internal pixels, worst case W 300 (`hit_side` 29, gap 5, margin 4). Everything is on one opaque panel that fills the game area, so the dimmed island and the HUD readouts are fully covered.

| Zone | Contents | Size at W 300 | Notes |
|---|---|---|---|
| Z1 Header | Close (x 4–44, the word "Close"), the title "Bag", the coin total right-aligned with a coin icon | 29 high, from y 0 | No top inset (decision 2026-11-29). Close sits at x 4, y 0 |
| Z2 Slot row | Five tiles: Pole, Reel, Line, Lure, Hat | 29 × 29 each, 5 px apart | Five tiles, four gaps and two margins take 173 of 180 px. The selected tile has a frame and an underline |
| Z3 Slot caption | One line, up to 28 glyphs | 8 high | "Pole: Bamboo Pole", "Default lure: Worm x2", "Default lure: none", "Hat: No hat" |
| Z4 List | No lure or No hat row first where it applies, then owned items | 116 high, rows 29 tall at pitch 34 | 3 rows visible (5 at W 390, 7 at W 1200). Scrolls when the content is taller |
| Z5 Footer | The Power line, then the effect panel | 8 plus up to 7 lines of 8 | Text only, registers nothing. The panel is always 7 lines high so the list never jumps |
| Z6 Action strip | Equip (46 wide), scroll Up and Down (29 each), the result line | y 266–316 | Beside the action button, 3 controls. The result line is up to 2 lines of 19 glyphs |
| Z7 Action-button corner | The HUD's Confirm button | Hit square about x 127–180, y 267–320. The drawn circle starts at y 272 | The footer ends above the circle. Controls stay out of the hit rectangle |

The bands are separated by gaps of 3 to 5 px. The footer may overlap the invisible edge of the action button's hit area by up to 3 px, as the GDD allows, but never the drawn circle.

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Close control | Button | The word "Close" | Yes | Back / Close (Close variant, at y 0 here) |
| C2 Title | Text | "Bag" | No | None |
| C3 Coin total | Number with an icon | The coin total, comma format | No | Status Readout (the Bag cannot change coins itself, so it never flashes here) |
| C4 Slot tile (×5) | Selector | Slot word (up to 4 glyphs), a 16 × 16 icon of the worn item, or "None" for an empty Lure or Hat slot | Yes | Tab / Slot Selector |
| C5 Slot caption | Text | The worn item or the default lure | No | None |
| C6 Candidate row | List row | An icon, the name and a state word (Worn or Default) on line 1, "Tier N" or "x{count}" on line 2 | Yes (tap highlights) | Tap Then Confirm, Scrolling List, State Word Instead of Colour |
| C7 Highlight | Marker | A heavier outline and a drawn triangle beside the entry | No | Highlight and Nav |
| C8 Power line | Text | "Power 1.06 (+0.06)" and "Lv 5" | No | None |
| C9 Effect panel | Text | Gear: seven stats with signed changes. Lure: name, blurb, effects, "x{count} left". Hat: name, blurb, effect words, where it works | No | **A shared effect-panel pattern is needed** (the picker's detail panel is a sibling) |
| C10 Equip control | Button | "Equip", or "Worn" or "Default" when the previewed item is already in use | Yes when it would change something | Primary Action Strip, State Word Instead of Colour |
| C11 Scroll controls | Buttons | An up arrow and a down arrow, each with a word | Yes, only when the list scrolls | Scrolling List |
| C12 Result line | Text | "Equipped {name}", a refusal, and so on | No | Notice / Result Line |
| C13 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |

**Flagged for the GDD and the library:** Close at y 0 with a word label, and Up from the first row landing on the selected tile (the GDD says the Hat tile), both decisions of 2026-11-29. The effect panel is a new shared pattern (picker Open Question 14). The Bag covers the HUD status block, which answers HUD Open Question 17 for this screen.

*Sources: Inventory & Equipment Screen GDD rules 4–11 and F3; `design/ux/interaction-patterns.md`; `design/ux/hud.md` Open Question 17.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | The highlighted candidate row and what it would change | The choice itself |
| 2 | The effect panel and the Power line, with signed changes | The "what does this do?" answer |
| 3 | The five slot tiles and the selected one | Which slot the player is changing |
| 4 | The Equip control and the result line | The commit, and its confirmation |
| 5 | The slot caption | What is worn now |
| 6 | The coin total | Context for shopping, not for equipping |
| 7 | Title "Bag" and Close | Orientation and exit |
| 8 | The scroll controls | Only needed when the list is long |

---

## States & Variants

The screen has two kinds of state: Closed and Open, and inside Open a browsing or previewing state. The result line is a sub-state that persists across slot changes.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Browsing (default) | The screen opens | The Pole slot is selected, the highlight is on the worn row, the preview equals what is worn, and Equip is inert (it reads Worn or Default) |
| Previewing | The highlight moves to a different row | The footer shows the previewed set's stats with signed changes. Equip is pressable |
| Slot selected | A tile is chosen | That tile shows a frame and an underline. The highlight moves to that slot's worn row and the preview returns to worn |
| Empty Lure slot | The Lure slot is empty (always at the start) | The tile shows "None", the caption reads "Default lure: none", and the first row is No lure reading Default |
| Empty Hat slot | No hat worn | The tile shows "None", the caption reads "Hat: No hat", and the first row is No hat reading Worn |
| No lures owned | The player owns no lures | The list is the No lure row plus the line "You have no lures. The Shop sells them." (up to 2 lines, never clipped). Equip is inert |
| Equip inert | The previewed item is already in use | The control's label is the word Worn or Default and it is not registered, so it can't be pressed |
| Result line: equipped | A successful equip | "Equipped {name}", "Default lure: {name}", "No default lure" or "Hat taken off". The highlight stays where it is |
| Result line: refused | The Inventory refuses | "You don't have that", "Something went wrong" or "Your bag isn't ready right now". The preview returns to the worn item. It never retries |
| Not ready | The Inventory isn't ready | Only the header and Close, and the line "Your bag isn't ready right now". No tiles, list or Equip |
| Long list | The content is taller than the list | The scroll controls exist. At W 300 the four-row gear and lure lists and the five-row hat list scroll (3 rows visible). At W 390 and wider they fit. At the ends a scroll control is drawn but not pressable |
| Stats unavailable | The stat calculation fails | "Stats unavailable" replaces the Power line and the seven stat lines, or a single line if one stat is bad |
| Level missing | No level source | "Lv 1" |
| Bad slot data | An unknown item | "{Slot}: Unknown" and a "None" tile |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. Equip, E and Enter still work |
| Window resized | Game-area size changes | Layout rebuilt, slot, preview, highlight and result kept, scroll re-clamped |
| Narrower than W 300 | Not a supported width | Not designed. Layout failures are logged and the screen still draws |
| Loading | None | Everything is read once when the screen opens |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Slot tile (C4) | Tap, click or `interact` on the highlighted tile | Touch released inside, click | The tile frame and underline move, the list, caption and panel change on that frame | The slot changes. The highlight lands on that slot's worn row and the preview is the worn item |
| Candidate row (C6) | Tap or click | Touch released inside, click | The highlight and the footer preview update | Highlight and preview only. Nothing is equipped |
| Candidate row (keyboard) | `interact` (E or Enter) on the highlighted row | `interact` | The result line updates | Equips that row. A worn row makes no call. If the row was scrolled out of view, it is scrolled into view and nothing is equipped, and the next press equips |
| Equip (C10) | Tap, click or `interact` on it | Touch released inside, click, `interact` | Pressed look | Equips the previewed item. Not registered when inert |
| Scroll Up and Down (C11) | Tap or click | Touch released inside, click | The view moves by one page, keeping one row in view | Moves the view, not the highlight |
| Close (C1) | Tap, click, Esc or I | Touch released inside, click, `back`, `menu(inventory)` | Pressed look | Closes the screen |
| Action button (HUD) | Press | Touch | HUD pressed look | `interact` on the highlighted control. On a row it equips it, so tapping a row and then pressing the button equips it (accepted, Open Questions) |

**Keyboard order:** `nav` up and down move one step, with no wrap and no horizontal movement. The order is Close, then the five tiles (Pole to Hat), then the rows, then Equip. The scroll controls are never in the order. Up from the first row lands on the **selected** tile, not the Hat tile (decision 2026-11-29). From there Up and Down step one tile at a time along the column (Close, Pole, Reel, Line, Lure, Hat), at most 4 presses to reach any slot, and Down from the Hat tile enters the first row. So Up followed by Down does not return to the same row. The quick way back to the list is to choose a tile with `interact`, which moves the highlight straight to that slot's worn row. A click on the action button does nothing. Only I opens or closes the screen, and F and P do nothing while it is open.

---

## Data Requirements

This screen reads the Inventory and calls only the three equip operations. It owns no game state, only the selected slot, the highlight, the preview, the scroll position and the result line.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Coin total | Inventory & Currency (`coins()`) | Read | On open and on a coin announcement |
| Equipped ids, owned gear, lure counts and default lure, owned hats and the worn hat | Inventory & Currency | Read | On open, and again on an Inventory announcement naming gear, lures, hats or coins (coalesced into one redraw). Never per frame. Cooler changes are ignored |
| Gear pieces, stats and Power | Gear & Stat Engine (`pieces_of`, `get_piece`, `compute`) | Read | `compute(pole, reel, line, level)` for the current and previewed sets |
| Lure name, blurb and effects | Lures | Read | In file order |
| Hat name, blurb, effects and where it works | Hats, with pool-type names from Fish & Pool Data | Read | Built as the Shop builds them |
| Angler level | Angler XP & Level (`get_level()`) | Read | 1 when missing |
| Equip a piece, a lure or a hat | Inventory & Currency (`equip_gear`, `equip_lure`, `equip_hat`) | Write | The only writes. The Inventory returns a stable code the screen turns into a plain message |

**Null handling:** a missing value draws its neutral form, is logged once and never blocks Close or the I key. See the States table for "Stats unavailable", "Lv 1" and "{Slot}: Unknown". The UI never edits the Inventory directly.

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Open the screen | `menu(inventory)` to Scene Flow | **Persistent consequence:** none |
| Choose a slot, highlight a row, scroll | none | — |
| Equip a piece | `equip_gear(id)` | **Persistent:** the Inventory's equipped item changes. The Inventory returns a code (`not_owned`, `unknown_id`, `not_ready` or another) |
| Equip a lure | `equip_lure(id)` or none for No lure | **Persistent:** the default lure changes |
| Equip a hat | `equip_hat(id)` or none for No hat | **Persistent:** the worn hat changes |
| Close | none from the screen. Scene Flow closes the modal and announces `modal_closed` | **Persistent:** Save & Load autosaves on `modal_closed`. Flag for the architecture team |

---

## Transitions & Animations

- **Enter:** the screen appears whole on the frame Scene Flow opens it. There is no animation.
- **Exit:** it disappears on the frame it closes.
- **In-screen changes:** the tile marker, highlight, panel and caption change on the frame of the press. The scroll moves in whole pages. There is no flash or tween on equip. The tile icon, caption, Power line and the result line change together, and that is the feedback (GDD Open Question 8, decided: no extra flash).
- **Timers and auto-dismiss:** none. The result line has no timer.
- **Motion:** none, so there is nothing for Reduce flashing to change.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard: I opens and closes, `nav` moves, `interact` selects a tile or equips a row, Esc closes
- [x] Tab order is replaced by the screen's own nav order: Close, five tiles, rows, Equip. No wrap, and the scroll controls are not in the order
- [x] Focus is visible at all times: the highlight is a heavier outline plus a drawn triangle
- [x] The screen captures all input as a modal, so focus cannot leave it
- [x] Esc closes the screen and never quits the game
- [ ] Changing slot takes at most 4 presses along the tile column (decision 2026-11-29). A faster way needs an Input change (Open Questions)

**Mouse**
- [x] Every control is at least 48 CSS px, with at least 8 CSS px between them
- [x] A click highlights a row or selects a tile, and Equip, Close and the scroll controls are clickable. A click on the action button does nothing
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and the list scrolls by its two buttons

**Touch**
- [x] Every target is at least 48 CSS px
- [x] Everything is achievable with one hand in portrait
- [x] No swipe, drag or long-press gestures. The list scrolls by two buttons

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | I opens, W/S or Up/Down move through Close, tiles, rows and Equip, E or Enter selects a tile or equips, Esc closes |
| Text contrast | All text on one opaque panel at 4.5:1 or better |
| Minimum text size | One pixel font at 1×, 6 × 8 px glyphs, nothing smaller |
| Colour independence | See the audit below |
| Reduced motion | Nothing moves, so there is nothing to reduce |
| Flash limits | No flashing, pulsing or flicker |
| One-hand play | Two taps to equip (a row, then Equip) |
| Timed input | No timer anywhere |
| Reading time | The result line has no timer and persists until replaced or the screen closes |
| Screen reader | NOT SOURCEABLE on a Web export. The effect panel is plain text throughout |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Selected tile | Which slot is shown | A frame and an underline |
| Highlighted row | The previewed item | A heavier outline and a drawn triangle |
| Worn item | What is in use | The word Worn or Default on its row |
| Stat changes | Better or worse | A signed number ("+0.1", "-0.2"), never colour or an arrow |
| Inert Equip | Nothing to change | The label is the word Worn or Default, not just a dimmed button |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Slot tile word | 4 glyphs in a 29 px tile | **HIGH PRIORITY.** 6 glyphs is 36 px |
| Close label | The word "Close" in a 40 px control | **HIGH PRIORITY.** 7 glyphs is 42 px |
| Effect lines | 26 glyphs for the longest English ("Pull-back cut 0.51 (+0.07)") against 28 per line | **HIGH PRIORITY.** 36 glyphs wraps or is cut, and the panel is a fixed 7 lines |
| Equip control | 46 px. English "Default" is 42 px | **HIGH PRIORITY.** 10 glyphs is 60 px |
| Result line | 2 lines of 19 glyphs | Medium. The longest refusal text is 30 glyphs ("Your bag isn't ready right now"), which still fits two lines of 19 |
| Row line 1 (name and state word) | 24 glyphs | Medium |
| Caption | 28 glyphs | Medium. A long name ends in `…` |
| Hat blurb | 24 glyphs, one line | Medium |
| Lure blurb | 28 glyphs per line, 2 lines | Low |
| Numbers | Coin total with a thousands separator, stats to two decimals | Use the locale's separators |

All visible strings go through `tr()`.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The screen appears whole on the frame it opens, and the highlight, footer and caption update on the frame of a tap.
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps, the five tiles fit one row, the footer ends above the action button's drawn circle, and no control is registered inside the action button's rectangle. At W 300 three list rows are visible.
- [ ] **Open and close.** The I key and the Bag button open it only on the island. It does nothing during a fight, a transition or an error screen. Close, Esc and I close it, and nothing is remembered the next time.
- [ ] **Slots.** Choosing each of the five tiles shows that slot's list, caption and panel, and the selected tile has a frame and an underline.
- [ ] **Preview.** Highlighting a row changes only the footer. A gear slot shows seven stats, each with a signed change only when the rounded value differs, and the Power line shows two decimals.
- [ ] **Equip.** Equip puts on the previewed item and the result line says what changed. When the preview is already in use, the control reads Worn or Default and cannot be pressed. `interact` on a worn row does nothing.
- [ ] **Lure and hat panels.** A lure shows its name, blurb, non-zero effects and "x{count} left". A hat shows its blurb, its effect words and where it works.
- [ ] **Empty slots.** An empty Lure or Hat slot shows "None" on its tile and a caption, and the list starts with No lure or No hat. With no lures owned, the line "You have no lures. The Shop sells them." shows and Equip is inert.
- [ ] **Scrolling.** At W 300 a four-row list shows the scroll controls. A tap moves a page and keeps one row in view. `interact` on a row scrolled out of view scrolls it in and equips nothing.
- [ ] **Keyboard.** Up and Down move through Close, the tiles, the rows and Equip with no wrap. Up from the first row lands on the selected tile. `interact` on a tile selects it and Esc closes.
- [ ] **Refusal.** If the Inventory refuses an equip, the result line shows a plain message and the preview returns to the worn item.
- [ ] **Accessibility.** In a greyscale capture the selected tile, the highlighted row and the worn row are distinguishable by frame, marker and word. Text measures 4.5:1 against the panel. Every control is at least 48 CSS px with at least 8 CSS px between.
- [ ] **Evidence captured.** Screenshots of: each of the five slots, a previewed change, an empty Lure slot, a scrolling list, and a refusal.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | Amend the Bag GDD: Close is the word "Close" at x 4, y 0 (decision 2026-11-29), Up from the first row lands on the selected tile (the GDD says the Hat tile), and the highlight carries a drawn triangle as the library requires (the GDD says outline or marker) | game-designer | Before epics |
| 3 | The effect panel is shared with the picker's detail panel and the Shop. Define a shared pattern (picker Open Question 14) | ux-designer | Next library edit |
| 4 | After tapping a row, a press on the action button equips it by accident (GDD Open Question 9). Accepted by Tap Then Confirm. Check in a phone playtest | game-designer | Phone playtest |
| 5 | Do raw stat numbers mean anything to players (GDD Open Questions 1 and 5)? | game-designer | Phone playtest |
| 6 | The hat effect words are proposals, and the spawn hats' words don't say they act on pools created later or at which hours (GDD Open Question 4). Shared with the Shop | writer | Before localization |
| 7 | More hats or lures than the 7-line hat panel allows (GDD Open Question 11) | game-designer | Before more hats ship |
| 8 | Pixel layout and font metrics are NOT SOURCEABLE. The footer has 0 px spare against the action button at W 480 (GDD F3) | ui-programmer | Build |
| 9 | Right-click behaviour on the Bag is not defined | Input | Before epics |
| 10 | The GDD names no control ids or roles and no `tr()` keys, and shows a pressed look only through the HUD's rule. Define them with Input amendment L1 and the press-down state (SS4) | Input, ui-programmer | Before epics |
| 11 | HUD Open Question 17 is answered for the Bag: its opaque full-screen panel covers the HUD status block. The Shop and Fishdex screens still need the same answer | ux-designer | Their UX specs |
| 12 | The HUD's Bag button depends on Inventory amendment IE2 (HUD Open Question 3) | game-designer | Before epics |
| 13 | Contrast figures and the pixel font's glyphs are unverified (GDD Open Questions 2 and 6) | ux-designer | Before the Polish gate |
| 14 | Equip writes the Inventory and Close triggers an autosave. Both are persistent and flagged for the architecture team | technical-director | ADR |
| 15 | Changing slot by keyboard takes at most 4 presses (decision 2026-11-29). A faster way, such as Left and Right on the tile row, needs an Input change because Input gives no horizontal nav in modals today. Revisit if the playtest finds it slow | game-designer, Input | Phone and keyboard playtest |
| 16 | The library records two Bag exceptions: Close at y 0 and Up from the first row landing on the selected tile (library updated 2026-11-29) | ux-designer | Done |
