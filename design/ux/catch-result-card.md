# UX Spec: Catch Result Card

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Journey Phase(s)**: unknown (no player journey map). The payoff after every fishing duel; leads back to the island.
> **Platform Target**: Web (phone and desktop browsers, portrait 9:16). Input: touch (primary) and keyboard at parity, mouse as a keyboard-class device. Source: `.claude/docs/technical-preferences.md`.
> **Template**: UX Spec

---

## Purpose & Player Need

**The player arrives at this screen wanting to know whether they landed the fish, what it was, and what it earned.** In one glance they should read the outcome (CAUGHT! or GOT AWAY), then the fish (species, quality, length, how hard it was) and the reward (XP and a level-up if one happened). For a lost fish the card shows what got away, without scolding, so the loss still teaches something. Then they want to move on quickly.

If the screen didn't exist, the fight would end in a silent cut to the island and the player would never see what their effort bought, which is the reason to fish at all. If it dragged or hid information, repeated fights would feel slow, which is why it can be dismissed at any moment and has no timer.

*Sources: Lure Picker & Catch Result GDD Overview and rules 11–14; Game Feel.*

---

## Player Context on Arrival

- **When:** after every fight that ends, on the same tick as the outcome. The first time is the player's first fight.
- **What they were just doing:** holding a thumb down for up to 30 seconds, watching a marker and a fish bar. The fight ended because the meters reached 0 (caught) or the timer reached 30 s (lost). The result is already applied: the fish is stored and the XP is awarded.
- **Emotional state to design for:** relief and satisfaction after a catch, disappointment after a loss, and a thumb that may still be on the screen. The player did not choose to see this card, but wants it.
- **What they already know:** the fish's species and rating from the fight screen. The card adds the length, the XP and any level-up.
- **Hand position:** a phone in portrait, usually the same thumb as in the fight.

---

## Navigation Position

This screen lives at: **Island → (wipe) → Fishing mode → lure picker → Duel → result card → (wipe) → Island.** It is a modal over the frozen duel frame, context-dependent and reached only from a finished fight. It has one entry path and cannot be opened from any menu. Giving up in the duel skips the card entirely.

---

## Entry & Exit Points

| Entry Source | Trigger | Player carries this context |
|---|---|---|
| Fishing Duel | The meters reach 0 or the timer reaches 30 s. After applying the result, the duel opens the card with `open_modal(result_card)` on that same tick | A result record: outcome, species, quality, length, the fish's rating tier, XP gained, levels gained, the new level, and whether the fish was stored |

| Exit Destination | Trigger | Notes |
|---|---|---|
| The island | OK, `interact`, the action button or Esc dismisses the card. The card reports `card_dismissed` once, the duel calls `leave_fishing(outcome)` and Scene Flow's wipe returns to the island | The result was already applied before the card opened, so dismissing changes nothing. Irreversible |

The card never calls `leave_fishing`, `close_modal`, `add_fish` or any XP or Fishdex function. It only reports that it was dismissed. If Scene Flow refuses the exit, the card stays open and a fresh press is a new request. Giving up in the pause menu leaves without a card.

*Sources: Lure Picker & Catch Result GDD rules 1, 11 and 14; Fishing Duel rules 11 and 12; Scene Flow rules 5 and 8.*

---

## Layout Specification

### ASCII Wireframe

A catch with XP, a level-up and a new species, at W 300.

```
+------------------------------------+
|   (dimmed backdrop, no readouts)   |
|  +------------------------------+  | y 40
|  |   [v] CAUGHT!  [v]           |  | banner, 2x
|  |                              |  |
|  |          ><(((o>             |  | fish glyph
|  |         PERCH                |  | species
|  |       *** Great              |  | stars + word
|  |          34 cm               |  | length
|  |        [o] Easy              |  | rating chip
|  |   NEW SPECIES! +30 coins     |  | tags line
|  |          +25 XP              |  | XP
|  |       LEVEL UP! Lv 6         |  | level-up
|  +------------------------------+  | y ~211
|                                    |
| [   OK   ]                ( ACT )  | OK strip, action button corner
+------------------------------------+
```

### Layout Zones

Internal pixels, worst case W 300. The GDD's formulas keep the plate clear of the action-button rectangle at every width from 300 to 1200.

