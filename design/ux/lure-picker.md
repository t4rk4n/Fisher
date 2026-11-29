# UX Spec: Lure Picker

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-28
> **Journey Phase(s)**: unknown (no player journey map). The first screen after the wipe into the fishing scene; leads to the duel.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to choose a lure, or none, and cast, knowing what each choice does to how hard the fish will be.** Each row shows the lure's name and stock, the difficulty tier it gives against this pool, and how hard the worst fish in the pool could be. The detail panel says the same in words. The player should reach a confident choice in one glance and cast in two taps (tap a lure, tap CAST), or in one press if the default is already highlighted.

If the screen didn't exist, lures and the difficulty rating would have nowhere to matter, and the player would cast blind. If it were fiddly, a mis-tap would spend a lure, which is why a tap only highlights and a separate control casts.

*Sources: Lure Picker & Catch Result GDD Overview and rules 4–8; Game Feel ("two taps to cast").*

---

## Player Context on Arrival

- **When:** after every press of the action button at a pool. The first time is early on the island, at the first pool.
- **What they were just doing:** walking to a pool, reading the prompt card (type, size, a difficulty badge, time left) and pressing the action button. A wipe led into the fishing scene, and the picker opens at the end of it.
- **Emotional state to design for:** calm and curious. There is no timer and nothing is spent until CAST. The player chose to be here and wants to decide quickly.
- **What they already know:** the pool's rating from the island card. The picker repeats it per lure, so they can compare lures against it.
- **Hand position:** a phone in portrait with a thumb free for taps. The action button's corner (bottom right) is theirs to press.

---

## Navigation Position

This screen lives at: **Island → (wipe) → Fishing mode → lure picker (the entry modal) → Duel.** It is context-dependent and has one entry path, the end of the wipe into the fishing scene. Scene Flow opens it atomically and it never calls `open_modal`. It cannot be reached from any menu.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Scene Flow, fishing scene entry | The wipe-in ends and Scene Flow opens the picker as the entry modal. Input moves from Disabled to Modal | The pool (type and size), player power, and the worn hat's effects, handed over by the Fishing Duel |

| Exit Destination | Trigger | Notes |
|---|---|---|
| The duel (Fighting) | CAST, `interact` or the action button confirms. The picker reports one `lure_confirmed` with the lure id or "No lure" | The duel then rolls the catch, spends the lure, marks the pool used and closes the picker, all on that tick. Irreversible once confirmed |
| The island | The Back control or Esc. The duel calls `leave_fishing(cancelled)` and Scene Flow wipes out | Nothing is rolled or spent, and the pool stays |
| Stays open | The duel refuses the cast (`cast_refused`) | A notice line explains it and the next confirm is a new request |

The picker never handles `back` itself. It sends nothing on cancel.

*Sources: Lure Picker & Catch Result GDD rules 2, 8, 9 and 10; Scene Flow rules 4 and 5; Fishing Duel rules 3 and 4.*

---

## Layout Specification

### ASCII Wireframe

```
+------------------------------------+ y 0
| [< Back] | Pick a lure              | Z1 Back, Z2 title
|          | Moonlit pool - Large     |
| +--------------------------------+ |
| |> (o) No lure                   | | Z3 list, row 0 (highlighted)
| |  [o] Easy                      | |
| +--------------------------------+ |
| |  ~  Worm                    x3 | | row 1
| |  [] Medium?   Up to /\ Hard    | |
| +--------------------------------+ |
| |  ... Spinner                x1 | | rows 2 and 3
| +--------------------------------+ |
| +--------------------------------+ |
| | Worm                       x3  | | Z4 detail panel (fixed)
| | Cheap. Makes the fish bar wide.| |
| | Line 0%   Quality 0%           | |
| | Bar +30%                       | |
| | Pool: Medium   Hardest: Hard   | |
| | A harder fish can bite         | |
| +--------------------------------+ |
| [ notice, 2 lines ]                | Z5
| [   CAST    uses 1 Worm   ]        | Z6        (action button corner: empty, Z7)
+------------------------------------+ y 320
```

### Layout Zones

Internal pixels, worst case W 300. The GDD's F1 checks V1 to V6 hold at every integer width from 300 to 1200.

