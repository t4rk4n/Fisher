# HUD Design

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Platform Targets**: Web (desktop and phone browsers, portrait 9:16). Input: touch (primary) and keyboard, at feature parity; no hover-only interactions; gamepad not planned. Source: `.claude/docs/technical-preferences.md` (`project.yaml` has no `platform` block).
> **Template**: HUD Design

---

## HUD Philosophy

**Minimal but contextual.** The HUD is the island's readout and touch layer on a 180×320 portrait view, played one-handed on a phone. It shows a small status row all the time and everything else only when it is relevant: the prompt card while a pool is in reach, the joystick while a finger holds it. It holds no game state, never decides whether the player may fish, and never explains itself with text.

**Principles** (each is a test for any proposed element or change):

1. **Answer on the same frame.** The card appears on the frame the prompt record exists and leaves on the first frame it doesn't. No fade, no delay, no memory.
2. **Calm until it matters.** Numbers change in one step. The only continuous motion is the pool's time, and it pulses at 2 Hz in the last 10 seconds only.
3. **Never colour alone.** The rating is a word, a chip shape and a colour. The clock is four shapes. Pulses are inversions, not colour changes.
4. **Thumbs own the lower half.** Only the joystick (while touched) and the action button sit in the thumb zone. All readouts live at the top, away from where thumbs rest.
5. **No nagging.** No tooltips, tutorial text, toasts or error text. A missing value draws its neutral form, is logged once, and never stops the game.
6. **The button is the only control for fishing.** The card carries no button, and the HUD never refuses. An unhandled press does nothing.

**Conflict rule.** A proposed element that adds always-on information, text that explains the game, or anything in the thumb zone must justify itself against principles 2, 4 and 5, or it is dropped or made contextual. The always-on set stays at three readouts (coins, level with XP bar, clock), the three top-strip buttons (pause, Bag, Fishdex) and the action button.

*Sources: `design/gdd/hud-interaction-prompt.md` rules 1, 6–9, 13 and Game Feel; `design/gdd/pool-interaction-entry.md` UI Requirements ("no message for refusals").*

---

## Information Architecture

### Full Information Inventory

| # | Information | Source GDD | Category |
|---|---|---|---|
| I1 | Coin total, with flash on change | Inventory & Currency | Must Show |
| I2 | `Lv N`, XP bar, `MAX` at the cap, with flash on level change | Angler XP & Level | Must Show |
| I3 | Time-of-day icon (dawn, day, dusk, night), with flash on change | World Clock | Must Show |
| I4 | Pause button | Input, Scene Flow | Must Show (Island and Duel, not under a modal) |
| I5 | Bag button (publishes `menu(inventory)`) | Inventory & Equipment Screen (amendment IE2) | Must Show (Island, Overworld context) |
| I6 | Fishdex button (publishes `menu(fishdex)`) | Fishdex, Shop & Fishdex Screens | Must Show (Island, Overworld context) |
| I7 | Action button (Idle, Ready, Confirm, Hold) | Input F6, HUD GDD rule 7 | Must Show while `action_visible`; hidden once the last device is keyboard or mouse |
| I8 | Pool prompt card: type, size, rating badge with `?`, time left | Pool Interaction & Entry | Contextual (a pool is in reach) |
| I9 | Shop door prompt card: name only | Shop (amendment SA10) | Contextual (at the door, only while no pool is targeted) |
| I10 | Joystick base and knob | Input | Contextual (while a finger holds it) |
| I11 | Pool target marker | Pool Interaction | Hidden from the HUD (drawn in the world) |
| I12 | Worn hat, equipped lure, gear stats | Hats, Inventory, Gear | Hidden; On Demand through the Bag |
| I13 | Time of day as digits | World Clock | Hidden (icon only) |
| I14 | Save notices (`restored_previous`, repeated write failure) | Save & Load | Hidden from the HUD (boot screen, or placed by Save & Load) |
| I15 | Level-up announcement | Angler XP & Level | Hidden from the HUD (result card only); the HUD flashes `Lv` on return |
| I16 | Duel readouts: power bar, meters, timer, fish badge, species name and stars | Fishing Duel | Out of scope: `design/ux/fishing-duel-hud.md` |
| I17 | Cooler contents (fish stock) and lure stock | Inventory & Currency | On Demand: the Bag and Shop screens |
| I18 | Fishdex progress (`discovered / total`, completion) | Fishdex | On Demand: the Fishdex screen |
| I19 | Remaining time of pools other than the targeted one | Pool Spawner | Hidden (deferred): needs the future pool map, which no GDD schedules |

