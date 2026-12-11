extends Node
## Headless tests for the Act 1 server tank and Act 2 cloud carrier finales.
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase9.tscn

const LEVEL := preload("res://scenes/levels/game_level.tscn")

var _failures := 0
var level: Node2D
var player: Player
var cam: ScrollCamera
var hud: Node
var _mission_completions := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	await _fresh_level()
	await _test_tank_finale()
	await _dispose_level()
	await _fresh_level()
	await _test_carrier_finale()
	await _dispose_level()
	await _fresh_level()
	await _test_mech_finale()
	await _dispose_level()
	Game.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures else 0)


func _fresh_level() -> void:
	Game.reset()
	Game.intro_drop = false
	level = LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	player.controls_enabled = false
	player.damage_immune = true
	player.collision_layer = 0
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED


func _dispose_level() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)


func _test_tank_finale() -> void:
	print("-- DEPLOY SERVER TANK finale")
	var zone := level.get_node(^"Zone2") as CombatZone
	var tank := level.get_node(^"Zone2/ServerTank") as BossTank
	var acts := level.get("acts") as ActDirector
	_check(tank != null and not tank.visible and tank.state == BossTank.State.DORMANT, "tank waits hidden before the zone finale")
	_check(tank.anim.sprite_frames.resource_path == "res://assets/sprites/bosses/tank_frames.tres", "tank loads the new boss artwork")
	_check(zone.finale_boss_path == NodePath("ServerTank"), "Zone2 designates the tank as its finale boss")
	tank.entry_distance = 120.0
	tank.entry_speed = 600.0
	tank.idle_time = 100.0
	zone.activate()
	cam._x = zone.lock_center_x
	cam._apply()
	_check(zone.state == CombatZone.State.ACTIVE and not tank.active and not tank.visible, "regular enemies lock the arena while the tank sleeps")
	_check(zone.alive_count() == zone.get_enemies().size(), "only regular enemies are tracked in the first wave")
	var regular_count := _defeat_regulars(zone)
	await _frames(3)
	_check(regular_count > 0 and tank.active and tank.visible and tank.state != BossTank.State.DORMANT, "clearing regular enemies wakes the tank")
	_check(zone._finale_started and zone.alive_count() == 1, "tank becomes the tracked finale enemy")
	_check(hud.is_warning_showing() and hud._boss_label.text == "DEPLOY SERVER TANK", "tank warning and generic boss title appear")
	_check(AudioManager.last_voice == &"vo_warning", "tank intro plays the warning voice")
	var act_probe := Node2D.new()
	level.add_child(act_probe)
	act_probe.global_position = Vector2(3010.0, 180.0)
	acts.player = act_probe
	_check(acts.act == 0, "ACT 2 has not advanced before the tank is defeated")
	player.global_position = Vector2(2470, 310)
	tank.entry_distance = 0.0
	tank.global_position.x = 2960.0
	tank.state = BossTank.State.IDLE
	var shell := tank.fire_mortar()
	_check(shell != null and shell.has_ground_warning() and is_equal_approx(shell.target_position.y, 310.0), "mortar shell marks its ground landing point before firing")
	var shell_start_y := shell.global_position.y
	await _frames(48)
	_check(shell.launched and shell.velocity.y < 0.0, "mortar launches on an upward ballistic arc")
	var shell_rise_y := shell.global_position.y
	await _frames(12)
	_check(is_instance_valid(shell) and shell.global_position.y < shell_rise_y and shell_rise_y < shell_start_y, "mortar shell rises after its warning")
	var player_hp := player.health
	player.damage_immune = false
	shell._burst(player.global_position)
	_check(player.health == player_hp, "mortar blast respects a disabled player collision layer")
	player.damage_immune = true
	tank.begin_charge()
	_check(tank.state == BossTank.State.CHARGE_WINDUP, "tank charge has a readable wind-up")
	var charge_start_x := tank.global_position.x
	await _frames(80)
	_check(absf(tank.global_position.x - charge_start_x) <= tank.charge_distance + 1.0, "charge movement stays within its short-distance limit")
	var hp := tank.hp
	var tank_hit := tank.take_damage(4)
	_check(tank_hit and tank.hp == hp - 4, "active tank takes player damage")
	acts._physics_process(1.0 / 60.0)
	_check(acts.act == 0, "ACT 2 remains gated while the tank is alive")
	tank.die()
	await _frames(3)
	acts._physics_process(1.0 / 60.0)
	_check(acts.act == 0, "ACT 2 stays gated during the tank explosion chain")
	await _frames(60)
	_check(zone.state == CombatZone.State.CLEARED and not cam.is_locked(), "tank defeat clears Zone2 and unlocks the camera")
	acts._physics_process(1.0 / 60.0)
	_check(acts.act == 1, "ACT 2 advances after the tank defeat sequence")


