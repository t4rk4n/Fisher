# UX Spec: Shop

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Journey Phase(s)**: unknown (no player journey map). Opened at the shop door on the island to sell fish and buy gear, lures and hats.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to turn fish into coins and coins into better gear, lures and hats, quickly and without mistakes.** On the Sell tab they want to sell a stack or everything and see what they got. On the Buy tab they want to see what each item costs, whether they can afford it, and what it does, then buy it in a couple of taps. A large purchase should ask first, and a piece that is put on automatically should be easy to take back.

If the screen didn't exist, fish would be worthless and the whole progression loop (fish, coins, better gear, harder fish) would have nowhere to close. If it were fiddly, selling a cooler of fish or buying ten lures would feel like a chore, and a mis-tap on a big purchase would cost real progress.

*Sources: Shop & Fishdex Screens GDD Overview and rules 3–10; Game Feel.*

---

## Player Context on Arrival

- **When:** whenever the player walks to the shop door on the island, usually after a fishing trip with fish in the cooler, or when saving for an upgrade. The first visit is early, with a few starter fish and a handful of coins.
- **What they were just doing:** walking to the door, reading the shop prompt card ("Tackle Shop") and pressing the action button. The world is frozen while the Shop is open and there is no timer.
- **Emotional state to design for:** calm and a little excited: the payoff of fishing. The player chose to come and wants to see numbers go up and make a clear decision.
- **What they already know:** roughly how many fish they carry, how many coins they have, and which upgrade they are saving for.
- **Hand position:** a phone in portrait, a thumb on the action button or the list.

---

## Navigation Position

This screen lives at: **Island (Overworld) → shop door prompt → Shop (modal over the island).** It is context-dependent, reachable only by walking to the shop door, and has one entry path. It never stacks on another modal, and it opens only in the Island mode. A pool in reach always wins over the shop door, so the player can't open the Shop while a pool prompt is showing.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Island, the shop door | The action button or `interact` while the shop door prompt is showing (within about one tile of the door and no pool targeted). The Shop calls `open_modal(shop)` | The coin total, the cooler (fish stacks), and what the player owns and wears, read when the screen opens |

| Exit Destination | Trigger | Notes |
|---|---|---|
| The island | Close, Esc | Closing during a confirm closes the whole screen and buys nothing. Any sale or purchase is already done when its button was pressed, so nothing is lost on exit. The Shop has no menu key of its own, so F does nothing while it is open. Nothing is remembered for the next visit: tab, scroll and quantity all reset |

The open request is refused in the Fishing mode (`wrong_mode`) and dropped during a transition. The door prompt stays, so the press is simply ignored.

*Sources: Shop & Fishdex Screens GDD rules 2 and 4; Shop GDD (door prompt, `door_press`); `design/ux/hud.md` E9.*

---

## Layout Specification

### ASCII Wireframe

The Buy tab at W 300: a gear row, then an expanded lure row.

```
+------------------------------------+ y 0
|[Close] Tackle Shop        (o) 1,234| header, 29 px, no top inset
| [Sell][Buy*]      [ ^ ][ v ]       | tab row (scroll controls on the right)
| Gear                               | list heading
| +--------------------------------+ |
| |[ ] Carbon Pole     Need 60 more| | collapsed Buy row
| |    120 coins                   | |
| +--------------------------------+ |
| Lures                              |
| +--------------------------------+ |
| |> [ ] Spinner                   | | expanded row (highlighted)
| | Cuts the line. Best for big    | |
| | fish.  Line cut 30%  Bar +10%  | |
| | Buy 3 for 15 coins     Have 1  | | quantity, cost and count line
| | [ - ][ + ][Max][ Buy ]         | | stepper row
| +--------------------------------+ |
| Bought 3 Spinner.                  | footer: result line
| [ Put back ]                       | Put back (only after an equip)
| [ Sell everything ]     ( ACT )    | Sell tab only; action button corner
+------------------------------------+ y 320
```

