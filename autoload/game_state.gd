extends Node
## Global run state, registered as the "Game" autoload.
## Score + multipliers (Kotlin x2, mission x1.5/x2/...), power-up modifiers, the selected agent,
## the endless mission loop (carry-over between missions), hitstop, and scene routing for the
## arcade loop (main menu -> char select -> game level (mission 1, 2, 3 ...) -> game over).

const SCENE_MENU := "res://scenes/ui/main_menu.tscn"
const SCENE_CHAR_SELECT := "res://scenes/ui/char_select.tscn"
const SCENE_LEVEL := "res://scenes/levels/game_level.tscn"
const SCENE_DEMO := "res://scenes/levels/arcade_demo.tscn"
const SCENE_GAME_OVER := "res://scenes/ui/game_over.tscn"

const CLEAR_BONUS := 3000
## Extra clear bonus per mission after the first.
const CLEAR_BONUS_STEP := 1000
## Time bonus = (PAR_TIME - mission time) * TIME_BONUS_PER_SEC, never below 0.
const PAR_TIME := 240.0
const TIME_BONUS_PER_SEC := 25
const LIFE_BONUS := 300
## Score multiplier gained for each mission after the first (mission 2 = x1.5, 3 = x2 ...).
const MISSION_MULT_STEP := 0.5
## Enemies get this much more HP per mission after the first.
const MISSION_HP_STEP := 0.2
## Life restored when moving on to the next mission.
const MISSION_HEAL := 2
## HIT COMBO: a kill within this many seconds of the previous one extends the chain.
const COMBO_WINDOW := 3.5
## [minimum chain length, kill-score multiplier], highest tier first.
const COMBO_TIERS := [[20, 3.0], [10, 2.0], [5, 1.5], [2, 1.2]]
const COMBO_MILESTONES := {10: "GOOD!", 20: "EXCELLENT!", 30: "GODLIKE!"}

enum Mode { SOLO, COOP }

const P1_ARROW_KEYS := {
	&"move_left": KEY_LEFT,
	&"move_right": KEY_RIGHT,
	&"move_up": KEY_UP,
	&"move_down": KEY_DOWN,
}

signal score_changed(score: int, multiplier: float)
signal modifiers_changed
## Any player-side hit on an enemy (feeds the AI drone's OVERDRIVE energy).
signal enemy_hit(amount: int)
signal enemy_killed(points: int, at: Vector2)
## Boss destroyed - the level shows the mission summary and starts the next mission.
signal mission_complete
## HIT COMBO chain changed (count 0 = chain broken).
signal combo_changed(count: int, multiplier: float)
## Fired once per chain when crossing 10 (GOOD!), 20 (EXCELLENT!), or 30 (GODLIKE!).
signal combo_milestone(count: int, text: String)

var score := 0
var score_multiplier := 1:
	set(v):
		score_multiplier = v
		score_changed.emit(score, total_multiplier())
var enemy_bullet_speed_scale := 1.0:
	set(v):
		enemy_bullet_speed_scale = v
		modifiers_changed.emit()
## Kotlin power-up hook for the AI drone.
var drone_fire_rate_multiplier := 1.0:
	set(v):
		drone_fire_rate_multiplier = v
		modifiers_changed.emit()

var character_id: StringName = &"cloud"
var mode := Mode.SOLO
var p2_character: StringName = &"cloud"
## Current HIT COMBO chain (kills in a row, each within COMBO_WINDOW of the last).
var combo := 0
var _combo_left := 0.0
var _combo_milestones_hit: Dictionary = {}
## Unscaled seconds since the run started (boss slow-mo still counts real time).
var run_time := 0.0
var running := false
## True from the first mission until the player dies / quits (the level scene reloads between missions).
var in_run := false
var mission := 1
var missions_cleared := 0
var mission_bonus_total := 0
var _mission_started_at := 0.0
## Hero state handed to the next mission: health, grenades, weapon path + ammo.
var carry: Dictionary = {}
var carry_p2: Dictionary = {}
## Filled by finish(): cleared, missions, base_score, bonuses [[label, points]], score, time, agent, rank.
var last_result: Dictionary = {}
## Set by the agent select screen: the next level load opens with the parachute drop-in.
## The level reads and clears it; levels instantiated directly never see it.
var intro_drop := false
var demo_mode := false
var demo_attract := false
## Tests set this to capture scene changes instead of performing them.
var route_hook := Callable()
## True while the player's knife is dealing damage: kills made then pay 3x AI energy.
var melee_strike := false

