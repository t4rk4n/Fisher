# Interaction Pattern Library

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-28
> **Template**: Interaction Pattern Library

---

## Overview

This library holds the interaction patterns shared by Fisher's screens: the island HUD, the pause menu and error screens, the lure picker and result card, the Bag, the Shop and the Fishdex. It is the single place a UX spec points to instead of re-describing a behaviour. It was assembled from the approved HUD spec and from the approved GDDs of the modal screens, which have no UX specs yet, so several entries are provisional until those specs exist.

**How to use it.** A screen spec names the pattern it uses and states only what differs. A behaviour that appears in two screens belongs here. A new pattern invented in a spec is added here before the spec is approved.

**Conventions.**
- Sizes are internal pixels of the 180×320 view unless marked CSS px. A hit square is at least 48 CSS px with at least 8 CSS px between neighbours (`touch_min`, `GAP_MIN`).
- Input signals are `nav`, `pick`, `interact`, `back` and `menu`. A mouse never produces `interact`.
- No pattern depends on hover, colour alone, or a timer that dismisses actionable text.
- Accessibility follows `design/accessibility-requirements.md` (Basic plus four elevations).

---

## Pattern Catalog

| Pattern | Category | Used In |
|---|---|---|
| Top-Strip Icon Button | Input / Navigation | HUD |
| Status Readout with Change Flash | Data Display / Feedback | HUD, Bag and Shop headers |
| Contextual Prompt Card | Overlay / Data Display | HUD |
| Rating Badge | Data Display | HUD, picker, result card, duel |
| Dimmed Inactive State | Feedback | HUD |
| Attention Ring | Feedback | HUD |
| Pressed Look | Feedback | All pressable controls |
| Highlight and Nav | Navigation | All modals |
| Tap Then Confirm | Input | Picker, Bag, Shop |
| Back / Close | Navigation | All modals |
| Primary Action Strip | Input | Picker, card, Bag, Shop, pause, error |
| Scrolling List | Navigation / Data Display | Bag, Shop |
| Notice / Result Line | Feedback | Picker, Bag, Shop |
| State Word Instead of Colour | Feedback | Shop, Bag, Fishdex |
| Confirm Sub-State | Modal | Shop |
| Quantity Stepper | Input | Shop |
| Tab / Slot Selector | Navigation | Shop, Bag |
| Reveal-and-Dismiss Card | Modal / Feedback | Result card |
| Dim Layer | Overlay | All modals |
| Error Screen | Modal | Boot and transition errors |

---

## Patterns

### Top-Strip Icon Button

**Category**: Input / Navigation
**Used In**: HUD (pause, Bag, Fishdex)

**Description**: A small always-available icon that opens something from the island.

**Specification**:
- 16×16 icon. The hit square is `max(16, ceil(48 × 180 / W))` internal px, centred on the icon, shifted inwards at the screen edge and never shrunk. Neighbours are at least 8 CSS px apart.
- Registered with Input as owner `hud`, one entry per button. It fires when a touch that began inside is released inside, and releasing outside cancels.
- Pressed look: see Pressed Look. Hidden means its rectangle is cleared in the same frame.
- Keyboard: the matching key (P, I, F). The button takes no keyboard focus. A mouse click works. There is no hover state.
- Accessibility: each icon has a distinct outline, never colour alone.

**States**: normal, pressed, hidden (rectangle cleared). No disabled, hover or focus state.
**Accessibility**: 48 CSS px hit square, a distinct icon silhouette (not colour), and a key equivalent (P, I, F). Targets never rely on hover.
**Implementation notes**: register through Input's owner-keyed registry as owner `hud`. Replace the list whenever it changes, and register again in the same frame after every context change.

**When to Use**: persistent entry to a modal from the island.
**When NOT to Use**: controls inside a modal (use Back / Close or Primary Action Strip), anything needing a text label, the single fishing action (the action button).

**Reference**: `design/ux/hud.md` E4–E6.

### Status Readout with Change Flash

**Category**: Data Display / Feedback
**Used In**: HUD (coins, level), Bag and Shop headers (coin total)