### Layout Zones

Internal pixels, worst case W 300 (`hit_side` 29, gap 5, row pitch 34). One opaque panel fills the game area, so the dimmed island and the HUD status block are fully covered (the Bag's decision, applied here).

| Zone | Contents | Size and position at W 300 | Notes |
|---|---|---|---|
| Z1 Header | Close (x 4–44), the title "Tackle Shop" (x 50–116), the coin total right-aligned with a coin icon (x 126–176) | 29 high, from y 0 | No top inset. Same as the Bag |
| Z2 Tab row | Sell (x 4–53), Buy (x 58–107), then scroll Up (x 112–141) and Down (x 147–176) | y 34–63, controls 29 high | The selected tab has a frame and an underline. The scroll controls exist only when the list is taller than its space. This differs from the GDD's "beside the list" (Open Questions) |
| Z3 List | Sell rows, or Buy rows under the headings Gear, Lures and Hats | x 4–176, y 68–166 (98 high) | Rows are 29 registered at pitch 34. A heading takes 12. An expanded row is about 89 high, or about 105 with the "better piece owned" warning |
| Z4 Footer | Result line, Put back, a stop line, Sell everything | x 4–176, y 171–265 (94) | Fixed at the worst case (decision 2026-11-29), so the list never resizes. See below |
| Z5 Action-button corner | The HUD's Confirm button | Hit square about x 127–180, y 267–320 | The footer ends 2 px above it. Nothing is registered inside it |

**Footer rows at W 300:** the result line is up to 2 lines of 28 glyphs (y 171–187). Put back is a full-width control (y 191–220), shown only when the last purchase put a piece on. The stop line (y 224–232, one line of 28 glyphs) reads "Purse full at {quality} {species}" and appears only when Sell everything stopped part-way. Sell everything is a full-width control on the Sell tab only (y 236–265). Hidden rows leave their space empty, so nothing moves.

**Other widths:** at W 390 (`hit_side` 23, gap 4, pitch 27) the list is about 134 high and shows four or five collapsed rows. At W 1200 it is taller still.

**Row content:**
- **Sell row** (text column x 26–116, Sell control x 120–176): a 16 × 16 species glyph, then three 8 px lines: the species name and `x{count}`, the quality stars and word, and the unit price. The control reads `Sell N`. A row that can't be sold shows the word "Coin purse full" and no control.
- **Buy row, collapsed:** an icon, the name and the state word on line 1, the price on line 2.
- **Buy row, expanded:** gear shows the tier, three slot stats and the cost. A lure shows the blurb, the non-zero effects on one line, a quantity, cost and count line, and the stepper row (`-`, `+`, `Max`, `Buy`, 29 px each with 5 px gaps, 131 px in all). A hat shows the blurb, its effect words and a "where it works" line, then Buy.

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Close control | Button | The word "Close" | Yes | Back / Close (Close variant, y 0 as in the Bag) |
| C2 Title | Text | "Tackle Shop" | No | None |
| C3 Coin total | Number with an icon | Comma format, up to 7 glyphs | No | Status Readout (flashes 0.4 s on a change, and a flash in progress isn't restarted) |
| C4 Sell and Buy tabs | Selector | The words Sell and Buy | Yes | Tab / Slot Selector |
| C5 Scroll controls | Buttons | An up and a down arrow with words | Yes, only when the list scrolls | Scrolling List |
| C6 List heading | Text | Gear, Lures, Hats (Buy tab) | No | None |
| C7 Sell row | List row | Glyph, name, count, quality, unit price, `Sell N` | Yes (only the control) | Scrolling List, State Word Instead of Colour |
| C8 Buy row | List row | Collapsed, expanded and state word | Yes (tap highlights and expands) | Tap Then Confirm, State Word Instead of Colour |
| C9 Quantity stepper | Controls | `-`, `+`, `Max`, `Buy` and a quantity line | Yes | Quantity Stepper |
| C10 Confirm sub-state | Prompt | "Buy {name} for {cost} coins? {left} left." with Buy and Cancel | Yes | Confirm Sub-State |
| C11 Result line | Text | Sold, bought and refusal texts | No | Notice / Result Line |
| C12 Put back | Button | "Put back" | Yes, when there is something to undo | Notice / Result Line (its undo control) |
| C13 Sell everything | Button | "Sell everything" with the total | Yes, when something can be sold | Primary Action Strip (stacked variant) |
| C14 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |

**Flagged for the GDD and the library:** Close at y 0 and the full-screen panel (as in the Bag), the scroll controls in the tab row, the no-restart coin flash and the fixed footer are all this spec's decisions. The effect words and blurbs are shared with the Bag's effect panel (a shared pattern is still needed).

*Sources: Shop & Fishdex Screens GDD rules 4–12 and F1–F5; `design/ux/interaction-patterns.md`; `design/ux/inventory-equipment-screen.md`.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | The list rows: what is for sale or sellable, its price and its state word (Worn, Owned, Full, Need N more, Have N) | The decision itself |
| 2 | The expanded Buy row: effects, cost, stepper and Buy | The "what does it do and what will it cost?" answer |
| 3 | The coin total | What the player can afford, always in view |
| 4 | The Sell and Buy tabs | Which half of the shop |
| 5 | The result line | What just happened |
| 6 | Put back and Sell everything | The two footer shortcuts |
| 7 | Title "Tackle Shop" and Close | Orientation and exit |
| 8 | The scroll controls | Only when the list is long |

---

## States & Variants

The screen has three working states, Selling, Buying and Confirming, plus a result line sub-state that persists across tab changes and resets on close.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Selling (default if the cooler has a stack) | The screen opens with fish in the cooler | The Sell tab, the highlight on the first row |
| Buying (default otherwise) | The screen opens with an empty cooler, or the Buy tab is chosen | The Buy tab, the highlight on the first row, which is expanded with quantity 1 |
| Tab switched | Sell or Buy chosen | Scroll resets to the top, the highlight goes to the first row of the new tab (or to the tab itself if the Sell list is empty), and the result line stays |
| Row expanded | A Buy row is tapped or highlighted | Its details, cost and Buy (and for lures the stepper) show. One row is expanded at a time |
| Confirming | A purchase of 25% of the coins or more, spending all the coins, or putting on a piece that a better owned piece supersedes | "Buy {name} for {cost} coins? {left} left." (a lure: "Buy {qty} {name} for ...") with Buy and Cancel. The highlight starts on Cancel. Only Close, Buy and Cancel respond. Back or Close closes the whole screen and buys nothing |
| Empty cooler | No fish | The Sell list reads "Your cooler is empty". Sell everything is drawn but not pressable, and says why in words |
| Coin purse full | The coin total is at its maximum | Sell rows show "Coin purse full" and no control. Sell everything is not pressable. If a sale stops part-way, the stop line "Purse full at {quality} {species}" shows (a long name is cut, never the reason) |
| Stack limit | A lure stack is full | The row's state word is "Full" and the stepper is hidden |
| Cannot afford | Not enough coins | The state word is "Need N more" and Buy is not pressable, with the reason in words |
| Owned or worn | The item is already owned or worn | The state word is "Owned" or "Worn". A lure with stock shows "Have N" |
| Better piece owned | Buying a gear piece the player already outclasses | The warning "You already own a better piece: this one won't be worn" in the expanded row, and the purchase asks to confirm |
| Result line | A sale, purchase, undo or refusal | "Sold {qty} {quality} {species} for {total} coins", "Sold everything for {total} coins", "Bought {name}." with "Worn now." when it was put on, "Put back {name}" or "Hat taken off", or a refusal (below) |
| Refusals | The Shop declines | "Not enough coins", "You can't carry more", "Already owned", "Those fish are gone", "Coin purse full", "Your cooler is empty", "The shop is closed right now", "Can't put back now", "Something went wrong". The list refreshes |
| Put back | The last purchase put a piece on | A full-width Put back control shows under the result line until the next sale or purchase |
| Not ready | The Shop's listing isn't ready | The line "The shop is closed right now" and Close. No tabs or list |
| Long list | Content taller than the list | The scroll controls show. A tab switch resets the scroll |
| Stale tap | Fast taps after a sale reflow the list | The tap hits whatever is now under it. A sale of fish that are gone shows "Those fish are gone" |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. Buttons, E and Enter still work |
| Window resized | Game-area size changes | Layout rebuilt, tab, highlight, quantity and result kept, scroll re-clamped |
| Narrower than W 300 | Not a supported width | Not designed. Failures are logged and the screen still draws |
| Loading | None | Read once when the screen opens |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned. Nothing here needs hover, a drag, or precision.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Sell and Buy tabs (C4) | Tap, click or `interact` on the highlighted tab | Touch released inside, click, `interact` | The tab frame and underline move | The tab changes, scroll resets, the result line stays |
| Sell control (C7) | Tap, click or `interact` | Touch released inside, click | Pressed look | Sells that stack (or `Sell N`) at once, with no confirm. The result line and the coin total update |
| Buy row (C8) | Tap or click | Touch released inside, click | The row highlights and expands | Highlight and expand only. Nothing is bought |
| Stepper `-`, `+`, `Max` (C9) | Tap, click or `interact` | Touch released inside, click | The quantity changes | `-` at 1 and `+` at the maximum are inert but highlightable. Hold-repeat is provisional (below) |
| Buy (C9) | Tap, click or `interact` | Touch released inside, click | Pressed look | Buys at once, or opens the confirm sub-state when the Shop asks. Not pressable while blocked, with the reason in words |
| Confirm Buy and Cancel (C10) | Tap, click or `interact` | Touch released inside, click | Pressed look | Buy completes the purchase. Cancel closes the prompt. Touches elsewhere do nothing and don't cancel |
| Put back (C12) | Tap, click or `interact` | Touch released inside, click | Pressed look | Undoes the last auto-equip. The highlight goes to the first row |
| Sell everything (C13) | Tap, click or `interact` | Touch released inside, click | Pressed look | Sells every stack. Not pressable at a total of 0 |
| Scroll Up and Down (C5) | Tap or click | Touch released inside, click | The view moves one page keeping a row in view | Moves the view, not the highlight. Not registered during a confirm |
| Close (C1) | Tap, click or Esc | Touch released inside, click, `back` | Pressed look | Closes the screen, even during a confirm, buying nothing |
| Action button (HUD) | Press | Touch | HUD pressed look | `interact` on the highlighted control |

**Keyboard order:** `nav` up and down move one step with no wrap and no horizontal movement. The order is Close, the two tabs, the rows (an expanded row's controls come right after it), Put back, then Sell everything. The scroll controls are never in the order. During a confirm the order is Close, Buy, Cancel, starting on Cancel. The highlight starts on the first row, or on the tab itself when the Sell list is empty. After a purchase it moves to that row's Buy control and the list scrolls to it. A control scrolled out of view scrolls into view when `interact` is pressed and acts on nothing (decision applied from the Bag, 2026-11-29). A click on the action button does nothing. The Shop has no menu key, so F does nothing while it is open.

---

## Data Requirements

This screen reads the Shop's listing and calls only the Shop's operations. It owns no game state, only the tab, the highlight, the expanded row, the quantity, the scroll position and the result line.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| The Buy listing: id, name, price, owned, affordable, blocked, stock and `max_qty`, equipped and superseded flags | Shop (`listing()`, `max_qty`, `needs_confirm`) | Read | On open, and again after an Inventory announcement naming coins, the cooler, gear, lures or hats (coalesced to one read and one redraw). Never per frame |
| Cooler stacks, `max_sellable`, `unit_price` | Inventory & Currency and Shop | Read | The same triggers |
| Coin total | Inventory & Currency (`coins()`) | Read | The same triggers |
| Gear pieces, slot stats | Gear & Stat Engine | Read | For expanded gear rows |
| Lure names, blurbs and effects, hat names, blurbs and effect words | Lures, Hats, Fish & Pool Data for pool names | Read | Shared with the Bag's effect panel |
| Species names, quality words and stars, sell multipliers | Fish & Pool Data | Read | For Sell rows |
| Sell, buy and undo | Shop operations (`sell`, `sell_stack`, `sell_everything`, `buy_gear`, `buy_lure`, `buy_hat`, `undo_equip`) | Write | The only writes. They return a result with a stable code the screen turns into plain words |

**Null handling:** a missing value draws its neutral form, is logged once and never blocks Close. If the listing isn't ready, the screen shows "The shop is closed right now" and Close. The UI never edits the Inventory directly.

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Open the Shop | `open_modal(shop)` from the door press | **Persistent consequence:** none |
| Highlight, expand, change tab, scroll, step the quantity | none | — |
| Sell a stack or `Sell N` | `sell(species, quality, N)` or `sell_stack` | **Persistent:** the cooler and the coin total change |
| Sell everything | `sell_everything()` | **Persistent:** the cooler and the coin total change |
| Buy gear, a lure or a hat | `buy_gear(id)`, `buy_lure(id, qty)`, `buy_hat(id)` | **Persistent:** the coin total, the owned items and a possible auto-equip change. Codes include `insufficient_coins`, `stack_full`, `already_owned`, `coin_cap` |
| Put back | `undo_equip()` | **Persistent:** the equipped item reverts |
| Close | none from the screen. Scene Flow closes the modal and announces `modal_closed` | **Persistent:** Save & Load autosaves. Flag for the architecture team |

---

## Transitions & Animations

- **Enter and exit:** the screen appears whole when Scene Flow opens it and disappears on the frame it closes. There is no animation.
- **Coin flash:** the header coin total inverts for 0.4 s when a result changed the coins. A refusal, an undo and an auto-equip don't flash. A flash in progress is not restarted by a newer result (decision 2026-11-29, the library's rule), so at most 2.5 flashes a second. With Reduce flashing on, the total shows steadily inverted for the same duration.
- **Stepper hold-repeat (provisional):** a press applies one step at once. After 0.40 s it repeats at 8 steps a second, rising evenly to 24 a second over 1.0 s, so 1 to 99 takes about 4.8 s. It stops on release, when the pointer leaves the control, or at a bound. It waits for the Input held-state read (amendment SS4). Until then only taps and Max work.
- **Scrolling:** whole pages, no drag.
- **Timers and auto-dismiss:** none. The result line has no timer.
- **Other motion:** none.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard: `nav` moves, `interact` presses the highlighted control, Esc closes
- [x] The screen's own nav order replaces Tab: Close, tabs, rows (an expanded row's controls right after it), Put back, Sell everything. No wrap, and the scroll controls are not in the order
- [x] Focus is visible at all times: a heavier outline plus a drawn triangle
- [x] The screen captures all input as a modal, so focus cannot leave it
- [x] Esc closes the screen and never quits the game
- [ ] Hold-repeat on the stepper by keyboard (`interact` held) needs the Input held-state read, amendment SS4 (Open Questions)

**Mouse**
- [x] Every control is at least 48 CSS px, with at least 8 CSS px between them
- [x] A click presses controls and highlights or expands rows. A click on the action button does nothing
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and the list scrolls by its two buttons

**Touch**
- [x] Every target is at least 48 CSS px
- [x] Everything is achievable with one hand in portrait
- [x] No swipe, drag or long-press gestures. Stepper hold-repeat is optional and every value is reachable by taps and Max

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | W/S or Up/Down move, E or Enter presses, Esc closes |
| Text contrast | All text on one opaque panel at 4.5:1 or better |
| Minimum text size | One pixel font at 1×, 6 × 8 px glyphs, nothing smaller |
| Colour independence | See the audit below |
| Reduced motion | Reduce flashing on makes the coin flash steady. Nothing else moves |
| Flash limits | One cue: the coin total, 0.4 s, at most 2.5 a second |
| One-hand play | Two taps to sell or buy a single item (three for a large purchase) |
| Timed input | No timer anywhere. Hold-repeat is a convenience, not a requirement |
| Reading time | The result line has no timer and persists until replaced or the screen closes |
| Screen reader | NOT SOURCEABLE on a Web export. All state is plain text |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Selected tab | Sell or Buy | A frame and an underline |
| Highlighted control | The current selection | A heavier outline and a drawn triangle |
| Blocked purchase | Why you can't buy | A state word (Worn, Owned, Full, Need N more, Have N), never a grey-out alone |
| Quality | Fish quality | Filled against hollow stars, and the quality word |
| Coin change | Coins gained or spent | The total itself changes, and a flash inverts the text |
| Confirm default | The safe choice | The highlight starts on Cancel, and the text states the cost and the coins left |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Sell control (`Sell N`) | 56 px. English "Sell 12" is 42 px | **HIGH PRIORITY.** 10 glyphs is 60 px |
| State word beside the name | About 78 px for "Need 120 more" next to a name of up to 11 glyphs, in 146 px | **HIGH PRIORITY.** 18 glyphs is 108 px, so the name must give way |
| Close label | The word "Close" in a 40 px control | **HIGH PRIORITY.** 7 glyphs is 42 px |
| Footer controls | 172 px wide. "Sell everything 1,234" is about 126 px | **HIGH PRIORITY.** +40% is about 176 px |
| Stop line | One line of 28 glyphs. "Purse full at {quality} {species}" cuts the name, not the reason | **HIGH PRIORITY.** Species and quality names vary in length |
| Result line | Two lines of 28 glyphs. "Sold 12 Great Silver Perch for 1,234 coins" is 42 | Medium. +40% is 59 and needs a cut |
| Tabs | 49 px wide for "Sell" and "Buy" | Medium. 6 glyphs is 36 px |
| Species name | 10 glyphs plus `x{count}` | Medium |
| Blurbs and effect words | Shared with the Bag | See the Bag spec. Hat words are proposals |
| Numbers | Coin totals with separators, prices as whole coins | Use the locale's separators |

All visible strings go through `tr()`. Result, refusal and confirm texts are whole patterns with slots.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The screen appears whole on the frame it opens, and the highlight and expanded row update on the frame of a tap.
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps, the footer ends above the action button's rectangle (2 px clear at W 300), no control is registered inside that rectangle, and the list never resizes when a result line or Put back appears.
- [ ] **Open and close.** The Shop opens only from the shop door on the island, never while a pool prompt is showing, and not during a fight or a transition. Close and Esc close it, F does nothing, and nothing is remembered the next time.
- [ ] **Default tab.** It opens on Sell if the cooler has fish, otherwise on Buy with the first row expanded at quantity 1.
- [ ] **Selling.** `Sell N` sells that stack at once with no confirm, the coin total rises and its text flashes once, and the result line says what was sold. Sell everything sells every stack.
- [ ] **Coin purse full.** At the maximum coins, Sell rows show "Coin purse full" and no control. A sale that stops part-way shows "Purse full at {quality} {species}".
- [ ] **Buying.** Tapping a Buy row only highlights and expands it. Buy purchases it, the result line says "Bought {name}." and "Worn now." when it was put on, and Put back appears.
- [ ] **State words.** A row shows Worn, Owned, Full, Need N more or Have N, and a blocked Buy can't be pressed.
- [ ] **Stepper.** Quantity starts at 1, `-` at 1 and `+` at the maximum do nothing, Max sets the maximum, and the cost updates. After a purchase it resets to 1.
- [ ] **Confirm.** A purchase of 25% of the coins or more asks "Buy {name} for {cost} coins? {left} left." with the highlight on Cancel. Touching elsewhere doesn't cancel, and Close leaves buying nothing.
- [ ] **Put back.** Put back undoes the auto-equip and says what it restored. It appears only after a purchase that put a piece on.
- [ ] **Scrolling.** At W 300 the Buy list shows the scroll controls. A tap moves a page and keeps a row in view. `interact` on a control scrolled out of view scrolls it in and does nothing else.
- [ ] **Keyboard.** Up and Down move through Close, the tabs, the rows and the footer controls with no wrap, E or Enter presses, and Esc closes.
- [ ] **Accessibility.** In a greyscale capture the selected tab, the highlight and every state word are distinguishable. Text measures 4.5:1 against the panel. Every control is at least 48 CSS px.
- [ ] **Evidence captured.** Screenshots of: the Sell tab, the Buy tab with an expanded lure, a confirm, a result line with Put back, an empty cooler, and a stopped Sell everything.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | Amend the Shop GDD for this spec's decisions: Close at x 4, y 0 and a full-screen opaque panel (as in the Bag), scroll controls at the right end of the tab row, a fixed footer, the coin flash not restarting, a scrolled-out control scrolling into view, and the stop-line wording "Purse full at {quality} {species}" | game-designer | Before epics |
| 3 | The library's Tap Then Confirm says the Shop's Sell is "reversible with Put back", but Put back only follows a purchase that put a piece on. Sales have no undo. Fix the library text and its Gaps note | ux-designer | Next library edit |
| 4 | GDD rule 7 says the four stepper controls take "about 160 of 180" px, but 4 × 29 + 3 × 5 is 131. Correct the GDD | game-designer | Before epics |
| 5 | The action button's hit rectangle is x 127–175, y 267–315 in the Shop GDD and x 127–180, y 267–320 in the Bag spec. Settle one figure in Input F6 | Input | Before epics |
| 6 | The shop door card depends on Shop amendment SA10, which isn't applied (HUD Open Question 2). The prompt word "Enter" is placeholder copy | game-designer, writer | Before epics |
| 7 | Stepper hold-repeat and the pressed look on screen buttons need the Input held-state read (SS4). Until then only taps and Max | Input, ui-programmer | Before the Vertical Slice |
| 8 | An expanded row is about 89 px, or about 105 with the "better piece owned" warning, in a 98 px list at W 300. The warning case scrolls inside the list. Check in a phone playtest | ux-designer | Phone playtest |
| 9 | Fast tapping after a sale reflows the list so a tap can land on a different row (GDD Open Question 4) | game-designer | Phone playtest |
| 10 | The Sell row shows a unit price but no stack total. Add the total if players ask | game-designer | Phone playtest |
| 11 | The hat effect words are proposals and are shared with the Bag. A shared effect-panel pattern is still needed | writer, ux-designer | Before localization |
| 12 | Right-click behaviour on the Shop is not defined | Input | Before epics |
| 13 | The GDD names no control ids or roles and no `tr()` keys | Input, ui-programmer | Before epics |
| 14 | HUD Open Question 17 is answered for the Shop: its opaque full-screen panel covers the HUD status block. The Fishdex screen still needs the same answer | ux-designer | The Fishdex UX spec |
| 15 | Sales, purchases and undo are persistent, and Close triggers an autosave. Flagged for the architecture team | technical-director | ADR |
| 16 | Contrast figures and the pixel font's glyphs are unverified | ux-designer | Before the Polish gate |
