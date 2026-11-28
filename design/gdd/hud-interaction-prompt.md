# HUD & Interaction Prompt

> **Status**: In Review (revised 2026-11-17 after the first /design-review: the owner-keyed registry, Input's `last_device` and `action_visible`, the Error context and the joystick coordinate frame are applied; needs re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-17
> **Last Verified**: 2026-11-07
> **Implements Pillar**: none (no pillars file exists; follows the core loop in design/game-brief.md)

## Summary

HUD & Interaction Prompt is the island's readout and touch layer: it draws the player's coins, level, and the time of day, and, whenever a pool is within reach, a fixed card with the pool's kind and size, a difficulty badge (a word, a shape and a colour, with a "?" when a harder fish may bite) and the time the pool has left, plus the action button, the joystick and the pause button. It holds no game state and only formats what Pool Interaction & Entry, the Inventory, the World Clock and Input publish, and it is hidden during transitions. It exists so the core loop's "spot a pool and check how hard it is" step can be read at a glance and acted on with one thumb on a 180 × 320 phone screen.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `Pool Interaction & Entry, Scene Flow & Transitions, Input & Touch Controls, Inventory & Currency, Camera & Portrait Viewport, World Clock (soft), Fish & Pool Data (through the prompt record), Angler XP & Level (soft until built; `level` and `level_progress`)`

## Overview

HUD & Interaction Prompt is the layer of readouts and controls drawn over the island while the player walks. It shows what the fisher has (coins and the angler level), when it is (a sun or moon clock icon), and, whenever a pool is in reach, the **interaction prompt**: the pool's kind and size, a difficulty badge for the player right now (a word and a colour, with a "?" when a harder fish may bite) and the time the pool has left, which pulses in its last seconds. It also draws the touch controls that Input & Touch Controls owns the signals for (the action button, whose glyph and state follow whether there is something to press, and the joystick while a finger holds it) and the pause button. It decides only what is drawn and where: the prompt's content is Pool Interaction & Entry's prompt record, the numbers are the Inventory's, the clock's and the angler's, and the buttons publish Input's signals. It holds no game state of its own, never decides whether the player may fish, and never shows a refusal message. It is hidden while Scene Flow runs a transition, and it is the island's HUD plus the touch layer and the pause button in the Duel: the duel's own readouts, the lure picker and the result card have their own screens. Without it, the player would have no way to see that a pool is near, how hard it is, how long it will last, or what pressing the button will do, and the difficulty rating that the whole core loop turns on would stay invisible. Implementation choices (the Control tree, how the readouts receive their values, fonts, themes) are not decided here and become an ADR.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas. Positions are internal pixels of the 180 × 320 game area (origin top-left, y grows down) unless a value says CSS pixels. `s` is the game area's scale, CSS pixels per internal pixel (Camera F1). The specialists for this section (`game-designer`, `ux-designer`, `ui-programmer`, `art-director`, `technical-artist`) were not consulted: Lean mode. Review manually before production. (`art-director` was consulted for Visual/Audio only.)

**1. What it owns.** The drawing and the layout of five things: the **status readouts** (coins, level with an XP bar, the clock icon), the **prompt card** (rule 6), the **action button** (rule 7), the **joystick** (rule 8) and the **pause button** (rule 9). It owns **display state only**: a small animation clock, two flash timers and the last value it drew. It owns no game value, calls no gameplay operation and decides nothing about whether the player may fish. Every number and word it draws is read from the system that owns it; the HUD formats and places it.

**2. Layers.** From bottom to top: the world; the **HUD layer** (status readouts, prompt card, pause button); the **modal screens** (Scene Flow's pause menu and the other screens); the **touch layer** (action button and joystick); the **transition wipe** (Scene Flow, which covers everything, the HUD included). The action button is above the modal screens because Input defines it as the confirm button in the Modal context, so every modal layout must keep the action button's hit area, the `BTN_HIT` square, clear (Input F6; Open Questions 4). Nothing is drawn outside the game area and nothing on the bars (Camera).

**3. What is shown when.** The HUD follows two values it reads and never sets: Scene Flow's `mode` (Island or Fishing) and the current input context (Scene Flow rule 2).

| Mode | Context | Status readouts | Prompt card | Joystick | Action button | Pause button |
|---|---|---|---|---|---|---|
| Island | Overworld | shown | while the prompt record exists | while a touch owns it | Idle or Ready, interact glyph | active |
| Island | Modal | shown at `DIM_ALPHA`, not touchable | hidden | never | Confirm, interact glyph | hidden |
| Fishing | Duel | hidden | hidden | never | hold glyph, state from Input | active |
| Fishing | Modal | hidden | hidden | never | Confirm, interact glyph | hidden |
| any | Error (BootError, TransitionError) | hidden | hidden | never | Confirm, interact glyph | hidden |
| any | Disabled (a transition, boot) | hidden | hidden | hidden | hidden | hidden |

The Disabled row extends Scene Flow's "hidden while `transition_running`" to Boot, because Input's context is Disabled there and Input hides the action button. In the Error context the readouts, card, joystick and pause button are hidden, as Scene Flow says (the HUD is hidden in every Disabled or Error context), but the action button stays: Input keeps it live there as the confirm for Retry, and Scene Flow's error screens keep its rectangle clear. The touch layer is therefore not part of the "HUD is hidden" rule. The duel's own readouts (meters, bars, timer) belong to the duel HUD spec; this system draws only the touch layer and the pause button in the Duel context, and the duel layout must leave the top-right corner (the pause button's hit rectangle) and the action-button rectangle clear. The pause path in the Duel is the pause button's `menu(pause)` or `back`: Scene Flow opens its pause menu (context Modal, `modal_kind` `pause`), the HUD goes from Duel to FishingModal, and Resume returns it to Duel.

**4. When it updates.** Once per frame, after Scene Flow has published its flags and `dt_used`, Pool Interaction & Entry has ticked and published (or cleared) the prompt record, and Input has published its touch state, so everything drawn belongs to this frame. It reads the prompt record every frame because `expires_in` changes every frame; it redraws the coins on the Inventory's `coins` change announcement (or by reading `coins()` each frame, which is equivalent), the clock icon from `phase`, and the level from the level source (rule 5). It advances its animation clock by `dt_used`, which is clamped and never negative, so a long frame never makes a pulse jump more than one step (Formulas F4).

**5. The status readouts** (top-left, y 2 to 23, and the clock icon).
- **Coins.** A coin icon (8 × 8) and the whole number from `coins()`, with a comma as thousands separator (Formulas F2), at most 7 glyphs. A change of the coin total makes the number draw inverted (dark on light) for `COIN_FLASH_TIME`; the flash needs no colour. The value is clamped to 0 to `COIN_MAX` for display only.
- **Level and XP.** The text `Lv N` and a thin bar of the progress to the next level. The HUD asks the level source (Angler XP & Level, designed 2026-11-17) for two values: `level` = `get_level()` (a whole number from 1 to its cap of 30) and `level_progress` = `get_progress()` (0 up to but not including 1 while levelling, exactly 1 at the cap). Until that Vertical Slice system is built the source supplies `level` 1 and no progress, the same stand-in that Gear & Stat Engine and Pool Interaction use; with no progress the bar is not drawn and the text stays. **At the cap** (`level_progress` is 1) the bar is drawn full and the word `MAX` is drawn on the level line, right-aligned to x 56, beside the level text (for example `Lv 30` and `MAX`); the word is the cue that the bar is finished, not just full (amendment X3, 2026-11-17). The bar is the **only** place XP is shown in the MVP; the result card (Lure Picker & Catch Result) shows the XP of a catch.
- **Clock.** A 16 × 16 icon that shows the world clock's `phase` and no digits: a full sun for `day`, a half sun with rays rising over a horizon line for `dawn`, a half sun without rays sinking to a lowered horizon for `dusk`, and a crescent moon with a star for `night`. The four differ in shape, not only in colour. When `phase_changed` arrives, the icon flashes inverted for `PHASE_FLASH_TIME` so the player notices that the time of day, which steers which pools appear, has changed. The clock icon is not a button and receives no touches.

**6. The prompt card.** A card at a fixed place (`CARD_X`, `CARD_Y`, `CARD_W` × `CARD_H`) below the status row. It is drawn on the frame the prompt record exists and removed on the first frame it does not: there is no fade, no delay and no memory of an earlier record, because Pool Interaction already makes the prompt stable (its hysteresis) and clears it when it must go. It shows:
- **Line 1:** the pool **type name** on the left (at most `NAME_GLYPHS` glyphs, longer names end in `…`) and the **size name** right-aligned.
- **Line 2:** the **rating badge** on the left: a small chip whose **shape** carries the tier (a circle for Easy, a square for Medium, a triangle for Hard, a four-pointed star for Super hard), the tier's **name** as a word, and a `?` after the word when the record's `uncertain` flag is true; and the **time left** on the right, as `M:SS` (Formulas F1) next to a small hourglass glyph.
- **The badge colour** is the record's rating colour (green, yellow, orange, red). Colour never stands alone: the word and the shape are always present. A colour name the HUD does not know is drawn in neutral grey and the word is still shown.
- **Expiring.** While the record's `expiring` flag is true, the time text alternates between normal and inverted every `PULSE_HALF` of the pool's own remaining time (Formulas F4), so the pulse stops when the world stops and the player can see the warning without relying on colour.
- **No rating.** When the record carries no rating (a failed `rate_pool`), the badge, its chip and the `?` are omitted; the card keeps its size and the rest is drawn as usual.
- **No message.** The card never says that a pool cannot be fished, is too hard or is out of reach, and has no button of its own: the action button is the only control (rule 7).

**7. The action button.** Drawn at the position and size Input F6 gives (`BTN_CENTER`, `BTN_DIAM`, converted to internal pixels), always in the same place. Its state is one of:

| State | When | Look |
|---|---|---|
| Idle | Overworld context and no prompt record | Dimmed to `DIM_ALPHA`, interact glyph, no ring |
| Ready | Overworld context and a prompt record exists | Full brightness, interact glyph, an outer ring that switches on and off every `BTN_PULSE_PERIOD / 2` |
| Confirm | Modal or Error context | Full brightness, interact glyph, no ring |
| Hold | Duel context | Full brightness, hold (reel) glyph |
| Hidden | Disabled context, or Input's `action_visible` is false (rule 10) | Not drawn and not touchable |

The **pressed** look on top of any state comes from Input's touch state and appears on the same frame as the press (Input Game Feel). The button does not change when the player is **not able to fish**: that cannot happen (Inventory rule 5), and an unhandled press does nothing (Pool Interaction Game Feel). The state follows the **prompt record**, not the `prompt_allowed` flag, so the button is Idle during the re-entry cooldown, when Pool Interaction publishes no record.

**8. The joystick.** Drawn only while Input reports the joystick Active in the Overworld context: a base ring of radius `JOY_RADIUS` and a knob at the finger, clamped to the ring, both semi-transparent, using Input's published base and finger positions, which are in game-area CSS pixels (already `client − origin`, Input Core Rule 10), converted to internal pixels by dividing by `s` with **no** further origin subtraction (Camera's `css_to_internal` takes client positions and would subtract the origin a second time), and placed at whole internal positions (round half up, Camera rule 11). Nothing is drawn while it is idle. Input ends the joystick on every change of context, so the HUD never draws it in the Modal, Duel or Disabled contexts; a key press does not change the context, so an Active joystick keeps drawing until its touch ends. The HUD draws it and never decides anything about it.

**9. The pause button and hit rectangles.** A 16 × 16 icon at the top-right, `HUD_MARGIN` from the top and right edges. Its **hit rectangle** is the square of side `hit_side = max(16, ceil(touch_min / s))` internal pixels (so at least `touch_min` CSS pixels, 48 by default), centred on the icon and shifted inwards, never shrunk, to stay inside the game area (Formulas F3). While the button is active the HUD registers it with Input as the owner `hud`: `set_buttons(owner, list)` with one entry, id `pause`, the rectangle in internal pixels (Input scales it by `W / 180`), signal `menu_pause` and role `item`. Input then publishes `menu(pause)` when a touch that began inside it is released inside it, consumes the touch (it never starts the joystick or counts as `hold`) and excludes the rectangle from the joystick zone (Input Core Rules 4 and 9, and F3). The HUD replaces its own list whenever it changes (the pause button shown or hidden, a new game-area width), which cancels only touches on its own rectangles, and registers again in the same frame after every change of context, because Input empties the whole registry then. When the button is hidden the HUD clears its list in the same frame (`clear_buttons(owner)`), so nothing invisible can be pressed. While a screen owner (Scene Flow's pause menu, a modal) has entries, Input treats the HUD's rectangles as covered and not live, so the HUD needs no logic of its own for that. Two further slots to its left are **reserved** for the Bag and Fishdex buttons (Vertical Slice) at the pitch of Formulas F3; the MVP draws nothing there and registers nothing. There is **no back button** in the MVP HUD: Input's UI proposal put one at the top-left, but the status readouts take that corner, `back` is Esc (and the pause menu closes with Resume), and every modal screen carries its own close control.

**10. When the touch controls show.** The pause button is always drawn in the contexts of rule 3 (a mouse can click it). The **action button** is shown when Input's read-only `action_visible` is true, and the HUD derives nothing itself: Input sets it from `last_device` (`keyboard`, `touch` or `unknown`) and the context. It is true when the device is `touch` or `unknown` and the context is not Disabled, so the button shows at start before any input (the phone is the main target and a touch screen cannot be detected reliably; Input Open Question 5) and in the Error context. A key press or a real mouse click hides it, because the mouse counts as `keyboard`; the next touch shows it again; a mouse event the engine synthesises from a touch changes nothing (Input Core Rules 1 and 5). Input owns the button's hit area and publishes it as dead while `action_visible` is false, so the HUD registers no rectangle for it. Keyboard players get no on-screen key hints in the MVP (Input).

**11. Layout.** Everything is anchored to the game area, never to the screen: Camera's available area already excludes any safe-area inset, so the HUD adds none. All drawn positions are whole internal pixels (round half up, Camera rule 11); hit rectangles are logical, are never drawn and may lie on half pixels (F3). No HUD button hit rectangle lies inside the joystick zone (the left 50% of the width, the lower 60% of the height, Input F3), and the status readouts, the card and the clock icon are not touchable at all (they never intercept a touch meant for the joystick or the world). The fixed numbers are in Formulas F5 with the checks that keep them from overlapping at the narrowest supported width.

**12. Text and contrast.** All text is drawn with one placeholder pixel font of a `GLYPH_W` px advance and `LINE_H` px line height, on a dark plate with a 1 px outline. Text and its plate must meet a contrast ratio of at least 4.5 to 1 (the common WCAG guidance for small text, recalled and not verified in this project: Open Questions 7), measured on the drawn text colour against its plate colour with the WCAG relative-luminance formula (the palette is in Visual/Audio), and the badge chips are outlined so they read on any plate. All visible strings go through the project's translation lookup (`tr()`), with pool, size and tier names arriving already translated from their tables.

**13. It never blocks and never nags.** The HUD shows no tooltips, no tutorial text, no toasts and no error text in the MVP. A value it cannot read is shown as its neutral form (rule 6 for a missing rating, Edge Cases for the rest), logged once, and never stops the game.

**14. What it does not do.** It does not decide which pool is the target, rate a pool, count down a pool's time, change the clock, spend or grant coins, compute a level, open a modal itself (the pause button publishes Input's signal and Scene Flow opens the menu), move the camera, draw the island, the target marker on the pool (Pool Interaction's Visual/Audio, drawn in the world), the duel's readouts or any modal screen, save anything, or play a sound.

### States and Transitions

The HUD is a pure function of the values it reads, plus its small display state, so it has few real states. One state per row of the table in rule 3, entered and left whenever the pair (`mode`, context) changes; the readouts and the touch layer change on the same frame as Scene Flow's `set_context`.

| State | Meaning | Enters when | Leaves when |
|---|---|---|---|
| Hidden | Nothing drawn, no hit rectangle registered | The context is Disabled | The context becomes Overworld, Duel, Modal or Error |
| Island | The island's readouts, prompt and touch layer (rule 3 rows 1) | Mode Island, context Overworld | The context changes |
| IslandModal | Readouts dimmed, action button Confirm | Mode Island, context Modal | The context changes |
| Duel | The touch layer and pause button of a duel | Mode Fishing, context Duel | The context changes |
| FishingModal | Action button Confirm only | Mode Fishing, context Modal | The context changes |
| ErrorScreen | Action button Confirm only, nothing registered | Context Error (any mode) | The context changes |

Within **Island** the prompt card is shown or not by the prompt record alone, and the action button moves between Idle and Ready with it (rule 7). The display state (animation clock, flash timers) is kept across states and reset only by a new game or a restart from an error screen.

### Interactions with Other Systems

All interfaces are **provisional** except those with systems whose GDD is designed, and the HUD never writes to any of them (except through Input's own signals).

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Pool Interaction & Entry | Reads | The prompt record (rule 8 there): pool id, type id and name, size id and name, rating (tier id, name, colour, `uncertain`) or none, `expires_in`, `expiring`; none while there is no target | Pool Interaction owns the content, the HUD the layout |
| Scene Flow & Transitions | Reads | `mode`, `modal_kind`, the input context, `transition_running`, `dt_used` | Scene Flow defines them |
| Input & Touch Controls | Reads and registers | The read-only display state (`joystick` Active with base and finger in game-area pixels, `action_pressed`, `action_visible`, `last_device`); registers the pause button as owner `hud` in Input's owner-keyed registry (Input Core Rule 9); `menu(pause)` is published by Input | Input owns the signals and the touch geometry; the HUD owns the visuals |
| Inventory & Currency | Reads | `coins()` and the change announcement naming `coins` | Inventory owns the coins |
| World Clock | Reads | `phase` and `phase_changed` (the icon); `hour` is not needed | World Clock owns the values |
| Angler XP & Level | Reads | `level` = `get_level()` and `level_progress` = `get_progress()` (0 to 1, with exactly 1 at its level cap of 30, which draws `MAX`); stand-in 1 and none until it is built | Angler XP & Level owns the values, the cap and `get_xp_to_next()`; the HUD owns the drawing |
| Camera & Portrait Viewport | Reads | The game area (origin, size, `scale`) and the CSS-to-internal conversion; the HUD anchors inside it | Camera defines the layout |
| Fish & Pool Data | Reads (through the record) | Tier names and badge colour names, pool type and size names | Fish & Pool Data defines the tables |
| Pool Spawner | Indirect | `expires_in` and the expiring flag reach the HUD through the record; the HUD never reads the Spawner | Spawner owns the pools |
| Fishing Duel | Shares the screen | The duel layout keeps the pause button's and the action button's rectangles clear; the duel draws its own readouts | Duel HUD UX spec |
| Lure Picker & Catch Result, Inventory & Equipment Screen, Shop & Fishdex Screens | Share the screen | Modal layouts keep the action button's rectangle clear; the screens reuse this GDD's badge look (chip shape, word, colour) | Each screen owns its layout |

> **→ becomes an ADR**: whether the HUD is one `CanvasLayer` or several, how it receives the prompt record and the change announcements (a signal or a read each frame), how the hit-rectangle registry is shared with Input, and the font and theme setup in Godot 4.7 are architecture decisions (`/architecture-decision`). The engine reference covers Control nodes and themes (`docs/engine-reference/godot/modules/ui.md`) and says nothing about pixel-font import or about `CanvasLayer` ordering, so those are NOT SOURCEABLE here.

## Formulas

The HUD defines no game balance, but it does define numeric rules a tester can check: how a time, a coin total and an XP bar are turned into what is drawn, how large a touch target is at any screen size, when a pulse is on, and the fixed layout and its overlap checks. Positions are internal pixels (the 180 × 320 view) unless a value says CSS pixels. Constants marked `data file` live in external config, never in code.

### Constants

| Constant | Value | Safe range | Source | What breaks outside the range |
|---|---:|---|---|---|
| `HUD_MARGIN` | 4 px | 2–6 | data file | It is also the x of the status block and the icon margin. Below 2 the pause icon touches the edge and the clamp in F3 does all the work; above 6 the status block (52 px wide) ends less than 4 px before the clock icon (V1) |
| `ICON` | 16 px | 12–20 | data file | Below 12 the clock phases are not distinguishable by shape; above 20 the right cluster overlaps the reserved slots |
| `GLYPH_W`, `LINE_H` | 6 px, 8 px | set by the font | data file | Changing the font changes V1 to V3, which are re-checked at load |
| `CARD_X`, `CARD_Y`, `CARD_W`, `CARD_H` | 8, 30, 164, 28 px | see V5 and V7 | data file | `CARD_Y` below the pause hit side (29 px at the narrowest width) lets the pause button overlap the card (V5); a taller card hides the world north of the fisher |
| `NAME_GLYPHS` | 14 | 10–16 | data file | V2 allows up to 18 (the name must end by x = 126, so 14 + 6 × n ≤ 126); the safe range stops at 16 to keep spare room; below 12 "Moonlit pool" is cut |
| `XP_BAR_W`, `XP_BAR_H` | 52 px, 2 px | 40–52, 1–3 | data file | Wider than the coin text block (52) overruns the clock icon |
| `DIM_ALPHA` | 0.45 | 0.3–0.7 | data file | Below 0.3 the idle button and the dimmed readouts vanish on bright water; above 0.7 an idle button looks ready |
| `PULSE_HALF` | 0.25 s | 0.15–0.5 | data file | Below 0.15 the pulse is a flicker (a photosensitivity risk, Open Questions 7); above 0.5 it reads as slow blinking |
| `BTN_PULSE_PERIOD` | 1.2 s | 0.8–2.0 | data file | Below 0.8 the ring is restless; above 2.0 the cue is missed |
| `PHASE_FLASH_TIME` | 1.0 s | 0.5–2.0 | data file | Below 0.5 the icon change is missed; above 2.0 it nags |
| `COIN_FLASH_TIME` | 0.4 s | 0.2–1.0 | data file | Below 0.2 a sale cannot be noticed |
| `GAP_MIN` | 8 CSS px | at least 8 | data file | Below 8 adjacent targets can be hit by mistake (Input) |
| `W_MIN` | 300 CSS px | 298–360 | data file | The narrowest game-area width the layout is guaranteed for (Input assumes about 300 to 1200). V4 is the binding check and fails below W = 298 at `touch_min` 48 (at 297, `hit_side` is 30 and slot 2's left edge is 80, 2 px from the clock icon); a larger `touch_min` raises the floor (see F5 note). Narrower widths only log a layout warning (Edge Cases) |
| `TIME_MAX_S` | 5999 s | fixed | constant | The card shows `M:SS` with at most two minute digits; no pool lives longer than 240 s, so it is never reached |
| `LEVEL_DISPLAY_MAX` | 99 | 30–99 | data file | At least the level cap of Angler XP & Level (30), or a real level would show wrongly; at most 99 because the `MAX` label drawn at the cap needs the level text to end by x 34 (two digits), and a third digit makes the level text and `MAX` overlap (V11); amendment X3 lowered it from the provisional 999 |
| `EPS` | 1e-9 | fixed | constant | Guards `ceil` in F3 against float noise (for example 27.000000000000004 at W = 320) |

`touch_min` (48 CSS px, registry), `COIN_MAX` (999,999, registry) and the action button's geometry (Input F6) are read from their owners and not redefined here.

### F1. Time left text

The time_text formula is defined as:

`sec = 0 if expires_in is NaN or expires_in ≤ 0, otherwise min(ceil(expires_in), TIME_MAX_S)` (so +∞ gives `TIME_MAX_S`, and −∞ and NaN give 0) · `time_text = floor(sec / 60) + ":" + two_digits(sec mod 60)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| expires_in | float s | 0 to 240 (LIFETIME_MAX), any value tolerated, including NaN and ±∞ | prompt record | Remaining life of the target pool, read fresh each frame |
| sec | int s | 0 to 5999 | calculated | Whole seconds shown, rounded up so the card never shows 0:00 for a live pool |
| TIME_MAX_S | int s | 5999 | constant | Largest value the format can show |
| time_text | text | `0:00` to `99:59` | calculated | `M:SS`, minutes without a leading zero, seconds with one |

**Output Range:** `0:00` to `4:00` in normal play; `99:59` is the ceiling for an out-of-range value. Rounding up means the text shows n for every `expires_in` above n − 1 and up to n, so it changes to n − 1 the moment `expires_in` reaches n − 1, and `0:00` appears only when `expires_in` is 0 or less. A float that is a hair above a whole second (10.000000000000002) shows the next second for a frame while `expiring` is false; that is consistent and accepted.
**Example:** 240 gives `4:00`; 125.2 gives ceil 126, `2:06`; 10.0 gives `0:10` (and the record's `expiring` flag is true there, since it is at or below `FLICKER_TIME`); 10.2 gives `0:11`; 0.01 gives `0:01`; 0, −1 and NaN give `0:00`; 1,000,000 gives `99:59`.

### F2. Number and text formats

The coin_text, level_text, xp_fill, max_label and truncate formulas are defined as:

`c = 0 if coins is not finite, else clamp(floor(coins), 0, COIN_MAX)` · `coin_text = digits of c grouped in threes with ","` · `L = 1 if level is not finite or below 1, else min(floor(level), LEVEL_DISPLAY_MAX)` · `level_text = "Lv " + L` · `max_label = true if level_progress is finite and ≥ 1, else false` (the word `MAX` is drawn right-aligned to x 56 on the level line) · `xp_fill = none (no bar is drawn) if level_progress is none, NaN or infinite, else 0 if level_progress ≤ 0, else max(1, floor(min(level_progress, 1) × XP_BAR_W))` · `truncate(text, n) = "" if n < 1, else text if glyphs(text) ≤ n, else the first n − 1 glyphs + "…"`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| coins | int | 0 to COIN_MAX | Inventory `coins()` | A bad value is displayed clamped, never repaired in the Inventory |
| level | int | 1 to 30 (any whole number of at least 1 is accepted) | Angler XP & Level `get_level()` (1 until it is built) | The angler level |
| level_progress | float or none | 0–1 or none | Angler XP & Level `get_progress()` (none until it is built) | Progress to the next level; exactly 1 only at the level cap; none hides the bar |
| XP_BAR_W | int px | 52 | data file | Full width of the bar |
| glyphs(text) | int | 0 and up | calculated | Characters (code points, not bytes), so a translated name counts fairly |
| n | int | `NAME_GLYPHS` | data file | Glyph budget of the slot |

**Output Range:** `coin_text` is 1 to 7 glyphs (`0` to `999,999`), at most 42 px wide; `level_text` is 4 to 5 glyphs (`Lv 1` to `Lv 99`); `xp_fill` is none, or 0 to 52, and equals 52 only when `level_progress` is 1 or more (floor, so a bar never looks full early, and any positive progress shows at least 1 px); `max_label` is true only when `level_progress` is 1 or more, so it appears together with the full bar and never before it; `truncate` never exceeds n glyphs and is empty for n below 1.
**Example:** 0 gives `0`; 1234 gives `1,234`; 999,999 gives `999,999`; 1,500,000 gives `999,999`; −5 gives `0`; level 12 gives `Lv 12`; level 0 or NaN gives `Lv 1`; level 30 with progress 1 gives `Lv 30`, fill 52 and the `MAX` label; level 29 with progress 0.9995 gives fill 51 and no label; progress 0.5 gives fill 26; 0.999 gives 51; 1 gives 52; 0.001 gives 1; −0.2 gives 0 (an empty track); none or NaN gives no bar; `truncate("Moonlit pool", 14)` is unchanged (12 glyphs); a 24-glyph name gives its first 13 glyphs and `…`.

### F3. Touch target geometry (the pause button and its reserved slots)

The hit_rect formula is defined as:

`W = game_area_width_css` (finite and above 0, otherwise there is no layout) · `hit_side = max(ICON, ceil(touch_min × VIEW_W / W − EPS))` · `PITCH = hit_side + ceil(GAP_MIN × VIEW_W / W − EPS)` · `icon_c0 = (VIEW_W − HUD_MARGIN − ICON/2, HUD_MARGIN + ICON/2)` · `hit_c0 = (clamp(icon_c0.x, hit_side/2, VIEW_W − hit_side/2), clamp(icon_c0.y, hit_side/2, VIEW_H − hit_side/2))` · `hit_ck = (hit_c0.x − k × PITCH, hit_c0.y)` · `icon_ck = (hit_ck.x, icon_c0.y)` for k above 0 (and `icon_c0` for k = 0) · `rect_k = hit_ck ± hit_side/2`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| W (`game_area_width_css`) | float CSS px | about 300–1200; must be finite and above 0 | Camera | Width of the game area (Input's `W`); `s` = `W` / `VIEW_W` is the CSS pixels per internal pixel (1.67 to 6.67), and the formula uses `VIEW_W / W` directly so `ceil` is not fooled by float noise |
| touch_min | int CSS px | 44–56 (48) | registry | Smallest hit area |
| ICON, HUD_MARGIN, GAP_MIN | see Constants | | data file | |
| hit_side | int px | 16–29 for widths 300 to 1200 | calculated | Side of the square hit rectangle in internal pixels; never smaller than the icon |
| PITCH | int px | 18–34 | calculated | Centre-to-centre spacing of the slots, so adjacent rectangles are at least `GAP_MIN` CSS pixels apart |
| k | int | 0 (pause), 1 and 2 (reserved: Bag, Fishdex) | constant | Slot index, counted from the right edge |

**Output Range:** the rectangle is at least `touch_min` CSS pixels on a side whenever the icon is smaller than that, always lies inside the game area (shifted inwards, never shrunk), and always contains its icon. The shift is applied to slot 0 only, and the other slots are placed from the shifted position, so the gaps stay at least `GAP_MIN` (the unshifted spacing would lose up to 2.5 px at the narrowest width). Hit rectangles are logical and may lie on half pixels; a drawn icon for k above 0 has its left edge at `round_half_up(hit_ck.x − ICON/2)` (a whole pixel), and slot 0's icon is at x 160 to 176. The normative form of the size is `ceil(touch_min × VIEW_W / W − EPS)`; an implementation that computes `touch_min / s` must carry the same `EPS` guard (that form gives 27.000000000000004 at W = 320, which would otherwise round up to 28).
**Example:** W = 390: `s` = 2.1667, `hit_side` = ceil(22.15) = 23, `PITCH` = 23 + 4 = 27; slot 0 centre (168, 12) is already inside, giving the rectangle x 156.5–179.5, y 0.5–23.5 (49.8 CSS px square); slot 1 centre x = 141 (x 129.5–152.5, gap 4 px = 8.7 CSS px). W = 300: `s` = 1.6667, `hit_side` = ceil(28.8) = 29, `PITCH` = 29 + 5 = 34; slot 0 is shifted to (165.5, 14.5), the rectangle x 151–180, y 0–29; slot 1 x 117–146 (gap 5 px = 8.3 CSS px); slot 2 x 83–112. W = 1200: `s` = 6.667, `hit_side` = max(16, 8) = 16, `PITCH` = 16 + 2 = 18.

### F4. Pulses and flashes

The pulse formulas are defined as:

`e = 0 if expires_in is not finite else max(expires_in, 0)` and `time_inverted = expiring and (floor(e / PULSE_HALF) mod 2 == 0)` · `ui_phase' = fposmod(ui_phase + dt, BTN_PULSE_PERIOD)`, with `ui_phase` set to 0 on the frame the button enters Ready, and `ring_on = (state == Ready) and ui_phase < BTN_PULSE_PERIOD / 2` · on `phase_changed`: `phase_flash_elapsed = 0`, then every drawn frame `phase_flash_elapsed' = phase_flash_elapsed + dt` and `phase_inverted = phase_flash_elapsed < PHASE_FLASH_TIME and floor(phase_flash_elapsed / PULSE_HALF) mod 2 == 0` · on a coin change: `coin_flash_elapsed = 0` only if `coin_flash_elapsed ≥ COIN_FLASH_TIME` (a change during a running flash does not restart it, so there are at most 2.5 flashes a second), then `coin_flash_elapsed' = coin_flash_elapsed + dt` and `coin_inverted = coin_flash_elapsed < COIN_FLASH_TIME`. Flash elapsed times start at "finished" (`PHASE_FLASH_TIME` and `COIN_FLASH_TIME`) so nothing flashes at boot, and they advance only while their element is drawn (Edge Cases; a readout dimmed under an island modal counts as drawn). Order within a frame: events set the elapsed times, the frame is drawn from the current values, and then the elapsed times advance by `dt`, so the first frame of a flash is its inverted half whatever `dt` is. `dt` is `dt_used` as Scene Flow publishes it, with a non-finite or negative value counted as 0 and a value above `MAX_FRAME_DT` clamped to it (defence in depth).

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| expiring | bool | | prompt record | True at or below `FLICKER_TIME` |
| expires_in | float s | 0–240 | prompt record | The pulse is driven by the pool's own remaining time, so it freezes with the world |
| dt | float s | 0–0.1 (`MAX_FRAME_DT`) | Scene Flow `dt_used` | A non-finite or negative value counts as 0 |
| ui_phase | float s | [0, BTN_PULSE_PERIOD) | calculated | The HUD's animation clock, wrapped so it never loses precision |
| state | enum | Idle, Ready, Confirm, Hold, Hidden | rule 7 | Action button state |
| phase_flash_elapsed, coin_flash_elapsed | float s | 0 to their constant | calculated | Time since the event; counted from 0 so the first frame of a flash is its inverted half whatever `dt` is (even 0) |

**Output Range:** each output is a boolean for the frame. The time text is inverted for 0.25 s out of every 0.5 s while expiring (2 Hz, below the 3 Hz photosensitivity guidance, which is recalled and unverified: Open Questions 7); the ring is on for 0.6 s out of every 1.2 s and starts on the frame the button becomes Ready; the phase icon is inverted for elapsed times in [0, 0.25) and [0.5, 0.75) of its 1 s flash and normal in between and after (a first frame of a flash is always inverted, even when `dt` is 0); the coin text is inverted for the whole of `COIN_FLASH_TIME`. The first quarter-second of the expiring state is the normal half (a pool at 9.9 s left), which is accepted.
**Example:** `expires_in` = 9.9 gives floor(39.6) = 39, odd, so normal; 9.7 gives floor(38.8) = 38, even, so inverted; exactly 10.0 gives 40, inverted (a single frame); 0.1 gives 0, inverted; NaN gives `e` = 0, inverted if `expiring`. A phase change sets `phase_flash_elapsed` to 0, so the icon is inverted on that frame; at 0.3 s it is normal; at 0.6 inverted; at 0.8 normal; from 1.0 s the flash is over. With `ui_phase` = 0.55 the ring is on; at 0.65 off; the frame the button turns Ready `ui_phase` is 0, so the ring is on at once.

### F5. Layout rectangles and the overlap checks

The fixed layout (all in internal pixels, origin top-left) is:

| Element | x | y | Size or extent |
|---|---|---|---|
| Coin icon | 4 | 2 | 8 × 8 |
| Coin text | 14 to 56 | 2 to 10 | up to 7 glyphs |
| Level text | 4 to 40 | 12 to 20 | up to 6 glyphs |
| XP bar | 4 to 56 | 21 to 23 | `XP_BAR_W` × `XP_BAR_H` |
| MAX label | 38 to 56 | 12 to 20 | 3 glyphs, drawn only at the level cap, right-aligned to 56 |
| Clock icon | 62 to 78 | 4 to 20 | 16 × 16 |
| Pause icon (slot 0) | 160 to 176 | 4 to 20 | 16 × 16 |
| Prompt card | 8 to 172 | 30 to 58 | `CARD_W` × `CARD_H` |
| Card line 1 | name from 14, size name right-aligned to 166 | 34 to 42 | name up to 14 glyphs, size up to 6 |
| Card line 2 | chip at 14 (8 × 8), word from 26, hourglass at 124 (8 × 8), time right-aligned to 166 | 46 to 54 | word up to 12 glyphs (the tier name and " ?"), time up to 5 glyphs |

**Checks** (a layout validator runs them at load and in tests; a failure is logged and never stops the game):

- **V1.** The coin text ends by 14 + 7 × `GLYPH_W` = 56, at least 4 px before the clock icon (62).
- **V2.** The name slot ends at 14 + `NAME_GLYPHS` × `GLYPH_W` = 98, at least 4 px before the size name's earliest start 166 − 6 × `GLYPH_W` = 130.
- **V3.** The rating word and its `?` end by 26 + 12 × `GLYPH_W` = 98, before the hourglass at 124; the time's earliest start 166 − 5 × `GLYPH_W` = 136 is after the hourglass ends (132).
- **V4.** For `W ≥ W_MIN`, the left edge of reserved slot 2's rectangle (83 at 300) is at least 4 px right of the clock icon's right edge (78).
- **V5.** For `W ≥ W_MIN`, the pause rectangle's bottom (`hit_side` = 29 at 300) is at most `CARD_Y` (30).
- **V6.** Every slot's rectangle contains its icon and lies inside the game area (computed for the reserved slots 1 and 2 as well, although only slot 0 is registered in the MVP).
- **V7.** The card's bottom (58) leaves at least 60 px of view above the fisher's feet, which Camera holds at y = 128 (`FOLLOW_ANCHOR_Y` 0.40 × 320).
- **V8.** No registered hit rectangle intersects the joystick zone `[0, 0.5 W) × [0.4 H, H]` (Input F3), and none intersects the action button's hit area, the square of side `BTN_HIT` centred on `BTN_CENTER` (Input F6; Input also logs `hit_overlap` for this case); `JOY_RADIUS`, `BTN_DIAM`, `BTN_HIT` and the button's position are Input's, F2 and F6, and are read, not redefined here.
- **V9.** The level text ends by 4 + (3 + digits of `LEVEL_DISPLAY_MAX`) × `GLYPH_W` (34 at 99, 40 at 999, 52 at 99,999), at most 56 (the status block's right edge), so 999,999 (58) fails.
- **V11.** The `MAX` label (3 glyphs, right-aligned to 56, so it starts at 56 − 3 × `GLYPH_W` = 38) starts at least 4 px after the level text ends: 4 + (3 + digits of `LEVEL_DISPLAY_MAX`) × `GLYPH_W` + 4 ≤ 38, which holds for two digits (34 + 4 = 38) and fails for three (40 + 4 = 44); this is why the safe range of `LEVEL_DISPLAY_MAX` stops at 99.
- **V10.** (A check for the duel layout's own validator, H6, and for each modal layout, H2 and H7.) No element of that layout intersects `rect_0` (the pause rectangle for the current W, in the Duel context only) or the action button's rectangle.

**Note on V4 and V5.** They are evaluated with the loaded `touch_min` and `W_MIN`, not the defaults: at W = 300 any `touch_min` above 48.33 makes `hit_side` 30 and fails V4, and above 50 it fails V5 as well; a larger `touch_min` therefore needs a larger `W_MIN` (or a smaller status cluster). The checks fail by being logged, never by stopping the game. They hold at W = 360 and fail at W = 267 (`hit_side` 33).

**Example:** at W = 300 the pause rectangle is x 151–180, y 0–29, the card starts at y = 30 (V5 holds with 1 px to spare), and slot 2 ends at x = 112 and begins at 83 (V4 holds with 1 px to spare); the joystick zone starts at y = 128 (V8 holds).

## Edge Cases

Each entry names the condition and its resolution. Values the HUD cannot read are drawn in a neutral form and logged once per kind until they clear; nothing here stops the game (rule 13).

**The prompt record**
- **If the record appears or disappears on the same frame the player crosses the reach border**: the card follows the record exactly, with no fade and no memory. The 0.5-tile hysteresis lives in Pool Interaction, so the card does not blink.
- **If the target switches to another pool (another record id)**: that frame draws the new pool's card in full; there is no transition between the two, and the pulse is worked out again from the new `expires_in` (F4).
- **If `expires_in` is 0 or negative while the record still exists (a pool in its last frame)**: the time shows `0:00` and, since `expiring` is true there, is inverted (F4, `floor(0 / PULSE_HALF)` is even).
- **If `expires_in` is NaN or infinite**: the time shows `0:00` for NaN and `99:59` for a large value (F1); the card is otherwise unchanged and the fault is logged once.
- **If the `expiring` flag and `expires_in` disagree (the flag is true above `FLICKER_TIME`, or false below it)**: the HUD trusts the flag, because Pool Interaction owns it, and never recomputes it; the text is still F1 of `expires_in`.
- **If the rating is missing (a failed `rate_pool`)**: no chip, word or `?`; the card keeps its size and shows the time (rule 6). If `uncertain` is true but the rating is missing, the `?` is omitted with the badge.
- **If the rating's tier id is not one of `easy`, `medium`, `hard`, `super_hard`**: the chip is a grey outlined square and the word is the record's tier name, so the player still reads a word; Fish & Pool Data V1 forbids a different tier set, so this is a data fault, logged once.
- **If the rating's tier name is empty**: the tier id is drawn as the word; if both are empty the badge is omitted.
- **If the rating's colour is not a colour name the HUD knows (green, yellow, orange, red) or a `#rrggbb` code**: the chip is neutral grey; shape and word are unaffected.
- **If the type name or the size name is empty**: the id is drawn instead; if both are empty the slot is left blank.
- **If a name is longer than its slot (a translation or a future pool type)**: it is cut with `…` by F2 (the type name at `NAME_GLYPHS`, the size name at 6 glyphs), never wider.
- **If the record exists while the context is not Overworld (for example Pool Interaction has not cleared it yet)**: the context wins, the card is not drawn, and a log entry is made once; Pool Interaction clears its record on the same frame it sees `prompt_allowed` false, so this is a one-frame fault at most.

**Visibility and the scene flow**
- **If `enter_fishing` is accepted**: Pool Interaction clears the record and Scene Flow sets the context to Disabled in the same frame, so the HUD is Hidden on that frame, before the wipe covers it. A press that is still held shows nothing.
- **If the player returns from a duel**: the HUD reappears when the context becomes Overworld at the end of the wipe-in. The action button is Idle for the re-entry cooldown (no record), then Ready when the prompt returns; nothing flashes or jumps.
- **If the lure picker opens at the end of the entry transition**: the context goes from Disabled directly to Modal, so the HUD goes from Hidden to FishingModal and never draws a Duel frame (Scene Flow rule 4).
- **If a modal opens while the card is shown (the inventory on the island)**: Pool Interaction clears the record (`prompt_allowed` false), the card disappears on that frame, the readouts dim and the pause button hides; when the modal closes the card returns only if a target is acquired again.
- **If the game boots**: the context is Disabled, so the HUD is Hidden and nothing is registered; the display state starts at its initial values (flash timers finished, so nothing flashes; animation phase 0; nothing drawn yet).
- **If an error screen is shown**: the context is Error, so the readouts, card, joystick and pause button are hidden and the HUD registers nothing; the action button is drawn in Confirm (it is Retry's confirm) and the error screen keeps its rectangle clear. A restart from Boot resets the display state.
- **If Camera has not published a game area yet (the first layout was invalid)**: the HUD draws nothing and registers no rectangle until the area exists, because every position is anchored to it.
- **If the window is resized or the orientation changes**: F3 is recomputed from the new scale and the HUD replaces its own list with the new pause rectangle in the same frame (`set_buttons`, owner `hud`); a touch already in progress keeps the ownership Input gave it.
- **If the game-area width is below `W_MIN`**: the HUD draws as specified, checks V4 and V5 may fail, and `hud_layout_narrow` is logged once when the layout changes into that condition (as Camera does for `scale_low`); where the pause rectangle overlaps the card, the pause button wins, because the card is not touchable.

**Values and formats**
- **If the coin total changes**: `coin_flash_left` is set and the number is inverted for `COIN_FLASH_TIME`. A change announcement that leaves the total as drawn (a `set_state`, a load or a new game announces every part) does **not** flash, and the first read after a new game or a load sets the drawn value silently.
- **If `coins()` returns a value outside 0 to `COIN_MAX`, not whole or not a number**: F2 clamps and floors it for display only (a non-finite value shows `0`); the Inventory is never altered. A `level_progress` that is NaN or infinite counts as none (no bar).
- **If the level source is missing (Angler XP & Level is not built yet)**: the HUD shows `Lv 1` and no bar, the stand-in of rule 5, with no warning in the MVP; no `MAX` label is drawn, because it needs a `level_progress` of 1.
- **If `level` is below 1 or not a number, or `level_progress` is NaN**: `Lv 1`, and no bar (F2).
- **If `level` is above `LEVEL_DISPLAY_MAX`**: `Lv 99`; the level cap of Angler XP & Level (30) is below it, so this only guards a bad value.
- **If `level_progress` is 1 or more**: the bar is full and the `MAX` label is drawn, whatever `level` is (the cap decision belongs to Angler XP & Level); **if it is below 1**, no label is drawn, even at a high level. **If the label and the dimmed state meet** (an island modal dims the readouts): the label dims with the level text.
- **If `phase` is not one of `dawn`, `day`, `dusk`, `night`**: the clock icon is not drawn at all (a missing icon is better than the wrong time of day) and the fault is logged once.
- **If a flash timer is set while its element is not drawn (a coin change during a transition, or a `phase_changed` while the readouts are hidden)**: the timer does not count down while the element is hidden, so the flash starts the next time the element is drawn and the player does not miss it. A flash that is already running when the element is hidden pauses and resumes.
- **If `dt_used` is zero, negative or not a number**: it counts as 0; the pulses hold their state (F4).

**Touch and the buttons**
- **If a touch goes down on the pause button and the context changes before release (a modal opens by key)**: Input clears held inputs and empties the registry on a context change, and the HUD registers again only if the pause button is active in the new context, so nothing is published and no second menu opens.
- **If the finger goes down on the pause button and slides off before release**: Input cancels it (rule 4 there); the HUD shows the pressed look until the touch ends and no more.
- **If a touch goes down on the prompt card, a readout or the clock icon**: it is not a target and is handled as if the HUD were not there (the world, or in the Duel context the hold), because those elements register no rectangle.
- **If the pause button's rectangle would overlap the action button or the joystick zone**: V8 fails at load and is logged; with the shipped layout the pause button is at the top-right and cannot.
- **If the last input device is `keyboard`** (a key press or a real mouse click): Input publishes `action_visible` as false, so the action button is Hidden and has no live hit area; the pause button stays. A joystick that is already Active keeps drawing until its touch ends (Input owns its life), even after a key press.
- **If `action_visible` or `last_device` is missing or garbage**: the HUD treats the device as `unknown` and shows the action button (rule 10).
- **If a key press and a touch arrive on the same frame**: Input decides `last_device` by its own arbitration; the HUD uses what it publishes.
- **If the engine synthesises a mouse event from a touch**: Input ignores it for `last_device` (Input Core Rule 1), so the action button stays visible on a phone.
- **If two fingers are down (joystick and the action button)**: both draw; each keeps its own state from Input.
- **If the action button is pressed while Idle (no target)**: it shows the pressed look and nothing else happens (Pool Interaction leaves the press unhandled).

**Accessibility and readability**
- **If the readouts are dimmed under a modal**: the 4.5 to 1 contrast target of rule 12 applies to the undimmed state; the dimmed state is deliberately lower so it reads as inactive, and no information appears only there.
- **If the pool's ripple colour or the water is similar to a badge colour**: the badge sits on a dark plate with an outline, not on the water, so the world cannot reduce its contrast.

## Dependencies

**Upstream (this system needs):**

| System | Nature | What is used | Status |
|---|---|---|---|
| Pool Interaction & Entry | Hard | The prompt record (rule 8 there) every frame | Approved (its Interactions row, UI Requirements and Game Feel name this system) |
| Scene Flow & Transitions | Hard | `mode`, `modal_kind`, the input context, `transition_running`, `dt_used` | Designed (**H2** applied 2026-11-17: hidden in every Disabled or Error context; the HUD calls neither `open_modal` nor `close_modal`) |
| Input & Touch Controls | Hard | The read-only display state (`joystick`, `action_pressed`, `action_visible`, `last_device`); the owner-keyed registry for the pause button; the `menu(pause)` signal | Designed (**H1** applied 2026-11-17) |
| Inventory & Currency | Hard | `coins()` and the change announcement | Designed (its Interactions row names the HUD) |
| Camera & Portrait Viewport | Hard | The game area (origin, size, scale) and the CSS-to-internal conversion | Designed (its Interactions row names the HUD; **H8** adds it to the index row) |
| World Clock | Soft | `phase` and `phase_changed` for the icon; the HUD works without them (no icon) | Designed (its Interactions row names the HUD and `hour`, which is not needed: **H9**) |
| Fish & Pool Data | Data contract, through the record | Tier names, badge colour names, pool type and size names; the four-tier set (V1) | Designed (**H8**: not in the index row; its reader list is pending in Pool Interaction's A6a) |
| Angler XP & Level | Soft until built | `level` = `get_level()` and `level_progress` = `get_progress()` (1 at the cap draws `MAX`); the stand-in is level 1 and no bar | Designed (**H4** applied as amendment X3, 2026-11-17) |
| Pool Spawner, Difficulty Rating | Indirect | `expires_in` and the tier ids reach the HUD only inside the record | Designed |

**Downstream (systems that need this):**

| System | Nature | What it uses | Status |
|---|---|---|---|
| Fishing Duel (duel HUD UX spec) | Layout contract | The top-right pause rectangle and the action-button rectangle stay clear; the touch layer is drawn by this system | Approved (**H6**) |
| Lure Picker & Catch Result | Soft, layout and look | Keeps the action-button rectangle clear; reuses the badge look (chip shape, word, colour) | Designed (**H7**) |
| Inventory & Equipment Screen, Shop & Fishdex Screens | Layout contract | Keep the action-button rectangle clear; the reserved Bag and Fishdex slots (F3) are the buttons that open them | Not designed (**H7**) |
| Scene Flow & Transitions (pause menu, error screens) | Layout contract | Keep the action-button rectangle clear | Designed (its rule 13) |

**Amendments to other GDDs (listed here, not applied; apply them in the review pass or when each GDD is next edited):**

- **H1, Input & Touch Controls. Applied 2026-11-17, with these changes to the request below:** `last_device` is `keyboard`, `touch` or `unknown` and the HUD reads `action_visible`; the registry is owner-keyed (`set_buttons(owner, list)`, owner `hud`, signal `menu_pause`) instead of one rectangle at a time; the joystick positions are game-area pixels, not CSS client pixels. Original request: (a) Publish `last_device` (`touch`, `keyboard`, `none`); this answers its Open Question 5 (the action button is shown when the device is `touch` or `none`). (b) Provide the hit-rectangle registry of its Open Question 10 in a form the HUD can register one rectangle into and remove it from, and publish `menu(pause)` for a registered rectangle (its rule 4 already describes the behaviour). (c) Expose read-only joystick state (active, base, finger, in CSS pixels) and the action button's pressed state for drawing. (d) Its UI Requirements propose Bag, Fishdex and pause at the top-right and a back button at the top-left; the MVP HUD draws **pause only** (slots for Bag and Fishdex reserved, F3) and **no back button**. (e) Record that the HUD owns the visuals of the action button's five states (rule 7) and that the button is above the modal screens.
- **H2, Scene Flow & Transitions. Applied 2026-11-17** (with the Error context: the HUD is hidden in every Disabled or Error context, and the action button stays in Error as Retry's confirm). The HUD is hidden in every Disabled context (boot, an error screen), not only while `transition_running`. Its pause menu and error screens keep the action-button rectangle clear. Its Interactions row says HUD buttons call `open_modal` and send `back`: in the MVP the pause button publishes `menu(pause)` through Input and the HUD calls neither.
- **H3, Pool Interaction & Entry.** No change. Its choice "whether the HUD dims or hides the button when there is no target" is decided here (dims, rule 7); its UX flag cites `design/ux/hud.md`, which is the spec this system's UX flag below produces.
- **H4, Angler XP & Level. Applied (2026-11-17, amendment X3).** Angler XP & Level exposes `level` (`get_level()`, 1 to 30) and `level_progress` (`get_progress()`, exactly 1 at the cap); at the cap the HUD shows the bar full and the word `MAX` on the level line (rule 5, F2, layout row and V11), and `LEVEL_DISPLAY_MAX` was lowered from 999 to 99 (safe range 30 to 99).
- **H5, Camera & Portrait Viewport.** No change; the HUD uses `scale` and the conversion as its rules 6 and 11 describe.
- **H6, Fishing Duel and its UX spec.** The duel layout keeps the pause rectangle (top-right, up to 29 px square at the narrowest width) and the action-button rectangle clear. Its rule that the held state is shown by the action button (its open question 17) is met by the Hold state of rule 7.
- **H7, Lure Picker & Catch Result, Inventory & Equipment Screen, Shop & Fishdex Screens (when designed).** Keep the action-button rectangle clear and reuse the badge look.
- **H8, Systems index.** Row 21 should list Camera & Portrait Viewport and Fish & Pool Data (through the record) as dependencies and mark Angler XP & Level as soft; applied at the index step of this run.
- **H9, World Clock.** Its Interactions row says the HUD reads `hour` and `phase`; the HUD reads `phase` only.

## Visual/Audio Requirements

Proposed by `art-director` (no art bible exists yet; every colour and shape here is a code-drawn placeholder to be reviewed when the art bible is written). The contrast figures were computed by hand with the WCAG formula and must be re-run in a tool (UNVERIFIED).

- **Palette (16, placeholder).** Plate `#141824`, plate-light and XP track `#2A3350`, outline `#AEB8D6`, ink `#05070D`, text `#F4F1E6`; badge colours green `#3DDC6A` (9.8 to 1 on the plate), yellow `#F2D12E` (11.7), orange `#FF8A1F` (7.5), red `#FF4A4A` (5.3; a first pick of `#E03030` scored only 3.9 and was lightened); neutral grey `#9AA0AE` (6.7, the unknown-colour fallback), coin gold `#E8B23A`, XP fill `#4FB3F0`, sun `#FFC93C`, moon `#D8E2F5`, button face `#3A4A7A`, Ready-ring accent `#7FE3FF`. The dimmed look is alpha `DIM_ALPHA` only, with no extra colour. Fish & Pool Data fixes the badge colour **names**; these hex values are this system's placeholders for them.
- **Plates.** Every readout sits on an **opaque** dark plate (so the contrast figures hold over any water) with a 1 px outline in the outline colour and corners notched by 1 px. One panel behind coins, level and XP (about x 1 to 57, y 1 to 25), a separate plate behind the clock icon (about x 60 to 80), one for the card (x 8 to 172, y 30 to 58). Plate edges may sit 1 to 2 px outside the F5 boxes, so the V1 gap of 4 px is measured on the text and icons, not on the plates (to verify when the plates are drawn). The card has no coloured stripe: colour must not stand alone. An inverted flash swaps only the affected text block to a text-colour fill with plate-colour text, and never uses a badge colour.
- **Glyphs (pixel intent).** Interact: a bold fish-hook "J" with a barb, about 12 px, ink outline (also the Confirm glyph). Hold (reel): an 8 px ring with a crank spoke, a dot handle and a one-pixel arrow tick, static in the MVP. Hourglass (8 × 8): top and bottom bars, two symmetric triangles, a 1 px sand column. Coin (8 × 8): gold disc, top-left highlight, darker rim, a 1 px centre slot. Pause (16 × 16): two 4 × 10 bars with a 2 px gap. Clock: day is a 6 × 6 disc with 8 rays (cardinal rays 2 px, diagonals 1 px); dawn is a half disc over a 14 px horizon at y 11 with three fanned rays; dusk is a smaller half disc sinking to a lower horizon at y 13 with no rays; night is an 8 × 10 crescent open to the left with a 1 px cross star at the upper right. Dawn and dusk are the least separable pair and are the first thing to playtest. Chips (8 × 8, ink outline, badge-colour fill): the circle is a rounded octagon, the square is 6 × 6 inside the outline, the triangle has its apex up and a flat 8 px base, the star is a concave four-point star with spiky tips.
- **The `?`.** Besides the `?` after the word, a chip whose rating is uncertain gets a 50% checker fill (a second cue that works at 8 × 8); this is proposed by `art-director` and awaits the game designer's confirmation (Open Questions 5). A `?` means "the rating is an estimate: a harder fish may bite"; the MVP has no text that says so.
- **Action button.** Geometry from Input F6 (`BTN_DIAM`, which is UNVERIFIED here as the art-director did not read Input). Every state is a face disc `#3A4A7A` with a 2 px rim of ink plus outline colour. Idle: the whole button at `DIM_ALPHA`, no ring. Ready: full brightness plus a 1 to 2 px ring in the accent colour 2 px off the rim, switched on and off hard (no anti-aliasing) per F4. Confirm: the Ready look without the ring. Hold: the same with the reel glyph. **Pressed** (any state): the face inverts to the text colour with a plate-colour glyph, shifted down 1 px, on the frame of the press.
- **Joystick.** A 1 px base ring in the text colour at about alpha 0.5, a base fill in the plate colour at about alpha 0.25, and a knob disc of about a third of the base radius in the text colour at alpha 0.7 with an ink outline; the ring is drawn with a midpoint circle (no anti-aliasing) so it stays crisp. `JOY_RADIUS` is Input's.
- **Events the player sees, and how they are limited.** The 2 Hz time pulse is under the 3-flashes-a-second guidance (recalled, UNVERIFIED) and covers a tiny area; coin flashes do not restart while running (F4); the phase flash happens at most once every few minutes; a reduced-motion option that makes the ring solid and stops the flashes is open (Open Questions 14).
- **Readability risks.** At a scale of about 2 on a phone an 8 px line is about 16 CSS px (physical size UNVERIFIED), so no text below the 6 × 8 font is used. Green, yellow, orange and red have close luminance for some colour-blind players (luminance steps about 0.53, 0.65, 0.40, 0.27; no simulator was run: UNVERIFIED), so the word and the chip shape always carry the tier. Dimmed text falls below 4.5 to 1 by design (inactive); the Idle glyph must still be recognisable at `DIM_ALPHA` (to check). Nothing tells a new player to press the button except the Idle-to-Ready change at the bottom-right while the card is at the top: playtest this (Open Questions 5).
- **Audio.** None for the MVP (out of scope). Later, optional: a soft cue when the card appears, a tap sound on the buttons, a coin sound on a coin flash.

`audio-director` was not consulted: Lean mode, and no sound is specified. 📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:hud-interaction-prompt` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- **It answers on the same frame.** The card appears on the frame Pool Interaction publishes the record and goes on the first frame it does not; there is no fade, so the HUD never feels a step behind the fisher. The pressed look of a button appears on the press frame (Input).
- **The button wakes up with the card.** The action button goes from dimmed to bright with a slow ring the moment the card appears, so the right thumb learns "something is here" without reading a word, and goes dim again when the pool is gone or fished.
- **Calm until it matters.** All numbers change in one step (nothing counts up or slides). The only continuous motion is the pool's time: steady for most of its life, then a gentle two-times-a-second pulse in its last 10 seconds. The warning is visible without being frantic.
- **Small, honest events.** A coin change inverts the number for 0.4 s; a new time of day flashes the clock for 1 s because it changes which pools turn up. Nothing else flashes.
- **The badge says it three ways.** A word, a shape and a colour carry the rating, and a `?` is added when a harder fish may bite, so a player glancing at the card in sunlight, or with colour-blindness, still gets the advice. The rating is never a gate: the button is the same bright button for Easy and for Super hard.
- **It stays out of the way.** The card is 28 px high at the top, at least 60 px of view above the fisher's feet stays clear, and nothing sits in the thumb zone except the two controls the thumbs use (the joystick when touched, the action button). When there is no pool, the screen is the status row and a dim button.
- **One thumb, one hand.** The action button is where a right thumb rests; the pause button is the only top-edge control and is far from both thumbs' resting places, so it is never pressed by accident.
- **A known risk.** A targeted pool can lie in the part of the view the card covers (the fisher is held at 40% of the height and the reach is 5 tiles, so a pool to the north can be under the card). The target marker on the pool and the card's dark plate should not hide each other; whether the card needs to move is an open question (Open Questions 10) to settle in a real play test.

All of this is judged on a real phone: legibility of the 6 × 8 px text and the size of the buttons are checked there (AC-41), not only on a desktop window.

## UI Requirements

This system **is** the island's HUD, so its UI is the Detailed Design: the layers and visibility table (rules 2 and 3), the five elements (rules 5 to 9) and the fixed layout (F5). What a UX spec must carry from here:

- **Elements.** Status row (coins, level and XP bar, clock icon), prompt card (type, size, rating badge with the optional `?`, time left), action button (Idle, Ready, Confirm, Hold, Hidden), joystick (drawn from Input's state), pause button with two reserved slots for the Bag and Fishdex buttons.
- **Targets.** Every touchable element has a hit rectangle of at least `touch_min` CSS pixels (48 by default) with at least `GAP_MIN` (8 CSS px) between neighbours (F3); the readouts, the card and the clock icon are not targets.
- **Colour is never the only carrier.** The rating is word plus chip shape plus colour; the clock phase is four shapes; pulses are inversions, not colour changes; a pool kind is its name.
- **Readability.** Text on a dark plate with a 1 px outline, a contrast target of 4.5 to 1 for the undimmed state (unverified, Open Questions 7), a pulse no faster than 2 Hz (unverified), and every visible string through `tr()`.
- **One screen, many owners.** The modal screens and the duel layout keep the action-button rectangle clear, and the duel layout keeps the pause rectangle clear (H2, H6, H7).
- **Keyboard.** The pause button can be clicked by a mouse; there is no keyboard focus in the HUD (the keys are Input's), and no on-screen key hint in the MVP.
- **Screens touched, for the evidence rule.** The island view with no prompt, with a prompt for each of the four ratings (one with `?`), with an expiring pool, the coin flash, the four clock phases, the action button in each state, the joystick, and the HUD hidden during a wipe, each captured at a narrow and a wide game area.

> **📌 UX Flag — HUD & Interaction Prompt**: This system has UI requirements. In Pre-Production, run `/ux-design hud` to create `design/ux/hud.md` (the HUD spec Pool Interaction & Entry, Input & Touch Controls and Scene Flow & Transitions already cite) **before** writing epics. Stories that reference this UI should cite `design/ux/hud.md`, not this GDD directly. Also noted for the systems index.

## Cross-References

| This document references | Source GDD | Element referenced | Nature |
|---|---|---|---|
| The prompt record (type, size, rating with `uncertain`, `expires_in`, `expiring`), the target marker, "no refusal message", "the HUD chooses whether to dim the button" | `design/gdd/pool-interaction-entry.md` | Core Rules 7 to 9, Visual/Audio, Game Feel, UI Requirements | Data dependency and ownership handoff |
| `mode`, the input context table, `transition_running`, `dt_used`, the entry-modal rule, the pause menu, HUD buttons | `design/gdd/scene-flow-transitions.md` | Core Rules 2, 3, 4, 7, 8, 13; F3; Interactions | State trigger and rule dependency (including the Error context) |
| `interact`, `menu(pause)`, HUD button behaviour (Core Rules 4 and 9), the joystick zone, the action button's size and hit area, the owner-keyed registry, the display state (`action_visible`, `last_device`) | `design/gdd/input-touch-controls.md` | Core Rules 1, 2, 4, 5, 9, 10; F3; F6; UI Requirements | Ownership handoff and interface |
| `coins()` and the change announcement; the coin text width | `design/gdd/inventory-currency.md` | Core Rules 1 and 13; Visual/Audio Requirements | Data dependency |
| `phase`, `phase_changed`, `PHASE_IDS`, "a sun and moon icon, not a digital time" | `design/gdd/world-clock.md` | Core Rules 3 and 4; UI Requirements | Data dependency |
| The game area, scale, CSS-to-internal conversion, the whole-pixel rule, the fisher's anchor (0.40) | `design/gdd/camera-portrait-viewport.md` | Core Rules 2, 3, 6, 7, 11; F1 | Data dependency |
| Rating tier names and badge colours, the four-tier set (V1), pool type and size names, colour never the only carrier | `design/gdd/fish-and-pool-data.md` | Rule 6 tier tables; Visual/Audio Requirements | Data dependency |
| `FLICKER_TIME` (10 s), the expiring state | `design/gdd/pool-spawner.md` | Core Rule 4 | Data dependency, through the record |
| The held-state indicator and the pause button in a duel | `design/gdd/fishing-duel.md` | UI Requirements; Open Questions 17 | Layout contract |
| `touch_min`, `coin_max`, `view_width`, `view_height` | `design/registry/entities.yaml` | Constants | Registry |
| The core loop step "check its difficulty rating" | `design/game-brief.md` | Core loop | Source |
| No engine reference for pixel-font import or `CanvasLayer` order | `docs/engine-reference/godot/modules/ui.md` | Whole file | Engine gap (NOT SOURCEABLE) |

## Acceptance Criteria

Drafted by `qa-lead` against Core Rules 1 to 14, the States, Formulas F1 to F5 (checks V1 to V10) and the Edge Cases (Lean mode: the only specialist review of this section). Its 8 gaps were fixed in the GDD before this list was written (whole pixels and half-pixel hit rectangles, the normative form of F3, the Input-owned constants, V9 against `LEVEL_DISPLAY_MAX`, the order of drawing and advancing in F4, non-finite values, the joystick on a context change, measurement of contrast, and V10).

**Conventions.** **[Unit]** is a headless gdUnit4 test with every collaborator injected and no scene; it is blocking. **[Integration]** uses the real collaborator (Pool Interaction, Scene Flow, Inventory, World Clock, Input). **[UI, manual]** is a retained screenshot or recording in `production/qa/evidence/` and is blocking. `qa.level` and `testing.strict` were not read for this draft: the project defaults apply (Logic and Integration blocking, UI screenshots blocking).

**Fixtures.** The test calls `step(dt)` with stubs; no real clock is read. **REC** is the prompt record. **SF** gives `mode`, context, `transition_running` and `dt_used`. **IN** gives the joystick state, the pressed state, `last_device` and a hit-rectangle registry spy. **INV** gives `coins()` and the change announcement. **CLK** gives `phase` and `phase_changed`. **LVL** gives `level` and `level_progress`. **CAM** gives W and the CSS-to-internal conversion. **LOG** is a log spy, **TR** a `tr()` stub that prefixes `T:`, **SPY** records every outgoing call. Constants are injected, never literals: `HUD_MARGIN` 4, `ICON` 16, `GLYPH_W` 6, `LINE_H` 8, `NAME_GLYPHS` 14, `PULSE_HALF` 0.25, `BTN_PULSE_PERIOD` 1.2, `PHASE_FLASH_TIME` 1.0, `COIN_FLASH_TIME` 0.4, `DIM_ALPHA` 0.45, `LEVEL_DISPLAY_MAX` 99, `touch_min` 48, `GAP_MIN` 8, `VIEW_W` 180, `VIEW_H` 320. Time steps are exact in binary (0.25, 0.125); where a value such as 0.55 is needed the test sets `ui_phase` directly.

**A. Time left text (F1)**

- **AC-01 [Unit]** Given the worked examples, then `time_text` is 240 → `4:00`, 125.2 → `2:06`, 10.0 → `0:10`, 10.2 → `0:11`, 0.01 → `0:01`, 599 → `9:59`, 600 → `10:00`.
- **AC-02 [Unit]** Given whole-second and minute boundaries, then 1.0 → `0:01`, 59.0 → `0:59`, 59.01 → `1:00`, 60 → `1:00`, 60.01 → `1:01`, and 0.0 → `0:00`.
- **AC-03 [Unit]** Given invalid or extreme input, then 0, −1, −0.0, NaN and −∞ give `0:00`; +∞, 1,000,000, 5999, 5999.5 and 5998.2 give `99:59`; 3599.5 gives `60:00`.
- **AC-04 [Unit]** Given `expires_in` = i/100 for i from 1000 down to 1 (computed by division, not by accumulating subtraction), then the text is never `0:00`, never increases, and changes only when `expires_in` crosses a whole second. A value of 10.000000000000002 gives `0:11` with `expiring` false.

**B. Number and text formats (F2)**

- **AC-05 [Unit]** Given coins 0, 999, 1000, 1234, 12345, 100000, 999999 and 1,500,000, then `coin_text` is `0`, `999`, `1,000`, `1,234`, `12,345`, `100,000`, `999,999` and `999,999`; the longest string is 7 glyphs, 42 px.
- **AC-06 [Unit]** Given coins −5, 12.9, 999999.9, NaN, +∞ and −∞, then the text is `0`, `12`, `999,999`, `0`, `0`, `0`; SPY shows no call on the Inventory.
- **AC-07 [Unit]** With the shipped `LEVEL_DISPLAY_MAX` 99, given level 12, 1, 98.7, 99, 100, 0.5, 0, −3 and NaN, then `level_text` is `Lv 12`, `Lv 1`, `Lv 98`, `Lv 99`, `Lv 99`, `Lv 1`, `Lv 1`, `Lv 1`, `Lv 1`. With `LEVEL_DISPLAY_MAX` injected as 999, level 1000 gives `Lv 999` (and V11 fails, AC-30).
- **AC-08 [Unit]** Given `XP_BAR_W` 52 and progress 0.5, 0.999, 0.9999, 1, 2, 0.001, 0, −0.2, then `xp_fill` is 26, 51, 51, 52, 52, 1, 0, 0. For none, NaN and +∞ no bar is drawn and the `Lv` text still is. A fill of 52 occurs only at progress of 1 or more.
- **AC-09 [Unit]** Given `truncate` with n = 14, then a 12-glyph "Moonlit pool" and a 14-glyph name are unchanged; a 15-glyph name and a 24-glyph name give their first 13 glyphs plus `…`; a name with multi-byte characters ("Étang très profond", 18 code points) is counted by code points. With n = 6, "Medium" is unchanged and "Enorme!" gives "Enorm…". With n = 1 a 2-glyph text gives `…`; with n = 0 or −1 the result is empty.

**C. Touch geometry (F3)**

- **AC-10 [Unit]** Given W = 390, then `hit_side` is 23 and `PITCH` is 27; slot 0's centre is (168, 12), rectangle x 156.5 to 179.5, y 0.5 to 23.5; slot 1's centre x is 141 (x 129.5 to 152.5), a 4 px gap, which is 8.67 CSS px.
- **AC-11 [Unit]** Given W = 300, then `hit_side` is 29 and `PITCH` is 34; slot 0 is shifted to (165.5, 14.5), rectangle x 151 to 180, y 0 to 29; slot 1 is x 117 to 146 (gap 5 px, 8.33 CSS px); slot 2 is x 83 to 112.
- **AC-12 [Unit]** Given W = 1200, then `hit_side` is 16 (the `max(ICON, 8)` floor) and `PITCH` is 18; slot 0 is x 160 to 176, y 4 to 20, identical to the icon, and not shifted.
- **AC-13 [Unit]** Given the float-noise guard, then W = 320 gives `hit_side` 27 (not 28), `PITCH` 32, rectangle x 153 to 180, y 0 to 27; W = 480 gives `hit_side` 18, `PITCH` 21, x 159 to 177, y 3 to 21; W = 360 gives 24 and 28. The normative form `ceil(touch_min × VIEW_W / W − EPS)` is exact at these widths; an injected raw value of 27.000000000000004 gives 27, and with `EPS` set to 0 it gives 28, which proves the guard is live.
- **AC-14 [Unit]** Given W of 0, −1, NaN, +∞ and −∞, then there is no layout: no rectangle is computed or registered, there is no division by zero or exception, and one log entry is written per fault kind.
- **AC-15 [Unit]** Given every integer W from 300 to 1200, then `hit_side` is 16 to 29 and `PITCH` is 18 to 34; each rectangle lies inside 180 × 320 and contains its icon; the side is at least 48 CSS px whenever `hit_side` exceeds `ICON`; adjacent slots are at least 8 CSS px apart.
- **AC-16 [Unit]** Given W = 298 and 297, then `hit_side` is 29 and 30 and slot 2's left edge is 83 and 80. Given W = 300 with `touch_min` 44 and 56, then `hit_side` is 27 and 34. The `touch_min` value is read from the registry, not hardcoded.
- **AC-63 [Unit]** Given W = 300 and 390, then the drawn icon of slot 1 has a whole-number left edge equal to `round_half_up(hit_c1.x − 8)` (W = 300: 131.5 − 8 = 123.5 → 124; W = 390: 141 − 8 = 133), slot 0's icon is at x 160 to 176, and every drawn element's position is a whole number; hit rectangles may have half-pixel edges.

**D. Pulses and flashes (F4)**

- **AC-17 [Unit]** Given `expiring` true, then `time_inverted` is false for 9.9 and 9.75 and true for 9.74, 9.7, 10.0, 0.1, 0 and NaN. Given `expiring` false, it is false for every value.
- **AC-18 [Unit]** Given `expires_in` held at 9.7 for 100 frames with any dt (including 0.1 and 0), then the output never changes. Given `expires_in` decreasing by 0.125 per step, then it toggles every two steps. With `PULSE_HALF` injected as 0.5, 9.9 gives false and 9.4 gives true.
- **AC-19 [Unit]** Given the button is Ready, then `ring_on` is true at `ui_phase` 0 and 0.55 and false at 0.6 and 0.65. From `ui_phase` 1.15 with dt 0.1, `ui_phase` wraps to about 0.05 and the ring is on. The ring is never on in Idle, Confirm, Hold or Hidden. With `BTN_PULSE_PERIOD` injected as 2.0 the ring is on at 0.95 and off at 1.0. `ui_phase` resets to 0 on each entry to Ready.
- **AC-20 [Unit]** Given dt of NaN, −0.016, −∞ and +∞, then dt counts as 0 (a value above `MAX_FRAME_DT` is clamped to it) and every pulse and flash holds its state. A valid dt of 0.1 advances exactly one step.
- **AC-21 [Unit]** Given a `phase_changed` event, then with dt 0.25 per frame the icon is inverted at elapsed 0 (even when dt is 0), normal at 0.25, inverted at 0.5, normal at 0.75, and finished at 1.0. A second `phase_changed` at elapsed 0.5 restarts the flash at 0. Nothing flashes on boot. Events set the elapsed times, the frame is drawn, then the elapsed times advance.
- **AC-22 [Unit]** Given a coin change, then the number is inverted for 0.4 s and normal from 0.4. A second change at 0.2 s does not restart it, so it still ends at 0.4. A change after it has finished restarts it. There is no flash at boot, and 2.5 flashes a second is the maximum rate.
- **AC-23 [Unit]** Given a coin change or `phase_changed` while the element is hidden (Disabled), then after 5 s hidden the flash starts, at full length, on the first drawn frame. A flash running when the element is hidden pauses and resumes with the same remaining time. A readout dimmed under an island modal counts as drawn.

**E. Layout and checks V1 to V10 (F5, rule 11)**

- **AC-24 [Unit]** Given the layout table, then each element matches the stated rectangle exactly (coin icon 4,2 8 × 8; clock 62 to 78 × 4 to 20; card 8,30 164 × 28; card lines at y 34 to 42 and 46 to 54). Every drawn position is a whole number and none lies outside 180 × 320.
- **AC-25 [Unit]** Given default constants, then V1 (56 against 62), V2 (98 against 130) and V3 (98 below 124 and 136 above 132) pass. `NAME_GLYPHS` 18 passes and 19 fails V2. `GLYPH_W` 7 fails V1 and V2. Each failure names its check id.
- **AC-26 [Unit]** Given V4, then it passes at W = 360 (slot 2 left 100), 300 (83) and 298 (83), and fails at 297 (80, only 2 px from the clock icon). It is not evaluated below `W_MIN` (see AC-31).
- **AC-27 [Unit]** Given V4 and V5 at W = 300, then `touch_min` 48 passes both (bottom 29, at most 30); 49 fails V4 but passes V5 (bottom 30); 51 fails V5 (bottom 31).
- **AC-28 [Unit]** Given V6 and V7, then V6 passes for all three slots at W = 300, 390 and 1200, and a rectangle forced outside the area or off its icon fails V6. For V7 the card bottom at 58 passes (128 − 58 = 70); a bottom of 68 passes (60) and 69 fails (59).
- **AC-29 [Unit]** Given V8 with an injected action-button rectangle and the zone [0, 0.5 W) × [0.4 H, H], then the pause rectangle passes at W = 300, 390 and 1200. A rectangle at x 0 to 60, y 120 to 150 fails. A rectangle whose left edge is exactly 0.5 W does not intersect the zone, and one at 0.5 W − 1 does. A rectangle overlapping the action button fails.
- **AC-30 [Unit]** Given V9, then `LEVEL_DISPLAY_MAX` 99 ends at 34, 999 at 40 and 99,999 at 52, all passing; 999,999 ends at 58 and fails; 9,999,999 ends at 64 and fails. Given V11, then 99 passes (34 + 4 = 38, not past the label's start at 38) and 999 fails (40 + 4 = 44 is past 38), so the shipped data (99) passes both.
- **AC-62 [Unit]** Given V10 and an injected layout, then a duel element that intersects `rect_0` (Duel context) or the action-button rectangle fails and names the check; a layout clear of both passes; in a Modal layout only the action-button rectangle is tested.
- **AC-64 [Unit]** Given `level` 30 and `level_progress` 1, then `level_text` is `Lv 30`, `xp_fill` is 52 and `max_label` is true; given `level` 29 and `level_progress` 0.9995, then `xp_fill` is 51 and `max_label` is false; given `level_progress` 1.0, 1.5 and 2 (any value of at least 1), then `max_label` is true and `xp_fill` is 52; given `level_progress` 0, 0.5 and 0.9999, then `max_label` is false; given `level_progress` none, NaN and infinity (no bar), then `max_label` is false. Given the level source is missing (stand-in), then no label is drawn. The label's rectangle is x 38 to 56, y 12 to 20 and does not intersect the level text (ends at 34 for `Lv 30`) or the clock icon (starts at 62).
- **AC-31 [Unit]** Given any failed check, then it is logged once with its id, the game continues and the HUD still draws. The validator runs at load and on every layout change. When W changes from 300 to 299, `hud_layout_narrow` is logged once and not again while W stays below 300 (250 is also silent); it re-arms after W returns to 300 or more. Where the pause rectangle overlaps the card, a touch there hits pause.

**F. Visibility, states and layers (rules 2 and 3; States)**

- **AC-32 [Unit]** Given Island and Overworld, then the readouts are shown at full alpha, the card is shown if and only if a record exists, and the joystick is shown if and only if Input is Active. The action button is Idle (no record) or Ready (record) with the interact glyph. The pause button is drawn and registered.
- **AC-33 [Unit]** Given Island and Modal, then the readouts are drawn at `DIM_ALPHA` 0.45 and intercept no touch; the card is hidden even when a record is supplied; the joystick is not drawn; the pause button is hidden and unregistered; the action button is Confirm (interact glyph, no ring, full alpha).
- **AC-34 [Unit]** Given Fishing and Duel, then readouts, card and joystick are hidden, the action button is Hold (hold glyph, pressed from IN) and the pause button is active and registered. Given Fishing and Modal, then everything is hidden except the action button in Confirm.
- **AC-35 [Unit]** Given Disabled (`transition_running` or Boot), then nothing is drawn, including the action button when `last_device` is `touch`; the registry holds 0 rectangles and the pause rectangle is removed on the frame the context changes. Given Error (BootError or TransitionError), then the readouts, card, joystick and pause button are not drawn, the HUD registers nothing, and the action button is drawn in Confirm when `action_visible` is true. A Disabled → Modal change gives Hidden → FishingModal with a frame log containing no Duel frame. Each (mode, context) pair maps to exactly one state, and the state changes on the same frame as `set_context`.
- **AC-36 [Unit]** Given the layer order, then it is world < HUD layer < modal screens < touch layer < transition wipe; the action button is above a modal; the wipe covers the HUD and the touch layer.

**G. Prompt card (rule 6)**

- **AC-37 [Unit]** Given REC with type "Moonlit pool", size "Large", tier hard (triangle, orange), `uncertain` true and `expires_in` 125.2, then the card is 164 × 28 at (8, 30); line 1 has the name from x 14 and "Large" right-aligned to 166; line 2 has a triangle chip at x 14, the word "Hard" from x 26 then ` ?`, the hourglass at x 124 and `2:06` right-aligned to 166.
- **AC-38 [Unit]** Given a record that appears, then the card is drawn on that frame at full alpha with no fade; on the first frame without a record zero card nodes exist; if the record is absent for one frame and then returns, the card is redrawn fresh; if the id changes, that frame draws the new pool in full and the pulse comes from the new `expires_in`. The action button moves Idle ↔ Ready on the same frame.
- **AC-39 [Unit]** Given the tiers, then easy is a green circle, medium a yellow square, hard an orange triangle and super_hard a red four-pointed star; the word is always drawn; the four shapes differ as pixel masks with colour ignored. The `?` is drawn if and only if `uncertain` is true and the rating exists. With no rating there is no chip, word or `?`, the card stays 164 × 28 and the time is still drawn.
- **AC-40 [Unit]** Given `expiring` true with `expires_in` 30, then the text is `0:30` and is inverted per F4; given `expiring` false with `expires_in` 5, then the text is `0:05` and is not inverted (the HUD trusts the flag). The card contains no refusal or "too hard" text and registers no rectangle.

**H. Real-device and screenshot evidence [UI, manual]**

- **AC-41 [UI, manual]** Given a build on a real phone (the narrowest available, W about 300 to 360 CSS px, plus one wider if available), when the tester holds it one-handed and plays the island for 5 minutes, then: all 6 × 8 px text is legible at normal reading distance (coins, `Lv`, card name, size, rating word, `?` and time), with 10 of 10 card values read aloud correctly; thumb presses on the action button and the pause button hit 10 of 10 each with no miss and no neighbour activated; the joystick starts reliably. Evidence: retained screenshots in `production/qa/evidence/` named `hud-phone-[device]-W[width]-[state].png`, with the device and measured W recorded. On failure, Open Questions 3's fallback (a larger font and a recheck of V1 to V3) is raised. (The 10-of-10 thresholds are proposed by `qa-lead` for the author to confirm.)
- **AC-42 [UI, manual]** Given a narrow (W about 300) and a wide (390 or more) game area, then retained screenshots show: the island with no prompt; a prompt for each of the four ratings (one with `?`); an expiring pool at 9.9 s (normal) and 9.7 s (inverted); and `0:00`.
- **AC-43 [UI, manual]** Given the status row, then screenshots at both widths show: the coin flash frame and a non-flash frame; the four clock phases (sun, half sun with rays, half sun without rays, crescent and star); `Lv 1` with no bar; a bar at progress 0.5; the level cap (`Lv 30`, a full bar and the `MAX` label with a 4 px gap after the level text); and the extremes `999,999` and `Lv 99` with no overlap of the clock icon.
- **AC-44 [UI, manual]** Given the touch layer, then screenshots show: the action button Idle, Ready (ring on and ring off), Confirm and Hold; Hidden (after a key press); the joystick Active; the island modal dimmed; and the HUD hidden during a wipe.
- **AC-45 [UI, manual]** Given the undimmed screenshots, then the text and plate contrast, computed from the drawn pixels by the WCAG relative-luminance formula, is at least 4.5 to 1 for each text element; a greyscale conversion of the four rating screenshots still distinguishes the four by shape and word. The dimmed state is recorded, not gated.
- **AC-46 [UI, manual]** Given a 60 fps recording of 10 s each of the expiring pulse, the Ready ring and a phase flash, then the time-text inversions are at most 2 per second, the ring has at most 1 on-phase per 1.2 s, and no element changes more than 3 times a second. A 10 s walk along the reach border (80 to 88 px) shows no card flicker.

**I. Action button, last device and joystick (rules 7, 8 and 10)**

- **AC-47 [Unit]** Given the state table, then Overworld with no record is Idle (alpha 0.45, interact glyph, no ring), Overworld with a record is Ready (alpha 1, ring), Modal and Error are Confirm, Duel is Hold (hold glyph) and Disabled is Hidden (not drawn). The position and diameter equal Input F6 converted to internal pixels (whole numbers) at W = 300 and 390, and do not move between states.
- **AC-48 [Unit]** Given `prompt_allowed` false and no record, then the button is Idle; after a return with the cooldown running it stays Idle and becomes Ready on the frame the record returns; it goes Ready → Idle the frame the record clears. The pressed look appears on the same frame IN reports pressed, in every state including Idle, and an Idle press causes no SPY call.
- **AC-49 [Unit]** Given Input's `action_visible`, then true shows the action button and false hides it, and the pause button stays; `last_device` `unknown` (start) and `touch` give true and `keyboard` gives false; a key press or a real mouse click gives `keyboard`, and a mouse event synthesised from a touch changes nothing; a later `touch` shows the button on that frame; a missing or garbage value counts as `unknown` (shown); a key and a touch on the same frame follow what Input publishes. The HUD registers no rectangle for the button.
- **AC-50 [Unit]** Given the joystick, then it is drawn if and only if Input is Active and the context is Overworld. With s = 2, a game-area position of 101 becomes internal 51 (50.5 rounded half up) and 99 becomes 50 (49.5); with an `origin` of (44, 20) the HUD still divides only by `s`, because the published position is already `client − origin`, so a base published at (120, 500) with s = 2.1667 is drawn at internal (55, 231) and not at ((120 − 44) / 2.1667, (500 − 20) / 2.1667). A finger at 3 times `JOY_RADIUS` (injected) puts the knob at exactly `JOY_RADIUS` along the same direction. An Active joystick keeps drawing after a key press until its touch ends, and is not drawn in the Modal, Duel or Disabled contexts. With two fingers, the joystick and the action button both draw with their own states.

**J. Pause button hit rectangle (rule 9)**

- **AC-51 [Unit]** Given Overworld or Duel, then the HUD's list (owner `hud`) holds exactly one entry, id `pause` with signal `menu_pause` and the F3 rectangle for the current W, set by one `set_buttons` call and not repeated on later frames; on the frame the context becomes Modal, Error or Disabled the HUD's list is empty (Input empties the registry), and the HUD registers again in the same frame it returns to Overworld or Duel. Slots 1 and 2, the readouts, the card and the clock icon never register a rectangle.
- **AC-52 [Unit]** Given W changes from 390 to 300, then in the same frame one `set_buttons` call replaces the HUD's list with the new rectangle (x 151 to 180, y 0 to 29); a touch already in progress keeps its ownership. Given CAM has published no game area, then nothing is drawn and 0 rectangles are registered until the first valid area arrives, and the HUD draws on that frame.

**K. Edge cases**

- **AC-53 [Unit]** Given an odd record, then: an unknown tier id gives a grey outlined square with the record's tier name, logged once; an empty tier name draws the tier id as the word, and if both are empty the badge is omitted; an unknown colour ("purple") gives a grey chip with shape and word intact, while "#ff8800" is accepted; an empty type or size name draws the id, and if both are empty the slot is blank; names over 14 and 6 glyphs are cut with `…`; with TR active, HUD-owned strings (`Lv`) pass through `tr()` once and pre-translated names are not translated again.
- **AC-54 [Unit]** Given a record whose `expires_in` is 0 or −1, then `0:00` is drawn inverted (`expiring` true); NaN gives `0:00` and +∞ gives `99:59`, with the card otherwise unchanged. Given a record while the context is Modal or Disabled, then the card is not drawn. In both cases one log entry is written per fault kind and none on later frames, and the log re-arms once the fault clears.
- **AC-55 [Unit]** Given the level source is missing, then `Lv 1` and no bar are shown with no log entry. Given `phase` = "twilight", then the clock icon is not drawn, the other readouts are, one log entry is written, and the icon returns on a valid phase.
- **AC-56 [Unit]** Given a 1000-frame scripted run through every state, then SPY shows no call to the Inventory, Scene Flow, Pool Interaction, World Clock, the Spawner or the save; the only outgoing calls are the registry add and remove. The save snapshot is identical with and without the HUD. No sound, tooltip, toast or tutorial node is created, and nothing is shown when Scene Flow refuses a press. A touch on the card, a readout or the clock icon is not handled by the HUD and reaches Input.

**L. Cross-system integration**

- **AC-57 [Integration]** Given real Pool Interaction, Spawner and Fish & Pool Data with pool M in reach, then the card shows the Data names and the rating; over the border sequence 79, 81, 79, 85, 82, 88, 86 (px of edge distance) the card is drawn on every frame; `expires_in` on the card falls with the Spawner's value, and the card is removed on the frame the pool is used, expires or is removed. When the rating fails (`not_ready`) the card shows no badge.
- **AC-58 [Integration]** Given real Scene Flow, then an accepted `enter_fishing` hides the HUD on that frame, before the wipe; the sequence goes Hidden → FishingModal (no Duel frame) → Duel → return; the HUD reappears when the context becomes Overworld at the end of the wipe-in, with the button Idle during the cooldown and then Ready. Opening a modal on the island removes the card that frame, dims the readouts and hides the pause button; on close the card returns only when a target is acquired again.
- **AC-59 [Integration]** Given the real Inventory, then a grant of 50 updates the number and flashes it for 0.4 s; a sale during a flash does not restart it; an announcement that leaves the total unchanged (`set_state`, a load, a new game) does not flash, and the first read after a load sets the value silently; a change during a transition flashes on the first drawn frame. Polling `coins()` each frame draws the same result as the announcement.
- **AC-60 [Integration]** Given the real World Clock advanced through dawn, day, dusk, night and dawn, then each phase shows its own icon shape and each `phase_changed` flashes; a second change within 1 s restarts the flash; a change while Disabled flashes on the next drawn frame; no digits are drawn and `hour` is never read.
- **AC-61 [Integration]** Given real Input and Scene Flow, then a touch down and up inside the pause rectangle publishes exactly one `menu(pause)`, Scene Flow opens the menu, and the HUD moves to IslandModal with the button hidden and unregistered that frame; the touch never starts the joystick or counts as `hold`, in both the Overworld and Duel contexts. Down inside and release outside publishes nothing, and the pressed look ends with the touch. A context change mid-touch publishes nothing and opens no second menu. A mouse click works.

**Test seams the implementation must expose.** Pure static functions in a `RefCounted` script: `format_time`, `format_coins`, `format_level`, `xp_fill` and `truncate` (F1, F2), and `hit_geometry(W, touch_min, constants)` returning the slot rectangles (F3). Pure pulse and flash functions with an injectable `ui_phase` and flash-elapsed state (F4). A layout validator that takes constants and W and returns the failed check ids (F5). A HUD controller `step(dt, inputs)` that returns a view model (visible elements, states, text and rectangles) separate from the Control nodes, so the same output can be drawn by the nodes and asserted headlessly. Injectable collaborators (REC, SF, IN with a registry interface, INV, CLK, LVL, CAM, LOG, TR) and all constants from a data file.

## Open Questions

No sprint or milestone dates exist yet, so targets are stated relative to the workflow.

| # | Question | Owner | Target |
|---|---|---|---|
| 1 | **Resolved 2026-11-17 (amendment X3).** At the level cap the bar is full and the word `MAX` is drawn beside the level text; Angler XP & Level publishes `level` and `level_progress` (1 at the cap). The HUD still uses the stand-in (level 1, no bar) until that Vertical Slice system is built | game-designer, systems-designer | Done |
| 2 | Which pixel font, and how is it imported in Godot 4.7 for crisp text at 180 × 320? The engine reference does not cover it (NOT SOURCEABLE) | art-director, godot-specialist | Art bible and the UI ADR |
| 3 | Are 6 × 8 px glyphs readable on the narrowest target phone (W about 300 CSS px: 10 × 13 CSS px per glyph)? The fallback is a larger font and a recheck of V1 to V3 | ux-designer | First phone playtest (AC-41) |
| 4 | The action button is drawn above the modal screens as the confirm button (Input rule 4, F6), so every modal layout must keep its rectangle clear. Is that right, or should a modal carry its own confirm control? | ux-designer, game-designer | `/ux-design` for the pause menu and the picker |
| 5 | Does a first-time player understand `?` in "Hard ?" without help? Options: a one-time hint, or a line in the lure picker | ux-designer, game-designer | First playtest |
| 6 | Keyboard players get no cue that E (or Enter) is the button; Input says no key hints in the MVP. Add a small key hint on the card when `last_device` is `keyboard`? | ux-designer | `/ux-design hud` |
| 7 | Verify the figures recalled here and not checked in this project: 4.5 to 1 text contrast, 3 flashes per second as the photosensitivity ceiling, the 48 px target (Input OQ8). `design/accessibility-requirements.md` does not exist yet | accessibility-specialist, ux-designer | Before the first HUD story |
| 8 | Is "button shown at start before any input" right for desktop players (they see a dim button until the first key press)? Touch cannot be detected reliably | ux-designer | Phone and desktop playtest |
| 9 | Is `M:SS` the quickest way to read the time left on a pool that lives 2 to 4 minutes, or would a shrinking bar read faster under pressure? | ux-designer | Playtest |
| 10 | The card (y 30 to 58, x 8 to 172) can cover a targeted pool to the north of the fisher (the fisher is held at y = 128, the reach is 5 tiles, a large pool is 40 px in radius). Measure how often; options are a semi-transparent plate, moving the card to the bottom when it overlaps the target, or a narrower card | ux-designer, level-designer | Phone playtest |
| 11 | **Resolved 2026-11-17:** Input now provides the display state, the owner-keyed registry and `menu(pause)` (its Core Rules 1 and 9), and the HUD adopted its names and units | lead-programmer, game-designer | Done |
| 12 | When the Bag and Fishdex screens exist (Vertical Slice), add the two buttons in the reserved slots and re-run checks V4 and V8 | ux-designer | Vertical Slice |
| 13 | HUD scene structure (one layer or several), prompt-record and announcement delivery (signal or read), hit-rectangle registry sharing, the test seams (a pure formatter for F1 to F3, a layout validator for F5) | lead-programmer | ADR in `/create-architecture` |
| 14 | A reduced-motion option (no pulses, no flashes) for players who want it | accessibility-specialist | After the MVP |
