extends Node
## Screenshot tour for the v5 upgrade (needs a window: run WITHOUT --headless).
## Run: godot --path . res://tests/capture_v5.tscn            (every stage)
##      godot --path . res://tests/capture_v5.tscn -- a       (only Stage A)
## Writes docs/screenshots/v5_<stage>_<name>.png (640x360, the game's virtual screen).

const OUT := "res://docs/screenshots/"
const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const MENU := preload("res://scenes/ui/main_menu.tscn")
const SELECT := preload("res://scenes/ui/char_select.tscn")
const TEST_BOARD := "user://capture_leaderboard.json"

var level: Node
var player: Player
var player2: Player
var cam: ScrollCamera
var hud: Node
var proj: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.route_hook = func(_p: String) -> void: pass
	AudioServer.set_bus_mute(0, true)
	Leaderboard.use_path(TEST_BOARD)
	var stages := OS.get_cmdline_user_args()
	if stages.is_empty() or stages.has("a"):
		await _stage_a()
	if stages.is_empty() or stages.has("b"):
		await _stage_b()
	if stages.is_empty() or stages.has("c"):
		await _stage_c()
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)
	Leaderboard.use_path(Leaderboard.DEFAULT_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_BOARD))
	AudioServer.set_bus_mute(0, false)
	Game.route_hook = Callable()
	Game.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.release_audio_resources()
	get_tree().quit()


# --- Stage A -----------------------------------------------------------------------------

func _stage_a() -> void:
	# Title screen: TODAY'S TOP 3 with three rows inside the taller box.
	for e: Array in [["ACE", 48200], ["JET", 31500], ["BUG", 12800]]:
		Leaderboard.add_entry(e[0], e[1], 180.0, "cloud")
	var menu: Node = (load(Game.SCENE_MENU) as PackedScene).instantiate()
	add_child(menu)
	await _frames(20)
	await _shot("v5_a_menu_top3")
	menu.queue_free()
	await _frames(2)

	# Intro parachute drop.
	await _fresh_level(true)
	await _frames(120)
	await _shot("v5_a_intro_drop")
	while level.is_intro_active() and level.intro != 2:
		await get_tree().physics_frame
	await _frames(12)
	await _shot("v5_a_intro_landing")

	# Server watchtower: intact -> cracked + smoke -> collapse.
	await _fresh_level(false, true)
	var t: ServerTower = level.get_node(^"World/Tower1")
	_teleport(Vector2(t.global_position.x - 170.0, 310))
	player.facing = 1
	await _frames(200)
	Input.action_press(&"shoot")
	await _frames(40)
	await _shot("v5_a_tower_sparks")
	Input.action_release(&"shoot")
	t.take_damage(t.hp - t.max_hp / 2)
	await _frames(70)
	await _shot("v5_a_tower_cracked_smoke")
	t.take_damage(99)
	await _frames(16)
	await _shot("v5_a_tower_collapse")
	await _frames(28)
	await _shot("v5_a_tower_loot_grunts")

	# HIT COMBO + layered explosions + CRT filter.
	await _fresh_level(false, true)
	_teleport(Vector2(200, 310))
	player.facing = 1
	await _frames(200)
	for i in 6:
		var bug: EnemyBug = BUG.instantiate()
		bug.alert_time = 0.0
		proj.add_child(bug)
		bug.global_position = Vector2(330 + i * 44, 310)
		bug.set_physics_process(false)
	await _frames(4)
	Input.action_press(&"shoot")
	for b in get_tree().get_nodes_in_group(&"enemy"):
		if b is EnemyBug and b.get_parent() == proj:
			b.take_damage(99)
			await _frames(5)
	await _shot("v5_a_hit_combo")
	Input.action_release(&"shoot")
	ScreenFx.toggle_crt()
	await _frames(6)
	await _shot("v5_a_crt_filter")
	ScreenFx.toggle_crt()

	# HUD: ARMS = INF, pause menu with the BGM / SFX bars.
	await _fresh_level()
	await _frames(200)
	await _shot("v5_a_hud_inf")
	AudioManager.set_bgm_volume(0.6)
	AudioManager.set_sfx_volume(0.8)
	level.pause_menu.open()
	await _frames(8)
	await _shot("v5_a_pause_volume")
	level.pause_menu.close()
	AudioManager.set_bgm_volume(1.0)
	AudioManager.set_sfx_volume(1.0)


