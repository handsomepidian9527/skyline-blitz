class_name ArcadeDemo
extends Node2D
## 90-second ARCADE DEMO: shared timeline for both playable ARCADE DEMO (from Main Menu)
## and idle Attract Auto-Demo (after 25 s on Main Menu).
##
## Timeline (real gameplay seconds; pauses when get_tree().paused):
##   0..15  Drop-in, shooting, short controls hint
##   15..30 Weapons showcase: FOR -> NEST -> C++ Rail Cannon pierce
##   30..45 Py-Slug tank driving, machine gun, main cannon
##   45..60 Java loading, SYSTEM.GC() bullet clear, Burnout Zombie coffee beam
##   60..75 Human form, VIBE CODING!, dense enemy wave & HIT COMBO
##   75..90 Legacy Mainframe Mech Overheat Phase 2, laser dodge, clean return to menu
##
## Demo state is strictly isolated from official leaderboard & runs (see Game.demo_mode).

const LEVEL_SCENE := preload("res://scenes/levels/game_level.tscn")
const BUG_SCENE := preload("res://scenes/enemies/enemy_bug.tscn")
const WEAPON_FOR := preload("res://resources/weapons/for.tres")
const WEAPON_NEST := preload("res://resources/weapons/nest.tres")
const WEAPON_CPP := preload("res://resources/weapons/cpp.tres")
const TOTAL_DURATION := 90.0

const SEGMENTS := [
	{"start": 0.0,  "title": "1/6 DROP IN & BASICS",       "hint": "WASD MOVE   SPACE JUMP   J SHOOT   Q BOMB"},
	{"start": 15.0, "title": "2/6 WEAPONS: FOR / NEST / C++", "hint": "HOLD J FOR RAPID FIRE & RAIL PIERCE"},
	{"start": 30.0, "title": "3/6 PY-SLUG TANK",           "hint": "J MACHINE GUN   Q MAIN CANNON"},
	{"start": 45.0, "title": "4/6 JAVA GC & BURNOUT ZOMBIE", "hint": "SYSTEM.GC() CLEARS BULLETS   Q COFFEE BEAM"},
	{"start": 60.0, "title": "5/6 VIBE CODING & COMBO",    "hint": "E AI DRONE OVERDRIVE   CHAIN KILLS!"},
	{"start": 75.0, "title": "6/6 MAINFRAME MECH OVERHEAT", "hint": "DUCK HIGH LASER   JUMP LOW LASER"},
]

var attract := false
var demo_time := 0.0
var segment := -1
var finished := false
var level: Node2D
var player: Player
var camera: ScrollCamera
var hud: CanvasLayer
var _substep := 0
var _ai_t := 0.0
var _overlay: CanvasLayer
var _panel: Control
var _exit_guard := 0.25


func is_demo_mode() -> bool:
	return true


func is_intro_active() -> bool:
	return level != null and level.has_method("is_intro_active") and bool(level.call("is_intro_active"))


func _ready() -> void:
	Game.demo_mode = true
	attract = Game.demo_attract
	Game.intro_drop = true
	level = LEVEL_SCENE.instantiate()
	add_child(level)
	player = level.get_node(^"Player") as Player
	camera = level.get_node(^"Camera") as ScrollCamera
	hud = level.get_node(^"HUD") as CanvasLayer
	_build_overlay()
	_enter_segment(0)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 25
	add_child(_overlay)
	_panel = Control.new()
	_panel.size = UiKit.SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_overlay)
	_overlay.add_child(_panel)


