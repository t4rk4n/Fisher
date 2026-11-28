# World Clock

> **Status**: In Design
> **Author**: user + agents
> **Last Updated**: 2026-11-01
> **Last Verified**: 2026-11-01
> **Implements Pillar**: None (no pillars file exists yet)

## Summary

The World Clock keeps the island's time of day as one number that advances only while the world is running, at one game hour per running real minute, and turns it into an hour, a day counter and one of four phases (dawn 05–09, day 09–17, dusk 17–21, night 21–05). It exists so "at night" is one shared fact: the Pool Spawner weights which pools appear by the phase, the HUD shows it as an icon, and Save & Load stores it. Players feel it as a day passing as they play, with night-only pools appearing after dark.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

The World Clock keeps the island's time of day. It counts game time forward only while the world is running, turns that into an hour of the day (0–24) and one of four phases (dawn, day, dusk and night), and publishes both for other systems to read. A full day lasts about 24 real minutes of running time. Its main job is to feed the Pool Spawner, because which kind of pool appears depends partly on the time of day; the HUD shows it as a clock icon, and Save & Load stores it.

Players feel it as the island moving through a day while they play, and as night-only pools showing up after dark. It exists so that "at night" is one shared fact instead of every system keeping its own timer. The visual tint is out of scope for the MVP. How it is driven (which engine timer, who calls the update) is not decided here and becomes an ADR.

## Detailed Design

### Core Rules

Constants named in capitals are defined in Formulas.

**1. One number holds the time.** The clock stores a single value, `elapsed_game_minutes`: the game minutes that have passed since the day-0 midnight of this save's world. Everything else is derived from it, so there is nothing to keep in step.
- `minute_of_day = elapsed_game_minutes mod 1440`
- `hour = minute_of_day / 60`, a continuous value from 0 up to (not including) 24
- `day_index = floor(elapsed_game_minutes / 1440)`, a counter starting at 0 (the name is `day_index` so it is never confused with the phase `day`). Formulas F2 derives all three values from one remainder so they can never disagree at midnight.

**2. It advances only while the world runs.** Each frame the clock adds `world_dt × GAME_MINUTES_PER_REAL_SECOND` to `elapsed_game_minutes` (Formulas F1). `world_dt` comes from Scene Flow and is zero while the player is fishing, in a menu, paused or in a transition, so the clock stands still in all of those. The clock never reads a delta of its own and never tries to catch up for time spent hidden or frozen. It also clamps the value it receives to `MAX_FRAME_DT` itself, as defence in depth behind Scene Flow's own clamp (Formulas F1), so a single frame can never cross more than one boundary. At the defaults one real second is one game minute, so a full day is 24 real minutes of running time.

**3. Exactly one of four phases is current.** The phase is derived from the hour using half-open intervals, so a boundary hour belongs to the phase that begins there.

| Phase | Hours (defaults) | Length in game time | Length in running real time at the default rate |
|---|---|---|---|
| `dawn` | 05:00 up to 09:00 | 4 h | 4 min |
| `day` | 09:00 up to 17:00 | 8 h | 8 min |
| `dusk` | 17:00 up to 21:00 | 4 h | 4 min |
| `night` | 21:00 up to 05:00 (wrapping midnight) | 8 h | 8 min |

The four boundary hours (`DAWN_START`, `DAY_START`, `DUSK_START`, `NIGHT_START`) are tuning data, not code, are whole hours, and must be strictly ascending between 0 and 24 (Formulas). The default lengths make dawn and dusk as long as the longest pool lifetime (about 4 minutes), so a pool spawned in one of them mostly stays in it. The identifiers `dawn`, `day`, `dusk` and `night` are the shared vocabulary: any system that names a phase (for example the pool-type time weights in Fish & Pool Data) must use exactly these. The clock exports them as the canonical ordered list `PHASE_IDS` = [`dawn`, `day`, `dusk`, `night`] (text identifiers), which other systems and tests import instead of retyping them.

**4. Published values and events.** The clock publishes these read-only values: `elapsed_game_minutes`, `minute_of_day`, `hour`, `day_index` and `phase`. It raises `phase_changed(old, new)` exactly once per boundary crossed, on the frame it is crossed, and `day_changed(new_day_index)` exactly once per midnight crossed (Formulas F5). When one step crosses both kinds, the events come out in one merged chronological order; a tie is impossible because the boundary hours lie strictly inside the day. No other system may write the time.

**5. Starting and loading.** `new_game()` starts a new game at 08:00 on day 0 (`elapsed_game_minutes` = `START_HOUR × 60` = 480). Loading a save calls `load_time(elapsed)`, which sets `elapsed_game_minutes` to the saved value exactly. The saved value must be a finite number from 0 up to `MAX_ELAPSED` (Formulas); anything else is rejected rather than clamped, with a result `{ok: false, code, subject}` whose code is `not_a_number`, `not_finite`, `negative` or `above_max`; the clock keeps its previous value. Setting the time at load fires no events: the starting phase is established silently, and events fire only for changes caused by advancing.