# --- Stage B -----------------------------------------------------------------------------

func _stage_b() -> void:
	# Tank finale: clear the regular wave, then photograph the mortar and charge tells.
	await _fresh_level(false, true)
	var tank_zone := level.get_node(^"Zone2") as CombatZone
	var tank := level.get_node(^"Zone2/ServerTank") as BossTank
	_clear_other_zones(tank_zone)
	tank.entry_distance = 110.0
	tank.idle_time = 100.0
	tank_zone.activate()
	cam._x = tank_zone.lock_center_x
	cam._apply()
	player.global_position = Vector2(tank_zone.lock_center_x - 220.0, 310.0)
	for enemy in tank_zone.get_enemies():
		if enemy is EnemyBase:
			enemy.die()
	await _frames(270)
	await _shot("v5_b_tank_entry")
	tank.mortar_warning = 1.0
	tank.fire_mortar()
	await _frames(12)
	await _shot("v5_b_tank_mortar_warning")
	tank.begin_charge()
	await _frames(8)
	await _shot("v5_b_tank_charge_windup")
	await _frames(55)
	await _shot("v5_b_tank_charge")

	# Carrier finale: the diagonal warning and the parachute-bug drop are distinct tells.
	await _fresh_level(false, true)
	var carrier_zone := level.get_node(^"Zone4") as CombatZone
	var carrier := level.get_node(^"Zone4/CloudCarrier") as BossCarrier
	var acts := level.get("acts") as ActDirector
	_clear_other_zones(carrier_zone)
	carrier.entry_distance = 60.0
	carrier.idle_time = 100.0
	acts.act = 1
	carrier_zone.activate()
	cam._x = carrier_zone.lock_center_x
	cam._apply()
	player.global_position = Vector2(carrier_zone.lock_center_x - 220.0, 310.0)
	for enemy in carrier_zone.get_enemies():
		if enemy is EnemyBase:
			enemy.die()
	await _frames(270)
	await _shot("v5_b_carrier_entry")
	carrier.begin_sweep()
	await _frames(10)
	await _shot("v5_b_carrier_sweep_warning")
	carrier.begin_drop()
	await _frames(90)
	await _shot("v5_b_carrier_bug_drop")

	# Final mech: show its original armor, overheat core, laser tell, and wreck ending.
	await _fresh_level(false, true)
	var mech_zone := level.get_node(^"BossZone") as CombatZone
	var mech := level.get_node(^"BossZone/Boss") as BossMech
	acts = level.get("acts") as ActDirector
	_clear_other_zones(mech_zone)
	mech.intro_time = 0.2
	mech.idle_time = 100.0
	mech.missile_interval = 100.0
	acts.act = 2
	mech_zone.activate()
	cam._x = mech_zone.lock_center_x
	cam._apply()
	player.global_position = Vector2(mech_zone.lock_center_x - 220.0, 310.0)
	player.collision_layer = 0
	await _frames(18)
	mech.state = BossMech.State.IDLE
	mech._t = 100.0
	mech._missile_timer = 100.0
	await _frames(270)
	await _shot("v5_b_mech_phase1")
	mech.overheat_transition_time = 1.6
	mech.take_damage(mech.max_hp / 2 + 1)
	await _frames(80)
	await _shot("v5_b_mech_overheat")
	mech.laser_warning_time = 0.65
	mech.start_laser_round()
	await _frames(12)
	await _shot("v5_b_mech_laser_warning")
	mech.die()
	await _frames(190)
	await _shot("v5_b_mech_wreck")