## Engine.time_scale the game wants (boss slow-mo). Hitstop temporarily overrides it.
var base_time_scale := 1.0
var _hitstop_frames := 0
var _web_state_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_mode(next_mode: Mode) -> void:
	mode = next_mode
	for action: StringName in P1_ARROW_KEYS:
		if not InputMap.has_action(action):
			continue
		var key_code: int = P1_ARROW_KEYS[action]
		var arrow_events: Array[InputEvent] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey and (event.physical_keycode == key_code or event.keycode == key_code):
				arrow_events.append(event)
		if mode == Mode.COOP:
			for event in arrow_events:
				InputMap.action_erase_event(action, event)
		elif arrow_events.is_empty():
			var event := InputEventKey.new()
			event.physical_keycode = key_code
			event.device = -1
			InputMap.action_add_event(action, event)


# --- Time scale / hitstop -----------------------------------------------------------

func set_time_scale(v: float) -> void:
	base_time_scale = v
	if _hitstop_frames <= 0:
		Engine.time_scale = v


## Freezes the game for a few rendered frames (arcade impact feel).
func hitstop(frames := 3) -> void:
	if frames <= 0:
		return
	_hitstop_frames = maxi(_hitstop_frames, frames)
	Engine.time_scale = 0.02


func is_hitstop() -> bool:
	return _hitstop_frames > 0


func _process(delta: float) -> void:
	if _hitstop_frames > 0:
		_hitstop_frames -= 1
		if _hitstop_frames == 0:
			Engine.time_scale = base_time_scale
	# The combo clock runs on game time and stands still while the game is paused.
	if combo > 0 and not get_tree().paused:
		_combo_left -= delta
		if _combo_left <= 0.0:
			break_combo()
	if OS.has_feature("web"):
		_web_state_t -= delta / maxf(Engine.time_scale, 0.01)
		if _web_state_t <= 0.0:
			_web_state_t = 0.08
			_publish_web_state()


func get_debug_snapshot() -> Dictionary:
	var scene := get_tree().current_scene
	var scene_name := String(scene.name) if scene else ""
	var p1: Player = null
	var p2: Player = null
	for n in get_tree().get_nodes_in_group(&"player"):
		if n is Player:
			if n.player_index == 0:
				p1 = n
			elif n.player_index == 1:
				p2 = n
	var level_node: Node = scene
	if p1 and p1.get_parent() and p1.get_parent().has_method("is_intro_active"):
		level_node = p1.get_parent()
	var intro_active := false
	if level_node and level_node.has_method("is_intro_active"):
		intro_active = bool(level_node.call("is_intro_active"))
	var demo_active := false
	if level_node and level_node.has_method("is_demo_mode"):
		demo_active = bool(level_node.call("is_demo_mode"))
	return {
		"scene": scene_name,
		"mode": "coop" if mode == Mode.COOP else "solo",
		"mission": mission,
		"score": score,
		"combo": combo,
		"paused": get_tree().paused,
		"timeScale": Engine.time_scale,
		"introActive": intro_active,
		"demoActive": demo_active or demo_mode,
		"demoAttract": demo_attract,
		"audioUnlocked": AudioManager.audio_unlocked,
		"controlsEnabled": p1 != null and p1.controls_enabled and not intro_active,
		"bombs": p1.grenades if p1 else -1,
		"p1Health": p1.health if p1 else -1,
		"p1Downed": p1.downed if p1 else false,
		"p2Health": p2.health if p2 else -1,
		"p2Downed": p2.downed if p2 else false,
		"p2Bombs": p2.grenades if p2 else -1,
		"grenadesInFlight": get_tree().get_nodes_in_group(&"grenade").size(),
		"crtEnabled": ScreenFx.crt_enabled,
	}