| Zone | Contents | Extent (W 300) | Notes |
|---|---|---|---|
| Z1 Dim layer | Ink at `DIM_ALPHA` (0.45) over the backdrop | Full screen | Below the plate and the action button. The duel's readouts are hidden behind it (decision 2026-11-29) |
| Z2 Plate | Opaque, 1 px outline | x 8–172, from y 40 | Height is fixed when the card opens (below) |
| Z3 Banner band | CAUGHT! or GOT AWAY at 2× | x 12–168, y 44–72 | 156 × 28 |
| Z4 Fish and species | A 40 × 20 fish glyph, then the species name | Glyph x 70–110, y 78–98. Name y 104–120 | Name at 2× if 12 glyphs or fewer, otherwise 1× at y 108. Over 28 glyphs ends in `…` |
| Z5 Quality | Stars (9 × 9, 3 px apart) and the quality word | y 126–135, centred | Filled stars out of 3 |
| Z6 Length | `{n} cm` | y 141–149, centred | |
| Z7 Rating | Chip (8 × 8) and tier word | y 155–163, centred | Word in the text colour. No `?` |
| Z8 Tags line | One word line, only when present | y 169–177 | Adds 14 px to everything below it (decision 2026-11-29) |
| Z9 Reward | `+N XP`, then `LEVEL UP! Lv N` | After Z7 or Z8, 8 px lines | Each drawn only when it applies |
| Z10 Storage note | A box of up to 2 lines of 26 glyphs | x 12–168, 20 px tall | Only when the fish wasn't stored |
| Z11 OK control | `OK` | x 4–120, y 287–316 (116 × 29) | Same rectangle as the picker's CAST |
| Z12 Action-button corner | The HUD draws its Confirm button here | Hit square about x 127–175, y 267–315 | Nothing of the card is drawn or registered inside it |