**6. Time never goes backward or skips.** There is no sleeping, fast-forward or rewind in the MVP. `load_time(elapsed)` (validated) is used by Save & Load, and a separate `set_time` exists only in debug and test builds and is not available in release builds; it validates exactly like `load_time`. Both are silent (they fire no events) and gameplay calls neither. The clock has no time source of its own (it reads no engine clock) and does not reference the Pool Spawner, the HUD or Save & Load.

**7. It knows nothing about its readers.** The clock does not know about pools, the HUD or the save. A reader asks for the current phase or hour at the moment it needs it (the Pool Spawner asks at each spawn decision) or listens for `phase_changed`.

**8. Logging.** The clock logs a warning once, the first time each of these happens, and stays silent about it afterwards: a `world_dt` that was clamped to `MAX_FRAME_DT`, a `world_dt` that was invalid (NaN, infinity or negative), and `elapsed_game_minutes` reaching `MAX_ELAPSED`.

### States and Transitions

**Running state.** Running when the `world_dt` it receives is greater than 0; Frozen when it is 0. This is not a state the clock decides: it follows whatever Scene Flow supplies, including at Boot, when it is zero.

**Phase cycle** (a fixed loop, advanced only by time):

| From | To | When the hour reaches |
|---|---|---|
| `dawn` | `day` | 09:00 |
| `day` | `dusk` | 17:00 |
| `dusk` | `night` | 21:00 |
| `night` | `dawn` | 05:00 |

The day counter increments at 24:00, which is not a phase boundary, because the night phase spans midnight.

### Interactions with Other Systems

| System | Direction | What flows | Owner of the interface |
|---|---|---|---|
| Scene Flow & Transitions | Receives an input | `world_dt` each frame, zero while frozen | Scene Flow defines `world_dt` |
| Pool Spawner | Read by | The current `phase` at each spawn decision, and optionally `phase_changed` | This system defines the values |
| HUD & Interaction Prompt | Read by | `hour` and `phase`, for the clock icon | This system defines the values; the HUD decides how to show them |
| Save & Load | Read by and writes | Reads `elapsed_game_minutes` to save; calls `load_time` on load | This system defines the single saved value |
| Fish & Pool Data | Shares a vocabulary | Pool-type time weights use the four phase identifiers; a test checks every key | This system owns the identifiers |
| Fishing Duel | Read by | The `phase` at the moment the fishing scene opens, to choose the sky; the clock is frozen there, so it does not change during a duel | This system defines the values |

None of these systems except Scene Flow has a GDD yet, so every interface above is **provisional**. The index lists only the Pool Spawner, the HUD and Save & Load as dependents of this system; see Dependencies.

## Formulas

> Constants marked `data file` are tuning values and live in external config, never hardcoded. The tuning data must contain every constant it defines; a missing, unknown or wrongly typed key is an error naming the key, never a silent default. All boundaries are stored as minutes of the day, so every comparison is exact in a 64-bit float.

**Constants.**

| Constant | Default | Safe range | Source | Used for |
|---|---|---|---|---|
| `MINUTES_PER_DAY` | 1440 | fixed | constant | Game minutes in a day |
| `MINUTES_PER_HOUR` | 60 | fixed | constant | Game minutes in an hour |
| `GAME_MINUTES_PER_REAL_SECOND` (R) | 1 | 0.5–2 | data file | Clock speed: one running real second is R game minutes |
| `START_HOUR` | 8 | [0, 24); practically 8–14 | data file | Hour a new game starts at |
| `DAWN_START` | 5 | strictly ascending in (0, 24) | data file | Start of dawn, in hours |
| `DAY_START` | 9 | as above | data file | Start of day |
| `DUSK_START` | 17 | as above | data file | Start of dusk |
| `NIGHT_START` | 21 | as above | data file | Start of night; night runs to the next `DAWN_START`, wrapping midnight |
| `MAX_ELAPSED` | 1e8 | fixed | constant | Validation ceiling in game minutes (about 3.2 years of continuous play) |
| `MAX_FRAME_DT` | 0.1 s | 0.05–0.25 | owned by Scene Flow (F3), read-only here | Ceiling on the `world_dt` the clock accepts |

**Constraints checked when the data loads (hard errors):** `0 < DAWN_START < DAY_START < DUSK_START < NIGHT_START < 24`; every phase at least 2 game hours long; and `MAX_FRAME_DT × R` (Scene Flow F3) smaller than the shortest phase, so one frame can never cross two boundaries. The boundary minutes are `DAWN_START × 60` = 300, `DAY_START × 60` = 540, `DUSK_START × 60` = 1020 and `NIGHT_START × 60` = 1260. The four boundary hours and `START_HOUR` are whole numbers of hours, so multiplying by 60 is exact. The error codes of the tuning data check are `missing_key`, `unknown_key`, `wrong_type`, `out_of_range`, `not_ascending`, `phase_too_short` and `step_exceeds_phase`, each with the offending key or constraint as the subject; `MAX_ELAPSED` is a constant, so a `MAX_ELAPSED` key in the data is an unknown key.

