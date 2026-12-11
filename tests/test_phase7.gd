extends Node
## Headless test for the v4 upgrade:
##  1 arcade announcer voices (.ogg files + every trigger + big HUD callout)
##  2 three acts (banner, background cross-fade, red-alert siren)
##  3 off-screen rule (player shots vanish off camera, enemies immune until on screen)
##  4 Firewall Trooper shield  5 Parachute Bug  6 chain-explosion barrels  7 knife = 3x AI energy
##  8 denser waves  9 HUD / menu redesign smoke  10 BGM set
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase7.tscn

const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const TROOPER := preload("res://scenes/enemies/enemy_trooper.tscn")
const PARA := preload("res://scenes/enemies/enemy_para.tscn")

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
	_test_voice_files()
	await _test_voice_triggers()
	await _test_acts()
	await _test_offscreen()
	await _test_trooper()
	await _test_para()
	await _test_barrels()
	await _test_knife_energy()
	await _test_density()
	await _test_ui()
	_test_bgm()
	await _test_mission_voice()
	Game.route_hook = Callable()
	Game.reset()
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.stop_all_loops()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures else 0)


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
	player.collision_layer = 0
	player.last_stand_used = true
	_routes.clear()


# --- 1. Announcer -----------------------------------------------------------------------

func _test_voice_files() -> void:
	print("-- announcer voice files")
	var ok := 0
	for key: StringName in AudioManager.VOICE_LINES:
		var path := "res://assets/audio/sfx/%s.ogg" % key
		var s := load(path) as AudioStream if ResourceLoader.exists(path) else null
		var len := s.get_length() if s else 0.0
		if s is AudioStreamOggVorbis and len > 0.8 and len < 3.5:
			ok += 1
		else:
			print("    bad voice file %s (%.2f s)" % [path, len])
	_check(AudioManager.VOICE_LINES.size() == 12, "12 announcer voice interfaces are registered")
	_check(ok == 12, "all 12 recordings load as Ogg Vorbis (%d)" % ok)
	_check(AudioManager.get_sfx_stream(&"shield_ding") != null, "metal ting SFX for shield deflects")


func _expect_voice(key: StringName, callout: String, label: String) -> void:
	_check(AudioManager.last_voice == key and hud.is_callout_showing() and hud.get_callout_text() == callout,
		"%s -> %s + big callout \"%s\" (%s / %s)" % [label, key, callout, AudioManager.last_voice, hud.get_callout_text()])
	AudioManager.last_voice = &""


func _test_voice_triggers() -> void:
	print("-- announcer triggers")
	await _fresh_level(true)
	for e: Array in [[&"for", &"vo_for", "FOR LOOP MACHINE GUN!"], [&"nest", &"vo_nest", "NESTED SHOTGUN!"],
			[&"while", &"vo_while", "WHILE TRUE LASER!"]]:
		var pk := Pickup.from_reward(e[0])
		proj.add_child(pk)
		player.collect(pk)
		pk.queue_free()
		await _frames(2)
		_expect_voice(e[1], e[2], "%s pickup" % e[0])
	player.buffs.apply(&"java")
	await _frames(2)
	_expect_voice(&"vo_java", "JAVA GARBAGE COLLECTION!", "Java pickup")
	player.board_tank()
	await _frames(2)
	_expect_voice(&"vo_python", "IMPORT PYTHON TANK!", "Python pickup")
	player.drone.energy = AIDrone.MAX_ENERGY
	_check(player.drone.try_overdrive(), "E with a full bar starts the overdrive")
	await _frames(2)
	_expect_voice(&"vo_vibe_coding", "VIBE CODING!", "E overdrive")
	await _fresh_level()
	var pow: Node = level.get_node(^"Pows").get_child(0)
	pow._start_badge()
	await _frames(2)
	_expect_voice(&"vo_clock_out", "CLOCKING OUT!", "POW rescued")
	# Zone 1 clear -> FUEL THE JET!
	var z1 := level.get_node(^"Zone1") as CombatZone
	_teleport(Vector2(z1.trigger_x + 20, 310))
	await _frames(5)
	for e in z1.get_enemies():
		(e as EnemyBase).die()
	await _frames(4)
	_check(z1.state == CombatZone.State.CLEARED, "zone 1 cleared")
	_expect_voice(&"vo_ftj", "FUEL THE JET!", "FTJ zone clear")


