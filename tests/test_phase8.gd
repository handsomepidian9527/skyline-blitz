extends Node
## Headless test for the v5 Stage A upgrade:
##  1 CRT scanline overlay (F2, off by default, survives scene changes)
##  2 re-baked art keeps its cell sizes  3 intro parachute drop (only via Game.intro_drop)
##  4 destructible server watchtowers (sparks -> cracked + smoke -> collapse, loot, grunts)
##  5 HIT COMBO chain + kill-score multiplier  6 UI polish (TOP 3 box, ARMS "INF")
##  7 M mute, BGM / SFX volume bars in the pause menu
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase8.tscn

const LEVEL_SCRIPT := preload("res://scenes/levels/game_level.gd")
const RESULT_SCRIPT := preload("res://scenes/ui/game_over.gd")
const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const TEST_BOARD := "user://test_leaderboard8.json"

var _failures := 0
var _routes: Array[String] = []
var level: Node
var player: Player
var cam: ScrollCamera
var hud: Node
var proj: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.route_hook = func(p: String) -> void: _routes.append(p)
	AudioManager.audio_unlocked = true
	Leaderboard.use_path(TEST_BOARD)
	await _test_crt()
	_test_art()
	await _test_intro_drop()
	await _test_no_drop()
	await _test_tower()
	await _test_combo()
	await _test_ui()
	await _test_volume()
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)
	Game.route_hook = Callable()
	Game.reset()
	Leaderboard.use_path(Leaderboard.DEFAULT_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_BOARD))
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


## Fresh copy of the real stage. `drop` = come in through the agent-select flow (parachute);
## `strip` removes loot / POWs / scouts so tests are isolated.
func _fresh_level(drop := false, strip := false) -> void:
	if is_instance_valid(level):
		get_tree().paused = false
		level.queue_free()
		await _frames(2)
	Game.reset()
	Game.intro_drop = drop
	level = (load(Game.SCENE_LEVEL) as PackedScene).instantiate()
	add_child(level)
	if strip:
		for n in ["Supplies", "Pows", "Scouts"]:
			level.get_node(NodePath(n)).queue_free()
	await _frames(1 if drop else 3)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	if not drop:
		player.set_invulnerable(9999.0)
		player.collision_layer = 0
		player.last_stand_used = true
	_routes.clear()


# --- 1. CRT filter ------------------------------------------------------------------------

func _test_crt() -> void:
	print("-- CRT scanline filter")
	var screen_fx := get_node_or_null(^"/root/ScreenFx")
	_check(screen_fx != null, "ScreenFx autoload is available")
	if screen_fx == null:
		return
	var overlay := screen_fx.get_node_or_null(^"CRTOverlay") as ColorRect
	_check(overlay != null and not overlay.visible and not screen_fx.crt_enabled, "CRT overlay starts disabled")
	_check(screen_fx.process_mode == Node.PROCESS_MODE_ALWAYS and screen_fx.layer > 50, "overlay sits above every screen and works while paused")
	var enabled: bool = screen_fx.toggle_crt()
	_check(enabled and overlay.visible, "toggle_crt() enables the scanline overlay")
	var disabled: bool = screen_fx.toggle_crt()
	_check(not disabled and not overlay.visible, "toggle_crt() disables it again")
	_check(InputMap.has_action(&"crt_filter") and _action_has_key(&"crt_filter", KEY_F2), "crt_filter action is bound to F2")
	await _press_key(KEY_F2)
	_check(screen_fx.crt_enabled and overlay.visible, "pressing F2 turns the filter on")
	var menu: Node = (load(Game.SCENE_MENU) as PackedScene).instantiate()
	add_child(menu)
	await _frames(3)
	_check(screen_fx.crt_enabled and overlay.visible, "filter state survives a scene change")
	get_tree().paused = true
	await _press_key(KEY_F2)
	get_tree().paused = false
	_check(not screen_fx.crt_enabled and not overlay.visible, "F2 also works while the game is paused")
	menu.queue_free()
	await _frames(2)
	var mat := overlay.material as ShaderMaterial
	var code := mat.shader.code if mat and mat.shader else ""
	_check(code != "" and not code.contains("SCREEN_TEXTURE") and not code.contains("hint_screen_texture"), "pure overlay shader (no screen read: cheap on Web)")


# --- 2. Art -----------------------------------------------------------------------------------