### F1. Advance each frame

The clock_advance formula is defined as:

`elapsed_next = min(elapsed + dt_eff · R, MAX_ELAPSED)` where `dt_eff = min(world_dt, MAX_FRAME_DT)` if `world_dt` is finite and at least 0, otherwise 0

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| elapsed | float64 | 0–MAX_ELAPSED | calculated, saved | `elapsed_game_minutes` before the step |
| world_dt | float s | 0–MAX_FRAME_DT (0.1) | Scene Flow input | Zero while frozen |
| dt_eff | float s | 0–MAX_FRAME_DT | calculated | `world_dt` with a NaN, infinite or negative value turned into 0 (time never goes backward) and a larger finite value clamped to `MAX_FRAME_DT` |
| R | float | 0.5–2 (default 1) | data file | Game minutes per running real second |
| elapsed_next | float64 | 0–MAX_ELAPSED | calculated | The new stored value |

**Output Range:** from `elapsed` up to `elapsed + 0.1 · R`, which at the defaults is up to 0.1 game minutes a frame (about 0.0167 at 60 fps). The result is never below the input and equals it exactly while frozen.
**Example:** `elapsed` = 539.95, `world_dt` = 0.1, R = 1 gives `elapsed_next` = 540.05, which crosses the 09:00 boundary (F5).

### F2. Derived values

The clock_derived formulas are defined as:

`minute_of_day = fposmod(elapsed, 1440)` · `day_index = roundi((elapsed − minute_of_day) / 1440)` · `hour = minute_of_day / 60`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| elapsed | float64 | 0–1e8 | stored | The single source of truth |
| minute_of_day | float64 | [0, 1440) | calculated | Exact for non-negative input, because the remainder of a float division is exact |
| day_index | int | 0–about 69,444 | calculated | Day counter, derived from the exact remainder so it cannot disagree with `minute_of_day` at midnight |
| hour | float64 | [0, 24) | calculated | For display and for tests that speak in hours |

**Output Range:** `minute_of_day` is in [0, 1440); `hour` is in [0, 24) with no clamp needed; `day_index` is a non-negative integer. For a negative or non-finite `elapsed` the result is undefined, and such a value is rejected at load. A debug build asserts `0 ≤ minute_of_day < 1440`.
**Examples:** `elapsed` = 1230: `minute_of_day` = 1230, `day_index` = 0, `hour` = 20.5, phase `dusk`; that is 750 game minutes after a new game at 08:00, or 12.5 running minutes. `elapsed` = 1500: `minute_of_day` = 60, `day_index` = 1, `hour` = 1.0, night of day 1. Eight hours of running play from a new game: `elapsed` = 480 + 28,800 = 29,280, which is `day_index` 20 and `hour` 8.0.
**Precision.** `elapsed` must stay a 64-bit float end to end (GDScript `float` is 64-bit, including in the web export); stored in a 32-bit type the per-frame step would round to 0 or 0.03 min at 100 hours and the clock would stall. Worst-case accumulation drift is about 3.1e-6 game minutes after 8 hours of play and 6.3e-4 after 100 hours, under 4% of one frame (0.0167 min). The time is stored as float64 minutes, not integer ticks, because ticks would need a carried remainder, a second state value that breaks the single-number rule. Save & Load should round `elapsed` to 1e-3 game minutes before writing and the round trip must be tested, since a JSON writer may not keep every digit.

### F3. Phase from the time

The clock_phase formula is defined as:

`phase = dawn` if `DAWN_START·60 ≤ m < DAY_START·60`; `day` if `DAY_START·60 ≤ m < DUSK_START·60`; `dusk` if `DUSK_START·60 ≤ m < NIGHT_START·60`; otherwise `night` (that is, `m ≥ NIGHT_START·60` or `m < DAWN_START·60`), where `m = minute_of_day`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| m (`minute_of_day`) | float | [0, 1440) | calculated (F2) | Input outside [0, 1440) is a programming error and asserts; it is never silently mapped |
| DAWN_START, DAY_START, DUSK_START, NIGHT_START | float h | defaults 5, 9, 17, 21 | data file | Phase starts in hours |
| phase | enum | dawn, day, dusk, night | calculated | Exactly one |

**Output Range:** exactly one of the four values for every `m` in [0, 1440); the function is total and the intervals are disjoint. A boundary belongs to the phase that begins there.

| Hour | Phase | Why |
|---|---|---|
| 0.0 | night | below 05:00 |
| 4.9999 | night | below 05:00 |
| 5.0 | dawn | closed at its start |
| 8.9999 | dawn | below 09:00 |
| 9.0 | day | the boundary belongs to the phase that begins there |
| 16.9999 | day | below 17:00 |
| 17.0 | dusk | |
| 20.9999 | dusk | below 21:00 |
| 21.0 | night | |
| 23.9999 | night | |

