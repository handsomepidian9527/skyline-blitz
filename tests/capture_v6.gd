extends "res://tests/capture_v5.gd"
## Captures real battle scenes via Godot's Viewport, no OS screen-capture permission.

func _run() -> void:
	Game.route_hook = func(_path: String) -> void: pass
	AudioServer.set_bus_mute(0, true)
	var selected := OS.get_cmdline_user_args()
	if selected.is_empty() or selected.has("tank"):
		await _tank_shot()
	if selected.is_empty() or selected.has("carrier"):
		await _carrier_shot()
	if selected.is_empty() or selected.has("mech"):
		await _mech_shots()
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)
	AudioServer.set_bus_mute(0, false)
	Game.route_hook = Callable()
	Game.reset()
	AudioManager.release_audio_resources()
	get_tree().quit()


func _tank_shot() -> void:
	await _fresh_level(false, true)
	player.set_invulnerable(999.0)
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	var zone := level.get_node(^"Zone2") as CombatZone
	var tank := level.get_node(^"Zone2/ServerTank") as BossTank
	_clear_other_zones(zone)
	tank.entry_distance = 70.0
	tank.idle_time = 100.0
	zone.activate()
	cam.lock_at(zone.lock_center_x + 90.0)
	cam._x = zone.lock_center_x + 90.0
	cam._apply()
	player.global_position = Vector2(zone.lock_center_x - 100, 310)
	for enemy in zone.get_enemies():
		if enemy is EnemyBase:
			enemy.queue_free()
	await _frames(55)
	Input.action_press(&"shoot")
	await _frames(4)
	await _clear_overlay()
	await _shot("v6_boss_tank")
	Input.action_release(&"shoot")


func _carrier_shot() -> void:
	await _fresh_level(false, true)
	player.set_invulnerable(999.0)
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	var zone := level.get_node(^"Zone4") as CombatZone
	var carrier := level.get_node(^"Zone4/CloudCarrier") as BossCarrier
	var acts := level.get("acts") as ActDirector
	_clear_other_zones(zone)
	acts.enter_act(1, false)
	carrier.entry_distance = 50.0
	carrier.idle_time = 100.0
	zone.activate()
	cam.lock_at(zone.lock_center_x + 90.0)
	cam._x = zone.lock_center_x + 90.0
	cam._apply()
	player.global_position = Vector2(zone.lock_center_x - 100, 310)
	for enemy in zone.get_enemies():
		if enemy is EnemyBase:
			enemy.queue_free()
	await _frames(55)
	carrier.begin_sweep()
	await _frames(5)
	await _clear_overlay()
	await _shot("v6_boss_carrier")


func _mech_shots() -> void:
	await _fresh_level(false, true)
	player.set_invulnerable(999.0)
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	var zone := level.get_node(^"BossZone") as CombatZone
	var mech := level.get_node(^"BossZone/Boss") as BossMech
	var acts := level.get("acts") as ActDirector
	_clear_other_zones(zone)
	acts.enter_act(2, false)
	mech.intro_time = 0.2
	mech.idle_time = 100.0
	mech.missile_interval = 100.0
	zone.activate()
	cam._x = zone.lock_center_x
	cam._apply()
	player.global_position = Vector2(zone.lock_center_x - 195, 310)
	player.collision_layer = 0
	await _frames(55)
	mech.state = BossMech.State.IDLE
	mech._t = 100.0
	mech._missile_timer = 100.0
	Input.action_press(&"shoot")
	await _frames(4)
	await _clear_overlay()
	await _shot("v6_boss_mech_p1")
	Input.action_release(&"shoot")
	mech.take_damage(mech.max_hp / 2 + 1)
	await _frames(95)
	mech.state = BossMech.State.IDLE
	mech._t = 100.0
	mech.start_laser_round()
	await _frames(5)
	await _clear_overlay()
	await _shot("v6_boss_mech_p2")


func _clear_overlay() -> void:
	hud._warning_t = 0.0
	hud._banner_t = 0.0
	await _frames(2)
