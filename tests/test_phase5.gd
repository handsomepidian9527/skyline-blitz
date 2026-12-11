extends Node
## Headless test for the 7 "classic arcade" upgrades:
##  1 Q = BREAK bomb with glitch fx   2 K pause menu   3 WHILE as a pure ammo count
##  4 slower pace, "!" alert, hitstop, debris   5 Py-Slug tank   6 POW engineers + loot
##  7 endless missions (themes, scaling, carry-over)
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase5.tscn

const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const TURRET := preload("res://scenes/enemies/enemy_turret.tscn")
const POW := preload("res://scenes/pickups/pow_engineer.tscn")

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
	Leaderboard.use_path("user://test_leaderboard5.json")

	await _fresh_level()
	await _test_bomb_keys_and_fx()
	await _test_pause()
	await _fresh_level()
	await _test_while_ammo()
	await _test_pace()
	await _test_alert_and_hitstop()
	await _test_debris()
	await _test_tank()
	await _test_pow_flow()
	await _test_rewards()
	await _test_missions()

	Game.route_hook = Callable()
	Game.reset()
	Leaderboard.use_path(Leaderboard.DEFAULT_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_leaderboard5.json"))
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


func _fresh_level(mission := 1, carry := {}) -> void:
	if is_instance_valid(level):
		get_tree().paused = false
		level.queue_free()
		await _frames(2)
	Game.reset()
	Game.in_run = mission > 1
	Game.mission = mission
	Game.carry = carry
	level = (load(Game.SCENE_LEVEL) as PackedScene).instantiate()
	add_child(level)
	await _frames(3)
	player = level.get_node(^"Player")
	cam = level.get_node(^"Camera")
	hud = level.get_node(^"HUD")
	proj = level.get_node(^"Projectiles")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	player.set_invulnerable(9999.0)
	_routes.clear()


# --- 1. Q = BREAK bomb + glitch fx --------------------------------------------------

func _test_bomb_keys_and_fx() -> void:
	print("-- Q = BREAK bomb")
	_check(_action_has_key(&"grenade", KEY_Q) and not _action_has_key(&"grenade", KEY_K), "grenade action is on Q (not K)")
	_check(_action_has_key(&"pause", KEY_K), "pause action is on K")
	var g0 := player.grenades
	await _press_key(KEY_Q)
	_check(player.grenades == g0 - 1, "pressing Q throws a bomb (%d -> %d)" % [g0, player.grenades])
	var bombs := get_tree().get_nodes_in_group(&"grenade")
	_check(bombs.size() == 1, "the bomb is in flight")
	if bombs.is_empty():
		return
	var bomb: Grenade = bombs[0]
	var tex_w: int = bomb.TEX.get_width() / 2
	_check(tex_w >= 24, "bomb sprite is big (%d px wide, was 12)" % tex_w)
	_check(bomb.get_child_count() >= 4, "glow halo + RGB-split ghosts + sprite (%d children)" % bomb.get_child_count())
	await _frames(8)
	var dots := 0
	for c in proj.get_children():
		if c is GlitchDot:
			dots += 1
	_check(dots >= 6, "electronic glitch trail follows it (%d dots)" % dots)
	# Detonate away from the player and inspect the effect package.
	for c in proj.get_children():
		if c is GlitchDot:
			c.queue_free()
	await _frames(2)
	bomb.global_position = Vector2(600, 270)
	bomb.explode()
	var ring := 0
	var text := 0
	var words := 0
	for c in proj.get_children():
		if c is BreakFx:
			ring += 1
		elif c is BreakFx.BreakText:
			text += 1
		elif c is BreakFx.KeywordParticle:
			words += 1
	_check(ring == 1, "glitch shockwave ring spawns")
	var placed := true
	for c in proj.get_children():
		if (c is BreakFx or (c is OneShotFx and c.sprite_frames == OneShotFx.EXPLOSION)) and c.global_position.distance_to(Vector2(600, 250)) > 60.0:
			placed = false
			print("    misplaced fx at ", c.global_position)
	_check(placed, "fireball + glitch ring appear where the bomb went off (not at the world origin)")
	_check(text == 1, "huge BREAK! word spawns")
	_check(words >= 8, "keyword particles (CONTINUE; RETURN; ...) fly out (%d)" % words)
	_check(Game.is_hitstop(), "bomb blast triggers hitstop")
	await _frames(1)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not Game.is_hitstop() and is_equal_approx(Engine.time_scale, 1.0), "hitstop lasts only a few frames")
	var smoke := _count_fx(OneShotFx.SMOKE)
	var scraps := _count_scrap()
	_check(smoke >= 3, "thick smoke puffs (%d)" % smoke)
	_check(scraps >= 6, "flying scrap parts (%d)" % scraps)
	var shot := BreakFx.BreakText.new()
	_check(shot.LIFE_T > 0.5, "BREAK! stays readable for %.2f s" % shot.LIFE_T)
	shot.free()
	await _frames(70)


