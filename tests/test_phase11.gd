extends Node
## Headless tests for the boss armor motion pass (BossRig) + HIT COMBO position:
##  1 LEGACY MAINFRAME MECH: upper / lower cut, breathing, stomp walk + dust, charge lean +
##    glow, recoil + guide beam (lanes unchanged), overheat core glow / arcs / smoke
##  2 DEPLOY SERVER TANK: engine shudder, suspension squash, tread scroll, recoil rear-up and
##    slam-back overshoot, charge nose-dip + exhaust smoke
##  3 CLOUD CARRIER: jet flames, slow float, speed tilt, gatling shudder + falling casings
##  4 HIT COMBO sits below the ACT banner
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase11.tscn

const LEVEL := preload("res://scenes/levels/game_level.tscn")

var _failures := 0
var level: Node2D
var player: Player
var cam: ScrollCamera
var hud: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	await _fresh_level()
	await _test_mech()
	await _dispose_level()
	await _fresh_level()
	await _test_tank()
	await _dispose_level()
	await _fresh_level()
	await _test_carrier()
	_test_combo_position()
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


func _lock(zone: CombatZone) -> void:
	cam._x = zone.lock_center_x
	cam._apply()


# --- 1. Mech -------------------------------------------------------------------------------

func _test_mech() -> void:
	print("-- LEGACY MAINFRAME MECH armor motion")
	var zone := level.get_node(^"BossZone") as CombatZone
	var boss := level.get_node(^"BossZone/Boss") as BossMech
	var rig := boss.rig
	_check(rig != null and rig.parts.has(&"upper") and rig.parts.has(&"lower") and not boss.anim.visible, "mech art is cut into upper / lower parts (source sprite hidden)")
	var up_crop: Rect2 = rig.parts[&"upper"]["crop"]
	var lo_crop: Rect2 = rig.parts[&"lower"]["crop"]
	_check(up_crop == Rect2(0, 0, 240, 140) and lo_crop == Rect2(0, 132, 240, 88) and up_crop.end.y - lo_crop.position.y == 8.0, "upper y 0..140, legs y 132..220, 8 px overlap")
	var up_tex := (rig.parts[&"upper"]["sprite"] as Sprite2D).texture as AtlasTexture
	var idle_region := (boss.anim.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture).region
	_check(up_tex != null and up_tex.region.position == idle_region.position and up_tex.region.size == Vector2(240, 140), "parts crop the current state frame")
	_check((rig.parts[&"upper"]["sprite"] as Sprite2D).material == boss.anim.material, "parts share the hit-flash material")
	# Rest pose reproduces the original image placement.
	var top_left := rig.part_point(&"upper", Vector2.ZERO)
	var expect := boss.anim.position - Vector2(120, 110)
	rig.pose(&"upper")
	_check(rig.part_point(&"upper", Vector2.ZERO).distance_to(expect) < 0.01 and rig.part_point(&"lower", Vector2(0, 132)).distance_to(expect + Vector2(0, 132)) < 0.01,
		"rest pose lines the parts up exactly with the artwork")
	_check(top_left.distance_to(expect) < 4.0, "pose offsets stay within a few pixels")
	# Stomp entry: footsteps with dust while moving.
	boss.intro_time = 2.0
	zone.activate()
	_lock(zone)
	await _frames(110)
	_check(boss.footsteps >= 3, "walking in: legs stomp (%d footfalls with dust + shake)" % boss.footsteps)
	await _frames(30)
	_check(boss.state != BossMech.State.INTRO and boss.state != BossMech.State.DORMANT, "mech finishes its stomp entry")
	# Breathing.
	boss._t = 100.0
	var ys: Array[float] = []
	for i in 150:
		await _frames(1)
		ys.append(rig.pivot(&"upper").position.y - rig.home(&"upper").y)
	var amp: float = float(ys.max()) - float(ys.min())
	_check(amp >= 2.0 and amp <= 3.0, "idle hydraulic breathing bobs the upper body %.0f px" % amp)
	_check(is_zero_approx(rig.pivot(&"lower").position.y - rig.home(&"lower").y), "legs stay planted while breathing")
	# Charge: lean back + cannon glow.
	boss.lane = &"high"
	boss._enter(BossMech.State.CHARGE, 0.0)
	await _frames(30)
	_check(boss._lean > 0.03 and rig.pivot(&"upper").rotation > 0.03, "charging leans the upper body back (%.3f rad)" % rig.pivot(&"upper").rotation)
	_check(boss._charge_glow > 0.3, "glow ball builds at the chest-cannon muzzle (%.2f)" % boss._charge_glow)
	# Fire: orb lane unchanged, recoil + guide beam from the cannon.
	var orbs: Array[Node] = []
	for i in 60:
		await _frames(1)
		orbs = get_tree().get_nodes_in_group(&"boss_orb")
		if not orbs.is_empty():
			break
	_check(orbs.size() >= 1, "volley started")
	var floor_y := boss.global_position.y
	var orb := orbs[0] as Node2D
	_check(is_equal_approx(orb.global_position.y, floor_y - boss.high_lane) or absf(orb.global_position.y - (floor_y - boss.high_lane)) < 1.0, "HIGH lane height unchanged (%.0f px above the floor)" % (floor_y - orb.global_position.y))
	_check(boss._recoil > 0.3 and boss._beam_t > 0.0, "shot kicks the upper body back and draws the guide beam")
	var muzzle := boss.cannon_muzzle()
	_check(muzzle.x > boss.global_position.x + BossMech.MUZZLE.x and muzzle.y < floor_y - boss.high_lane, "guide beam starts at the chest cannon, above the lane start")
	for o in get_tree().get_nodes_in_group(&"boss_orb"):
		o.queue_free()
	boss._clear_warning()
	boss.state = BossMech.State.IDLE
	boss._t = 100.0
	# Low lane also unchanged.
	await _frames(1)
	boss.lane = &"low"
	boss._fire_orb()
	var low_orb := get_tree().get_nodes_in_group(&"boss_orb")[0] as Node2D
	_check(absf(low_orb.global_position.y - (floor_y - boss.low_lane)) < 1.0, "LOW lane height unchanged")
	for o in get_tree().get_nodes_in_group(&"boss_orb"):
		o.queue_free()
	# Overheat phase 2 FX.
	boss.take_damage(boss.max_hp / 2 + 1)
	_check(boss.is_in_overheat_phase(), "phase 2 started")
	var arcs := 0
	for i in 120:
		await _frames(1)
		if not boss._arcs.is_empty():
			arcs += 1
	_check(arcs > 0, "molten core throws orange arc sparks")
	var hot_regions: Array = []
	for a: StringName in [&"overheat_idle", &"overheat_charge", &"overheat_summon"]:
		hot_regions.append((boss.anim.sprite_frames.get_frame_texture(a, 0) as AtlasTexture).region.position)
	_check(String(boss.anim.animation).begins_with("overheat") and ((rig.parts[&"upper"]["sprite"] as Sprite2D).texture as AtlasTexture).region.position in hot_regions,
		"parts switch to the overheat artwork")
	_check(boss.core_position().distance_to(boss.global_position + Vector2(20, -136)) < 8.0, "core glow sits on the chest core")


