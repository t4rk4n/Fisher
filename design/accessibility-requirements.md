# Accessibility Requirements

> **Status**: In Review
> **Author**: user + ux-designer
> **Last Updated**: 2026-11-29
> **Template**: Accessibility Requirements

## Accessibility Tier Definition

### Tier Definitions

| Tier | Core Commitment | Typical Effort |
|------|----------------|----------------|
| **Basic** | Critical player-facing text is readable at standard resolution. No feature requires color discrimination alone. Volume controls exist for music, SFX, and voice independently. The game is completable without photosensitivity risk. | Low — primarily design constraints |
| **Standard** | All of Basic, plus: full input remapping on all platforms, subtitle support with speaker identification, adjustable text size, at least one colorblind mode, and no timed input that cannot be extended or toggled. | Medium — requires dedicated implementation work |
| **Comprehensive** | All of Standard, plus: screen reader support for menus, mono audio option, difficulty assist modes, HUD element repositioning, reduced motion mode, and visual indicators for all gameplay-critical audio. | High — requires platform API integration and significant UI architecture |
| **Exemplary** | All of Comprehensive, plus: full subtitle customization (font, size, color, background, position), high contrast mode, cognitive load assist tools, tactile/haptic alternatives for all audio-only cues, and external third-party accessibility audit. | Very High — requires dedicated accessibility budget and specialist consultation |

### This Project's Commitment

**Target Tier**: Basic, with named elevations (committed 2026-11-28).

**Rationale**: Fisher is a short-session 2D top-down fishing game played in portrait on phones, with touch as the primary input. Its barriers are small pixel text on a 180×320 view, fine touch targets, a timed 30 s hold-input duel and flashing cues, not fast reflexes or reading volume. The game has no audio, dialogue, NPCs or story text in scope, which removes subtitles, audio cues and speaker identification from the requirement set for now. Standard tier would add input remapping, a text-size setting, a colourblind mode and an extendable duel timer. None exists in any GDD, and each needs new design in Input, the Fishing Duel, the HUD and a settings screen, so committing to it now would make the Pre-Production gate depend on work that isn't designed. The design already meets Basic: every state carries a word, a shape or a brightness change besides colour, and keyboard and touch reach every action. Standard is revisited at the Vertical Slice gate.

**Features explicitly in scope (beyond tier baseline)**:
- **Reduce flashing setting** (a Comprehensive-tier feature): ring solid, flashes steady, expiring time steady inverted. The HUD has five flashing or pulsing cues, so the setting is cheap and removes the photosensitivity risk entirely.
- **48 CSS px touch targets with 8 CSS px gaps** on every control, on every screen (`touch_min`, `GAP_MIN`). Phones are the primary platform.
- **Keyboard and touch parity**: every action reachable on both, with no hover-only interaction.
- **4.5:1 text contrast** on opaque plates for undimmed text (a Standard-tier item, kept because the HUD GDD already requires it and the plates already meet the target on paper).

**Features explicitly out of scope** (each also appears in Known Intentional Limitations):
- Input remapping (keys fixed: WASD or arrows, E, Space, Enter, P, I, F, Esc).
- A text-size setting. The pixel font is fixed at 6×8 px glyphs and the game area scales to fit the screen.
- A colourblind mode. Words and shapes carry every colour-coded state instead.
- An extendable or toggleable duel timer or assist mode.
- Screen reader support. NOT SOURCEABLE: `docs/engine-reference/godot/` does not cover AccessKit behaviour on a Web export.
- High contrast mode, HUD repositioning, subtitles and audio alternatives (no audio or dialogue is in scope).

**Conditions that change this commitment**: adding any audio makes Basic's independent volume controls (music, SFX, voice) required. Adding dialogue makes subtitles required for Standard.

---