# --- 2. K pause menu ---------------------------------------------------------------

func _test_pause() -> void:
	print("-- K pause menu")
	var pause: PauseMenu = level.pause_menu
	_check(pause != null and not pause.is_open and not get_tree().paused, "game starts unpaused")
	await _press_key(KEY_K)
	_check(pause.is_open and get_tree().paused, "K pauses (tree.paused = true)")
	var texts := pause.get_texts()
	_check(texts.has("PAUSED") and texts.has("[K] RESUME") and texts.has("[R] RESTART") and texts.has("[ESC] MAIN MENU"), "pause box shows %s" % str(texts))
	var x0 := player.global_position.x
	var t0 := Game.run_time
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	_check(is_equal_approx(player.global_position.x, x0) and is_equal_approx(Game.run_time, t0), "the world is frozen while paused")
	await _press_key(KEY_K)
	_check(not pause.is_open and not get_tree().paused, "K again resumes instantly")
	await _frames(2)
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	_check(player.global_position.x > x0 + 10.0, "movement works after resuming")
	# R and Esc work only from the pause box.
	await _press_key(KEY_K)
	_routes.clear()
	await _press_key(KEY_R)
	_check(_routes == [Game.SCENE_LEVEL] and not Game.in_run, "[R] restarts the run")
	pause.is_open = true
	_routes.clear()
	await _press_key(KEY_ESCAPE)
	_check(_routes == [Game.SCENE_MENU], "[ESC] returns to the main menu")
	get_tree().paused = false
	pause.close()
	pause.is_open = false
	_routes.clear()
	await _press_key(KEY_ESCAPE)
	_check(_routes.is_empty(), "Esc does nothing while not paused")


# --- 3. WHILE = pure ammo count ----------------------------------------------------

func _test_while_ammo() -> void:
	print("-- WHILE ammo")
	var w := load("res://resources/weapons/while.tres") as WeaponData
	_check(w.max_ammo == 100, "WHILE is worth 100 laser rounds")
	_teleport(Vector2(300, 310))
	await _frames(3)
	player.weapons.equip(w)
	player.facing = 1
	await _frames(3)
	_check(player.weapons.ammo == 100 and hud.get_node(^"Root/ArmsValue").text == "100", "HUD ARMS shows 100")
	Input.action_press(&"shoot")
	await _frames(60)
	Input.action_release(&"shoot")
	await _frames(2)
	var used := 100 - player.weapons.ammo
	_check(used >= 8 and used <= 16, "holding fire spends rounds (%d in 1 s)" % used)
	var left := player.weapons.ammo
	_check(not player.weapons.beam.active, "beam stops on release")
	await _frames(360)
	_check(player.weapons.ammo == left, "no timer: %d rounds kept after 6 s of not firing" % left)
	player.weapons.ammo = 2
	Input.action_press(&"shoot")
	await _frames(40)
	Input.action_release(&"shoot")
	await _frames(2)
	_check(player.weapons.current.id == &"pistol", "empty WHILE falls back to the pistol")
	player.weapons.equip(player.weapons.default_weapon)


# --- 4. Pace, "!" alert, hitstop, debris ---------------------------------------------

