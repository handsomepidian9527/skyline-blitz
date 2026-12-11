extends Node
## Headless test for the final polish pass:
##  1 leaner loot + the tank can be hurt    2 Py-Slug 8-way Vulcan turret + Q main cannon
##  3 Burnout Zombie (toxic fog + once-per-mission last stand, coffee beam, PTO cure)
##  4 pickup callouts + code-styled bullets  5 fair boss lanes (crouch / jump, verified by sim)
##  6 Bugs hop cover, standing shots connect, cover breakable   7 pistol cadence
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase6.tscn

const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const TURRET := preload("res://scenes/enemies/enemy_turret.tscn")
const FOG := preload("res://scenes/enemies/enemy_fog.tscn")
const BOSS := preload("res://scenes/enemies/boss_mech.tscn")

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

	await _fresh_level()
	_test_loot_density()
	await _test_tank_takes_damage()
	await _test_tank_turret()
	await _test_tank_cannon()
	await _test_zombie_toxic()
	await _test_zombie_last_stand()
	await _test_zombie_powers()
	await _test_callouts()
	_test_code_bullets()
	await _test_boss_lanes()
	await _test_bug_cover()
	await _test_standing_shots()
	await _test_pistol_cadence()

	Game.route_hook = Callable()
	Game.reset()
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


## Fresh copy of the real stage; `strip` removes loot / POWs / scouts so tests are isolated.
func _fresh_level(strip := false) -> void:
	if is_instance_valid(level):
		get_tree().paused = false
		level.queue_free()
		await _frames(2)
	Game.reset()
	level = (load(Game.SCENE_LEVEL) as PackedScene).instantiate()
	add_child(level)
	if strip:
		for n in ["Supplies", "Pows", "Scouts"]:
			level.get_node(NodePath(n)).queue_free()
	await _frames(3)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	player.set_invulnerable(9999.0)
	_routes.clear()


# --- 1. Loot density / tank vulnerability ------------------------------------------

func _test_loot_density() -> void:
	print("-- leaner loot")
	var crates := level.get_node(^"Supplies").get_child_count()
	var pows := level.get_node(^"Pows").get_child_count()
	_check(crates <= int(28 * 0.6) and pows <= int(16 * 0.6), "crates %d (v2 28) and POWs %d (v2 16): 40-50%% fewer" % [crates, pows])
	var tanks := 0
	for c in level.get_node(^"Supplies").get_children() + level.get_node(^"Pows").get_children():
		if c.reward == &"python":
			tanks += 1
	_check(tanks == 1, "exactly one Python tank in the mission")
	var python_drops := 0
	for i in 2000:
		var pk := Pickup.from_reward(&"random")
		if pk.kind == Pickup.Kind.POWERUP and pk.powerup_id == &"python":
			python_drops += 1
		pk.free()
	_check(python_drops == 0, "random crates never add a second tank (0 / 2000 rolls)")


func _test_tank_takes_damage() -> void:
	print("-- tank is not invincible")
	await _fresh_level(true)
	_teleport(Vector2(400, 310))
	player.set("_invuln", 0.0)
	player.board_tank()
	await _frames(45)  # boarding grace
	var hp0 := player.tank_hp
	var bug: EnemyBug = BUG.instantiate()
	bug.alert_time = 0.0
	proj.add_child(bug)
	bug.global_position = Vector2(470, 310)
	var hit := false
	for i in 120:
		await get_tree().physics_frame
		if player.tank_hp < hp0:
			hit = true
			break
	_check(hit, "Bug contact damages the tank (%d -> %d)" % [hp0, player.tank_hp])
	bug.queue_free()
	await _frames(50)
	var hp1 := player.tank_hp
	EnemyBullet.fire(proj, player.global_position + Vector2(140, -30), Vector2.LEFT, 200.0)
	await _frames(60)
	_check(player.tank_hp == hp1 - 1, "enemy bullets damage the tank (%d -> %d)" % [hp1, player.tank_hp])
	await _frames(50)
	player.board_tank()  # repair to 3 so the next hit can't eject
	await _frames(45)
	var hp2 := player.tank_hp
	ToxicBlob.spit(proj, player.global_position + Vector2(90, -40), Vector2(-160, 0))
	await _frames(40)
	_check(player.in_tank and not player.is_zombie and player.tank_hp == hp2 - 1, "toxic fog only scratches the tank: no zombie inside it (%d -> %d)" % [hp2, player.tank_hp])