# --- 2. Acts ------------------------------------------------------------------------------

func _test_acts() -> void:
	print("-- three acts")
	await _fresh_level(true)
	var acts: ActDirector = level.acts
	var sky := level.get_node(^"SkyLayer/Sky") as TextureRect
	_check(acts.act == 0 and hud.is_act_banner_showing() and hud.get_act_text() == "ACT 1 // SUNSET STREET", "start: %s" % hud.get_act_text())
	_check(sky.texture.resource_path.ends_with("sky.png") and not acts.is_siren_on(), "ACT 1 warm sunset, no siren")
	await _frames(int(HudConst.ACT_TIME * 60) + 10)
	_check(not hud.is_act_banner_showing(), "banner slides away after a few seconds")
	_teleport(Vector2(3100, 310))
	await _frames(3)
	_check(acts.act == 1 and hud.get_act_text() == "ACT 2 // NIGHT SKYWAY", "x 3100: %s" % hud.get_act_text())
	var next := level.get_node(^"SkyLayer/SkyNext") as TextureRect
	await _frames(30)
	_check(next.modulate.a > 0.05 and next.modulate.a < 0.95, "sky cross-fades (%.2f)" % next.modulate.a)
	await _frames(int(ActDirector.FADE_TIME * 60) + 10)
	_check(sky.texture.resource_path.ends_with("sky_1.png") and (level.get_node(^"FarCity/Sprite2D") as Sprite2D).texture.resource_path.ends_with("far_city_1.png"),
		"ACT 2 neon night sky + skyline (%s)" % sky.texture.resource_path.get_file())
	var tint := (level.get_node(^"ActTint") as CanvasModulate).color
	_check(tint.b > tint.r, "deep blue-purple world tint (%s)" % tint)
	_teleport(Vector2(5900, 310))
	await _frames(int(ActDirector.FADE_TIME * 60) + 20)
	_check(acts.act == 2 and hud.get_act_text() == "ACT 3 // RED ALERT CORE" and acts.is_siren_on(), "ACT 3 red alert + siren")
	_check(sky.texture.resource_path.ends_with("sky_2.png"), "ACT 3 red alert sky")
	_check(ActDirector.act_for_x(2999) == 0 and ActDirector.act_for_x(3000) == 1 and ActDirector.act_for_x(5850) == 2, "act lines at x 3000 / 5850")


# --- 3. Off-screen rule -----------------------------------------------------------------------

func _test_offscreen() -> void:
	print("-- off-screen rule")
	await _fresh_level(true)
	for n in level.get_tree().get_nodes_in_group(&"explosive"):
		n.queue_free()
	_teleport(Vector2(200, 310))
	player.facing = 1
	await _frames(3)
	var right := cam.view_rect().end.x
	await _tap(&"shoot")
	var max_x := 0.0
	var alive_frames := 0
	for i in 90:
		await get_tree().physics_frame
		for c in proj.get_children():
			if c is Bullet and not c.is_queued_for_deletion():
				max_x = maxf(max_x, c.global_position.x)
				alive_frames += 1
	_check(alive_frames > 0 and max_x <= right + Bullet.OFFSCREEN_MARGIN + 16.0, "player shot vanishes at the screen edge (max x %.0f, edge %.0f)" % [max_x, right])
	var bug: EnemyBug = BUG.instantiate()
	bug.alert_time = 0.0
	proj.add_child(bug)
	bug.global_position = Vector2(right + 120, 310)
	bug.set_physics_process(false)
	await _frames(2)
	var hp0 := bug.hp
	_check(not bug.can_be_hit() and not bug.take_damage(2) and bug.hp == hp0, "enemy off screen can't be damaged")
	bug.global_position = Vector2(right - 100, 310)
	await _frames(1)
	_check(bug.can_be_hit() and bug.take_damage(1) and bug.hp == hp0 - 1, "...once on screen it can")
	bug.queue_free()
	# Laser stops at the screen edge.
	player.weapons.equip(load("res://resources/weapons/while.tres"))
	Input.action_press(&"shoot")
	await _frames(6)
	var beam: LaserBeam = player.weapons.beam
	var beam_end := beam.end_point.x
	Input.action_release(&"shoot")
	await _frames(2)
	_check(beam_end <= right + 1.0, "WHILE laser is clipped at the screen edge (%.0f <= %.0f)" % [beam_end, right])


