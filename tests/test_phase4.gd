extends Node
## Headless test for Phase 4: arcade loop (menu -> select -> level -> result), agents,
## leaderboard persistence, ranks, name entry, one-key restart, web export preset, audio unlock,
## and a scripted bot run measuring the stage length.
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase4.tscn

const TEST_BOARD := "user://test_leaderboard.json"

var _failures := 0
var _routes: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.route_hook = func(p: String) -> void: _routes.append(p)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_BOARD))
	Leaderboard.use_path(TEST_BOARD)

	_test_project()
	_test_ranks()
	_test_leaderboard()
	await _test_audio_unlock()
	await _test_bgm()
	await _test_menu()
	await _test_char_select()
	await _test_agents()
	await _test_level_layout()
	await _test_bot_run()
	await _test_game_over()
	await _test_defeat_flow()

	Game.route_hook = Callable()
	Game.character_id = &"cloud"
	Leaderboard.use_path(Leaderboard.DEFAULT_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_BOARD))
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


# --- Project / export ------------------------------------------------------------

func _test_project() -> void:
	print("-- project + web export preset")
	_check(ProjectSettings.get_setting("application/run/main_scene") == Game.SCENE_MENU, "main scene is main_menu.tscn")
	for p in [Game.SCENE_MENU, Game.SCENE_CHAR_SELECT, Game.SCENE_LEVEL, Game.SCENE_GAME_OVER]:
		_check(ResourceLoader.exists(p), "%s exists" % p.get_file())
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	_check(cfg.get_value("preset.0", "platform", "") == "Web", "preset 0 targets Web")
	_check(cfg.get_value("preset.0.options", "variant/thread_support", true) == false, "thread support OFF (single-threaded build)")
	_check(String(cfg.get_value("preset.0", "exclude_filter", "")).contains("tests/*"), "tests / tools / docs excluded from the export")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility", "Compatibility renderer (WebGL 2)")


func _test_ranks() -> void:
	print("-- rank tiers")
	var cases := [[0, "BRONZE"], [4999, "BRONZE"], [5000, "SILVER"], [15000, "GOLD"], [30000, "PLATINUM"], [60000, "SKY LEGEND"], [99999, "SKY LEGEND"]]
	var ok := true
	for c: Array in cases:
		if Ranks.for_score(c[0])["name"] != c[1]:
			ok = false
			print("    %d -> %s (want %s)" % [c[0], Ranks.for_score(c[0])["name"], c[1]])
	_check(ok, "BRONZE / SILVER / GOLD / PLATINUM / SKY LEGEND thresholds")


func _test_leaderboard() -> void:
	print("-- leaderboard")
	var names: Array = Leaderboard.entries.map(func(e: Dictionary) -> String: return e["name"])
	_check(names.has("JET") and names.has("C9!") and names.has("BUG"), "fresh board seeded with JET / C9! / BUG (%s)" % str(names))
	_check(FileAccess.file_exists(TEST_BOARD), "board saved to user:// json")
	_check(Leaderboard.today_top(3).size() == 3, "seeded records count as today's top 3")
	var sorted := true
	for i in Leaderboard.entries.size() - 1:
		if Leaderboard.entries[i]["score"] < Leaderboard.entries[i + 1]["score"]:
			sorted = false
	_check(sorted, "sorted by score")
	var pos := Leaderboard.add_entry("kir", 50000, 277.7, "iron")
	_check(pos == 1 and Leaderboard.entries[1]["name"] == "KIR", "new 50000 entry lands 2nd, name upper-cased")
	Leaderboard.load_board()
	_check(Leaderboard.entries[1]["name"] == "KIR" and Leaderboard.entries[1]["agent"] == "iron", "reload from disk keeps it")
	for i in 12:
		Leaderboard.add_entry("AAA", 20000 + i, 0.0)
	_check(Leaderboard.entries.size() == Leaderboard.MAX_ENTRIES, "capped at 10 entries")
	_check(not Leaderboard.qualifies(100), "low score doesn't qualify on a full board")
	Leaderboard.reset_to_defaults()


func _test_audio_unlock() -> void:
	print("-- web audio unlock")
	AudioManager.audio_unlocked = false
	AudioManager.play_bgm(&"menu")
	_check(AudioManager.get_current_bgm() == &"menu", "BGM request remembered while locked")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	_check(AudioManager.audio_unlocked, "first key press unlocks audio")
	var rel := ev.duplicate()
	rel.pressed = false
	Input.parse_input_event(rel)
	await _frames(1)


# --- BGM -----------------------------------------------------------------------