Coverage: all 24 system GDDs carry a UI Requirements section; the ones that put information or controls on the HUD are Inventory & Currency, Angler XP & Level, World Clock, Input & Touch Controls, Scene Flow & Transitions, Pool Interaction & Entry, Shop, Inventory & Equipment Screen and Fishdex. The rest state "none of their own" or supply data to the entries above.

### Categorization

- **Must Show (7):** I1–I7. All sit in the top strip or the action-button corner. Three are readouts (coins, level with XP bar, clock) and four are buttons (pause, Bag, Fishdex, action).
- **Contextual (3):** I8, I9, I10. The pool prompt card and the shop card share one slot, so only one is visible at a time. A pool target wins.
- **On Demand (3):** I12 and I17 through the Bag button (I17 also in the Shop), I18 through the Fishdex button. There is no HUD toggle.
- **Hidden (5):** I11, I13, I14, I15, I19.
- **Out of scope (1):** I16.

**Screens outside this spec.** The index's other UI systems (Lure Picker & Catch Result, Inventory & Equipment Screen, Shop & Fishdex Screens) are modal screens with their own specs. They have no HUD element beyond the Bag and Fishdex buttons that open two of them. The picker and the result card open from the duel flow, so the HUD shows only the action button (Confirm) under them.

**Conflict check.** Must Show has grown from the GDD's pause-only MVP to three top-strip buttons. This holds against the Philosophy because the Bag and Fishdex buttons are controls, not information, they sit in the top-right strip away from the thumb zone, and they are hidden under every modal.

**Provisional.** The shop card (I9) depends on Shop amendment SA10, and the Bag and Fishdex buttons depend on amendment IE2 and the Vertical Slice screens. All are specified here ahead of their GDD amendments and are logged in Open Questions.

---

## Layout Zones

**Basis.** Everything is anchored to the 180×320 game area (9:16, letterboxed), origin top-left, y down. Camera's available area already excludes any safe-area inset, so the HUD adds none on any target. The only margin is `HUD_MARGIN` (4 px, safe range 2–6) from the top and right edges for the top-strip icons and from the left edge for the status block, plus `BTN_MARGIN` (16 CSS px, Input) for the action button. Drawn positions are whole internal pixels. Hit rectangles are logical and may lie on half pixels. The card is fixed at the top (decision, 2026-11-28).

```
+------------------------------------+  y 0
| [Z1 coins, Lv, XP] [Z2] [Z3: F B ||]|  y 1-25
|                                    |
| +--------------------------------+ |  y 30
| | Z4  prompt card / shop card    | |
| +--------------------------------+ |  y 58
|                                    |
|     Z5  world view, kept clear     |
|        (fisher's feet at y 128)    |
|                                    |
|                                    |
|   Z6  joystick zone: left half,    |
|   lower 60%, drawn on touch only   |
|                                    |
|                         ( Z7 )     |  action button
+------------------------------------+  y 320
```

| Zone | Contents | Extent (internal px) | Always on? |
|---|---|---|---|
| Z1 Status block | Coins, `Lv N`, XP bar, `MAX` | x 1–57, y 1–25 | Island |
| Z2 Clock plate | Phase icon (16×16) | x 60–80, y 2–22 | Island |
| Z3 Top-right strip | Pause (slot 0), Bag (slot 1), Fishdex (slot 2) | Right-aligned, slot pitch 18–34 px by width; at W 300 the hit rects are x 151–180 (pause), 117–146 (Bag), 83–112 (Fishdex) | Pause: Island and Duel. Bag and Fishdex: Island Overworld only |
| Z4 Card slot | Pool prompt card or shop prompt card, never both | x 8–172, y 30–58 | Contextual |
| Z5 Free world view | Nothing. At least 60 px of view above the fisher's feet (y 128) | y 58 downward | Always clear |
| Z6 Joystick zone | Dynamic joystick base and knob | Left 50% of the width, lower 60% of the height | While touched |
| Z7 Action-button zone | Action button, Input F6 geometry | Bottom-right, centre (W − 16 − diam/2, H − 16 − diam/2) CSS px | While `action_visible` |

**Rules.**

1. Every readout and top-strip button sits at y ≤ 30. The lower 60% of the screen holds only Z6 and Z7, so a thumb never covers information.
2. One card at a time in Z4. A pool target wins over the shop door.
3. No hit rectangle (Z3 or any other) intersects Z6 or the action button's hit square (GDD checks V4, V5, V6 and V8 stay normative).
4. Readouts, the cards and the clock are not touchable. They never intercept a joystick or world touch.
5. In the Duel, only Z3 slot 0 and Z7 stay. The duel layout must keep slot 0's rectangle and Z7 clear.
6. Under a modal, every screen keeps the action button's rectangle clear (the button is the Confirm control).