| Zone | Contents | Extent (W 300) | Notes |
|---|---|---|---|
| Z1 Back control | Left arrow and the word "Back" | x 4–44, y 4–33 (40 × `back_side`, 29 at W 300, 16 at W 1200) | Widened from the GDD's square (decision 2026-11-28). Registered with signal `back` |
| Z2 Title plate | Line 1 "Pick a lure", line 2 pool type and size | x 48–176, y 4–36 | Starts at x 48 (was 37). Fits 21 glyphs |
| Z3 List | No lure, then up to 3 owned lures in Lures file order | x 4–176, from y 38 | Row height 29 (24 at W 390), gap 5 (4), pitch 34 (28). Four rows end at y 169 |
| Z4 Detail panel | The highlighted row in words, 9 fixed text slots | x 4–176, y 176–256 | Fixed, so it never jumps. Plain text with no chips |
| Z5 Notice plate | A two-line refusal notice | x 4–120, y 262–282 | Empty and drawn only when there is a notice |
| Z6 CAST control | `CAST` over `uses 1 {name}` or `no lure` | x 4–120, y 287–316 | 116 wide, bottom-left strip. Beside the action button |
| Z7 Action-button corner | Nothing. The HUD draws its button here in Confirm state | Hit square about x 127–175, y 267–315 | Nothing of the picker is drawn or registered inside it |

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Back control | Button | Arrow and "Back" | Yes | Back / Close (Back variant) |
| C2 Title plate | Text | "Pick a lure", "{pool type} - {size}" | No | None (plain text) |
| C3 Lure row (1–4) | List row | Icon (8×8, by lure id), name, `xN` stock (none on No lure), tier chip, tier word, `?` when uncertain, and "Up to {tier}" with a 6×6 chip when the hardest fish is harder than the pool tier | Yes (tap highlights) | Tap Then Confirm, Highlight and Nav, Rating Badge |
| C4 Highlight | Marker | A 2 px inner outline and a 5×7 right-pointing triangle | No | Highlight and Nav |
| C5 Detail panel | Text | Name and `xN`, a 2-line blurb, effect lines, `Pool`, `No lure`, `Hardest`, and "A harder fish can bite" | No | None (plain text, the text alternative) |
| C6 Notice plate | Text | "{name} ran out" or "Could not cast. Try again." | No | Notice / Result Line |
| C7 CAST control | Button | Two-line label | Yes | Primary Action Strip (beside variant) |
| C8 Dim layer and backdrop | Static scene | Ink rectangle at `DIM_ALPHA` over a still water scene | No | Dim Layer |
| C9 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |

**Flagged for the GDD:** the Back control's width and label (new, decision 2026-11-28) and the hardest-block wording "Up to {tier}" (library decision) both need amendments to the Lure Picker GDD. They go to Open Questions.

*Sources: Lure Picker & Catch Result GDD rules 4–9, 15, 16 and F1; Visual/Audio; `design/ux/interaction-patterns.md`.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | The rows: each lure's name, stock and the difficulty tier it gives (chip, word, `?`) | The choice itself |
| 2 | The highlighted row and the CAST control | What the next press does |
| 3 | The detail panel: effects in numbers, pool tier, the tier without a lure, the hardest tier, the warning that a harder fish can bite | The text alternative to the chips, and the "why" |
| 4 | The hardest-tier block on a row ("Up to {tier}") | A harder fish may bite |
| 5 | The title: pool type and size | Where the player is fishing |
| 6 | The notice line | Appears only after a refusal |
| 7 | Back | Available but rarely used |

---

## States & Variants

