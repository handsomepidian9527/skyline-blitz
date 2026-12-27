extends Node
## v1.2 automated regression suite:
##  1 MainMenu lists ARCADE DEMO and triggers idle attract demo at 25 s.
##  2 90-second unified demo timeline (0-15, 15-30, 30-45, 45-60, 60-75, 75-90),
##    guaranteed segment progression, pause freezes demo_time, natural end returns to menu.
##  3 Mid-demo Esc exit (playable) and first-key exit (attract) release all scripted inputs.
##  4 Strict leaderboard & state isolation across 3 consecutive demo loops followed by 1P & 2P.
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase14.tscn

const MENU := preload("res://scenes/ui/main_menu.tscn")
const DEMO := preload("res://scenes/levels/arcade_demo.tscn")
const LEVEL := preload("res://scenes/levels/game_level.tscn")
const TEST_BOARD := "user://test_phase14_board.json"

var _failures := 0
var _routed := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	Leaderboard.use_path(TEST_BOARD)
	Leaderboard.reset_to_defaults()
	await _test_menu_demo_and_idle()
	await _test_demo_timeline_and_pause()
	await _test_demo_isolation_and_three_loops()
	Game.route_hook = Callable()
	Game.reset()
	Leaderboard.use_path(Leaderboard.DEFAULT_PATH)
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures else 0)


func _test_menu_demo_and_idle() -> void:
	print("-- v1.2 MainMenu ARCADE DEMO & 25 s idle attract")
	Game.reset()
	Game.route_hook = func(path: String) -> void: _routed = path
	_routed = ""
	var menu := MENU.instantiate()
	add_child(menu)
	await _frames(3)
	var items: Array = menu.call("get_menu_items")
	_check(items.has(&"demo"), "MainMenu shows ARCADE DEMO option")
	# Simulate 25.1 s idle -> attract demo triggers
	menu.set("_idle_t", 24.9)
	menu._process(0.25)
	_check(_routed == Game.SCENE_DEMO and Game.demo_mode and Game.demo_attract, "25 s idle launches attract auto-demo")
	menu.queue_free()
	await _frames(3)


func _test_demo_timeline_and_pause() -> void:
	print("-- v1.2 90-second timeline, pause freeze, natural finish")
	Game.reset()
	Game.route_hook = func(path: String) -> void: _routed = path
	_routed = ""
	Game.demo_mode = true
	Game.demo_attract = false
	var demo := DEMO.instantiate() as ArcadeDemo
	add_child(demo)
	await _frames(4)
	_check(demo.segment == 0 and demo.is_demo_mode(), "starts in Segment 0 (Drop In & Basics)")

	# Pause freezes demo_time
	var t_before := demo.demo_time
	get_tree().paused = true
	await _frames(10)
	_check(is_equal_approx(demo.demo_time, t_before), "demo_time does not advance while paused")
	get_tree().paused = false

	# Segment 1: FOR (15s) -> NEST (20s) -> C++ (25s)
	demo.seek_time(15.5)
	_check(demo.segment == 1 and demo.player.weapons.current.id == &"for", "15 s equips FOR LOOP")
	demo.seek_time(20.5)
	_check(demo.player.weapons.current.id == &"nest", "20 s equips NEST")
	demo.seek_time(25.5)
	_check(demo.player.weapons.current.id == &"cpp", "25 s equips C++ RAIL CANNON")

	# Segment 2: Py-Slug Tank (30s)
	demo.seek_time(30.5)
	_check(demo.segment == 2 and demo.player.in_tank, "30 s boards Py-Slug tank")

	# Segment 3: Java (45s) -> Burnout Zombie (52s)
	demo.seek_time(45.5)
	_check(demo.segment == 3 and not demo.player.in_tank and demo.player.buffs.is_active(&"java"), "45 s ejects tank & activates Java loading/GC")
	demo.seek_time(52.5)
	_check(demo.player.is_zombie, "52 s triggers Burnout Zombie")

	# Segment 4: Human form + VIBE CODING! (60s)
	demo.seek_time(60.5)
	_check(demo.segment == 4 and not demo.player.is_zombie and demo.player.drone.is_overdrive(), "60 s restores human form & triggers VIBE CODING!")

	# Segment 5: Legacy Mainframe Mech Overheat (75s)
	demo.seek_time(75.5)
	var boss := demo.level.get_node(^"BossZone/Boss") as BossMech
	_check(demo.segment == 5 and boss.is_in_overheat_phase(), "75 s enters Legacy Mainframe Mech Overheat Phase 2")
	_check(demo.hud._boss_bar_rect().end.y < 318.0, "ARCADE DEMO boss bar clears demo hint & bottom strip")

	# Pause + R during ARCADE DEMO restarts demo rather than soft-locking normal level
	var pm: PauseMenu = demo.level.get("pause_menu")
	_routed = ""
	pm.open()
	var r_ev := InputEventKey.new()
	r_ev.physical_keycode = KEY_R
	r_ev.pressed = true
	pm._unhandled_input(r_ev)
	_check(_routed == Game.SCENE_DEMO and Game.demo_mode, "Pause + R during ARCADE DEMO restarts SCENE_DEMO with demo_mode=true")
	_routed = ""

	# Natural finish at 90s
	demo.seek_time(90.0)
	_check(demo.finished and _routed == Game.SCENE_MENU and not Game.demo_mode, "90 s natural finish exits cleanly to MainMenu")
	demo.queue_free()
	await _frames(4)