# --- Stage C -----------------------------------------------------------------------------

func _stage_c() -> void:
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)
	var menu := MENU.instantiate()
	add_child(menu)
	await _frames(8)
	var toggle := InputEventAction.new()
	toggle.action = &"move_right"
	toggle.pressed = true
	menu.call("_unhandled_input", toggle)
	await _frames(4)
	await _shot("v5_c_mode_menu")
	menu.queue_free()
	await _frames(3)

	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.p2_character = Characters.ORDER[1]
	var select := SELECT.instantiate()
	add_child(select)
	await _frames(6)
	select.call("_select", 0, false)
	select.call("_select_p2", 2, false)
	await _shot("v5_c_dual_select")
	select.queue_free()
	await _frames(3)

	await _fresh_level(false, true, Game.Mode.COOP)
	player.controls_enabled = false
	player2.controls_enabled = false
	player.global_position = Vector2(220.0, 310.0)
	player2.global_position = Vector2(270.0, 310.0)
	cam.snap_to_target()
	hud.set("_banner_t", 0.0)
	hud.set("_act_t", 0.0)
	hud.set("_callout_t", 0.0)
	hud.set("_ftj_t", 0.0)
	await _frames(8)
	await _shot("v5_c_dual_hud")

	var cpp := ResourceLoader.load("res://resources/weapons/cpp.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as WeaponData
	player.controls_enabled = true
	player.weapons.equip(cpp, 15)
	player.facing = 1
	Input.action_press(&"shoot")
	await _frames(3)
	await _shot("v5_c_cpp_memory_leak")
	Input.action_release(&"shoot")
	for bullet in get_tree().get_nodes_in_group(&"player_bullet"):
		bullet.queue_free()
	player.controls_enabled = false
	player.damage_immune = true
	player2.damage_immune = true
	await _frames(45)

	player.health = 3
	player.health_changed.emit(player.health, player.max_health)
	player2.health = 1
	player2.last_stand_used = true
	player2.damage_immune = false
	player2.set("_invuln", 0.0)
	player2.take_damage(1)
	await _frames(8)
	await _shot("v5_c_p2_downed")
	var revert := Pickup.from_reward(&"revert")
	player.collect(revert)
	revert.free()
	player2.global_position = player.global_position + Vector2(64.0, 0.0)
	player2.set("_invuln", 0.0)
	player2.sprite.modulate.a = 1.0
	await _shot("v5_c_revert_flash")
	await _frames(20)
	await _shot("v5_c_revert_revive")


# --- Helpers -------------------------------------------------------------------------

func _clear_other_zones(target: CombatZone) -> void:
	for zone in get_tree().get_nodes_in_group(&"combat_zone"):
		if zone is CombatZone and zone != target:
			zone.state = CombatZone.State.CLEARED

## `strip` removes scouts, POWs and supply crates so nothing walks into the shot.
func _fresh_level(drop := false, strip := false, mode := Game.Mode.SOLO) -> void:
	if is_instance_valid(level):
		get_tree().paused = false
		level.queue_free()
		await _frames(2)
	Game.reset()
	Game.set_mode(mode)
	if mode == Game.Mode.COOP:
		Game.p2_character = Characters.ORDER[1]
	Game.intro_drop = drop
	level = (load(Game.SCENE_LEVEL) as PackedScene).instantiate()
	add_child(level)
	if strip:
		for n in ["Supplies", "Pows", "Scouts"]:
			level.get_node(NodePath(n)).queue_free()
	await _frames(2)
	player = level.get_node(^"Player")
	player2 = level.get_node_or_null(^"Player2") as Player
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")


func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	cam.snap_to_target()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(ProjectSettings.globalize_path(OUT + shot_name + ".png"))
	print("SHOT %s %s" % [shot_name, "ok" if err == OK else "FAILED"])