## Visual Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---|---|---|---|---|
| Minimum text size: HUD and menus | Basic | All text | Specified, unverified | One 6×8 px pixel font, nothing smaller. A line is 13 CSS px at W 300 and 17 at W 390, below the template's 20 px reference for Standard. Accepted at Basic. Judge on a real phone |
| Minimum text size: subtitles | N/A | | N/A | No dialogue in scope |
| Text contrast: UI text | Standard (kept) | All text on plates | Specified, unverified | 4.5:1 on opaque plates (HUD GDD rule 12). Dimmed inactive states are exempt. Measure with a contrast tool on final colours |
| Colorblind modes (protanopia, deuteranopia, tritanopia) | Standard | All colour-coded UI | Out of scope | Words and shapes carry every colour-coded state (audit below). No simulator has been run |
| Color-as-only-indicator audit | Basic | All UI | Specified | Table below |
| UI scaling | Standard | All UI | Out of scope | The game area scales to fit the screen; there is no player setting |
| High contrast mode | Comprehensive | | Out of scope | |
| Brightness/gamma control | Basic | Global | Out of scope | Limitation: device and OS brightness apply. See Known Intentional Limitations |
| Screen flash / strobe | Basic | HUD cues | Specified | Each cue covers under 1% of the game area. All five together are about 2% (hand arithmetic). At most 2.5 flashes a second, under the 3 per second guidance (recalled, unverified). No pre-launch warning screen (decision, 2026-11-28). Reduce flashing setting available |
| Motion/animation reduction | Standard (kept as Reduce flashing) | HUD flashes and pulses | Not Started | The setting makes the ring solid, the flashes steady, the expiring time steady inverted and the result card's reveal appear all at once. No screen shake, camera bob or parallax exists. Camera smooth-follow and walking animation stay |
| Subtitles (all four rows) | N/A | | N/A | No dialogue in scope |

### Color-as-Only-Indicator Audit

| Location | Color Signal | What It Communicates | Non-Color Backup | Status |
|---|---|---|---|---|
| Pool prompt card, picker, result card | Green, yellow, orange, red chip | Difficulty tier | Tier word and chip shape (circle, square, triangle, star) | Specified; simulation not run |
| Uncertain rating | Checker fill on the chip | A harder fish may bite | `?` after the word | Specified |
| Clock icon | Yellow sun, pale moon | Time of day | Four distinct shapes | Specified |
| Action button | Accent ring colour | Something to press | Brightness change from dimmed to full, and the ring's on/off blink | Specified |
| XP bar | Blue fill | Progress to next level | Bar length, `Lv N` text, `MAX` word at the cap | Specified |
| Coin total | Gold | Currency | Coin icon shape and the number | Specified |
| Quality stars (result card, Fishdex) | Filled or hollow star colour | Fish quality | Filled against hollow stars and the quality word | Specified |
| Highlighted list row | Highlight colour | Current selection | Outline and a drawn arrow | Specified |
| Fishdex undiscovered slot | Dimmed colours | Not caught yet | Flat glyph, `???` and "Not caught yet" | Specified |
| Caught or got away | Banner colour | Outcome | The words `CAUGHT!` or `GOT AWAY` and the banner shape | Specified |

---

## Motor Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---|---|---|---|---|
| Touch target size and spacing | Elevated | Every control, every screen | Specified | 48 CSS px hit area, 8 CSS px gap (`touch_min`, `GAP_MIN`), checked per screen |
| Keyboard and touch parity | Elevated | All actions | Specified | No hover-only interaction. Every action has a touch path and a key path |
| One-hand mode | Elevated | All gameplay | Specified, unverified | No feature needs two simultaneous inputs: movement and the action button are used in turn, and the duel is a hold anywhere outside the buttons (one thumb). Verify on a phone |
| Input method switching | Standard | Web | Specified | The action button shows or hides by last device (HUD GDD rule 10). No key hints exist to update |
| Full input remapping | Standard | All inputs | Out of scope | Keys fixed. See Known Intentional Limitations |
| Hold-to-press alternatives | Standard | The duel's `hold` | Out of scope | It is the only hold input and has no toggle form |
| Rapid input alternatives | Standard | | N/A | No input needs repeated presses |
| Input timing adjustments | Standard | The duel | Out of scope | The fight is a fixed 30 s. `DUEL_TIME` is designer-tunable (safe range 26–40 s), not player-adjustable |
| Aim assist, platforming assists | Standard | | N/A | No aiming or platforming |
| Auto-run / movement assists | Standard | Movement | Out of scope | Movement needs the stick or key held, single speed |
| HUD element repositioning | Comprehensive | | Out of scope | |

---