# --- 4. Firewall Trooper ----------------------------------------------------------------------

func _spawn_trooper(x: float) -> EnemyShield:
	var t: EnemyShield = TROOPER.instantiate()
	t.alert_time = 0.0
	t.first_shot_delay = 99.0
	proj.add_child(t)
	t.global_position = Vector2(x, 310)
	t.set_active(true)
	return t


func _test_trooper() -> void:
	print("-- Firewall Trooper")
	await _fresh_level(true)
	for n in level.get_tree().get_nodes_in_group(&"explosive"):
		n.queue_free()
	_teleport(Vector2(200, 310))
	player.facing = 1
	var t := _spawn_trooper(420)
	await _frames(20)
	t.set_physics_process(false)
	_check(t.facing == -1 and t.is_shielded(), "trooper faces the hero with its shield up")
	var hp0 := t.hp
	for i in 3:
		await _tap(&"shoot")
		await _frames(16)
	_check(t.hp == hp0 and t.deflects >= 2, "frontal pistol shots are deflected (%d deflects, hp %d)" % [t.deflects, t.hp])
	_check(not t.try_deflect(Vector2.DOWN, t.get_aim_point()) and not t.try_deflect(Vector2.LEFT, t.get_aim_point()) and t.try_deflect(Vector2.RIGHT, t.get_aim_point()),
		"shots from above / behind get through, from the front they don't")
	# Shoot it in the back.
	_teleport(Vector2(560, 310))
	player.facing = -1
	await _frames(3)
	await _tap(&"shoot")
	await _frames(20)
	_check(t.hp < hp0, "a shot in the back hurts (%d -> %d)" % [hp0, t.hp])
	# Knife breaks the shield.
	t.take_melee(1, player.global_position)
	_check(not t.is_shielded() and t.state == EnemyShield.State.EXPOSED, "the knife breaks the shield")
	t.queue_free()
	var t2 := _spawn_trooper(420)
	await _frames(5)
	t2.interrupt(1.0)
	_check(not t2.is_shielded(), "a BREAK blast stun knocks the shield away")
	t2.queue_free()
	await _frames(2)


# --- 5. Parachute Bug ----------------------------------------------------------------------------

func _test_para() -> void:
	print("-- Parachute Bug")
	await _fresh_level(true)
	_teleport(Vector2(200, 310))
	var p: EnemyPara = PARA.instantiate()
	p.drop_delay = 0.2
	proj.add_child(p)
	p.global_position = Vector2(380, EnemyPara.START_Y)
	p.set_active(true)
	await _frames(2)
	_check(p.is_dropping() and p.global_position.y < 0.0 and not p.take_damage(1), "starts above the screen, can't be hit yet")
	await _frames(90)
	var y1 := p.global_position.y
	_check(p.visible and y1 > EnemyPara.START_Y + 20.0 and p.is_dropping(), "floats down under its canopy (y %.0f)" % y1)
	var landed := false
	for i in 60 * 8:
		await get_tree().physics_frame
		if p.landed:
			landed = true
			break
	_check(landed and not p.is_dropping() and p.get_node_or_null(^"Canopy") == null, "lands, drops the canopy and becomes a crawler")
	p.queue_free()


# --- 6. Barrels ---------------------------------------------------------------------------------

