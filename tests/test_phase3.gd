extends Node
## Headless test for Phase 3: random long-idle gags (idle_coding GOOD!), tall melee box,
## staggered callouts, AI drone + OVERDRIVE, Bug crawler, 999ms turret, Legacy Code Mech boss,
## camera shake.
## Run: godot --headless --path . res://tests/test_phase3.tscn

const DUMMY_SCRIPT := preload("res://scenes/test/training_dummy.gd")
const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const TURRET := preload("res://scenes/enemies/enemy_turret.tscn")

var _failures := 0
var level: Node
var player: Player
var cam: ScrollCamera
var hud: Node
var proj: Node
var _mission := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	level = (load("res://scenes/test/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")
	Game.mission_complete.connect(func() -> void: _mission = true)
	await _frames(30)
	player.set_invulnerable(9999.0)

	await _test_long_idle()
	await _test_melee_height()
	_test_callout_stagger()
	await _test_bug()
	await _test_turret()
	await _test_drone()
	await _test_shake()
	await _test_boss()

	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


# --- Tweaks --------------------------------------------------------------------

func _test_long_idle() -> void:
	print("-- random long-idle gags")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	player.long_idle_rng.seed = 1234
	var seen := {}
	var prev := &""
	var repeats := 0
	for i in 40:
		var a := player.choose_long_idle()
		seen[a] = true
		if a == prev:
			repeats += 1
		prev = a
	_check(seen.size() == HeroArt.LONG_IDLE_ANIMS.size() and seen.has(&"idle_coding"), "random pool covers %s" % str(seen.keys()))
	_check(repeats == 0, "never the same gag twice in a row")
	_teleport(Vector2(80, 310))
	await _frames(225)
	var first: StringName = player.sprite.animation
	_check(first in HeroArt.LONG_IDLE_ANIMS, "a gag starts after 3.5 s idle (%s)" % first)
	var next := first
	for i in 240:
		await get_tree().physics_frame
		if player.sprite.animation != first:
			next = player.sprite.animation
			break
	_check(next != first and next in HeroArt.LONG_IDLE_ANIMS, "when it ends another random gag follows (%s -> %s)" % [first, next])
	# Force the coding gag and run it to the thumbs-up (drop callouts from earlier gags first).
	for c in get_tree().get_nodes_in_group(&"floating_text"):
		c.remove_from_group(&"floating_text")
		c.queue_free()
	await _frames(1)
	player._long_idle_anim = &"idle_coding"
	player.sprite.play(&"idle_coding")
	var good := false
	for i in 150:
		await get_tree().physics_frame
		if _find_callout(2):
			good = true
			break
	_check(good and player.sprite.frame >= HeroArt.CODING_GOOD_FRAME, "idle_coding ends with a thumbs-up and a big GOOD! callout")
	player._long_idle_anim = &"idle_coding"
	player.sprite.play(&"idle_coding")
	await _frames(10)
	Input.action_press(&"move_right")
	await _frames(1)
	var cut: bool = player.sprite.animation == &"run"
	Input.action_release(&"move_right")
	_check(cut, "moving cuts idle_coding immediately (%s)" % player.sprite.animation)
	await _frames(20)
	player.drone.process_mode = Node.PROCESS_MODE_INHERIT


func _test_melee_height() -> void:
	print("-- melee hitbox height")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	_teleport(Vector2(110, 310))
	await _frames(3)
	player.facing = 1
	var high := _spawn_dummy(Vector2(150, 224), 0.0)  # body spans y 148..224: above eye level only
	await _frames(15)
	var hp0: int = high.hp
	await _tap(&"shoot")
	await _frames(2)
	_check(high.hp == hp0 - 3, "a target above eye level is still knifed (%d -> %d)" % [hp0, high.hp])
	var shape := player.melee_shape.shape as RectangleShape2D
	_check(shape.size.y >= 100.0, "melee box covers feet to above the head (%.0f px tall)" % shape.size.y)
	high.queue_free()
	await _frames(25)
	player.drone.process_mode = Node.PROCESS_MODE_INHERIT


func _test_callout_stagger() -> void:
	print("-- callout stagger")
	var a := FloatingText.spawn(proj, Vector2(300, 150), "IMPORT ANTIGRAVITY")
	var b := FloatingText.spawn(proj, Vector2(300, 150), "SCORE X2")
	_check(b.global_position.y <= a.global_position.y - a.texture.get_height(), "two callouts at once stack vertically (%.0f vs %.0f)" % [a.global_position.y, b.global_position.y])
	a.queue_free()
	b.queue_free()


# --- Enemies -------------------------------------------------------------------

func _test_bug() -> void:
	print("-- Bug crawler")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	_teleport(Vector2(1180, 310))
	await _frames(5)
	var bug: EnemyBug = BUG.instantiate()
	proj.add_child(bug)
	bug.global_position = Vector2(1520, 310)
	await _frames(40)
	_check(bug.active and bug.global_position.x < 1515.0, "bug wakes and crawls toward the player (x=%.0f)" % bug.global_position.x)
	var charged := false
	for i in 200:
		await get_tree().physics_frame
		if bug.state == EnemyBug.State.CHARGE and absf(bug.velocity.x) > 200.0:
			charged = true
			break
	_check(charged, "bug lunges in a fast charge near the player")
	player.set("_invuln", 0.0)
	var h0 := player.health
	var hurt := false
	for i in 90:
		await get_tree().physics_frame
		if player.health < h0:
			hurt = true
			break
	_check(hurt, "bug contact damages the player")
	player.set_invulnerable(9999.0)
	player.heal(5)
	bug.interrupt(1.0)
	await _frames(6)
	_check(absf(bug.velocity.x) < 1.0 and bug.is_interrupted(), "BREAK stuns the bug in place")
	bug.take_damage(1)
	var mat := bug.sprite.material as ShaderMaterial
	_check(float(mat.get_shader_parameter(&"flash")) > 0.5, "bug flashes white when hit")
	var s0 := Game.score
	var died := [false]
	bug.died.connect(func() -> void: died[0] = true)
	bug.take_damage(99)
	await _frames(2)
	_check(died[0] and Game.score - s0 == 100, "bug dies (+100)")
	await _frames(24)  # flyout precedes the explosion
	_check(_count_explosions() > 0, "death explosion plays after the flyout")
	player.drone.process_mode = Node.PROCESS_MODE_INHERIT


func _test_turret() -> void:
	print("-- 999ms turret")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	_clear_enemy_bullets()
	var t: EnemyTurret = TURRET.instantiate()
	proj.add_child(t)
	t.global_position = Vector2(player.global_position.x + 260, 310)
	await _frames(2)
	var lag_w := PixelFont.render("999ms", PixelFont.Style.RED).get_width()
	_check(t.label.texture.get_width() == lag_w, "turret shows a 999ms tag")
	var fired := false
	for i in 120:
		await get_tree().physics_frame
		if not get_tree().get_nodes_in_group(&"enemy_bullet").is_empty():
			fired = true
			break
	_check(fired, "turret fires a slow red bullet")
	var eb := get_tree().get_nodes_in_group(&"enemy_bullet")
	if not eb.is_empty():
		_check(absf((eb[0] as EnemyBullet).current_speed() - 112.0) < 0.1, "999ms bullet speed 112 px/s (20% slower)")
		Game.enemy_bullet_speed_scale = 0.5
		_check(absf((eb[0] as EnemyBullet).current_speed() - 56.0) < 0.1, "enemy-bullet speed scale hook halves it (56 px/s)")
		Game.enemy_bullet_speed_scale = 1.0
	player.buffs.garbage_collect()
	await _frames(1)
	_check(get_tree().get_nodes_in_group(&"enemy_bullet").is_empty(), "Java GC deletes turret bullets")
	t.interrupt(1.5)
	var shots := 0
	for i in 80:
		await get_tree().physics_frame
		shots += get_tree().get_nodes_in_group(&"enemy_bullet").size()
	_check(shots == 0 and t.label.texture.get_width() != lag_w, "BREAK stops the firing loop (label shows BREAK!)")
	t.queue_free()
	_clear_enemy_bullets()
	player.drone.process_mode = Node.PROCESS_MODE_INHERIT


# --- AI drone ------------------------------------------------------------------

func _test_drone() -> void:
	print("-- AI drone")
	var d := player.drone
	_teleport(Vector2(1180, 310))
	player.facing = 1
	await _frames(40)
	var rel := d.global_position - player.global_position
	_check(rel.x < 0.0 and rel.y < -80.0 and rel.y > -115.0, "drone hovers behind the shoulder (%s)" % str(rel.round()))
	_check(is_equal_approx(d.current_interval(), d.fire_interval), "base fire interval %.2f s" % d.current_interval())
	Game.drone_fire_rate_multiplier = 2.0
	_check(is_equal_approx(d.current_interval(), d.fire_interval * 0.5), "Kotlin hook doubles drone fire rate (%.2f s)" % d.current_interval())
	Game.drone_fire_rate_multiplier = 1.0
	var t := _spawn_turret(Vector2(1400, 310))
	var shots0 := d.shots_fired
	var hp0 := t.hp
	await _frames(90)
	_check(d.shots_fired > shots0 and t.hp < hp0, "drone auto-snipes the nearest enemy (%d shots, hp %d -> %d)" % [d.shots_fired - shots0, hp0, t.hp])
	t.queue_free()
	# Energy from hits and kills.
	d.energy = 0.0
	var dummy := _spawn_dummy(Vector2(1300, 310), 0.0)
	dummy.take_damage(999)
	_check(d.energy >= d.energy_per_kill, "a kill charges OVERDRIVE energy (%.0f)" % d.energy)
	_check(not d.try_overdrive() and not d.is_overdrive(), "E does nothing until the bar is full")
	d.add_energy(AIDrone.MAX_ENERGY)
	await _frames(20)
	_check(hud._ai_hint.visible or hud._energy >= 1.0, "HUD shows the full bar + OVERDRIVE [E] hint")
	var targets: Array[EnemyTurret] = []
	for pos: Vector2 in [Vector2(1250, 310), Vector2(1450, 310), Vector2(1500, 160)]:
		targets.append(_spawn_turret(pos))
	await _frames(2)
	await _tap(&"overdrive")
	await _frames(1)
	_check(d.is_overdrive(), "E triggers AI OVERDRIVE")
	await _frames(70)
	var all_hit := true
	for tt in targets:
		if is_instance_valid(tt) and tt.hp >= tt.max_hp:
			all_hit = false
			print("    untouched turret at ", tt.global_position, " hp ", tt.hp)
	_check(all_hit, "OVERDRIVE sprays every enemy on screen")
	_check(d.current_interval() < 0.1, "OVERDRIVE fires at %.2f s intervals" % d.current_interval())
	await _frames(250)
	_check(not d.is_overdrive() and d.energy == 0.0, "OVERDRIVE ends after 5 s and empties the bar")
	for tt in targets:
		if is_instance_valid(tt):
			tt.queue_free()
	_clear_enemy_bullets()


# --- Camera shake --------------------------------------------------------------

func _test_shake() -> void:
	print("-- camera shake")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	_teleport(Vector2(120, 310))
	await _frames(30)
	cam.trauma = 0.0
	await _tap(&"shoot")
	await _frames(1)
	_check(cam.trauma == 0.0, "pistol shots do not shake")
	player.weapons.equip(load("res://resources/weapons/for.tres"))
	player.facing = -1
	await _frames(5)
	cam.trauma = 0.0
	await _tap(&"shoot")
	var gun_shake := cam.trauma
	_check(gun_shake > 0.0 and gun_shake < 0.2, "FOR shot: light shake (%.2f)" % gun_shake)
	player.weapons.equip(player.weapons.default_weapon)
	cam.trauma = 0.0
	Explosion.spawn(proj, player.global_position + Vector2(-200, 0))
	await _frames(1)
	var boom := cam.trauma
	_check(boom >= 0.3 and boom > gun_shake, "explosion: medium shake (%.2f)" % boom)
	await _frames(40)
	_check(cam.offset == Vector2.ZERO or cam.trauma < 0.05, "shake decays back to rest")
	player.drone.process_mode = Node.PROCESS_MODE_INHERIT


# --- Boss ----------------------------------------------------------------------

func _test_boss() -> void:
	print("-- Legacy Code Mech")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	var zone := level.get_node(^"BossZone") as CombatZone
	var boss := level.get_node(^"BossZone/Boss") as BossMech
	_check(not boss.visible and boss.state == BossMech.State.DORMANT, "boss waits off-stage")
	_teleport(Vector2(2900, 310))
	await _frames(3)
	await _hold(&"move_right", 30)
	_check(zone.state == CombatZone.State.ACTIVE and cam.is_locked(), "reaching the arena locks the camera")
	_check(hud.is_warning_showing(), "WARNING! banner flashes")
	_check(AudioManager.last_voice == &"vo_warning", "mech intro plays the warning voice")
	_check(boss.visible and boss.state == BossMech.State.INTRO, "boss stomps in")
	await _frames(20)
	_check(hud.is_boss_bar_showing(), "boss HP bar appears at the bottom")
	var max_bullets := 0
	var max_bugs := 0
	var charged := false
	for i in 1300:
		await get_tree().physics_frame
		max_bullets = maxi(max_bullets, get_tree().get_nodes_in_group(&"enemy_bullet").size())
		var bugs := 0
		for c in zone.get_children():
			if c is EnemyBug:
				bugs += 1
		max_bugs = maxi(max_bugs, bugs)
		if boss.state == BossMech.State.CHARGE:
			charged = true
		if max_bullets >= 4 and max_bugs >= 1 and charged and i > 30:
			break
	_check(max_bullets >= 4 and max_bullets <= 6, "orb volley: 4-5 big orbs at a time (%d)" % max_bullets)
	_check(max_bugs >= 1, "summons Bug crawlers (%d)" % max_bugs)
	# Regression: kill the summoned bugs, then summon again (freed refs used to break _summon).
	for c in zone.get_children():
		if c is EnemyBug:
			c.die()
	await _frames(2)
	boss._summon()
	await _frames(2)
	var resummoned := 0
	for c in zone.get_children():
		if c is EnemyBug and c.is_alive():
			resummoned += 1
	_check(resummoned >= 1, "boss re-summons after its bugs were killed (%d)" % resummoned)
	for i in 300:
		if boss.state == BossMech.State.CHARGE:
			break
		await get_tree().physics_frame
	boss.interrupt(1.2)
	_check(boss.state == BossMech.State.STAGGER, "BREAK staggers the boss mid-charge")
	await _frames(60)
	var hp0 := boss.hp
	boss.take_damage(5)
	_check(boss.hp == hp0 - 5 and hud._boss_ratio < 1.0, "boss takes damage, HUD bar drops")
	boss.take_damage(9999)
	await _frames(2)
	_check(Engine.time_scale < 1.0 and boss.state == BossMech.State.DYING, "boss death enters slow motion (time_scale %.2f)" % Engine.time_scale)
	var big_shake := 0.0
	for i in 600:
		await get_tree().physics_frame
		big_shake = maxf(big_shake, cam.trauma)
		if _mission:
			break
	_check(big_shake >= 0.8, "boss explosions: big shake (%.2f)" % big_shake)
	_check(_mission, "Game.mission_complete fires after the explosion chain")
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored")
	_check(boss.anim.animation == &"wreck", "boss left as a smoking wreck")
	_check(zone.state == CombatZone.State.CLEARED and not cam.is_locked(), "arena cleared, camera unlocked")
	await _frames(2)
	_check(hud.is_mission_complete_showing(), "HUD shows MISSION COMPLETE!")
	var bugs_left := 0
	for c in zone.get_children():
		if c is EnemyBug and c.is_alive():
			bugs_left += 1
	_check(bugs_left == 0, "summoned bugs die with the boss")


# --- Helpers -------------------------------------------------------------------

func _find_callout(scale_px: int) -> bool:
	for c in proj.get_children():
		if c is FloatingText and is_equal_approx(c.scale.x, scale_px) and not c.is_queued_for_deletion():
			return true
	return false


func _count_explosions() -> int:
	var n := 0
	for c in proj.get_children():
		if c is OneShotFx and c.sprite_frames == OneShotFx.EXPLOSION:
			n += 1
	return n


func _spawn_dummy(at: Vector2, fire_interval: float) -> Node:
	var d := level.get_node(^"Dummies/Dummy1").duplicate()
	d.set_script(DUMMY_SCRIPT)
	d.respawn = false
	d.fire_interval = fire_interval
	d.visible = true
	d.get_node(^"CollisionShape2D").disabled = false
	level.get_node(^"Dummies").add_child(d)
	d.global_position = at
	return d


func _spawn_turret(at: Vector2) -> EnemyTurret:
	var t: EnemyTurret = TURRET.instantiate()
	t.fire_interval = 99.0
	t.first_shot_delay = 99.0
	proj.add_child(t)
	t.global_position = at
	return t


func _clear_enemy_bullets() -> void:
	for b in get_tree().get_nodes_in_group(&"enemy_bullet"):
		b.queue_free()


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