**Equivalent form (used by F5):** `N(e) = 4 · day_index + (number of boundary minutes ≤ minute_of_day)` is the number of boundaries crossed since the day-0 midnight, and `phase = ORDER[(N − 1) mod 4]` with `ORDER = [dawn, day, dusk, night]` and a non-negative modulo. Check: `N` = 0 gives night; `elapsed` = 540 gives `N` = 2 and day. A test asserts that F3 and this form agree at every 0.25 minutes across two days.
**Example:** `elapsed` = 1230, so the hour is 20.5, which is at least 17 and below 21, so `dusk`. A new game at 08:00 (`elapsed` = 480) is in `dawn`, in its last hour, and reaches `day` after one more running minute.

### F4. Time until the next phase boundary

The clock_remaining formula is defined as:

`remaining_game_min = fposmod(NEXT_START_MIN[phase] − minute_of_day, 1440)` · `remaining_run_s = remaining_game_min / R`, with `NEXT_START_MIN = {dawn: 540, day: 1020, dusk: 1260, night: 300}` at the defaults

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| minute_of_day | float | [0, 1440) | calculated | From F2 |
| NEXT_START_MIN[phase] | float min | 540, 1020, 1260, 300 | calculated from data | Start minute of the phase after the current one |
| remaining_game_min | float | (0, 480] at the defaults | calculated | Game minutes until `phase_changed` fires; the longest phase is 8 h |
| remaining_run_s | float s | (0, 480 / R] | calculated | Running time only; it does not move while the clock is frozen, so a HUD countdown must not claim wall-clock time |

**Output Range:** never 0, because a boundary exactly now already belongs to the current phase. It is correct across the night wrap because `fposmod` folds the negative night case into the next morning.
**Examples:** `minute_of_day` 1380 (23:00, night): `fposmod(300 − 1380, 1440)` = 360, which is 6 running minutes. `minute_of_day` 120 (night after midnight): 180. `minute_of_day` 1260 (exactly 21:00): 480. `minute_of_day` 1100 (dusk): 1260 − 1100 = 160, which is 2 min 40 s.

### F5. Events

The clock_events rule is defined as:

`n_phase = N(elapsed_next) − N(elapsed)`; for each `i` from 1 to `n_phase`, emit `phase_changed(ORDER[(g_i − 2) mod 4], ORDER[(g_i − 1) mod 4])` with `g_i = N(elapsed) + i` · `n_day = day_index(elapsed_next) − day_index(elapsed)`; emit `day_changed(new_day_index)` for each increment, in chronological order · all published values are updated before any event is emitted

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| N(e) | int | 0 to about 277,778 | calculated (F3) | Boundaries crossed since the day-0 midnight |
| n_phase, n_day | int | 0–1 in play | calculated | Boundaries and midnights crossed this step |
| g_i | int | 1 and up | calculated | Global index of the i-th crossed boundary |

**Output Range:** 0 or 1 event of each kind per frame in play. A boundary is crossed in a step exactly when `elapsed_old < B ≤ elapsed_new` (modulo a day): landing exactly on `B` fires the event that frame, and starting exactly on `B` fires nothing, so there is one event per boundary by construction and no stored "last phase" to drift. One frame cannot cross two boundaries because that needs a step of at least the shortest phase (240 game minutes at the defaults) against a maximum step of 0.1 · R; the load-time constraint enforces it. A midnight and a phase boundary cannot fall in one frame either (it would need a step over 240 minutes). The clock clamps `world_dt` itself (F1), so no step in play can cross several boundaries; only the pure function `events_between` (used by tests and debug tools) can, and it returns every crossed event in one merged chronological order.
**Examples:** `539.95 → 540.05`: `N` goes from 1 to 2, so one `phase_changed(dawn, day)`. `539.9 → 540.0` (an exact landing with representable steps): one event, and a further step to 540.05 fires none. `1439.95 → 1440.05`: `day_index` goes from 0 to 1, so one `day_changed(1)` and no `phase_changed` (night before and after). A new game at `elapsed` = 480, or a `load_time`, fires nothing.
**Test method:** boundary and event tests do not rely on accumulation: they set an exact time with `set_time` and take one step with a binary-exact `world_dt` (0.0625 or 0.09375). Accumulation tests simulate 8 hours of 1/60 s steps against `n · dt · R` with a tolerance of 1e-5 game minutes (1e-3 for 100 hours).

## Edge Cases

*`systems-designer` not consulted — Lean mode. Review manually before production.* Each entry names the exact condition and its resolution. A refused or rejected call changes nothing.

**Loading and setting the time**
- **If `load_time` receives a negative number, NaN, infinity, a value above `MAX_ELAPSED`, or a value that is not a number**: it is rejected with `{ok: false, code, subject}` (codes `not_a_number`, `not_finite`, `negative`, `above_max`) and the clock keeps its previous value; the caller treats it as a save error (Save & Load GDD).
- **If `load_time` lands exactly on a phase boundary or on midnight**: it is silent. The phase comes from F3 (the boundary belongs to the phase that begins there) and `day_index` from F2; no event fires.
- **If `load_time` or `set_time` is called while the world is running**: it takes effect at once and is silent; gameplay never calls either.
- **If a new game's `START_HOUR` lies in the night phase** (before `DAWN_START` or at or after `NIGHT_START`): the game starts at night; this is allowed.

