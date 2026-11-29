# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is a one-control marker duel (hold to rise, release to fall, keep it over a moving fish bar) fun and skill-based, with clearly different difficulties?
# Date: 2026-11-29
extends Node2D

# --- Numbers copied from design/gdd/fishing-duel.md, gear-stat-engine.md, fish-and-pool-data.md and the registry ---
const W: float = 180.0
const H: float = 320.0
const DT: float = 1.0 / 60.0
const DUEL_TIME: float = 30.0
const RISE: float = 0.75          # starter pole, bar lengths per second while held
const FALL: float = 0.60          # starter pole, bar lengths per second when released
const MARKER: float = 0.10        # starter reel, marker size as a fraction of the bar
const REEL: float = 2.5           # starter reel, meters per second removed while overlapping
const WORM_BAR_BONUS: float = 0.30
const WORM_RATING: float = 0.95
const BAR_MIN: float = 0.05
const BAR_MAX: float = 0.60
const STEP_MIN: float = 0.15
const LINE_MIN: float = 20.0
const LINE_MAX: float = 30.0
const TIER_SPEED: Array[float] = [0.55, 0.80, 1.10, 1.50]   # fish bar speed by rating tier (playtest 1 feedback)
const DRIFT_SPEED: Array[float] = [0.05, 0.07, 0.10, 0.14]  # slow drift while "resting" (playtest 2 feedback: never still)
const DWELL_MIN: float = 0.4
const DWELL_MAX: float = 1.2
const SPECIES: Array[String] = ["Minnow", "Perch", "Pike"]
const TIERS: Array[String] = ["Easy", "Medium", "Hard", "Super hard"]
const PULL_FACTOR: Array[float] = [0.0, 0.0, 1.0, 2.5]
const POWERS: Array[float] = [1.0, 1.3, 1.6, 2.0]
const FISH: Dictionary = {
	"Minnow": {"bar": 0.30, "tip": 1.0, "pull": 0.6, "ch": 0.5},
	"Perch": {"bar": 0.20, "tip": 0.8, "pull": 1.0, "ch": 1.0},
	"Pike": {"bar": 0.12, "tip": 0.6, "pull": 1.6, "ch": 2.2},
}
const QUALITIES: Array = [
	{"name": "Normal", "bf": 1.0, "cm": 1.0},
	{"name": "Fine", "bf": 0.9, "cm": 1.08},
	{"name": "Excellent", "bf": 0.8, "cm": 1.16},
	{"name": "Perfect", "bf": 0.7, "cm": 1.24},
]
const LOG_PATH: String = "user://duels.csv"

enum State { IDLE, FIGHT, RESULT }

# --- layout (in the 180x320 view) ---
const BAR_X: float = 70.0
const BAR_W: float = 40.0
const BAR_TOP: float = 70.0
const BAR_H: float = 230.0

var tier_colors: Array[Color] = [Color(0.4, 0.85, 0.5), Color(0.95, 0.85, 0.3), Color(0.95, 0.55, 0.25), Color(0.9, 0.3, 0.3)]

var state: State = State.IDLE
var species_i: int = 1
var quality_i: int = 0
var power_i: int = 0

# plan
var s_f: float = 0.2
var f_speed: float = 0.35
var tip: float = 0.1
var pull_eff: float = 0.0
var tier: int = 1
var ratio: float = 1.0

# fight
var marker_c: float = 0.05
var fish_c: float = 0.5
var fish_target: float = 0.5
var fish_dwell: float = 0.0
var dwell_total: float = 0.0
var drift_dir: float = 1.0
var drift_flipped: bool = false
var fish_moving: bool = true
var m0: float = 20.0
var m: float = 20.0
var t: float = 0.0
var overlap_time: float = 0.0
var caught: bool = false
var overlapping: bool = false

# session
var tally: Array = [[0, 0], [0, 0], [0, 0], [0, 0]]   # per tier: [wins, casts]
var casts: int = 0
var last_result_msec: int = -1
var last_line: String = "Space or click to cast"

# modes
var bot_mode: bool = false
var shot_dir: String = ""


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot_mode = true
		elif a.begins_with("--shot="):
			shot_dir = a.substr(7)
	_plan()
	if bot_mode:
		_run_bot()
		get_tree().quit()
		return
	print("Duel log: ", ProjectSettings.globalize_path(LOG_PATH))
	if shot_dir != "":
		_shot_sequence()


func _plan() -> void:
	var sp: Dictionary = FISH[SPECIES[species_i]]
	var q: Dictionary = QUALITIES[quality_i]
	var p: float = POWERS[power_i]
	ratio = float(sp["ch"]) * float(q["cm"]) * WORM_RATING / sqrt(p)
	if ratio < 0.75:
		tier = 0
	elif ratio < 1.25:
		tier = 1
	elif ratio < 1.75:
		tier = 2
	else:
		tier = 3
	pull_eff = float(sp["pull"]) * PULL_FACTOR[tier]
	s_f = clampf(float(sp["bar"]) * float(q["bf"]) * (1.0 + WORM_BAR_BONUS), BAR_MIN, BAR_MAX)
	f_speed = TIER_SPEED[tier]
	tip = MARKER * float(sp["tip"])