func _test_carrier_finale() -> void:
	print("-- CLOUD CARRIER finale")
	var zone := level.get_node(^"Zone4") as CombatZone
	var carrier := level.get_node(^"Zone4/CloudCarrier") as BossCarrier
	_check(carrier.anim.sprite_frames.resource_path == "res://assets/sprites/bosses/carrier_frames.tres", "carrier loads the new boss artwork")
	_check(carrier != null and not carrier.visible and carrier.state == BossCarrier.State.DORMANT, "carrier waits hidden before the zone finale")
	_check(zone.finale_boss_path == NodePath("CloudCarrier"), "Zone4 designates the carrier as its finale boss")
	carrier.entry_distance = 48.0
	carrier.entry_speed = 900.0
	carrier.idle_time = 100.0
	zone.activate()
	cam._x = zone.lock_center_x
	cam._apply()
	_check(zone.state == CombatZone.State.ACTIVE and not carrier.active and not carrier.visible, "regular enemies lock the carrier arena first")
	var regular_count := _defeat_regulars(zone)
	await _frames(4)
	_check(regular_count > 0 and carrier.active and carrier.visible, "clearing regular enemies wakes the carrier")
	_check(hud._boss_label.text == "CLOUD CARRIER", "HUD displays the carrier's own boss title")
	_check(AudioManager.last_voice == &"vo_warning", "carrier intro plays the warning voice")
	carrier.sweep_warning_time = 0.1
	carrier.sweep_shots = 3
	carrier.sweep_interval = 0.05
	for bullet in get_tree().get_nodes_in_group(&"enemy_bullet"):
		if bullet is EnemyBullet:
			bullet.pop()
	var warning := carrier.begin_sweep()
	_check(warning.ray_mode and warning.ray_direction.x < 0.0 and warning.ray_direction.y > 0.2, "carrier displays a diagonal downward attack warning")
	var fire_wait := 0
	while carrier.state in [BossCarrier.State.SWEEP_WARNING, BossCarrier.State.SWEEP_FIRE] and fire_wait < 60:
		await _frames(1)
		fire_wait += 1
	var swept_bullets := 0
	for bullet in get_tree().get_nodes_in_group(&"enemy_bullet"):
		if bullet is EnemyBullet and bullet.direction.x < 0.0 and bullet.direction.y > 0.2:
			swept_bullets += 1
	_check(fire_wait < 60 and carrier.state == BossCarrier.State.RECOVER and swept_bullets >= 3, "carrier fires along the warned diagonal lane")
	carrier.drop_count = 8
	carrier.drop_interval = 0.04
	carrier.max_active_bugs = 4
	carrier.begin_drop()
	await _frames(18)
	_check(carrier.active_bug_count() == 4, "carrier deploys parachute bugs up to the four-unit cap")
	carrier.die()
	await _frames(45)
	var leftover_bugs := 0
	for enemy in zone.get_enemies():
		if enemy is EnemyPara:
			leftover_bugs += 1
	_check(leftover_bugs == 0, "carrier defeat cleans up its remaining dropped bugs")
	_check(zone.state == CombatZone.State.CLEARED and not cam.is_locked(), "carrier defeat clears Zone4 and unlocks the camera")