func _test_pace() -> void:
	print("-- slower pace")
	_check(is_equal_approx(player.run_speed, 145.0), "hero run speed 145 (was 175, -17%)")
	var bug: EnemyBug = BUG.instantiate()
	_check(is_equal_approx(bug.charge_speed, 205.0) and is_equal_approx(bug.crawl_speed, 58.0), "Bug charge 205 / crawl 58 (was 250 / 70, -18%)")
	bug.free()
	var t: EnemyTurret = TURRET.instantiate()
	_check(is_equal_approx(t.bullet_speed, 112.0), "turret bullet 112 px/s (was 140, -20%)")
	t.free()
	var tex := load("res://assets/sprites/fx/enemy_bullet.png") as Texture2D
	_check(tex.get_width() >= 20, "enemy bullet sprite %d px (was 14)" % tex.get_width())
	var b := EnemyBullet.fire(proj, Vector2(900, 100), Vector2.RIGHT)
	var shape := (b.get_child(0) as CollisionShape2D).shape as CircleShape2D
	_check(is_equal_approx(b.speed, 120.0) and shape.radius >= 7.0, "default enemy bullet: 120 px/s, radius %.0f" % shape.radius)
	b.queue_free()


func _test_alert_and_hitstop() -> void:
	print("-- '!' alert + hitstop")
	_teleport(Vector2(120, 310))
	await _frames(3)
	var bug: EnemyBug = BUG.instantiate()
	proj.add_child(bug)
	bug.global_position = Vector2(420, 310)
	await _frames(3)
	_check(bug.is_alerting() and is_instance_valid(bug._alert_mark), "enemy shows a '!' when it first notices you")
	var x0 := bug.global_position.x
	await _frames(14)
	_check(is_equal_approx(bug.global_position.x, x0) and absf(bug.velocity.x) < 1.0, "frozen in surprise during the 0.35 s wind-up")
	await _frames(22)
	_check(not bug.is_alerting() and not is_instance_valid(bug._alert_mark), "'!' disappears after ~0.35 s")
	await _frames(20)
	_check(bug.global_position.x < x0 - 3.0, "then it crawls / charges at you")
	bug.queue_free()
	# Turret waits for the alert before firing.
	var tur: EnemyTurret = TURRET.instantiate()
	tur.first_shot_delay = 0.1
	proj.add_child(tur)
	tur.global_position = Vector2(520, 310)  # clear of the cover crate between us
	await _frames(14)
	_check(get_tree().get_nodes_in_group(&"enemy_bullet").is_empty() and tur.is_alerting(), "turret does not fire during its '!'")
	await _frames(40)
	_check(not get_tree().get_nodes_in_group(&"enemy_bullet").is_empty(), "...and fires right after")
	tur.queue_free()
	for e in get_tree().get_nodes_in_group(&"enemy_bullet"):
		e.queue_free()
	# Hitstop on knife hit and on kill.
	_teleport(Vector2(2000, 310))
	await _frames(3)
	player.facing = 1
	var victim: EnemyBug = BUG.instantiate()
	victim.alert_time = 0.0
	proj.add_child(victim)
	victim.global_position = Vector2(2040, 310)
	await _frames(2)
	var targets := player._melee_targets()
	_check(targets.has(victim), "knife box reaches the bug")
	player._do_melee(targets)
	_check(Game.is_hitstop() and Engine.time_scale < 0.1, "knife hit freezes the game for a moment")
	for i in 4:
		await get_tree().process_frame
	_check(not Game.is_hitstop() and is_equal_approx(Engine.time_scale, 1.0), "...and time resumes")
	victim.take_damage(999)
	_check(Game.is_hitstop(), "kill triggers hitstop too")
	for i in 4:
		await get_tree().process_frame


func _test_debris() -> void:
	print("-- thick smoke + parts")
	for c in proj.get_children():
		if c is OneShotFx or c is ShellCasing:
			c.queue_free()
	await _frames(2)
	var victim: EnemyBug = BUG.instantiate()
	victim.alert_time = 0.0
	proj.add_child(victim)
	victim.global_position = Vector2(2100, 310)
	await _frames(2)
	victim.take_damage(999)
	await _frames(2)
	_check(proj.get_node_or_null(^"DeathFlyout") != null, "enemy is thrown before the explosion")
	await _frames(24)
	_check(_count_fx(OneShotFx.SMOKE) >= 2, "enemy death leaves smoke (%d puffs)" % _count_fx(OneShotFx.SMOKE))
	_check(_count_scrap() >= 5, "enemy death throws scrap parts (%d)" % _count_scrap())
	_check(_count_fx(OneShotFx.EXPLOSION) >= 1, "plus the fireball")