# --- 2. 8-way turret --------------------------------------------------------------

func _test_tank_turret() -> void:
	print("-- Py-Slug 8-way turret")
	await _fresh_level(true)
	_teleport(Vector2(400, 310))
	player.board_tank()
	await _frames(5)
	_check(not player.auto_aim, "no auto-aim / through-wall lock-on any more")
	var t: EnemyTurret = TURRET.instantiate()
	t.first_shot_delay = 99.0
	proj.add_child(t)
	t.global_position = Vector2(560, 235)
	await _frames(5)
	_check(player.aim_target == null, "nearby enemy is not auto-targeted")
	t.queue_free()
	# Each 8-way input ends at the matching angle (D = forward, W = up, A = back ...).
	var cases := [
		[[&"move_right"], 0.0, "forward"], [[&"move_up", &"move_right"], -PI / 4.0, "up-forward"],
		[[&"move_up"], -PI / 2.0, "up"], [[&"move_up", &"move_left"], -PI * 0.75, "up-back"],
		[[&"move_left"], PI, "back"], [[&"move_down", &"move_left"], PI * 0.75, "down-back"],
		[[&"move_down"], PI / 2.0, "down"], [[&"move_down", &"move_right"], PI / 4.0, "down-forward"],
	]
	var all_ok := true
	for c: Array in cases:
		for a: StringName in c[0]:
			Input.action_press(a)
		await _frames(40)
		for a: StringName in c[0]:
			Input.action_release(a)
		var err := absf(angle_difference(player.cannon_angle, c[1]))
		if err > 0.02:
			all_ok = false
			print("    %s: angle %.2f (want %.2f)" % [c[2], player.cannon_angle, c[1]])
		_teleport(Vector2(400, 310))
	_check(all_ok, "all 8 directions reachable (fwd, up-fwd, up, up-back, back, down-back, down, down-fwd)")
	# Smooth swing: from forward to back takes several frames, not one.
	player.cannon_angle = 0.0
	Input.action_press(&"move_left")
	await _frames(3)
	var mid := player.cannon_angle
	await _frames(30)
	Input.action_release(&"move_left")
	_check(absf(mid) > 0.2 and absf(mid) < 2.8, "turret swings smoothly (%.2f rad after 3 frames)" % mid)
	_check(player.cannon_sprite.frame == 8, "rear-facing frame shown (frame %d)" % player.cannon_sprite.frame)
	# Shots follow the barrel.
	_teleport(Vector2(400, 310))
	player.cannon_angle = -PI / 4.0
	await _frames(2)
	_clear_proj()
	await _tap(&"shoot")
	await _frames(1)
	var b := _first_bullet()
	_check(b != null and b.direction.distance_to(Vector2.from_angle(-PI / 4.0)) < 0.05, "bullet flies along the turret (up-forward)")
	var mz := player.muzzle.position
	var expect := player.cannon_pivot() + Vector2.from_angle(-PI / 4.0) * TankArt.CANNON_LEN
	_check(mz.distance_to(expect) < 0.5, "muzzle sits at the barrel tip")