func _start_fight(count: bool) -> void:
	var sp: Dictionary = FISH[SPECIES[species_i]]
	m0 = randf_range(LINE_MIN, LINE_MAX)
	m = m0
	marker_c = 0.0
	fish_c = 0.5
	_pick_target()
	t = 0.0
	overlap_time = 0.0
	caught = false
	overlapping = false
	state = State.FIGHT
	if count:
		casts += 1
		last_line = "Fighting..."


func _pick_target() -> void:
	var lo: float = s_f * 0.5
	var hi: float = 1.0 - s_f * 0.5
	for i in 20:
		fish_target = randf_range(lo, hi)
		if absf(fish_target - fish_c) >= STEP_MIN:
			break
	fish_moving = true


func _step(hold: bool) -> void:
	# order from the GDD: marker, fish bar, overlap, meters, timer, end check
	marker_c = clampf(marker_c + (RISE if hold else -FALL) * DT, 0.0, 1.0)   # now the power LEVEL, filled from the bottom
	if fish_moving:
		fish_c = move_toward(fish_c, fish_target, f_speed * DT)
		if is_equal_approx(fish_c, fish_target):
			fish_moving = false
			fish_dwell = randf_range(DWELL_MIN, DWELL_MAX)
			dwell_total = fish_dwell
			drift_dir = 1.0 if randf() < 0.5 else -1.0
			drift_flipped = false
	else:
		fish_dwell -= DT
		# never still: drift slowly one way, switch direction once, then make the next fast move
		fish_c = clampf(fish_c + drift_dir * DRIFT_SPEED[tier] * DT, s_f * 0.5, 1.0 - s_f * 0.5)
		if not drift_flipped and fish_dwell <= dwell_total * 0.5:
			drift_dir = -drift_dir
			drift_flipped = true
		if fish_dwell <= 0.0:
			_pick_target()
	# counts only while the dark tip [level - tip, level] touches the fish bar
	overlapping = marker_c > 0.0 and marker_c >= fish_c - s_f * 0.5 and maxf(0.0, marker_c - tip) <= fish_c + s_f * 0.5
	if overlapping:
		m -= REEL * DT
		overlap_time += DT
	else:
		m = minf(m0, m + pull_eff * DT)
	t += DT
	if m <= 0.000000001:
		_finish(true)
	elif t >= DUEL_TIME:
		_finish(false)


func _finish(won: bool) -> void:
	caught = won
	state = State.RESULT
	if bot_mode:
		return
	tally[tier][1] += 1
	if won:
		tally[tier][0] += 1
	last_line = ("CAUGHT in %.1fs" % t) if won else "ESCAPED (timer ran out)"
	last_line += "  -  Space: cast again"
	_log_duel(won)
	last_result_msec = Time.get_ticks_msec()


func _log_duel(won: bool) -> void:
	var existed: bool = FileAccess.file_exists(LOG_PATH)
	var f: FileAccess = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE if existed else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	if not existed:
		f.store_line("time,species,quality,power,tier,ratio,start_meters,result,duration_s,in_bar_pct,recast_delay_s")
	var delay: float = -1.0
	if prev_result_msec >= 0:
		delay = (cast_msec - prev_result_msec) / 1000.0
	f.store_line("%s,%s,%s,%.1f,%s,%.2f,%.1f,%s,%.2f,%.0f,%.1f" % [
		Time.get_datetime_string_from_system(), SPECIES[species_i], QUALITIES[quality_i]["name"],
		POWERS[power_i], TIERS[tier], ratio, m0, "caught" if won else "escaped", t,
		100.0 * overlap_time / maxf(t, 0.001), delay])
	f.close()


var prev_result_msec: int = -1
var cast_msec: int = 0


func _begin_cast() -> void:
	prev_result_msec = last_result_msec
	cast_msec = Time.get_ticks_msec()
	_start_fight(true)


func _is_hold() -> bool:
	if shot_dir != "":
		return marker_c < fish_c
	return Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _physics_process(_delta: float) -> void:
	if state == State.FIGHT:
		_step(_is_hold())
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.FIGHT:
		return
	var go: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				go = true
			KEY_1:
				species_i = 0
				_plan()
			KEY_2:
				species_i = 1
				_plan()
			KEY_3:
				species_i = 2
				_plan()
			KEY_Q:
				quality_i = (quality_i + 1) % QUALITIES.size()
				_plan()
			KEY_P:
				power_i = (power_i + 1) % POWERS.size()
				_plan()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	if go:
		_begin_cast()