# --- 5. Py-Slug tank ---------------------------------------------------------------

func _test_tank() -> void:
	print("-- Py-Slug tank")
	await _fresh_level()
	var hp0 := player.health
	var for_w := load("res://resources/weapons/for.tres") as WeaponData
	player.weapons.equip(for_w)
	player.weapons.ammo = 120
	player.board_tank()
	await _frames(3)
	_check(player.in_tank and player.tank_hp == 3 and hud._in_tank and hud._tank_hp == 3, "boards the tank: 3 pips on the HUD")
	var body := (player.body_shape.shape as RectangleShape2D).size
	_check(body.x >= 60.0 and body.y >= 55.0, "bigger hitbox (%s)" % str(body))
	_check(player.tank_sprite.sprite_frames.has_animation(&"move") and player.cannon_sprite.visible, "tank has tread animation + separate turret")
	_check(player.weapons.scaled_damage(1.0) == 2, "high-power cannon: 2 damage per shot")
	# Heavier handling.
	_teleport(Vector2(300, 310))
	await _frames(5)
	Input.action_press(&"move_down")
	await _frames(3)
	_check(player.tank_crouched and is_equal_approx((player.body_shape.shape as RectangleShape2D).size.y, 48.0) and is_equal_approx(player.tank_sprite.position.y, -34.0), "tank suspension crouches the visual and hitbox")
	var crouch_bullet := EnemyBullet.fire(proj, player.global_position + Vector2(-100, -57), Vector2.RIGHT, 300.0)
	await _frames(45)
	_check(is_instance_valid(crouch_bullet) and not crouch_bullet.is_queued_for_deletion(), "crouched tank avoids a horizontal enemy bullet")
	if is_instance_valid(crouch_bullet):
		crouch_bullet.queue_free()
	Input.action_release(&"move_down")
	await _frames(3)
	_check(not player.tank_crouched and is_equal_approx((player.body_shape.shape as RectangleShape2D).size.y, 60.0), "tank suspension restores the hitbox")
	var standing_bullet := EnemyBullet.fire(proj, player.global_position + Vector2(-100, -57), Vector2.RIGHT, 300.0)
	await _frames(45)
	_check(not is_instance_valid(standing_bullet), "same enemy bullet hits the standing tank")
	_check(is_equal_approx(Player.TANK_JUMP, 0.88), "tank jump uses the higher 0.88 factor")
	Input.action_press(&"move_right")
	await _frames(40)
	var vx := player.velocity.x
	_check(absf(vx - 145.0 * 0.85) < 3.0, "tank speed %.0f (hero 145)" % vx)
	_check(player.tank_sprite.animation == &"move", "treads animate while driving")
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	await _frames(20)
	_check(absf(player.cannon_angle + PI / 2.0) < 0.02 and player.cannon_frame() == 12, "turret swings up on W (frame %d)" % player.cannon_frame())
	var mz := player.muzzle.position
	_check(mz.y < -80.0, "muzzle follows the cannon (%s)" % str(mz))
	Input.action_release(&"move_up")
	await _frames(40)
	# Weapon crates picked while mounted wait in the pocket.
	var pk := Pickup.from_reward(&"nest")
	player.collect(pk)
	pk.free()
	_check(player.weapons.current.id == &"tank_gun", "weapon pickups don't replace the tank cannon")
	# Jump is a low hop.
	var y0 := player.global_position.y
	Input.action_press(&"jump")
	await _frames(14)
	var rise := y0 - player.global_position.y
	Input.action_release(&"jump")
	_check(rise > 30.0 and rise < 110.0, "tank jump rises above the old low hop (%.0f px)" % rise)
	await _frames(60)
	# Destroy it: EJECT.
	for expected in [2, 1]:
		player.set("_invuln", 0.0)
		player.take_damage(1)
		_check(player.tank_hp == expected and player.in_tank and player.health == hp0, "hit -> tank HP %d" % expected)
	player.set("_invuln", 0.0)
	var explosions0 := _count_fx(OneShotFx.EXPLOSION)
	player.take_damage(1)
	_check(not player.in_tank and player.is_invulnerable(), "EJECT with invulnerability")
	_check(_count_fx(OneShotFx.EXPLOSION) > explosions0, "tank blows up")
	_check(player.weapons.current.id == &"nest" and player.weapons.ammo == 20, "pocketed NEST pickup is equipped on foot")
	await _frames(30)
	_check(not hud._in_tank and player.health == hp0, "HUD tank bar gone, hero health untouched")
	_check(not player.tank_sprite.visible and player.sprite.visible, "hero sprite back")
	var stuck := (player.body_shape.shape as RectangleShape2D).size.y
	_check(stuck > 70.0, "normal hitbox restored (%.0f)" % stuck)