func _test_tank_cannon() -> void:
	print("-- tank main cannon (Q)")
	_teleport(Vector2(400, 310))
	player.cannon_angle = 0.0
	await _frames(2)
	var tgt: EnemyTurret = TURRET.instantiate()
	tgt.first_shot_delay = 99.0
	tgt.max_hp = 30
	proj.add_child(tgt)
	tgt.global_position = Vector2(700, 310)
	await _frames(25)
	var g0 := player.grenades
	await _tap(&"grenade")
	await _frames(2)
	_check(player.grenades == g0 - 1, "Q in the tank costs one BOMB (%d -> %d)" % [g0, player.grenades])
	_check(get_tree().get_nodes_in_group(&"tank_shell").size() == 1 and get_tree().get_nodes_in_group(&"grenade").is_empty(), "fires a cannon shell, not a hand grenade")
	var arc_y := INF
	for i in 120:
		await get_tree().physics_frame
		var shells := get_tree().get_nodes_in_group(&"tank_shell")
		if shells.is_empty():
			break
		arc_y = minf(arc_y, (shells[0] as Node2D).global_position.y)
	_check(arc_y < player.global_position.y - 60.0, "parabolic arc (peak %.0f px above the feet)" % (player.global_position.y - arc_y))
	await _frames(3)
	_check(tgt.hp <= 30 - TankShell.DAMAGE, "heavy blast damage (%d)" % (30 - tgt.hp))
	tgt.queue_free()
	player.set("_invuln", 0.0)
	for i in 3:
		player.set("_invuln", 0.0)
		player.take_damage(1)
	_check(not player.in_tank and player.is_invulnerable(), "3 hits still EJECT with invulnerability")
	await _frames(100)


# --- 3. Burnout Zombie -------------------------------------------------------------

func _test_zombie_toxic() -> void:
	print("-- zombie trigger 1: Overtime Fog Monster")
	await _fresh_level(true)
	_teleport(Vector2(300, 310))
	player.set("_invuln", 0.0)
	player.collision_layer = Layers.PLAYER
	var fog: EnemyFog = FOG.instantiate()
	fog.first_spit = 0.2
	proj.add_child(fog)
	fog.global_position = Vector2(560, 310)
	await _frames(3)
	_check(fog.is_in_group(&"enemy") and fog.is_alerting(), "fog monster joins the fight with a '!'")
	var spat := false
	var blob_y := INF
	var infected := false
	for i in 300:
		await get_tree().physics_frame
		var blobs := get_tree().get_nodes_in_group(&"toxic")
		if not blobs.is_empty():
			spat = true
			blob_y = minf(blob_y, (blobs[0] as Node2D).global_position.y)
		if player.is_zombie:
			infected = true
			break
	_check(spat and blob_y < 260.0, "spits an arcing toxic glob (peak y %.0f)" % blob_y)
	_check(infected, "glob hit turns the hero into a Burnout Zombie")
	_check(player.zombie_hp == 3 and hud.is_zombie_bar_showing(), "3-segment ZOMBIE bar on the HUD")
	var mat := player.sprite.material as ShaderMaterial
	_check(bool(mat.get_shader_parameter(&"zombie")), "zombie look on (green skin, eye bags shader)")
	_check(_has_callout("OVERTIME!"), "OVERTIME! callout")
	var h := player.health
	_check(h > 0 and not player.last_stand_used, "infection keeps normal life and the last stand")
	# Slow, swaying walk.
	await _frames(100)
	_teleport(Vector2(200, 310))
	fog.queue_free()
	for b in get_tree().get_nodes_in_group(&"toxic"):
		b.queue_free()
	Input.action_press(&"move_right")
	await _frames(30)
	var vx := player.velocity.x
	Input.action_release(&"move_right")
	_check(absf(vx - player.run_speed * Player.ZOMBIE_SPEED) < 3.0, "zombie walks slower (%.0f vs %.0f)" % [vx, player.run_speed])
	_check(absf(player.sprite.rotation) > 0.0, "shambling sway")
	# Already a zombie: more fog does nothing.
	player.set("_invuln", 0.0)
	_check(not player.infect() and player.zombie_hp == 3, "a zombie can't be infected again")