# --- drawing ---
func _txt(pos: Vector2, text: String, size: int = 8, col: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.09, 0.15, 0.21))
	var tc: Color = tier_colors[tier]
	_txt(Vector2(6, 12), "%s  (%s)" % [SPECIES[species_i], QUALITIES[quality_i]["name"]], 9)
	_txt(Vector2(6, 24), "%s   ratio %.2f   P %.1f" % [TIERS[tier], ratio, POWERS[power_i]], 8, tc)
	# line meters
	draw_rect(Rect2(6, 30, 168, 10), Color(0.04, 0.07, 0.1))
	if state != State.IDLE:
		draw_rect(Rect2(6, 30, 168.0 * clampf(m / m0, 0.0, 1.0), 10), tc)
		_txt(Vector2(6, 54), "Line %.1f / %.1f m" % [maxf(m, 0.0), m0], 8)
		_txt(Vector2(112, 54), "Time %.1f / 30" % t, 8)
	# power bar
	draw_rect(Rect2(BAR_X, BAR_TOP, BAR_W, BAR_H), Color(0.04, 0.07, 0.1))
	draw_rect(Rect2(BAR_X - 1, BAR_TOP - 1, BAR_W + 2, 1), Color(0.5, 0.6, 0.7))
	draw_rect(Rect2(BAR_X - 1, BAR_TOP + BAR_H, BAR_W + 2, 1), Color(0.5, 0.6, 0.7))
	if state != State.IDLE:
		# fish catcher bar fill sits behind the power fill so the tip colour stays clean
		var fy: float = BAR_TOP + BAR_H - (fish_c + s_f * 0.5) * BAR_H
		draw_rect(Rect2(BAR_X - 6, fy, BAR_W + 12, s_f * BAR_H), Color(0.2, 0.55, 0.3))
		# power fill from the bottom, with a darker tip at the top
		var fill_h: float = marker_c * BAR_H
		var tip_h: float = minf(tip, marker_c) * BAR_H
		draw_rect(Rect2(BAR_X, BAR_TOP + BAR_H - fill_h, BAR_W, fill_h), Color(0.55, 0.8, 0.95))
		var tcol: Color = Color(0.75, 0.42, 0.05) if overlapping else Color(0.1, 0.3, 0.65)
		draw_rect(Rect2(BAR_X, BAR_TOP + BAR_H - fill_h, BAR_W, tip_h), tcol)
		# fish catcher bar outline on top
		draw_rect(Rect2(BAR_X - 6, fy, BAR_W + 12, s_f * BAR_H), Color(0.4, 1.0, 0.55), false, 1.0)
	# left info column
	_txt(Vector2(6, 78), "Bar %.2f" % s_f, 8, Color(0.7, 0.8, 0.9))
	_txt(Vector2(6, 88), "Speed %.2f" % f_speed, 8, Color(0.7, 0.8, 0.9))
	_txt(Vector2(6, 98), "Pull %.1f m/s" % pull_eff, 8, Color(0.7, 0.8, 0.9))
	_txt(Vector2(6, 108), "Tip %.2f" % tip, 8, Color(0.7, 0.8, 0.9))
	# right column: tally
	_txt(Vector2(120, 78), "Wins/casts", 8, Color(0.7, 0.8, 0.9))
	for i in 4:
		_txt(Vector2(120, 90 + i * 10), "%s %d/%d" % [TIERS[i], tally[i][0], tally[i][1]], 8, tier_colors[i])
	_txt(Vector2(120, 134), "Casts %d" % casts, 8, Color(0.7, 0.8, 0.9))
	# footer
	_txt(Vector2(6, 312), last_line, 8, Color(1, 1, 0.8))
	if state != State.FIGHT:
		_txt(Vector2(6, 160), "1-3 fish", 8, Color(0.6, 0.7, 0.8))
		_txt(Vector2(6, 170), "Q quality", 8, Color(0.6, 0.7, 0.8))
		_txt(Vector2(6, 180), "P power", 8, Color(0.6, 0.7, 0.8))


# --- bot: how winnable is each fish for a steady tracker? (not a measure of fun) ---
func _bot_win_rate(si: int, qi: int, pi: int, react_steps: int, trials: int) -> float:
	species_i = si
	quality_i = qi
	power_i = pi
	_plan()
	var wins: int = 0
	for n in trials:
		_start_fight(false)
		var hist: Array[float] = []
		while state == State.FIGHT:
			hist.append(fish_c)
			var seen: float = hist[maxi(0, hist.size() - 1 - react_steps)]
			_step(marker_c < seen)
		if caught:
			wins += 1
	return float(wins) / float(trials)


func _run_bot() -> void:
	print("species quality P tier ratio | tracker reacting in 0.2s | 0.5s")
	for si in 3:
		for qi in [0, 3]:
			for pi in [0, 2]:
				var fast: float = _bot_win_rate(si, qi, pi, 12, 100)
				var slow: float = _bot_win_rate(si, qi, pi, 30, 100)
				print("%-7s %-8s %.1f %-10s %.2f | %3.0f%% | %3.0f%%" % [
					SPECIES[si], QUALITIES[qi]["name"], POWERS[pi], TIERS[tier], ratio, fast * 100.0, slow * 100.0])


# --- screenshot mode ---
func _save_shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(shot_dir + "/" + file_name)


func _shot_sequence() -> void:
	await get_tree().create_timer(0.5).timeout
	await _save_shot("idle.png")
	species_i = 1
	_plan()
	_begin_cast()
	await get_tree().create_timer(3.0).timeout
	await _save_shot("fight.png")
	get_tree().quit()
