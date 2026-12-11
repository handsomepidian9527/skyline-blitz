extends "res://tests/capture_v5.gd"
## Screenshot tour for the boss armor-motion pass (needs a window: run WITHOUT --headless).
## Writes docs/screenshots/v7_*.png.


func _run() -> void:
	Game.route_hook = func(_path: String) -> void: pass
	AudioServer.set_bus_mute(0, true)
	await _tank_shots()
	await _carrier_shots()
	await _mech_shots()
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)
	AudioServer.set_bus_mute(0, false)
	Game.route_hook = Callable()
	Game.reset()
	AudioManager.release_audio_resources()
	get_tree().quit()


func _arena(zone_path: NodePath, act: int, cam_shift := 90.0) -> CombatZone:
	await _fresh_level(false, true)
	player.set_invulnerable(999.0)
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	player.collision_layer = 0
	var zone := level.get_node(zone_path) as CombatZone
	_clear_other_zones(zone)
	(level.get("acts") as ActDirector).enter_act(act, false)
	return zone


func _lock(zone: CombatZone, shift: float) -> void:
	cam.lock_at(zone.lock_center_x + shift)
	cam._x = zone.lock_center_x + shift
	cam._apply()
	player.global_position = Vector2(zone.lock_center_x - 100, 310)
	for enemy in zone.get_enemies():
		if enemy is EnemyBase:
			enemy.queue_free()


func _tank_shots() -> void:
	var zone := await _arena(^"Zone2", 0)
	var tank := level.get_node(^"Zone2/ServerTank") as BossTank
	tank.entry_distance = 160.0
	tank.entry_speed = 150.0
	tank.idle_time = 100.0
	zone.activate()
	_lock(zone, 90.0)
	await _frames(40)
	await _clear_overlay()
	await _shot("v7_tank_drive")
	await _frames(60)
	tank.fire_mortar()
	await _frames(5)
	# Combo + ACT banner together: the combo must sit under the banner plate.
	for i in 3:
		Game.register_kill()
	hud.show_act_banner(1, "SUNSET STREET")
	hud._act_t = 2.0
	await _frames(2)
	await _shot("v7_tank_recoil")
	await _frames(60)
	tank.charge_windup = 2.0
	tank.begin_charge()
	await _frames(40)
	await _clear_overlay()
	await _shot("v7_tank_windup")


func _carrier_shots() -> void:
	var zone := await _arena(^"Zone4", 1)
	var carrier := level.get_node(^"Zone4/CloudCarrier") as BossCarrier
	carrier.entry_distance = 120.0
	carrier.entry_speed = 160.0
	carrier.idle_time = 100.0
	zone.activate()
	_lock(zone, 90.0)
	await _frames(30)
	await _clear_overlay()
	await _shot("v7_carrier_fly")
	await _frames(60)
	carrier.sweep_warning_time = 0.05
	carrier.begin_sweep()
	await _frames(12)
	await _clear_overlay()
	await _shot("v7_carrier_gatling")


func _mech_shots() -> void:
	var zone := await _arena(^"BossZone", 2, 0.0)
	var mech := level.get_node(^"BossZone/Boss") as BossMech
	mech.intro_time = 2.2
	mech.idle_time = 100.0
	mech.missile_interval = 100.0
	zone.activate()
	cam._x = zone.lock_center_x
	cam._apply()
	player.global_position = Vector2(zone.lock_center_x - 195, 310)
	await _frames(70)
	await _clear_overlay()
	await _shot("v7_mech_stomp")
	await _frames(90)
	mech.state = BossMech.State.IDLE
	mech._t = 100.0
	mech._missile_timer = 100.0
	mech.lane = &"high"
	mech._enter(BossMech.State.CHARGE, 0.0)
	await _frames(40)
	await _clear_overlay()
	await _shot("v7_mech_charge")
	for i in 40:
		await _frames(1)
		if mech._beam_t > 0.0:
			break
	await _frames(2)
	await _shot("v7_mech_fire")
	mech._clear_warning()
	mech.take_damage(mech.max_hp / 2 + 1)
	await _frames(100)
	mech.state = BossMech.State.IDLE
	mech._t = 100.0
	await _frames(20)
	await _clear_overlay()
	await _shot("v7_mech_overheat")


func _clear_overlay() -> void:
	hud._warning_t = 0.0
	hud._banner_t = 0.0
	await _frames(2)