func _test_art() -> void:
	print("-- re-baked art")
	_check(WorldArt.ground_top().get_size() == Vector2i(32, 16), "ground deck tile remains 32x16")
	_check(WorldArt.girder().get_size() == Vector2i(32, 12), "platform tile remains 32x12")
	var explosions := FxArt.explosion()
	var same_size := explosions.size() == 9
	for frame: Image in explosions:
		same_size = same_size and frame.get_size() == FxArt.EXPLOSION_SIZE
	_check(same_size, "explosion keeps nine 112x112 frames")
	var hero_frames := load("res://assets/sprites/player/hero_pistol_frames.tres") as SpriteFrames
	var hero_cell := hero_frames.get_frame_texture(&"idle", 0).get_size() if hero_frames else Vector2.ZERO
	_check(hero_cell == Vector2(108, 120), "existing hero atlas cell remains 108x120")
	_check(ResourceLoader.exists("res://assets/sprites/fx/glow_orange.png"), "glow_orange.png baked")
	_check((load("res://assets/sprites/units/para_canopy.png") as Texture2D).get_size() == Vector2(V4Art.CANOPY_SIZE), "Parachute Bug canopy keeps its 80x56 size")
	_check((load("res://assets/sprites/player/hero_canopy.png") as Texture2D).get_size() == Vector2(V4Art.HERO_CANOPY_SIZE), "hero canopy baked (%dx%d)" % [V4Art.HERO_CANOPY_SIZE.x, V4Art.HERO_CANOPY_SIZE.y])
	var tower := load("res://assets/sprites/world/tower_frames.tres") as SpriteFrames
	var ok := tower != null
	for a: StringName in [&"intact", &"cracked", &"wreck"]:
		ok = ok and tower.has_animation(a) and tower.get_frame_texture(a, 0).get_size() == Vector2(V4Art.TOWER_SIZE)
	_check(ok, "tower sheet has intact / cracked / wreck frames (64x112)")


# --- 3. Intro parachute drop ----------------------------------------------------------------

func _test_intro_drop() -> void:
	print("-- intro parachute drop")
	# The agent select screen is the only thing that asks for the drop.
	Game.reset()
	var cs: Node = (load(Game.SCENE_CHAR_SELECT) as PackedScene).instantiate()
	add_child(cs)
	await _frames(3)
	_routes.clear()
	cs.confirm()
	for i in 90:
		await get_tree().physics_frame
		if not _routes.is_empty():
			break
	_check(_routes == [Game.SCENE_LEVEL] and Game.intro_drop, "agent select -> level with Game.intro_drop set")
	cs.queue_free()
	await _frames(2)

	await _fresh_level(true)
	var max_hp := player.health
	_check(not Game.intro_drop, "the level consumes the flag")
	_check(level.is_intro_active() and player.global_position.y < 0.0, "hero starts above the screen (y %.0f)" % player.global_position.y)
	_check(not player.controls_enabled, "controls are locked during the drop")
	_check(player.get_node_or_null(^"IntroCanopy") != null, "parachute canopy is attached")
	_check(hud.is_banner_showing() and hud._banner_label.text == "MISSION 1 START!", "MISSION 1 START! banner (%s)" % hud._banner_label.text)
	_check(not hud.is_act_banner_showing(), "ACT 1 banner waits for the landing")
	var y0 := player.global_position.y
	Input.action_press(&"move_right")
	Input.action_press(&"shoot")
	await _frames(60)
	Input.action_release(&"move_right")
	Input.action_release(&"shoot")
	var fell := player.global_position.y - y0
	_check(fell > 90.0 and fell < 125.0, "floats down slowly (%.0f px in 1 s)" % fell)
	_check(absf(player.global_position.x - 90.0) < 1.0 and proj.get_child_count() == 0, "input is ignored (x %.0f, no shots)" % player.global_position.x)
	_check(not player.take_damage(1, player.global_position + Vector2(40, 0)) and player.health == max_hp, "no damage while dropping")
	_check(player.sprite.modulate.a == 1.0, "...and no i-frame flicker")
	# Pause / resume in mid-air.
	get_tree().paused = true
	var y_pause := player.global_position.y
	await _frames(20)
	_check(is_equal_approx(player.global_position.y, y_pause) and level.is_intro_active(), "pausing freezes the drop")
	get_tree().paused = false
	var posed := false
	for i in 60 * 6:
		await get_tree().physics_frame
		if level.intro == LEVEL_SCRIPT.Intro.POSE:
			posed = true
			break
	_check(posed and player.is_on_floor() and absf(player.global_position.y - 310.0) < 1.0, "lands on the ground (y %.0f)" % player.global_position.y)
	await _frames(3)
	_check(player.sprite.animation == &"aim_up" and not player.controls_enabled, "landing pose plays, still locked (%s)" % player.sprite.animation)
	_check(player.max_fall_speed > 500.0, "normal fall speed restored")
	for i in 120:
		await get_tree().physics_frame
		if not level.is_intro_active():
			break
	await _frames(2)
	_check(not level.is_intro_active() and player.controls_enabled and not player.damage_immune, "after the pose the hero is playable")
	_check(player.get_node_or_null(^"IntroCanopy") == null, "canopy is folded away")
	_check(hud.is_act_banner_showing() and hud.get_act_text() == "ACT 1 // SUNSET STREET", "then the ACT 1 banner slides in (%s)" % hud.get_act_text())
	var x0 := player.global_position.x
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	_check(player.global_position.x > x0 + 20.0, "moves again (%.0f -> %.0f)" % [x0, player.global_position.x])
	_check(player.take_damage(1) and player.health == max_hp - 1, "takes damage again")