The picker has two real states, Closed and Open. Highlight and notice changes are not states. There is no waiting state, because the duel answers in the same tick as the confirm.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Open (default) | Scene Flow opens it at the end of the wipe-in | Rows built, the highlight on the default lure, or No lure if there is none |
| No lure only (the empty case) | The player owns no lures, for example after using the two starter Worms | The list is No lure alone, highlighted. CAST reads `no lure`. There is no empty-list message, because No lure is always a valid choice |
| Default highlight in the MVP | The Lure slot is empty for the whole MVP, so the Inventory has no default lure | The highlight starts on No lure even when lures are listed. A new player sees No lure plus the Worm, with No lure highlighted |
| Highlight moved | A tap on another row, or `nav` | The marker moves on the frame of the press. The detail panel and the CAST label follow. The notice line clears |
| Notice: ran out | The duel refuses with `none_left` and the lure is no longer listed | "{name} ran out", the highlight moves to No lure, counts refresh |
| Notice: could not cast | A failed roll, an invalid plan, an unknown lure or any other refusal | "Could not cast. Try again.", counts and ratings refresh. The picker is armed again |
| Ratings unavailable | The rating call fails | No chips and no hardest block. Line 2 is empty. Rows are still highlightable and castable. Logged once |
| Uncertain rating | A harder fish can bite | `?` after the tier word, a 50% checker fill on the chip, and the line "A harder fish can bite" in the detail panel |
| More than 3 lures | A fourth lure is owned | Not designed. The GDD shows the first 3 lures after No lure and leaves the rest unreachable, logged once. This cannot happen in the MVP (Open Questions) |
| Long name or blurb | Text over the limit | A name over 14 glyphs is cut to 13 plus `…`. A blurb over 2 lines is cut with `…` |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. The corner stays empty and nothing else moves. CAST and Esc still work |
| Window resized or rotated | Game-area size changes | Layout rebuilt, rectangles re-registered in the same frame, highlight and notice kept |
| Loading | None | Rows, ratings and counts are built during the transition's hold, so the first drawn frame is complete |
| Error | None beyond the notice | Failures are logged once and never block `back` |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned. The keyboard nav order is the rows only, as in the GDD. Back and CAST are reached by touch, click, Esc or `interact`.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| Lure row (C3) | Tap, or click | A touch released inside the row, or a click | The highlight, detail panel and CAST label update on the press frame | Highlight only. A tap on the highlighted row changes nothing and does not clear the notice. A touch that begins on a row and ends outside does nothing |
| Rows (keyboard) | Move the highlight | `nav` up and down (W or S, Up or Down) | As above | One row per press, no wrap, ignored at the ends. Needs Input amendment L2 (Open Questions) |
| Confirm | Press | CAST (tap or click), `interact` (E or Enter), or the action button | CAST shows its pressed look | One `lure_confirmed` for the highlighted row. A second confirm in the same tick is coalesced |
| Back (C1) | Tap or click, or Esc | Touch released inside, click, or `back` | Pressed look | The duel calls `leave_fishing(cancelled)`. The picker sends nothing |
| Action button (HUD) | Press | Touch | HUD pressed look | `interact`: confirms the highlighted row |

A click on the action button does nothing, because a mouse never produces `interact` (that is why CAST exists). Pause and the Bag or Fishdex keys are ignored while the picker is open. If `interact` and `back` arrive in the same frame, the first one processed wins. A touch on a registered rectangle never starts a joystick. Nothing needs hover, a drag, or precision.

---

## Data Requirements

This screen is read-only. It owns no game state, only the highlight, the notice text and an armed flag.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Pool type and size, player power, the worn hat's effects | Fishing Duel (handed over at scene entry) | Read | Once per open. Interface provisional (GDD amendment L3) |
| Default lure, lure counts | Inventory & Currency (`default_lure()`, `lures()`) | Read | At open and after a refusal. Never written |
| Per lure: name, blurb, meter cut, quality bonus, bar bonus | Lures | Read | At open, in file order. The icon is chosen by lure id, because the table has no icon field |
| Fish table for this pool | Catch Roller (`table_for`) | Read | Once per open or refresh |
| Pool tier, hardest tier and `uncertain` per row | Difficulty Rating (`rate_pool_for_lures`) | Read | Once per open or refresh. Never per frame, never sorted or filtered |
| Pool type and size names, tier names and colours | Fish & Pool Data | Read | Names arrive translated |
| `action_visible`, touch state | Input | Read | For the HUD's action button and the pressed look |

**Null handling:** a missing value draws its neutral form, is logged once and never blocks the picker or `back`. A missing tier colour draws a neutral grey chip with the word. Missing ratings remove the chips. The UI never writes to the Inventory, the Lures or the duel.

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| Highlight a row | none | — |
| CAST, `interact` or the action button | `lure_confirmed(id)` to the duel | The lure id, or `no_lure`. **Persistent consequence:** the duel then rolls the catch, spends the lure and marks the pool used (the picker does none of it). Flag for the architecture team |
| Back or Esc | none from the picker. Input publishes `back`, and the duel calls `leave_fishing(cancelled)` | Nothing is spent |
| Cast refused (incoming) | `cast_refused(reason)` from the duel | The picker shows a notice and refreshes its rows |

