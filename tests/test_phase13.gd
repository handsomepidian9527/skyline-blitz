extends Node
## v1.1 automated regression suite:
##  1 Main menu vertical items, keyboard + mouse hover/click (blank space does not start),
##    HOW TO PLAY / LEADERBOARD / SETTINGS modals, mode routing.
##  2 AgentGear silhouette parity between CharSelect and GameLevel, CHARGE rate labels,
##    transformation hide (zombie/tank), same-character CO-OP P1/P2 badges.
##  3 Combat feedback: 10/20/30 combo milestones (GOOD!/EXCELLENT!/GODLIKE!) with reset,
##    C++ multi-target PierceArc, GIT REVERT rewind afterimages, BossMech overheat & hitstop.
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase13.tscn

const MENU := preload("res://scenes/ui/main_menu.tscn")
const SELECT := preload("res://scenes/ui/char_select.tscn")
const LEVEL := preload("res://scenes/levels/game_level.tscn")
const CPP_WEAPON := preload("res://resources/weapons/cpp.tres")

var _failures := 0
var _routed := ""


class TargetDummy:
	extends Node2D
	var hits := 0
	func take_damage(_amt: int, _src := Vector2.INF) -> bool:
		hits += 1
		return true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	await _test_main_menu_v11()
	await _test_char_select_and_gear()
	await _test_combat_feedback()
	Game.route_hook = Callable()
	Game.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures else 0)


func _test_main_menu_v11() -> void:
	print("-- v1.1 Main Menu vertical routing & modals")
	Game.reset()
	Game.route_hook = func(path: String) -> void: _routed = path
	_routed = ""
	var menu := MENU.instantiate()
	add_child(menu)
	await _frames(3)
	var items: Array = menu.call("get_menu_items")
	_check(items.has(&"solo") and items.has(&"coop") and items.has(&"how_to_play") and items.has(&"leaderboard") and items.has(&"settings"),
		"menu lists 1P SOLO, 2P CO-OP, HOW TO PLAY, LEADERBOARD, SETTINGS")
	_check(menu.call("get_selected_id") == &"solo", "default selection is 1P SOLO")
	# Click blank space (top-left corner) must NOT start the game.
	var blank := InputEventMouseButton.new()
	blank.button_index = MOUSE_BUTTON_LEFT
	blank.pressed = true
	blank.position = Vector2(12, 12)
	menu._unhandled_input(blank)
	await _frames(2)
	_check(not bool(menu.get("_started")) and _routed == "", "clicking blank space does not start a run")
	# Open & close HOW TO PLAY, LEADERBOARD, SETTINGS modals.
	for modal_id: StringName in [&"how_to_play", &"leaderboard", &"settings"]:
		menu.call("activate_item", modal_id)
		await _frames(1)
		_check(menu.call("get_active_modal") == modal_id, "opens %s modal" % modal_id)
		if modal_id == &"settings":
			var crt_before := ScreenFx.crt_enabled
			menu.set("_settings_row", 3)
			menu.call("_adjust_setting", 1)
			_check(ScreenFx.crt_enabled != crt_before, "SETTINGS toggles CRT filter")
			menu.call("_adjust_setting", 1)
			var box: Rect2 = menu.call("_modal_rect")
			var vp_scale: Vector2 = menu.get_viewport().get_visible_rect().size / UiKit.SCREEN
			var crt_click := InputEventMouseButton.new()
			crt_click.button_index = MOUSE_BUTTON_LEFT
			crt_click.pressed = true
			crt_click.position = Vector2(box.position.x + box.size.x * 0.5, box.position.y + 54.0 + 3.0 * 34.0 + 4.0) * vp_scale
			var crt_before_click := ScreenFx.crt_enabled
			menu._unhandled_input(crt_click)
			_check(ScreenFx.crt_enabled != crt_before_click, "SETTINGS mouse click toggles CRT FILTER row")
			menu._unhandled_input(crt_click)
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		menu._unhandled_input(esc)
		await _frames(1)
		_check(menu.call("get_active_modal") == &"", "Esc closes %s modal" % modal_id)
	# Activate 2P CO-OP
	menu.call("activate_item", &"coop")
	_check(Game.mode == Game.Mode.COOP, "2P CO-OP sets COOP mode")
	await _frames(45)
	_check(_routed == Game.SCENE_CHAR_SELECT, "2P CO-OP routes to CharSelect")
	menu.queue_free()
	await _frames(3)


