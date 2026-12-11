extends Node
## Headless test for Phase 2: one-way camera, combat zones + FTJ!, supply crates, FOR / NEST /
## WHILE / BREAK, Python / Java / Kotlin power-ups.
## Run: godot --headless --path . res://tests/test_phase2.tscn

const DUMMY_SCRIPT := preload("res://scenes/test/training_dummy.gd")
const TEST_LEVEL := preload("res://scenes/test/test_level.tscn")

var _failures := 0
var level: Node
var player: Player
var cam: ScrollCamera
var hud: Node
var proj: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	level = TEST_LEVEL.instantiate()
	add_child(level)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED  # Phase 3 drone would kill test targets
	await _frames(30)
	# Turret bullets must not interrupt the scripted inputs; damage tests reset this.
	player.set_invulnerable(9999.0)

	await _test_camera()
	await _test_for()
	await _test_nest()
	await _test_while()
	await _test_break()
	await _test_python()
	await _test_java()
	await _test_kotlin()
	await _test_zones()

	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	get_tree().quit(1 if _failures else 0)


# --- 1. Camera -----------------------------------------------------------------

func _test_camera() -> void:
	print("-- one-way camera")
	_teleport(Vector2(400, 310))
	await _frames(5)
	var cx0 := cam.global_position.x
	await _hold(&"move_right", 60)
	var cx1 := cam.global_position.x
	_check(cx1 > cx0 + 60.0, "camera scrolls right with the player (%.0f -> %.0f)" % [cx0, cx1])
	await _hold(&"move_left", 90)
	_check(cam.global_position.x >= cx1, "camera never scrolls back left (%.0f)" % cam.global_position.x)
	var left_limit := cam.view_left() + cam.edge_margin + 15.0
	_check(player.global_position.x >= left_limit - 0.5, "player is stopped at the left screen edge (x=%.0f, edge=%.0f)" % [player.global_position.x, left_limit])


# --- 2. FOR + crates -------------------------------------------------------------

func _test_for() -> void:
	print("-- supply crate + FOR")
	_teleport(Vector2(680, 310))
	await _frames(3)
	_face(1)
	await _frames(5)
	for i in 4:
		await _tap(&"shoot")
		await _frames(14)
	await _frames(40)
	var pickups := get_tree().get_nodes_in_group(&"pickup")
	_check(not level.has_node(^"Crates/CrateFor") and pickups.size() == 1, "shooting the FOR crate breaks it and drops a pickup")
	if pickups.is_empty():
		return
	var pk := pickups[0] as Pickup
	_check(pk.kind == Pickup.Kind.WEAPON and pk.weapon.id == &"for", "pickup is the FOR weapon")
	_teleport(pk.global_position)
	await _frames(4)
	_check(player.weapons.current.id == &"for", "collecting equips FOR")
	_check(player.get_sprite_set_name() == "hero_for", "hero switches to the big-gun sheet (%s)" % player.get_sprite_set_name())
	_check(hud.get_node(^"Root/WeaponName").text == "FOR LOOP" and hud.get_node(^"Root/ArmsValue").text == "150", "HUD shows FOR LOOP / 150")
	_teleport(Vector2(150, 310))
	await _frames(3)
	_face(-1)
	_clear_proj()
	await _hold(&"shoot", 30)
	var shots := 150 - player.weapons.ammo
	_check(shots >= 7, "FOR fires rapidly (%d shots in 0.5 s, pistol max ~3)" % shots)
	_check(_count_bullets() >= 1, "FOR bullets are in flight")
	player.weapons.ammo = 1
	await _frames(10)
	await _tap(&"shoot")
	await _frames(2)
	_check(player.weapons.current.id == &"pistol" and player.get_sprite_set_name() == "hero_pistol", "empty FOR reverts to the infinite pistol + pistol sheet")


# --- 3. NEST -------------------------------------------------------------------