**Description**: A number or short text that changes in one step and announces a change by briefly inverting.

**Specification**:
- Opaque dark plate, 1 px outline, one pixel font. Not touchable.
- Whole numbers with a comma thousands separator, clamped for display. A non-finite value shows `0`.
- On a change the text draws inverted (dark on light) for the flash time (coins 0.4 s, level provisional 0.4 s). A change during a running flash does not restart or stack it. The flash advances only while drawn. The first draw sets the baseline and never flashes.
- No count-up and no colour change. With Reduce flashing on, the text stays steadily inverted for the same duration.

**States**: steady, flashing (inverted), dimmed (under an island modal), hidden.
**Accessibility**: the flash is an inversion, not a colour change. Undimmed text is at least 4.5:1 on its plate. With Reduce flashing on, the flash is steady for the same duration.
**Implementation notes**: redraw on the change announcement, or read the value each frame. Keep the last drawn value to detect a change. The flash timer advances on `dt_used` and only while drawn.

**When to Use**: a value that changes by events.
**When NOT to Use**: continuously changing values (a progress bar pattern is needed, see Gaps) or anything the player must act on (no toasts exist).

**Reference**: `design/ux/hud.md` E1, E2.

### Contextual Prompt Card

**Category**: Overlay / Data Display
**Used In**: HUD (pool card, shop door card)

**Description**: A fixed card that appears while the player is near something interactable.

**Specification**:
- Fixed slot x 8–172, y 30–58. One card at a time, and a pool beats the shop door.
- It appears on the frame its record exists and goes on the first frame it doesn't. No fade, no delay, no memory.
- Two text lines: a name (14 glyphs, longer ends in `…`) and detail. It has no buttons and never states a refusal. The action button is the only control, and it goes Ready while a card is shown.
- Time left is `M:SS` next to an hourglass. In its last 10 s it alternates normal and inverted every 0.25 s, driven by the pool's own time, so it stops when the world stops.

**States**: hidden, shown, expiring (pulsing time), shown without a rating.
**Accessibility**: the pool kind is its name, the rating is a word plus a shape plus a colour, and the pulse is an inversion at 2 Hz (steady inverted with Reduce flashing on). Text on an opaque plate at 4.5:1.
**Implementation notes**: driven by the prompt record, read every frame. The card holds no state beyond its animation clock. The pool card and the shop card share one slot.

**When to Use**: proximity-driven information.
**When NOT to Use**: choices that need confirmation (use a modal), hints or tutorials, refusals.

**Reference**: `design/ux/hud.md` E8, E9.

### Rating Badge (Word + Shape + Colour)

**Category**: Data Display
**Used In**: HUD pool card, lure picker rows, result card, duel badge

**Description**: How hard a fish or pool is, in three redundant carriers.

**Specification**:
- An 8×8 chip with an ink outline. The shape is the tier: circle Easy, square Medium, triangle Hard, four-point star Super hard. The tier word sits beside it.
- An uncertain rating adds `?` after the word and a 50% checker fill on the chip.
- The colour comes from the tier table. An unknown colour draws neutral grey and the word still shows.
- The rating is information and never a gate: it never greys or disables a row or control.

**States**: four tiers, uncertain, no rating (chip omitted), unknown colour (grey).
**Accessibility**: tier colours have close luminance for some players (simulation not yet run), so the word and shape always carry the tier.
**Implementation notes**: map the colour name to the palette through a lookup, fall back to neutral grey, and pass every string through `tr()`.

**When to Use**: wherever a difficulty tier shows.
**When NOT to Use**: quality (use stars and a word).

**Reference**: `design/ux/hud.md` E8.

### Dimmed Inactive State

**Category**: Feedback
**Used In**: HUD action button Idle, status readouts under island modals

**Description**: A thing exists but can't act right now.

**Specification**:
- The whole element draws at `DIM_ALPHA` (0.45, safe range 0.3–0.7) with no added colour.
- Dimmed readouts are not touchable. Dimmed text is exempt from 4.5:1.
- The Idle glyph must stay recognisable (to check on a phone).

