# Scene Flow & Transitions

> **Status**: In Review (revised 2026-11-17 after the first /design-review: the Error context, `set_context(context, modal_kind)`, the pause and error screen controls and the boot-table list are applied; needs re-review)
> **Author**: user + agents
> **Last Updated**: 2026-11-29 (amendment SL1 applied in part: the second BootError button, the Start over confirm, the plain message plus details block, and the restored-save notice)
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None (no pillars file exists yet)

## Summary

Scene Flow & Transitions decides whether the island, the fishing scene or a menu is in control at any moment, switches between the island and the fishing scene with a half-second wipe, and sets the input context that goes with each. It freezes the world while the player is fishing, paused or in a menu, and returns the player to exactly where they left off with a short cooldown against accidental re-entry. The player only feels clean hand-offs: nothing runs behind their back, and no stray press can forfeit a fish.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Input & Touch Controls, Island World & Collision (soft)`

## Overview

Scene Flow & Transitions decides which part of the game is on screen and in control at any moment: the island, a fishing duel, or a menu on top of either. It switches between them with a short transition, tells the Input system the current input context, and freezes the world (the clock and the pool timers) whenever the player is fishing or in a menu. It also owns the rules for coming back to the island after a duel: where the player stands, and that the used pool fades away.

Players feel it only as clean hand-offs: walk up, press the button, the view changes to the water, and afterwards they are back on the shore with nothing lost and nothing running behind their back. It exists because the game is two modes joined by a catch, and without one owner for the hand-off, every system would guess when the world is paused, which input is live, and what happens when the player leaves a duel half-way. Implementation choices (swapping scenes versus layering one over another, the engine's scene-change API, loading) are not decided here and become an ADR.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. Modes, the modal slot and transitions.** At any moment exactly one **mode** is active: **Island** (walking the island) or **Fishing** (the fishing scene, which holds the lure choice, the cast, the wait, the fight and the result). At most one **modal** may be open on top of the active mode (the pause menu, the inventory, the Fishdex, the shop, the lure picker, the result card); there is no stacking. A **transition** carries the player between the two modes. The island's state (the player's position and facing, the live pools, the world clock) is preserved while Fishing is active; nothing about the island is reloaded or reset by a duel.

**2. The input context is derived, and Scene Flow is its only setter.** Scene Flow calls the Input system's `set_context(context, modal_kind)` whenever the pair (context, `modal_kind`) below changes, and no other system calls it. `modal_kind` is passed with Modal only: it is `inventory`, `fishdex` or `pause` for those screens and `other` for `shop`, `lure_picker`, `result_card` and the restored-save notice. A same-tick swap of one modal for another keeps the context Modal but changes `modal_kind`, so it is still a call (Input then only updates the kind and keeps held inputs). Setting the pair that is already active does nothing (Input GDD).

| Condition (first match wins) | Input context |
|---|---|
| An error screen (BootError, TransitionError) is shown | Error |
| A transition is running, or the game is booting | Disabled |
| A modal is open | Modal |
| Mode is Island | Overworld |
| Mode is Fishing | Duel |

Scene Flow also publishes the read-only values `mode`, `modal_kind` (or none) and `transition_running`; the HUD is hidden while `transition_running` is true and whenever the context is Disabled or Error (HUD H2).

**3. The world is frozen unless it is running.** Two read-only flags are published for other systems:
- `world_running` is true only when the mode is Island, no modal is open and no transition is running.
- `duel_running` is true only when the mode is Fishing, no modal is open and no transition is running.

When `world_running` is false the World Clock does not advance, the Pool Spawner's pool lifetimes and respawn delays do not advance, and the player does not move. When `duel_running` is false the duel's 30-second timer and bar simulation do not advance. Time that passes while the game is hidden counts for at most one clamped frame, never more (Formulas F3). Scene Flow publishes the clamped frame time once per frame (`dt_used`, `world_dt` and `duel_dt`), and other systems use those values instead of their own delta.

**4. Entering the fishing scene.** Pool Interaction & Entry requests `enter_fishing(pool)` when the player presses interact near a pool and is able to fish. Scene Flow accepts the request only if the mode is Island, no modal is open, no transition is running and `reprompt_blocked` is false; otherwise it refuses and nothing changes. The refusal reasons, checked in this order, are `unknown_pool`, `wrong_state` (Boot or an error screen), `transition_running`, `modal_open`, `already_fishing` and `reprompt_blocked`. On acceptance:
1. The context becomes Disabled before the call returns, and the transition's wipe-out begins.
2. On the tick after the first fully covered tick, the island is frozen in place, the Fishing mode becomes active and receives the whole pool record (its `id`, type and size).
3. The wipe-in reveals the fishing scene.
4. Fishing declares the lure picker as its entry modal. It is pending during the transition and opens atomically at the moment the wipe-in ends, as an explicit exception to the rule that no modal opens during a transition; it is not drawn under the wipe-in. The context after the transition is computed with it already open, giving Modal and never a one-frame Duel context.

**5. Leaving the fishing scene.** Every exit is one call, `leave_fishing(outcome)`, with an outcome of `caught`, `escaped` or `cancelled`. There are three ways in:

| Way out | Outcome | Effect on the pool |
|---|---|---|
| The result card is dismissed | `caught` or `escaped` (as reported by the duel) | The pool was marked used when the lure was confirmed; it fades out on the island |
| The player backs out at the lure picker, before confirming | `cancelled` | Nothing was spent; the pool stays |
| The player chooses Give up in the pause menu during a duel | `escaped` | The fish escapes; the lure and the pool stay spent |

Scene Flow accepts `leave_fishing` only when the mode is Fishing, no transition is running and the outcome is one of the three values above; any other value is refused as `invalid_outcome`. It records the outcome for the autosave hook and does not otherwise act on it: applying the result (XP, the cooler, marking the pool used) is the Fishing Duel's job before it calls `leave_fishing`. It accepts the call whatever modal is open. **Callers:** the Fishing Duel calls it for `caught`, for `escaped` after a lost fish and for `cancelled` at the picker; this system's own pause menu calls it for Give up (rule 13). Accepting it closes the modal slot logically; the result card or pause menu may still be visible under the wipe until the screen is covered. The sequence mirrors entering: context Disabled, wipe-out, the Fishing mode ends, the Island mode becomes active with its preserved state, wipe-in, then context Overworld.

**6. Returning to the island.** The player reappears at exactly the position and facing they left from; that position was walkable and is unchanged. For `REPROMPT_COOLDOWN` seconds of running world time after control returns, Pool Interaction & Entry may not offer or accept a new pool entry, so a held interact press cannot re-enter a pool (Formulas F2). Scene Flow publishes this as the read-only flag `reprompt_blocked`. A used pool is fading out and cannot be entered anyway; its fade starts when `world_running` becomes true, after the wipe-in, not during it.

**7. The pause menu and `back`.** The pause menu is a modal.
- `menu(pause)` opens it in the Overworld and Duel contexts.
- `back` also opens it in both, in a duel too, so that no stray tap can forfeit a fish.
- It offers **Resume**, and during a duel also **Give up** (rule 5). `back`, `menu(pause)` and Resume close it.
- While it is open, `world_running` and `duel_running` are false, so everything is frozen.
- If the game loses focus during a running duel, the pause menu opens automatically. On the island nothing opens, and during a transition nothing opens either; the transition effectively freezes through the frame clamp (Formulas F3).

**8. Other modals.** `menu(inventory)` and `menu(fishdex)` open their screens only in the Overworld context (Input GDD). The lure picker opens as the entry modal of the Fishing mode. The result card opens when the duel ends. The shop opens by a request from whichever system owns interaction at the shop door (Open Questions). Any system opens a modal with `open_modal(kind)`, accepted only when the slot is empty, no transition is running and the kind is allowed in the active mode, and closes it with `close_modal()`; otherwise the request is refused with its reason (`slot_occupied`, `transition_running`, `wrong_state`, `wrong_mode`, `unknown_kind`, or `no_modal` for a close). The lure picker never uses `open_modal`; it opens only through the entry-modal path of rule 4.

| Kind | Allowed in mode |
|---|---|
| `pause` | Island, Fishing |
| `inventory`, `fishdex`, `shop` | Island |
| `result_card` | Fishing |
| `lure_picker` | Fishing, through the entry-modal path only |

**What closes a modal.** `back` always closes the open modal. A screen's own menu key (I, F or P) also closes its screen; any other menu key is ignored while a modal is open. Closing the lure picker without confirming is `cancelled` (rule 5); closing the result card is the same as its confirm; closing the pause menu resumes. Scene Flow owns whether a modal is open and these closing rules; the screens own their content.

**9. Booting.** At start the game is in Boot with the context Disabled. Scene Flow asks the Island World & Collision system to load and validate the map and asks every other **boot table** to load, waits until all of them are Ready, then (when it exists) loads the save, and then enters the Island mode with no transition. The **boot tables** are the data tables whose owners register a loader with Scene Flow. Today they are the island map (Island World & Collision), Fish & Pool Data, the Camera & Portrait Viewport constants, the Angler XP & Level curve data, the Fishdex constants and the Hats table; a system with a new table joins by registering, with no change here. A table that ends Invalid does not start the game: Scene Flow shows an error screen with a plain-sentence message for the player and a details block for the developer that lists every failure as its code, table, row id and field (for the map, `island_start_allowed` is false and the failed check and its subject are named), and offers **Retry**, which discards the island's live state, reloads **every** boot table and restarts from Boot; progress comes from the save. A load that has not finished when `SWITCH_TIMEOUT` seconds have elapsed since the boot loads began, for the set as a whole, also ends in BootError. A missing save starts a new game, while a save that exists but cannot be read ends in BootError and never silently starts a new game (provisional until the Save & Load GDD). A save whose two copies are both damaged also offers **Start over** (rule 13, amendment SL1). When the load restored the previous copy, the first Island frame opens the one-time restored-save notice (rule 13).

**10. One thing at a time.** A transition cannot be skipped, interrupted or queued. While one is running, `enter_fishing`, `leave_fishing` and `open_modal` are refused and input is Disabled. A refused request has no side effects and returns the reason.

**11. A switch that never finishes.** If the mode switch during a transition has not completed when `SWITCH_TIMEOUT` seconds of the hold have elapsed (the boundary counts), Scene Flow stops the transition and shows an error screen with a plain message and a details block naming what was being switched to, with **Retry**, which discards the island's live state and restarts from Boot. The message says "Retry reloads your last save". A switch that reports a failure (rather than hanging) enters TransitionError at once. The game never waits at full cover indefinitely.

**12. The order inside one frame.** Each frame does these steps in this order:
1. Clamp the raw frame time to `dt_used` (Formulas F3).
2. Process requests and input events in the order they arrived (`enter_fishing`, `leave_fishing`, `open_modal`, `close_modal`, `back`, menu presses, focus changes). Each is accepted or refused against the state the earlier ones left.
3. Advance the transition, if one is running: `phase_t` grows by `dt_used` and at most one phase change happens.
4. Start the mode switch on the tick after the first fully covered tick; finish it when it reports done; apply the timeout.
5. Derive the state, the flags and the input context, and call `set_context` if the context changed.
6. Compute `world_dt` and `duel_dt` from this frame's flags, and the cooldown (Formulas F2). On the frame control returns to the island the cooldown is set and not decremented.
7. Publish `dt_used`, `world_dt`, `duel_dt` and the flags once. The island and the duel then update using them.

Because events (step 2) come before the world and duel update (step 7), a focus loss that arrives in the same frame the duel would end opens the pause menu first, `duel_running` is false that frame, and the duel does not end. If the result card is already open, a focus loss is ignored because the slot is occupied.

**13. The controls of the pause menu, the error screens and the restored-save notice.** Scene Flow owns these screens and registers their buttons with Input as the screen owner `scene_flow`: `set_buttons(owner, list)` in the frame the screen opens and `clear_buttons(owner)` when it closes (Input Core Rule 9). Input accepts a screen owner's call only in Modal and Error.
- **Pause menu** (context Modal, `modal_kind` `pause`). **Resume** (id `resume`, role `confirm`) and, only when the mode is Fishing, **Give up** (id `give_up`, role `item`), both with signal `pick`. Each hit area is at least `touch_min` with at least 8 px between them, and the action button's rectangle is kept clear (HUD H2). The highlight is kept here, not in Input. It starts on Resume; `nav` moves it one entry and does nothing at either end (no wrap); `interact` (E, Enter or the action button) applies the highlighted entry; `pick` applies the entry whose id it names, at once, without moving the highlight first. `back`, `menu(pause)` and Resume close the menu. Give up calls `leave_fishing(escaped)` (rule 5). Resume is the default so that a stray confirm never forfeits a fish. On the island there is one entry and `nav` does nothing.
- **BootError and TransitionError** (context Error, no `modal_kind`). Each shows a plain-sentence message for the player and a details block for the developer (the failed check, table, row, field, code or target). **Retry** (id `retry`, role `confirm`, signal `pick`) is on every error screen and stays one press: it discards the island's live state and restarts from Boot (rules 9 and 11). TransitionError's message says "Retry reloads your last save". A BootError for a damaged save (`save_damaged`) also has **Start over**, and an in-screen confirm state of its own. The confirm is not a modal and the modal rules are unchanged. Pressing Start over replaces the buttons with a prompt and two buttons, "Erase and start over" and "Cancel". Cancel returns to the main error screen and erases nothing. "Erase and start over" calls Save & Load's `start_over()`, which erases both copies, starts a new game and saves it (amendment SL1). The other save errors (`save_too_new`, `save_unsupported`, `storage_unavailable`) offer Retry only. When a screen has more than one button, `nav` moves a highlight kept here (Input Core Rule 2, Error). It starts on Retry, and on Cancel in the confirm, and it does not wrap. `interact` presses the highlighted button, and `pick` presses the button it names. The HUD action button never follows the highlight: it always presses Retry on the main screen and Cancel in the confirm. "Erase and start over" fires only from a `pick` on its own button or from `interact` while it is highlighted. `back` and `menu` do nothing there, nothing else is reachable, and the action button's rectangle is kept clear. The ids and roles of the new controls are Open Question 12.
- **Restored-save notice** (context Modal, `modal_kind` `other`). When the load result's `notice` is `restored_previous`, Scene Flow itself opens this one-time modal on the first Island frame, not through `open_modal`, so the context on that frame is Modal and not Overworld. It shows a short plain sentence and one **OK** button. OK, `interact` (E, Enter or the action button) and `back` (Esc) close it. It has no timer. It is shown once, for the load that restored the previous copy; Save & Load saves at once, so the next launch has no notice. While it is open the world is frozen like under any modal (rule 3). Its button id and role are Open Question 12.
- The layout of the buttons and the wording are the UX spec's (`design/ux/boot-error.md`).

### States and Transitions

**Game flow** (modal slot, below, is independent):

| State | Context | Enters when | Leaves when |
|---|---|---|---|
| Boot | Disabled | The game starts, or Retry is chosen | The map and every boot table are Ready and any save is loaded (to Island), or a boot table is Invalid, a load times out or a save is unreadable (to BootError) |
| BootError | Error | A boot table is Invalid (the map included), a boot load times out, or a save is unreadable | Retry is chosen (back to Boot, discarding live island state), or, for a damaged save, Start over is confirmed and `start_over()` returns ok (to Island; a failure keeps the BootError). Start over and Cancel move only between the main screen and its confirm, inside BootError |
| TransitionError | Error | A mode switch reaches `SWITCH_TIMEOUT` | Retry is chosen (back to Boot, discarding live island state) |
| Island | Overworld | Boot completes, or a return transition ends | `enter_fishing` is accepted (to ToFishing) |
| ToFishing | Disabled | `enter_fishing` accepted | The wipe-in ends (to Fishing), or the switch times out (to TransitionError) |
| Fishing | Duel | The wipe-in of ToFishing ends | `leave_fishing` is accepted (to ToIsland) |
| ToIsland | Disabled | `leave_fishing` accepted | The wipe-in ends (to Island), or the switch times out (to TransitionError) |

**Modal slot** (valid only in Island and Fishing, never during Boot, BootError or a transition):

| State | Enters when | Leaves when |
|---|---|---|
| Closed | Start, or the open modal closes | `open_modal` accepted, or the pause key or `back` opens the pause menu |
| Open(kind) | A modal opens | `close_modal`, or `back`, or the screen's own menu key closes it |

**Transition** (used by ToFishing and ToIsland): wipe-out → hold at full cover (the mode switch happens here; the hold lasts as long as the switch needs) → wipe-in. Timings are in Formulas F1.

**Input context changes made by this system** match the Input GDD's table: Overworld ↔ Modal, Overworld → Disabled (ToFishing), Disabled → Duel or Modal (end of ToFishing), Duel ↔ Modal (pause, result card), Modal → Disabled (leaving), Disabled → Overworld (end of ToIsland), Disabled → Error (a boot load or a mode switch fails), Error → Disabled (Retry), and Modal → Modal (a modal swap that changes only `modal_kind`).

### Interactions with Other Systems

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Input & Touch Controls | Calls and reads | `set_context(context, modal_kind)` on every change of the derived (context, `modal_kind`) pair; `set_buttons` and `clear_buttons` as the screen owner `scene_flow` for the pause menu and the error screens (rule 13); reads `nav`, `interact`, `pick`, `back` and `menu` | Input defines them; this system is the only caller of `set_context` |
| Island World & Collision | Calls and reads | Requests the map load at Boot; reads `island_start_allowed` | Island defines the load and the result |
| Pool Interaction & Entry | Called by, and read by | `enter_fishing(pool)` is accepted or refused; `reprompt_blocked` is published | This system defines both |
| Fishing Duel | Calls, receives and reads | Receives the whole pool record on entry; declares the lure picker as the entry modal; opens and closes the result card; calls `leave_fishing(outcome)`; reads `duel_running` | This system defines the entry, exit and flags |
| World Clock | Receives an input | `world_dt` each frame (zero while frozen), supplied by the game loop | This system defines `world_dt`; the wiring is an architecture decision |
| Pool Spawner | Receives an input | `world_dt` each frame (zero while frozen), for lifetimes and respawn delays | This system defines `world_dt`; the wiring is an architecture decision |
| Player Character & Movement | Indirect | Its position and facing are preserved across a duel; movement is zero outside the Overworld context through Input | Player owns its state |
| Inventory & Equipment Screen, Shop & Fishdex Screens | Call | `open_modal(kind)` and `close_modal()` | This system defines both |
| Lure Picker & Catch Result | Called through the duel | The picker opens through the entry-modal path and never calls `open_modal` or `close_modal`; the Fishing Duel opens and closes the result card | This system defines the entry-modal path |
| HUD & Interaction Prompt | Reads | The HUD calls neither `open_modal` nor `close_modal`: its pause button publishes `menu(pause)` through Input and this system opens the menu; the HUD is hidden during transitions and in every Disabled or Error context | The HUD owns its buttons |
| Save & Load | Called by (provisional) | Loads the save during Boot; calls `start_over()` when Start over is confirmed; opens the restored-save notice when the load result says so; whether an autosave happens when leaving the fishing scene is an Open Question | Save & Load owns the data |
| Fish & Pool Data, Camera & Portrait Viewport, Angler XP & Level, Fishdex, Hats | Boot tables | Each registers a loader; Boot waits for Ready, and an Invalid result ends boot in BootError (rule 9) | Each owner defines its table and its failures |
| Camera & Portrait Viewport | Reads | `view_width` and `view_height` (180 × 320, registry), the size the wipe covers | Camera defines them |

Input, Island, Pool Interaction, Fishing Duel, Lure Picker, HUD, World Clock, Pool Spawner and Player Character now have GDDs; the Inventory & Equipment Screen, Shop & Fishdex Screens and Save & Load do not, so those interfaces stay **provisional**. Several readers of this system's flags are not listed as dependents in the systems index; see Dependencies.

## Formulas

> Constants marked `data file` are tuning values and live in external config, never hardcoded. The tuning data must contain every constant it defines; a missing, unknown or wrongly typed key is an error naming the key, never a silent default. Every timer in this system advances by the clamped frame time `dt_used` (F3), never by the raw frame time.

**Constants.**

| Constant | Default | Safe range | Source | Used for |
|---|---|---|---|---|
| `T_OUT` | 0.20 s | 0.15–0.30 | data file | Wipe-out duration |
| `T_HOLD_MIN` | 0.05 s | 0.034–0.10 | data file | Minimum hold at full cover (at least 2 frames so a covered frame is always drawn) |
| `T_IN` | 0.25 s | 0.15–0.35 | data file | Wipe-in duration |
| `REPROMPT_COOLDOWN` | 0.5 s | 0.3–1.0 | data file | Pool re-entry cooldown after returning |
| `MAX_FRAME_DT` | 0.1 s | 0.05–0.25 | data file | Frame-time clamp |
| `SWITCH_TIMEOUT` | 5 s | 2–10 | data file | A mode switch or a boot load that never finishes |
| `view_width` | 180 px | fixed | registry (Camera & Portrait Viewport) | Wipe width: the full internal render width, HUD included; read, never a key of this system's data file |
| Modal slots | 1 | fixed | constant | At most one modal at a time |

### F1. Transition timeline

The transition is a three-phase machine (Out, Hold, In) with a per-phase timer `phase_t`, reset at each phase change and advanced by `dt_used` every frame.

The transition_coverage formulas are defined as:

`Out → Hold when phase_t ≥ T_OUT` · `Hold → In when switch_done and phase_t ≥ T_HOLD_MIN` · `In → finished when phase_t ≥ T_IN` · `c = min(1, phase_t / T_OUT)` (Out), `c = 1` (Hold), `c = max(0, 1 − phase_t / T_IN)` (In) · `cover_px = round(c · view_width)` (a tie rounds up) · Out: covered columns `[0, cover_px)`; In: covered columns `[view_width − cover_px, view_width)` · `T_hold = max(T_HOLD_MIN, t_switch)` · `T_total = T_OUT + T_hold + T_IN`

**Phase rules.** At most one phase change per frame, and no leftover time carries across a change. This guarantees that at least one fully covered frame is drawn before the mode switch starts, even after a long frame. The switch starts on the tick after the first tick whose coverage is 1, so at least one fully covered frame has been presented before it; `switch_done` is set by the switch itself, so the hold is completion-based, not a timer.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| phase_t | float s | 0 to the phase length (plus one frame of overshoot) | calculated | Time in the current phase |
| dt_used | float s | 0–0.1 | calculated (F3) | Clamped frame time |
| switch_done | bool | false, true | event | The new mode is ready |
| t_switch | float s | 0 to SWITCH_TIMEOUT | measured | Time from the first Hold frame to `switch_done` |
| c | float | 0–1 | calculated | Coverage fraction |
| cover_px | int | 0–180 | calculated | Covered columns |
| T_hold, T_total | float s | see Output Range | calculated | Actual hold and total duration |

**Output Range:** `c` is in [0, 1] and `cover_px` is an integer in [0, 180]. The cover grows from the left on the way out and its left edge retreats to the right on the way in; at `c = 1` both directions cover [0, 180), so the hand-off between Hold and In is seamless. `T_total` is at least `T_OUT + T_HOLD_MIN` plus `T_IN` (0.50 s at the defaults) and is bounded above by `SWITCH_TIMEOUT` plus the two wipes. Each phase can overshoot by up to one frame with no carry-over, so a measured total can exceed the ideal by up to 3 frames.
**Example (defaults):** Out, `phase_t` = 0.10 s: `c` = 0.5, `cover_px` = 90, covered [0, 90), edge at x = 90. In, `phase_t` = 0.10 s: `c` = 0.6, `cover_px` = 108, covered [72, 180), edge at x = 72. Wipe speed is 180 / 0.20 = 900 px/s, or 15 px per frame at 60 fps. If the switch takes `t_switch` = 0.12 s, then `T_hold` = 0.12 s and `T_total` = 0.20 + 0.12 + 0.25 = 0.57 s. **Test note:** 12 accumulated frames of 1/60 s can land just under 0.20 s, so the phase may end one frame late; tests need a tolerance of one frame.

### F2. Re-entry cooldown

The reprompt_cooldown formulas are defined as:

On the frame control returns to the island (the end of the ToIsland wipe-in): `cooldown_remaining = REPROMPT_COOLDOWN`. Every frame: `world_dt = dt_used if world_running else 0` · `cooldown_remaining = max(0, cooldown_remaining − world_dt)` · `reprompt_blocked = cooldown_remaining > 0` · `prompt_allowed = world_running and not reprompt_blocked`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| REPROMPT_COOLDOWN | float s | 0.3–1.0 (default 0.5) | data file | Cooldown length |
| cooldown_remaining | float s | 0–REPROMPT_COOLDOWN | calculated | Time left |
| world_dt | float s | 0–0.1 | calculated | Elapsed time that counts for the world |
| world_running | bool | false, true | Scene Flow flag | Island mode, no modal, no transition |
| reprompt_blocked | bool | false, true | calculated | Published flag |
| prompt_allowed | bool | false, true | calculated | Scene Flow's share of the pool prompt check |

**Output Range:** `cooldown_remaining` is always in [0, REPROMPT_COOLDOWN]. It starts at 0 at Boot, applies to all three leave outcomes (including `cancelled`), and counts world running time only, so an open modal freezes it. Pool Interaction & Entry combines `prompt_allowed` with its own range and ability checks.
**Example (0.5 s):** a player who cancels at the lure picker and stands still gets the prompt back after about 30 frames of 1/60 s. If they open the inventory with 0.2 s remaining and leave it open for 5 s, the cooldown resumes at 0.2 s afterwards. A walking player at 60 px/s covers 30 px during the cooldown, so they may walk out of range without ever seeing a re-prompt; that is intended. Holding the interact button across the transition cannot re-enter a pool, because the Input GDD ignores a press held across a context change until it is released and pressed again.

### F3. Frame-time clamp

The frame_clamp formulas are defined as:

`dt_used = clamp(dt_raw, 0, MAX_FRAME_DT)` (a `dt_raw` that is not a finite number gives 0) · `world_dt = dt_used · [world_running]` · `duel_dt = dt_used · [duel_running]`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| dt_raw | float s | any, including negative from clock jitter | engine | Raw frame time |
| MAX_FRAME_DT | float s | 0.05–0.25 (default 0.1) | data file | Clamp ceiling |
| dt_used | float s | 0–MAX_FRAME_DT | calculated | Clamped frame time |
| world_dt, duel_dt | float s | 0–MAX_FRAME_DT | calculated | Time for the world, or for the duel |

**Output Range:** [0, 0.1] at the default; 0.1 s is 6 frames at 60 fps, so the clamp only acts below 10 fps. Scene Flow publishes `dt_used`, `world_dt` and `duel_dt` once per frame, and other systems consume those values and never read their own delta, so they cannot diverge.
**Examples:** `dt_raw` = 0.0167 gives 0.0167. `dt_raw` = −0.002 gives 0. `dt_raw` = 30.0 (a hidden tab) gives 0.1. **Effect of a 30-second hidden tab:** the world clock and pool timers advance at most 0.1 s, and only if `world_running` that frame; the duel normally advances 0, because focus loss opens the pause menu first (if the return frame arrives before the focus event, at most 0.1 s of the duel timer is lost); a transition advances at most 0.1 s, so it effectively freezes while hidden and cannot be skipped; below 10 fps the game runs in slow motion instead of fast-forwarding. **Collision safety:** the largest step per clamped frame is `v · MAX_FRAME_DT` = 6 px at 60 px/s, which is less than one 16 px tile, so the player cannot pass through a wall.

## Edge Cases

*`systems-designer` not consulted — Lean mode. Review manually before production.* Each entry names the exact condition and its resolution. Every refused request has no side effects and returns its reason.

**Boot and errors**
- **If the map is Invalid at boot**: the game stays in BootError with a plain message and a details block naming the failed check and its subject. No fallback map is used. **Retry** requests a new load and may be chosen any number of times.
- **If any other boot table is Invalid** (for example a row of Fish & Pool Data): the game stays in BootError and the screen lists every failure (code, table, row id, field), from every Invalid table; Retry reloads every boot table.
- **If a mode switch or a boot load reaches `SWITCH_TIMEOUT` without finishing**: a switch stops the transition and the game enters TransitionError; a boot load enters BootError. Both offer Retry, which discards the island's live state and restarts from Boot.
- **If a save exists but cannot be read**: the game enters BootError; it never silently starts a new game (provisional until the Save & Load GDD). For `save_damaged` the screen offers Retry and Start over; Start over opens the in-screen confirm and nothing is erased until "Erase and start over". If `start_over()` fails, the BootError stays up with Retry and Start over.
- **If the previous save copy was restored** (`notice` `restored_previous`): the first Island frame opens the one-time notice (rule 13). If it is not `restored_previous`, no notice opens.
- **If the page is closed or reloaded during a transition or a duel**: no duel or transition state survives. Whether the lure that was already spent is refunded depends on whether the inventory was saved after the lure was confirmed (Open Questions).

**Requests**
- **If `enter_fishing` arrives while a modal is open, a transition is running, the mode is already Fishing, or `reprompt_blocked` is true**: it is refused, naming which of these applied (codes `transition_running`, `modal_open`, `already_fishing` and `reprompt_blocked`, checked in the order of rule 4 after `unknown_pool` and `wrong_state`).
- **If two `enter_fishing` requests arrive in the same frame**: the first is accepted and the second is refused because a transition is then running.
- **If `leave_fishing` arrives in the Island mode or during a transition**: it is refused.
- **If `open_modal` arrives while a modal is open, during a transition, or during Boot or an error state**: it is refused.
- **If `close_modal` arrives with no modal open**: it is refused with the reason `no_modal`.
- **If `open_modal` names a kind that is not allowed in the active mode** (for example the inventory during Fishing, or the lure picker through `open_modal`): it is refused as `wrong_mode`.
- **If `leave_fishing` is called with a value that is not `caught`, `escaped` or `cancelled`**: it is refused as `invalid_outcome`.
- **If a menu key other than the open screen's own is pressed while a modal is open**: it is ignored; for example `menu(pause)` does nothing while the lure picker is open.
- **If a request names an unknown pool or an unknown modal kind**: it is refused, naming the argument.

**Modals and pause**
- **If `menu(inventory)` or `menu(fishdex)` is pressed in the Duel context**: nothing happens; those keys are not live there (Input GDD).
- **If `back` is pressed at the lure picker**: the picker closes and the Fishing Duel calls `leave_fishing(cancelled)`, so nothing is spent and the pool stays.
- **If `back` is pressed on the result card**: it is dismissed exactly as if its confirm button were pressed, and the Fishing Duel calls `leave_fishing` with its outcome. A second dismissal in the same moment is refused because a transition is running.
- **If Give up is chosen in the pause menu during a duel** (by `interact` on the highlighted entry or by a tap): the pause menu calls `leave_fishing(escaped)`, which is accepted; the menu closes logically, and the wipe-out begins.
- **If `nav` is pressed in the pause menu**: the highlight moves between Resume and Give up and stops at the ends; on the island there is one entry and `nav` does nothing.
- **If one tick closes a modal and opens another** (the context stays Modal): `set_context(Modal, modal_kind)` is called with the new kind, so Input's live `menu` key follows the open screen.
- **If the game loses focus while the pause menu is already open**: it stays open; a second pause menu is never opened.
- **If the game loses focus on the island with a modal open**: nothing changes.
- **If the pause menu is opened in a duel**: it can open only in the Duel context, which exists only while the duel is Fighting (the picker and the result card are open modals, so `menu(pause)` is ignored there); it opens, and `duel_running` is false while it is open.

**Transitions**
- **If the mode switch takes longer than `T_HOLD_MIN`**: the hold at full cover extends until the switch is done, up to `SWITCH_TIMEOUT`.
- **If a very long frame occurs during a transition**: its time is clamped to `MAX_FRAME_DT`, only one phase change happens that frame, and a fully covered frame is always drawn before the switch begins.
- **If the player holds a button through a transition**: the held input is ignored after the transition until it is released and pressed again (Input GDD), so it cannot trigger an action on arrival.

**Returning to the island**
- **If the pool was cancelled and is still alive**: after `REPROMPT_COOLDOWN` of running world time the prompt can appear again; a player who has walked away never sees it.
- **If the pool was used**: it is fading out and cannot be entered; its fade starts when the world is running again, after the wipe-in.
- **If a pool would have expired while the player was fishing or in a menu**: it does not expire, because pool lifetimes only advance while `world_running` is true.
- **If the player returns after a `cancelled` exit**: the context becomes Overworld with all held inputs cleared, exactly as after any other exit.

## Dependencies

**Upstream.**

| System | Nature | Data interface |
|---|---|---|
| Input & Touch Controls | Hard | Scene Flow calls `set_context(context, modal_kind)` on every change of the pair and registers its screens' buttons as owner `scene_flow`; its contexts (Overworld, Duel, Modal, Error, Disabled), `nav`, `pick` and transition table are defined in the Input GDD |
| Island World & Collision | Soft | Requests the map load at Boot and reads `island_start_allowed`; the map's Ready and Invalid states are defined in the Island GDD |
| Camera & Portrait Viewport | Soft (data) | Reads `view_width` and `view_height` (180 × 320, registry) for the wipe; its constants are a boot table |
| Fish & Pool Data, Angler XP & Level, Fishdex, Hats | Soft (boot tables) | Each registers a loader; Boot waits for Ready and an Invalid result ends in BootError (rule 9) |

**Downstream.** *Hard* means the consumer cannot function without this system.

| System | Nature | Data interface | GDD status |
|---|---|---|---|
| Pool Interaction & Entry | Hard | Calls `enter_fishing(pool)`; reads `reprompt_blocked` and `prompt_allowed` | GDD exists |
| Fishing Duel | Hard | Receives the pool on entry; declares the lure picker as the entry modal; calls `leave_fishing(outcome)`; reads `duel_running` and `duel_dt` | GDD exists |
| Lure Picker & Catch Result | Hard | The entry-modal path; the duel opens and closes the result card; reads the Modal context | GDD exists |
| Inventory & Equipment Screen | Hard | `open_modal` and `close_modal` | Not designed |
| Shop & Fishdex Screens | Hard | `open_modal` and `close_modal` | Not designed |
| HUD & Interaction Prompt | Soft | Reads `mode`, `modal_kind`, the context and `transition_running`; hidden during transitions and in every Disabled or Error context | GDD exists |
| World Clock | Data contract (not a build dependency) | Receives `world_dt` each frame, zero while frozen | GDD exists |
| Pool Spawner | Data contract (not a build dependency) | Receives `world_dt` each frame, zero while frozen | GDD exists |
| Save & Load | Hard (amendment SL1: Boot cannot enter the Island without `start()`) | Loads the save during Boot; calls `start_over()` on a confirmed Start over; shows the `restored_previous` notice; autosave on leaving the fishing scene is an Open Question | Not designed |

**Systems index.** `design/gdd/systems-index.md` already lists Pool Interaction & Entry and Fishing Duel as dependents. It also already lists the Lure Picker & Catch Result, the HUD, the Inventory & Equipment Screen and the Shop & Fishdex Screens. The World Clock and Pool Spawner are deliberately **not** listed as dependents: adding them would move the World Clock out of the Foundation layer and re-layer the Pool Spawner and everything above it. They instead receive `world_dt` as a plain input, supplied by the game loop, so they have no build-order dependency on this system (an architecture decision, recorded in Open Questions). Interfaces to systems with no GDD yet (the two screens and Save & Load) are **provisional**.

## Visual/Audio Requirements

*`art-director` not consulted — Lean mode. Review manually before production.*

- **The wipe.** A solid dark cover with a straight vertical edge that sweeps left to right over the whole 180×320 game area, HUD included: it grows from the left on the way out and its left edge retreats to the right on the way in (Formulas F1). It is code-drawn for the MVP, with no art dependency.
- **During the hold** the screen is fully covered: nothing of the island or the fishing scene may show.
- **Pause menu and error screens** use the same placeholder panel style as the rest of the interface, and are drawn above the world.
- **Audio.** None required for the MVP; a wipe sound is a later, optional addition.

## Game Feel

- **Immediate response.** The wipe starts on the tick the request is accepted, with no delay and no extra confirmation, so pressing the button feels like it did something at once. The whole entry takes about half a second.
- **The pause menu opens and closes on the same tick as its key**, and everything behind it is visibly frozen.
- **Control returns cleanly.** After a return nothing runs behind the player's back and the held inputs are cleared, so arriving never causes an accidental action.
- **No loading indicator in the MVP.** If the mode switch makes the hold last noticeably longer than the minimum, that is a tuning problem to fix (Open Questions), not something to cover with a spinner.

## UI Requirements

This system owns four screens and one overlay.

- **Transition overlay.** The wipe described under Visual/Audio.
- **Pause menu.** Resume, and Give up during a duel only. It closes with `back`, with the pause key, or with Resume.
- **BootError screen.** A plain-sentence message for the player and a details block naming the failed check and its subject, with a Retry button. For a damaged save it also has a Start over button and an in-screen confirm ("Erase and start over" and "Cancel", rule 13).
- **TransitionError screen.** A plain-sentence message ("Retry reloads your last save") and a details block naming the target of the failed switch, with a Retry button.
- **Restored-save notice.** A one-time modal on the first Island frame with a plain sentence and an OK button, closed by OK, E, Enter or Esc (rule 13).
- **Touch targets.** Every button has a hit area of at least `touch_min` (48 px, registry) with at least 8 px between adjacent targets, as in the Input GDD.
- **Keyboard and touch.** The pause menu and the error screens are operated as rule 13 says: `nav` moves the highlight, `interact` applies it and a tap (`pick`) applies a button. The highlight starts on Resume in the pause menu, on Retry on an error screen with more than one button, and on Cancel in the Start over confirm.
- **Hidden during transitions and errors.** The HUD is hidden while `transition_running` is true and in every Disabled or Error context.

> **📌 UX Flag — Scene Flow & Transitions**: This system has UI requirements. In Pre-Production, run `/ux-design` to create a UX spec for the pause menu and the two error screens **before** writing epics. Stories that reference UI should cite `design/ux/[screen].md`, not this GDD directly.

## Cross-References

| Referenced | What this GDD takes or provides | Nature |
|---|---|---|
| `design/gdd/input-touch-controls.md` | The five contexts (Overworld, Duel, Modal, Error, Disabled), `set_context(context, modal_kind)`, held-input clearing on a context change, the live keys per context, `nav`, `pick` and the owner-keyed button registry; this GDD is the only caller of `set_context` | Consumed and provided |
| `design/gdd/island-world-collision.md` | The map load and its Ready and Invalid states, `island_start_allowed`, and the failed check and subject in an Invalid result | Consumed |
| `design/registry/entities.yaml` | `touch_min` (48 px) for button sizes and `view_width` / `view_height` (180 × 320) for the wipe | Consumed |
| `design/gdd/camera-portrait-viewport.md` | The wipe covers the whole game area; its constants are a boot table | Consumed |
| `design/gdd/player-character-movement.md` | Position and facing preserved across a duel; its speed against `MAX_FRAME_DT` (AC-56); whether it uses the published delta | Provisional interface |
| `design/gdd/fishing-duel.md` | The entry on `enter_fishing`, the entry modal, `leave_fishing(outcome)`, `duel_running` and `duel_dt`; the duel applies the result before leaving | Provisional interface |
| `design/gdd/pool-interaction-entry.md` | `enter_fishing`, `reprompt_blocked` and `prompt_allowed` | Provisional interface |
| `design/gdd/world-clock.md`, `design/gdd/pool-spawner.md` | `world_dt` each frame, zero while frozen | Interface |
| `design/gdd/lure-picker-catch-result.md` | The entry-modal path, `open_modal(result_card)` called by the duel, and the closing rules | Interface |
| Inventory & Equipment Screen, Shop & Fishdex Screens (not designed) | `open_modal` and `close_modal`, and the closing rules | Provisional interface |
| `design/gdd/hud-interaction-prompt.md` | Hidden during transitions and in every Disabled or Error context; its pause button publishes `menu(pause)` through Input | Interface |
| Save & Load (not designed) | Save load at Boot; autosave on leaving the fishing scene is open | Provisional interface |
| `PLAN.md` §4.2–4.3 and §5.4 | The fishing view, the cast flow and the clock freezing in the fishing scene and in menus | Source |
| `design/game-brief.md` | MVP items 1–3 | Source |
| `docs/engine-reference/godot/` | No `Core` module exists, so scene switching, pause and process behaviour are NOT SOURCEABLE | Engine gap |

## Acceptance Criteria

**Conventions.** Test types: **[Unit]** = gdUnit4 headless (BLOCKING gate); **[Integration]** = multi-system test or documented playtest (BLOCKING); **[Visual]** and **[UI]** = retained screenshots plus sign-off under `production/qa/evidence/` (BLOCKING); **[Manual]** = retained evidence, ADVISORY unless stated. Tests drive the system through a single `tick(dt_raw)` entry point with fakes for Input (a spy that records every `set_context` call, with its initial context set by the fixture to Disabled), the island, the fishing scene, the modal screens, the World Clock, the Pool Spawner, the save and the HUD. Frame times in tests are exact binary fractions (1/16, 1/8, 1/4) with injected constants (T_OUT 0.25, T_IN 0.25, T_HOLD_MIN 0.0625, REPROMPT_COOLDOWN 0.5, MAX_FRAME_DT 0.25 unless a criterion says otherwise); a second set at 1/60 s uses a tolerance of one frame per phase. Every request returns a result with `ok`, a stable `code` and a `subject`; the codes are `unknown_pool`, `wrong_state`, `wrong_mode`, `transition_running`, `modal_open`, `already_fishing`, `reprompt_blocked`, `slot_occupied`, `unknown_kind`, `no_modal` and `invalid_outcome`. "No side effects" means an unchanged snapshot of state, mode, modal, phase, cooldown, the input spy log and the fake call counts. Criteria marked *provisional* or *deferred* depend on a GDD that does not exist yet and are not passed vacuously.

**A. Context and flags**
- **AC-01 [Unit]** The derived input context is Disabled in Boot, ToFishing and ToIsland; Error in BootError and TransitionError; Overworld in Island with no modal; Modal in Island or Fishing with a modal open; Duel in Fishing with no modal (one parametrised test over exactly these reachable rows).
- **AC-02 [Unit]** If a transition is running while a modal is still logically open, the context is Disabled.
- **AC-03 [Unit]** `set_context(context, modal_kind)` is called exactly once when the derived (context, `modal_kind`) pair changes and never when it is unchanged (spy log); closing one modal and opening another in one tick gives one call with Modal and the new kind.
- **AC-04 [Unit]** `world_running` and `duel_running` match the truth table of Core Rule 3 for every reachable row, and are never both true.
- **AC-05 [Unit]** `mode`, `modal_kind` and `transition_running` match the state for every reachable row; an external write to any published value has no effect.
- **AC-06 [Unit]** The context is Disabled in each of the Out, Hold and In phases; on the tick the wipe-in ends with the entry modal pending it is Modal, not Disabled.

**B. Frame order and published time**
- **AC-07 [Unit]** A recording fake shows one tick performing the seven steps of rule 12 in order.
- **AC-08 [Unit]** `dt_used`, `world_dt` and `duel_dt` are published exactly once per tick, and `world_dt` and `duel_dt` are never both non-zero.
- **AC-09 [Unit]** When a focus loss and the end of a duel arrive in the same tick, the pause menu opens, `duel_running` is false that tick and the duel does not end; with the result card already open, the focus loss is ignored.
- **AC-10 [Unit]** Two `enter_fishing` calls in the same tick: the first is accepted, the second is refused `transition_running` and is not queued (no second transition starts when the first ends).

**C. Entering the fishing scene**
- **AC-11 [Unit]** On acceptance the derived context is Disabled when the call returns.
- **AC-12 [Unit]** Nothing but the wipe happens during Out; on the tick after the first fully covered tick the island fake's `freeze` is called once, the mode becomes Fishing and the fishing fake receives the pool with its type and size unchanged.
- **AC-13 [Unit]** The entry modal opens exactly once, on the tick the wipe-in ends and not during In; the spy log for the whole entry equals [Disabled, Modal].
- **AC-14 [Unit]** When the fishing fake declares no entry modal, the spy log is [Disabled, Duel].
- **AC-15 [Unit]** `enter_fishing` is refused with `wrong_state` in Boot, BootError and TransitionError, and with `transition_running`, `modal_open`, `already_fishing` and `reprompt_blocked` in their conditions (parametrised); the snapshot is unchanged in every case.
- **AC-16 [Unit]** When several refusal causes hold at once, the first in the order `unknown_pool`, `wrong_state`, `transition_running`, `modal_open`, `already_fishing`, `reprompt_blocked` is the code returned.
- **AC-17 [Unit]** An unknown, null or empty pool is refused `unknown_pool` with subject `pool`.
- **AC-18 [Unit]** During the whole Fishing stay the island fake receives only `freeze` and `unfreeze` calls, and the `world_dt` fed to the World Clock and Pool Spawner fakes is exactly 0 on every tick.
- **AC-19 [Integration, provisional]** The island's player position, facing, world clock and pool list are identical before and after a full round trip.

**D. Leaving the fishing scene**
- **AC-20 [Unit]** `leave_fishing` is accepted for each of `caught`, `escaped` and `cancelled` from Fishing with no modal and with each of the lure picker, the result card and the pause menu open, and the outcome is recorded.
- **AC-21 [Unit]** It is refused `wrong_mode` in Island, `transition_running` during a transition, `wrong_state` in Boot, BootError and TransitionError, and `invalid_outcome` for any other value.
- **AC-22 [Unit]** `back` at the lure picker closes it and calls `leave_fishing(cancelled)`.
- **AC-23 [Unit]** Give up in the pause menu calls `leave_fishing(escaped)` and closes the pause menu logically.
- **AC-24 [Unit]** Confirming the result card, and pressing `back` on it, each call `leave_fishing` with the duel's outcome.
- **AC-25 [Unit]** A second dismissal of the result card in the same moment is refused `transition_running`.
- **AC-26 [Unit]** On acceptance `modal_kind` is none when the call returns, and the fake screen's `hide` is not called before full cover and has been called by the first Hold tick.
- **AC-27 [Unit]** For each outcome, including `cancelled`, the sequence is Disabled, wipe-out, the Fishing mode ends, Island becomes active, wipe-in, and `set_context(Overworld)` is called exactly once on the tick the wipe-in ends.
- **AC-28 [Unit]** On that tick `world_running` is true and `world_dt` is greater than 0, which is the earliest tick the pool fade may start; the cooldown is set and not decremented on it.
- **AC-29 [Integration, provisional]** After a return the player is at the same position and facing, a used pool begins fading on or after that tick, and a cancelled pool remains.

**E. Re-entry cooldown (F2)**
- **AC-30 [Unit]** `cooldown_remaining` equals `REPROMPT_COOLDOWN` on the return tick and is 0 at Boot.
- **AC-31 [Unit]** With dt 1/16 and a cooldown of 0.5, `reprompt_blocked` is true through the 7th tick after the return tick and false from the 8th.
- **AC-32 [Unit]** After 5 such ticks (0.1875 s left), opening a modal for 80 ticks and closing it leaves `cooldown_remaining` at 0.1875.
- **AC-33 [Unit]** The cooldown is set after every outcome, including `cancelled`.
- **AC-34 [Unit]** `cooldown_remaining` stays within 0 and `REPROMPT_COOLDOWN`, and Retry resets it to 0.
- **AC-35 [Unit]** `prompt_allowed` equals `world_running` and not `reprompt_blocked` for every combination, and is false in Fishing.
- **AC-36 [Unit]** A tick with `dt_raw` = 30 reduces the cooldown by exactly `MAX_FRAME_DT`.

**F. Pause and modals**
- **AC-37 [Unit]** `menu(pause)` and `back` each open the pause menu in the Overworld and in the Duel context (four cases): `modal_kind` is `pause` and the context is Modal.
- **AC-38 [Unit]** While the pause menu is open both running flags are false; closing it with `back`, `menu(pause)` or Resume, in each of the two contexts, restores the context and flags to exactly their values before it opened.
- **AC-39 [Unit]** The pause menu's item list contains Give up only when the mode is Fishing.
- **AC-40 [Unit]** `open_modal` for the inventory, Fishdex or shop in Fishing is refused `wrong_mode`.
- **AC-41 [Unit]** Every (kind, mode) cell of the Core Rule 8 table returns the expected result, including `open_modal("lure_picker")` refused `wrong_mode`.
- **AC-42 [Unit]** With a modal open, `open_modal` is refused `slot_occupied` and `menu(pause)` is ignored (checked with the lure picker open); `close_modal` with none open is refused `no_modal`; an unknown kind is refused `unknown_kind`; any `open_modal` in Boot or an error state is refused `wrong_state`.
- **AC-43 [Unit]** I closes the inventory while F is ignored there; P closes the pause menu; `back` closes every kind.
- **AC-44 [Unit]** On a focus loss: during a running duel the pause menu opens; on the island nothing opens; on the island with a modal open nothing changes; during a transition nothing opens; with the pause menu already open no second one opens; in Fishing with the lure picker or result card open nothing opens.

**G. Transition (F1)** — tested through a pure `coverage(phase, phase_t, constants)` function and a tick-driven phase machine.
- **AC-45 [Unit]** With T_OUT 0.25 and T_IN 0.25: Out at 0 → c 0; at 0.125 → c 0.5, `cover_px` 90, covered columns [0, 90); at 0.25 → c 1. Hold → c 1. In at 0 → c 1; at 0.125 → c 0.5, covered [90, 180); at 0.25 → c 0. A `phase_t` beyond the phase clamps. With the defaults (T_OUT 0.20, T_IN 0.25): Out at 0.10 → c 0.5, `cover_px` 90; In at 0.10 → c 0.6, `cover_px` 108, covered [72, 180).
- **AC-46 [Unit]** With an injected `view_width` of 2, a coverage of 0.25 rounds up to a `cover_px` of 1 (a tie rounds up).
- **AC-47 [Unit]** At most one phase change happens per tick, no leftover time carries across a change, and a tick with `dt_raw` = 1.0 never skips a phase.
- **AC-48 [Unit]** A tick log of (tick, phase, c, switch_started) shows a tick with c = 1 before the first tick with `switch_started` true.
- **AC-49 [Unit]** An instant switch holds for at least T_HOLD_MIN; with a switch time of 0.125 the total is exactly 0.25 + 0.125 + 0.25 = 0.625 s on the dyadic fixture, and within one frame per phase (3 in total) on the 1/60 fixture.
- **AC-50 [Unit]** A switch that never finishes enters TransitionError on the tick it reaches `SWITCH_TIMEOUT` of hold time (the boundary counts; 20 ticks of 0.25 for 5 s) and not one tick earlier, for both ToFishing and ToIsland; the error names the target ("Fishing" or "Island"); Retry returns to Boot, discards the live island state, and a successful load then enters Island. A switch that reports a failure enters TransitionError at once.
- **AC-51 [Unit]** During each phase every request (`enter_fishing`, `leave_fishing`, `open_modal`, `close_modal`) is refused and nothing is queued, so no transition starts when it ends.
- **AC-52 [Unit]** The HUD fake's visibility is false whenever `transition_running` is true.

**H. Frame-time clamp (F3)**
- **AC-53 [Unit]** `dt_used` for `dt_raw` of 0.0167 is 0.0167; −0.002 → 0; 0 → 0; 30 → `MAX_FRAME_DT`; `MAX_FRAME_DT` → `MAX_FRAME_DT`; NaN and infinity → 0 (with the injected `MAX_FRAME_DT`).
- **AC-54 [Unit]** `world_dt` and `duel_dt` equal `dt_used` when their flag is true and are 0 otherwise.
- **AC-55 [Unit]** After a tick with `dt_raw` = 30: `world_dt` equals `MAX_FRAME_DT` when the world is running and 0 otherwise; a running transition's `phase_t` advances by exactly `MAX_FRAME_DT`; `duel_dt` is 0 when paused, and equals `MAX_FRAME_DT` if the focus event arrives after that frame.
- **AC-56 [Unit, Config/Data]** Using the shipped data, the maximum player speed times the largest allowed `MAX_FRAME_DT` is less than `TILE` (at 60 px/s and 0.25 s: 15 px < 16 px; any speed above 64 px/s fails). Provisional until the Player GDD fixes the speed.
- **AC-57 [Unit]** The World Clock and Pool Spawner fakes receive `world_dt` every tick; a code review confirms no consumer reads its own delta.

**I. Boot**
- **AC-58 [Unit]** Boot order is the map load, then the save load (a null save is allowed), then Island with no transition and the context Overworld.
- **AC-59 [Unit]** With the map Invalid, the game enters BootError and never the island; the result `code` is the failed check and `subject` its subject; Retry returns to Boot and can be repeated; Retry outside an error state is refused `wrong_state`.
- **AC-60 [Unit]** A boot load that has not finished when `SWITCH_TIMEOUT` is reached enters BootError; a save that exists but cannot be read enters BootError; a missing save starts a new game.
- **AC-61 [Unit]** During Boot the context is Disabled and every request is refused `wrong_state`.

**J. Tuning data**
- **AC-62 [Unit]** The default data loads and equals the constants table in Formulas; each key's range ends are accepted, and a value just outside (by 1e-6) fails naming the key; a missing key, an unknown key (including `view_width` and the modal slot count) and a wrongly typed value (string, null, boolean or array) each fail naming the key, with no partial load; an integer is accepted for a float key; and `T_HOLD_MIN` is at least 2 frames at 60 fps.

**K. State machine and journeys**
- **AC-63 [Unit]** An exhaustive (state, event) matrix, including illegal events (Retry in Island, `leave_fishing` in Boot, `open_modal` in BootError, ToIsland timing out to TransitionError and Retry leading to Boot), gives the table's result for every cell; each modal closer takes Open to Closed.
- **AC-64 [Unit]** Golden input-spy logs (context, with `modal_kind` in brackets): island pause [Modal(pause), Overworld]; island inventory [Modal(inventory), Overworld]; a cancelled trip [Disabled, Modal(other), Disabled, Overworld]; a caught or escaped trip [Disabled, Modal(other), Duel, Modal(other), Disabled, Overworld]; Give up [Disabled, Modal(other), Duel, Modal(pause), Disabled, Overworld]; a boot failure and Retry [Disabled, Error, Disabled].
- **AC-65 [Unit]** Scene Flow performs no save write during a trip (the save fake records zero writes).
- **AC-66 [Integration, deferred, owner: the story that implements the Fishing Duel]** Full trips with the real Input, Island and Fishing Duel: cancel and caught.
- **AC-67 [Integration, deferred, blocked on the architecture decision about wiring]** With the real World Clock and Pool Spawner, the clock value and every pool lifetime are unchanged across 10 s of Fishing frames and across 10 s with a menu open. AC-18 is the unit version.

**L. Visual, UI and manual**
- **AC-68 [Visual]** Screenshots, captured through a debug hold at a given phase, show the cover at c = 0.25, 0.5 and 0.75 on the way out and 0.75, 0.5 and 0.25 on the way in; at c = 0.5 column 89 is covered and column 90 is not; the HUD is covered. Files are named `production/qa/evidence/scene-flow-wipe-[out|in]-[c].png`; signed off by `art-director`.
- **AC-69 [UI]** Screenshots of the pause menu (Resume only on the island; Resume and Give up in a duel), the BootError screen and the TransitionError screen; signed off by `ux-designer`.
- **AC-70 [Manual]** On a named real phone and a desktop browser, a frame-by-frame review of a 60 fps recording shows no frame with island or fishing content when it should be hidden and no switch start before c = 1; a scripted input run (interact, move, back, menu during Out, Hold and In) is accepted nowhere; a 30-second hidden-tab run behaves as F3 describes; a pass/fail table is retained.
- **AC-71 [Manual, ADVISORY]** Transition frame cost on a web export is measured (frame milliseconds over a fixed number of transitions, named device and export preset) and retained; there is no pass threshold until a budget exists.

- **AC-72 [Unit]** Boot waits for the map and every registered boot table and enters Island only when all are Ready and the save step is done. GIVEN one table Invalid, THEN the game enters BootError with the context Error and never Island, and the screen lists its failure as code, table, row id and field; GIVEN two tables Invalid, THEN both are listed; Retry reloads every table; a table that registers later is waited for with no change to Scene Flow.
- **AC-73 [Unit]** GIVEN the pause menu in Fishing, THEN its entries are Resume and Give up, registered by owner `scene_flow`, with the highlight on Resume; `nav` down moves it to Give up, a second `nav` down does nothing and `nav` up returns it; `interact` on Resume closes the menu; `interact` on Give up calls `leave_fishing(escaped)` once; a `pick` on `give_up` does the same without moving the highlight first. GIVEN the pause menu on the island, THEN there is one entry, `nav` does nothing and a `pick` on `give_up` is ignored.
- **AC-74 [Unit]** GIVEN BootError or TransitionError, THEN the context is Error and `retry` is registered by owner `scene_flow`; `interact` and a `pick` on `retry` each apply Retry once; `back` and `menu` change nothing, and so does `nav` when `retry` is the only button; after Retry applies, the registry no longer holds `retry`.
- **AC-75 [Unit]** Opening the inventory, the Fishdex and the pause menu gives Modal with `modal_kind` `inventory`, `fishdex` and `pause`; the shop, the lure picker and the result card give `other`; a modal swapped for another in one tick gives exactly one `set_context` call with the new kind.
- **AC-76 [Unit]** GIVEN a BootError for `save_damaged`, THEN the buttons are Retry and Start over, the highlight starts on Retry, and `nav` moves it one button with no wrap; a message and a details block are shown. GIVEN `save_too_new`, `save_unsupported` or `storage_unavailable`, THEN Retry is the only button. GIVEN Start over is pressed, THEN the confirm shows "Erase and start over" and "Cancel" with the highlight on Cancel, the context stays Error and no `modal_kind` is set; Cancel returns to the main screen with nothing erased (the save fake records no `start_over()`); "Erase and start over" calls `start_over()` once, from a `pick` on its own button or from `interact` while it is highlighted. GIVEN the highlight is on Start over or Erase, WHEN the action button is pressed, THEN Retry (main screen) or Cancel (confirm) is applied and `start_over()` is not called. GIVEN a TransitionError, THEN its message contains "Retry reloads your last save" and Retry is applied in one press.
- **AC-77 [Unit]** GIVEN a load result with `notice` `restored_previous`, THEN on the first Island frame a modal of kind `other` is open, the spy log is [Disabled, Modal(other)] and the context is not Overworld until it closes; OK, `interact` and `back` each close it (parametrised); no timer closes it, however many ticks pass; the next Boot with an empty `notice` opens nothing. A `menu` key press while it is open is ignored.

**Provisional coverage.** AC-19, AC-29, AC-56, AC-66 and AC-67 depend on systems that are not built yet (Player, Fishing Duel, World Clock, Pool Spawner). AC-72 to AC-75 run against Input and boot-table stubs until Input's owner-keyed registry and each table owner's loader exist. AC-69 depends on the pause and error screens being built. AC-70 depends on real-device behaviour the engine reference does not document.

## Open Questions

No sprint or milestone dates exist yet, so targets are stated relative to the workflow.

| # | Question | Owner | Target |
|---|---|---|---|
| 1 | Swap scenes or layer one over the other, and which engine scene-change, pause and process APIs to use? NOT SOURCEABLE from the engine reference | godot-specialist | ADR in `/create-architecture` |
| 2 | How `world_dt` and `duel_dt` reach the World Clock, the Pool Spawner and the Player: if the Player moves with its own delta, the clamp and AC-56 do not apply | lead-programmer | ADR in `/create-architecture` |
| 3 | **Resolved 2026-11-17:** Input now publishes `nav` in Modal (Input Core Rule 3) and the pause menu keeps its own highlight (rule 13); the default entry (Resume) and no wrap are set here, the layout is the UX spec's | ux-designer | `/ux-design` |
| 4 | Does leaving the fishing scene autosave, and is a lure already spent refunded if the page is reloaded mid-duel? | game-designer | Save & Load GDD |
| 5 | Who owns interaction at the shop door? (Also open in the Input and Island GDDs) | game-designer | When the Shop GDD is authored |
| 6 | Does the pause menu hold anything else in the MVP (sound, settings)? | ux-designer | `/ux-design` |
| 7 | Wipe colour and any art for the cover | art-director | Art bible |
| 8 | Does the browser suspend frames in a hidden tab and surface the focus events the engine needs? NOT SOURCEABLE; verified by AC-70 | godot-specialist | Before the first playable |
| 9 | A frame-cost budget for transitions on a phone browser (AC-71 has no threshold without one) | producer | Before the first sprint plan |
| 10 | Implementation test seams the architecture must provide: a single `tick(dt_raw)` entry point with a documented order; injected collaborators and tuning data; a result type with `ok`, `code` and `subject`; read-only getters for state, mode, modal, phase, cooldown and `hud_visible`; pure functions for F1–F3; event hooks including focus change; a separate entry-modal declaration; a switch-start hook and completion signal; a debug hold at a given phase; a once-per-tick publish log | lead-programmer | ADR in `/create-architecture` |
| 11 | The boot-table list of rule 9: each owner (Fish & Pool Data, Camera, Angler XP & Level, Fishdex, Hats, and any later table such as Lures or Gear) confirms it registers a loader and reports failures as code, table, row id and field; the loader interface itself is an architecture decision | each owner, lead-programmer | When each GDD is next amended; ADR in `/create-architecture` |
| 12 | Ids and roles for the new controls are not defined: Start over, "Erase and start over", Cancel and the notice's OK (the `role` names `confirm`, `close` and `item` are only proposed in Input Core Rule 9; Retry stays id `retry`, role `confirm`). Also a destructive-button variant for "Erase and start over" (`design/ux/boot-error.md` Open Questions 4 and 12) | Input, game-designer | Before epics |
