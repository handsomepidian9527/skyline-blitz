extends Node
## v1.0.1 automated regression suite:
##  1 HUD layout stress test (1P SOLO & 2P CO-OP): no 1UP/score overlap, full 7-digit score,
##    long weapon name (C++ RAIL CANNON), INF, both players downed, HIT COMBO + ACT banner.
##  2 Shortened opening banner while preserving the parachute intro drop.
##  3 Repeated level restart / menu cycling: no node accumulation, slow-mo & pause restored.
##  4 Web smoke telemetry snapshot (controlsEnabled, introActive, bombs, paused).
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase12.tscn

const LEVEL := preload("res://scenes/levels/game_level.tscn")
const MENU := preload("res://scenes/ui/main_menu.tscn")
const CPP_WEAPON := preload("res://resources/weapons/cpp.tres")

var _failures := 0
var level: Node2D
var player: Player
var player2: Player
var hud: CanvasLayer


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	await _test_hud_solo_stress()
	await _test_hud_coop_stress()
	await _test_intro_banner_and_telemetry()
	await _test_restart_and_menu_stability()
	Game.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures else 0)


func _fresh_level(mode: Game.Mode, drop := false) -> void:
	Game.reset()
	Game.set_mode(mode)
	Game.character_id = &"cloud"
	Game.p2_character = &"hyper"
	Game.intro_drop = drop
	level = LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	player = level.get_node(^"Player")
	player2 = level.get_node_or_null(^"Player2")
	hud = level.get_node(^"HUD")
	player.damage_immune = true
	if player2:
		player2.damage_immune = true


func _dispose_level() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	ScreenFx.cancel_slow_mo()
	if is_instance_valid(level):
		level.queue_free()
		await _frames(4)


func _test_hud_solo_stress() -> void:
	print("-- v1.0.1 HUD 1P SOLO stress test")
	await _fresh_level(Game.Mode.SOLO, false)
	Game.score = 9999999
	Game.score_multiplier = 2
	Game.score_changed.emit(Game.score, Game.total_multiplier())
	player.weapons.equip(CPP_WEAPON)
	hud.show_act_banner(1, "SUNSET STREET")
	for _i in 25:
		Game.register_kill()
	await _frames(2)
	var rects: Dictionary = hud.call("get_panel_rects")
	var one_up: Rect2 = rects["one_up"]
	var score: Rect2 = rects["score"]
	var p1_box: Rect2 = rects["p1_box"]
	var arms_box: Rect2 = rects["arms_box"]
	var score_box: Rect2 = rects["score_box"]
	var weapon: Rect2 = rects["weapon"]
	var arms: Rect2 = rects["arms"]
	var bomb: Rect2 = rects["bomb"]
	_check(not one_up.intersects(score), "1UP %s does not overlap 7-digit Score %s" % [one_up, score])
	_check(not p1_box.intersects(arms_box) and not arms_box.intersects(score_box), "SOLO panels do not overlap")
	_check(p1_box.end.x < score_box.position.x and score_box.end.x <= 640.0, "SOLO status is left, score/mission is right")
	_check(weapon.end.x <= arms_box.end.x, "C++ RAIL CANNON fits inside ARMS_BOX (%.0f <= %.0f)" % [weapon.end.x, arms_box.end.x])
	_check(not arms.intersects(bomb), "ARMS value does not overlap BOMB value")
	player.weapons.equip(load("res://resources/weapons/pistol.tres"))
	await _frames(1)
	_check(hud.get_node(^"Root/ArmsValue").text == "INF", "Pistol still displays INF")
	_check(hud.call("is_combo_showing") and hud.call("is_act_banner_showing"), "HIT COMBO and ACT banner coexist")
	var act_bottom: float = hud.ACT_Y + hud._act_label.custom_minimum_size.y + 7.0
	_check(hud.COMBO_Y > act_bottom, "COMBO clears ACT banner (%.0f > %.0f)" % [hud.COMBO_Y, act_bottom])
	await _dispose_level()