func _test_no_drop() -> void:
	print("-- direct level load (no drop)")
	await _fresh_level()
	_check(not level.is_intro_active() and player.global_position.distance_to(Vector2(90, 310)) < 1.0, "hero stands at (90, 310) right away")
	_check(player.controls_enabled and not player.damage_immune and player.get_node_or_null(^"IntroCanopy") == null, "no parachute, controls on")
	_check(hud.is_banner_showing() and hud.is_act_banner_showing(), "MISSION START + ACT 1 banners show immediately")


# --- 4. Server watchtowers ------------------------------------------------------------------

func _test_tower() -> void:
	print("-- destructible server towers")
	await _fresh_level(false, true)
	var towers := get_tree().get_nodes_in_group(&"server_tower")
	var per_act := [0, 0, 0]
	var loose := true
	var clear_of_zones := true
	for n in towers:
		var tw := n as ServerTower
		per_act[ActDirector.act_for_x(tw.global_position.x)] += 1
		loose = loose and not tw.is_in_group(&"enemy") and tw.collision_layer == Layers.ENEMY and absf(tw.global_position.y - 310.0) < 0.5
		for z in get_tree().get_nodes_in_group(&"combat_zone"):
			var cz := z as CombatZone
			if absf(tw.global_position.x - cz.lock_center_x) < 320.0 + 32.0:
				clear_of_zones = false
			if cz.get_enemies().has(tw):
				loose = false
	_check(towers.size() == 4 and per_act == [2, 1, 1], "4 towers: ACT 1 x2, ACT 2 x1, ACT 3 x1 (%s)" % [per_act])
	_check(loose, "towers are shootable but not enemies (no zone / auto-aim impact)")
	_check(clear_of_zones, "no tower stands inside a camera-locked zone view")
	_check(player.collision_mask & Layers.ENEMY == 0, "the hero does not collide with towers")

	var t: ServerTower = level.get_node(^"World/Tower1")
	var tx := t.global_position.x
	_teleport(Vector2(200, 310))
	await _frames(2)
	_check(not t.can_be_hit() and not t.take_damage(5) and t.hp == t.max_hp, "off screen: can't be damaged")
	_teleport(Vector2(tx - 160.0, 310))
	player.facing = 1
	await _frames(3)
	_check(t.max_hp == 24 and t.can_be_hit() and t.get_stage() == &"intact", "on screen: intact, 24 HP")
	var sparks0 := _count_fx(OneShotFx.HIT_SPARK)
	_check(t.take_damage(1) and t.hp == 23 and _count_fx(OneShotFx.HIT_SPARK) >= sparks0 + 2, "a hit costs HP and throws sparks")
	await _tap(&"shoot")
	await _frames(30)
	_check(t.hp == 22, "pistol bullets hit it (hp %d)" % t.hp)
	_teleport(Vector2(tx - 60.0, 310))
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	_check(player.global_position.x > tx + ServerTower.HITBOX.x * 0.5, "the hero walks straight through (x %.0f, tower %.0f)" % [player.global_position.x, tx])
	_teleport(Vector2(tx - 160.0, 310))
	await _frames(2)
	t.take_damage(9)
	_check(t.hp == 13 and not t.is_cracked(), "above half HP it still looks intact")
	t.take_damage(1)
	_check(t.hp == 12 and t.is_cracked() and t.get_stage() == &"cracked", "at half HP the tin cracks (frame %s)" % t.get_stage())
	await _frames(150)
	_check(_count_fx(OneShotFx.SMOKE) >= 2, "...and it keeps pouring smoke (%d puffs)" % _count_fx(OneShotFx.SMOKE))
	_check(is_instance_valid(t) and not t.collapsing, "still standing")

	var fired := [0]
	t.destroyed.connect(func() -> void: fired[0] += 1)
	var score0 := Game.score
	_check(t.take_damage(99) and t.hp == 0 and t.collapsing and fired[0] == 1, "0 HP: collapse starts, `destroyed` fires once")
	_check(not t.can_be_hit() and not t.take_damage(1), "no more hits while collapsing")
	_check(Game.score == score0 + 500, "+500 for the tower")
	await _frames(3)
	var loot: Array[Pickup] = []
	for n in get_tree().get_nodes_in_group(&"pickup"):
		var pk := n as Pickup
		if pk.kind == Pickup.Kind.SCORE and ServerTower.LOOT_IDS.has(pk.powerup_id):
			loot.append(pk)
	_check(loot.size() >= 5 and loot.size() <= 6, "sprays 5-6 score items (%d)" % loot.size())
	var grunts := get_tree().get_nodes_in_group(&"fleeing_grunt")
	var show_only := true
	for g in grunts:
		show_only = show_only and not g.is_in_group(&"enemy") and not (g is CollisionObject2D)
	_check(grunts.size() >= 2 and grunts.size() <= 3 and show_only, "2-3 panicked troopers jump out (%d), pure show" % grunts.size())
	await _frames(50)
	var spread := 0.0
	for pk in loot:
		if is_instance_valid(pk):
			spread = maxf(spread, absf(pk.global_position.x - tx))
	_check(spread > 40.0, "loot flies out sideways (up to %.0f px)" % spread)
	_check(not is_instance_valid(t) or t.is_queued_for_deletion(), "the tower node is freed after the chain explosion")
	_check(get_tree().get_nodes_in_group(&"tower_wreck").size() == 1 and get_tree().get_nodes_in_group(&"server_tower").size() == 3, "a wreck sprite is left behind")
	var fleeing := true
	for g in get_tree().get_nodes_in_group(&"fleeing_grunt"):
		var fg := g as FleeingGrunt
		fleeing = fleeing and fg.direction == 1 and fg.global_position.x > tx
	_check(fleeing, "grunts run away from the hero")
	var gone := false
	for i in 60 * 8:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(&"fleeing_grunt").is_empty():
			gone = true
			break
	_check(gone, "grunts free themselves once off screen")
	var grounded: Pickup = null
	for pk in loot:
		if is_instance_valid(pk) and absf(pk.global_position.y - 310.0) < 2.0:
			grounded = pk
	var score1 := Game.score
	_check(grounded != null and player.collect(grounded) and Game.score >= score1 + 500, "loot lands on the ground and scores when collected")