func _test_zombie_last_stand() -> void:
	print("-- zombie trigger 2: last stand (once per mission)")
	await _fresh_level(true)
	player.collision_layer = Layers.PLAYER
	player.set("_invuln", 0.0)
	player.take_damage(99)
	_check(player.is_zombie and not player.is_dead and player.last_stand_used, "life 0 -> BURNOUT! zombie instead of game over")
	_check(_has_callout("BURNOUT!"), "BURNOUT! callout")
	for i in 2:
		player.set("_invuln", 0.0)
		player.take_damage(1)
	_check(player.zombie_hp == 1 and not player.is_dead, "zombie bar takes the hits (1 left)")
	# PTO cure, then die for real: no second last stand in the same mission.
	var pto := Pickup.from_reward(&"pto")
	_check(player.collect(pto), "PTO form is collected")
	pto.free()
	_check(not player.is_zombie and player.health == 3 and not hud.is_zombie_bar_showing(), "cured: human again with 3 life")
	_check(_has_callout("PTO APPROVED!"), "PTO APPROVED! callout")
	for i in 3:
		player.set("_invuln", 0.0)
		player.take_damage(1)
	_check(player.is_dead and not player.is_zombie, "second death in the mission is final")
	# Next mission gets its own last stand.
	await _fresh_level(true)
	_check(not player.last_stand_used, "a new mission restores the last stand")


func _test_zombie_powers() -> void:
	print("-- zombie powers")
	await _fresh_level(true)
	_teleport(Vector2(200, 310))
	player.facing = 1
	player.become_zombie("TEST")
	await _frames(5)
	var targets: Array[EnemyTurret] = []
	for x in [360, 470, 560]:
		var t: EnemyTurret = TURRET.instantiate()
		t.first_shot_delay = 99.0
		t.max_hp = 20
		proj.add_child(t)
		t.global_position = Vector2(x, 310)
		targets.append(t)
	await _frames(25)
	var g0 := player.grenades
	await _tap(&"grenade")
	await _frames(1)
	_check(player.grenades == g0 - 1, "zombie Q costs one BOMB")
	var beam: ZombieBeam = null
	for c in player.get_children():
		if c is ZombieBeam:
			beam = c
	_check(beam != null and get_tree().get_nodes_in_group(&"grenade").is_empty(), "zombie Q = coffee + bug-garbage beam instead of a bomb")
	_check(_has_callout("BLEEARGH!"), "vomit callout")
	var x0 := player.global_position.x
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	_check(absf(player.global_position.x - x0) < 1.0, "hero is rooted while vomiting")
	await _frames(50)
	var melted := 0
	for t in targets:
		if not is_instance_valid(t) or t.hp <= 0:
			melted += 1
	_check(melted == 3, "beam melts every enemy in front (%d / 3, 20 HP each)" % melted)
	# Zombies can't drive.
	var tank := Pickup.from_reward(&"python")
	_check(not player.collect(tank) and not player.in_tank, "zombies can't drive: the tank stays on the ground")
	tank.free()
	# JVM shield blocks infection.
	player.cure()
	player.set_shield(1)
	player.set("_invuln", 0.0)
	player.infect()
	_check(not player.is_zombie and player.shield == 0, "JVM shield absorbs a toxic glob")


# --- 4. Callouts + code bullets -----------------------------------------------------

func _test_callouts() -> void:
	print("-- pickup callouts")
	await _fresh_level(true)
	_teleport(Vector2(300, 310))
	var cases := [[&"for", "FOR: LOOP RAPID FIRE"], [&"nest", "NEST: SPLIT SHOT"], [&"while", "WHILE(TRUE): BEAM"], [&"kotlin", "KOTLIN TURBO (X2)"]]
	for c: Array in cases:
		_clear_texts()
		var pk := Pickup.from_reward(c[0])
		player.collect(pk)
		pk.free()
		await _frames(1)
		_check(_has_callout(c[1]), "%s -> %s" % [c[0], c[1]])
	_clear_texts()
	var j := Pickup.from_reward(&"java")
	player.collect(j)
	j.free()
	var bar := false
	for c in player.get_children():
		if c is LoadingBar:
			bar = true
	await _frames(70)
	_check(bar and _has_callout("JVM ARMOR"), "java -> LOADING DEPENDENCIES... -> JVM ARMOR")
	_clear_texts()
	var py := Pickup.from_reward(&"python")
	player.collect(py)
	py.free()
	await _frames(1)
	_check(_has_callout("import tank"), "python -> import tank")
	var tex := PixelFont.render("import tank", PixelFont.Style.GOLD)
	_check(tex.get_width() < PixelFont.render("IMPORT TANK", PixelFont.Style.GOLD).get_width() + 1 and PixelFont.GLYPHS.has("i"), "lowercase code glyphs exist")