**Advancing**
- **If `world_dt` is 0**: nothing changes and no event fires (the world is frozen).
- **If `world_dt` is NaN, infinite or negative**: it counts as 0 (F1) and a warning is logged once.
- **If `world_dt` is larger than `MAX_FRAME_DT`** (a bug upstream, since Scene Flow clamps it): the clock clamps it to `MAX_FRAME_DT`, logs a warning once, and so can cross at most one boundary in that frame.
- **If `elapsed` reaches `MAX_ELAPSED`**: it stops there, about 3.2 years of continuous play; the clock then stands still and logs once.
- **If the clock rate `R` is read from the tuning data**: it is read once when the data loads and stays fixed for the session.

**Phases and events**
- **If a step lands exactly on a boundary**: the event fires that frame; if a step starts exactly on one, nothing fires.
- **If midnight passes during the night phase**: only `day_changed` fires; no `phase_changed`, because night spans midnight.
- **If a listener registers after a boundary was crossed**: it gets no replay; it reads the current `phase` once when it starts and listens from then on.
- **If several listeners are registered**: they are called in the order they registered, after all published values have been updated, so a listener that reads `phase` sees the new phase.

**Reading and saving**
- **If a reader asks for the phase on the frame a boundary is crossed**: it sees the new phase.
- **If the world is frozen** (fishing, a menu, pause, a transition): the published values do not change, so a reader sees the same time throughout.
- **If the game is saved with a rounded time** (Save & Load rounds to 1e-3 game minutes): after loading, the time may differ by up to 0.0005 game minutes, which can move it across a boundary by at most that amount; loading is silent, so no event fires.

**Configuration**
- **If the tuning data has boundary hours that are not strictly ascending between 0 and 24, a phase shorter than 2 game hours, or `MAX_FRAME_DT × R` not smaller than the shortest phase**: loading the data fails and names the key or the constraint.

## Dependencies

**Upstream: none.** This is a Foundation system. The only thing it receives is `world_dt`, a plain number supplied each frame by the game loop from Scene Flow & Transitions; that is a data contract, not a build dependency, so no dependency is listed in the systems index (Scene Flow GDD).

**Downstream.** *Hard* means the consumer cannot function without this system; *soft* means it uses the values but works without them.

| System | Nature | Data interface | GDD status |
|---|---|---|---|
| Pool Spawner | Hard | Reads `phase` at each spawn decision; may listen to `phase_changed` | Not designed |
| Save & Load | Hard | Reads `elapsed_game_minutes` to save and calls `load_time` on load | Not designed |
| HUD & Interaction Prompt | Soft | Reads `hour` and `phase` for the clock icon | Not designed |
| Fishing Duel | Soft | Reads `phase` once when the fishing scene opens, to choose the sky | Not designed |
| Fish & Pool Data | Test-time contract (not a build dependency) | Pool-type time weights use the four phase identifiers; a test checks every key | Not designed |

**Systems index.** `design/gdd/systems-index.md` already lists the Pool Spawner, the HUD and Save & Load as dependents. The Fishing Duel should be added as a soft dependent, which changes no layer because the Duel sits above this system. Fish & Pool Data is deliberately **not** listed: adding it would move it out of the Foundation layer and re-layer the Pool Spawner and everything above it, so its use of the phase identifiers is a test-time contract, as with the region identifiers. Because none of these GDDs exists yet, every interface above is **provisional**.

## Visual/Audio Requirements

Not applicable. The clock itself draws and plays nothing. The day/night colour tint is out of scope for the MVP, and the clock icon is specified by the HUD GDD.

## Game Feel

Not applicable: the clock is invisible to the player. The one feel constraint is that time advances smoothly and never jumps or stalls, which the per-frame clamp (`MAX_FRAME_DT`) and the 64-bit storage guarantee.

## UI Requirements

None. This system has no interface. It publishes `hour` and `phase`, and the HUD & Interaction Prompt decides how to show them (the plan calls for a sun and moon icon, not a digital time).

## Cross-References

