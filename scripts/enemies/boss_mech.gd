class_name BossMech
extends EnemyBase
## Legacy Code Mech. Stomps in from the right, then loops HIGH -> LOW -> SUMMON:
##   HIGH   - telegraphed lane at chest height: 4 big slow glowing orbs, crouch under them
##   LOW    - telegraphed ground lane: 4 big orbs rolling along the floor with wide gaps, jump each
##   SUMMON - opens its belly hatch and drops Bug crawlers
## Every orb lane always leaves a clean way out (crouch or jump) so a no-damage clear is possible.
## Enrages below 50% HP. BREAK staggers it briefly (stun_resist).
## Death: slow-motion chain of big explosions, wreck frame, then Game.mission_complete.
##
## Armor motion (BossRig): the artwork is cut into an upper body (head, chest cannon, missile
## pod: image y 0..140) and the legs (y 132..220, 8 px overlap so no seam shows):
##   idle    - slow heavy hydraulic breathing of the upper body (0..2.5 px)
##   walking - legs sway / stomp, the upper body nods with a delay, dust + shake per footfall
##   charge  - upper body leans back, a glow ball grows at the chest-cannon muzzle
##   fire    - hard recoil kick + muzzle flash; a short guide beam links the chest cannon to
##             the (unchanged, fair) HIGH / LOW lane start so shots visually leave the cannon
##   phase 2 - pulsing molten-core glow, random black smoke and orange arc sparks

signal defeated

enum State { DORMANT, INTRO, IDLE, CHARGE, FAN, SUMMON, LASER_WARNING, LASER_FIRE, COOLDOWN, OVERHEAT_TRANSITION, STAGGER, DYING, DEAD }

const BUG_SCENE := preload("res://scenes/enemies/enemy_bug.tscn")
const MUZZLE := Vector2(-110, -128)
const HATCH := Vector2(1, -100)
## Rig crops (image px of the 240x220 frame) and pivots (boss-local).
const UPPER_CROP := Rect2(0, 0, 240, 140)
const LOWER_CROP := Rect2(0, 132, 240, 88)
const UPPER_PIVOT := Vector2(10, -82)
const LOWER_PIVOT := Vector2(12, 0)
## Chest-cannon muzzle and molten core in image px.
const CANNON_PX := Vector2(64, 90)
const CORE_PX := Vector2(140, 84)
const FEET := [Vector2(-24, -2), Vector2(62, -2)]
const STEP_RATE := 6.5
const BEAM_TIME := 0.14

@export var intro_time := 2.2
@export var intro_distance := 160.0
@export var charge_time := 0.75
@export var orbs_per_volley := 4
## Seconds between orbs. LOW lane orbs are spaced wider so each can be jumped.
@export var high_gap := 0.5
@export var low_gap := 1.05
@export var bullet_speed := 135.0
@export var orb_scale := 1.5
## Lane heights above the floor (orb centers). HIGH clears a crouching hero (54 px tall) and
## hits a standing one (78 px); LOW is hopped over easily (jump apex ~108 px).
@export var high_lane := 70.0
@export var low_lane := 14.0
@export var summon_count := 2
@export var max_bugs := 4
@export var idle_time := 1.3
@export var death_slowmo := 0.3
@export var missile_interval := 2.4
@export var missile_speed := 178.0
@export var overheat_transition_time := 1.15
@export var laser_warning_time := 0.75
@export var laser_duration := 0.7
@export var laser_length := 560.0
@export var cooldown_duration := 3.0
@export var core_damage_multiplier := 2.0

var state := State.DORMANT
var _t := 0.0
var _volleys_left := 0
## Lane of the current / last volley: &"high" or &"low".
var lane: StringName = &"high"
var _warning: LaneWarning
var _cycle := 0
var _home_x := 0.0
var _bugs: Array[Node] = []
var _phase2 := false
var _laser_round := 0
var _laser: BossLaser
var _missile_timer := 0.8
var rig: BossRig
var _anim_t := 0.0
var _walk_phase := 0.0
var _walk_amount := 0.0
var _last_x := 0.0
var _lean := 0.0
var _recoil := 0.0
var _charge_glow := 0.0
var _beam_t := 0.0
var _beam_to := Vector2.ZERO
var _smoke_t := 0.4
var _arc_t := 0.2
var _arcs: Array = []  # [PackedVector2Array (boss-local), life]
var footsteps := 0