func _input(event: InputEvent) -> void:
	if finished or _exit_guard > 0.0:
		return
	if attract:
		var any_input: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventScreenTouch and event.pressed)
		if any_input:
			get_viewport().set_input_as_handled()
			_finish_demo()
		return
	if event.is_action_pressed(&"back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_finish_demo()


func _physics_process(delta: float) -> void:
	if finished:
		return
	_exit_guard = maxf(_exit_guard - delta, 0.0)
	if get_tree().paused:
		return
	# Advance on real game time (unpaused only).
	demo_time += delta
	_ensure_player_alive()

	var target_seg := segment_for_time(demo_time)
	if target_seg != segment:
		_enter_segment(target_seg)
	_tick_segment(delta)
	if attract:
		_tick_attract_ai(delta)
	if demo_time >= TOTAL_DURATION:
		_finish_demo()
		return
	if _panel:
		_panel.queue_redraw()


static func segment_for_time(t: float) -> int:
	var idx := 0
	for i in SEGMENTS.size():
		if t >= float(SEGMENTS[i]["start"]):
			idx = i
	return idx


## Allows tests to jump directly to any timestamp along the 90 s schedule.
func seek_time(t: float) -> void:
	demo_time = clampf(t, 0.0, TOTAL_DURATION)
	var target_seg := segment_for_time(demo_time)
	if target_seg != segment:
		_enter_segment(target_seg)
	_tick_segment(0.0)
	if demo_time >= TOTAL_DURATION and not finished:
		_finish_demo()


func _ensure_player_alive() -> void:
	if player == null:
		return
	if player.is_dead:
		player.is_dead = false
		player.downed = false
		player.health = player.max_health
		player.controls_enabled = true
		player.set_invulnerable(1.5)
		player.sprite.play(&"idle")
		player.health_changed.emit(player.health, player.max_health)
	elif player.health <= 1 and not player.is_zombie:
		player.health = player.max_health
		player.health_changed.emit(player.health, player.max_health)


func _enter_segment(idx: int) -> void:
	segment = idx
	_substep = 0
	var info: Dictionary = SEGMENTS[idx]
	if hud and hud.has_method("show_banner"):
		hud.show_banner(info["title"], 1.5, PixelFont.Style.CYAN)
	match idx:
		0:
			_spawn_wave(player.global_position.x + 220.0, 4, 2)
		1:
			_force_human()
			player.weapons.equip(WEAPON_FOR)
			_spawn_wave(player.global_position.x + 200.0, 4, 2)
		2:
			_force_human()
			player.grenades = maxi(player.grenades, 10)
			player.board_tank()
			_spawn_wave(player.global_position.x + 240.0, 5, 3)
		3:
			if player.in_tank:
				player._eject()
			player.buffs.apply(&"java")
			_spawn_demo_enemy_bullets()
		4:
			_force_human()
			player.weapons.equip(WEAPON_FOR)
			if player.drone:
				player.drone.energy = AIDrone.MAX_ENERGY
				player.drone.try_overdrive()
			_spawn_wave(player.global_position.x + 170.0, 12, 1)
		5:
			_force_human()
			player.weapons.equip(WEAPON_CPP)
			_setup_mech_overheat()


func _tick_segment(_delta: float) -> void:
	match segment:
		1:
			if demo_time >= 20.0 and _substep == 0:
				_substep = 1
				player.weapons.equip(WEAPON_NEST)
				_spawn_wave(player.global_position.x + 190.0, 4, 2)
			elif demo_time >= 25.0 and _substep == 1:
				_substep = 2
				player.weapons.equip(WEAPON_CPP)
				_spawn_wave(player.global_position.x + 180.0, 5, 2)
		3:
			if demo_time >= 52.0 and _substep == 0:
				_substep = 1
				player.buffs.end_all()
				player.grenades = maxi(player.grenades, 6)
				player.become_zombie("BURNOUT DEMO!")
				_spawn_wave(player.global_position.x + 160.0, 5, 2)
				if attract:
					player._zombie_vomit()
		5:
			if demo_time >= 80.0 and _substep == 0:
				_substep = 1
				var boss := level.get_node_or_null(^"BossZone/Boss") as BossMech
				if boss and boss.is_alive() and boss.state == BossMech.State.IDLE:
					boss.start_laser_round()


func _force_human() -> void:
	if player == null:
		return
	if player.in_tank:
		player._eject()
	if player.is_zombie:
		player.cure_zombie()
	player.buffs.end_all()
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)


func _spawn_wave(start_x: float, count: int, bug_hp: int) -> void:
	var container := get_tree().get_first_node_in_group(&"projectile_container")
	if container == null:
		container = level
	for i in count:
		var bug := BUG_SCENE.instantiate() as EnemyBug
		bug.start_active = true
		bug.alert_time = 0.0
		bug.max_hp = bug_hp
		bug.hp = bug_hp
		bug.position = Vector2(clampf(start_x + i * 38.0, 120.0, 8800.0), 310.0)
		container.add_child(bug)