# --- 5. HIT COMBO ---------------------------------------------------------------------------

func _test_combo() -> void:
	print("-- HIT COMBO")
	await _fresh_level(false, true)
	var events: Array = []
	var on_combo := func(c: int, m: float) -> void: events.append([c, m])
	Game.combo_changed.connect(on_combo)
	_check(Game.combo == 0 and not hud.is_combo_showing() and hud.get_combo_text() == "", "no combo at the start")
	_check(is_equal_approx(Game.COMBO_WINDOW, 3.5), "combo window is 3.5 s")
	_check(Game.register_kill() == 1 and is_equal_approx(Game.combo_multiplier(), 1.0), "first kill: chain of 1, x1.0")
	await _frames(2)
	_check(not hud.is_combo_showing(), "a single kill shows nothing")
	Game.register_kill()
	Game.register_kill()
	_check(Game.combo == 3 and is_equal_approx(Game.combo_multiplier(), 1.2), "3 kills in a row: combo 3, x1.2")
	_check(events.size() == 3 and events[2] == [3, 1.2], "combo_changed(count, multiplier) fires per kill (%s)" % [events])
	await _frames(2)
	var lbl: PixelLabel = hud._combo_label
	_check(hud.is_combo_showing() and lbl.visible and hud.get_combo_text() == "3 HIT COMBO!", "HUD shows \"%s\"" % hud.get_combo_text())
	_check(hud.get_combo_multiplier_text() == "KILL SCORE X1.2", "...with the multiplier (%s)" % hud.get_combo_multiplier_text())
	_check(lbl.position.x > 320.0 and lbl.position.x + lbl.custom_minimum_size.x <= 640.0 and lbl.position.y < 120.0, "in the top right corner (%.0f, %.0f)" % [lbl.position.x, lbl.position.y])
	var pop: float = hud.get_combo_scale()
	await _frames(30)
	_check(pop > 1.25 and is_equal_approx(hud.get_combo_scale(), 1.0), "text pops bigger on a kill, then settles (%.2f -> %.2f)" % [pop, hud.get_combo_scale()])
	# Multiplier tiers.
	var tiers_ok := true
	for e: Array in [[1, 1.0], [2, 1.2], [4, 1.2], [5, 1.5], [9, 1.5], [10, 2.0], [19, 2.0], [20, 3.0], [57, 3.0]]:
		Game.combo = e[0]
		tiers_ok = tiers_ok and is_equal_approx(Game.combo_multiplier(), e[1])
	_check(tiers_ok, "tiers: 2-4 x1.2, 5-9 x1.5, 10-19 x2.0, 20+ x3.0")
	# Kill score.
	Game.break_combo()
	for i in 4:
		Game.register_kill()
	var s0 := Game.score
	var got := Game.add_kill_score(100)
	_check(Game.combo == 5 and got == 150 and Game.score == s0 + 150, "5th kill in a row: 100 points pay 150")
	_check(ScreenFx._combo_flash_left > 0.0, "5-hit milestone flashes the screen edges")
	for milestone in [10, 15]:
		Game.combo = milestone - 1
		ScreenFx._combo_flash_left = 0.0
		Game.register_kill()
		_check(ScreenFx._combo_flash_left > 0.0, "%d-hit milestone flashes the screen edges" % milestone)
	Game.combo = 5
	_check(Game.add_score(100) == 100 and Game.combo == 5, "non-kill score is not multiplied and does not extend the chain")
	Game.score_multiplier = 2
	_check(Game.add_kill_score(100) == 300, "stacks with Kotlin x2 (100 x1.5 x2 = 300)")
	Game.score_multiplier = 1
	# The window: stands still while paused, refreshed by a kill, breaks the chain when it runs out.
	var r0 := Game.combo_time_ratio()
	get_tree().paused = true
	await _frames(60 * 4)
	_check(Game.combo == 6 and is_equal_approx(Game.combo_time_ratio(), r0), "the combo clock stands still while paused (4 s)")
	get_tree().paused = false
	await _frames(120)
	var r1 := Game.combo_time_ratio()
	_check(Game.combo == 6 and r1 < r0 - 0.4 and r1 > 0.0, "the window runs down (%.2f -> %.2f)" % [r0, r1])
	Game.register_kill()
	_check(Game.combo_time_ratio() > 0.99, "a new kill restarts the window")
	await _frames(180)
	_check(Game.combo == 7 and hud.is_combo_showing(), "still alive after 3.0 s")
	await _frames(40)
	_check(Game.combo == 0 and is_equal_approx(Game.combo_multiplier(), 1.0), "3.5 s without a kill: chain broken")
	_check(events.back() == [0, 1.0], "combo_changed(0, 1.0) on the break")
	await _frames(2)
	_check(not hud.is_combo_showing() and not lbl.visible, "HUD counter disappears")
	# Real kills go through the chain.
	_teleport(Vector2(200, 310))
	await _frames(2)
	var bugs: Array[EnemyBug] = []
	for x: float in [400.0, 460.0]:
		var bug: EnemyBug = BUG.instantiate()
		bug.alert_time = 0.0
		proj.add_child(bug)
		bug.global_position = Vector2(x, 310)
		bug.set_physics_process(false)
		bugs.append(bug)
	await _frames(2)
	var pts := bugs[0].points
	s0 = Game.score
	bugs[0].take_damage(99)
	var first := Game.score - s0
	bugs[1].take_damage(99)
	var second := Game.score - s0 - first
	_check(first == pts and second == roundi(pts * 1.2) and Game.combo == 2, "enemy kills: %d, then %d on the 2nd of the chain" % [first, second])
	await _frames(4)
	_check(hud.get_combo_text() == "2 HIT COMBO!" and _has_float("+%d" % second), "2 HIT COMBO! + floating +%d" % second)
	Game.combo_changed.disconnect(on_combo)
	Game.reset()
	_check(Game.combo == 0, "Game.reset() clears the chain")