| Referenced | What this GDD takes or provides | Nature |
|---|---|---|
| `design/gdd/scene-flow-transitions.md` | Receives `world_dt` each frame (zero while frozen) and relies on its frame clamp `MAX_FRAME_DT`; the frame order puts `world_dt` after the context is derived | Consumed (data contract) |
| `design/registry/entities.yaml` | `max_frame_dt` (0.1 s) and `frame_clamp` | Consumed |
| Pool Spawner (not designed) | Reads `phase` at each spawn decision; its pool lifetimes must also be measured in running time (`world_dt`), so a long duel cannot expire pools while the phase stands still | Provisional interface and requirement |
| Fish & Pool Data (not designed) | Pool-type time weights use the identifiers in `PHASE_IDS`; a test checks every key | Test-time contract |
| HUD & Interaction Prompt (not designed) | Reads `hour` and `phase` for the clock icon; `remaining_run_s` counts running time only | Provisional interface |
| Save & Load (not designed) | Saves `elapsed_game_minutes` (rounded to 1e-3 game minutes) and calls `load_time`; the value must stay a 64-bit float | Provisional interface |
| Fishing Duel (not designed) | Reads `phase` once when the fishing scene opens, to choose the sky | Provisional interface |
| `PLAN.md` §5.4 | Source of the four phases, the 24-minute day and the clock being saved | Source |
| `design/game-brief.md` | MVP item 2: pools weighted by region and time | Source |
| `docs/engine-reference/godot/` | No `Core` module exists, so the engine's timing behaviour is NOT SOURCEABLE; the design relies on none of it | Engine gap |

## Acceptance Criteria

**Conventions.** Test types: **[Unit]** = gdUnit4 headless (BLOCKING gate); **[Integration]** = multi-system test or documented playtest (BLOCKING); **[Config/Data]** = smoke check (ADVISORY unless stated); **[Manual]** = retained evidence, ADVISORY. The clock is a plain object with no frame callback of its own, driven by `step(world_dt)`, and it exposes the pure functions `advance`, `derive`, `phase_at`, `boundary_count`, `phase_from_n`, `remaining` and `events_between`, plus `new_game()`, `load_time()` and `set_time()`. Tests inject the tuning data, `MAX_FRAME_DT`, `MAX_ELAPSED` and a fake logger through the constructor. Frame times are exact binary fractions (0.0625, 0.09375, 1/16) wherever a boundary matters; the 1/60 s fixture is used only in AC-15. Integer results and exactly representable values are asserted with `==`; a tolerance is stated where one is needed. Defaults unless a criterion says otherwise: R 1, `START_HOUR` 8, boundaries 5 / 9 / 17 / 21, `MAX_ELAPSED` 1e8, `MAX_FRAME_DT` 0.1. Every fallible call returns a result with `ok`, a stable `code` and a `subject`. "Unchanged" means all five published values are the same and zero events fired. Criteria marked *provisional* depend on a GDD that does not exist yet and are not passed vacuously.

**A. Derived values (F2)**
- **AC-01 [Unit]** `elapsed` 1230 gives `minute_of_day` 1230, `day_index` 0, `hour` 20.5 and phase `dusk`; 1500 gives 60, 1, 1.0 and `night`; 29280 gives `day_index` 20, `hour` 8.0 and `dawn`.
- **AC-02 [Unit]** For this fixed list of `elapsed` values, `minute_of_day` is below 1440, `hour` is below 24, and `day_index · 1440 + minute_of_day == elapsed` exactly: 1439.999, the largest double below 1440, 1440, 1440.0001, 2880, 99999999 and 1e8. For 1e8 the results are `minute_of_day` 640, `day_index` 69444, phase `day` and `N` 277778.

**B. Phase (F3)**
- **AC-03 [Unit]** The hours 0.0, 4.9999, 5.0, 8.9999, 9.0, 16.9999, 17.0, 20.9999, 21.0 and 23.9999 give night, night, dawn, dawn, day, day, dusk, dusk, night, night.
- **AC-04 [Unit]** Every minute 0 to 1439 yields a member of `PHASE_IDS`; the counts are dawn 240, day 480, dusk 240, night 480 at the defaults, and dawn 240, day 360, dusk 360, night 480 with the boundaries 6 / 10 / 16 / 22.
- **AC-05 [Unit]** With the boundaries 6 / 10 / 16 / 22, minutes 359, 360, 599, 600, 959, 960, 1319 and 1320 give night, dawn, dawn, day, day, dusk, dusk, night; F4, F5 and the `N` form are also run on this set.
- **AC-06 [Unit]** `phase_at` and `phase_from_n(boundary_count(...))` agree at every 0.25 minutes across two days, for the default set and the 6 / 10 / 16 / 22 set.
- **AC-07 [Unit]** `PHASE_IDS` is exactly [`dawn`, `day`, `dusk`, `night`] in that order.