func _test_code_bullets() -> void:
	print("-- code-styled bullets")
	var fb: Bullet = (load("res://scenes/projectiles/for_bullet.tscn") as PackedScene).instantiate()
	_check(fb.code_tag == "i++", "FOR bullets carry an i++ trail")
	fb.free()
	var ns: Bullet = (load("res://scenes/projectiles/nest_shell.tscn") as PackedScene).instantiate()
	_check(ns.code_tag == "{}", "NEST shell carries { }")
	ns.free()
	var w := load("res://resources/weapons/for.tres") as WeaponData
	_check(w.projectile_scene.resource_path.ends_with("for_bullet.tscn"), "FOR fires the code bullet")
	var beam := LaserBeam.new()
	add_child(beam)
	_check(beam._tag_tex != null and beam._tag_tex.get_width() > 40, "WHILE beam has while(true) stripes")
	beam.queue_free()


# --- 5. Boss lanes ------------------------------------------------------------------

func _spawn_boss() -> BossMech:
	await _fresh_level(true)
	var boss: BossMech = BOSS.instantiate()
	proj.add_child(boss)
	boss.global_position = Vector2(760, 310)
	await _frames(2)
	boss.set_active(true)
	return boss


func _test_boss_lanes() -> void:
	print("-- boss: fair lanes")
	var boss := await _spawn_boss()
	_teleport(Vector2(280, 310))
	player.set_invulnerable(9999.0)
	var volleys := {}  # lane -> Array of orbs
	var labels := {}
	var order: Array[StringName] = []
	for i in 1500:
		await get_tree().physics_frame
		if is_instance_valid(boss._warning):
			labels[boss.lane] = boss._warning.label
		for o in get_tree().get_nodes_in_group(&"boss_orb"):
			var lane: StringName = o.get_meta(&"lane")
			if not volleys.has(lane):
				volleys[lane] = []
				order.append(lane)
			if not (volleys[lane] as Array).has(o):
				(volleys[lane] as Array).append(o)
		if volleys.size() >= 2 and boss.state == BossMech.State.SUMMON:
			break
	_check(order.size() >= 2 and order[0] == &"high" and order[1] == &"low", "alternates HIGH then LOW lanes (%s)" % str(order))
	_check(labels.get(&"high", "") == "DUCK!" and labels.get(&"low", "") == "JUMP!", "each lane is telegraphed (DUCK! / JUMP!)")
	for lane: StringName in volleys:
		var orbs: Array = []
		for orb in volleys[lane] as Array:
			if is_instance_valid(orb):
				orbs.append(orb)
		_check(orbs.size() >= 4 and orbs.size() <= 5 or (volleys[lane] as Array).size() >= 4, "%s volley: 4-5 orbs" % lane)
		if orbs.size() >= 2:
			var r: float = (orbs[0] as EnemyBullet).get_radius()
			var spd: float = (orbs[0] as EnemyBullet).current_speed()
			_check(r >= 10.0 and spd <= 152.0, "%s orbs are big (r %.1f) and slow (%.0f px/s)" % [lane, r, spd])
	# Geometry: high lane misses a crouching hero and hits a standing one; low lane is jumpable.
	var high_top := boss.high_lane + 7.0 * boss.orb_scale
	var high_bottom := boss.high_lane - 7.0 * boss.orb_scale
	var low_top := boss.low_lane + 7.0 * boss.orb_scale
	_check(high_bottom > Player.CROUCH_HEIGHT + 2.0 and high_bottom < 78.0, "HIGH lane: %.1f px clearance over a crouch, hits standing" % (high_bottom - Player.CROUCH_HEIGHT))
	_check(low_top < 40.0, "LOW lane tops out at %.0f px (jump apex ~108)" % low_top)
	var gap_px := boss.low_gap * boss.orb_speed()
	_check(gap_px >= 130.0, "LOW orbs spaced %.0f px apart (room to land between)" % gap_px)
	boss.queue_free()
	await _sim_volley(&"high", "crouch")
	await _sim_volley(&"high", "stand")
	await _sim_volley(&"low", "jump")
	await _sim_volley(&"low", "stand")