# --- 6. UI polish -----------------------------------------------------------------------------

func _test_ui() -> void:
	print("-- UI polish")
	var menu: Node = (load(Game.SCENE_MENU) as PackedScene).instantiate()
	add_child(menu)
	await _frames(3)
	var box: Rect2 = menu.TOP3_BOX
	_check(is_equal_approx(box.size.y, 58.0 + 14.0), "TODAY'S TOP 3 box is 14 px taller (%.0f)" % box.size.y)
	var third: PixelLabel = menu._top_rows[2]
	_check(third.position.y + PixelFont.LINE_H <= box.end.y - 4.0 and third.position.x >= box.position.x, "3RD row sits clear of the bottom border (row ends %.0f, box %.0f)" % [third.position.y + PixelFont.LINE_H, box.end.y])
	menu.queue_free()
	await _frames(2)
	await _fresh_level(false, true)
	var arms := hud.get_node(^"Root/ArmsValue") as PixelLabel
	_check(player.weapons.current.id == &"pistol" and arms.text == "INF", "ARMS shows INF for the pistol (%s)" % arms.text)
	_check(PixelFont.GLYPHS.has("I") and PixelFont.GLYPHS.has("N") and PixelFont.GLYPHS.has("F"), "I / N / F glyphs exist (crisp bitmap letters)")
	_check(arms.position.x + arms.custom_minimum_size.x < hud.ARMS_BOX.position.x + 74.0, "INF fits left of the BOMB divider")
	player.weapons.equip(load("res://resources/weapons/for.tres"))
	await _frames(2)
	_check(arms.text == "150", "limited weapons still show their ammo (%s)" % arms.text)
	player.weapons.equip(load("res://resources/weapons/pistol.tres"))
	await _frames(2)
	_check(arms.text == "INF", "back to INF with the pistol")