func _test_barrels() -> void:
	print("-- chain-explosion barrels")
	await _fresh_level(true)
	for n in level.get_tree().get_nodes_in_group(&"explosive"):
		n.queue_free()
	_teleport(Vector2(150, 310))
	await _frames(2)
	var barrels: Array[ExplosiveBarrel] = []
	for i in 3:
		var b := ExplosiveBarrel.new()
		b.style = i % 2
		level.get_node(^"World").add_child(b)
		b.global_position = Vector2(360 + i * 70, 310)
		barrels.append(b)
	var bug: EnemyBug = BUG.instantiate()
	bug.alert_time = 0.0
	proj.add_child(bug)
	bug.global_position = Vector2(560, 310)
	bug.set_physics_process(false)
	await _frames(3)
	var bug_hp := bug.hp
	var hits := [0]
	bug.hp_changed.connect(func(_h: int, _m: int) -> void: hits[0] += 1)
	barrels[0].take_damage(barrels[0].hp)
	_check(barrels[0].armed, "shot barrel lights its fuse")
	await _frames(60)
	var gone := 0
	for b in barrels:
		if not is_instance_valid(b):
			gone += 1
	_check(gone == 3, "chain reaction: all 3 barrels blew up (%d)" % gone)
	_check(not is_instance_valid(bug) or hits[0] > 0 or bug.hp < bug_hp, "the blast hits the Bug next to the last barrel")
	var level_props := level.get_tree().get_nodes_in_group(&"explosive")
	_check(level_props.is_empty(), "test cleaned up")
	await _fresh_level()
	var drums := 0
	var servers := 0
	for n in level.get_tree().get_nodes_in_group(&"explosive"):
		var b := n as ExplosiveBarrel
		if b.style == 0 and b.global_position.x < 3000:
			drums += 1
		elif b.style == 1 and b.global_position.x >= 5850:
			servers += 1
	_check(drums >= 6 and servers >= 8, "ACT 1 oil drums (%d), ACT 3 overheated servers (%d)" % [drums, servers])


# --- 7. Knife energy ---------------------------------------------------------------------------

func _test_knife_energy() -> void:
	print("-- knife kill = 3x AI energy")
	await _fresh_level(true)
	for n in level.get_tree().get_nodes_in_group(&"explosive"):
		n.queue_free()
	_teleport(Vector2(200, 310))
	player.facing = 1
	var d := player.drone
	var gain := d.energy_per_kill * d.energy_gain
	# Shot kill.
	d.energy = 0.0
	var b1: EnemyBug = BUG.instantiate()
	b1.alert_time = 0.0
	proj.add_child(b1)
	b1.global_position = Vector2(420, 310)
	b1.set_physics_process(false)
	await _frames(2)
	b1.hp = 1
	b1.take_damage(1)
	var shot_energy := d.energy
	await _frames(2)
	# Knife kill.
	d.energy = 0.0
	var b2: EnemyBug = BUG.instantiate()
	b2.alert_time = 0.0
	proj.add_child(b2)
	b2.global_position = player.global_position + Vector2(34, 0)
	b2.set_physics_process(false)
	await _frames(3)
	b2.hp = 1
	await _tap(&"shoot")
	await _frames(3)
	var knife_energy := d.energy
	_check(not is_instance_valid(b2) or not b2.is_alive(), "the knife killed the Bug")
	var shot_kill := shot_energy - d.energy_per_hit * 1 * d.energy_gain
	var knife_kill := knife_energy - d.energy_per_hit * mini(player.melee_damage, 3) * d.energy_gain
	_check(is_equal_approx(shot_kill, gain) and is_equal_approx(knife_kill, gain * 3.0), "knife kill pays 3x kill energy (shot kill %.1f, knife kill %.1f)" % [shot_kill, knife_kill])
	_check(not Game.melee_strike, "melee flag resets after the swing")


# --- 8. Denser waves ------------------------------------------------------------------------