func _test_hud_coop_stress() -> void:
	print("-- v1.0.1 HUD 2P CO-OP symmetrical stress test")
	await _fresh_level(Game.Mode.COOP, false)
	Game.score = 9999999
	Game.score_multiplier = 2
	Game.score_changed.emit(Game.score, Game.total_multiplier())
	player.weapons.equip(CPP_WEAPON)
	player2.weapons.equip(CPP_WEAPON)
	player.downed = true
	player.downed_changed.emit(true)
	player2.downed = true
	player2.downed_changed.emit(true)
	hud.show_act_banner(2, "NIGHT SKYWAY")
	for _i in 12:
		Game.register_kill()
	await _frames(2)
	var rects: Dictionary = hud.call("get_panel_rects")
	var p1_box: Rect2 = rects["p1_box"]
	var score_box: Rect2 = rects["score_box"]
	var p2_box: Rect2 = rects["p2_box"]
	var one_up: Rect2 = rects["one_up"]
	var score: Rect2 = rects["score"]
	_check(not p1_box.intersects(score_box) and not score_box.intersects(p2_box) and not p1_box.intersects(p2_box),
		"CO-OP 1P, center score, and 2P panels do not overlap")
	_check(is_equal_approx(p1_box.size.x, p2_box.size.x), "CO-OP 1P and 2P panels are symmetrical in width")
	_check(p1_box.position.x >= 0.0 and p2_box.end.x <= 640.0, "CO-OP panels fit cleanly within 640 px")
	_check(not one_up.intersects(score), "CO-OP 1UP and centered 7-digit Score do not overlap")
	_check(bool(hud.get("_p1_downed")) and bool(hud.get("_p2_downed")), "HUD tracks both downed players cleanly")
	await _dispose_level()


func _test_intro_banner_and_telemetry() -> void:
	print("-- v1.0.1 shortened opening banner + Web telemetry")
	await _fresh_level(Game.Mode.SOLO, true)
	_check(level.INTRO_BANNER_TIME <= 1.5 and level.LEVEL_BANNER_TIME <= 1.2, "opening banner duration shortened (%.1fs / %.1fs)" % [level.INTRO_BANNER_TIME, level.LEVEL_BANNER_TIME])
	_check(level.is_intro_active() and not player.controls_enabled, "intro drop locks controls while parachuting")
	var snap_drop: Dictionary = Game.get_debug_snapshot()
	_check(snap_drop["introActive"] == true and snap_drop["controlsEnabled"] == false, "telemetry reports introActive & controlsEnabled=false during drop")
	# Wait for drop + pose to finish
	var waited := 0
	while level.is_intro_active() and waited < 360:
		await _frames(1)
		waited += 1
	_check(not level.is_intro_active() and player.controls_enabled, "controls unlock cleanly after parachute landing")
	var snap_ready: Dictionary = Game.get_debug_snapshot()
	_check(snap_ready["controlsEnabled"] == true and int(snap_ready["bombs"]) == player.grenades, "telemetry reports controlsEnabled=true and exact bomb count")
	await _dispose_level()


func _test_restart_and_menu_stability() -> void:
	print("-- v1.0.1 repeated restarts & menu transitions (no leak/stuck state)")
	var counts: Array[int] = []
	Game.route_hook = func(_p: String) -> void: pass
	for cycle in 3:
		await _fresh_level(Game.Mode.SOLO, false)
		ScreenFx.slow_mo(0.25, 2.0)
		get_tree().paused = true
		Game.goto(Game.SCENE_MENU)
		_check(is_equal_approx(Engine.time_scale, 1.0) and not get_tree().paused, "cycle %d: time_scale and pause restore on transition" % (cycle + 1))
		await _dispose_level()
		var menu := MENU.instantiate()
		add_child(menu)
		await _frames(3)
		menu.queue_free()
		await _frames(4)
		counts.append(get_tree().get_node_count())
	Game.route_hook = Callable()
	_check(counts[2] <= counts[0] + 2, "node count stays flat across 3 restarts (%s)" % [str(counts)])


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