func _test_bgm() -> void:
	print("-- BGM files + wiring")
	AudioManager.audio_unlocked = true
	# key -> [min s, max s, loops]
	var expect := {
		&"menu": [140.0, 150.0, true], &"char_select": [95.0, 99.0, true], &"stage": [150.0, 157.0, true],
		&"boss": [170.0, 174.5, true], &"victory": [55.0, 60.0, false],
	}
	for key: StringName in expect:
		var e: Array = expect[key]
		var stream := AudioManager._get_bgm_stream(key)
		var ogg := stream as AudioStreamOggVorbis
		_check(ogg != null, "%s.ogg loads as Ogg Vorbis" % key)
		if ogg == null:
			continue
		var len := ogg.get_length()
		_check(len >= e[0] and len <= e[1], "%s length %.1f s" % [key, len])
		_check(ogg.loop == e[2], "%s loop = %s" % [key, e[2]])
	_check(AudioManager._get_bgm_stream(&"boss").get_length() < 175.0, "boss.ogg ends before the mechanical explosion tail (raw track 180.4 s)")
	var stray := false
	for f in DirAccess.get_files_at("res://assets/audio/bgm"):
		if f.get_extension().to_lower() in ["m4a", "mp4", "aac"]:
			stray = true
	_check(not stray, "no .m4a left in assets/ (raw files live in docs/raw_audio)")
	# Each screen asks for its own track, and it actually plays.
	var screens := [[Game.SCENE_MENU, &"menu"], [Game.SCENE_CHAR_SELECT, &"char_select"], [Game.SCENE_LEVEL, &"stage"]]
	for sc: Array in screens:
		Game.reset()
		var n: Node = (load(sc[0]) as PackedScene).instantiate()
		add_child(n)
		await _frames(3)
		_check(AudioManager.get_current_bgm() == sc[1] and AudioManager._active_music.playing and AudioManager._active_music.stream == AudioManager._get_bgm_stream(sc[1]),
			"%s plays %s.ogg" % [String(sc[0]).get_file(), sc[1]])
		if sc[1] == &"stage":
			(n.get_node(^"BossZone") as CombatZone).activate()
			await _frames(2)
			_check(AudioManager.get_current_bgm() == &"boss" and AudioManager._active_music.playing, "boss arena switches to boss.ogg")
		n.queue_free()
		await _frames(2)
	Game.last_result = {"cleared": true, "missions": 1, "base_score": 100, "bonuses": [], "score": 100, "time": 10.0, "agent": "cloud", "rank": "BRONZE"}
	var go: Node = load(Game.SCENE_GAME_OVER).instantiate()
	add_child(go)
	await _frames(3)
	_check(AudioManager.get_current_bgm() == &"victory" and AudioManager._active_music.playing, "result screen after a cleared mission plays victory.ogg once")
	go.queue_free()
	await _frames(2)
	Game.last_result["cleared"] = false
	go = load(Game.SCENE_GAME_OVER).instantiate()
	add_child(go)
	await _frames(3)
	_check(AudioManager.get_current_bgm() == &"game_over" and AudioManager._active_music.playing, "defeat after prior missions plays game-over music")
	_check(AudioManager._get_bgm_stream(&"game_over") != null, "defeat music is available")
	for key in [&"shoot_pistol", &"shoot_for", &"shoot_nest", &"shoot_tank", &"explosion", &"boss_death", &"break_glitch", &"enemy_hit", &"hurt", &"player_death", &"land", &"jump"]:
		_check(AudioManager.get_sfx_stream(key) is AudioStreamOggVorbis, "%s loads layered Ogg audio" % key)
	go.queue_free()
	await _frames(2)
	AudioManager.stop_bgm(0.01)
	await _frames(3)


# --- Menu flow -----------------------------------------------------------------

func _test_menu() -> void:
	print("-- main menu")
	var menu: Node = load(Game.SCENE_MENU).instantiate()
	add_child(menu)
	await _frames(3)
	_check(menu.get_hiscore_text() == "HI-SCORE %07d" % Leaderboard.best_score(), "HI-SCORE shows the board's best (%s)" % menu.get_hiscore_text())
	var rows: Array[String] = menu.get_top_rows()
	_check(rows[0].contains("JET") and rows[1].contains("C9!"), "today's top 3 preview (%s)" % str(rows))
	_check(_find_text(menu, "PRESS START") and _find_text(menu, "INSERT COIN"), "PRESS START / INSERT COIN labels")
	_check(_find_type(menu, "KeyHints"), "keycap controls row")
	var keys := ""
	for n in menu.find_children("*", "Control", true, false):
		if n is KeyHints:
			keys = str((n as KeyHints).hints)
	_check(keys.contains('"Q"') and keys.contains("BREAK BOMB") and keys.contains('"K"') and keys.contains("PAUSE"), "key row shows Q = BREAK BOMB and K = PAUSE")
	_routes.clear()
	await _press_key(KEY_ENTER)
	await _wait_route(60)
	_check(_routes == [Game.SCENE_CHAR_SELECT], "Enter goes to char select")
	menu.queue_free()
	await _frames(2)