**Known risk (carried from the GDD, Open Question 10).** A targeted pool to the north can sit under Z4. The target marker and the card plate should not hide each other. Whether the card must move is settled in a phone playtest, not here.

*Sources: `design/gdd/hud-interaction-prompt.md` rules 2, 9, 11 and F3, F5; `design/gdd/input-touch-controls.md` F3 and F6; `design/gdd/camera-portrait-viewport.md`.*

---

## HUD Element Specifications

Values named in capitals (`COIN_FLASH_TIME`, `PULSE_HALF`, `DIM_ALPHA` and so on) are the GDD's constants and live in the data file. Every visible string goes through `tr()`.

### E1. Coins (Must Show)

- **Zone, source, priority:** Z1. Inventory `coins()` and its change announcement. SHOULD KEEP.
- **Content:** an 8×8 coin icon and the whole-number total from `coins()`, comma thousands separator, at most 7 glyphs, clamped to 0–`COIN_MAX` for display.
- **Form:** icon plus number on the status plate, x 4–56, y 2–10.
- **Update:** event-driven (the `coins` change announcement, or a read each frame).
- **Animation:** on a change the number draws inverted (dark on light) for `COIN_FLASH_TIME` (0.4 s). A change during a running flash does not restart it.

### E2. Level and XP (Must Show)

- **Zone, source, priority:** Z1. Angler XP & Level `get_level()` and `get_progress()`. CAN HIDE.
- **Content:** `Lv N` (1–30) and a thin XP bar (`level_progress`, 0 to just under 1). At the cap (progress exactly 1): full bar and the word `MAX`, right-aligned to x 56.
- **Form:** text at x 4–40, y 12–20. Bar x 4–52, y 21–23. Without a progress value (stand-in) the bar is not drawn and the text stays.
- **Update:** event-driven from the level source.
- **Animation (new, 2026-11-28):** when the level the HUD draws differs from the level it drew last, the `Lv N` text draws inverted for `LEVEL_FLASH_TIME`. Provisional: equal to `COIN_FLASH_TIME`, and a new constant the GDD does not yet define. The flash only advances while drawn, so a level-up earned in the duel plays on return to the island. The first draw after boot or load sets the baseline and never flashes.

### E3. Clock (Must Show)

- **Zone, source, priority:** Z2. World Clock `phase` and `phase_changed`. SHOULD KEEP.
- **Content:** a 16×16 phase icon, no digits: full sun with rays (day), half sun with rays rising over a horizon (dawn), half sun without rays sinking to a lower horizon (dusk), crescent moon with a star (night). The four differ in shape.
- **Form:** own plate at x 60–80, y 2–22. Not touchable.
- **Update:** on `phase`.
- **Animation:** on `phase_changed` the icon flashes inverted for `PHASE_FLASH_TIME` (1 s, inverted in the first and third quarter-seconds).

### E4. Pause button (Must Show)

- **Zone, source, priority:** Z3 slot 0. No data source: it is a control, shown from Scene Flow's `mode` and context. MUST KEEP.
- **Content:** a 16×16 two-bar glyph (two 4×10 bars, 2 px gap). Publishes `menu(pause)`.
- **Form:** slot 0 at the top-right, `HUD_MARGIN` from the top and right edges. Hit square of side `max(16, ceil(touch_min × 180 / W))` internal px, centred on the icon, shifted inwards, never shrunk.
- **Trigger:** Island Overworld and Duel. Hidden under modals and in Disabled and Error contexts, where its rectangle is cleared in the same frame.
- **Keyboard:** P (Esc is `back`). Mouse click works. No keyboard focus on the button itself.
- **Animation:** the pressed look (face inverts, glyph shifts 1 px down) on the press frame.

### E5. Bag button (Must Show, new)

- **Zone, source, priority:** Z3 slot 1. No data source: a control, shown from Scene Flow's `mode` and context. MUST KEEP.
- **Content:** a 16×16 satchel glyph (flap and strap). Publishes `menu(inventory)`.
- **Form:** slot 1, one pitch left of the pause button. Same hit-square rule as E4.
- **Trigger:** Island, Overworld context only. Hidden under every modal and in the Duel.
- **Keyboard:** I. Provisional signal name `menu_inventory` (amendment IE2).
- **Animation:** pressed look as E4.

### E6. Fishdex button (Must Show, new)