# --- 6. POW engineers ----------------------------------------------------------------

func _test_pow_flow() -> void:
	print("-- POW engineer")
	await _fresh_level()
	for n in ["Supplies", "Pows", "Scouts"]:
		level.get_node(NodePath(n)).queue_free()
	await _frames(2)
	_teleport(Vector2(600, 310))
	await _frames(5)
	var pow: PowEngineer = POW.instantiate()
	pow.reward = &"coffee"
	proj.add_child(pow)
	pow.global_position = Vector2(760, 310)
	await _frames(3)
	_check(pow.is_tied() and not pow.is_in_group(&"enemy"), "tied up by the Bug worms, not counted as an enemy")
	_check(pow.collision_layer == Layers.ENEMY, "shootable")
	pow.take_damage(1)
	_check(pow.is_tied() and pow.rope_hp == 1, "first hit weakens the rope")
	pow.take_damage(1)
	_check(pow.state == PowEngineer.State.LANDED, "second hit snaps it")
	await get_tree().process_frame
	_check(pow.state != PowEngineer.State.TIED, "rope no longer drawn once snapped")
	await _frames(26)
	_check(pow.state == PowEngineer.State.BADGE and pow.sprite.animation == &"badge", "holds up his ID badge")
	_check(_has_text_sprite("CLOCK OUT!"), "CLOCK OUT! cheer")
	await _frames(75)
	var pks := get_tree().get_nodes_in_group(&"pickup")
	_check(pks.size() == 1 and (pks[0] as Pickup).kind == Pickup.Kind.SCORE, "drops his loot (score item)")
	_check(pow.state == PowEngineer.State.RUN and pow.sprite.animation == &"run", "runs off happily")
	var x0 := pow.global_position.x
	await _frames(20)
	_check(pow.global_position.x > x0 + 40.0, "running right")
	for pk in pks:
		pk.queue_free()
	# Hanging POW falls first; pistol bullets also break the rope.
	var hang: PowEngineer = POW.instantiate()
	hang.reward = &"energy"
	hang.hanging = true
	proj.add_child(hang)
	hang.global_position = Vector2(560, 262)
	await _frames(3)
	player.facing = 1
	_teleport(Vector2(380, 250))
	player.global_position = Vector2(380, 310)
	await _frames(10)
	_check(hang.is_tied() and hang.sprite.animation == &"hang", "hangs from the screen top")
	await _tap(&"shoot")
	await _frames(20)
	await _tap(&"shoot")
	await _frames(12)
	_check(hang.state in [PowEngineer.State.FALL, PowEngineer.State.LANDED, PowEngineer.State.BADGE], "two pistol shots cut the rope (%s)" % str(hang.state))
	await _frames(70)
	_check(absf(hang.global_position.y - 310.0) < 3.0 or hang.state >= PowEngineer.State.BADGE, "he drops to the ground")
	await _frames(80)
	var heal_pk := false
	for pk in get_tree().get_nodes_in_group(&"pickup"):
		if (pk as Pickup).kind == Pickup.Kind.HEAL:
			heal_pk = true
	_check(heal_pk, "energy drink dropped")
	for pk in get_tree().get_nodes_in_group(&"pickup"):
		pk.queue_free()