@onready var anim: AnimatedSprite2D = $Sprite
@onready var missile_pod: BossPart = $MissilePod
@onready var floppy_cannon: BossPart = $FloppyCannon


func _ready() -> void:
	alert_time = 0.0
	super()
	uses_gravity = false
	_home_x = global_position.x
	anim.play(&"idle")
	visible = false
	_build_rig()
	missile_pod.destroyed.connect(_on_part_destroyed)
	floppy_cannon.destroyed.connect(_on_part_destroyed)


func is_enraged() -> bool:
	return hp * 2 <= max_hp


func set_active(on: bool) -> void:
	if not on or state != State.DORMANT:
		return
	active = true
	state = State.INTRO
	_t = intro_time
	global_position.x = _home_x + intro_distance
	visible = true
	AudioManager.play_sfx(&"boss_roar")


func get_aim_point() -> Vector2:
	return global_position + Vector2(0, -130)


func take_damage(amount: int, source := Vector2.INF) -> bool:
	if state in [State.DORMANT, State.INTRO, State.OVERHEAT_TRANSITION] or state >= State.DYING:
		return false
	if source != Vector2.INF:
		for part: BossPart in [missile_pod, floppy_cannon]:
			if not part.is_destroyed() and part.can_be_hit() and source.distance_to(part.global_position) <= part.hit_radius:
				return part.take_damage(amount, source)
	var applied := amount
	if _phase2 and state == State.COOLDOWN:
		applied = maxi(roundi(float(amount) * core_damage_multiplier), amount)
	var accepted := super(applied, source)
	if accepted and hp > 0 and not _phase2 and is_enraged():
		_start_overheat()
	return accepted


func parts_can_be_hit() -> bool:
	return not _dead and state not in [State.DORMANT, State.INTRO, State.OVERHEAT_TRANSITION, State.DYING, State.DEAD]


func is_in_overheat_phase() -> bool:
	return _phase2


func volley_size() -> int:
	return orbs_per_volley + (1 if not floppy_cannon.is_destroyed() else 0) + (1 if is_enraged() and not _phase2 else 0)


func _enemy_process(delta: float) -> void:
	if not _phase2 and state in [State.IDLE, State.CHARGE, State.FAN, State.SUMMON] and not missile_pod.is_destroyed():
		_missile_timer -= delta
		if _missile_timer <= 0.0:
			_spawn_missile()
			_missile_timer = missile_interval
	_t -= delta
	match state:
		State.INTRO:
			# Heavy stomps toward the home position.
			var k := 1.0 - clampf(_t / intro_time, 0.0, 1.0)
			global_position.x = _home_x + intro_distance * (1.0 - k)
			if _t <= 0.0:
				global_position.x = _home_x
				_enter(State.IDLE, 0.6)
		State.IDLE:
			if _t <= 0.0:
				if _phase2:
					start_laser_round()
				else:
					_cycle += 1
					match _cycle % 3:
						1:
							lane = &"high"
							_enter(State.CHARGE, 0.0)
						2:
							lane = &"low"
							_enter(State.CHARGE, 0.0)
						_:
							_enter(State.SUMMON, 0.0)
		State.CHARGE:
			if _t <= 0.0:
				_volleys_left = volley_size()
				_enter(State.FAN, 0.0)
		State.FAN:
			if _t <= 0.0:
				_fire_orb()
				_volleys_left -= 1
				_t = high_gap if lane == &"high" else low_gap
				if _volleys_left <= 0:
					_clear_warning()
					_enter(State.IDLE, idle_time * (0.8 if is_enraged() else 1.0))
		State.SUMMON:
			if _t <= 0.0:
				_summon()
				_enter(State.IDLE, idle_time)
		State.OVERHEAT_TRANSITION:
			if _t <= 0.0:
				_enter(State.IDLE, 0.5)
		State.LASER_WARNING:
			if _t <= 0.0:
				_clear_warning()
				var from := Vector2(global_position.x + MUZZLE.x, global_position.y - lane_height())
				_laser = BossLaser.fire(HitSpark.fx_parent(self), from, lane, laser_length, laser_duration)
				_kick(from, 1.3)
				AudioManager.play_sfx(&"overdrive", 0.0, -5.0)
				state = State.LASER_FIRE
				_t = laser_duration
		State.LASER_FIRE:
			if _t <= 0.0:
				_clear_laser()
				_enter(State.COOLDOWN, cooldown_duration)
		State.COOLDOWN:
			if _t <= 0.0:
				_enter(State.IDLE, 0.35)
		State.STAGGER:
			if _t <= 0.0 and not is_interrupted():
				_enter(State.IDLE, 0.5)