**Plate heights at W 300** (the GDD's five, each plus 14 when the tags line is drawn): 167 for a lost fish or a catch with nothing extra, 181 with XP, 195 with XP and a level-up, 207 with a storage note, 221 with a note and a level-up. The tallest, 235, still ends 32 px above the action button's rectangle.

### Component Inventory

| Component | Type | Content | Interactive | Pattern |
|---|---|---|---|---|
| C1 Dim layer | Overlay | Ink rectangle at `DIM_ALPHA` | No | Dim Layer |
| C2 Plate | Panel | Opaque plate with a 1 px outline | No | Reveal-and-Dismiss Card |
| C3 Banner | Text and plate | CAUGHT! (solid plate, ticks, filled fish) or GOT AWAY (plain plate, dashed outline, crosses, hollow fish) | No | Reveal-and-Dismiss Card |
| C4 Fish glyph and species | Glyph and text | A generic fish glyph (no tier colour), the species name | No | None (plain text) |
| C5 Quality | Stars and text | Filled and hollow stars, the quality word | No | None |
| C6 Length | Text | `{n} cm` | No | None |
| C7 Rating | Chip and text | Tier chip, tier word | No | Rating Badge |
| C8 Tags line | Text | A NEW SPECIES or NEW BEST line | No | **New** (flagged for the library) |
| C9 Reward lines | Text | `+N XP` in the XP colour (decoration only), `LEVEL UP! Lv N` | No | None |
| C10 Storage note | Text box | "The cooler cannot carry it" or "Not stored" | No | Notice / Result Line (an instance) |
| C11 OK control | Button | `OK` | Yes | Primary Action Strip (beside variant) |
| C12 Action button | HUD button | The HUD's Confirm state | Yes (HUD-owned) | HUD E7 |

**Flagged for the GDDs:** the tags line and the +14 px plate heights need an amendment to the card GDD (the Fishdex GDD's F2). The duel hiding its readouts needs a one-row change to the duel spec. Both go to Open Questions.

*Sources: Lure Picker & Catch Result GDD rules 12, 15, 16 and F1–F3; Fishdex GDD rule 2; `design/ux/interaction-patterns.md`.*

### Information Hierarchy

| Rank | Information | Why |
|---|---|---|
| 1 | Outcome banner: CAUGHT! or GOT AWAY | The answer to "did I get it?" |
| 2 | Species name with a fish glyph | What it was |
| 3 | Quality stars and word, and the length | How good it was |
| 4 | Rating chip and word | How hard it was |
| 5 | Tags line: NEW SPECIES or NEW BEST (when present) | A milestone worth noticing |
| 6 | `+N XP` and `LEVEL UP! Lv N` | What it earned |
| 7 | Storage note (only when the fish was not stored) | An exception the player must know about |
| 8 | The OK control | How to move on |

The reveal shows the items in this order. A lost fish shows ranks 1 to 4 only.

---

## States & Variants

The card has three states: Revealing, Shown and Closed. It stays drawn after dismissal until Scene Flow's wipe covers it.

| State / Variant | Trigger | What Changes |
|---|---|---|
| Revealing | The outcome tick, `t` from 0 to 0.5 s | Items appear in hard steps (see Transitions). Everything is already applied and dismissible |
| Shown | The reveal is complete | Every item drawn. Nothing animates and 120 frames in a row are pixel-identical |
| Caught (default) | Meters reached 0 | Banner CAUGHT! (solid plate, ticks, filled fish) and all applicable items |
| Got away | The timer reached 30 s | Banner GOT AWAY (plain plate, dashed outline, crosses, hollow fish), then only species, quality, length and rating, so the player sees what got away. No XP, level-up, tags or storage note, even if the record carries them |
| Storage note | The cooler is full (`stack_full`) or the store failed | "The cooler cannot carry it" or "Not stored". The XP still counts |
| Level up | One or more levels gained | One line `LEVEL UP! Lv {final level}`, even if three levels were crossed. Capped at 99 for display |
| At the level cap | An award at the cap | `+N XP` with the full figure and no level-up line. A catch that crosses the last threshold shows `LEVEL UP! Lv 30`. The card never shows `MAX` |
| No XP data | Angler XP & Level not built yet | The XP and level-up lines are omitted and the plate is shorter |
| Tags line | A new species or a new best (provisional) | "NEW SPECIES! +{n} coins" (the coins only when coins were granted), or "NEW BEST LENGTH", "NEW BEST QUALITY", "NEW BEST LENGTH+QUALITY". New species wins over bests. The longest line is 23 glyphs, 138 px, inside the 156 px plate |
| Bad data | An unknown species or quality id, a bad length, an unknown tier | An unknown species draws its id. An unknown quality draws its id as the word with no stars. A bad length or tier drops that item. Slots stay empty and the plate height never changes |
| Reduce flashing on | Player setting | The reveal is skipped: every item and the full banner show on the first frame |
| Keyboard last device | A key press or a real mouse click | The HUD hides its action button. OK, `interact` and Esc still dismiss |
| Give up | Pause menu, Give up | No card at all, and no `card_dismissed` |
| Window resized | Game-area size changes | Layout rebuilt, rectangles re-registered in the same frame, reveal clock kept |
| Loading, error | None | The record is complete before the card opens, and failures are logged once and never block dismissal |

---

## Interaction Map

Mapping interactions for touch (primary), keyboard and mouse. Gamepad is not planned.

| Component | Action | Input | Immediate feedback | Outcome |
|---|---|---|---|---|
| OK (C11) | Tap, or click | A touch released inside, or a click | Pressed look (inverted face, content 1 px down) | `card_dismissed`, once |
| Dismiss by key | Press | `interact` (E or Enter) | None | The same dismissal |
| Dismiss by Esc | Press | `back` | None | The same dismissal (the card has no Back control) |
| Action button (HUD) | Press | Touch | HUD pressed look | `interact`: the same dismissal |

Dismissal works at any moment, including during the reveal. The unrevealed items are never shown, because the result is already applied. A press that was already down when the card opened can't dismiss it, because input is cleared on the context change. Only a new press after the outcome tick counts. A click on the action button does nothing, since a mouse never produces `interact`, which is why OK exists. Several dismiss inputs in one frame give one `card_dismissed`. If Scene Flow refuses the exit, the card stays open and the next press is a new request. Nothing else on the card is touchable.

---

## Data Requirements

This screen is read-only. It owns no game state, only the reveal clock.

| Data | Source System | Read / Write | Notes |
|---|---|---|---|
| Outcome (caught or escaped), species id, quality id, length, the hooked fish's rating tier | Result record, from the Fishing Duel | Read | Once, when the card opens |
| XP gained, levels gained, the new level | Angler XP & Level, via the record | Read | None until Angler XP is built |
| Storage result (stored, `stack_full`, failed) | Inventory, via the record | Read | |
| New species, new best length, new best quality, coins granted | Fishdex, via the record (provisional) | Read | Needs card GDD amendment F2 |
| Species name, quality stars and word, tier name and colour | Fish & Pool Data, by id | Read | Names arrive translated |
| `action_visible`, touch state | Input | Read | For the HUD's button and the pressed look |

**Null handling:** a missing or invalid item is dropped, or draws its id as text, leaves its slot empty, is logged once and never blocks dismissal. A missing XP field omits the XP and level-up lines. The UI never writes to the Inventory, the Fishdex or Angler XP.

---

## Events Fired

No analytics events are defined for the MVP in any GDD.

| Player Action | Event Fired | Payload / Data |
|---|---|---|
| OK, `interact`, Esc or the action button | `card_dismissed` to the duel, once | The duel then calls `leave_fishing(outcome)`. **Persistent consequence:** none from the card. The duel applied `add_fish`, `award` and the Fishdex record before the card opened. Flag for the architecture team |

---

## Transitions & Animations

- **Enter:** the card opens on the outcome tick. The banner draws on the first frame (`t` = 0) and the rest appear in hard steps over 0.5 s (provisional), with no fade or tween. The plate is drawn at full size from `t` = 0. Only the plate behind the banner grows, in three integer steps (CAUGHT!: 92 × 24, then 128 × 28, then 156 × 28).
- **Reveal schedule:** the number of items `N` is 5, plus one each for the tags line, the XP line, the level-up line and the storage note. The step is `0.5 / (N − 1)` and the visible count is `min(N, floor(t / step) + 1)`. `t` is the sum of the frame times already drawn, so a long frame skips a step only when the step is under 0.1 s.

  | N | Step |
  |---|---|
  | 5 | 0.125 s |
  | 6 | 0.100 s |
  | 7 | 0.083 s |
  | 8 | 0.071 s |
  | 9 | 0.063 s |

- **Exit:** dismissal reports once, the duel calls `leave_fishing`, and Scene Flow's wipe (0.20 / 0.05 / 0.25 s) covers the card. The reveal clock stops once the exit is accepted, and the card keeps drawing what it had.
- **Timers:** only the reveal clock. There is no auto-dismiss, no blink, pulse or flash.
- **Reduce flashing on:** no reveal. Everything appears at once.

---

## Input Method Completeness Checklist

Gamepad is not a supported input, so its block is dropped. Unticked items are in Open Questions.

**Keyboard**
- [x] Every action is available by keyboard: E or Enter dismisses, and Esc does the same
- [x] Esc dismisses the card and never quits the game
- [x] N/A Tab order, focus ring and focus trap: nothing takes Tab focus. The card captures all input as a modal

**Mouse**
- [x] OK is at least 48 CSS px (about 193 × 48 CSS px at W 300)
- [x] A click on OK dismisses. A click on the action button does nothing, which is why OK exists
- [ ] Right-click behaviour is not defined (Open Questions)
- [x] N/A Hover states and scroll wheel: no hover interactions, and nothing scrolls

**Touch**
- [x] OK and the action button are at least 48 CSS px
- [x] Everything is achievable with one thumb in portrait
- [x] No swipe or long-press gestures

---

## Accessibility

Tier: Basic with four elevations (`design/accessibility-requirements.md`).

| Requirement | This screen |
|---|---|
| Keyboard-only path | E or Enter (or Esc) dismisses |
| Text contrast | All text on one opaque plate at 4.5:1 or better, over a dimmed backdrop |
| Minimum text size | One pixel font at 1×, with 2× for the banner and a short species name. Nothing smaller than 6 × 8 px glyphs |
| Colour independence | See the audit below |
| Reduced motion | Reduce flashing on shows the whole card at once |
| Flash limits | None. No blink, pulse or flash. The duel's catch flash is dropped |
| Reading time | The card has no timer and never auto-dismisses. The storage note stays as long as the card does. This closes the accessibility file's "reading time" check for this card |
| One-hand play | One tap to dismiss |
| Screen reader | NOT SOURCEABLE on a Web export |

**Colour-only audit for this screen**

| Signal | What it communicates | Non-colour backup |
|---|---|---|
| Banner | Caught or lost | The words, a solid or a plain plate, a solid or a dashed outline, ticks or crosses, a filled or a hollow fish |
| Stars | Fish quality | Filled against hollow stars, and the quality word |
| Rating chip | How hard the fish was | Tier word and chip shape |
| `+N XP` colour | Reward | Decoration only. The figure is text |
| Tags | A milestone | The words NEW SPECIES or NEW BEST |

---

## Localization Considerations

| Element | Limit | Risk at +40% |
|---|---|---|
| Tags line | 26 glyphs (156 px). "NEW BEST LENGTH+QUALITY" is 23 | **HIGH PRIORITY.** At +40% it is 32 glyphs, 192 px, so it needs two lines or a shorter wording |
| Banner (CAUGHT!, GOT AWAY) | 2× text in a 156 px band. English is 84 and 96 px | Medium. +40% is 118 and 134 px, which fits, but the 3-step plate sizes are tuned to English and must be recomputed |
| Species name | 12 glyphs at 2×, otherwise 1× up to 28, longer ends in `…` | Medium |
| Storage note | Two lines of 26 glyphs. English "The cooler cannot carry it" is 26 | Medium. +40% is 2 lines |
| Quality word | 10 glyphs (an assumption) | Low. The group is 33 + 6 + 6 × length px |
| `LEVEL UP! Lv N` and `+N XP` | 1× in a 156 px plate | Low |
| Length (`34 cm`) | A whole number and a unit | Use the locale's unit text |

All visible strings go through `tr()`. Banner, note and tag texts are whole patterns.

---

## Acceptance Criteria

Screenshots are retained in `production/qa/evidence/`, each at W 300 and W 1200.

- [ ] **Performance.** The card opens on the same frame the outcome is known, the banner draws on its first frame, and a dismiss press works on that first frame.
- [ ] **Layout.** At W 300, 390 and 1200 the plate stays inside the game area, never overlaps the OK rectangle, and the tallest plate (note, level-up and tags) ends above the action button's rectangle, which stays clear.
- [ ] **Caught content.** A stored catch with XP shows, in this order, CAUGHT!, the species with a fish glyph, stars and the quality word, the length as `{n} cm`, a rating chip and word, and `+N XP`.
- [ ] **Got away.** The card shows GOT AWAY, then only species, quality, length and rating. No XP, level-up, tag or storage note, even if the fish was worth XP.
- [ ] **Level up.** `LEVEL UP! Lv N` appears once with the final level, even when several levels were gained, and not at all when no level was gained.
- [ ] **Storage note.** With a full cooler, the note appears and the XP line still shows.
- [ ] **Tags.** A first catch of a species shows NEW SPECIES with its coins when coins were granted. A new best length shows NEW BEST LENGTH.
- [ ] **Reveal.** Items appear in steps over 0.5 s in the order above. With Reduce flashing on, everything appears at once.
- [ ] **Dismiss.** OK, E, Enter, Esc or the action button dismisses the card, including during the reveal. Two inputs in one frame dismiss once. A press held down from the fight does not dismiss it. Then the island appears through the wipe.
- [ ] **Give up.** Giving up in the pause menu shows no card.
- [ ] **Behind the card.** The duel's timer, meters, bars and readouts are not visible behind the card.
- [ ] **Missing data.** An unknown species id prints the id, a missing length drops its line, and the plate height never changes.
- [ ] **Accessibility.** In a greyscale capture CAUGHT! and GOT AWAY are distinguishable. Text measures 4.5:1 against the plate. OK is at least 48 CSS px.
- [ ] **Evidence captured.** Screenshots of: a caught fish with XP, a level-up with a tag, a got-away card, a storage note, and each of the plate heights.

---

## Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | No player journey map. Context on arrival is assumed from the GDDs | user | Before sign-off |
| 2 | The tags line (wording "NEW SPECIES! +N coins", "NEW BEST LENGTH", "NEW BEST QUALITY", "NEW BEST LENGTH+QUALITY"), the +14 px plate heights and up to 9 reveal items need card GDD amendment F2 and the Fishdex record fields | game-designer | Before epics |
| 3 | The duel now hides its readouts on the outcome tick (decision 2026-11-29). Change the Outcome row of the duel spec and its GDD note | ux-designer | Next duel spec edit |
| 4 | The Angler XP GDD says `+N XP` appears on the card's first reveal step, but the card shows it as item 6. Correct the Angler XP wording | game-designer | Before epics |
| 5 | A quick new press right after the outcome can dismiss the card before it is read, because it can be dismissed at any time. Playtest, then decide on a guard (card GDD Open Question 5) | game-designer | Phone playtest |
| 6 | The card GDD says "reduced motion", the library and accessibility file say "Reduce flashing". Unify the wording | ux-designer | Next edits |
| 7 | The card shows the fish's own rating, which can be a tier above the picker's for the same fish (card GDD Open Question 14). Add explanatory text? | game-designer | Phone playtest |
| 8 | Right-click behaviour on the card is not defined | Input | Before epics |
| 9 | The OK control's id, role and `tr()` key are not specified | Input, ui-programmer | Before epics |
| 10 | The fish glyph is generic. Per-species glyphs are not specified | art-director | `/asset-spec` |
| 11 | Contrast figures and the pixel font's glyphs are unverified (card GDD Open Questions 12 and 13) | ux-designer | Before the Polish gate |
| 12 | The result's persistent effects (`add_fish`, `award`, the Fishdex record) happen in the duel before the card opens. Flagged for the architecture team | technical-director | ADR |
| 13 | Update the library: the Reveal-and-Dismiss Card pattern doesn't list the tags line, the level-up line or the plate heights (+14 px with tags), and the storage note should be named as an instance of Notice / Result Line. The tags line is a new element | ux-designer | Next library edit |