func _test_char_select() -> void:
	print("-- char select")
	Game.character_id = &"cloud"
	var cs: Node = load(Game.SCENE_CHAR_SELECT).instantiate()
	add_child(cs)
	await _frames(3)
	_check(cs.selected_id() == &"cloud", "starts on CLOUD STRIKER")
	await _press_key(KEY_D)
	await _press_key(KEY_RIGHT)
	_check(cs.selected_id() == &"iron", "D / Right move to IRON CODER")
	await _press_key(KEY_A)
	_check(cs.selected_id() == &"hyper", "A moves back to HYPER RUNNER")
	_routes.clear()
	await _press_key(KEY_SPACE)
	await _wait_route(90)
	_check(Game.character_id == &"hyper" and _routes == [Game.SCENE_LEVEL], "Space confirms -> level with HYPER RUNNER")
	cs.queue_free()
	await _frames(2)


func _test_agents() -> void:
	print("-- agents")
	var expect := {&"cloud": [5, 145.0, 10, 1.0], &"hyper": [4, 145.0 * 1.15, 10, 1.5], &"iron": [6, 145.0 * 0.9, 15, 1.0]}
	for id: StringName in expect:
		Game.character_id = id
		var level: Node = _new_level()
		await _frames(3)
		var p: Player = level.get_node(^"Player")
		var e: Array = expect[id]
		var hud := level.get_node(^"HUD")
		_check(p.max_health == e[0] and p.health == e[0] and hud.get_life_segments() == e[0], "%s: %d life (HUD %d segments)" % [id, p.health, hud.get_life_segments()])
		_check(is_equal_approx(p.run_speed, e[1]) and p.grenades == e[2] and is_equal_approx(p.drone.energy_gain, e[3]),
			"%s: speed %.0f, %d bombs, AI gain x%.1f" % [id, p.run_speed, p.grenades, p.drone.energy_gain])
		var mat := p.sprite.material as ShaderMaterial
		_check(bool(mat.get_shader_parameter(&"recolor")) == (id != &"cloud"), "%s: palette shader %s" % [id, "on" if id != &"cloud" else "off (classic colors)"])
		level.queue_free()
		await _frames(2)
	Game.character_id = &"cloud"


# --- Level ---------------------------------------------------------------------

func _new_level() -> Node:
	Game.reset()
	var level: Node = (load(Game.SCENE_LEVEL) as PackedScene).instantiate()
	add_child(level)
	return level


func _test_level_layout() -> void:
	print("-- game level structure")
	var level: Node = _new_level()
	await _frames(3)
	var zones: Array[CombatZone] = []
	for n in ["Zone1", "Zone2", "Zone3", "Zone4", "Zone5", "Zone6"]:
		zones.append(level.get_node(NodePath(n)) as CombatZone)
	var bz := level.get_node(^"BossZone") as CombatZone
	var ordered := true
	for i in zones.size() - 1:
		if zones[i].trigger_x >= zones[i + 1].trigger_x:
			ordered = false
	_check(ordered and zones[5].trigger_x < bz.trigger_x and bz.boss_fight, "6 combat zones in order, then the boss arena")
	var total := 0
	var min_enemies := 99
	for z in zones:
		total += z.get_enemies().size()
		min_enemies = mini(min_enemies, z.get_enemies().size())
	_check(total >= 36 and min_enemies >= 4, "%d zone enemies, at least %d per zone" % [total, min_enemies])
	var supplies := level.get_node(^"Supplies").get_children()
	var pows := level.get_node(^"Pows").get_children()
	_check(supplies.size() >= 12 and supplies.size() <= 16 and pows.size() >= 8 and pows.size() <= 10,
		"leaner loot: %d crates + %d POW engineers (v2 had 28 + 16)" % [supplies.size(), pows.size()])
	var kinds := {}
	for c in supplies:
		kinds[c.reward] = true
	for c in pows:
		kinds[c.reward] = true
	var all_there := true
	for r in [&"for", &"nest", &"while", &"bomb", &"python", &"java", &"kotlin", &"energy", &"pto", &"coffee", &"duck", &"snack"]:
		if not kinds.has(r):
			all_there = false
			print("    missing reward ", r)
	_check(all_there, "every weapon / language / score item appears somewhere in the stage")
	var warm_weapon := false
	for c in supplies:
		if c.global_position.x < zones[0].trigger_x and c.reward == &"for":
			warm_weapon = true
	_check(warm_weapon, "warm-up has a weapon crate")
	var tank_pows := 0
	for c in pows:
		if c.reward == &"python":
			tank_pows += 1
	var tank_crates := 0
	for c in supplies:
		if c.reward == &"python":
			tank_crates += 1
	_check(tank_pows + tank_crates == 1, "exactly one Python tank per mission (%d)" % (tank_pows + tank_crates))
	var hanging := 0
	for c in pows:
		if c.hanging:
			hanging += 1
	_check(hanging >= 3 and pows.size() - hanging >= 3, "both hanging and standing POWs (%d hanging)" % hanging)
	_check(level.get_node(^"HUD").is_banner_showing(), "MISSION 1 START! banner on entry")
	_check(Game.running and Game.score == 0 and Game.mission == 1, "run started: mission 1, score 0")
	_check(level.get_node(^"Camera").level_right >= 9000.0, "long stage (%.0f px)" % level.get_node(^"Camera").level_right)
	level.queue_free()
	await _frames(2)