**C. Advancing (F1)**
- **AC-08 [Unit]** A `world_dt` of 0 leaves `elapsed` exactly unchanged and fires no event.
- **AC-09 [Unit]** From 539.95, a `world_dt` of 0.1 at R 1 gives 540.05 within 1e-9.
- **AC-10 [Unit]** A `world_dt` of 0.0625 adds exactly 0.125 at R 2 and exactly 0.03125 at R 0.5.
- **AC-11 [Unit]** A `world_dt` of NaN, positive infinity, negative infinity, a negative number and −0.0 each leaves the clock unchanged and fires no event; one warning is logged for the first invalid value and none afterwards.
- **AC-12 [Unit]** A `world_dt` of 5.0 or 1e300 advances `elapsed` by exactly `MAX_FRAME_DT · R`, fires at most one event, and logs one warning (once, not on every such frame); a `world_dt` of exactly `MAX_FRAME_DT` logs no warning.
- **AC-13 [Unit]** From 1e8 − 0.05 a step of 0.1 gives exactly 1e8, further steps leave it there, and one log line is written; `load_time(MAX_ELAPSED)` followed by a step behaves the same; with an injected `MAX_ELAPSED` of 540.03, a step from 539.9375 still fires the 09:00 event exactly once.
- **AC-14 [Unit]** From `elapsed` 480, 23040 steps of 0.0625 give `elapsed` 1920, `day_index` 1, phase `dawn`, and exactly the events (dawn, day), (day, dusk), (dusk, night), `day_changed(1)`, (night, dawn), in that order, recorded by one ordered recorder.
- **AC-15 [Unit]** From `elapsed` 480, 8 hours of steps of 1/60 s match `480 + n · dt · R` within 1e-5 game minutes, end at 29280 with `day_index` 20, and fire 80 `phase_changed` and 20 `day_changed`; at `elapsed` 9.9e7 a step of 1/60 strictly increases `elapsed`. A 100-hour run of the pure `advance` function (a nightly, slow-tagged test) matches within 1e-3.

**D. Events (F5)**
- **AC-16 [Unit]** The step 539.95 → 540.05 fires exactly one `phase_changed(dawn, day)`, and a further step fires none.
- **AC-17 [Unit]** After `set_time(539.9375)`, a step of 0.0625 lands exactly on 540.0 and fires the event on that step, and the next step fires none; after `set_time(540.0)` a step fires none.
- **AC-18 [Unit]** `events_between` over one day returns the four payloads (dawn, day), (day, dusk), (dusk, night), (night, dawn), for the default set and for 6 / 10 / 16 / 22.
- **AC-19 [Unit]** The step 1439.95 → 1440.05 fires `day_changed(1)` and no `phase_changed`; the step 1439.9375 → 1440.0 fires `day_changed(1)` on the step that lands on 1440.
- **AC-20 [Unit]** A listener on each signal sees the new `elapsed_game_minutes`, `minute_of_day`, `hour`, `day_index` and `phase` when it is called.
- **AC-21 [Unit]** Three listeners on one signal are called in the order they registered.
- **AC-22 [Unit]** A listener registered after a boundary was crossed receives no replay.
- **AC-23 [Unit]** `new_game()`, `load_time()` and `set_time()` fire no event, including across a boundary and across midnight; after `set_time` moves the clock backward across a boundary, a small step fires nothing spurious.
- **AC-24 [Unit]** `events_between(530, 1130)` returns (dawn, day) then (day, dusk) in order, and `events_between(1250, 1450)` returns (dusk, night) then `day_changed(1)`, in that order.
- **AC-25 [Unit]** A step with a `world_dt` of 1e6 emits at most one event and does no unbounded work (an emission counter is at most 1); the per-step cost in normal play is constant, with no growth in memory use (a code-review item).

**E. Time until the next boundary (F4)**
- **AC-26 [Unit]** With the defaults: `minute_of_day` 1380 → 360; 120 → 180; 1260 → 480; 1100 → 160; 540 → 480; 300 → 240; 1020 → 240; 0 → 300.
- **AC-27 [Unit]** Across a full-day sweep the result is never 0 and never above the longest phase (480 at the defaults, 480 with 6 / 10 / 16 / 22, where `minute_of_day` 0 gives 360 and 1320 gives 480); `remaining_run_s` equals `remaining_game_min / R` at R 0.5, 1 and 2.
- **AC-28 [Unit]** For `minute_of_day` values on a 1/16 grid, `set_time(m)` then steps of 0.0625 over `remaining_game_min` fire exactly one event, on the last step.

**F. Starting and loading**
- **AC-29 [Unit]** `new_game()` sets `elapsed` 480, phase `dawn`, `day_index` 0 and fires no event; `START_HOUR` 3 and 22 start in `night`, 9 starts in `day`, and 5 starts in `dawn`.
- **AC-30 [Unit]** `load_time` rejects each of these with `ok` false, the stated code and the subject `elapsed`, leaving the clock unchanged: −1 (`negative`), NaN, positive and negative infinity (`not_finite`), 1e8 + 1 (`above_max`), and a string, null, boolean and array (`not_a_number`); an integer value, −0.0, 0 and `MAX_ELAPSED` are accepted.
- **AC-31 [Unit]** An accepted `load_time` stores the value exactly and silently; loading 540.0 gives phase `day` and loading 1440.0 gives `day_index` 1, and the next step fires nothing.
- **AC-32 [Integration, provisional on Save & Load]** Through the real JSON writer and reader, with rounding to 1e-3 game minutes, a saved and reloaded time differs by at most 5e-4 plus 1e-9; `load_time(540.0)` after saving 539.9996 gives `day`, is silent, and the next step fires nothing.