- **Zone, source, priority:** Z3 slot 2. No data source: a control, shown from Scene Flow's `mode` and context. MUST KEEP.
- **Content:** a 16×16 fish silhouette. Publishes `menu(fishdex)`.
- **Form and trigger:** slot 2, two pitches left of the pause button. Island Overworld only.
- **Keyboard:** F. Provisional signal name `menu_fishdex`.
- **Animation:** pressed look as E4.

### E7. Action button (Must Show while `action_visible`)

- **Zone, source, priority:** Z7. Input's display state (`action_visible`, `action_pressed`), the two prompt records and Scene Flow's context. MUST KEEP.
- **Form:** a face disc with a 2 px rim at Input's F6 position and size. Never moves.
- **States:**

| State | When | Look |
|---|---|---|
| Idle | Overworld, no card shown | Dimmed to `DIM_ALPHA`, interact glyph, no ring |
| Ready | Overworld, a pool or shop card is shown | Full brightness, interact glyph, ring on for 0.6 s of every 1.2 s, starting on the frame it becomes Ready |
| Confirm | Modal or Error context | Full brightness, interact glyph, no ring |
| Hold | Duel context | Full brightness, reel glyph |
| Hidden | Disabled context, or `action_visible` false | Not drawn, not touchable |

- **Update:** every frame, from the prompt records and Input's display state.
- **Animation:** the ring switches hard on and off, no anti-aliasing. The pressed look appears on the press frame.

### E8. Pool prompt card (Contextual)

- **Zone, source, priority:** Z4. Pool Interaction's prompt record. MUST KEEP.
- **Content:** line 1, pool type name (up to 14 glyphs, longer ends in `…`) and size name right-aligned. Line 2, rating chip, tier word and `?` when uncertain, and the time left as `M:SS` beside an hourglass glyph.
- **Form:** plate at x 8–172, y 30–58. The chip is 8×8: circle (Easy), square (Medium), triangle (Hard), four-point star (Super hard), in the tier colour. An uncertain chip also gets a 50% checker fill. With no rating, the chip, word and `?` are omitted and the card keeps its size.
- **Trigger:** drawn on the frame the prompt record exists, removed on the first frame it doesn't. No fade.
- **Animation:** while `expiring`, the time text alternates normal and inverted every `PULSE_HALF` (0.25 s, 2 Hz) of the pool's own remaining time, so it stops when the world stops.

### E9. Shop door card (Contextual, new)