func _publish_web_state() -> void:
	JavaScriptBridge.eval("window.__skyline = %s;" % JSON.stringify(get_debug_snapshot()))


# --- Score --------------------------------------------------------------------------

func mission_multiplier() -> float:
	return 1.0 + MISSION_MULT_STEP * (mission - 1)


func total_multiplier() -> float:
	return score_multiplier * mission_multiplier()


## Adds points (multiplied) and returns the amount actually awarded.
func add_score(points: int) -> int:
	return _award(points * total_multiplier())


func _award(amount: float) -> int:
	var awarded := int(round(amount))
	score += awarded
	score_changed.emit(score, total_multiplier())
	return awarded


# --- HIT COMBO ----------------------------------------------------------------------

## Counts a kill for the chain and restarts the 3.5 s window. Returns the chain length.
func register_kill() -> int:
	combo += 1
	_combo_left = COMBO_WINDOW
	combo_changed.emit(combo, combo_multiplier())
	if combo in [5, 10, 15]:
		ScreenFx.combo_flash()
	if COMBO_MILESTONES.has(combo) and not _combo_milestones_hit.has(combo):
		_combo_milestones_hit[combo] = true
		var label: String = COMBO_MILESTONES[combo]
		combo_milestone.emit(combo, label)
		var sfx: StringName = &"good" if combo == 10 else (&"combo_rise" if combo == 20 else &"overdrive")
		AudioManager.play_sfx(sfx, 0.0, 2.0)
		var hud := get_tree().get_first_node_in_group(&"hud")
		if hud and hud.has_method("show_callout"):
			var st := PixelFont.Style.CYAN if combo == 10 else (PixelFont.Style.GOLD if combo == 20 else PixelFont.Style.RED)
			hud.show_callout(label, st, false)
	return combo


## Kill-score multiplier of the current chain: 2-4 x1.2, 5-9 x1.5, 10-19 x2, 20+ x3.
func combo_multiplier() -> float:
	for tier: Array in COMBO_TIERS:
		if combo >= int(tier[0]):
			return float(tier[1])
	return 1.0


## Remaining part of the combo window, 1.0 (just killed) .. 0.0 (chain breaks).
func combo_time_ratio() -> float:
	return clampf(_combo_left / COMBO_WINDOW, 0.0, 1.0) if combo > 0 else 0.0


func break_combo() -> void:
	_combo_milestones_hit.clear()
	if combo == 0:
		return
	combo = 0
	_combo_left = 0.0
	combo_changed.emit(0, 1.0)


## Score for a kill: extends the chain first, then applies combo x the usual multipliers.
func add_kill_score(points: int) -> int:
	register_kill()
	return _award(points * combo_multiplier() * total_multiplier())


func report_hit(amount: int) -> void:
	enemy_hit.emit(amount)


## Awards (multiplied) points for a kill and notifies listeners. Returns the awarded amount.
func report_kill(points: int, at: Vector2) -> int:
	var awarded := add_kill_score(points)
	enemy_killed.emit(awarded, at)
	return awarded


## Arcade announcer: plays the voice line and flashes its big callout on the HUD.
func announce(voice_key: StringName, style: PixelFont.Style = PixelFont.Style.GOLD) -> void:
	AudioManager.play_voice(voice_key)
	var text: String = AudioManager.VOICE_LINES.get(voice_key, "")
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud and hud.has_method("show_callout") and text != "":
		hud.show_callout(text, style, voice_key == &"vo_vibe_coding")


func reset() -> void:
	set_mode(Mode.SOLO)
	p2_character = character_id
	_hitstop_frames = 0
	ScreenFx.cancel_slow_mo()
	base_time_scale = 1.0
	Engine.time_scale = 1.0
	score = 0
	score_multiplier = 1
	enemy_bullet_speed_scale = 1.0
	drone_fire_rate_multiplier = 1.0
	in_run = false
	mission = 1
	missions_cleared = 0
	mission_bonus_total = 0
	_mission_started_at = 0.0
	carry = {}
	carry_p2 = {}
	intro_drop = false
	demo_mode = false
	demo_attract = false
	break_combo()