func _enter(s: State, t: float) -> void:
	state = s
	match s:
		State.CHARGE:
			_t = charge_time
			anim.play(&"overheat_charge" if _phase2 else &"charge")
			AudioManager.play_sfx(&"overdrive", 0.0, -8.0)
			_clear_warning()
			_warning = LaneWarning.new()
			_warning.lane_y = global_position.y - lane_height()
			_warning.from_x = global_position.x + MUZZLE.x
			_warning.label = "DUCK!" if lane == &"high" else "JUMP!"
			get_parent().add_child(_warning)
		State.SUMMON:
			_t = 0.7
			anim.play(&"overheat_summon" if _phase2 else &"summon")
		State.IDLE, State.STAGGER:
			_t = t
			anim.play(&"overheat_idle" if _phase2 else &"idle")
		_:
			_t = t


func lane_height() -> float:
	return high_lane if lane == &"high" else low_lane


func orb_speed() -> float:
	return bullet_speed * (1.12 if is_enraged() else 1.0)


## One big glowing orb straight along the current lane.
func _fire_orb() -> void:
	var from := Vector2(global_position.x + MUZZLE.x, global_position.y - lane_height())
	var b := EnemyBullet.fire(HitSpark.fx_parent(self), from, Vector2.LEFT, orb_speed(), orb_scale)
	b.add_to_group(&"boss_orb")
	b.set_meta(&"lane", lane)
	b.lifetime = 9.0
	AudioManager.play_sfx(&"shoot_nest", 0.05, -4.0)
	var fx := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.MUZZLE_FLASH, from, PI, false, FxArt.MUZZLE_PIVOT, 6)
	if fx:
		fx.scale = Vector2.ONE * 1.6
	ScrollCamera.shake_at(self, 0.1)
	_kick(from, 1.0)


func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null


func _clear_laser() -> void:
	if is_instance_valid(_laser):
		_laser.queue_free()
	_laser = null


func _start_overheat() -> void:
	_phase2 = true
	_clear_warning()
	_clear_laser()
	state = State.OVERHEAT_TRANSITION
	_t = overheat_transition_time
	anim.play(&"overheat_idle")
	AudioManager.play_sfx(&"warning", 0.0, 2.0)
	AudioManager.play_sfx(&"boss_roar")
	AudioManager.play_bgm(&"boss", 0.2, false)
	Explosion.spawn_fx(HitSpark.fx_parent(self), global_position + Vector2(28.0, -128.0), 1.1, 0.2)
	Explosion.spawn_fx(HitSpark.fx_parent(self), global_position + Vector2(-18.0, -112.0), 0.75, 0.12)
	FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(0, -42), "CORE OVERHEAT!", PixelFont.Style.RED)
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud and hud.has_method("show_banner"):
		hud.show_banner("OVERHEAT PHASE 2", 1.8, PixelFont.Style.RED)


func start_laser_round() -> void:
	if not _phase2 or state >= State.DYING:
		return
	_laser_round += 1
	lane = &"high" if _laser_round % 2 == 1 else &"low"
	_clear_warning()
	_clear_laser()
	_warning = LaneWarning.new()
	_warning.lane_y = global_position.y - lane_height()
	_warning.from_x = global_position.x - laser_length
	_warning.label = "DUCK!" if lane == &"high" else "JUMP!"
	get_parent().add_child(_warning)
	state = State.LASER_WARNING
	_t = laser_warning_time
	anim.play(&"overheat_charge")