- **Zone, source, priority:** Z4. The Shop's prompt record `{kind: shop, name}` (amendment SA10). MUST KEEP.
- **Content:** line 1, the shop name (for example "Tackle Shop"). Line 2, an 8×8 door glyph and one short word (placeholder copy "Enter", the writer's call). No badge, chip or timer.
- **Form:** the same plate, position and size as E8, so the slot never changes size. Shown only while Pool Interaction has no target.
- **Trigger:** the second prompt record `{kind: shop, name}` (amendment SA10, not yet applied).
- **Animation:** none.
- **Missing name:** a shop record with no name draws the plate with the door glyph and word only, and logs the fault once. It never hides the card.

### E10. Joystick (Contextual)

- **Zone, source, priority:** Z6. Input's joystick display state (base and finger positions). MUST KEEP.
- **Content:** a base ring of radius `JOY_RADIUS` and a knob at the finger, clamped to the ring.
- **Form:** base ring 1 px in the text colour at about alpha 0.5, base fill in the plate colour at about alpha 0.25, knob about a third of the radius at alpha 0.7 with an ink outline, drawn with a midpoint circle (no anti-aliasing).
- **Trigger:** only while Input reports it Active in the Overworld context. It never draws in Modal, Duel or Disabled. Nothing is drawn while idle.
- **Coordinates:** Input's positions are game-area CSS pixels. Divide by the scale `s` and do not subtract the origin again.

*Sources: `design/gdd/hud-interaction-prompt.md` rules 5–10, F2–F4 and Visual/Audio; `design/gdd/input-touch-controls.md` F6 and AC-64; Shop amendment SA10; Inventory & Equipment Screen amendment IE2.*

---

## HUD States by Gameplay Context

The HUD is a pure function of Scene Flow's `mode` and input context plus the values it reads. Every change below happens on the frame Scene Flow calls `set_context`. Nothing fades or slides.

| Context | Status (E1–E3) | Pause (E4) | Bag, Fishdex (E5, E6) | Card (E8/E9) | Joystick (E10) | Action button (E7) |
|---|---|---|---|---|---|---|
| **Exploration**: Island, Overworld | Shown | Active | Active | While a record exists | While a touch owns it | Idle or Ready |
| **Menus and paused (island)**: Island, Modal (Bag, Shop, Fishdex) | Covered, not dimmed: each screen is an opaque full-screen panel over the HUD status block | Hidden | Hidden | Hidden | Never | Confirm |
| **Combat equivalent**: Fishing, Duel | Hidden | Active | Hidden | Hidden | Never | Hold |
| **Menus and paused (duel)**: Fishing, Modal (picker, result card, pause) | Hidden | Hidden | Hidden | Hidden | Never | Confirm |
| **Error**: BootError, TransitionError | Hidden | Hidden | Hidden | Hidden | Never | Confirm |
| **Transition or boot**: Disabled | Hidden | Hidden | Hidden | Hidden | Hidden | Hidden |
| **Dialogue or cutscene** | Not applicable: the game has no dialogue or cutscenes in the MVP or Vertical Slice | | | | | |

**Variants inside a context**

| Variant | Trigger | What changes |
|---|---|---|
| Pool in reach | Prompt record exists | E8 appears, E7 goes Idle to Ready with the ring |
| Shop door in reach | Shop record exists and no pool target | E9 appears, E7 goes Ready |
| Pool expiring | `expiring` flag (10 s or less left) | E8 time text pulses at 2 Hz |
| No rating | `rate_pool` failed | E8 omits chip, word and `?`, card keeps size |
| Uncertain rating | Harder fish may bite | `?` after the word, chip gets the 50% checker fill |
| Unknown badge colour | Colour name not in the palette | Neutral grey chip, word still shown |
| Coins changed | `coins` announcement | E1 number inverted for `COIN_FLASH_TIME` |
| Phase changed | `phase_changed` | E3 flashes inverted for `PHASE_FLASH_TIME` |
| Level changed | Drawn level differs from last drawn | E2 `Lv N` inverted for `LEVEL_FLASH_TIME`, on return to the island |
| Level cap | `level_progress` is exactly 1 | Full bar and `MAX` |
| No level source yet | Stand-in | `Lv 1`, no bar |
| Last device is keyboard or mouse | Key or real mouse click | E7 hidden. A touch brings it back |
| Long frame | `dt_used` above `MAX_FRAME_DT` | Pulses advance by the clamped value only |

---

## Information Hierarchy

| Element | Tier | Reason | What carries it when hidden |
|---|---|---|---|
| E7 Action button | MUST KEEP | The only way to fish or confirm on touch | `interact` keys (E, Space, Enter) on keyboard |
| E8/E9 Card | MUST KEEP | The difficulty rating and time left drive the core loop | Nothing |
| E10 Joystick | MUST KEEP | The only touch movement | Keyboard movement |
| E4 Pause | MUST KEEP | Only touch route to the pause menu | P and Esc |
| E5 Bag, E6 Fishdex | MUST KEEP | On touch these buttons are the only way to open the screens | I and F on keyboard only |
| E1 Coins | SHOULD KEEP | Drives spending, but not an in-the-moment decision | The Bag and Shop headers show the total |
| E3 Clock | SHOULD KEEP | Time of day steers which pools appear | Nothing |
| E2 Level and XP bar | CAN HIDE | Progress readout, the first to go. The bar is the only XP display in the MVP, so `Lv N` and the bar leave together | The Bag screen shows `Lv N`; the result card shows XP gained |

No element is ALWAYS HIDE at the HUD level. The information in I11–I19 lives outside the HUD (see the inventory).

---

## Visual Budget

| Measure | Limit | Estimate (hand arithmetic, W 300–390, 57,600 px² game area; verify when built) |
|---|---|---|
| Simultaneous elements, Island | 9 (E1–E8 and E10; E9 replaces E8) | 8 at rest with a card, 9 with the joystick |
| Opaque coverage, Island, no card | 8% | about 6% (status plates, clock plate, three buttons, action button) |
| Opaque coverage, Island, with a card | 16% | about 14.3% at W 300 (adds the 164×28 card plate). The cap leaves headroom for plate outlines; re-measure from a real screenshot when built |
| Coverage with the joystick (semi-transparent) | 25% | about 20% |
| Coverage, Duel | 4% | about 2.5% (pause and action button) |
| Free view above the fisher's feet | At least 60 px | 70 px (card bottom y 58, feet y 128) |

**Drop order if a state would exceed a limit** (a future addition or a smaller game area): the XP bar and `Lv N` first, then the coin readout, then the clock plate. The card, the buttons and the joystick are never dropped.

---

## Feedback & Notification Systems

The HUD has no notification surface: no toasts, banners, queues or message lines. Its feedback is a set of short cues on the elements themselves. Each cue owns its own timer, so there is nothing to queue, and cues on different elements run independently.

| Cue | Trigger | Position | Duration | Max at once | Priority | Queue behaviour |
|---|---|---|---|---|---|---|
| Coin flash | `coins` change | E1 | `COIN_FLASH_TIME` (0.4 s) | 1 | Low | A change during a running flash does not restart or stack it (at most 2.5 flashes a second) |
| Level flash | Drawn level differs from last drawn | E2 | `LEVEL_FLASH_TIME` (0.4 s, provisional) | 1 | Low | Same rule as the coin flash |
| Phase flash | `phase_changed` | E3 | `PHASE_FLASH_TIME` (1 s) | 1 | Medium | A new phase restarts it |
| Expiring pulse | Pool `expiring` (10 s or less left) | E8 time text | While expiring, 2 Hz | 1 | High | Driven by the pool's own remaining time, so it stops when the world stops |
| Ready ring | Action button enters Ready | E7 | While Ready, `BTN_PULSE_PERIOD` (1.2 s), on for half | 1 | High | Restarts in the on phase each time Ready is entered |
| Press feedback | Press on any button | The pressed button | Until release | One per touch | Highest | Same frame as the press |

**Held or replayed:** cue timers advance only while their element is drawn, so nothing plays while the HUD is hidden. The one exception is the level flash, which plays on the first drawn frame after a level change earned in the duel. **Never queued:** every cue above. A cue that arrives while its element is hidden is not saved, except the level change, which is detected by comparing the level with the last one drawn.

**Reduce flashing.** When the player setting is on: the Ready ring stays solid, the coin, level and phase flashes become one steady inverted state for the same duration (no alternation), and the expiring time text stays inverted instead of pulsing. The same setting also covers the duel's cues (`design/ux/fishing-duel-hud.md`): the chevrons and ripples stay static and the "HOLD TO REEL" hint stays solid instead of pulsing. It also makes the result card's 0.5 s reveal appear all at once, so the card shows at once (`design/ux/interaction-patterns.md`, Reveal-and-Dismiss Card).

**Modals and the status block.** The Bag, Shop and Fishdex are opaque full-screen panels, so they cover the status readouts (E1–E3) rather than dim them, and their Back or Close at x 4, y 0 sits on the panel. The lure picker and the result card are duel modals, where the HUD status block is already hidden. They dim the fishing backdrop at `DIM_ALPHA` and do not dim any HUD readout.

---

## Platform Adaptation

| Aspect | Spec |
|---|---|
| Targets | Web, phone browsers in portrait (primary) and desktop browsers (letterboxed 9:16). Gamepad is not planned |
| Game-area size | W 300–1200 CSS px, scale `s` = W/180 (1.67–6.67). `W_MIN` 300. Narrower widths log a layout warning and never stop the game |
| Touch targets | Top-strip hit squares are `max(16, ceil(touch_min × 180 / W))` internal px (16–29), pitch 18–34, so at least `touch_min` (48 CSS px) wide with at least `GAP_MIN` (8 CSS px) between neighbours. The action button's hit area is Input's `BTN_HIT` |
| Touch | Dynamic joystick (no fixed element until touched), action button shown when the last device is touch or unknown, no hover-only interaction |
| Keyboard and mouse | WASD and arrows move. E, Space and Enter interact. P pauses, I opens the Bag, F opens the Fishdex, Esc is `back`. A mouse click works on the three top-strip buttons. The action button hides after a key press or a real mouse click and returns on the next touch. No on-screen key hints in the MVP |
| Safe area and bars | The HUD adds no inset: Camera's available area already excludes it. Nothing is drawn on the letterbox bars |
| Per-platform overrides | None. No element moves or is dropped by platform. The action button's visibility rule is the only device-dependent behaviour |

---

## Accessibility

**Tier.** The project commits to Basic with four elevations (Reduce flashing, 48 CSS px touch targets, keyboard and touch parity, 4.5:1 text contrast) in `design/accessibility-requirements.md` (committed 2026-11-28). This section meets that commitment. The colour-blind modes, text-size setting, input remapping and screen reader are recorded there as intentional limitations.

| Requirement | HUD answer |
|---|---|
| Focus order | No HUD element takes keyboard focus. The keys I, F and P and the touch buttons are the same actions; mouse and touch reach the buttons directly |
| Text contrast | 4.5:1 target for undimmed text on its opaque plate. The GDD's figures are hand-computed and unverified; re-run with a tool before sign-off. Dimmed (`DIM_ALPHA`) states are below 4.5:1 by design (inactive) |
| Minimum text size | One pixel font, 6×8 px glyphs, nothing smaller. Physical size on a phone is unverified; judged on a real phone |
| Colour independence | Rating = word + chip shape + colour. Clock = four shapes. Pulses and flashes are inversions. Ready = brightness change + ring. Pool kind = its name |
| Reduced motion | The "Reduce flashing" setting (see Tuning Knobs). The 2 Hz pulse is under the 3 Hz photosensitivity guidance, which is recalled and unverified |
| Colour-blind safety | Tier colours have close luminance for some players (not simulated: unverified), so word and shape always carry the tier |
| Screen reader | NOT SOURCEABLE: `docs/engine-reference/godot/` does not cover AccessKit behaviour on a Web export. No screen-reader support is specified. The `?` needs a text alternative (Difficulty Rating UI requirement) if the tier is raised |

---

## Tuning Knobs

**Player-adjustable**

| Setting | Range | Default | Effect |
|---|---|---|---|
| Reduce flashing | Off or On | Off | See Feedback & Notification Systems |

**Designer-tunable** (data file; the full table with what breaks outside each range is in `design/gdd/hud-interaction-prompt.md`, Constants):

| Constant | Default | Safe range |
|---|---|---|
| `DIM_ALPHA` | 0.45 | 0.3–0.7 |
| `PULSE_HALF` | 0.25 s | 0.15–0.5 |
| `BTN_PULSE_PERIOD` | 1.2 s | 0.8–2.0 |
| `PHASE_FLASH_TIME` | 1.0 s | 0.5–2.0 |
| `COIN_FLASH_TIME` | 0.4 s | 0.2–1.0 |
| `LEVEL_FLASH_TIME` (new, provisional) | 0.4 s | 0.2–1.0 (assumed, as the coin flash) |
| `touch_min` (registry) | 48 CSS px | 44–56 |
| `GAP_MIN` | 8 CSS px | at least 8 |

There is no overall HUD scale, opacity or per-element show/hide: the HUD fits the game area, which already scales to the screen.

---

## Acceptance Criteria

Screenshots for every UI criterion are retained in `production/qa/evidence/`, each at a narrow game area (W 300) and a wide one (W 1200).

- [ ] **Margins and bars.** At W 300, 390 and 1200, every readout and button lies inside the game area, nothing is drawn on the letterbox bars, and each top-strip hit square contains its icon.
- [ ] **Slots.** At W 300 the pause, Bag and Fishdex hit squares are x 151–180, 117–146 and 83–112. Gaps between neighbours are at least 8 CSS px, and slot 2 starts at least 4 px right of the clock icon.
- [ ] **Exploration.** On the island with no pool in reach: coins, `Lv N` with XP bar, clock, pause, Bag and Fishdex show, no card shows, and the action button is dimmed with no ring. Walking into reach of a pool shows the card on that frame and the button goes bright with a ring that blinks about once per second.
- [ ] **Contexts.** Under an island modal (Bag, Shop, Fishdex): status covered by the opaque panel, no pause, Bag, Fishdex or card, action button Confirm. In the duel: only the pause button and the action button (reel glyph) show. In an error screen: only the action button. During a transition or boot: nothing.
- [ ] **Pool card.** Shows the pool type, the size, a chip whose shape matches the tier (circle Easy, square Medium, triangle Hard, star Super hard), the tier word and the time as `M:SS`. An uncertain rating adds `?` and a checker fill. A missing rating omits chip, word and `?` and keeps the card size.
- [ ] **Shop card.** Standing at the shop door with no pool in reach shows the shop name and a door glyph, with no chip or timer, and the action button goes bright. With a pool in reach, the pool card shows instead.
- [ ] **Expiring.** At 10 s or less left, the time text alternates inverted and normal twice a second. Opening the pause menu stops the alternation.
- [ ] **Flash cues.** A coin change inverts the number for 0.4 s. A second change inside that window neither restarts nor stacks it. A phase change flashes the clock for 1 s. A level gained in the duel flashes `Lv N` on return to the island, and the first draw after loading a save does not flash.
- [ ] **No notifications.** No toast, banner, message line or tooltip appears for any event, and no cue replays after the HUD has been hidden.
- [ ] **Visual budget.** Opaque HUD coverage of the game area is at most 8% on the island with no card, 16% with a card, 25% with the joystick showing and 4% in the duel. At least 60 px of view stays clear above the fisher's feet.
- [ ] **Touch.** Every HUD button has a hit area of at least 48 CSS px. A touch that starts on the status block, the card or the clock registers no HUD button and publishes no signal, so none of them intercepts a touch.
- [ ] **Keyboard parity.** P, I and F open the pause menu, the Bag and the Fishdex. A mouse click works on the three top-strip buttons. After a key press the action button is hidden, and the next touch shows it.
- [ ] **Accessibility.** In a greyscale capture every rating tier, every clock phase and the Idle and Ready button states are still distinguishable. Undimmed text measures at least 4.5:1 against its plate with a contrast tool. With Reduce flashing on, the ring stays solid and no element alternates, the duel's chevrons and ripples are static and its hold hint is solid, and the result card shows at once.
- [ ] **Evidence captured.** The following are retained in `production/qa/evidence/`, each at W 300 and W 1200: the island with no prompt; a prompt for each of the four ratings (one with `?`); an expiring pool; the coin flash; the four clock phases; the action button in each state (Idle, Ready, Confirm, Hold); the joystick; the shop door card; and the HUD hidden during a wipe.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map exists. Context on arrival is assumed from the GDDs. Author `design/player-journey.md` from `.claude/docs/templates/player-journey.md` | user | Before `/ux-review` sign-off |
| 2 | The shop door card (E9) follows Shop amendment SA10, which is not applied to the HUD GDD, Pool Interaction or Shop. Apply SA10 | game-designer | Before epics |
| 3 | The Bag and Fishdex buttons (E5, E6) follow Inventory & Equipment amendment IE2 and the Vertical Slice screens. The HUD GDD still reserves the slots only. Apply to the HUD GDD (rules 3, 9), Input's registry and Scene Flow rule 8. Signal names `menu_inventory` and `menu_fishdex` are provisional | game-designer, ui-programmer | Before epics |
| 4 | `LEVEL_FLASH_TIME` is new (provisional 0.4 s, equal to the coin flash). Add it to the HUD GDD constants and the registry | game-designer | Before epics |
| 5 | Reduce flashing: where does the setting persist (Save & Load stores one saved game only) and where is it toggled (proposed: the pause menu, which today holds Resume and Give up)? | user, producer | Before epics |
| 6 | The accessibility tier is committed (Basic plus four elevations, `design/accessibility-requirements.md`). The contrast and photosensitivity figures are recalled or hand-computed and unverified, and no colour-blind simulation was run. Run the checks in that file's test plan | ux-designer | Before the Polish gate |
| 7 | Screen-reader and AccessKit behaviour on a Web export is NOT SOURCEABLE from `docs/engine-reference/godot/` | technical-director | ADR |
| 8 | RESOLVED 2026-11-29: placed by design\ux\boot-error.md as a one-time Notice Modal. (Was: where do the Save & Load notices (`restored_previous`, repeated write failure) appear? Decided not on the HUD.) | ux-designer | `design/ux/boot-error.md` |
| 9 | Can the fixed card cover a pool to the north of the fisher (GDD Open Question 10)? | user | Phone playtest |
| 10 | The shop card's word "Enter" is placeholder copy | writer | Before localization |
| 11 | The satchel and fish glyphs are new and not in the GDD's Visual/Audio. Spec them | art-director | `/asset-spec`, after the art bible |
| 12 | No art bible exists. The GDD's palette stays a placeholder | art-director | `/art-bible` |
| 13 | `fishing-duel-hud.md` is not yet authored. It must keep the pause rectangle and Z7 clear (GDD check V10) | ux-designer | Before epics |
| 14 | `.claude/docs/technical-preferences.md` lists "Gamepad Support: Partial" but its notes say gamepad is not planned. This spec follows the notes | user | Next `/setup-engine` |
| 15 | The HUD GDD header still reads "In Review" while the systems index and git log say Approved | producer | Next GDD edit |
| 16 | RESOLVED 2026-11-28: the library exists at `design/ux/interaction-patterns.md`. This spec's reused patterns (Status Readout with Change Flash, Attention Ring, Dimmed Inactive State, Rating Badge, Top-Strip Icon Button, Pressed Look) are defined there. Add pattern names to the element specs when this spec is next edited | ux-designer | Next edit |
| 17 | RESOLVED 2026-11-29: the Bag, Shop and Fishdex are each an opaque full-screen panel that covers the HUD status block (x 1–57, y 1–25), so the readouts are covered, not dimmed, and Back / Close stays top-left on the panel (x 4, y 0). The picker and result card are duel modals, where the status block is already hidden. The HUD GDD's modal row still needs the same wording. (Was: dim or hide, and does Back / Close move?) | ux-designer | Before the first modal UX spec |