**G. Tuning data**
- **AC-33 [Unit]** The default data equals the constants table in Formulas.
- **AC-34 [Unit]** For each key, both ends of its safe range are accepted (R at 0.5 and 2; `START_HOUR` 0 and 23) and a value just outside fails with `out_of_range`; NaN and infinity fail for every float key.
- **AC-35 [Unit]** A missing key fails `missing_key`, an unknown key (including `MAX_ELAPSED`) fails `unknown_key`, and a wrongly typed value fails `wrong_type`, each naming the key, with no partial load.
- **AC-36 [Unit]** Non-ascending boundary hours fail `not_ascending`; a phase of 1 hour fails `phase_too_short` while 2 is accepted; with an injected `MAX_FRAME_DT`, `MAX_FRAME_DT · R` equal to the shortest phase in game minutes fails `step_exceeds_phase` and just below it passes. The validator takes a dictionary and does no file input or output.
- **AC-37 [Config/Data]** The shipped tuning file validates with the real `MAX_FRAME_DT`.

**H. Structure and determinism**
- **AC-38 [Unit]** The published values are read-only (getter-only properties); an attempt to write one has no effect, and a code-review check confirms no write to them outside the clock's own file.
- **AC-39 [Unit]** Over a fixed sequence mixing valid, NaN and negative `world_dt`, `elapsed` never decreases and never exceeds `MAX_ELAPSED`.
- **AC-40 [Unit]** A code-review check confirms the clock reads no engine time source and references no Pool Spawner, HUD or Save & Load symbol.
- **AC-41 [Unit]** With an injected contract-violation handler, calling `phase_at` with a value below 0 or at least 1440 invokes the handler.

**I. Integration and manual**
- **AC-42 [Integration, provisional on Scene Flow]** With the real Scene Flow, `elapsed` is unchanged across 10 s of Fishing, menu, pause, Boot and transition frames, and advances by 10 s of running time in the Island mode (a positive control).
- **AC-43 [Integration, provisional on Pool Spawner]** The Pool Spawner reads the phase at each spawn decision: the time weight of a night-only pool type is 0 during the day, and a fake clock whose phase changes between two decisions with no event delivered is honoured.
- **AC-44 [Integration, provisional on Fish & Pool Data]** Every key of the pool-type time weights is a member of `PHASE_IDS`; a typo or a wrong-case key fails.
- **AC-45 [Integration, playtest]** On a real device with a debug overlay of `elapsed_game_minutes` and a stopwatch, at 30 fps or more, `elapsed` advances 300 ± 6 game minutes over 5 minutes and stands still while paused; a 30-second hidden-tab run on the web build advances it by at most `MAX_FRAME_DT · R` on return; evidence retained.
- **AC-46 [Manual, ADVISORY]** The cost of `step` is logged on a web export; there is no pass threshold.

**Provisional coverage.** AC-32, AC-42, AC-43 and AC-44 depend on GDDs that do not exist yet (Save & Load, Pool Spawner, Fish & Pool Data). The driver of `step` is an architecture decision (Open Questions).

## Open Questions

No sprint or milestone dates exist yet, so targets are stated relative to the workflow.

| # | Question | Owner | Target |
|---|---|---|---|
| 1 | Who calls `step`, and how does `world_dt` reach the clock? (Shared with Scene Flow open question 2) | lead-programmer | ADR in `/create-architecture` |
| 2 | Does Save & Load round the saved time to 1e-3 game minutes and keep it a 64-bit float through the JSON round trip? | lead-programmer | Save & Load GDD |
| 3 | Must a pool type list weights for all four phases, and what does a missing phase key mean (weight 1, or an error)? | systems-designer | Fish & Pool Data GDD |
| 4 | How does the HUD show the time (icon only, or also a countdown from `remaining_run_s`)? | ux-designer | `/ux-design` |
| 5 | The day/night colour tint | art-director | Art bible (out of scope for the MVP) |
| 6 | A new game at 08:00 starts in dawn and meets the first night after 13 running minutes, which a short web session may never reach. Keep `START_HOUR` 8, or start later? | game-designer | After the first playtest |
| 7 | Is it right that the clock stands still in menus and during a duel (Scene Flow freezes the world)? | game-designer | Confirmed by design; revisit if players feel night never comes |
| 8 | Does the browser keep frames running or pause them in a hidden tab? NOT SOURCEABLE; verified by AC-45 | godot-specialist | Before the first playable |
| 9 | How is `set_time` kept out of release builds (a build flag or a separate test helper)? | lead-programmer | ADR in `/create-architecture` |
| 10 | Implementation test seams the architecture must provide: pure functions for F1–F5, constructor injection of the tuning data, `MAX_FRAME_DT`, `MAX_ELAPSED` and a logger, a fake logger, an ordered event recorder, a configuration factory, a `load_time` that accepts any value type, the exported `PHASE_IDS`, and a duck-typed fake clock for the Pool Spawner and HUD tests | lead-programmer | ADR in `/create-architecture` |