func _spawn_missile() -> void:
	var active_missiles := get_tree().get_nodes_in_group(&"homing_missile").size()
	if active_missiles >= 2:
		return
	var missile := HomingMissile.spawn(HitSpark.fx_parent(self), missile_pod.global_position + Vector2(-14, 8), get_player())
	missile.speed = missile_speed
	AudioManager.play_sfx(&"shoot_tank", 0.05, -5.0)


func _on_part_destroyed(part_id: StringName) -> void:
	if part_id == &"missile_pod":
		_missile_timer = missile_interval
		FloatingText.spawn(HitSpark.fx_parent(self), missile_pod.global_position + Vector2(0, -24), "MISSILE POD OFFLINE!", PixelFont.Style.GOLD)
	elif part_id == &"floppy_cannon":
		FloatingText.spawn(HitSpark.fx_parent(self), floppy_cannon.global_position + Vector2(0, -24), "AUX CANNON OFFLINE!", PixelFont.Style.GOLD)
		Explosion.spawn_fx(HitSpark.fx_parent(self), floppy_cannon.global_position, 0.75, 0.3)


func _summon() -> void:
	# Killed bugs are freed objects; a typed filter lambda can't receive them, so prune by hand.
	var alive: Array[Node] = []
	for b in _bugs:
		if is_instance_valid(b):
			alive.append(b)
	_bugs = alive
	var count := mini(summon_count, max_bugs - _bugs.size())
	for i in count:
		var bug: EnemyBug = BUG_SCENE.instantiate()
		bug.start_active = true
		bug.alert_time = 0.0
		bug.points = 50
		get_parent().add_child(bug)
		bug.global_position = global_position + HATCH + Vector2(-20 * i, 0)
		bug.velocity = Vector2(-140 - 60 * i, -200)
		_bugs.append(bug)
	if count > 0:
		AudioManager.play_sfx(&"crate_break", 0.1)


func _on_interrupted() -> void:
	if state in [State.CHARGE, State.FAN, State.SUMMON, State.IDLE, State.LASER_WARNING, State.LASER_FIRE, State.COOLDOWN]:
		_clear_warning()
		_clear_laser()
		_enter(State.STAGGER, _stun)
		FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(-20, -40), "BREAK!", PixelFont.Style.GOLD)


## Slow-motion explosion chain -> wreck -> MISSION COMPLETE.
func die() -> void:
	if _dead:
		return
	_dead = true
	_clear_warning()
	_clear_laser()
	state = State.DYING
	remove_from_group(&"enemy")
	if hitbox:
		hitbox.set_deferred(&"monitoring", false)
	$CollisionShape2D.set_deferred(&"disabled", true)
	missile_pod.disable_for_boss_death()
	floppy_cannon.disable_for_boss_death()
	anim.play(&"idle")
	var awarded := Game.report_kill(points, global_position)
	Game.hitstop(4)
	FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(-36, -54), "BOSS DOWN +%d" % awarded, PixelFont.Style.GOLD)
	AudioManager.play_sfx(&"boss_death")
	for b in _bugs:
		if is_instance_valid(b) and b.has_method("die"):
			b.die()
	for eb in get_tree().get_nodes_in_group(&"enemy_bullet"):
		if eb.has_method("pop"):
			eb.pop()
	for missile in get_tree().get_nodes_in_group(&"homing_missile"):
		if missile.has_method("pop"):
			missile.pop()
	ScreenFx.slow_mo(death_slowmo, 3.0)
	var parent := HitSpark.fx_parent(self)
	for i in 12:
		await get_tree().create_timer(0.16, true, false, true).timeout
		var at := global_position + Vector2(randf_range(-90, 90), randf_range(-210, -30))
		Explosion.spawn_fx(parent, at, randf_range(0.9, 1.5), 0.55)
	await get_tree().create_timer(0.25, true, false, true).timeout
	Explosion.spawn_fx(parent, global_position + Vector2(0, -120), 2.4, 1.0)
	anim.play(&"wreck")
	await get_tree().create_timer(0.6, true, false, true).timeout
	if not is_inside_tree():
		return
	ScreenFx.cancel_slow_mo()
	state = State.DEAD
	defeated.emit()
	died.emit()
	Game.mission_complete.emit()