func _test_nest() -> void:
	print("-- NEST")
	await _collect_from(&"CrateNest")
	_check(player.weapons.current.id == &"nest" and player.get_sprite_set_name() == "hero_nest", "NEST equipped with its own sheet")
	# a) split on impact
	_teleport(Vector2(110, 310))
	await _frames(3)
	_face(1)
	await _frames(20)
	var dummy := level.get_node(^"Dummies/Dummy1")
	var hp0: int = dummy.hp
	_clear_proj()
	await _tap(&"shoot")
	var pellets := await _wait_pellets(60)
	_check(pellets == 5, "NEST shell splits into 5 pellets on impact (%d)" % pellets)
	_check(dummy.hp <= hp0 - 3 or not dummy.visible, "shell hit deals 3 damage")
	# b) split in flight after split_distance
	_teleport(Vector2(1195, 310))
	await _frames(3)
	_face(1)
	await _frames(40)
	_clear_proj()
	await _tap(&"shoot")
	pellets = await _wait_pellets(70)
	_check(pellets == 5, "NEST shell splits into 5 pellets after flying 260 px (%d)" % pellets)


# --- 4. WHILE ------------------------------------------------------------------

func _test_while() -> void:
	print("-- WHILE")
	await _collect_from(&"CrateWhile")
	_check(player.weapons.current.id == &"while" and player.get_sprite_set_name() == "hero_while", "WHILE equipped with its own sheet")
	var second := _spawn_dummy(Vector2(330, 310), 0.0)
	_teleport(Vector2(100, 310))
	await _frames(3)
	_face(1)
	await _frames(20)
	var first := level.get_node(^"Dummies/Dummy1")
	var h1: int = first.hp
	var h2: int = second.hp
	var ammo0 := player.weapons.ammo
	Input.action_press(&"shoot")
	await _frames(20)
	var loop_on := _loop_playing(LaserBeam.LOOP_SFX)
	var beam_on := player.weapons.beam.active
	await _frames(10)
	Input.action_release(&"shoot")
	await _frames(2)
	_check(beam_on and loop_on, "holding shoot fires a continuous beam with the laser loop playing")
	_check(first.hp < h1 and second.hp < h2, "beam pierces: both dummies in line take damage (%d->%d, %d->%d)" % [h1, first.hp, h2, second.hp])
	_check(not player.weapons.beam.active and not _loop_playing(LaserBeam.LOOP_SFX), "releasing stops the beam and AudioManager.stop_loop")
	_check(player.weapons.ammo < ammo0, "beam drains energy (%d -> %d)" % [ammo0, player.weapons.ammo])
	second.queue_free()
	player.weapons.equip(player.weapons.default_weapon)


# --- 5. BREAK ------------------------------------------------------------------

func _test_break() -> void:
	print("-- BREAK grenade")
	var turret := _spawn_dummy(Vector2(262, 310), 1.0)
	_teleport(Vector2(120, 310))
	await _frames(3)
	_face(1)
	await _frames(10)
	var g0 := player.grenades
	var hp0: int = turret.hp
	await _tap(&"grenade")
	await _frames(2)
	_check(player.grenades == g0 - 1, "BREAK uses one bomb (%d -> %d)" % [g0, player.grenades])
	_check(hud.get_node(^"Root/BombValue").text == str(g0 - 1), "HUD BOMB count updates")
	_check(get_tree().get_nodes_in_group(&"grenade").size() == 1, "grenade is thrown")
	var exploded := false
	for i in 150:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(&"grenade").is_empty():
			exploded = true
			break
	await _frames(3)
	_check(exploded, "grenade explodes after bouncing / on contact")
	_check(turret.hp < hp0, "explosion deals area damage (%d -> %d)" % [hp0, turret.hp])
	_check(turret.is_interrupted(), "explosion interrupts the enemy (BREAK)")
	turret.queue_free()


# --- 6. Python -> Py-Slug tank -----------------------------------------------------