func _test_mech_finale() -> void:
	print("-- LEGACY MAINFRAME MECH overheat finale")
	var zone := level.get_node(^"BossZone") as CombatZone
	var boss := level.get_node(^"BossZone/Boss") as BossMech
	_check(boss.anim.sprite_frames.resource_path == "res://assets/sprites/bosses/mech_frames.tres", "mech loads the new boss artwork")
	var normal := boss.anim.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture
	var hot := boss.anim.sprite_frames.get_frame_texture(&"overheat_idle", 0) as AtlasTexture
	_check(normal != null and hot != null and normal.region != hot.region, "mech phases use distinct artwork frames")
	boss.intro_time = 0.12
	boss.missile_interval = 0.08
	zone.activate()
	cam._x = zone.lock_center_x
	cam._apply()
	await _frames(12)
	_check(boss.state == BossMech.State.IDLE and boss.visible, "legacy mech enters before its normal attack cycle")
	_check(boss.boss_title == "LEGACY MAINFRAME MECH" and hud._boss_label.text == boss.boss_title, "legacy mech uses the generic boss-title HUD")
	var pod := boss.missile_pod
	var floppy := boss.floppy_cannon
	_check(pod.hp == pod.max_hp and floppy.hp == floppy.max_hp, "missile pod and floppy cannon have independent HP")
	_check(boss.volley_size() == boss.orbs_per_volley + 1, "live floppy cannon adds one orb to its volley")
	boss.state = BossMech.State.CHARGE
	boss._t = 0.0
	boss._enemy_process(1.0 / 60.0)
	_check(boss.state == BossMech.State.FAN and boss._volleys_left == boss.orbs_per_volley + 1, "normal attack actually includes the auxiliary-cannon wave")
	boss._clear_warning()
	boss.state = BossMech.State.IDLE
	boss._t = 100.0
	boss._missile_timer = 0.01
	await _frames(8)
	var missiles_before := get_tree().get_nodes_in_group(&"homing_missile").size()
	_check(missiles_before > 0, "a live shoulder pod launches tracking missiles")
	_check(pod.take_damage(pod.max_hp + 1), "shoulder missile pod can be destroyed independently")
	_check(pod.is_destroyed(), "destroyed missile pod enters its offline state")
	var missiles_after_destroy := get_tree().get_nodes_in_group(&"homing_missile").size()
	await _frames(20)
	_check(get_tree().get_nodes_in_group(&"homing_missile").size() == missiles_after_destroy, "destroying the pod stops future missile launches")
	var floppy_hp := floppy.hp
	_check(floppy.take_damage(6) and floppy.hp == floppy_hp - 6, "floppy cannon HP is separate from the mech")
	_check(floppy.take_damage(floppy.max_hp) and floppy.is_destroyed(), "floppy cannon can be destroyed independently")
	_check(boss.volley_size() == boss.orbs_per_volley, "destroying the floppy cannon removes its bonus wave")
	boss.state = BossMech.State.CHARGE
	boss._t = 0.0
	boss._enemy_process(1.0 / 60.0)
	_check(boss.state == BossMech.State.FAN and boss._volleys_left == boss.orbs_per_volley, "post-destruction attack uses fewer waves")
	boss._clear_warning()
	boss.state = BossMech.State.IDLE
	boss._t = 100.0
	var hit_hp := boss.hp
	_check(boss.take_damage(boss.max_hp / 2 + 1) and boss.hp < boss.max_hp / 2, "crossing half HP starts the second phase")
	_check(boss.state == BossMech.State.OVERHEAT_TRANSITION and boss.is_in_overheat_phase(), "overheat transition is protected and only triggered once")
	_check(hud._banner_label.text == "OVERHEAT PHASE 2", "OVERHEAT PHASE 2 banner is displayed")
	await _frames(80)
	_check(boss.state == BossMech.State.IDLE and boss.anim.animation == &"overheat_idle", "mech returns in its exposed-core form")
	player.controls_enabled = true
	player.damage_immune = false
	player.collision_layer = Layers.PLAYER
	player.set("_invuln", 0.0)
	player.global_position = boss.global_position + Vector2(-210.0, 0.0)
	player.velocity = Vector2.ZERO
	boss.laser_warning_time = 0.18
	Input.action_press(&"move_down")
	await _frames(3)
	var high_hp := player.health
	boss.start_laser_round()
	_check(boss.lane == &"high" and boss._warning.label == "DUCK!", "first overheat sweep is high and shows the crouch cue")
	var wait_frames := 0
	while boss.state == BossMech.State.LASER_WARNING and wait_frames < 30:
		await _frames(1)
		wait_frames += 1
	_check(boss.state == BossMech.State.LASER_FIRE, "high warning resolves into an active laser")
	await _frames(3)
	_check(player.health == high_hp, "crouching safely avoids the high laser")
	Input.action_release(&"move_down")
	var laser_wait := 0
	while boss.state == BossMech.State.LASER_FIRE and laser_wait < 60:
		await _frames(1)
		laser_wait += 1
	var cooldown_started := boss.state == BossMech.State.COOLDOWN and absf(boss._t - boss.cooldown_duration) < 0.05
	_check(cooldown_started, "laser round opens the three-second core-cooling window")
	var orb_count := get_tree().get_nodes_in_group(&"boss_orb").size()
	await _frames(30)
	_check(boss.state == BossMech.State.COOLDOWN and get_tree().get_nodes_in_group(&"boss_orb").size() == orb_count, "cooldown window is attack-free")
	var core_hp := boss.hp
	_check(boss.take_damage(5) and core_hp - boss.hp == 10, "exposed core takes bonus damage during cooldown")
	boss.start_laser_round()
	Input.action_press(&"jump")
	var low_hp := player.health
	_check(boss.lane == &"low" and boss._warning.label == "JUMP!", "second overheat sweep switches low and shows the jump cue")
	wait_frames = 0
	while boss.state == BossMech.State.LASER_WARNING and wait_frames < 30:
		await _frames(1)
		wait_frames += 1
	_check(boss.state == BossMech.State.LASER_FIRE and player.global_position.y < 300.0, "player jumps through the low-laser warning")
	await _frames(3)
	_check(player.health == low_hp, "jumping safely avoids the low laser")
	Input.action_release(&"jump")
	_mission_completions = 0
	Game.mission_complete.connect(_on_test_mission_complete, CONNECT_ONE_SHOT)
	_check(boss.take_damage(9999), "mech accepts the finishing hit")
	_check(boss.state == BossMech.State.DYING and Engine.time_scale < 1.0, "mech starts its slow-motion explosion chain")
	await _frames(4)
	_check(zone.state == CombatZone.State.ACTIVE, "arena remains locked during the explosion chain")
	await _frames(190)
	_check(boss.state == BossMech.State.DEAD and Engine.time_scale == 1.0, "slow motion restores after the mech defeat sequence")
	_check(zone.state == CombatZone.State.CLEARED, "mech defeat clears its combat zone")
	_check(not cam.is_locked(), "mech defeat unlocks the camera")
	_check(_mission_completions == 1, "mech defeat emits the original mission-complete signal")


func _on_test_mission_complete() -> void:
	_mission_completions += 1


func _defeat_regulars(zone: CombatZone) -> int:
	var count := 0
	for enemy in zone.get_enemies():
		if enemy is EnemyBase:
			enemy.die()
			count += 1
	return count


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok ", message)
	else:
		_failures += 1
		printerr("  FAIL ", message)