## Fires one full volley at a real hero and counts hits. Dodge strategies: crouch / jump / stand.
func _sim_volley(lane: StringName, how: String) -> void:
	var boss := await _spawn_boss()
	await _frames(1)
	boss.state = BossMech.State.IDLE  # skip the stomp-in, take control of the attack loop
	boss.global_position.x = 760.0
	boss.visible = true
	boss.set_physics_process(false)
	_teleport(Vector2(380, 310))
	player.collision_layer = Layers.PLAYER
	player.set("_invuln", 0.0)
	player.invuln_time = 0.0  # count every hit
	player.facing = -1
	boss.lane = lane
	var hits := [0]
	player.hurt.connect(func(_a: int) -> void: hits[0] += 1)
	var count := boss.orbs_per_volley
	var gap := boss.high_gap if lane == &"high" else boss.low_gap
	var t := 0.0
	var fired := 0
	if how == "crouch":
		Input.action_press(&"move_down")
	for i in int((count * gap + 4.5) * 60.0):
		if fired < count and t >= fired * gap:
			boss._fire_orb()
			fired += 1
		t += 1.0 / 60.0
		if how == "jump":
			var near := false
			for o in get_tree().get_nodes_in_group(&"boss_orb"):
				var dx := (o as Node2D).global_position.x - player.global_position.x
				if dx > 0.0 and dx < 78.0:
					near = true
			if near and player.is_on_floor():
				Input.action_press(&"jump")
			elif player.velocity.y > 0.0:
				Input.action_release(&"jump")
		player.health = player.max_health
		player.set("_invuln", 0.0)
		await get_tree().physics_frame
	for a in [&"move_down", &"jump"]:
		Input.action_release(a)
	var want_zero := how != "stand"
	if want_zero:
		_check(hits[0] == 0, "%s lane: %s dodges all %d orbs (hits %d)" % [lane, how, count, hits[0]])
	else:
		_check(hits[0] >= 1, "%s lane: standing still gets hit (%d) - the dodge matters" % [lane, hits[0]])
	boss.queue_free()
	player.invuln_time = 1.5


# --- 6. Bugs vs cover --------------------------------------------------------------