func _test_demo_isolation_and_three_loops() -> void:
	print("-- v1.2 Leaderboard isolation, attract exit, 3 loops -> 1P & 2P")
	var board_before := JSON.stringify(Leaderboard.entries)
	Game.route_hook = func(path: String) -> void: _routed = path

	# Run 3 consecutive demo loops (1 playable Esc exit, 2 attract first-key/natural exits)
	for loop_idx in 3:
		_routed = ""
		Game.reset()
		Game.demo_mode = true
		Game.demo_attract = loop_idx > 0
		var demo := DEMO.instantiate() as ArcadeDemo
		add_child(demo)
		await _frames(4)
		# Even with a huge score, Leaderboard must reject writes during demo
		Game.score = 999999
		_check(not Leaderboard.qualifies(999999) and Leaderboard.add_entry("DMO", 999999, 10.0, "cloud") == -1,
			"loop %d: leaderboard blocks demo score writes" % (loop_idx + 1))
		demo._exit_guard = 0.0
		if loop_idx == 0:
			var esc := InputEventKey.new()
			esc.keycode = KEY_ESCAPE
			esc.pressed = true
			demo._input(esc)
		elif loop_idx == 1:
			var any_k := InputEventKey.new()
			any_k.keycode = KEY_SPACE
			any_k.pressed = true
			demo._input(any_k)
		else:
			demo.seek_time(90.0)
		_check(demo.finished and _routed == Game.SCENE_MENU and not Game.demo_mode, "loop %d: returns cleanly to MainMenu" % (loop_idx + 1))
		demo.queue_free()
		await _frames(4)

	var board_after := JSON.stringify(Leaderboard.entries)
	_check(board_before == board_after, "leaderboard contents are byte-for-byte identical after 3 demo loops")

	# Verify zero leaked scripted inputs
	var stuck := false
	for act: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"shoot", &"grenade", &"overdrive"]:
		if Input.is_action_pressed(act):
			stuck = true
	_check(not stuck, "no scripted inputs remain pressed after attract demo")

	# Launch normal 1P SOLO and 2P CO-OP runs after 3 demo loops
	for m in [Game.Mode.SOLO, Game.Mode.COOP]:
		Game.reset()
		Game.set_mode(m)
		Game.intro_drop = false
		var lvl := LEVEL.instantiate()
		add_child(lvl)
		await _frames(3)
		var p1: Player = lvl.get_node(^"Player")
		var p2: Player = lvl.get_node_or_null(^"Player2")
		var ok_run := not Game.demo_mode and Game.mission == 1 and Game.score == 0 and not p1.damage_immune and not p1.in_tank and not p1.is_zombie
		if m == Game.Mode.COOP:
			ok_run = ok_run and p2 != null
		_check(ok_run, "clean %s run starts after 3 demo loops" % ("2P CO-OP" if m == Game.Mode.COOP else "1P SOLO"))
		lvl.queue_free()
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