func _spawn_demo_enemy_bullets() -> void:
	var container := get_tree().get_first_node_in_group(&"projectile_container")
	if container == null:
		return
	for i in 5:
		EnemyBullet.fire(container, player.global_position + Vector2(180.0 + i * 18.0, -35.0 - i * 8.0), Vector2.LEFT, 120.0)


func _setup_mech_overheat() -> void:
	var zone := level.get_node_or_null(^"BossZone") as CombatZone
	var boss := level.get_node_or_null(^"BossZone/Boss") as BossMech
	if zone == null or boss == null:
		return
	player.global_position = Vector2(zone.lock_center_x - 160.0, 310.0)
	player.velocity = Vector2.ZERO
	camera.unlock()
	camera._x = zone.lock_center_x
	camera._apply()
	zone.activate()
	boss.intro_time = 0.1
	boss.set_active(true)
	boss.state = BossMech.State.IDLE
	if not boss.is_in_overheat_phase():
		boss._start_overheat()


func _tick_attract_ai(delta: float) -> void:
	if player == null or not player.controls_enabled:
		return
	_ai_t += delta
	# Release all synthetic actions before setting this frame's intent.
	_set_action(&"move_right", segment in [0, 1, 2, 4] and fmod(_ai_t, 2.4) < 1.3)
	_set_action(&"shoot", fmod(_ai_t, 0.55) < 0.35)
	_set_action(&"grenade", segment == 2 and fmod(_ai_t, 2.8) < 0.08)
	var boss := level.get_node_or_null(^"BossZone/Boss") as BossMech
	var duck := false
	var jump := false
	if segment == 5 and boss and boss.state in [BossMech.State.LASER_WARNING, BossMech.State.LASER_FIRE]:
		duck = boss.lane == &"high"
		jump = boss.lane == &"low"
	_set_action(&"move_down", duck)
	_set_action(&"jump", jump)


func _set_action(act: StringName, pressed: bool) -> void:
	if not InputMap.has_action(act):
		return
	if pressed and not Input.is_action_pressed(act):
		Input.action_press(act)
	elif not pressed and Input.is_action_pressed(act):
		Input.action_release(act)


func _finish_demo() -> void:
	if finished:
		return
	finished = true
	Game.exit_demo()


func _exit_tree() -> void:
	for act: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"shoot", &"grenade", &"overdrive"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _draw_overlay() -> void:
	if _panel == null:
		return
	var seg_info: Dictionary = SEGMENTS[clampi(segment, 0, SEGMENTS.size() - 1)]
	var badge := "AUTO DEMO  [ANY KEY: MENU]" if attract else "ARCADE DEMO  [ESC: EXIT]"
	var plate := Rect2(8, 332, 624, 24)
	UiKit.bevel_panel(_panel, plate, UiKit.NEON_GOLD if attract else UiKit.NEON_CYAN, 5.0, UiKit.PANEL_FILL_SOLID)
	_panel.draw_texture(UiKit.text_tex(badge, PixelFont.Style.GOLD if attract else PixelFont.Style.CYAN), Vector2(18, 339))
	var seg_tex := UiKit.text_tex(String(seg_info["title"]), PixelFont.Style.SILVER)
	_panel.draw_texture(seg_tex, Vector2(roundf(320.0 - seg_tex.get_width() * 0.5), 339))
	var secs := int(demo_time)
	var clock := "%02d:%02d / 01:30" % [secs / 60, secs % 60]
	var clk_tex := UiKit.text_tex(clock, PixelFont.Style.GOLD)
	_panel.draw_texture(clk_tex, Vector2(622 - clk_tex.get_width(), 339))
	if not attract:
		var hint_tex := UiKit.text_tex(String(seg_info["hint"]), PixelFont.Style.CYAN)
		_panel.draw_texture(hint_tex, Vector2(roundf(320.0 - hint_tex.get_width() * 0.5), 318))