func _test_bug_cover() -> void:
	print("-- Bug crawler vs cover")
	await _fresh_level(true)
	_teleport(Vector2(200, 310))
	var cover := BreakableCover.new()
	cover.size = Vector2(64, 32)
	cover.position = Vector2(420, 278)
	level.get_node(^"World").add_child(cover)
	var bug: EnemyBug = BUG.instantiate()
	bug.alert_time = 0.0
	proj.add_child(bug)
	bug.global_position = Vector2(560, 310)
	var crossed := false
	for i in 400:
		await get_tree().physics_frame
		if bug.global_position.x < 400.0:
			crossed = true
			break
	_check(crossed and bug.hops >= 1, "Bug hops over the cover crate (%d hops, x %.0f)" % [bug.hops, bug.global_position.x])
	bug.queue_free()
	# Every low cover in the stage is breakable and below the standing shot line.
	var covers := get_tree().get_nodes_in_group(&"cover")
	var ok := covers.size() >= 6
	var shot_line := -HeroArt.muzzle_point(&"pistol", &"fwd", false).y
	for c in covers:
		if not c.has_method("take_damage") or (c as BreakableCover).size.y >= shot_line - 6.0:
			ok = false
	_check(ok, "%d covers: all breakable and lower than the %.0f px shot line" % [covers.size(), shot_line])
	# A crouch shot smashes cover (clear ground, away from the stage's own crates).
	cover.queue_free()
	cover = BreakableCover.new()
	cover.size = Vector2(64, 32)
	cover.position = Vector2(1100, 278)
	level.get_node(^"World").add_child(cover)
	_teleport(Vector2(1000, 310))
	player.facing = 1
	Input.action_press(&"move_down")
	await _frames(5)
	for i in 8:
		await _tap(&"shoot")
		await _frames(14)
	Input.action_release(&"move_down")
	await _frames(20)
	_check(not is_instance_valid(cover) or cover.is_queued_for_deletion(), "crouch shots smash the cover")


func _test_standing_shots() -> void:
	print("-- standing shots hit ground enemies")
	await _fresh_level(true)
	_teleport(Vector2(200, 310))
	player.facing = 1
	for scene in [BUG, TURRET]:
		var e: EnemyBase = scene.instantiate()
		e.alert_time = 0.0
		e.set("first_shot_delay", 99.0)
		proj.add_child(e)
		e.global_position = Vector2(420, 310)
		e.set_physics_process(false)  # stand still
		await _frames(25)
		var hp0 := e.hp
		await _tap(&"shoot")
		await _frames(25)
		_check(e.hp < hp0, "standing pistol shot hits the %s (%d -> %d)" % [e.get_script().get_global_name(), hp0, e.hp])
		e.queue_free()
		await _frames(2)


# --- 7. Pistol cadence ---------------------------------------------------------------

func _test_pistol_cadence() -> void:
	print("-- pistol cadence")
	await _fresh_level(true)
	_teleport(Vector2(300, 310))
	player.facing = -1
	var shots := [0]
	player.weapons.fired.connect(func(_w: WeaponData) -> void: shots[0] += 1)
	Input.action_press(&"shoot")
	await _frames(120)
	Input.action_release(&"shoot")
	var held: float = shots[0] / 2.0
	_check(held >= 4.0 and held <= 5.0, "holding fire: %.1f shots/s (4-5)" % held)
	await _frames(30)
	shots[0] = 0
	for i in 40:
		Input.action_press(&"shoot")
		await get_tree().physics_frame
		Input.action_release(&"shoot")
		await get_tree().physics_frame
		await get_tree().physics_frame
	var mashed: float = shots[0] / 2.0
	_check(mashed <= 5.6, "button mashing can't exceed ~5 shots/s (%.1f)" % mashed)
	player.weapons.equip(load("res://resources/weapons/for.tres"))
	shots[0] = 0
	Input.action_press(&"shoot")
	await _frames(120)
	Input.action_release(&"shoot")
	_check(shots[0] / 2.0 >= held * 2.5, "FOR fires %.0fx faster than the pistol" % (shots[0] / 2.0 / held))


# --- Helpers -------------------------------------------------------------------------

func _has_callout(text: String) -> bool:
	for c in get_tree().get_nodes_in_group(&"floating_text"):
		if (c as FloatingText).text == text and not c.is_queued_for_deletion():
			return true
	return false


func _clear_texts() -> void:
	for c in get_tree().get_nodes_in_group(&"floating_text"):
		c.remove_from_group(&"floating_text")
		c.queue_free()


func _first_bullet() -> Bullet:
	for c in proj.get_children():
		if c is Bullet and not c.is_queued_for_deletion():
			return c
	return null


func _clear_proj() -> void:
	for c in proj.get_children():
		if c is Bullet or c is EnemyBullet:
			c.queue_free()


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