func _test_rewards() -> void:
	print("-- loot table")
	await _fresh_level()
	player.set("_invuln", 0.0)
	var checks := {
		&"for": Pickup.Kind.WEAPON, &"nest": Pickup.Kind.WEAPON, &"while": Pickup.Kind.WEAPON,
		&"bomb": Pickup.Kind.BOMBS, &"python": Pickup.Kind.POWERUP, &"java": Pickup.Kind.POWERUP,
		&"kotlin": Pickup.Kind.POWERUP, &"energy": Pickup.Kind.HEAL, &"coffee": Pickup.Kind.SCORE,
		&"donut": Pickup.Kind.SCORE, &"duck": Pickup.Kind.SCORE, &"snack": Pickup.Kind.SCORE,
	}
	var ok := true
	for id: StringName in checks:
		var pk := Pickup.from_reward(id)
		if pk.kind != checks[id]:
			ok = false
			print("    wrong kind for ", id)
		pk.free()
	_check(ok, "all 12 reward ids map to the right pickup kind")
	var seen := {}
	for i in 300:
		var pk := Pickup.from_reward(&"random")
		seen[pk.get_icon_id()] = true
		pk.free()
	_check(seen.size() >= 10, "random loot covers %d different items" % seen.size())
	var s0 := Game.score
	for pair: Array in [[&"coffee", 500], [&"donut", 800], [&"duck", 1000], [&"snack", 1500]]:
		var pk := Pickup.from_reward(pair[0])
		var before := Game.score
		player.collect(pk)
		_check(Game.score - before == pair[1], "%s = +%d points" % [pair[0], pair[1]])
		pk.free()
	_check(Game.score - s0 == 3800, "score items add up")
	player.health = 3
	var hp := Pickup.from_reward(&"energy")
	player.collect(hp)
	hp.free()
	_check(player.health == 4, "energy drink restores 1 life (3 -> 4)")
	var before := Game.score
	player.health = player.max_health
	hp = Pickup.from_reward(&"energy")
	player.collect(hp)
	hp.free()
	_check(player.health == player.max_health and Game.score - before == 300, "at full life it gives +300 instead")
	var pyk := Pickup.from_reward(&"python")
	player.collect(pyk)
	pyk.free()
	_check(player.in_tank, "Python loot puts you in the Py-Slug")
	var tex_ok := true
	for id in [&"energy", &"coffee", &"donut", &"duck", &"snack"]:
		if not Pickup.TEXTURES.has(id):
			tex_ok = false
	_check(tex_ok, "every new item has an icon")


# --- 7. Endless missions ------------------------------------------------------------