# --- 2. Tank ---------------------------------------------------------------------------------

func _test_tank() -> void:
	print("-- DEPLOY SERVER TANK track + suspension motion")
	var zone := level.get_node(^"Zone2") as CombatZone
	var tank := level.get_node(^"Zone2/ServerTank") as BossTank
	var rig := tank.rig
	_check(rig != null and rig.parts.has(&"hull") and rig.parts.has(&"tracks") and not tank.anim.visible, "tank art is cut into hull + tracks")
	tank.idle_time = 100.0
	tank.entry_speed = 120.0
	tank.entry_distance = 160.0
	tank.set_active(true)
	_lock(zone)
	var scrolls := {}
	var min_scale := 1.0
	for i in 40:
		await _frames(1)
		scrolls[snappedf(tank._tread_scroll, 0.5)] = true
		min_scale = minf(min_scale, rig.pivot(&"hull").scale.y)
	_check(scrolls.size() >= 5, "tread teeth scroll while driving (%d offsets)" % scrolls.size())
	_check(min_scale < 0.99 and min_scale > 0.95, "suspension squashes the hull while moving (scale.y %.3f)" % min_scale)
	tank.global_position.x = tank._home_x
	tank._enter(BossTank.State.IDLE, 100.0)
	await _frames(70)
	var ys := {}
	for i in 20:
		await _frames(1)
		ys[rig.pivot(&"hull").position.y - rig.home(&"hull").y] = true
	_check(ys.size() == 2 and ys.has(-1.0) and ys.has(0.0), "engine idle shudder is exactly 1 px")
	# Main gun recoil: rears up, then slams back past level.
	tank.fire_mortar()
	var max_pitch := 0.0
	var min_pitch := 0.0
	for i in 50:
		await _frames(1)
		max_pitch = maxf(max_pitch, tank.pitch)
		min_pitch = minf(min_pitch, tank.pitch)
	_check(max_pitch > 0.04, "main gun shot rears the nose up (%.3f rad)" % max_pitch)
	_check(min_pitch < -0.005, "...then the hull slams back down past level (%.3f rad)" % min_pitch)
	await _frames(60)
	_check(absf(tank.pitch) < 0.01, "spring settles")
	tank.charge_windup = 1.0
	tank.begin_charge()
	await _frames(30)
	_check(tank.pitch < -0.02, "charge wind-up dips the nose (%.3f rad)" % tank.pitch)