func _exit_tree() -> void:
	if state == State.DYING and Engine.time_scale < 1.0:
		ScreenFx.cancel_slow_mo()


# --- Armor motion (BossRig) ------------------------------------------------------------

func _build_rig() -> void:
	rig = BossRig.new()
	add_child(rig)
	move_child(rig, anim.get_index() + 1)
	rig.setup(anim, [
		{"name": &"lower", "crop": LOWER_CROP, "pivot": LOWER_PIVOT},
		{"name": &"upper", "crop": UPPER_CROP, "pivot": UPPER_PIVOT},
	])
	rig.draw_overlay = _draw_rig_fx
	_last_x = global_position.x


## Chest-cannon muzzle in global space (follows breathing / lean / recoil).
func cannon_muzzle() -> Vector2:
	return to_global(rig.part_point(&"upper", CANNON_PX))


func core_position() -> Vector2:
	return to_global(rig.part_point(&"upper", CORE_PX))


func is_charging_pose() -> bool:
	return state in [State.CHARGE, State.LASER_WARNING]


## Recoil kick + chest-cannon flash + guide beam to the lane start `lane_from`.
func _kick(lane_from: Vector2, strength: float) -> void:
	_recoil = clampf(strength, 0.0, 1.5)
	_charge_glow = 0.0
	_beam_t = BEAM_TIME
	_beam_to = lane_from
	var at := cannon_muzzle()
	var fx := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.MUZZLE_FLASH, at, (lane_from - at).angle(), false, FxArt.MUZZLE_PIVOT, 6)
	if fx:
		fx.scale = Vector2.ONE * 1.3
	HitSpark.spawn(HitSpark.fx_parent(self), at, Color("ffb050"))


func _process(delta: float) -> void:
	if rig == null or not visible:
		return
	_anim_t += delta
	var speed := absf(BossRig.frame_velocity(global_position.x - _last_x, delta))
	_last_x = global_position.x
	var moving := speed > 6.0 and state < State.DYING
	_walk_amount = move_toward(_walk_amount, 1.0 if moving else 0.0, delta * 4.0)
	if moving or _walk_amount > 0.0:
		var prev := _walk_phase
		_walk_phase += delta * STEP_RATE
		if floorf(prev / PI) != floorf(_walk_phase / PI):
			_footstep(int(floorf(_walk_phase / PI)) % 2)
	var sway := sin(_walk_phase) * _walk_amount
	var nod := absf(sin(_walk_phase - 0.7)) * 3.0 * _walk_amount
	var breath := (sin(_anim_t * 1.7) * 0.5 + 0.5) * 2.5 * (1.0 - _walk_amount * 0.6)
	_lean = lerpf(_lean, 0.065 if is_charging_pose() else 0.0, minf(delta * 6.0, 1.0))
	var progress := 0.0
	if state == State.CHARGE:
		progress = 1.0 - clampf(_t / maxf(charge_time, 0.01), 0.0, 1.0)
	elif state == State.LASER_WARNING:
		progress = 1.0 - clampf(_t / maxf(laser_warning_time, 0.01), 0.0, 1.0)
	_charge_glow = progress if is_charging_pose() else move_toward(_charge_glow, 0.0, delta * 6.0)
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_beam_t = maxf(_beam_t - delta, 0.0)
	var kick := _recoil * _recoil * 6.0
	var jitter := Vector2.ZERO
	if state == State.DYING:
		jitter = Vector2(randi_range(-1, 1), randi_range(-1, 1))
	rig.pose(&"lower", Vector2(sway * 1.5, 0) + jitter, sway * 0.03)
	rig.pose(&"upper", Vector2(kick + sway, breath + nod) + jitter, _lean + sway * 0.02 + _recoil * 0.045)
	if _phase2 and state < State.DYING:
		_overheat_fx(delta)
	for a: Array in _arcs:
		a[1] -= delta
	_arcs = _arcs.filter(func(a: Array) -> bool: return a[1] > 0.0)