func _test_missions() -> void:
	print("-- endless missions")
	await _fresh_level()
	var sky1 := (level.get_node(^"SkyLayer/Sky") as TextureRect).texture.resource_path
	_check(sky1.ends_with("sky.png"), "mission 1: sunset (%s)" % sky1.get_file())
	_check(is_equal_approx(Game.total_multiplier(), 1.0), "mission 1 score x1")
	var z1 := level.get_node(^"Zone1") as CombatZone
	var bugs1 := _count_type(z1, "EnemyBug")
	var bug_hp1: int = (z1.get_node(^"Bug1") as EnemyBase).max_hp
	var boss_hp1: int = (level.get_node(^"BossZone/Boss") as EnemyBase).max_hp
	# Mission 2 with carried-over gear.
	var carry := {"health": 3, "grenades": 12, "weapon": "res://resources/weapons/for.tres", "ammo": 77}
	await _fresh_level(2, carry)
	var sky2 := (level.get_node(^"SkyLayer/Sky") as TextureRect).texture.resource_path
	# v4: the look follows the 3 acts, so every mission starts in ACT 1 // SUNSET STREET.
	_check(sky2.ends_with("sky.png") and level.acts.act == 0, "mission 2 starts in ACT 1 sunset (%s)" % sky2.get_file())
	_check((level.get_node(^"FarCity/Sprite2D") as Sprite2D).texture.resource_path.ends_with("far_city.png"), "...with the sunset skyline layers")
	_check(is_equal_approx(Game.total_multiplier(), 1.5) and Game.add_score(100) == 150, "mission 2 score x1.5 (100 -> 150)")
	_check(hud._mission_tag.text == "MISSION 2" and hud.is_banner_showing() and hud._banner_label.text == "MISSION 2 START!", "HUD: MISSION 2 tag + MISSION 2 START! banner")
	z1 = level.get_node(^"Zone1") as CombatZone
	_check((z1.get_node(^"Bug1") as EnemyBase).max_hp == int(ceil(bug_hp1 * 1.2)), "Bug HP x1.2 (%d)" % (z1.get_node(^"Bug1") as EnemyBase).max_hp)
	_check(_count_type(z1, "EnemyBug") == bugs1 + 1, "one extra Bug per zone (%d -> %d)" % [bugs1, _count_type(z1, "EnemyBug")])
	_check((level.get_node(^"BossZone/Boss") as EnemyBase).max_hp == int(ceil(boss_hp1 * 1.2)), "boss HP x1.2")
	_check(Game.enemy_bullet_speed_scale > 1.0, "enemy bullets slightly faster (x%.2f)" % Game.enemy_bullet_speed_scale)
	_check(player.health == 5 and player.grenades == 12, "life %d (3 + 2 heal) and %d bombs carried over" % [player.health, player.grenades])
	_check(player.weapons.current.id == &"for" and player.weapons.ammo == 77, "weapon + ammo carried over (%s %d)" % [player.weapons.current.id, player.weapons.ammo])
	# Mission 3: red alert; mission 4 wraps to sunset.
	await _fresh_level(3)
	level.acts.enter_act(2, false)
	_check((level.get_node(^"SkyLayer/Sky") as TextureRect).texture.resource_path.ends_with("sky_2.png"), "ACT 3: red alert sky")
	_check(is_equal_approx(Game.total_multiplier(), 2.0), "mission 3 score x2")
	var siren := false
	for c in level.get_children():
		if c is CanvasLayer and c.layer == 9:
			siren = level.acts.is_siren_on()
	_check(siren, "red-alert siren overlay")
	_check(_count_type(level.get_node(^"Zone1"), "EnemyBug") == bugs1 + 2, "two extra Bugs per zone in mission 3")
	await _fresh_level(4)
	_check((level.get_node(^"SkyLayer/Sky") as TextureRect).texture.resource_path.ends_with("sky.png"), "mission 4 starts at the sunset look again")
	_check(is_equal_approx(Game.total_multiplier(), 2.5), "...but with score x2.5")
	# Boss down -> summary -> next mission, without leaving the run.
	await _fresh_level(1)
	level.advance_time = 6.0
	Game.add_score(1000)
	var s0 := Game.score
	Game.mission_complete.emit()
	await _frames(5)
	_check(Game.missions_cleared == 1 and Game.score > s0 and not level.pause_menu.enabled, "mission bonus applied (+%d)" % (Game.score - s0))
	await get_tree().create_timer(2.6, true, false, true).timeout
	for i in 90:
		if hud.is_next_prompt_showing():
			break
		await get_tree().physics_frame
	_check(hud.is_next_prompt_showing() and hud._mission_sub.text.begins_with("BONUS +"), "summary: %s" % hud._mission_sub.text)
	_check(_routes.is_empty(), "the run is not over")
	await _press_key(KEY_SPACE)
	await _frames(4)
	_check(_routes == [Game.SCENE_LEVEL] and Game.mission == 2 and Game.in_run, "Space starts MISSION 2 immediately")
	_check(Game.carry.get("health", 0) == 5, "state captured for the next mission")
	# Death ends the endless run.
	await _fresh_level(2, carry)
	player.last_stand_used = true
	player.set("_invuln", 0.0)
	player.take_damage(99)
	for i in 200:
		await get_tree().physics_frame
		if not _routes.is_empty():
			break
	_check(_routes == [Game.SCENE_GAME_OVER] and Game.last_result["missions"] == 0 and not Game.in_run, "only death leads to the result screen")


# --- Helpers -------------------------------------------------------------------------

func _action_has_key(action: StringName, code: Key) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == code:
			return true
	return false


func _count_fx(frames: SpriteFrames) -> int:
	var n := 0
	for c in proj.get_children():
		if c is OneShotFx and c.sprite_frames == frames and not c.is_queued_for_deletion():
			n += 1
	return n


func _count_scrap() -> int:
	var n := 0
	for c in proj.get_children():
		if c is ShellCasing and c.custom_texture == Explosion.SCRAP:
			n += 1
	return n


func _count_type(root: Node, cls: String) -> int:
	var n := 0
	for c in root.get_children():
		var s: Script = c.get_script()
		if s and s.get_global_name() == cls:
			n += 1
	return n


func _has_text_sprite(text: String) -> bool:
	var want := PixelFont.render(text, PixelFont.Style.GOLD).get_size()
	for c in proj.get_children():
		if c is FloatingText and c.texture.get_size() == Vector2(want):
			return true
	return false


func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	cam.snap_to_target()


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