func _test_density() -> void:
	print("-- enemy density")
	await _fresh_level()
	var total := 0
	var troopers := 0
	var paras := 0
	for z in get_tree().get_nodes_in_group(&"combat_zone"):
		for e in (z as CombatZone).get_enemies():
			total += 1
			if e is EnemyShield:
				troopers += 1
			if e is EnemyPara:
				paras += 1
	_check(total >= 65, "%d enemies in the 7 combat zones" % total)
	_check(troopers >= 5 and paras >= 12, "%d Firewall Troopers + %d Parachute Bugs" % [troopers, paras])
	var z3 := level.get_node(^"Zone3")
	_check(_count(z3, "EnemyShield") >= 2 and _count(z3, "EnemyPara") >= 3, "ACT 2 zone mixes troopers and paratroopers")
	var sky_platforms := 0
	for b in level.get_node(^"World").get_children():
		if String(b.name).begins_with("SkyW"):
			sky_platforms += 1
	_check(sky_platforms >= 5, "ACT 2 elevated skyway platforms (%d)" % sky_platforms)


# --- 9. UI --------------------------------------------------------------------------------

func _test_ui() -> void:
	print("-- HUD / menu redesign")
	await _fresh_level(true)
	_check(hud.get_node_or_null(^"Root/Fx") != null and (hud.get_node(^"Root/Score") as PixelLabel).pixel_scale == 2, "HUD: fx layer + big score digits")
	_check(hud.get_node(^"Root/Score").text == "0000000" and hud.get_node(^"Root/BombValue").text == "10" and hud.get_node(^"Root/WeaponName").text == "PISTOL", "HUD values readable at a glance")
	_check(hud.get_node_or_null(^"Root/ArmsLabel") == null, "clutter removed (labels drawn into the panels)")
	var vibe_scale := 0
	Game.announce(&"vo_vibe_coding", PixelFont.Style.CYAN)
	vibe_scale = hud._callout_label.pixel_scale
	Game.announce(&"vo_nest")
	_check(vibe_scale == 4 and hud._callout_label.pixel_scale == 3, "VIBE CODING! callout is the biggest (4x vs 3x)")
	_check(hud._callout_label.custom_minimum_size.x <= 640.0, "callouts fit the screen")
	Game.announce(&"vo_java")
	_check(hud._callout_label.custom_minimum_size.x <= 640.0, "JAVA GARBAGE COLLECTION! fits (%d px)" % hud._callout_label.custom_minimum_size.x)
	level.pause_menu.open()
	await _frames(3)
	_check(level.pause_menu.is_open, "pause dialog opens")
	level.pause_menu.close()
	await _frames(2)
	for path in [Game.SCENE_MENU, Game.SCENE_CHAR_SELECT]:
		var s: Node = load(path).instantiate()
		add_child(s)
		await _frames(3)
		_check(is_instance_valid(s), "%s draws with the new panels" % path.get_file())
		s.queue_free()
		await _frames(1)
	Game.last_result = {"cleared": false, "missions": 1, "base_score": 1200, "bonuses": [], "score": 1200, "time": 60.0, "agent": "cloud", "rank": "BRONZE"}
	var go: Node = load(Game.SCENE_GAME_OVER).instantiate()
	add_child(go)
	await _frames(3)
	_check(is_instance_valid(go), "result screen draws with the new panels")
	go.queue_free()
	await _frames(1)


func _test_bgm() -> void:
	print("-- BGM set")
	var n := 0
	for k in [&"menu", &"char_select", &"stage", &"boss", &"victory"]:
		if ResourceLoader.exists("res://assets/audio/bgm/%s.ogg" % k):
			n += 1
	_check(n == 5, "5 BGM tracks present (%d)" % n)


func _test_mission_voice() -> void:
	print("-- MISSION COMPLETE! voice")
	await _fresh_level(true)
	level.advance_time = 0.2
	Game.mission_complete.emit()
	await _frames(2)
	_check(AudioManager.last_voice == &"vo_mission_complete", "boss down -> MISSION COMPLETE! voice")
	for i in 60 * 5:
		await get_tree().physics_frame
		if not _routes.is_empty():
			break
	_check(_routes == [Game.SCENE_LEVEL], "then on to the next mission")


# --- Helpers -------------------------------------------------------------------------

class HudConst:
	const ACT_TIME := 3.2


func _count(n: Node, cls: String) -> int:
	var c := 0
	for e in n.find_children("*", "", true, false):
		if e.get_script() and e.get_script().get_global_name() == cls:
			c += 1
	return c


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