## Cognitive Accessibility

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---|---|---|---|---|
| Pause anywhere | Basic | All gameplay states | Specified | A pause button in the Island and the Duel, P and Esc on keyboard. Not pausable during a transition (about 0.5 s), boot or an error screen, because nothing is running there. The picker and result card are modals with no timer |
| Reading time for UI | Standard | Auto-dismissing text | Specified | No HUD text auto-dismisses and HUD cues are not actionable. The picker's notice line and the result card's storage note have no timer and persist until replaced or dismissed (`design/ux/lure-picker.md`, `design/ux/catch-result-card.md`, 2026-11-29). Still to verify in a build |
| Difficulty options | Standard | The duel | Out of scope | Difficulty comes from gear and lure and is shown as a rating before every cast. No assist mode |
| Navigation assists | Standard | World | Out of scope | No pool map (game brief). A prompt appears within 5 tiles of a pool |
| Tutorial persistence, objective clarity | Standard | | N/A | No tutorials or quests in scope; the HUD shows no tutorial text |
| Visual indicators for audio-only information | Standard | | N/A | No audio |
| Cognitive load documentation | Comprehensive | | Out of scope | |

---

## Auditory Accessibility

No audio is in scope (game brief: "Out of scope — Audio"), so every row below is N/A until audio is scheduled.

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---|---|---|---|---|
| Independent volume controls | Basic | Music, SFX, voice buses | N/A now | Becomes Not Started and required the moment any audio is added |
| Subtitles, closed captions, mono audio, directional-audio indicators, hearing-aid mode | Basic to Comprehensive | | N/A | No dialogue or audio |

### Gameplay-Critical SFX Audit

No sound effects are in scope, so there are none to audit. Fill this table when audio is scheduled.

| Sound Effect | What It Communicates | Visual Backup | Caption Required | Status |
|---|---|---|---|---|
| None in scope | | | | N/A |

---

## Platform Accessibility API Integration

| Platform | API / Standard | Features Planned | Status | Notes |
|---|---|---|---|---|
| Web, desktop browsers | Browser accessibility tree (ARIA), browser zoom | None committed | Not assessed | NOT SOURCEABLE: `docs/engine-reference/godot/` does not cover AccessKit or the accessibility tree on a Web export. Browser zoom changes the window size, and the game area refits, so text keeps its proportion |
| Web, phone browsers | VoiceOver, TalkBack against the page | None committed | Not assessed | NOT SOURCEABLE for the same reason. The game draws to a canvas |
| OS reduced-motion preference | `prefers-reduced-motion` | Possibly default Reduce flashing from it | Not assessed | NOT SOURCEABLE whether the Web export can read it. See Open Questions |
| Xbox, PlayStation, Steam, native iOS and Android | Platform accessibility APIs | None | N/A | Not release targets (Web only) |

---

## Per-Feature Accessibility Matrix