## Invulnerable bot: runs right, shoots, aims up at turrets, throws bombs at the boss.
## Measures how long a competent run takes and checks the boss kill hands over to MISSION 2.
func _test_bot_run() -> void:
	print("-- bot run (stage length + mission hand-over)")
	Game.character_id = &"cloud"
	var level: Node = _new_level()
	await _frames(3)
	level.advance_time = 0.4
	var p: Player = level.get_node(^"Player")
	p.collision_layer = 0  # nothing can hurt the bot
	_routes.clear()
	var frames := 0
	var fired_ftj := 0
	var hud := level.get_node(^"HUD")
	var was_ftj := false
	Input.action_press(&"move_right")
	while _routes.is_empty() and frames < 60 * 420:
		await get_tree().physics_frame
		frames += 1
		var up_target := false
		for e in get_tree().get_nodes_in_group(&"enemy"):
			var n := e as Node2D
			if n and absf(n.global_position.x - p.global_position.x) < 140.0 and n.global_position.y < p.global_position.y - 40.0:
				up_target = true
		if up_target:
			Input.action_press(&"move_up")
		else:
			Input.action_release(&"move_up")
		if frames % 6 == 0:
			Input.action_press(&"shoot")
		elif frames % 6 == 3:
			Input.action_release(&"shoot")
		if frames % 90 == 0 and (level.get_node(^"BossZone") as CombatZone).state == CombatZone.State.ACTIVE:
			Input.action_press(&"grenade")
		elif frames % 90 == 2:
			Input.action_release(&"grenade")
		# Hop over cover crates / onto platforms when blocked.
		if p.is_on_floor() and p.is_on_wall():
			Input.action_press(&"jump")
		elif not p.is_on_floor() and p.velocity.y > 0.0:
			Input.action_release(&"jump")
		if p.drone.is_ready():
			p.drone.try_overdrive()
		if hud.is_ftj_showing() and not was_ftj:
			fired_ftj += 1
		was_ftj = hud.is_ftj_showing()
	for a in [&"move_right", &"move_up", &"shoot", &"grenade", &"jump"]:
		Input.action_release(a)
	var secs := Game.run_time
	_check(fired_ftj == 6, "FTJ! fires after each of the 6 combat zones (%d)" % fired_ftj)
	_check(_routes == [Game.SCENE_LEVEL] and Game.missions_cleared == 1 and Game.mission == 2, "boss kill -> MISSION 1 COMPLETE -> straight into MISSION 2 (no game over)")
	print("    bot clear time %.1f s, score %d" % [secs, Game.score])
	_check(secs >= 100.0 and secs <= 330.0, "a non-dodging bot clears the stage in %.0f s (a human takes longer: 3-5 min)" % secs)
	_check(Game.mission_bonus_total >= Game.CLEAR_BONUS, "clear / time / life bonuses added (%d)" % Game.mission_bonus_total)
	_check(not Game.carry.is_empty() and Game.carry["health"] == 5, "hero state carried over (%s)" % str(Game.carry))
	level.queue_free()
	await _frames(2)