func _test_char_select_and_gear() -> void:
	print("-- v1.1 AgentGear silhouette parity & CHARGE rate")
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.character_id = &"iron"
	Game.p2_character = &"iron"
	var select := SELECT.instantiate()
	add_child(select)
	await _frames(3)
	var previews: Array = select.get("_previews")
	var all_geared := previews.size() == 3
	for p in previews:
		if p.get_node_or_null(^"AgentGear") == null:
			all_geared = false
	_check(all_geared, "all 3 Agent Select previews attach shared AgentGear")
	_check(String(Characters.get_data(&"hyper")["ai_rate_label"]) == "1.5X" and String(Characters.get_data(&"cloud")["ai_rate_label"]) == "1.0X",
		"AI charge rate labels are explicit (1.0X / 1.5X)")
	select.queue_free()
	await _frames(3)

	# Verify same-character CO-OP in game_level keeps AgentGear + P1/P2 badges & hides on transform
	Game.intro_drop = false
	var level := LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	var p1: Player = level.get_node(^"Player")
	var p2: Player = level.get_node(^"Player2")
	var g1 := p1.sprite.get_node_or_null(^"AgentGear") as AgentGear
	var g2 := p2.sprite.get_node_or_null(^"AgentGear") as AgentGear
	_check(g1 != null and g2 != null and g1.character_id == &"iron" and g2.character_id == &"iron", "in-game players share AgentGear matching selection")
	_check(p1.get_node_or_null(^"PlayerTag") != null and p2.get_node_or_null(^"PlayerTag") != null, "same-character CO-OP keeps P1/P2 tags")
	p1.in_tank = true
	await _frames(2)
	_check(not g1.visible, "AgentGear hides during Py-Slug tank transformation")
	p1.in_tank = false
	p1.is_zombie = true
	await _frames(2)
	_check(not g1.visible, "AgentGear hides during Burnout Zombie transformation")
	p1.is_zombie = false
	await _frames(2)
	_check(g1.visible, "AgentGear reappears cleanly in human form")
	level.queue_free()
	await _frames(4)


func _test_combat_feedback() -> void:
	print("-- v1.1 Combat feedback: milestones, C++ arc, GIT REVERT ghosts, BossMech")
	Game.reset()
	Game.intro_drop = false
	var level := LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	var p1: Player = level.get_node(^"Player")
	p1.damage_immune = true
	var seen: Array[String] = []
	var cb := func(_count: int, text: String) -> void: seen.append(text)
	Game.combo_milestone.connect(cb)
	for _i in 30:
		Game.register_kill()
	_check(seen == ["GOOD!", "EXCELLENT!", "GODLIKE!"], "10/20/30 kills emit GOOD!/EXCELLENT!/GODLIKE! once (%s)" % [str(seen)])
	Game.register_kill()
	_check(seen.size() == 3, "no duplicate milestone triggers within same chain")
	Game.break_combo()
	for _i in 10:
		Game.register_kill()
	_check(seen.size() == 4 and seen[3] == "GOOD!", "breaking combo allows GOOD! to re-trigger")
	Game.combo_milestone.disconnect(cb)

	# C++ multi-target electric arc
	p1.weapons.equip(CPP_WEAPON)
	var proj := get_tree().get_first_node_in_group(&"projectile_container")
	var bolt := CPP_WEAPON.projectile_scene.instantiate() as Bullet
	proj.add_child(bolt)
	bolt.setup(Vector2.RIGHT, 920.0, 12)
	var t1 := TargetDummy.new()
	var t2 := TargetDummy.new()
	t1.position = Vector2(200, 280)
	t2.position = Vector2(260, 280)
	level.add_child(t1)
	level.add_child(t2)
	bolt._on_hit(t1)
	bolt._on_hit(t2)
	_check(get_tree().get_nodes_in_group(&"pierce_arc").size() >= 1, "C++ multi-target pierce spawns blue-white electric arc")
	bolt.queue_free()
	t1.queue_free()
	t2.queue_free()

	# GIT REVERT rewind afterimages
	var rev := Pickup.from_reward(&"revert")
	p1.collect(rev)
	rev.free()
	_check(get_tree().get_nodes_in_group(&"rewind_afterimage").size() >= 4, "GIT REVERT spawns rewind afterimages")

	# BossMech overheat + hitstop without double settlement
	var boss := level.get_node(^"BossZone/Boss") as BossMech
	var score_before := Game.score
	boss.state = BossMech.State.IDLE
	boss._start_overheat()
	_check(boss.is_in_overheat_phase() and AudioManager.get_current_bgm() == &"boss", "BossMech overheat keeps boss music and enters phase 2")
	boss.die()
	var score_after_first := Game.score
	boss.die()
	_check(score_after_first > score_before and Game.score == score_after_first, "BossMech die() awards score once and prevents double settlement")
	ScreenFx.cancel_slow_mo()
	level.queue_free()
	await _frames(4)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