# --- 3. Carrier ------------------------------------------------------------------------------

func _test_carrier() -> void:
	print("-- CLOUD CARRIER flight motion")
	var zone := level.get_node(^"Zone4") as CombatZone
	var carrier := level.get_node(^"Zone4/CloudCarrier") as BossCarrier
	var rig := carrier.rig
	_check(rig != null and rig.parts.has(&"hull") and not carrier.anim.visible, "carrier art runs on the rig")
	carrier.idle_time = 100.0
	carrier.entry_speed = 200.0
	carrier.entry_distance = 200.0
	carrier.set_active(true)
	_lock(zone)
	await _frames(30)
	_check(rig.pivot(&"hull").rotation < -0.02, "flying forward (left) dips the nose (%.3f rad)" % rig.pivot(&"hull").rotation)
	await _frames(80)
	var ys := {}
	for i in 240:
		await _frames(1)
		ys[int(rig.pivot(&"hull").position.y - rig.home(&"hull").y)] = true
	_check(ys.size() >= 3, "slow heavy float on top of the hover (%d px steps)" % ys.size())
	var jets := carrier.rig.part_point(&"hull", BossCarrier.JETS_PX[0])
	_check(jets.x > 100.0, "jet flames anchor at the rear turbine exhausts")
	var shells_before := _count_shells()
	carrier._sweep_direction = Vector2(-0.7, 0.7).normalized()
	carrier._fire_sweep_shot()
	await _frames(1)
	_check(carrier._gun_shake > 0.0 and carrier._gun_flash > 0.0, "gatling burst flashes and shakes the hull")
	_check(_count_shells() > shells_before, "spent casings drop out of the belly")
	var shell_fall := false
	await _frames(10)
	for n in HitSpark.fx_parent(carrier).get_children():
		if n is ShellCasing and n.velocity.y > 0.0:
			shell_fall = true
	_check(shell_fall, "casings fall downward")
	var tip := carrier.gun_tip()
	var muzzle := carrier.global_position + BossCarrier.GUN_MUZZLE
	_check(tip.distance_to(muzzle) < 10.0, "shots leave the visible gatling barrel (%.1f px off)" % tip.distance_to(muzzle))


func _count_shells() -> int:
	var c := 0
	for n in get_tree().root.find_children("*", "", true, false):
		if n is ShellCasing and not n.is_queued_for_deletion():
			c += 1
	return c


# --- 4. HUD ------------------------------------------------------------------------------------

func _test_combo_position() -> void:
	print("-- HIT COMBO clears the ACT banner")
	var hud_script: Script = hud.get_script()
	var combo_y: float = hud_script.get_script_constant_map()["COMBO_Y"]
	var act_y: float = hud_script.get_script_constant_map()["ACT_Y"]
	_check(is_equal_approx(combo_y, 100.0), "HIT COMBO moved down 24 px (y %.0f)" % combo_y)
	hud.show_act_banner(1, "SUNSET STREET")
	var banner_bottom: float = act_y + hud._act_label.custom_minimum_size.y + 7.0
	_check(combo_y > banner_bottom, "combo top %.0f is below the banner plate bottom %.0f" % [combo_y, banner_bottom])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
