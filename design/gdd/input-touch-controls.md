# Input & Touch Controls

> **Status**: In Review (the three blockers of the second 2026-11-17 /design-review are applied: an owner-keyed button registry, a `modal_kind` passed with the Modal context, and synthesised mouse events kept out of `last_device`; needs re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-29 (Error-context `nav`, amendments L2 and SS4 and the F6 example at W 300 applied from the approved UX specs)
> **Last Verified**: 2026-10-27
> **Implements Pillar**: None (no pillars file exists yet)

## Summary

Input & Touch Controls turns keyboard keys, touch gestures and mouse clicks into one device-independent input state: a movement vector, interact, back and menu presses, a keyboard up/down step for menus, a pick of one registered on-screen button, and the hold used to raise the fishing power bar. It exists so Fisher plays the same way one-handed in portrait on a phone (dynamic joystick, action button, hold anywhere) and on a desktop keyboard, without every other system carrying its own device code. The player only sees its on-screen joystick and action button; everything else is invisible when it works.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Camera & Portrait Viewport`

## Overview

Input & Touch Controls is the one layer that turns keyboard keys, touch gestures and mouse clicks into a single, device-independent input state that every other system reads. Raw device events never leave it. It publishes six signals: a two-axis movement vector, an *interact* press, a *back* press and menu presses, a *nav* step (up or down, for a keyboard player choosing between menu entries), a *pick* of one registered on-screen button (used by modal and error screens), and a *hold* signal that the fishing duel uses to raise the power bar. It also exposes a small read-only display state (the joystick, the action button's pressed state and the last-used device) that the HUD draws from.

The game is played one-handed in portrait on a phone and also with a keyboard on a desktop, with the same rules on both. Without one shared layer, each gameplay system would carry its own device branches, and each would have its own touch bugs. The player never notices this system when it works; they only see its on-screen parts, the virtual joystick and the action button (specified under UI Requirements). Implementation choices (the engine's action map versus the 4.7 `VirtualJoystick` node versus a custom control) are not decided here and become an ADR.

## Detailed Design

### Core Rules

**1. The published input state.** Once per physics frame this system publishes one read-only input state. Consumers read it and never read raw events. Constants named in capitals are defined in Formulas.

| Signal | Type | Meaning |
|---|---|---|
| `move` | 2D vector, each axis in [-1, 1], length ≤ 1 | Direction the player wants to walk |
| `interact` | one-frame press | Interact / confirm: enter a pool, accept in a picker, open a shop door |
| `back` | one-frame press | Back / cancel: leave a screen, close a menu |
| `menu` | one-frame press naming one of `inventory`, `fishdex`, `pause` | Open or close that screen |
| `hold` | boolean, true while active | The duel's raise-the-bar input |
| `nav` | one-frame press naming `up` or `down` | Move the highlight between entries of a menu, for a keyboard player (Modal, and Error when the screen has more than one button) |
| `pick` | one-frame press carrying the owner, button id and role | A tap or click on a registered screen button (Core Rule 9); the screen whose `owner` it names handles it |

The HUD also reads this **read-only display state**, which is not a signal and never drives gameplay: `joystick` (`active`, `base` and `finger` positions in game-area pixels), `action_pressed` (the action button is held), `action_visible` (whether the action button is drawn and live; false only when `last_device` is `keyboard` or the context is Disabled) and `last_device` (`keyboard`, `touch` or `unknown`; `unknown` until the first key, touch or mouse event, then the device of the most recent one, with the mouse counting as `keyboard`; a mouse event the engine synthesises from a touch is not a mouse event for this purpose and never changes it, so a phone stays `touch` after every tap). The HUD draws from it and owns the visuals; this system owns the values.

**The press-down read (amendment SS4, 2026-11-29).** A screen owner may also read `is_pressed(owner, id)` for one of its registered rectangles. It is a read, not a signal, and the signal set is unchanged. It is true from the physics frame in which a touch or a left click begins inside that rectangle (on the top layer, Core Rule 9) until that touch or click ends, is cancelled, or its position leaves the rectangle. It is false in every other case, including after a context change or when the entry is removed. The screen uses it to draw the pressed look on the press frame and to repeat a stepper while it stays true; this system does no repeating. Keyboard `interact` is a one-frame press and is not covered by this read.

A press is true for exactly one physics frame. A press that happens between two frames is latched and published on the next frame, so it is never lost. Several presses of the same signal between two frames coalesce into one. A latched press that has not yet been published is discarded if the context changes first.

**2. Contexts decide which signals are live.** The Scene Flow system sets the current context; this system only filters by it. Signals that are not live for the context read as zero / false.

| Context | Live signals |
|---|---|
| Overworld | `move`, `interact`, `back`, `menu` |
| Duel | `hold`, `back`, `menu` (pause only) |
| Modal (a menu, picker or result card is open, including the lure picker that opens on entry) | `interact` (as confirm), `back` (always closes the top modal), `menu` (only the open screen's own key, chosen by `modal_kind` below, also closes it; the other menu keys are ignored), `nav`, `pick` |
| Error (the BootError or TransitionError screen is shown) | `interact` (as confirm), `pick`, and `nav` when the top registry layer holds more than one entry (see below); no `back`, no `menu` |

**Error context: the highlight (amendment, 2026-11-29, from `design/ux/boot-error.md`).** When the screen registers more than one button, `nav` is live and the screen keeps a highlight (Core Rule 9). It starts on Retry, and on Cancel in the Start over confirm. It moves one button per press and does not wrap. `interact` presses the highlighted button. `back`, the menu keys and Esc stay dead. The HUD action button never follows the highlight: it always presses Retry on the main error screen and Cancel in the confirm, so a touch can never open the confirm or press Erase. A mouse never produces `interact` (Core Rule 5, unchanged). With one button, `nav` stays dead and `interact` presses it.
| Disabled (booting, and during scene transitions) | none |

**`set_context(context, modal_kind)`.** `modal_kind` is required with Modal and is one of `inventory`, `fishdex`, `pause` or `other` (the lure picker, the result card and any other screen); it is ignored with any other context. In Modal the only `menu` press that is live is the one matching `modal_kind` (I for `inventory`, F for `fishdex`, P for `pause`); with `other` no `menu` key is live, and `back` and the action button close such a screen. Setting the context to the one that is already active does nothing and does not clear held inputs; for Modal with a different `modal_kind` (a second modal opens over the first, or the top one closes and another is left) it only updates `modal_kind`, and clears neither held inputs nor the registry.

**3. Keyboard bindings.**

| Signal | Keys |
|---|---|
| `move` | W A S D or the arrow keys, any combination |
| `interact` | E or Enter |
| `back` | Esc |
| `hold` | Space |
| `menu` | I = inventory, F = Fishdex, P = pause |
| `nav` | In Modal, and in Error when the screen has more than one button: W or Up = `up`, S or Down = `down`. A, D, Left and Right give nothing there. Key repeat does not repeat the step: one press is one `nav`, like every other press |

Opposite keys cancel (A with D gives 0 on that axis). In Modal and Error, W and S pressed in the same frame cancel and publish no `nav`. Diagonals are normalised so the vector length never exceeds 1. Bindings use physical key positions, so WASD keeps its layout on keyboards that are not QWERTY.

**4. Touch bindings (dynamic joystick, hold anywhere).**
- **Joystick.** A touch that begins inside the joystick zone, while the context is Overworld, creates a joystick base at the touch point. A touch that begins outside the Overworld context never owns the joystick, even if the context changes while the finger is down. While the touch is held, `move` is the finger's offset from the base divided by JOY_RADIUS, clamped to length 1, with the dead zone removed and the remainder rescaled (Formulas F1). The base is not clamped to the screen edge, so there is no jump at touch-down, and JOY_RADIUS is fixed when the touch begins. Releasing the touch (or the system cancelling it) sets `move` to 0 and hides the joystick. Only the first touch that begins in the zone owns the joystick; extra touches in the zone are ignored until it ends.
- **Action button.** A fixed on-screen button at the bottom-right. **This system owns its geometry** (F6) and its hit area; the HUD only draws it, from the display state. It fires **on press**, not on release: pressing it publishes `interact` in the Overworld, Modal and Error contexts. In the Duel context a touch that begins on it counts as `hold` until that touch ends, even if the finger slides off the button. It never starts the joystick. Its hit area is live only while `action_visible` is true (Core Rule 1), so an invisible button never fires. The input that switches `last_device` (a touch after keyboard play, or a first mouse click) is hit-tested against the controls as they were drawn before the switch, so a hidden button never fires on the touch that reveals it, and a click that hides the button is still tested against it.
- **Hold anywhere.** In the Duel context, any touch that is down anywhere inside the game area (Core Rule 10) and was not claimed by a registered rectangle or the action button (Core Rule 11) sets `hold` while at least one such touch remains down.
- **HUD buttons** (bag, Fishdex, pause, back) are interface controls. The HUD registers each one as an entry of the registry (Core Rule 9, owner `hud`) whose `signal` is `menu_inventory`, `menu_fishdex`, `menu_pause` or `back`; this system has no other source of HUD rectangles. They consume their own touches: a touch that starts on one never starts a joystick and never counts as `hold`. They publish the matching `menu` or `back` press when the touch is released inside their hit area; releasing outside cancels it. If that signal is not live in the current context, the touch is still consumed and nothing is published.

**5. Mouse (desktop).** A mouse never moves the player and never triggers `interact`. In the Duel context, holding the left button counts as `hold`, exactly like a hold-anywhere touch. Clicking HUD buttons and registered screen buttons (Core Rule 9) works as for touch. Mouse input that the engine synthesises from a touch must also never produce `interact` or movement and never changes `last_device` (Core Rule 1), so a phone stays `touch` after every tap; it may only contribute to `hold`, which is an OR of sources, so that is harmless. A synthesised click inside a registered rectangle is the same press as the touch that caused it: it is suppressed, not coalesced, so it never publishes a second `pick`, `menu` or `back`, whether it arrives in the frame of the touch or in a later one. A real click on the action button's hit area is claimed by it (Core Rule 11): in the Duel it is `hold` while the left button is down, in every other context it is consumed and publishes nothing (never `interact`).

**6. Combining devices.** The keyboard overrides touch while its vector is non-zero; otherwise the touch vector is used (Formulas F5). The keyboard is digital, so its length is always 0 or 1. `hold` is true if any source is active.

**7. Focus loss releases everything.** When the browser tab or window loses focus, or the app is backgrounded, every held key and touch is treated as released: `move` is 0, `hold` is false and any pending presses are discarded. Nothing may stay stuck when the player returns.

**8. Publishes unquantised values.** `move` is analog. Whether the player moves at full speed or scales with the vector length, and how it snaps to 4 facings, is decided by the Player Character & Movement GDD, not here.

**9. Buttons (the registry).** Everything tappable that is not the action button is registered with this system: the HUD's buttons, and the buttons of screens (the lure picker, the result card, the pause menu, the BootError and TransitionError screens). This system does not draw them and does not know what they do beyond the signal an entry names. The registry is **owner-keyed**: each system that registers is an *owner* with a non-empty string name (`hud`, or a screen's own name) and keeps its own list; no call touches another owner's entries.
- **Registration.** `set_buttons(owner, list)` replaces that owner's entries and `clear_buttons(owner)` empties them. Each entry has an `id` that is non-empty and unique within its owner; a rectangle in internal pixels inside the 180 × 320 area, which this system scales into game-area pixels by `W / 180` (Core Rule 10) and tests half-open, `[x, x + w) × [y, y + h)`, like F3; a `signal` that is one of `pick` (the default), `back`, `menu_pause`, `menu_inventory` or `menu_fishdex`; and a `role` string (proposed: `confirm`, `close`, `item`) that is stored and handed back with a `pick` and never interpreted here. An entry with an empty or duplicate id, an unknown `signal` or a rectangle of zero area is rejected and logged; the rest of the list is still registered. A call with an empty `owner` is rejected whole and logged. The whole registry (every owner) is cleared on every change of context (Core Rule 2), but not on a change of `modal_kind`, so a screen that has closed can never receive a tap; each owner that still applies registers again after the change, in the same frame, and a screen left open under another one keeps its entries.
- **Layers: screens cover the HUD.** The owner `hud` is the base layer. Every other owner is a **screen** and sits above it. Screens are stacked in the order they went from no entries to some entries (the latest is on top) and keep their place until they clear. Only the **top layer** is live: the rectangles of the layers below it are not hit-tested, as if absent. So the pause button under a lure picker cannot be tapped, and when the top screen clears itself the layer below is live again with no new call. A screen owner may register only in Modal and Error; in any other context the call is rejected and logged (`owner_context`). When a layer stops being the top layer, a touch that began on one of its rectangles is cancelled.
- **Live in every context except Disabled.** In Disabled the registry is ignored and every touch is dropped. In the other four contexts a touch that begins inside a rectangle of the top layer is claimed by it (Core Rule 11) even when its signal is not live there: it is consumed and nothing is published. So a `pick` entry in Overworld or Duel cannot be tapped through, and a HUD `menu_inventory` entry in Duel publishes nothing.
- **What a tap publishes.** A touch (or a left mouse click, Core Rule 5) that begins inside a registered rectangle and ends inside the same rectangle publishes that entry's signal once, as a one-frame press (Core Rule 1): `pick(owner, id, role)` for `pick`, `back` for `back`, `menu(pause)`, `menu(inventory)` or `menu(fishdex)` for the three menu signals, each only if live in the current context (Core Rule 2). Releasing outside, or a system-cancelled touch, publishes nothing. A touch that begins in Modal or Error outside every live rectangle and outside the action button does nothing: it never starts the joystick and never counts as `hold`.
- **Overlap and rate.** Within the top layer, if rectangles overlap, the one listed last receives the touch. At most one `pick` is published per physics frame; if several complete in the same frame, the one listed last wins and the rest are discarded.
- **Sizes are the screen's job.** This system hit-tests exactly the rectangles it is given. Each screen registers hit areas of at least `TOUCH_MIN` with the gap F6 requires (the HUD's `hit_rect` formula); nothing here enlarges, moves or rejects a rectangle for its size.
- **Keys stay as they are.** The keyboard and the action button keep `interact` (confirm) and, in Modal only, `back` (close); `nav` (move the highlight, Core Rule 3) is live in Modal and, with more than one button, in Error (Core Rule 2). `pick` is an additional pointer route, so a keyboard player is never locked out by an empty registry; the owning screen must register at least one button so that a touch player is not either. This system does not track a highlighted entry: the screen keeps it, moves it on `nav` and applies it on `interact`, so a menu with several choices (Resume and Give up, the picker's rows) is fully reachable by keyboard. **Amendment L2 (2026-11-29):** this is how a keyboard player chooses a lure. In the lure picker `nav` moves the highlight one row per press, with no wrap and nothing at either end, and the rows are the whole nav order; Back and CAST are reached by touch, `back` or `interact`, and `interact` confirms the highlighted row.

**10. Pointer coordinates and the letterbox bars.** Touch and mouse positions arrive in client CSS pixels. This system converts each one to **game-area pixels** with `p = client − origin`, where `origin` is the game area's top-left corner from Camera & Portrait Viewport (it includes any safe-area inset and the letterbox bar). Every constant, zone and rectangle in this GDD is tested against `p`, and `p` is inside the game area when `0 ≤ p.x < W` and `0 ≤ p.y < H`. A touch or click whose **first** contact point is outside the game area (on a letterbox bar or in an inset) is ignored for its whole life: it never owns the joystick, never counts as `hold`, never starts or completes a `pick`, and never fires a button. The keyboard is unaffected. A touch that began inside and is dragged outside is not affected (Core Rule 4).

**11. Who gets a touch (hit-test order).** A touch is hit-tested once, at its first contact point, and whatever claims it keeps it until it ends. The order is: (1) the topmost rectangle of the top registry layer (Core Rule 9); (2) the action button's hit area; (3) the joystick zone, in Overworld only (F3); (4) hold-anywhere, in Duel only. A touch is claimed by the first match and produces only what that claimant defines, so one touch never yields both `interact` and a `pick`. A registered rectangle that overlaps the action button's hit area is a layout error: this system logs `hit_overlap` once per registry change, and the registered rectangle wins. The same order applies to a left mouse click, except that the joystick (3) does not exist for the mouse.

### States and Transitions

**Input context** (set by Scene Flow & Transitions):

Scene Flow & Transitions owns these triggers; the table below must stay in step with its context table, and nothing on the island is reloaded by a duel.

| From | To | Trigger |
|---|---|---|
| Overworld | Modal | A menu (inventory, Fishdex, pause) opens on the island |
| Modal | Overworld | The last open modal closes on the island |
| Overworld | Disabled | The transition to the fishing scene starts |
| Disabled | Modal | The transition ends and the lure picker opens |
| Disabled | Duel | The transition ends and the fishing scene opens straight into the duel (Scene Flow decides when) |
| Modal | Duel | The lure is confirmed and the picker closes |
| Duel | Modal | The result card or the pause menu opens |
| Modal | Duel | The pause menu closes during a duel (Resume) |
| Modal | Modal | A second modal opens over the first, or the top one closes and another remains: `set_context(Modal, modal_kind)` only updates `modal_kind`; held inputs and registrations are kept (Core Rule 2) |
| Modal | Disabled | The transition back to the island starts (picker cancelled, Give up, result card dismissed) |
| Disabled | Overworld | The island scene is ready |
| Disabled | Error | Boot or a scene switch fails (BootError, TransitionError) |
| Error | Disabled | Retry is chosen and the game restarts from Boot |

On every change of context (not of `modal_kind`) all held inputs are cleared and the whole button registry is emptied, so a hold or a pending pick that began in one context cannot leak into the next.

**Joystick:**

| State | Enters when | Leaves when |
|---|---|---|
| Idle | Start, or the owning touch ends or is cancelled | A touch begins inside the joystick zone and the context is Overworld |
| Active | A touch begins inside the zone | The owning touch ends, is cancelled, the context changes, or focus is lost |

**Hold:** Up → Down when a hold source becomes active in the Duel context; Down → Up when all sources are released, the context changes, or focus is lost.

### Interactions with Other Systems

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Player Character & Movement | Reads from this system | `move` each physics frame in the Overworld context | This system defines the signal |
| Fishing Duel | Reads from this system | `hold` and `back` in the Duel context | This system defines the signal |
| Scene Flow & Transitions | Calls this system | Sets the input context with `set_context(context, modal_kind)` (Overworld, Duel, Modal, Error or Disabled; `modal_kind` with Modal) | This system exposes `set_context` |
| Pool Interaction & Entry | Reads from this system | `interact` press in the Overworld context | This system defines the signal |
| Lure Picker & Catch Result, Inventory & Equipment Screen, Shop & Fishdex Screens, the pause menu and the error screens | Read from and call this system | `interact` as confirm, `back` as cancel, `menu` to close, `nav` to move the highlight and `pick(owner, id, role)` in the Modal context (`interact`, `pick` and, with more than one button, `nav` in Error); they call `set_buttons(owner, list)` and `clear_buttons(owner)` as screen owners | This system defines the signals and the registry |
| HUD & Interaction Prompt | Calls this system / reads its display state | The HUD registers every HUD button (pause, bag, Fishdex, and back if it has one) as owner `hud`, each with a `signal` of `menu_pause`, `menu_inventory`, `menu_fishdex` or `back`, and re-registers after each context change (it replaces its own list whenever its buttons change, which cancels only its own touches in flight); it reads the display state (`joystick`, `action_pressed`, `action_visible`, `last_device`) to draw the joystick and the action button, whose geometry and hit area this system owns | The HUD owns the visuals, this system owns the signals, the registry, the display state and the action button's geometry |
| Camera & Portrait Viewport | Read by this system | The game area's `origin`, width `W` and height `H`; the safe-area inset is already outside the game area, so this system never reads it | Camera defines them |

The GDDs of Scene Flow, Player, Pool Interaction, Fishing Duel, HUD and Lure Picker now exist, but the interface changes of the 2026-11-17 revisions (the owner-keyed registry with its `signal` field, `pick`, `nav`, the display state, `modal_kind`, the Error context, the Camera-supplied `origin`, `W` and `H`) need matching amendments there, so those interfaces stay **provisional** until applied. The Inventory & Equipment Screen and Shop & Fishdex Screens have no GDD yet.

## Formulas

**Units.** `W` and `H` are the width and height of the rendered 9:16 game area in CSS pixels. On desktop that is the letterboxed game area, not the browser window, and `H = W * 16 / 9`. Every pixel value below is a CSS pixel, and every position `p`, base and finger below is in **game-area pixels**, `p = client − origin` (Core Rule 10), so the game area is `[0, W) × [0, H)`. The game renders internally at 180×320, so one internal pixel is `W/180` CSS pixels (about 2.17 at W = 390). Input logic stays in CSS pixels; only drawn sprites snap to internal pixels. `W`, `H` and `origin` (the position of the game area) come from Camera & Portrait Viewport, which already excludes any device safe-area inset from the game area, so no formula here adds or reads an inset. The engine can report touch coordinates in canvas or device pixels, so the implementation must convert to CSS pixels before applying any constant here. Fractions of `W` and `H` are unaffected. Screen y grows downward, so "up" is -1.

> Constants marked `data file` are tuning knobs and live in external config, never hardcoded.

### F1. Joystick vector (dynamic base, dead zone, rescaled)

The joystick_vector formula is defined as:

`d = touch_pos − base_pos` · `m = clamp(|d| / JOY_RADIUS, 0, 1)` · `s = 0 if m ≤ DEAD_ZONE, else (m − DEAD_ZONE) / (1 − DEAD_ZONE)` · `move_touch = (d / |d|) · s` (and `(0, 0)` when `|d| = 0`)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| base_pos | vec2 (px) | inside the game area | calculated | Where the owning touch went down; fixed for the touch's life |
| touch_pos | vec2 (px) | any | calculated | Current finger position; may lie beyond JOY_RADIUS or outside the zone |
| d, \|d\| | vec2, float (px) | length 0 to unbounded | calculated | Finger offset from the base and its length |
| JOY_RADIUS | float (px) | JOY_RADIUS_MIN–JOY_RADIUS_MAX (48–96 at the defaults) | calculated (F2) | Full-deflection radius, fixed at touch-down |
| DEAD_ZONE | float | 0.08–0.25 (default 0.15) | data file | Fraction of the radius that reads as zero |
| m | float | 0–1 | calculated | Clamped raw deflection |
| s | float | 0–1 | calculated | Rescaled magnitude |
| move_touch | vec2 | length 0–1 | calculated | Joystick contribution to `move` |

**Output Range:** `|move_touch|` is 0 for `|d| ≤ DEAD_ZONE · JOY_RADIUS` and exactly 1 for `|d| ≥ JOY_RADIUS`; it is continuous across both edges and strictly increasing between them. Beyond JOY_RADIUS the magnitude stays 1, the direction keeps following the finger, and the base does not move. The only discontinuity is release, which gives 0 by design. At touch-down `d = 0`, so there is no initial jump.
**Example:** W = 390, so JOY_RADIUS = 70 and the dead zone is 10.5 px. Offset (35, −35): |d| = 49.5, m = 0.707, s = (0.707 − 0.15) / 0.85 = 0.655, move = (0.463, −0.463). Offset (6, 3): m = 0.096, so move = (0, 0). Offset (140, 0): m clamps to 1, so move = (1, 0).

### F2. JOY_RADIUS from display width

The joy_radius formula is defined as:

`JOY_RADIUS = clamp(round(JOY_RADIUS_FRAC · W), JOY_RADIUS_MIN, JOY_RADIUS_MAX)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| W | int (px) | about 300–1200 | calculated | Game-area width |
| JOY_RADIUS_FRAC | float | 0.14–0.24 (default 0.18) | data file | Radius as a fraction of W |
| JOY_RADIUS_MIN | int (px) | 40–56 (default 48) | data file | Floor, so the stick stays usable on small screens |
| JOY_RADIUS_MAX | int (px) | 80–120 (default 96) | data file | Ceiling, so a desktop window does not need a huge drag |
| JOY_RADIUS | int (px) | JOY_RADIUS_MIN–JOY_RADIUS_MAX | calculated | Radius used in F1 |

**Output Range:** 48 to 96 at the defaults. Because the product is rounded before the clamp, the result is 48 up to W = 269 and 49 at W = 270, and it is 95 at W = 530 and 96 from W = 531.
**Example:** W = 360 gives 65; W = 390 gives 70; W = 430 gives 77; W = 540 gives 97 and clamps to 96. At 70 px the radius is roughly 11 mm on a phone at about 6 px/mm. That figure is an estimate and is not verified.

### F3. Joystick zone bounds

The joystick_zone formula is defined as:

`in_zone(p) = (0 ≤ p.x < ZONE_X_MAX · W) and (ZONE_Y_MIN · H ≤ p.y < H) and not on_ui_button(p)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| p | vec2 (px) | `[0, W) × [0, H)`, game-area pixels | calculated | Position where the touch went down (`client − origin`, Core Rule 10); a touch that begins outside the game area never reaches this test |
| ZONE_X_MAX | float | 0.40–0.60 (default 0.50) | data file | Right edge of the zone as a fraction of W |
| ZONE_Y_MIN | float | 0.30–0.55 (default 0.40) | data file | Top edge of the zone as a fraction of H |
| on_ui_button(p) | bool | n/a | calculated | True if p is inside a registered rectangle or the action button's hit area; they win (Core Rule 11) |
| in_zone | bool | n/a | calculated | Whether a joystick may be spawned here |

**Output Range:** Boolean. At the defaults the zone is `[0, 0.5W) × [0.4H, H]`, about 30% of the screen.
**Example:** W = 390, H = 693, so the zone is x < 195 and y ≥ 277. A touch at (120, 500) is in the zone. (250, 500) is not, because that is the right half where the action button lives. (120, 200) is not, because that is the upper world and HUD area. The zone is tested only at touch-down; dragging out of the zone does not release the joystick.

### F4. Keyboard vector (normalised diagonals)

The keyboard_vector formula is defined as:

`kx = (D or Right ? 1 : 0) − (A or Left ? 1 : 0)` · `ky = (S or Down ? 1 : 0) − (W or Up ? 1 : 0)` · `v = (kx, ky)` · `move_kb = v / max(1, |v|)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| D/Right, A/Left, S/Down, W/Up | bool | {0, 1} | calculated | Each direction is the OR of its WASD and arrow key, so W + Up counts as one "up" |
| kx, ky | int | {−1, 0, 1} | calculated | Per-axis net direction; opposite keys cancel to 0 |
| v | vec2 | length 0, 1 or √2 | calculated | Raw keyboard direction |
| move_kb | vec2 | length 0 or 1 | calculated | Keyboard contribution to `move` |

**Output Range:** `|move_kb|` is 0 or 1. Each axis is one of −1, −0.7071, 0, 0.7071, 1. The keyboard is digital, so there is no ramp; speed scaling belongs to the Player Character & Movement GDD.
**Example:** D + W gives v = (1, −1), |v| = 1.414, move_kb = (0.707, −0.707). A + D + W gives kx = 0, so move_kb = (0, −1). A + D alone gives (0, 0).

### F5. Keyboard / touch arbitration and hold

The published_input formula is defined as:

`move = move_kb if |move_kb| > 0, else move_touch` · `hold = key_hold or action_btn_held or any_hold_anywhere_touch or mouse_left_held` (each source is zero unless its context is live)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| move_kb | vec2 | length 0 or 1 | calculated (F4) | Keyboard vector |
| move_touch | vec2 | length 0–1 | calculated (F1) | Touch vector |
| move | vec2 | length 0–1 | calculated | Published value |
| hold | bool | n/a | calculated | Published level signal; true if any source is active in a context where `hold` is live |

**Output Range:** `|move|` is in [0, 1]. `hold` is boolean.
**Example:** Touch gives (0.46, −0.46) and the player also holds D, so the keyboard overrides and move = (1, 0). With no keys held, move = (0.46, −0.46). With A + D cancelled, `|move_kb| = 0`, so touch is used.

### F6. Action button and minimum touch targets

The action_button formulas are defined as:

`BTN_DIAM = clamp(round(BTN_FRAC · W), BTN_MIN, BTN_MAX)` · `BTN_CENTER = (W − BTN_MARGIN − BTN_DIAM/2, H − BTN_MARGIN − BTN_DIAM/2)` (the game area already excludes any device safe-area inset, so none is added here) · `BTN_HIT = max(BTN_DIAM + 2 · BTN_HIT_PAD, TOUCH_MIN)` · `HUD_HIT = max(visual_diam, TOUCH_MIN)`, with at least 8 px between adjacent targets

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| BTN_FRAC | float | 0.15–0.24 (default 0.19) | data file | Button diameter as a fraction of W |
| BTN_MIN / BTN_MAX | int (px) | 64 / 96 | data file | Diameter clamps |
| BTN_MARGIN | int (px) | 12–24 (default 16) | data file | Gap from the screen edges |
| BTN_HIT_PAD | int (px) | 0–12 (default 8) | data file | Extra invisible hit radius; the button is held through a duel |
| TOUCH_MIN | int (px) | 44–56 (default 48) | data file | Smallest allowed hit area for any control |
| visual_diam | int (px) | 24–96 | data file | Drawn size of a HUD button |
| BTN_DIAM, BTN_HIT, HUD_HIT | int (px) | BTN_DIAM 64–96; HUD_HIT ≥ 48 | calculated | Resulting sizes |

**Output Range:** BTN_DIAM is 64 to 96. BTN_HIT is 80 to 112 at the defaults. Every HUD hit area is at least TOUCH_MIN. The action button's hit area is the square of side BTN_HIT centred on BTN_CENTER, tested half-open like every rectangle (Core Rule 9).
**Example:** W = 390 gives BTN_DIAM = 74 (about 34 internal px), BTN_HIT = 90 and a center at (337, 640). A pixel-art HUD bag icon drawn 32 px wide gets HUD_HIT = 48. W = 540 gives round(102.6) = 103, which clamps to 96. W = 300 (H = 16/9 · 300 = 533.33) gives round(57) = 57, which clamps up to BTN_DIAM = 64 (about 38 internal px, at scale 300/180), BTN_HIT = max(64 + 16, 48) = 80 and a center at (252, 485) CSS px, which is (151, 291) internal. The hit square is 80 CSS px (48 internal) wide: about x 127 to 175 and y 267 to 315 internal.
**Unverified guidance:** the 48 px minimum follows common mobile guidance of about 44 pt (Apple) and 48 dp (Material Design). These figures are recalled, not verified in this project; treat them as UNVERIFIED until checked. The action button is sized about 1.5 times the minimum because it is held through a whole duel.

## Edge Cases

Each entry names the exact condition and its resolution.

**Held inputs and contexts**
- **If a key or touch is held across a context change** (for example W is held when the result card closes): it is ignored until it is released and pressed again. All held inputs are cleared on every context change, so nothing carries over.
- **If the pause menu is opened during a duel while `hold` is active**: the context becomes Modal, `hold` is cleared, and after the menu closes `hold` stays false until the player releases and presses again. The duel's own clock behaviour while paused is defined by the Fishing Duel and Scene Flow GDDs.
- **If a press occurs while the context is Disabled**: it is discarded; it is neither published nor latched for later.
- **If the window or tab loses focus, or the app is backgrounded, with inputs held**: everything is released, pending presses are discarded, and a mouse button held when the pointer leaves the page is treated as released.

**Touch**
- **If a second touch begins inside the joystick zone while another touch owns the joystick**: the second touch is ignored. If the owner then ends while the second is still down, the second does not take over; the player must lift and touch again.
- **If the owning touch drags out of the zone, or over a HUD button**: it remains the joystick, and the HUD button is not triggered. The zone is tested only at touch-down.
- **If a touch begins on a HUD button and then drags away**: it never becomes the joystick or a `hold`, and the button does not fire when the finger is released outside its hit area.
- **If a touch begins on the action button and then drags away**: it has already fired on press (Overworld, Modal); it never becomes the joystick, and in the Duel context it stays a `hold` until the touch ends.
- **If the system cancels a touch** (a notification pull-down or a system gesture): it is treated as a release.
- **If the display is resized or rotated while the joystick is active**: the active touch keeps the JOY_RADIUS it started with; the zone, radius and button sizes are recomputed from the new W and H for the next touch. The game area stays 9:16 and letterboxed.
- **If a touch begins in the Duel context anywhere outside a HUD button**: `hold` becomes true. The joystick is not available in the Duel context.
- **If the action button and a hold-anywhere touch are both down in a duel**: `hold` is true; it stays true until both are released.

**Screen buttons**
- **If a touch begins on a registered rectangle and the context changes before it ends**: the touch is dropped and no `pick` is published on release; the registry was already cleared by the context change.
- **If `set_buttons(owner, …)` or `clear_buttons(owner)` removes or changes a rectangle that a touch is down on**: that touch's pending press is cancelled; it must end and a new one begin. A touch down on a rectangle that is unchanged in the new list, or on another owner's rectangle, is not affected.
- **If a touch begins in Modal or Error outside every rectangle**: nothing happens; it never becomes the joystick or a `hold`.
- **If the registry is empty in Modal or Error**: no `pick` can occur; keyboard `interact` and `back` (Modal) still work and the action button still publishes `interact`.
- **If two picks complete in the same frame**: one is published (the one listed last), the other is discarded.
- **If a left mouse click lands inside a registered rectangle in Overworld or Duel**: the rectangle claims it (Core Rule 11). A `pick` entry publishes nothing there (`pick` is not live), and the click does not count as `hold`; a HUD entry (for example `menu_pause` in the Duel) publishes its signal on release inside.
- **If the HUD and a screen are both registered** (a screen opens over the island): only the screen is live; a tap on the HUD's pause button publishes nothing, and a touch that was down on a HUD button when the screen registered is cancelled. When the screen clears itself the HUD is live again with no new call.
- **If a second screen opens over the first** (the context stays Modal and `modal_kind` may change): the first keeps its entries but is not live; when the second clears, the first is live again without registering.
- **If a screen owner calls `set_buttons` in Overworld or Duel**: the call is rejected and logged (`owner_context`); nothing is registered. **If the `owner` is empty**: the whole call is rejected and logged.

**Pointer frame and navigation**
- **If a touch or click begins on a letterbox bar or in a safe-area inset** (outside `[0, W) × [0, H)`): it is ignored for its whole life, including in the Duel; it does not count as `hold` (Core Rule 10).
- **If a touch begins inside the game area and is dragged out onto a bar**: it keeps whatever claimed it (the joystick, `hold`, or a pending `pick` that is cancelled on release outside the rectangle).
- **If the touch that first switches `last_device` from `keyboard` to `touch` lands on the invisible action button's spot**: it does not fire the button (Core Rule 4); it is hit-tested against the controls as drawn.
- **If a registered rectangle overlaps the action button's hit area**: the registered rectangle claims the touch, `hit_overlap` is logged once per registry change, and no `interact` is published for that touch (Core Rule 11).
- **If W and S (or Up and Down) are pressed in the same frame in Modal**: no `nav` is published. If a different `nav` direction is pressed in a later frame, that one is published.
- **If A, D, Left or Right is pressed in Modal**: nothing is published; there is no horizontal navigation.
- **If a key is held when a modal opens**: it is cleared with all held inputs, so a held W does not produce `nav` until it is released and pressed again (AC-07).
- **If I, F or P is pressed in Modal and does not match `modal_kind`** (for example F with the inventory open, or any of the three with `other`): nothing is published.
- **If the mouse clicks the action button's hit area outside the Duel**: the click is claimed and consumed, nothing is published, and `last_device` becomes `keyboard` after the click was hit-tested against the button as drawn. In the Duel it is `hold` while the left button is down.
- **If the engine synthesises a mouse event from a touch**: it never changes `last_device` (a phone stays `touch`), and it is suppressed as a press, so one tap yields one press, not two.

**Presses**
- **If a hold begins and ends between two physics frames** (a very short tap): `hold` is published true for exactly one frame, so a quick tap is never lost.
- **If `interact` is triggered by E, Enter and the action button in the same frame**: one `interact` press is published, not several.
- **If two different `menu` presses occur in the same frame** (for example I and F): one is published, with priority pause, then inventory, then Fishdex; the others are discarded.
- **If `back` is pressed in a context where nothing can go back**: it is still published; the consumer ignores it. This system does not interpret it.

**Keyboard and devices**
- **If opposite keys are held** (A and D, or W and S): that axis is 0. If a perpendicular key is also held, movement continues on the other axis.
- **If the keyboard cannot report three or more simultaneous keys** (key ghosting): the extra key is lost; no workaround is attempted.
- **If a gamepad is connected, or the mouse's right or middle button is used**: they are ignored. Gamepad support is not planned.
- **If keyboard and touch both supply `move`**: the keyboard overrides while any direction key is net-held, per Formulas F5.

**Browser behaviour (NOT SOURCEABLE from `docs/engine-reference/godot/`; see Open Questions)**
- **If the browser scrolls, zooms, or navigates on Space, the arrow keys, Esc, a two-finger pinch, an edge swipe or pull-to-refresh**: this must not be allowed to interrupt play. How the web export prevents each is not documented in the engine reference and must be verified on a real phone and a desktop browser before this system is accepted.

## Dependencies

**Upstream: Camera & Portrait Viewport (Hard, data only: the game area's `origin`, `W` and `H`, read each frame; the safe-area inset is already outside the game area and is not read) and the engine's input layer (the input action map, touch and mouse events, and Control nodes).** Both are Core in the systems index and Camera reads nothing from Input, so the edge adds no cycle (Open Question 14). The 4.7 `VirtualJoystick` node is a candidate implementation only: the engine reference documents its three modes (Fixed, Dynamic, Following) and nothing else, so its API is **not sourced** and no rule here relies on it.

**Downstream: nine systems depend on this one.** All are hard dependencies unless marked soft; a hard dependency means the consumer cannot function without the signal.

| System | Nature | Data interface | GDD status |
|---|---|---|---|
| Player Character & Movement | Hard | Reads `move` in the Overworld context every physics frame | GDD exists |
| Fishing Duel | Hard | Reads `hold` and `back` in the Duel context | GDD exists |
| Scene Flow & Transitions | Hard | Calls `set_context(context, modal_kind)` on every scene or modal change, including a change of `modal_kind` and the Error context; owns its own error and pause screens, which register buttons and read `nav` to choose between Resume and Give up | GDD exists (Error context, `modal_kind`, registry calls and `nav` need an amendment) |
| Pool Interaction & Entry | Hard | Reads `interact` in the Overworld context | GDD exists |
| HUD & Interaction Prompt | Hard | Registers every HUD button in the registry as owner `hud` with a `signal` (`menu_pause`, `menu_inventory`, `menu_fishdex`, `back`) and draws the joystick and action button from the read-only display state (`joystick`, `action_pressed`, `action_visible`, `last_device`) | GDD exists (registry-with-`signal` and display-state amendment needed) |
| Lure Picker & Catch Result | Hard | Reads `interact` (confirm), `back` (cancel), `nav` and `pick` in the Modal context; registers its rows and buttons as a screen owner | GDD exists (registry and `nav` amendments needed; its L1 asked for role-to-signal mapping, which here is the `signal` field and not `role`) |
| Inventory & Equipment Screen | Hard | Reads `back`, `menu`, `nav` and `pick` in the Modal context; registers its buttons | Not designed |
| Shop & Fishdex Screens | Hard | Reads `back`, `menu`, `nav` and `pick` in the Modal context; registers its buttons | Not designed |
| Shop (door interaction) | Soft | Entering the shop is an `interact` at the shop door; which system owns door interaction is unresolved (see Open Questions) | Not designed |

**Systems index.** `design/gdd/systems-index.md` lists this system as a dependency of rows 2, 3, 8, 9, 21, 22, 23 and 24 (Scene Flow, Player, Pool Interaction, Fishing Duel, HUD, Lure Picker and the two screens). Shop (row 19) does not list it yet; that soft edge can wait until the Shop GDD exists. The interface changes of the 2026-11-17 revisions (the owner-keyed registry with its `signal` field and `pick`, `nav`, the display state, `modal_kind`, the Error context, the Camera-supplied `origin`, `W` and `H`) need matching amendments in Scene Flow, HUD, Lure Picker and Camera, so they are **provisional** until applied.

## Visual/Audio Requirements

*`art-director` not consulted — Lean mode. Review manually before production.*

- **Joystick.** Drawn only while a touch owns it: a base ring of diameter `2 · JOY_RADIUS` centred on the touch-down point, and a knob that follows the finger clamped to the ring. Both are semi-transparent so the island stays visible underneath. Nothing is drawn while the joystick is idle.
- **Action button.** A circle of diameter `BTN_DIAM` at the bottom-right. It has a normal and a pressed state, and the pressed state appears on the same frame as the press. The glyph changes with the context: an interact glyph in the Overworld and Modal contexts, a hold (reel) glyph in the Duel context.
- **Context.** The joystick is never drawn outside the Overworld context. The action button is drawn in Overworld, Duel, Modal and Error contexts and hidden in Disabled, and also while the last device is `keyboard` (`action_visible`, Core Rule 1).
- **Style.** Code-drawn placeholder shapes for the MVP, consistent with the rest of the placeholder art; the final look comes with the art pass.
- **Audio.** None required; audio is out of scope for the MVP. A button-tap sound is a later, optional addition.

## Game Feel

- **Latency.** No more than one physics frame passes between an input event and the frame that publishes it; nothing is debounced or smoothed.
- **Joystick.** It appears on the touch-down frame with no animation delay, the knob follows the finger with no smoothing, and release returns `move` to zero on that frame. The dead zone (default 0.15) exists only to stop drift and jitter; it is rescaled so there is no visible step at its edge.
- **Hold.** The power bar responds on the same frame the hold begins or ends. A very short tap is published for one frame and is never swallowed.
- **Pressed feedback.** The action button and HUD buttons show their pressed state on the press frame.
- **Tunable feel.** The knobs that shape feel are DEAD_ZONE, JOY_RADIUS_FRAC, the joystick zone bounds and BTN_FRAC (Formulas). Haptic feedback is out of scope for the MVP.
- **Reference.** Responsiveness is judged on a real phone, not only a desktop browser (AC-45).

## UI Requirements

- **On-screen controls.** A dynamic joystick (no visible fixed element until touched) and an action button at the bottom-right sized per Formulas F6 (the game area already excludes the device safe-area inset).
- **HUD buttons.** Bag (inventory), Fishdex and pause at the top-right, and back at the top-left (proposed here; the HUD GDD's amendment H1(d) leaves a HUD back button out of the MVP, in which case touch `back` is a registered `close` button on each screen, Core Rule 9). Each has a hit area of at least `TOUCH_MIN` (48 px by default) with at least 8 px between adjacent targets. No HUD button may fall inside the joystick zone (the left half of the screen, lower 60%); the proposed placement above satisfies this.
- **Context behaviour.** The joystick exists only in the Overworld context. The action button changes glyph per context (see Visual/Audio). Hold-anywhere has no dedicated indicator; the power bar in the duel is the feedback.
- **Visibility of touch controls.** The action button is shown (and its hit area live) when `action_visible` is true: `last_device` is `touch` or `unknown` and the context is not Disabled. It is hidden when the last device is `keyboard` (the mouse counts as keyboard). Before any input the device is `unknown` and the button is shown, so a touch phone sees it on first load and a desktop player sees it until the first key or click; whether to hide it on a desktop from the start is Open Question 5.
- **Keyboard players.** No on-screen key hints in the MVP.

> **📌 UX Flag — Input & Touch Controls**: This system has UI requirements. In Pre-Production, run `/ux-design` to create a UX spec for the touch controls and the HUD buttons **before** writing epics. Stories that reference UI should cite `design/ux/[screen].md`, not this GDD directly.

## Cross-References

| Referenced | What this GDD takes or provides | Nature |
|---|---|---|
| `design/gdd/systems-index.md` | Input appears as a dependency of rows 2, 3, 8, 9, 21, 22, 23 and 24; row 19 (Shop) does not list it yet | Index correction applied; Shop edge pending |
| `design/gdd/player-character-movement.md` | Reads `move`; speed scaling from analog magnitude and facing snapping are decided there | Interface |
| `design/gdd/fishing-duel.md` | Reads `hold`, `back` and the pause `menu` press; what pausing does to the duel clock is decided there | Interface |
| `design/gdd/scene-flow-transitions.md` | Calls `set_context(context, modal_kind)` (Overworld, Duel, Modal, Error, Disabled) and owns the transitions in States and Transitions; its error and pause screens register buttons | Interface; Error context, `modal_kind` and registry calls need an amendment there |
| `design/gdd/pool-interaction-entry.md` | Reads `interact` in the Overworld | Interface |
| `design/gdd/hud-interaction-prompt.md` | Owns HUD button visuals; registers every HUD button in this system's registry with a `signal` (Core Rule 9); draws the joystick and action button from the display state (Core Rule 1); this system owns the action button's geometry (F6) | Interface; registry and display-state amendment needed there (its H1) |
| `design/gdd/lure-picker-catch-result.md` | Reads `interact`, `back`, `nav` and `pick` in the Modal context; registers its rows and buttons | Interface; registry and `nav` amendments needed there (its L1 and L2) |
| `design/gdd/camera-portrait-viewport.md` | Supplies the game area's `origin`, `W` and `H` (the safe-area inset is already outside the game area) | Upstream data |
| Inventory & Equipment Screen, Shop & Fishdex Screens (not designed) | Read `interact`, `back`, `menu`, `nav` and `pick` in the Modal context and register buttons | Provisional interface |
| `docs/engine-reference/godot/modules/input.md` | `VirtualJoystick` (4.7), `InputEvent.device` constants, dual focus (4.6) | Engine facts (VirtualJoystick API not sourced) |
| `.claude/docs/technical-preferences.md` | Input & Platform: touch primary, keyboard parity, no hover-only interactions, gamepad not planned | Project constraint |
| `PLAN.md` §2.5 Controls | Source of the key bindings and the dynamic-joystick and hold-anywhere ideas | Source |

## Acceptance Criteria

**Conventions.** All tests inject constants explicitly (never reading the live data file) and count physics frames instead of wall-clock time. Vector assertions use a shared tolerance of 1e-3. Test type: **[Unit]** = gdUnit4 headless (BLOCKING gate); **[Integration]** = multi-system test or documented playtest (BLOCKING); **[Manual]** = retained evidence under `production/qa/evidence/`. Criteria marked *provisional* depend on an amendment to another system's GDD that is not applied yet (HUD, Scene Flow, the screens) and run against stubs until then. Unless stated, W = 390 and H = W · 16/9 = 693.33.

**A. Signals and contexts**
- **AC-01 [Unit]** GIVEN the Overworld context with no input, WHEN a physics frame runs, THEN `move` = (0, 0), no `interact`/`back`/`menu` press is published and `hold` = false.
- **AC-02 [Unit]** GIVEN Overworld, WHEN E is pressed, held for 30 physics frames with OS key-repeat events injected, then released, THEN `interact` is true in exactly one frame and no second press occurs.
- **AC-03 [Unit]** GIVEN a press that begins and ends between two physics frames, WHEN the next frame runs, THEN the press is published once, in that frame.
- **AC-04 [Unit]** GIVEN E pressed twice between two frames, or E, Enter and the action button pressed in the same frame, WHEN the frame runs, THEN exactly one `interact` is published.
- **AC-05 [Unit]** GIVEN each context (Overworld, Duel, Modal, Error, Disabled) and each input (W, E, Space, Esc, I, F, P, and a touch at each of five positions: the joystick zone, the action button, a HUD button, a registered screen button, neutral ground), WHEN it is injected, THEN only the signals the Core Rules table marks live for that context are published, with `pick` only from a registered rectangle and `nav` only from W or S in Modal (W in Modal gives `nav(up)`, not `move`) (one parametrised matrix over those contexts and inputs, including Duel with I, F and E giving nothing and P giving `pause`).
- **AC-06 [Unit]** GIVEN a press occurs while the context is Disabled, WHEN the next context becomes live and a frame runs, THEN that press is not published.
- **AC-07 [Unit]** GIVEN W is held in Overworld, WHEN the context goes Overworld → Modal → Overworld, THEN `move` stays (0, 0) until W is released and pressed again.
- **AC-08 [Unit]** GIVEN E was pressed and latched but not yet published, WHEN the context changes to Modal before the frame runs, THEN no `interact` is published.
- **AC-09 [Unit]** GIVEN W is held in Overworld, WHEN the context is set to Overworld again, THEN `move` is unchanged and held inputs are not cleared.

**B. Keyboard**
- **AC-10 [Unit]** GIVEN physical-key events injected for every binding in Core Rule 3, in a context where it is live, THEN each yields its signal; unbound keys (Q, Tab, Shift) yield nothing; bindings respond to physical key position regardless of the active keyboard layout.
- **AC-11 [Unit]** GIVEN Overworld, WHEN D + W is held, THEN `move` = (0.7071, −0.7071) within 1e-3.
- **AC-12 [Unit]** GIVEN Overworld, WHEN W + Up is held THEN `move` = (0, −1); A + D → (0, 0); A + D + W → (0, −1); W + S + D → (1, 0).
- **AC-13 [Unit]** GIVEN every one of the 256 subsets of the eight direction keys, THEN each axis is within [−1, 1] and `|move|` ≤ 1.
- **AC-14 [Unit]** GIVEN P, I and F pressed in the same frame, THEN one `menu` press is published, `pause`; GIVEN only I and F, THEN `inventory`.
- **AC-15 [Unit]** GIVEN `set_context(Modal, inventory)`, WHEN I is pressed THEN it closes; WHEN F is pressed THEN nothing happens; WHEN Esc is pressed THEN the top modal closes. GIVEN `set_context(Modal, other)`, WHEN I, F or P is pressed THEN nothing is published.

**C. Touch joystick**
- **AC-16 [Unit]** GIVEN Overworld, WHEN a touch begins at (120, 500), THEN a joystick base exists at that point and `move` = (0, 0) on that frame.
- **AC-17 [Unit]** GIVEN Overworld, WHEN a touch begins at (250, 500), or at (120, 200), or inside a stub HUD button rectangle within the zone, THEN no joystick is created (three separate cases).
- **AC-18 [Unit]** GIVEN a touch begins outside the zone, WHEN it drags into the zone, THEN no joystick is created.
- **AC-19 [Unit]** GIVEN a touch owns the joystick, WHEN it drags out of the zone or over a HUD button, THEN it remains the joystick and the button does not fire.
- **AC-20 [Unit]** GIVEN a touch began in the Duel context, or in Modal (parametrised), WHEN the context becomes Overworld with the finger still down, THEN the touch never owns the joystick and dragging gives `move` = (0, 0); a fresh touch after release does create a joystick.
- **AC-21 [Unit]** GIVEN one touch owns the joystick, WHEN a second touch begins in the zone and then the first ends, THEN the joystick is Idle, `move` = (0, 0), the second touch's dragging changes nothing, and a new touch afterwards creates a joystick.
- **AC-22 [Unit]** GIVEN an active joystick, WHEN the touch is released or the system cancels it, THEN `move` = (0, 0) and the joystick is hidden.
- **AC-23 [Unit]** GIVEN a touch begins at (2, 690), THEN the base is at that point and `move` does not jump.
- **AC-24 [Unit]** GIVEN an active joystick, WHEN W changes during the touch, THEN the touch keeps its JOY_RADIUS; the next touch uses the new radius.

**D. Action button and hold**
- **AC-25 [Unit]** GIVEN Overworld, or Modal, WHEN the action button is pressed, THEN `interact` is published on the press frame, not on release.
- **AC-26 [Unit]** GIVEN the Duel context, WHEN a touch begins on the action button and the finger slides off it, THEN `hold` stays true until the touch ends.
- **AC-27 [Unit]** GIVEN the Duel context, WHEN a touch is down outside the HUD buttons, THEN `hold` = true; WHEN a touch is down on a HUD button, THEN `hold` = false (two cases).
- **AC-28 [Unit]** GIVEN two touches down in a duel, WHEN one is lifted THEN `hold` stays true; WHEN both are lifted THEN `hold` = false.
- **AC-29 [Unit]** GIVEN a hold that begins and ends between two physics frames, THEN `hold` is published true for exactly one frame.
- **AC-30 [Unit]** GIVEN a touch begun in Overworld and still down when the context becomes Duel, THEN `hold` is false until a new touch begins.
- **AC-31 [Integration, provisional]** GIVEN a HUD button, WHEN a touch is released inside its hit area THEN its `menu` or `back` press is published once; WHEN released outside THEN nothing is published.

**E. Mouse and other devices**
- **AC-32 [Unit]** GIVEN the Duel context, WHEN the mouse left button is held THEN `hold` = true; WHEN the right or middle button is held THEN nothing changes.
- **AC-33 [Unit]** GIVEN Overworld, WHEN the mouse is clicked anywhere outside a HUD button, THEN `move` stays (0, 0) and no `interact` is published.
- **AC-34 [Unit]** GIVEN a mouse event the engine synthesised from a touch, THEN it never produces `interact` or `move`, and `hold` is not left stuck after the touch ends.
- **AC-35 [Unit]** GIVEN a gamepad is connected, WHEN any button or stick changes, THEN no signal changes.

**F. Arbitration and focus**
- **AC-36 [Unit]** GIVEN the pure arbitration function, WHEN the keyboard vector is (1, 0) and the touch vector comes from an F1 offset of (35, −35), THEN the result is (1, 0); with no keys held it is the touch vector; with A + D cancelled it is the touch vector.
- **AC-37 [Unit]** GIVEN W held and a touch down, WHEN the focus-out notification is delivered, THEN `move` = (0, 0), `hold` = false and pending presses are discarded on that frame.

**G. Formulas** (constants injected: JOY_RADIUS 70, DEAD_ZONE 0.15 unless stated)
- **AC-38 [Unit] F1.** Offset (35, −35) → (0.4635, −0.4635); (6, 3) → (0, 0); (140, 0) → (1, 0); (140, 140) → (0.7071, 0.7071); offset (0, 0) → (0, 0); magnitude is strictly increasing when sampled between the dead-zone edge and JOY_RADIUS; magnitude is continuous across the dead-zone edge (computed as DEAD_ZONE · JOY_RADIUS ± 0.1 px) and at JOY_RADIUS (69.8 versus 70.2 px); repeat at DEAD_ZONE 0.08 and 0.25, and JOY_RADIUS 48 and 96. Do not assert exactly at the dead-zone boundary.
- **AC-39 [Unit] F2.** W = 200 → 48; 269 → 48 and 270 → 49 (the first rounded step above the floor); 530 → 95 and 531 → 96 (the first rounded step onto the cap); 360 → 65; 390 → 70; 430 → 77; 540 → 96; the result is an integer.
- **AC-40 [Unit] F3.** With W = 390: (120, 500) in the zone; x = 194.99 in and x = 195 out; y = 277.3 out and y = 277.4 in; y = H − 0.01 in and y = H out; x = 0 in; a point inside a stub HUD button rectangle out.
- **AC-41 [Unit] F6.** W = 390 → BTN_DIAM 74, BTN_HIT 90, centre (337, 640.3); W = 540 → BTN_DIAM 96; W = 300 → BTN_DIAM clamps to 64; a 32 px HUD icon → hit area 48; a 60 px icon → hit area 60; the centre does not depend on any safe-area inset (the game area already excludes it, so a second inset applied here is a failure).
- **AC-42 [Integration, provisional]** GIVEN the real HUD layout, THEN the action-button hit rectangle and every HUD hit rectangle are at least 8 px apart, and no HUD button lies inside the joystick zone.
- **AC-43 [Unit]** GIVEN a table holding every `data file` constant of F1 to F6 (the keys are those names; the file's path and format are the input ADR's, Open Question 10, so the test passes the table to the loader directly), WHEN it loads, THEN each value inside its stated safe range is accepted, and for each key a value just outside either end of the range fails with a validation error naming that key.

**H. Integration and manual**
- **AC-44 [Integration, provisional]** GIVEN the sequences Overworld → Disabled → Modal → Duel → Modal → Disabled → Overworld (entry picker, duel, result card) and Disabled → Error → Disabled (Retry), WHEN every input (W, E, Space, Esc, I, F, P, a touch) is injected at each step, THEN the published state matches the live-signal table of Core Rule 2 exactly, step by step (that table is the fixture).
- **AC-45 [Manual]** GIVEN a real phone browser and a desktop browser (device and browser versions recorded), THEN a pass/fail table shows: Space, the arrow keys and Esc do not scroll or exit; pinch, edge swipe and pull-to-refresh do not interrupt a duel; a mouse button held while the pointer leaves the page counts as released; tab blur and app backgrounding release every input; touch coordinates convert correctly to CSS pixels; a notched device respects the safe-area inset. The table and a screen recording are retained in `production/qa/evidence/`.

**I. Performance (ADVISORY, provisional)**
- **AC-46 [Manual]** The input cost per physics frame (all `_input` handlers plus the publish step, worst case 2 touches, 6 keys and the mouse) is measured as p99 over at least 1,000 frames on a named target phone, and the threshold is set from that measurement. A fixed figure such as 1% of the 16.6 ms frame budget (0.166 ms) is only a starting proposal and is not a CI-blocking test.

**J. Screen buttons and latency**
- **AC-47 [Unit]** GIVEN the Modal context and a registered rectangle R with id `x`, WHEN a touch begins and ends inside R, THEN `pick("x")` is published once; WHEN it begins inside R and ends outside, or begins outside and ends inside, or the system cancels it, THEN nothing is published.
- **AC-48 [Unit]** GIVEN a registered rectangle and each of Overworld, Duel and Disabled, WHEN a touch or click begins and ends inside it, THEN no `pick` is published (Overworld still behaves per Core Rule 4, Duel per Core Rule 4's hold-anywhere).
- **AC-49 [Unit]** GIVEN overlapping rectangles A (listed first) and B (listed last) in one owner's list, WHEN a touch begins and ends in the overlap, THEN `pick(B)` is published; GIVEN two separate touches that complete picks on the same frame, THEN exactly one `pick` is published (the last registered).
- **AC-50 [Unit]** GIVEN a touch down on a registered rectangle, WHEN the context changes, or `set_buttons` or `clear_buttons` for that rectangle's owner removes or changes it, before the touch ends, THEN no `pick` is published on release, and after a context change the registry is empty; GIVEN a `set_buttons` call by another owner, or one that leaves that rectangle unchanged, THEN the touch still completes its `pick`; GIVEN a `modal_kind` change, THEN the registry is not emptied.
- **AC-51 [Unit]** GIVEN the Error context with a Retry rectangle registered, WHEN it is tapped or clicked THEN `pick("retry")` is published; E, Enter and the action button publish `interact`; W, Space, Esc, I, F, P and a touch in the joystick zone publish nothing.
- **AC-52 [Unit]** GIVEN the Modal context, WHEN the mouse left button is pressed and released inside a registered rectangle THEN `pick` is published; GIVEN Overworld, WHEN the mouse is clicked anywhere THEN no `interact` is published (AC-33 still holds).
- **AC-53 [Unit]** GIVEN any event of Core Rule 1 injected before a physics frame runs, THEN it is published on that frame and not on a later one (the one-frame latency bound of Game Feel); a press that begins and ends between frames is published on the next frame (AC-03).
- **AC-54 [Unit]** GIVEN `set_buttons(owner, list)` with an empty id, a duplicate id and a zero-area rectangle among valid entries, THEN the three are rejected and logged and the valid entries are registered; GIVEN an entry whose `signal` is not one of the five allowed values, THEN it is rejected and logged as well; GIVEN an empty `owner`, THEN the whole call is rejected and logged; GIVEN a screen owner calling in Overworld or Duel, THEN it is rejected and logged (`owner_context`).

**K. Pointer frame, HUD entries, navigation, precedence**
- **AC-55 [Unit]** GIVEN `origin` (44, 20), W = 390 and Overworld, WHEN a touch begins at client (164, 520), THEN `p` = (120, 500) and a joystick base exists at that point; GIVEN a touch at client (10, 520) (inside the inset or bar) or at (44 + 390, 520), THEN no joystick is created.
- **AC-56 [Unit]** GIVEN the Duel context and `origin` (44, 20), WHEN a touch or a left click begins outside the game area (on a bar) and then drags inside, THEN `hold` stays false throughout; WHEN a touch begins inside and is dragged onto the bar, THEN `hold` stays true until it ends.
- **AC-57 [Unit]** GIVEN a HUD entry `{signal: menu_pause}` registered in the Duel context, WHEN a touch begins and ends inside it, THEN `menu(pause)` is published once and `hold` is false throughout; GIVEN a `menu_inventory` entry in the Duel, THEN the touch is consumed, nothing is published and `hold` is false; GIVEN a `back` entry in Overworld, THEN `back` is published; GIVEN a `pick` entry in Overworld, THEN nothing is published and no joystick is created.
- **AC-58 [Unit]** GIVEN the Modal context, WHEN W, then S, then Up, then Down are pressed in separate frames, THEN `nav` is `up`, `down`, `up`, `down` in those frames; WHEN W and S are pressed in the same frame THEN no `nav` is published; WHEN A, D, Left or Right is pressed THEN nothing is published; WHEN W is pressed in Overworld THEN it is `move`, not `nav`; WHEN W is held with OS key-repeat events for 30 frames THEN exactly one `nav` is published.
- **AC-59 [Unit]** GIVEN a registered rectangle that overlaps the action button's hit area, WHEN a touch begins and ends in the overlap in Modal, THEN `pick` is published, no `interact` is published, and `hit_overlap` is logged once; WHEN a touch begins on the action button outside any rectangle THEN `interact` is published on the press frame.
- **AC-60 [Unit]** GIVEN no input yet, THEN `last_device` is `unknown` and `action_visible` is true; GIVEN a key press, THEN `last_device` is `keyboard` and `action_visible` is false and a touch on the action button's spot publishes no `interact`; GIVEN that touch, THEN `last_device` is `touch` after it begins and the next touch on the button publishes `interact`; GIVEN the Disabled context, THEN `action_visible` is false.
- **AC-61 [Unit]** GIVEN a touch tap inside a registered rectangle and the mouse press and release the engine synthesises from it, delivered in the same frame or in a later one, THEN exactly one `pick` (or one `menu`) is published, not two.
- **AC-62 [Unit]** GIVEN `last_device` is `touch` and the action button is visible, WHEN the mouse press and release the engine synthesises from a tap are injected, THEN `last_device` stays `touch`, `action_visible` stays true and the next touch on the button publishes `interact`; GIVEN a real mouse click (not synthesised), THEN `last_device` is `keyboard` and `action_visible` is false.
- **AC-63 [Unit]** GIVEN Overworld with the action button visible, WHEN a real mouse click begins and ends on its hit area, THEN no `interact`, `move` or `pick` is published, nothing else claims the click, and it was hit-tested against the button as drawn before `last_device` became `keyboard`; GIVEN the Duel context, THEN the same click is `hold` while the left button is down.
- **AC-64 [Unit]** GIVEN Modal with `modal_kind` `inventory`, THEN only I publishes `menu(inventory)` and F and P publish nothing; with `fishdex` only F; with `pause` only P; with `other` none of the three; WHEN `set_context(Modal, kind)` is called with a different kind while Modal is already active, THEN held inputs are kept and only the live `menu` key changes.
- **AC-65 [Unit]** GIVEN owner `hud` with a pause rectangle and a screen owner `lure_picker` with a rectangle, WHEN a touch begins and ends on the pause rectangle, THEN nothing is published; WHEN `lure_picker` clears, THEN the same tap publishes `menu(pause)` without `hud` registering again. GIVEN screen owners A then B, THEN only B's rectangles are live, and after B clears A's are live again with no new call. GIVEN a touch down on a `hud` rectangle when a screen registers, THEN the touch is cancelled and nothing is published on release. GIVEN `hud` calls `set_buttons` with a changed list while a touch is down on a screen's rectangle, THEN that touch still completes its `pick`.

**L. Error-context navigation and the press-down read (2026-11-29)**
- **AC-66 [Unit]** GIVEN the Error context with two entries registered by one owner (Retry and Start over), WHEN W, then S, then Up, then Down are pressed in separate frames, THEN `nav` is `up`, `down`, `up`, `down` in those frames; WHEN W and S are pressed in the same frame, or A, D, Left, Right, Esc, I, F, P or Space is pressed, THEN nothing is published; WHEN `interact` is injected, THEN it is published (the screen applies it to its highlighted button). GIVEN one entry only, THEN W and S publish nothing. GIVEN a touch in the joystick zone, THEN nothing is published.
- **AC-67 [Unit]** GIVEN a registered rectangle `x` of owner `o` on the top layer, THEN `is_pressed(o, "x")` is false; WHEN a touch or left click begins inside it, THEN it is true on that physics frame and stays true while the touch is down inside it; WHEN the touch ends, is cancelled, or its position leaves the rectangle, THEN it is false, and a `pick` is published only for a touch that ends inside. GIVEN a context change or `clear_buttons(o)` while it is true, THEN it reads false afterwards. GIVEN an unknown id, THEN it reads false. The signal set is unchanged.

**Provisional coverage.** AC-31, AC-42, AC-44, AC-47 to AC-52 and AC-57 to AC-65 cannot be fully verified until the HUD, Scene Flow and screen GDDs apply the registry calls, `modal_kind`, `nav`, the display state and the Error context. AC-45 depends on real-device behaviour the engine reference does not document, and AC-61 and AC-62 on how the engine marks a synthesised mouse event (Open Question 15).

## Open Questions

No sprint or milestone dates exist yet, so targets are stated relative to the workflow.

| # | Question | Owner | Target |
|---|---|---|---|
| 1 | How does the web export stop the browser from scrolling, exiting or navigating on Space, the arrow keys, Esc, a pinch, an edge swipe or pull-to-refresh? NOT SOURCEABLE from the engine reference | godot-specialist | ADR in `/create-architecture`; verified by AC-45 |
| 2 | Which coordinate space does a touch arrive in (canvas, device or CSS pixels) under the 9:16 stretch? The constants assume CSS pixels | godot-specialist | ADR in `/create-architecture` |
| 3 | Does `InputEventScreenTouch` expose a cancelled state in 4.7? AC-22 assumes the system can cancel a touch | godot-specialist | Before implementing the touch handler |
| 4 | Use the 4.7 `VirtualJoystick` node or a custom control? Its API is not sourced and it must satisfy Core Rule 4 (first touch owns, base not clamped, radius fixed) | godot-specialist | ADR in `/create-architecture` |
| 5 | `last_device` starts `unknown` and the action button is shown until the first key or click (UI Requirements). Should a desktop start with it hidden? Detecting a touch screen up front is not sourced | ux-designer | `/ux-design` for the HUD |
| 6 | Who owns the interact at the shop door? Pool Interaction & Entry is pool-specific | game-designer | When the Shop GDD is authored |
| 7 | Does walking speed scale with analog magnitude, and how are 4 facings chosen from `move`? | game-designer | Player Character & Movement GDD |
| 8 | Verify the 44 pt / 48 dp minimum touch target guidance (currently UNVERIFIED) | ux-designer | `/ux-design` |
| 9 | Name the target phone and the performance budget for AC-46; `project.yaml` has neither | producer | Before the first sprint plan |
| 10 | Implementation test seams the architecture must provide: a single event entry point, a deterministic step function, read-only accessors for the published and joystick state, injectable constants, an injectable hit-rectangle registry, a `release_all()` for focus loss, and a pure pixel-conversion function | lead-programmer | ADR in `/create-architecture` |
| 11 | **Resolved 2026-11-17:** Modal now publishes a `nav` step (Core Rules 1 to 3), so a keyboard player can choose Resume or Give up. Scene Flow, Lure Picker (its L2) and the two unwritten screens must read it and keep the highlight themselves (Core Rule 9); who owns the highlight's wrap-around and default entry is left to those screens | game-designer, ux-designer | Amendments in Scene Flow and Lure Picker, and `/ux-design` |
| 12 | The registry call shape (`set_buttons(owner, list)`, `clear_buttons(owner)`, with the layer rule of Core Rule 9: screens cover the HUD), the `signal` field (`pick`, `back`, `menu_pause`, `menu_inventory`, `menu_fishdex`) and the `role` names (`confirm`, `close`, `item`) are proposed in Core Rule 9 from the Lure Picker's L1 and the HUD's H1. L1 asked for `confirm` to map to `interact` and `close` to `back`; here that mapping is the `signal` field and `role` stays uninterpreted. Confirm against those amendments when they are applied; the HUD's H1(b) asked to register and remove one rectangle at a time and here it replaces its own list (owner `hud`), and the HUD names the no-input device `none` where this GDD says `unknown` | ux-designer, game-designer | When L1 and H1 are applied |
| 13 | The Error context needs a Scene Flow amendment (its rule 2 and context table put the error screens in Disabled),, the transition table here must stay in step with Scene Flow's, and Scene Flow must pass `modal_kind` with every Modal context change | game-designer | Scene Flow amendment |
| 14 | Input reads `origin`, `W` and `H` from Camera. Both are Core in the systems index and Camera reads nothing from Input, so there is no cycle; confirm in the architecture, or move the viewport size into a provider both read | technical-director | `/create-architecture` |
| 15 | How does the 4.7 input layer mark a mouse event it synthesises from a touch, as against a real one? Core Rules 1 and 5 must tell them apart to keep `last_device` on `touch` and to suppress double presses. NOT SOURCEABLE from the engine reference | godot-specialist | ADR in `/create-architecture`; verified by AC-61 and AC-62 |
| 16 | Frame model: does Input publish once per physics tick or once per render frame, and what happens when a render frame runs zero or several physics ticks (a one-frame press published on the first tick only; `hold` read once per tick by the duel)? | lead-programmer | ADR in `/create-architecture` |
| 17 | Who draws the action button, and who registers a pause button, in the Duel and Error contexts? The HUD GDD is island-only and draws nothing in Disabled or Error, but this GDD and the Fishing Duel GDD (its UI Requirements) expect an action button with the reel glyph and a HUD pause button in the Duel; without an owner a touch player cannot pause or give up in the Duel | game-designer, ux-designer | HUD amendment, or `/ux-design` for the duel HUD |
| 18 | In Error the action button publishes `interact` like a key does, but must always press Retry (Cancel in the confirm), never the highlight (Core Rule 2, 2026-11-29). How does the screen tell the two apart? One candidate is reading `action_pressed` on the frame `interact` is published, which leaves the signal set unchanged. Keyboard hold-repeat (an `interact` held on a stepper) is not covered by `is_pressed` either (Core Rule 1) | game-designer, ui-programmer | Before epics |