| System | Visual | Motor | Cognitive | Auditory | Addressed | Notes |
|---|---|---|---|---|---|---|
| Input & Touch Controls | Joystick shown only while touched | 48 px targets, one-hand, no remapping | None | None | Partial | Remapping out of scope |
| Island World & Collision | None | None | Pools found by exploring | None | Yes | No pool map (brief) |
| Scene Flow & Transitions | Full-screen wipe on every transition | None | Pause menu, error screens | None | Partial | Wipe is one sweep, not repeated. Verify it has no flash (test plan). Error screens: UX spec written (`design/ux/boot-error.md`, colour-as-only audit done): 48 CSS px buttons, no motion, no timers, not pausable. Keyboard path via `nav` in the Error context needs the Input amendment. Contrast and colour-blind checks pending |
| World Clock | Phase icon, four shapes | None | None | None | Yes | |
| Camera & Portrait Viewport | Fixed 6×8 px text scaled to fit | None | None | None | Partial | No text-size setting |
| Player Character & Movement | None | Stick or key held to move | None | None | Partial | No auto-run |
| Pool Spawner | None | None | Pools expire on timers | None | Yes | Time left is shown on the card |
| Pool Interaction & Entry | Prompt card | Reach of 5 tiles | None | None | Yes | |
| Fishing Duel | Bars and marker | Timed 30 s hold | Track bar, marker and timer | None | Partial | UX spec written (`fishing-duel-hud.md`, colour-as-only audit done). Contrast, colour-blind and flash checks pending. The fixed 30 s timer is a recorded limitation |
| Catch Roller | None | None | None | None | N/A | Pure data |
| Difficulty Rating | Tier colours | None | Rating shown before each cast | None | Yes | Word and shape always shown |
| Fish & Pool Data | Colour names | None | None | None | Yes | Names shown as words |
| Angler XP & Level | XP bar | None | None | None | Yes | `Lv N` text and `MAX` word |
| Fishdex | Locked slots, star quality | None | Completion tracking | None | Partial | UX spec not authored |
| Gear & Stat Engine | Stats as numbers | None | Seven stats to compare | None | Yes | Numbers with signed changes, never colour alone |
| Lures | None | None | None | None | N/A | |
| Hats | None | None | None | None | N/A | |
| Inventory & Currency | Coin total | None | None | None | Yes | |
| Shop | None | None | Confirm on big spends | None | Yes | |
| Save & Load | None | None | Failure notices | None | Partial | UX spec written (`design/ux/boot-error.md`, colour-as-only audit done): failure notices placed as a one-time Notice Modal (HUD Open Question 8 resolved), 48 CSS px buttons, no motion, no timers. Keyboard path via `nav` in the Error context needs the Input amendment. Contrast and colour-blind checks pending |
| HUD & Interaction Prompt | Contrast, flashes | 48 px targets | None | None | Partial | Spec in review; contrast, colour-blind and flash checks unverified |
| Lure Picker & Catch Result | Highlight, stars, banner | 48 px targets | Notice and storage lines | None | Partial | UX specs written (`lure-picker.md`, `catch-result-card.md`, colour-as-only audits done). Keyboard lure choice needs Input amendment L2. Contrast and colour-blind checks pending |
| Inventory & Equipment Screen | Stat deltas | 48 px targets | Seven-stat comparison | None | Partial | UX spec written (`inventory-equipment-screen.md`, colour-as-only audit done). Contrast and colour-blind checks pending |
| Shop & Fishdex Screens | Lists | 48 px targets | Confirm, refusal words | None | Partial | Shop UX spec written (`shop.md`, colour-as-only audit done). Fishdex UX spec not authored. Contrast and colour-blind checks pending |

---

## Accessibility Test Plan

| Feature | Test Method | Test Cases | Pass Criteria | Responsible | Status |
|---|---|---|---|---|---|
| Text contrast | Automated: contrast tool on screenshots | Every text and plate pair, undimmed, at W 300 and 390 | All at least 4.5:1 | ux-designer | Not Started |
| Colour-as-only audit | Manual: greyscale and Coblis capture of each screen | Rating chips, clock, action button states, stars, highlights | Every tier, phase and state still distinguishable | ux-designer | Not Started |
| Flash audit | Manual: screen recording measured frame by frame | Coin, level and phase flashes, expiring pulse, Ready ring, and the scene wipe | At most 3 flashes a second, each cue under 1% of the area, the wipe has no flash | qa-tester | Not Started |
| Reduce flashing | Manual: setting on, play one island loop | All five HUD cues and the result card reveal (the scene wipe belongs to Scene Flow and is covered by the flash audit above) | Ring solid, no alternating element, card lines appear at once | qa-tester | Not Started |
| Touch targets | Automated: geometry test | Every registered rectangle at W 300, 390, 1200 | Hit area at least 48 CSS px, gap at least 8 CSS px | qa-tester | Not Started |
| One-hand play | Manual: a full loop with one thumb | Walk, fish, open the Bag, sell | Completable without two simultaneous inputs | qa-tester | Not Started |
| Keyboard parity | Manual: keyboard only | Every action reachable | No action needs touch | qa-tester | Not Started |
| Text legibility | Manual: a real phone | Smallest text at the narrowest width | Readable at arm's length without zoom | ux-designer | Not Started |
| Pause anywhere | Manual: try in each context | Island, duel, picker, card, boot, error | Pause works wherever the HUD shows a pause button; other restrictions match the documented list | qa-tester | Not Started |
| User testing | Optional: players using one hand or with colour-vision deficiency | A full session | No session-stopping confusion | producer | Not Started |

---

## Known Intentional Limitations