func _test_python() -> void:
	print("-- Python (Py-Slug tank)")
	var hp0 := player.health
	await _collect_from(&"CratePython")
	_check(player.in_tank and player.tank_hp == 3, "Python boards the Py-Slug tank with its own 3 HP")
	_check(player.tank_sprite.visible and not player.sprite.visible, "tank sprite replaces the hero sprite")
	_check(player.weapons.current.id == &"tank_gun" and player.weapons.has_infinite_ammo(), "tank cannon, unlimited ammo")
	_check(not player.auto_aim, "no auto-aim in the tank (8-way turret instead)")
	_check(not player.buffs.is_active(&"python"), "no timer: Python is not a timed buff any more")
	_check(absf(Game.enemy_bullet_speed_scale - 1.0) < 0.001, "enemy bullets keep their normal speed")
	_teleport(Vector2(250, 310))
	await _frames(3)
	_face(1)
	player.cannon_angle = 0.0
	var target := _spawn_dummy(Vector2(540, 272), 0.0)
	await _frames(20)
	_clear_proj()
	await _tap(&"shoot")
	await _frames(1)
	var bullets := _bullets()
	var spread := absf(rad_to_deg(bullets[0].direction.angle())) if not bullets.is_empty() else 99.0
	_check(spread <= player.TANK_GUN.random_spread_deg + 0.5, "shots go where the turret points (%.1f deg, within the %.0f deg Vulcan spread)" % [spread, player.TANK_GUN.random_spread_deg])
	target.queue_free()
	# Three hits: tank HP 3 -> 2 -> 1 -> EJECT, hero health untouched.
	for expected in [2, 1]:
		player.set("_invuln", 0.0)
		player.take_damage(1)
		_check(player.tank_hp == expected and player.health == hp0 and player.in_tank, "tank absorbs a hit (tank HP %d, hero HP %d)" % [player.tank_hp, player.health])
	player.set("_invuln", 0.0)
	_check(player.take_damage(1) and not player.in_tank, "third hit destroys the tank")
	_check(player.sprite.visible and not player.tank_sprite.visible, "hero is back on foot")
	_check(player.velocity.y < -300.0, "EJECT: thrown upward (vy %.0f)" % player.velocity.y)
	_check(player.is_invulnerable(), "1.5 s of invulnerability after ejecting")
	_check(player.weapons.current.id == &"pistol" and player.health == hp0, "previous weapon restored, health intact")
	await _frames(40)
	player.set_invulnerable(9999.0)


# --- 7. Java -------------------------------------------------------------------

func _test_java() -> void:
	print("-- Java")
	for i in 3:
		EnemyBullet.fire(proj, Vector2(500 + i * 40, 30), Vector2.UP, 20.0)
	player.set("_invuln", 0.0)
	var hp0 := player.health
	await _collect_from(&"CrateJava")
	var bar_found := false
	for c in player.get_children():
		if c is LoadingBar:
			bar_found = true
	_check(player.buffs.is_java_loading() and bar_found, "Java shows the LOADING DEPENDENCIES bar")
	_check(not player.take_damage(1), "invulnerable while loading")
	_check(player.health == hp0 and not player.armored, "no damage taken, armor not on yet")
	await _frames(70)
	_check(player.armored and player.get_sprite_set_name() == "hero_pistol_jvm", "after 1 s: JVM heavy armor sheet (%s)" % player.get_sprite_set_name())
	_check(player.shield == 3, "+3 shields (%d)" % player.shield)
	_check(is_equal_approx(player.damage_multiplier, 2.0), "firepower x2")
	_check(get_tree().get_nodes_in_group(&"enemy_bullet").is_empty(), "GC cleared every enemy bullet")
	player.set("_invuln", 0.0)
	player.take_damage(1)
	_check(player.health == hp0 and player.shield == 2, "shield absorbs a hit (health %d, shield %d)" % [player.health, player.shield])
	var dummy := level.get_node(^"Dummies/Dummy1")
	_teleport(Vector2(100, 310))
	await _frames(3)
	_face(1)
	await _frames(60)
	var h: int = dummy.hp
	await _tap(&"shoot")
	await _frames(20)
	_check(dummy.hp == h - 2, "pistol hits for 2 in JVM armor (%d -> %d)" % [h, dummy.hp])
	player.buffs.end_buff(&"java")
	_check(not player.armored and player.shield == 0 and player.get_sprite_set_name() == "hero_pistol", "Java ends: armor, shields and sheet revert")
	player.set_invulnerable(9999.0)


# --- 8. Kotlin -----------------------------------------------------------------