func start_demo(attract := false) -> void:
	reset()
	demo_mode = true
	demo_attract = attract
	character_id = &"cloud"
	p2_character = &"hyper"
	intro_drop = true
	goto(SCENE_DEMO)


func exit_demo() -> void:
	for act: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"shoot", &"grenade", &"overdrive"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)
	reset()
	goto(SCENE_MENU)


# --- Run / missions -----------------------------------------------------------------

func start_run() -> void:
	var selected_mode := mode
	var selected_character := character_id
	var selected_p2_character := p2_character
	var was_demo := demo_mode
	var was_attract := demo_attract
	reset()
	demo_mode = was_demo
	demo_attract = was_attract
	character_id = selected_character
	p2_character = selected_p2_character
	set_mode(selected_mode)
	run_time = 0.0
	running = true
	in_run = true
	last_result = {}


func tick(delta: float) -> void:
	if running:
		run_time += delta / maxf(Engine.time_scale, 0.01)


func mission_time() -> float:
	return run_time - _mission_started_at


## Boss down: adds the clear / time / life bonuses (not multiplied) and counts the mission.
func complete_mission(remaining_health: int) -> Dictionary:
	running = false
	var m_time := mission_time()
	var bonuses: Array = [
		["CLEAR BONUS", CLEAR_BONUS + CLEAR_BONUS_STEP * (mission - 1)],
		["TIME BONUS", maxi(0, int((PAR_TIME - m_time) * TIME_BONUS_PER_SEC))],
		["LIFE BONUS", remaining_health * LIFE_BONUS],
	]
	var total := 0
	for b: Array in bonuses:
		total += int(b[1])
	score += total
	mission_bonus_total += total
	missions_cleared += 1
	score_changed.emit(score, total_multiplier())
	return {"mission": mission, "bonuses": bonuses, "total": total, "time": m_time}


## Moves on to the next mission (the level scene is reloaded by the caller).
func advance_mission() -> void:
	mission += 1
	_mission_started_at = run_time
	running = true
	enemy_bullet_speed_scale = 1.0
	break_combo()


func capture_carry(player: Node, player_index := 0) -> void:
	var w: WeaponData = player.weapons.current
	var state := {
		"health": player.health,
		"grenades": player.grenades,
		"weapon": w.resource_path if w else "",
		"ammo": player.weapons.ammo,
	}
	if player_index == 1:
		carry_p2 = state
	else:
		carry = state


## Hero died (or quit with a score): builds the result shown on the game-over screen.
func finish(_cleared := false, _remaining_health := 0) -> Dictionary:
	running = false
	in_run = false
	var bonuses: Array = []
	if mission_bonus_total > 0:
		bonuses.append(["MISSION BONUS", mission_bonus_total])
	last_result = {
		"cleared": missions_cleared > 0, "missions": missions_cleared, "mission_reached": mission,
		"base_score": score - mission_bonus_total, "bonuses": bonuses, "score": score,
		"time": run_time, "agent": String(character_id), "rank": Ranks.for_score(score)["name"],
	}
	return last_result


func goto(path: String) -> void:
	_hitstop_frames = 0
	ScreenFx.cancel_slow_mo()
	base_time_scale = 1.0
	Engine.time_scale = 1.0
	AudioManager.stop_all_loops()
	get_tree().paused = false
	if route_hook.is_valid():
		route_hook.call(path)
		return
	get_tree().change_scene_to_file.call_deferred(path)


static func format_time(t: float) -> String:
	return "%d:%02d.%02d" % [int(t) / 60, int(t) % 60, int(fmod(t, 1.0) * 100.0)]


static func format_multiplier(m: float) -> String:
	return "X%d" % int(m) if is_equal_approx(m, roundf(m)) else "X%.1f" % m