# --- Result screen ---------------------------------------------------------------

func _test_game_over() -> void:
	print("-- game over: clear + name entry")
	Leaderboard.reset_to_defaults()
	Game.character_id = &"iron"
	Game.last_result = {"cleared": true, "missions": 2, "base_score": 27100, "bonuses": [["MISSION BONUS", 7000]],
		"score": 34100, "time": 84.2, "agent": "iron", "rank": "PLATINUM"}
	var go: Node = load(Game.SCENE_GAME_OVER).instantiate()
	add_child(go)
	await _frames(3)
	_check(_find_text(go, "GAME OVER") and _find_text(go, "2 CLEARED"), "GAME OVER with the missions-cleared row")
	_check(go.get_rank_name() == "PLATINUM", "34100 -> PLATINUM badge")
	_check(_find_text(go, "1:24.20"), "clear time 1:24.20 shown")
	await _press_key(KEY_ENTER)  # skip tally
	_check(go.is_tally_done() and go.state == 1, "tally skippable, then name entry (qualifies)")
	await _frames(25)
	await _type("K")
	await _type("I")
	await _press_key(KEY_UP)  # 'A' -> 'B'
	await _press_key(KEY_ENTER)
	_check(go.state == 2 and go.saved_index == 2, "typed KI + W/arrow-cycled B saved at 3RD place (%d)" % go.saved_index)
	_check(Leaderboard.entries[2]["name"] == "KIB" and Leaderboard.entries[2]["score"] == 34100, "leaderboard has KIB 34100")
	_check(go.get_row_text(2).contains("KIB") and go.get_row_text(2).contains("PLATINUM"), "board row shows name + rank (%s)" % go.get_row_text(2))
	var on_disk := FileAccess.get_file_as_string(TEST_BOARD)
	_check(on_disk.contains("KIB"), "saved to user:// json")
	_routes.clear()
	await _press_key(KEY_SPACE)  # within the guard window: ignored
	await _frames(30)
	await _press_key(KEY_SPACE)
	_check(_routes == [Game.SCENE_LEVEL] and Game.character_id == &"iron", "Space = instant restart with the same agent")
	_routes.clear()
	await _press_key(KEY_ESCAPE)
	_check(_routes == [Game.SCENE_MENU], "Esc = back to title")
	go.queue_free()
	await _frames(2)


func _test_defeat_flow() -> void:
	print("-- game over: defeat")
	Game.character_id = &"cloud"
	var level: Node = _new_level()
	await _frames(3)
	var p: Player = level.get_node(^"Player")
	Game.add_score(450)
	_routes.clear()
	p.last_stand_used = true  # skip the zombie last stand: straight to game over
	p.set("_invuln", 0.0)
	p.take_damage(99)
	for i in 200:
		await get_tree().physics_frame
		if not _routes.is_empty():
			break
	_check(_routes == [Game.SCENE_GAME_OVER] and not Game.last_result["cleared"], "death -> game_over (not cleared)")
	_check(Game.last_result["bonuses"].is_empty() and Game.last_result["score"] == 450, "no bonuses on defeat")
	level.queue_free()
	await _frames(2)
	var go: Node = load(Game.SCENE_GAME_OVER).instantiate()
	add_child(go)
	await _frames(3)
	_check(_find_text(go, "GAME OVER") and go.get_rank_name() == "BRONZE", "GAME OVER title, BRONZE rank")
	for i in 10:
		Leaderboard.add_entry("TOP", 5000 + i, 0.0)
	go.skip_tally()
	_check(go.state == 2, "450 doesn't make the full board -> straight to PLAY AGAIN")
	go.idle_timeout = 0.2
	_routes.clear()
	await _frames(20)
	_check(_routes == [Game.SCENE_MENU], "idle result screen returns to the title (expo attract loop)")
	go.queue_free()
	await _frames(2)


# --- Helpers -------------------------------------------------------------------

func _press_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _type(ch: String) -> void:
	var ev := InputEventKey.new()
	var code := OS.find_keycode_from_string(ch)
	ev.physical_keycode = code
	ev.keycode = code
	ev.unicode = ch.unicode_at(0)
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _wait_route(max_frames: int) -> void:
	for i in max_frames:
		if not _routes.is_empty():
			return
		await get_tree().physics_frame


func _find_text(root: Node, text: String) -> bool:
	for n in root.find_children("*", "Control", true, false):
		if n is PixelLabel and (n as PixelLabel).text.contains(text):
			return true
	return false


func _find_type(root: Node, cls: String) -> bool:
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.get_global_name() == cls:
			return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