---

## Transitions & Animations

- **Enter:** the picker is built during the wipe's hold and appears whole on the first drawn frame. There is no open animation.
- **Exit:** on a cast it closes on the cast tick and the duel screen appears at once. On cancel, Scene Flow's wipe covers it.
- **In-screen changes:** the highlight moves on the frame of the press, the CAST pressed look is instant, and a notice appears immediately.
- **Timers and auto-dismiss:** none. The notice has no timer and nothing waits.
- **Motion:** none, so there is nothing for Reduce flashing to change. The backdrop is a still scene, with the ripple rings drawn in their first state and not animated.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard. Esc leaves, `interact` (E or Enter) casts, and Back and CAST need no focus
- [ ] Choosing a lure by keyboard needs Input amendment L2. Without it only the default can be cast (Open Questions)
- [x] Esc leaves the picker and never quits the game
- [x] N/A Tab order, focus ring and focus trap: nothing takes Tab focus. The picker owns its highlight and captures all input as a modal

**Mouse**
- [x] Rows, CAST and Back are at least 48 CSS px, with at least 8 CSS px between them (a row is 48.3 CSS px high at W 300)
- [x] A click highlights a row, and CAST and Back are clickable. A click on the action button does nothing, which is why CAST exists
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and the list never scrolls in the MVP

**Touch**
- [x] Every target is at least 48 CSS px
- [x] Everything is achievable with one hand in portrait
- [x] No swipe gestures. Browser long-press handling is the Input GDD's open question

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | After L2: W/S or Up/Down move the highlight, E or Enter casts, Esc leaves |
| Text contrast | All text on opaque plates at 4.5:1 or better, over a dimmed backdrop that is darker than every plate |
| Minimum text size | One pixel font at 1×, 6×8 px glyphs, nothing smaller. At about 2× scale the 8 px lines have no leading, so it is checked on a phone |
| Colour independence | See the audit below |
| Reduced motion | Nothing moves, so there is nothing to reduce |
| Flash limits | No flashing, pulsing or flicker |
| One-hand play | Two taps to cast, or one press on the default |
| Timed input | No timer anywhere |
| Screen reader | NOT SOURCEABLE on a Web export. The detail panel is the plain-text alternative to the chips and the `?` |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Tier chip colour | Difficulty with this lure | Tier word, chip shape (circle, square, triangle, star) |
| Uncertain rating | A harder fish can bite | `?`, a 50% checker fill, and a sentence in the detail panel |
| Hardest tier | The worst fish in the pool | "Up to {tier}" in words, plus a 6×6 chip. The detail panel repeats it as text, because the small chip is the weakest cue |
| Highlighted row | Current selection | A heavier outline and a drawn triangle |
| CAST cost | What the cast spends | Text: "uses 1 Worm" or "no lure" |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Back label ("Back") | 4 glyphs next to an 8 px arrow, 40 px control | **HIGH PRIORITY.** "Zurück" (6 glyphs) needs about 48 px |
| Title line 2 (pool type, " - ", size) | 21 glyphs. English names run to 13 + 3 + 8 | **HIGH PRIORITY.** Already over in the worst case, so the cut rule applies (N−1 plus `…`) |
| Hardest block ("Up to {tier}") | At most about 98 px against about 86 px of room | **HIGH PRIORITY.** English fits in the worst pairing (Medium? ends x 68, "Up to Super hard" starts x 74). Longer translations don't. Re-run the GDD's overflow check |
| Notice ("Could not cast. Try again.") | Two lines of 18 glyphs | **HIGH PRIORITY.** 26 glyphs is 2 lines, and +40% (36) fills both lines exactly |
| Detail line "A harder fish can bite" | 28 glyphs per line | **HIGH PRIORITY.** +40% is 31 glyphs |
| Lure name | 14 glyphs, longer ends in `…` | Medium |
| CAST label ("uses 1 {name}") | Name slot 11 glyphs, longer cut to 10 plus `…` | Medium |
| Blurb | 28 glyphs per line, 2 lines, 36 characters | Low. Cut with `…` |
| Effects and stock | Numbers | Use the locale's number format. A minus sign is a plain hyphen |