| Feature | Tier Required | Why Not Included | Risk / Impact | Mitigation |
|---|---|---|---|---|
| Input remapping | Standard | Not designed in any GDD; needs Input, a settings screen and persistence | Players who need other keys can't change them | Touch and keyboard both reach every action |
| Text-size setting, UI scaling | Standard | Fixed pixel font; the game area scales to fit | Low-vision players can't enlarge text | Browser zoom refits the game area; 4.5:1 contrast. Revisit at the Vertical Slice gate |
| Colourblind mode | Standard | Words and shapes already carry every colour-coded state | Colour-blind players rely on shapes, not a recoloured palette | Colour-as-only audit; simulator check pending |
| Duel timer assist, hold toggle | Standard | The duel is a fixed 30 s fight with a hold input | Players who can't hold or react in time may fail fights | Rating shown before each cast; the player can walk away; revisit |
| Screen reader | Comprehensive | NOT SOURCEABLE on a Web export | Blind players can't use the game | None yet. Resolve in an ADR |
| High contrast mode, HUD repositioning | Comprehensive | Out of tier | Players with low vision or limited reach | Opaque plates and top-strip controls |
| Brightness/gamma control | Basic | No settings screen exists; device brightness applies | Players in bright or dark rooms adjust the device | Revisit when a settings screen exists |
| Photosensitivity warning screen | Basic | Needs a new boot state and a save flag; flashes are small and slow | A photosensitive player gets no advance notice | Flash audit, 3 per second cap and Reduce flashing |
| Difficulty assist, navigation assists | Standard | Difficulty is gear and lure; no pool map | Players who struggle with the duel or finding pools | Rating before each cast; pool prompt within 5 tiles |
| Audio features | Basic to Comprehensive | No audio in scope | None now | Required before any audio ships |

---

## Audit History

| Date | Auditor | Type | Scope | Findings Summary | Status |
|---|---|---|---|---|---|
| 2026-11-28 | Internal: ux-designer (this session) | Tier commitment | HUD spec and the GDDs' UI Requirements | Tier committed at Basic with four elevations. No measurements taken: contrast, colour-blind and flash checks are all unverified | Open |
| 2026-11-28 | Internal: `/ux-review` | Spec review | `design/ux/hud.md` | First run: accessibility NOT ASSESSED for lack of a tier. After this document: APPROVED, accessibility compliant at spec level only. Contrast, colour-blind, flash and phone-legibility measurements still unrun | Spec approved; measurements open |
| 2026-11-29 | Internal: ux-designer (this session) | Spec changeset | `design/ux/boot-error.md` and the UX specs that state the action button's rectangle | Boot-error spec approved (keyboard path via `nav` needs the Input amendment, 48 CSS px buttons, colour independence, no motion, no timers). Reduce flashing scope widened to the duel's chevrons, ripples and hold hint, and the result card shown at once. Action-button rectangle corrected to x 127–175, y 267–315 at W 300 (Input F6). No measurements taken | Spec approved; measurements open |

---

## External Resources

| Resource | URL | Relevance |
|---|---|---|
| WCAG 2.1 | https://www.w3.org/TR/WCAG21/ | Contrast ratios and text sizing |
| Game Accessibility Guidelines | https://gameaccessibilityguidelines.com | Game-specific checklist by category and cost |
| AbleGamers Player Panel | https://ablegamers.org/player-panel/ | User testing with disabled players |
| Colour Blindness Simulator (Coblis) | https://www.color-blindness.com/coblis-color-blindness-simulator/ | Colour-blind checks on screenshots |
| Accessible Games Database | https://accessible.games | Examples of accessible design decisions |

The Xbox, PlayStation and CVAA entries in the template are omitted because they aren't release targets or relevant features.

---

## Open Questions

| Question | Owner | Deadline | Resolution |
|---|---|---|---|
| Does Godot 4.7's AccessKit work on a Web export, and what does it expose? | technical-director | Before the architecture ADR | Unresolved (NOT SOURCEABLE) |
| Can the Web export read `prefers-reduced-motion` to default Reduce flashing? | technical-director | Before the architecture ADR | Unresolved (NOT SOURCEABLE) |
| Where does Reduce flashing persist and where is it toggled? (HUD Open Question 5) | producer | Before epics | Unresolved |
| Contrast, colour-blind and flash checks are unverified | ux-designer | Before the Polish gate | Unresolved |
| Is the 6×8 px font legible on real phones (13 CSS px lines at W 300)? | ux-designer | Phone playtest | Unresolved |
| Revisit Standard tier | producer | Vertical Slice gate | Unresolved |
| Does the scene wipe contain a flash? | ux-designer | Scene Flow UX spec | Unresolved |