func _test_kotlin() -> void:
	print("-- Kotlin")
	await _collect_from(&"CrateKotlin")
	_check(player.buffs.is_active(&"kotlin") and is_equal_approx(player.speed_multiplier, 1.35), "Kotlin: move speed x1.35")
	_check(Game.score_multiplier == 2 and hud.get_node(^"Root/Multiplier").visible, "score x2 (HUD shows X2)")
	_check(is_equal_approx(Game.drone_fire_rate_multiplier, 2.0), "AI drone fire-rate hook = x2")
	_teleport(Vector2(80, 310))
	await _frames(3)
	await _hold(&"move_right", 25)
	var vx := player.velocity.x
	var trail := 0
	for c in proj.get_children():
		if c is Afterimage:
			trail += 1
	_check(absf(vx - player.run_speed * 1.35) < 2.0, "run speed %.0f px/s (base %.0f)" % [vx, player.run_speed])
	_check(trail > 0, "speed afterimages trail behind the hero (%d)" % trail)
	var s0 := Game.score
	var dummy := level.get_node(^"Dummies/Dummy1")
	await _frames(80)  # let it respawn if needed
	dummy.take_damage(999)
	_check(Game.score - s0 == 200, "a 100-point kill scores %d" % (Game.score - s0))
	player.buffs.end_buff(&"kotlin")
	_check(Game.score_multiplier == 1 and is_equal_approx(player.speed_multiplier, 1.0), "Kotlin ends cleanly")


# --- 9. Combat zones -------------------------------------------------------------

func _test_zones() -> void:
	print("-- combat zone + FTJ!")
	var zone := level.get_node(^"Zone1") as CombatZone
	_teleport(Vector2(1180, 310))
	await _frames(3)
	await _hold(&"move_right", 60)
	_check(zone.state == CombatZone.State.ACTIVE and cam.is_locked(), "entering the zone locks the camera")
	await _hold(&"move_right", 150)
	_check(absf(cam.global_position.x - 1560.0) < 1.0, "camera pans to the zone center (%.0f)" % cam.global_position.x)
	var right_limit := cam.view_right() - cam.edge_margin - 15.0
	_check(player.global_position.x <= right_limit + 0.5, "player boxed in at the right screen edge (x=%.0f)" % player.global_position.x)
	_check(not hud.is_ftj_showing(), "no FTJ prompt while enemies remain")
	var enemies := zone.get_enemies()
	_check(enemies.size() >= 1, "zone has enemies left to fight (%d)" % enemies.size())
	for e in enemies:
		e.take_damage(999)
	await _frames(5)
	_check(zone.state == CombatZone.State.CLEARED and not cam.is_locked(), "clearing the zone unlocks the camera")
	_check(hud.is_ftj_showing(), "HUD flashes FTJ! -> (FUEL THE JET!)")
	var cx := cam.global_position.x
	await _hold(&"move_right", 60)
	_check(cam.global_position.x > cx + 40.0, "camera scrolls on after FTJ (%.0f -> %.0f)" % [cx, cam.global_position.x])


# --- Helpers -------------------------------------------------------------------

func _collect_from(crate_name: StringName) -> void:
	var crate := level.get_node_or_null(NodePath("Crates/" + crate_name))
	if crate == null:
		_check(false, "crate %s exists" % crate_name)
		return
	crate.take_damage(999)
	await _frames(45)
	for pk in get_tree().get_nodes_in_group(&"pickup"):
		_teleport((pk as Node2D).global_position)
		await _frames(3)
		return
	_check(false, "crate %s dropped a pickup" % crate_name)


func _spawn_dummy(at: Vector2, fire_interval: float) -> Node:
	var src := level.get_node(^"Dummies/Dummy1")
	var d := src.duplicate()
	d.set_script(DUMMY_SCRIPT)
	d.respawn = false
	d.fire_interval = fire_interval
	d.visible = true  # the source may be mid-respawn (hidden, shape disabled)
	d.get_node(^"CollisionShape2D").disabled = false
	level.get_node(^"Dummies").add_child(d)
	d.global_position = at
	return d


func _wait_pellets(max_frames: int) -> int:
	for i in max_frames:
		await get_tree().physics_frame
		var n := get_tree().get_nodes_in_group(&"nest_pellet").size()
		if n > 0:
			await get_tree().physics_frame
			return get_tree().get_nodes_in_group(&"nest_pellet").size()
	return 0


func _loop_playing(key: StringName) -> bool:
	var loops: Dictionary = AudioManager._loops
	return loops.has(key) and (loops[key] as AudioStreamPlayer).playing


func _bullets() -> Array:
	var out := []
	for c in proj.get_children():
		if c is Bullet and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _count_bullets() -> int:
	return _bullets().size()


func _clear_proj() -> void:
	for c in proj.get_children():
		if c is Bullet or c is EnemyBullet:
			c.queue_free()


func _face(dir: int) -> void:
	player.facing = dir


func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	cam.snap_to_target()


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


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