All visible strings go through `tr()`. `{name} ran out` and `uses 1 {name}` are whole patterns with a name slot.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The picker appears whole on the first drawn frame after the wipe, and the highlight, detail panel and CAST label update on the frame of a tap.
- [ ] **Layout.** At W 300, 390 and 1200 nothing overlaps among Back, title, list, detail panel, notice and CAST, nothing is drawn or registered inside the action button's rectangle, and CAST ends before the button begins.
- [ ] **Rows.** No lure is first, then the owned lures in the order Worm, Spinner, Glow bait. The highlight starts on the default lure, or on No lure when there is none (always, in the MVP). Each row shows its name, its stock (none on No lure), a tier chip, the tier word and a `?` when uncertain, and "Up to {tier}" only when a harder fish can bite.
- [ ] **Tap then confirm.** Tapping a row only highlights it. Tapping the highlighted row does nothing. CAST, E, Enter or the action button casts exactly once even if pressed together, and the lure count drops by 1 (not for No lure).
- [ ] **Detail panel.** It shows the highlighted row's name, blurb, effects, the Pool, No lure and Hardest tiers, and "A harder fish can bite" only when uncertain. It never changes size.
- [ ] **Notice.** After a refused cast the notice appears. It clears on the next highlight change or confirm, and a no-op press doesn't clear it.
- [ ] **Navigation.** Back or Esc returns to the island with nothing spent and no card. A confirm goes to the duel.
- [ ] **Empty and error.** With no lures the list is No lure alone and CAST reads "no lure". If ratings fail, the chips disappear but rows can still be cast.
- [ ] **Keyboard.** W/S or Up/Down move one row with no wrap, E or Enter casts, and Esc leaves (needs L2).
- [ ] **Accessibility.** In a greyscale capture every tier is distinguishable by word and shape. Text measures 4.5:1 against its plate. Every control is at least 48 CSS px with at least 8 CSS px between.
- [ ] **Evidence captured.** Screenshots of: the default state, an uncertain row, a notice, No lure only, and a four-row fixture list.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | Keyboard row choice needs Input amendment L2. Without it a keyboard player can't choose a lure, which breaks the keyboard-parity elevation, so L2 must be applied before ship | game-designer, Input | Before epics |
| 3 | Back is now an arrow plus the word "Back", 40 px wide, with the title plate starting at x 48 (decision 2026-11-28). Amend the Lure Picker GDD | game-designer | Before epics |
| 4 | The hardest block now reads "Up to {tier}" (library decision). Amend the GDD and re-run its overflow check, because the block grows from about 86 to about 98 px | game-designer | Before epics |
| 5 | A fourth lure needs a scroll or paging design before it ships (GDD Open Question 3). Deferred by decision | ux-designer, Lures | Before a fourth lure |
| 6 | Keep both CAST and the action button as confirms (decision 2026-11-28). Check in a phone playtest (GDD Open Question 10) | game-designer | Phone playtest |
| 7 | At W 300 the detail panel, notice and CAST strip are only a few px apart and may read as one slab, and the 6×6 hardest chip is the weakest cue | ux-designer | Phone playtest |
| 8 | The library's rules for W and S in the same frame and no key repeat aren't in the GDD's nav rule. Align | Input | Before epics |
| 9 | Right-click behaviour on the picker is not defined | Input | Before epics |
| 10 | The GDD names no control ids or roles for rows, CAST and Back, and shows a pressed look only for CAST. Define them with Input amendment L1 and the press-down state (SS4) | Input, ui-programmer | Before epics |
| 11 | Should confirming a lure make it the default through `equip_lure`? The Lure slot is empty for the whole MVP (GDD Open Question 2) | game-designer | Before the Shop ships |
| 12 | The cast's consequences (roll, spend the lure, mark the pool) are persistent and happen in the duel. Flagged for the architecture team | technical-director | ADR |
| 13 | Contrast figures and the pixel font's glyphs are unverified (GDD Open Questions 12 and 13) | ux-designer | Before the Polish gate |
| 14 | Add a hardest-tier variant ("Up to {tier}" with a 6×6 chip) to the Rating Badge pattern, and consider a shared effect-panel pattern, since the Bag needs a similar plain-text panel | ux-designer | Next library edit |