func _footstep(foot: int) -> void:
	footsteps += 1
	var at := to_global(FEET[foot])
	var parent := HitSpark.fx_parent(self)
	for side: float in [-1.0, 1.0]:
		var puff := OneShotFx.spawn(parent, OneShotFx.SMOKE, at + Vector2(side * 10.0, -4.0), 0.0, false, Vector2.ZERO, 3)
		if puff:
			puff.scale = Vector2.ONE * 0.8
			puff.modulate = Color(0.75, 0.68, 0.6, 0.8)
			puff.create_tween().tween_property(puff, "position", puff.position + Vector2(side * 18.0, -6.0), 0.5)
	ScrollCamera.shake_at(self, 0.14)
	AudioManager.play_sfx(&"land", 0.1, 2.0)


func _overheat_fx(delta: float) -> void:
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = randf_range(0.25, 0.7)
		var puff := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE, core_position() + Vector2(randf_range(-6, 6), -6), 0.0, false, Vector2.ZERO, 3)
		if puff:
			puff.scale = Vector2.ONE * randf_range(0.8, 1.3)
			puff.speed_scale = 0.6
			puff.modulate = Color(0.12, 0.1, 0.1, 0.85)
			puff.create_tween().tween_property(puff, "position", puff.position + Vector2(randf_range(4, 16), -40), 1.1)
	_arc_t -= delta
	if _arc_t <= 0.0:
		_arc_t = randf_range(0.12, 0.45)
		var c := rig.part_point(&"upper", CORE_PX)
		var pts := PackedVector2Array([c])
		var dir := Vector2.from_angle(randf() * TAU)
		var p := c
		for i in randi_range(3, 5):
			p += dir * randf_range(4.0, 7.0) + Vector2(randf_range(-3, 3), randf_range(-3, 3))
			pts.append(p.round())
		_arcs.append([pts, 0.1])
		HitSpark.spawn(HitSpark.fx_parent(self), to_global(p), Color("ffb030"))


func _draw_rig_fx(ci: Node2D) -> void:
	var cannon := rig.part_point(&"upper", CANNON_PX)
	if _charge_glow > 0.01:
		var g := _charge_glow
		var flick := 1.0 + 0.15 * sin(_anim_t * 40.0)
		ci.draw_circle(cannon, (4.0 + 8.0 * g) * flick, Color(1.0, 0.45, 0.1, 0.25 * g + 0.1))
		ci.draw_circle(cannon, (2.5 + 4.5 * g) * flick, Color(1.0, 0.75, 0.3, 0.55 * g + 0.2))
		ci.draw_circle(cannon, 1.5 + 2.5 * g, Color(1.0, 0.97, 0.8, 0.9))
	if _beam_t > 0.0:
		var a := _beam_t / BEAM_TIME
		var to := to_local(_beam_to)
		ci.draw_line(cannon, to, Color(1.0, 0.55, 0.15, 0.45 * a), 5.0)
		ci.draw_line(cannon, to, Color(1.0, 0.9, 0.55, 0.9 * a), 2.0)
		ci.draw_circle(to, 4.0 * a + 1.0, Color(1.0, 0.85, 0.5, 0.8 * a))
	if _phase2 and state < State.DYING:
		var core := rig.part_point(&"upper", CORE_PX)
		var pulse := 0.5 + 0.5 * sin(_anim_t * 5.5)
		ci.draw_circle(core, 15.0 + 4.0 * pulse, Color(1.0, 0.3, 0.05, 0.12 + 0.08 * pulse))
		ci.draw_circle(core, 9.0 + 2.0 * pulse, Color(1.0, 0.5, 0.1, 0.22 + 0.15 * pulse))
		ci.draw_circle(core, 4.0 + pulse, Color(1.0, 0.85, 0.4, 0.45 + 0.3 * pulse))
	for a: Array in _arcs:
		var pts: PackedVector2Array = a[0]
		ci.draw_polyline(pts, Color("ffb030"), 2.0)
		ci.draw_polyline(pts, Color("fff0b0"), 1.0)