# --- 7. Mute + volume ---------------------------------------------------------------------------

func _test_volume() -> void:
	print("-- mute + volume")
	var music := AudioServer.get_bus_index(AudioManager.MUSIC_BUS)
	var sfx := AudioServer.get_bus_index(AudioManager.SFX_BUS)
	_check(music > 0 and sfx > 0 and music != sfx, "separate Music / SFX buses")
	_check(AudioManager._music_a.bus == AudioManager.MUSIC_BUS and AudioManager._voices[0].bus == AudioManager.SFX_BUS
		and AudioManager._announcer.bus == AudioManager.SFX_BUS, "BGM plays on Music, SFX + announcer on SFX")
	_check(not AudioManager.is_muted() and is_equal_approx(AudioManager.get_bgm_volume(), 1.0) and is_equal_approx(AudioManager.get_sfx_volume(), 1.0), "defaults: full volume, not muted")
	_check(AudioManager.toggle_mute() and AudioServer.is_bus_mute(0), "toggle_mute() mutes the master bus")
	_check(not AudioManager.toggle_mute() and not AudioServer.is_bus_mute(0), "...and unmutes it again")
	AudioManager.set_bgm_volume(0.5)
	_check(absf(_bus_linear(music) - 0.5) < 0.01 and absf(_bus_linear(sfx) - 1.0) < 0.01, "set_bgm_volume(0.5) only changes the Music bus (%.2f)" % _bus_linear(music))
	AudioManager.set_sfx_volume(0.2)
	_check(absf(_bus_linear(sfx) - 0.2) < 0.01 and absf(_bus_linear(music) - 0.5) < 0.01, "set_sfx_volume(0.2) only changes the SFX bus (%.2f)" % _bus_linear(sfx))
	AudioManager.set_sfx_volume(0.0)
	_check(AudioServer.is_bus_mute(sfx) and not AudioServer.is_bus_mute(music), "volume 0 silences that bus")
	AudioManager.set_bgm_volume(1.0)
	AudioManager.set_sfx_volume(1.0)
	_check(not AudioServer.is_bus_mute(sfx) and absf(_bus_linear(sfx) - 1.0) < 0.01, "...and comes back")
	# M hotkey, also while paused.
	await _fresh_level(false, true)
	_check(_action_has_key(&"mute", KEY_M), "mute action is bound to M")
	await _press_key(KEY_M)
	_check(AudioManager.is_muted() and ScreenFx.get_toast_text() == "SOUND OFF", "M mutes (toast: %s)" % ScreenFx.get_toast_text())
	var pause: PauseMenu = level.pause_menu
	await _press_key(KEY_K)
	_check(pause.is_open and get_tree().paused, "K opens the pause menu")
	await _press_key(KEY_M)
	_check(not AudioManager.is_muted(), "M also works while paused")
	# Volume rows.
	var texts := pause.get_texts()
	_check(texts.has("BGM") and texts.has("SFX") and texts.has("[K] RESUME") and texts.has("[R] RESTART") and texts.has("[ESC] MAIN MENU"), "pause box has BGM / SFX rows + the old entries")
	_check(pause.selected_row == PauseMenu.Row.BGM and pause.get_volume_step(PauseMenu.Row.BGM) == 10 and pause.get_volume_step(PauseMenu.Row.SFX) == 10, "both bars start at 10 / 10, BGM selected")
	await _press_key(KEY_A)
	_check(pause.get_volume_step(PauseMenu.Row.BGM) == 9 and is_equal_approx(AudioManager.get_bgm_volume(), 0.9), "A lowers BGM one step (9)")
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	_check(pause.get_volume_step(PauseMenu.Row.BGM) == 10, "D raises it, capped at 10")
	await _press_key(KEY_S)
	_check(pause.selected_row == PauseMenu.Row.SFX, "S selects the SFX row")
	for i in 3:
		await _press_key(KEY_A)
	_check(pause.get_volume_step(PauseMenu.Row.SFX) == 7 and pause.get_volume_step(PauseMenu.Row.BGM) == 10 and absf(_bus_linear(sfx) - 0.7) < 0.01, "A x3 on SFX: 7 / 10, BGM untouched")
	for i in 12:
		pause.adjust(-1)
	_check(pause.get_volume_step(PauseMenu.Row.SFX) == 0 and AudioServer.is_bus_mute(sfx), "the bar stops at 0 (SFX off)")
	pause.set_volume_step(PauseMenu.Row.SFX, 7)
	await _press_key(KEY_W)
	_check(pause.selected_row == PauseMenu.Row.BGM and pause.is_open, "W moves back up to BGM, menu stays open")
	await _press_key(KEY_K)
	_check(not pause.is_open and not get_tree().paused, "K resumes")
	await _fresh_level(false, true)
	_check(level.pause_menu.get_volume_step(PauseMenu.Row.SFX) == 7, "volume survives a level reload")
	AudioManager.set_sfx_volume(1.0)
	# Name entry: M is a letter there, not the hotkey.
	level.queue_free()
	await _frames(2)
	Game.last_result = {"cleared": false, "missions": 1, "base_score": 99000, "bonuses": [], "score": 99000, "time": 60.0, "agent": "cloud", "rank": "BRONZE"}
	var go: Node = (load(Game.SCENE_GAME_OVER) as PackedScene).instantiate()
	add_child(go)
	await _frames(3)
	go.skip_tally()
	await _frames(3)
	_check(go.state == RESULT_SCRIPT.State.ENTRY and not AudioManager.mute_hotkey_enabled, "name entry switches the M hotkey off")
	await _press_key(KEY_M, 77)
	_check(not AudioManager.is_muted() and go.entry_name().begins_with("M"), "typing M enters the letter and does not mute (%s)" % go.entry_name())
	go.queue_free()
	await _frames(2)
	_check(AudioManager.mute_hotkey_enabled, "hotkey is back after leaving the result screen")
	AudioManager.set_muted(false)


# --- Helpers -------------------------------------------------------------------------

func _bus_linear(idx: int) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


func _has_float(text: String) -> bool:
	for c in get_tree().get_nodes_in_group(&"floating_text"):
		if (c as FloatingText).text == text and not c.is_queued_for_deletion():
			return true
	return false


func _count_fx(frames: SpriteFrames) -> int:
	var c := 0
	for n in proj.get_children():
		if n is OneShotFx and (n as OneShotFx).sprite_frames == frames and not n.is_queued_for_deletion():
			c += 1
	return c


func _action_has_key(action: StringName, code: Key) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == code:
			return true
	return false


func _press_key(code: Key, unicode := 0) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.unicode = unicode
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	cam.snap_to_target()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