**States**: dimmed, active.
**Accessibility**: dimmed text is below 4.5:1 by design because it is inactive. The state is also carried by the element's role (Idle button, untouchable readout), not by dimming alone.
**Implementation notes**: one alpha value from the data file, applied to the whole element.

**When to Use**: an inactive but present element.
**When NOT to Use**: a control that is blocked for a reason the player should read (use State Word Instead of Colour).

**Reference**: `design/ux/hud.md` E7 (Idle).

### Attention Ring

**Category**: Feedback
**Used In**: HUD action button Ready

**Description**: A slow ring that tells the thumb something is here.

**Specification**:
- A 1–2 px ring in the accent colour 2 px off the rim, switched hard on and off with no anti-aliasing, on for half of a 1.2 s period, starting on the frame the control becomes Ready.
- The brightness change from dimmed to full is the primary carrier and the ring is secondary.
- With Reduce flashing on, the ring stays solid.

**States**: off, on (half of each period), solid (Reduce flashing), hidden.
**Accessibility**: the ring is secondary to the brightness change. With Reduce flashing on it never alternates.
**Implementation notes**: an animation clock wrapped by the period, set to 0 on the frame the control becomes Ready.

**When to Use**: one control that just became meaningful.
**When NOT to Use**: more than one control at once, or urgent warnings (use the card's expiring pulse).

**Reference**: `design/ux/hud.md` E7 (Ready).

### Pressed Look

**Category**: Feedback
**Used In**: HUD buttons and the action button; modal buttons once Input exposes the press-down state (amendment SS4)

**Description**: Immediate visual proof that a press registered.

**Specification**:
- On the frame of the press, the face inverts to the text colour with a plate-colour glyph and the glyph shifts 1 px down, until release. Colour is not required.
- Until Input exposes press-down for registered screen buttons, they show it on the frame the press is published (provisional).

**States**: normal, pressed.
**Accessibility**: an inversion plus a 1 px shift, never colour. It appears on the press frame.
**Implementation notes**: read from Input's touch state on the same frame as the press.

**When to Use**: every pressable control.
**When NOT to Use**: non-interactive plates and readouts.

**Reference**: `design/ux/hud.md` E4.

### Highlight and Nav (Keyboard Cursor)

**Category**: Navigation
**Used In**: pause menu, lure picker, Bag, Shop, Fishdex

**Description**: One highlighted entry that keyboard players move with up and down and apply with `interact`. The screen owns it, not Input.

**Specification**:
- `nav` moves exactly one step (W or Up, S or Down). No wrap, nothing happens at either end, no key repeat, and W with S in the same frame cancel. Left and right do nothing.
- `interact` applies the highlighted entry.
- Non-colour cue: a heavier outline (at least 1 px) plus a drawn arrow marker beside the entry, checked in greyscale.
- Order is the screen's own: Back or Close first where the screen has one, then tabs or slot tiles, then rows, then controls. Scroll controls are never in the order. Exception: the lure picker's GDD puts only its rows in the nav order, so Back and CAST are reached by touch, Esc or `interact` (confirmed in the picker's UX spec). The Bag adds one more: Up from the first row lands on the selected slot tile instead of the last tile.
- Start position is defined per screen (pause: Resume; picker: the default lure, else No lure; Bag: the worn row; Shop: the first row; Fishdex: Close; Shop confirm: Cancel).
- Nav always brings the highlighted row into view (see Scrolling List).
- Touch needs no persistent highlight.

**States**: highlighted, not highlighted, inert (highlightable but makes no call).
**Accessibility**: outline plus arrow, readable in greyscale, and fully operable from the keyboard.
**Implementation notes**: the screen owns the highlight, separate from Input's registered rectangles. Clamp at both ends and never wrap.

**When to Use**: any screen with more than one entry.
**When NOT to Use**: the island (it has the joystick and the action button).

**Reference**: Input & Touch Controls Core Rules 1–3 and 9; Lure Picker rule 5.

### Tap Then Confirm

**Category**: Input
**Used In**: lure picker (CAST), Bag (Equip), Shop Buy (Buy)

**Description**: Tapping an entry only highlights it, previews it or expands it. A separate control, or `interact`, applies it, so a mis-tap costs nothing.

**Specification**:
- A tap on a row highlights it. A tap on an already highlighted row does nothing and does not clear the notice line.
- Confirm is the screen's primary action control, `interact` on the highlighted row, or the action button (it is the Confirm button in a modal). A mouse never produces `interact`, so the on-screen control must exist.
- Registered controls fire on release inside the rectangle where the press began. Releasing outside cancels. A touch outside every live rectangle in a modal does nothing.
- Immediate-action exceptions: pause-menu entries (Resume is the default so a stray confirm never forfeits a fish), the Shop's Sell control (reversible with Put back), and the error screen's Retry.
- No confirm dialog for routine actions. The Shop's confirm sub-state covers large spends only.

**States**: unselected, highlighted or previewed, applied, refused (shown in the notice line).
**Accessibility**: two steps prevent mis-taps for players with tremor. Targets are 48 CSS px. The keyboard confirms with `interact`.
**Implementation notes**: register the confirm control as an owner entry. Use Input's fire-on-release-inside semantics (Core Rule 9).

**When to Use**: any action that spends, equips or changes something.
**When NOT to Use**: a free, reversible action with its own undo.

**Reference**: Lure Picker rules 4 and 8; Inventory & Equipment Screen rules 8 and 9; Shop & Fishdex Screens rules 5, 8 and 12.

### Back / Close

**Category**: Navigation
**Used In**: lure picker (Back), Bag, Shop and Fishdex (Close). Not used by the pause menu (Resume), the result card (OK) or error screens (Retry).

**Description**: One predictable control to leave a screen.

**Specification**:
- Top-left at x 4, y 4 on every screen listed above, as a registered control with signal `back`. The Bag is the one exception: its header has no top inset, so Close sits at x 4, y 0 (decision 2026-11-29). The hit square is the same as other buttons (at least 48 CSS px).
- Labelled **Back** when it cancels a flow (the lure picker: the duel calls `leave_fishing(cancelled)` and nothing is spent) and **Close** when it dismisses a screen (Bag, Shop, Fishdex).
- Keyboard: `back` (Esc) closes the top modal. A screen's own menu key (I, F, P) also closes it, and other menu keys are ignored. In an error screen `back` does nothing.
- Closing keeps nothing: no remembered tab, scroll position, slot or quantity. A previewed but unequipped item is dropped. Closing during the Shop's confirm closes the whole screen and buys nothing.
- The result card dismisses with its OK control, and `back` does the same.
- Modals do not stack (Scene Flow rule 1). The Shop's confirm is a sub-state of its own screen.

**States**: enabled, pressed. Absent on the pause menu, result card and error screens.
**Accessibility**: 48 CSS px hit square, a word label (Back or Close), and Esc as the key equivalent.
**Implementation notes**: registered by the screen owner with signal `back`. Nothing is kept on close. The Bag, Shop and Fishdex GDDs say only "in the header", so the top-left position is this library's decision (Open Questions).

**When to Use**: a modal screen the player can leave.
**When NOT to Use**: island buttons (use Top-Strip Icon Button).

**Reference**: Scene Flow rule 8; Lure Picker F1; decision 2026-11-28 (top-left everywhere).

### Primary Action Strip

**Category**: Input
**Used In**: lure picker (CAST), result card (OK), Bag (Equip), pause and error screens (Resume, Retry), Shop (stacked)

**Description**: The screen's main control, placed where the right thumb already rests.

**Specification**:
- **Beside variant** (up to 3 controls): a strip in the bottom row, left of the action button, 4 px from the edge. Control height is `max(24, hit side)` (24–29 internal px). CAST and OK are 116 px wide, Equip 46 px. A label may use two lines (CAST over "uses 1 Worm").
- **Stacked variant** (more than 3 controls): full-width rows above the action button's rectangle (the Shop's footer starts at y 267 at W 300).
- The action button's hit square stays clear of every registered rectangle on both variants. The strip control duplicates the action button for mouse players.
- At least 8 CSS px between controls.

**States**: enabled, blocked (the reason in words), pressed.
**Accessibility**: at least 48 CSS px, labelled with a word, and the cost shown as text (for example "uses 1 Worm").
**Implementation notes**: the strip's position comes from Input's action-button rectangle (F6). Height is `max(24, hit side)`.

**When to Use**: the one action a screen exists for.
**When NOT to Use**: controls that belong to one row (put them in the row).

**Reference**: Lure Picker F1; Inventory & Equipment Screen constants; Shop & Fishdex Screens rule 9; decision 2026-11-28 (beside up to 3, stacked above for more).

### Scrolling List

**Category**: Navigation / Data Display
**Used In**: Bag candidate list, Shop Sell and Buy lists (Fishdex never scrolls today; the picker has at most 4 rows)

**Description**: A list taller than its space, scrolled by two on-screen controls and by keyboard nav.

**Specification**:
- Nav always brings the highlighted row into view. `interact` on a highlighted row that the scroll controls moved out of view scrolls it into view and acts on nothing (decision 2026-11-28).
- Two controls, Up and Down (an arrow shape plus the word), exist only when the content is taller than the viewport. They are not in the nav order and move the view, not the highlight. One tap moves a page of `max(R, H − R)`, so one row stays visible. At either end the control is drawn but not pressable.
- Not registered while the Shop's confirm is open. No hold-to-repeat and no touch drag.
- A partly visible row is registered clipped to the list rectangle. A fully hidden row is not registered.
- Row pitch is at least the hit side plus a gap, and the row's registered rectangle is the pitch minus the gap. At W 300 the Bag's list shows 3 rows, so scrolling is normal on narrow phones.

**States**: at the top (Up drawn, not pressable), in the middle, at the bottom (Down drawn, not pressable), not scrolling.
**Accessibility**: no drag is required. The page buttons carry an arrow and a word. The highlighted row is always visible.
**Implementation notes**: register visible rows clipped to the list rectangle. A page is `max(R, H − R)`.

**When to Use**: more rows than fit.
**When NOT to Use**: four rows or fewer (the picker).

**Reference**: Inventory & Equipment Screen rules 6, 8, 11 and F4; Shop & Fishdex Screens rule 12.

### Notice / Result Line

**Category**: Feedback
**Used In**: lure picker notice, Bag result line, Shop result line

**Description**: Plain-word feedback on the outcome of the player's last action, with no toast.

**Specification**:
- A text plate of up to two lines, in plain words with no error codes. No toast and no timer.
- It persists until the next result or refusal replaces it. A no-op press does not clear it. The Bag and Shop keep it across tab or slot changes and reset it on close. The picker clears it on a highlight change or a confirm.
- A change to coins also flashes the header coin readout (see Status Readout with Change Flash).
- Where an undo exists (the Shop's Put back), it is a separate control on its own row under the line, shown only when there is something to put back.

**States**: empty, showing, replaced by a newer line.
**Accessibility**: plain words with no codes, no timer, so it can be read at any pace.
**Implementation notes**: keep the last line in the screen's state, reset it on close, and use `tr()` keys.

**When to Use**: the outcome of an action the player just took.
**When NOT to Use**: anything that needs a decision (use a confirm sub-state).

**Reference**: Lure Picker rule 10; Inventory & Equipment Screen rule 9; Shop & Fishdex Screens rules 9 and 10.

### State Word Instead of Colour

**Category**: Feedback
**Used In**: Shop Buy and Sell rows, Bag rows and Equip control, quantity stepper, Fishdex locked slots

**Description**: A blocked or empty thing says why in words, never by a grey-out alone.

**Specification**:
- A blocked control shows the reason in words, for example `Worn`, `Owned`, `Full`, `Need N more`, `Have N`, `Sell N`, `Coin purse full`, `Your cooler is empty`.
- A blocked control is not pressable and not registered. The stepper's − at 1 and + at the maximum are inert but highlightable, and make no call.
- An empty list says why in words ("You have no lures. The Shop sells them."). A locked Fishdex slot shows the same glyph in one flat tone, `???` and "Not caught yet", and is not pressable.
- A rating never disables a row (see Rating Badge).

**States**: allowed, blocked with a word, empty-list message.
**Accessibility**: the reason is always text, never a grey-out alone.
**Implementation notes**: apply the words in a fixed priority order (Worn, Owned, Full, Need N more, Have N). A blocked control is not registered.

**When to Use**: any control that can be blocked.
**When NOT to Use**: a control that is merely inactive on the island (use Dimmed Inactive State).

**Reference**: Shop & Fishdex Screens rules 6, 7 and 11; Inventory & Equipment Screen rule 11.

### Confirm Sub-State

**Category**: Modal
**Used In**: Shop Buy

**Description**: A short confirmation inside a screen, for a large or hard-to-undo spend.

**Specification**:
- Shown inside the Shop screen when the Shop asks for it (a purchase of 25% of the coins or more, or one that replaces a better piece): "Buy {name} for {cost} coins? {left} left." with Buy and Cancel.
- The highlight starts on Cancel. Only Close, Buy and Cancel are registered. A touch elsewhere does nothing and does not cancel. Back or Close closes the whole screen and buys nothing.
- Routine actions never use it: sales, equips and CAST have none.

**States**: closed, open (highlight on Cancel).
**Accessibility**: the safe choice is the default, and the text states the cost and the coins left.
**Implementation notes**: a sub-state of the Shop screen. While open, register only Close, Buy and Cancel.

**When to Use**: a large or hard-to-undo spend.
**When NOT to Use**: routine actions (use Tap Then Confirm).

**Reference**: Shop & Fishdex Screens rule 8.

### Quantity Stepper

**Category**: Input
**Used In**: Shop Buy, lure rows

**Description**: Choose a number of items to buy with taps, a Max shortcut and optional hold-repeat.

**Specification**:
- Controls `−`, quantity, `+`, `Max`, then Buy. It starts at 1, ranges from 1 to the maximum (up to 99), and resets to 1 after a purchase. `Max` sets the quantity to the maximum. At W 300 the four controls are 29 px with 5 px gaps, and quantity, cost and count sit on a line above.
- Hold-to-repeat (provisional, awaiting Input's held state, amendment SS4): after 0.40 s it repeats at 8 steps a second, ramping to 24 over 1.0 s. Until then, taps and `Max` only. Keyboard: `interact` held while highlighted.
- Every value is reachable by taps and `Max`, so hold-repeat is a convenience, not a requirement.
- "Max" belongs to this control. The picker's hardest-tier chip reads "Up to {tier}" (decision 2026-11-28).

**States**: quantity 1 (− inert), in between, at the maximum (+ inert), repeating (provisional).
**Accessibility**: every value is reachable by taps and Max, so hold-repeat is optional. Each control is at least 29 px (48 CSS px) with at least 8 CSS px between.
**Implementation notes**: reset to 1 after a purchase. Repeat timings come from the data file.

**When to Use**: choosing a count within 1–99.
**When NOT to Use**: a yes-or-no choice.

**Reference**: Shop & Fishdex Screens rule 7 and F2.

### Tab / Slot Selector

**Category**: Navigation
**Used In**: Shop Sell and Buy tabs, Bag's five slot tiles

**Description**: A few parallel views of one screen, one selected at a time.

**Specification**:
- The selected tab or tile is marked by a frame and an underline, not colour.
- Switching a Shop tab resets the scroll to 0 and the highlight to the first row (or the tab itself if the list is empty), and keeps the result line. The Shop opens on Sell if the cooler has a stack, else Buy.
- In the Bag, selecting a tile puts the highlight on its worn row. An empty Lure or Hat tile shows "None". Each tile's hit square is at least 48 CSS px, and all five fit in one row at W 300.
- Keyboard reaches tabs and tiles with `nav`, after Back or Close. In the Bag, Up from the first row lands on the selected tile (decision 2026-11-29), so changing slot takes at most 4 steps. Choosing a tile moves the highlight to that slot's worn row.

**States**: selected, unselected, empty tile (shows "None").
**Accessibility**: the selection is a frame plus an underline, and each tab or tile has a word or icon label with a 48 CSS px hit square.
**Implementation notes**: switching a tab resets the scroll to 0 and the highlight to the first row.

**When to Use**: a screen with a few parallel views.
**When NOT to Use**: more than about five views.

**Reference**: Shop & Fishdex Screens rule 4; Inventory & Equipment Screen rules 5 and 8.

### Reveal-and-Dismiss Card

**Category**: Modal / Feedback
**Used In**: catch result card

**Description**: An outcome card whose lines appear in steps and which the player can dismiss at any moment.

**Specification**:
- Lines appear in hard steps over 0.5 s with no fade or tween. With Reduce flashing on, everything appears at once (decision 2026-11-28).
- It can be dismissed at any time, including during the reveal, by `interact`, `back`, the action button or the OK control. It reports dismissed once. A held press can't carry over, because input is cleared on a context change.
- No timer: it stays until dismissed. A lost fish shows a banner and words with no scolding. Giving up shows no card.
- Contents: banner, species name, quality stars and name, length, rating chip with its word, `+N XP`, `LEVEL UP! Lv N` when earned, a storage note when the fish wasn't stored, and OK.

**States**: revealing (hard steps), complete, dismissed. With Reduce flashing on it is complete at once.
**Accessibility**: dismissible at any time and no timer, so it never needs to be read at a fixed speed.
**Implementation notes**: reveal schedule from the data file. Report dismissed once, and clear held input on the context change.

**When to Use**: a one-off outcome the player should see.
**When NOT to Use**: routine feedback (use the Notice / Result Line).

**Reference**: Lure Picker & Catch Result rules 13 and 14.

### Dim Layer

**Category**: Overlay
**Used In**: every modal screen

**Description**: Dims the world behind a modal so the screen reads as the focus.

**Specification**:
- The world behind a modal is covered by a full-screen ink rectangle at `DIM_ALPHA` (0.45), below the screen's plates. Content sits on opaque plates, so contrast holds over any backdrop.
- The layer intercepts no touch, and it is exempt from the action-button clearance rule. Under island modals the HUD readouts stay at `DIM_ALPHA` and untouchable.

**States**: on (a modal is open), off.
**Accessibility**: opaque plates keep the 4.5:1 contrast over any backdrop.
**Implementation notes**: one full-screen rectangle below the screen's plates, which intercepts no touch.

**When to Use**: every modal.
**When NOT to Use**: the island HUD.

**Reference**: Lure Picker rules 15 and 16; Shop & Fishdex Screens Visual/Audio. The Bag's dim is not yet specified (Open Questions).

### Error Screen

**Category**: Modal
**Used In**: BootError, TransitionError, the Save & Load failure screens

**Description**: A developer-facing stop screen with one way forward.

**Specification**:
- One Retry control (role confirm). `interact` and a tap both apply it. `back`, `menu` and `nav` do nothing. The action button shows as Confirm and the rest of the HUD is hidden.
- The message names the failed check and its subject (developer-facing). Save & Load adds a Start over control with an in-screen confirm, in its own spec.
- No timeout.

**States**: shown, Retry pressed. No timeout.
**Accessibility**: one control, a word label, 48 CSS px, operable by tap and by `interact`.
**Implementation notes**: Retry has role confirm. Only `interact` and `pick` are live in the Error context.

**When to Use**: a failure the game can't continue from without a retry.
**When NOT to Use**: recoverable refusals (use the Notice / Result Line).

**Reference**: Scene Flow rule 13; Save & Load UI Requirements.

---

## Animation Standards

The UI uses hard steps only: no fades, slides or tweens, and no anti-aliasing on cues. Every timer runs on the clamped frame time (`dt_used`) and advances only while its element is drawn.

| Animation | Used In | Timing | With Reduce flashing on |
|---|---|---|---|
| Change flash (coins, level) | Status Readout | 0.4 s inverted | Steady inverted for 0.4 s |
| Phase flash | HUD clock | 1 s, inverted in the 1st and 3rd quarter-seconds | Steady inverted for 1 s |
| Attention ring | Action button Ready | 1.2 s period, on for 0.6 s | Solid |
| Expiring pulse | Prompt card time | 2 Hz (0.25 s halves), last 10 s | Steady inverted |
| Card reveal | Result card | 0.5 s in hard steps | All at once |
| Pressed look | All buttons | From press to release | Unchanged (not a flash) |
| Scene wipe | Scene Flow | 0.20 / 0.05 / 0.25 s | Unchanged; owned by Scene Flow, checked by the flash audit |

---

## Sound Standards

No audio is in scope (game brief). No pattern specifies a sound. Add rows here when audio is scheduled, and then also add independent volume controls (accessibility file).

| Pattern | Event | Sound | Notes |
|---|---|---|---|
| None in scope | | | N/A |

---

## Gaps & Patterns Needed

**Patterns needed but not yet defined**
- A settings toggle, for the Reduce flashing setting. No settings home exists.
- A progress bar. The HUD's XP bar and the duel's power and fish bars need one (fill, track, `MAX` and full states, a non-colour carrier such as a number). The duel HUD spec will define it.
- A grid. Not used today (the Bag's slot tiles are a one-row selector and the Fishdex is a vertical list). Define one if a later screen needs it.
- Button variants. Every button today is the Primary Action Strip, a Top-Strip Icon Button or a row control. A destructive variant is needed for the pause menu's Give up, which forfeits a fish and has no confirm today (Scene Flow's call).
- A drag or swipe scroll, if scroll buttons prove too slow on a phone (none planned).

**Patterns intentionally absent**: toast, tooltip, slider, dropdown, text input, hover states. The game has none and the HUD forbids toasts and tooltips.

**Differences between the source GDDs that remain** (each screen spec should align or justify)
- Result-line clearing differs: the picker clears on a highlight change, the Bag and Shop on the next result.
- Line width limits differ (picker 28 glyphs with `…` cut, Shop 30 glyphs with auto-wrap, Bag a mix).
- Row minimum heights differ (picker 24, Bag 20, Shop hit side plus a gap).
- Roles for registered controls (item, confirm, close) are defined only by Scene Flow.
- The Bag has no undo. The Shop has Put back.
- Unspecified: the pause menu's non-colour highlight cue, the Fishdex's nav order, and the Bag's dim layer.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Modals do not stack in Scene Flow (rule 1), but Input rules 2 and 9 describe a second modal opening over the first. Reconcile | lead-programmer | Before the Input registry is built |
| 2 | The picker's hardest-tier chip becomes "Up to {tier}" (decision 2026-11-28). Apply to the Lure Picker GDD | game-designer | Before epics |
| 3 | Reduce flashing now also shows the result card at once. Update the HUD spec and `accessibility-requirements.md` to say so | ux-designer | Next edit |
| 4 | Where does the Reduce flashing toggle live (a settings pattern)? Same as HUD Open Question 5 | producer | Before epics |
| 5 | Unify line width limits and the overflow rule (28 against 30 glyphs, `…` cut against auto-wrap) | ui-programmer | Screen UX specs |
| 6 | Unify row minimum heights (24, 20, hit side plus a gap) | ui-programmer | Screen UX specs |
| 7 | Does the press-down state (amendment SS4) land before the screens are built? Pressed look on screen buttons and stepper repeat depend on it | ui-programmer | Before the Vertical Slice |
| 8 | Define roles for the picker, Bag, Shop and Fishdex controls | game-designer | Input registry build |
| 9 | Back / Close sits at x 4, y 4, on top of the HUD status block, which island modals dim but do not hide (HUD Open Question 17). Do the modal plates cover the readouts, or does the control move? | ux-designer | Before the first modal UX spec |
| 10 | The Bag, Shop and Fishdex GDDs place Close only "in the header". The top-left position for all modals is this library's decision (2026-11-28). Confirm it in each screen's UX spec | ux-designer | Before each screen's UX spec |
