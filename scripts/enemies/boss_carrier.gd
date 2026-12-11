class_name BossCarrier
extends EnemyBase
## CLOUD CARRIER: hovers above the lane, telegraphs diagonal sweeps, and drops parachute bugs.
##
## Flight motion (BossRig, one hull part): flickering blue/orange pixel jet flames behind the
## two turbine exhausts, a slow heavy extra float on top of the hover path, and a pitch that
## follows the horizontal speed (nose dips when flying forward). Every belly gatling shot
## flashes the barrel tip, drops a shell casing and makes the hull shudder.

const PARA_SCENE := preload("res://scenes/enemies/enemy_para.tscn")
const FLOOR_Y := 310.0
## Belly gatling tip (boss-local); sweep warnings and shots start here.
const GUN_MUZZLE := Vector2(-96.0, 52.0)
const GUN_PX := Vector2(23, 116)
## Turbine exhausts in image px (240x128 frame); flames point backward (+x).
const JETS_PX := [Vector2(233, 48), Vector2(213, 91)]
const JET_SIZE := [1.0, 0.7]

enum State { DORMANT, ENTRY, IDLE, SWEEP_WARNING, SWEEP_FIRE, DROPPING, RECOVER, DYING, DEAD }

@export var entry_distance := 250.0
@export var entry_speed := 300.0
@export var idle_time := 1.1
@export var sweep_warning_time := 0.65
@export var sweep_shots := 5
@export var sweep_interval := 0.18
@export var sweep_speed := 230.0
@export var sweep_length := 520.0
@export var drop_count := 3
@export var drop_interval := 0.7
@export var max_active_bugs := 4
@export var recover_time := 0.9

var state := State.DORMANT
var _home_position := Vector2.ZERO
var _t := 0.0
var _flight_t := 0.0
var _attack_cycle := 0
var _sweep_direction := Vector2.LEFT
var _shot_timer := 0.0
var _shots_left := 0
var _shot_index := 0
var _drop_timer := 0.0
var _drops_left := 0
var _warning: LaneWarning
var _bugs: Array[EnemyPara] = []
var rig: BossRig
var _anim_t := 0.0
var _last_x := 0.0
var _vx := 0.0
var _tilt := 0.0
var _gun_shake := 0.0
var _gun_flash := 0.0

@onready var anim: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super()
	uses_gravity = false
	contact_damage = 0
	alert_time = 0.0
	_home_position = global_position
	state = State.DORMANT
	visible = false
	anim.play(&"hover")
	rig = BossRig.new()
	add_child(rig)
	move_child(rig, anim.get_index() + 1)
	rig.setup(anim, [{"name": &"hull", "crop": Rect2(0, 0, 240, 128), "pivot": Vector2.ZERO}])
	rig.draw_overlay = _draw_rig_fx
	_last_x = global_position.x


func set_active(on: bool) -> void:
	if not on or state != State.DORMANT:
		return
	active = true
	state = State.ENTRY
	global_position = _home_position + Vector2(entry_distance, -50.0)
	visible = true
	anim.play(&"hover")
	AudioManager.play_sfx(&"parachute", 0.0, -4.0)


func get_aim_point() -> Vector2:
	return global_position + Vector2(0, 8)


func take_damage(amount: int, source := Vector2.INF) -> bool:
	if state in [State.DORMANT, State.ENTRY, State.DYING, State.DEAD]:
		return false
	return super(amount, source)


func _enemy_process(delta: float) -> void:
	_flight_t += delta
	match state:
		State.ENTRY:
			global_position = global_position.move_toward(_home_position, entry_speed * delta)
			if global_position.distance_to(_home_position) <= 1.0:
				global_position = _home_position
				_enter(State.IDLE, idle_time)
		State.IDLE:
			_hover()
			_t -= delta
			if _t <= 0.0:
				_attack_cycle += 1
				if _attack_cycle % 2 == 1:
					begin_sweep()
				else:
					begin_drop()
		State.SWEEP_WARNING:
			_t -= delta
			if _t <= 0.0:
				_clear_warning()
				state = State.SWEEP_FIRE
				_shot_timer = 0.0
				_shots_left = sweep_shots
				_shot_index = 0
		State.SWEEP_FIRE:
			_shot_timer -= delta
			if _shot_timer <= 0.0:
				_fire_sweep_shot()
				_shots_left -= 1
				_shot_index += 1
				if _shots_left <= 0:
					_enter(State.RECOVER, recover_time)
				else:
					_shot_timer = sweep_interval
		State.DROPPING:
			_drop_timer -= delta
			if _drops_left <= 0:
				_enter(State.RECOVER, recover_time)
			elif _drop_timer <= 0.0 and _active_bug_count() < max_active_bugs:
				_spawn_bug()
				_drops_left -= 1
				_drop_timer = drop_interval
		State.RECOVER:
			_hover()
			_t -= delta
			if _t <= 0.0:
				_enter(State.IDLE, idle_time)


func begin_sweep() -> LaneWarning:
	_clear_warning()
	var origin := global_position + GUN_MUZZLE
	var player := get_player()
	var target := player.global_position + Vector2(0, -24) if player else origin + Vector2(-260, 260)
	if target.x > origin.x - 100.0:
		target.x = origin.x - 240.0
	var zone := get_parent() as Node2D
	if zone is CombatZone:
		target.x = clampf(target.x, zone.global_position.x + 80.0, zone.global_position.x + 580.0)
	_sweep_direction = (target - origin).normalized()
	_warning = LaneWarning.new()
	_warning.configure_ray(origin, _sweep_direction, sweep_length, "DODGE!")
	HitSpark.fx_parent(self).add_child(_warning)
	state = State.SWEEP_WARNING
	_t = sweep_warning_time
	anim.play(&"attack")
	return _warning


func begin_drop() -> void:
	_clear_warning()
	state = State.DROPPING
	_drops_left = maxi(drop_count, 0)
	_drop_timer = 0.0
	anim.play(&"attack")


func active_bug_count() -> int:
	return _active_bug_count()


func _active_bug_count() -> int:
	var alive: Array[EnemyPara] = []
	for bug in _bugs:
		if is_instance_valid(bug) and bug.is_alive():
			alive.append(bug)
	_bugs = alive
	return _bugs.size()


func _spawn_bug() -> void:
	var parent := get_parent() as Node2D
	if parent == null:
		return
	var zone_left := parent.global_position.x
	var x := clampf(global_position.x + randf_range(-115.0, 115.0), zone_left + 60.0, zone_left + 580.0)
	var bug := PARA_SCENE.instantiate() as EnemyPara
	bug.start_active = true
	bug.drop_delay = 0.0
	bug.position = parent.to_local(Vector2(x, -40.0))
	parent.add_child(bug)
	_bugs.append(bug)
	AudioManager.play_sfx(&"parachute", 0.1, -6.0)


func _fire_sweep_shot() -> void:
	var muzzle := global_position + GUN_MUZZLE
	var center := (sweep_shots - 1) * 0.5
	var direction := _sweep_direction.rotated((_shot_index - center) * 0.055)
	EnemyBullet.fire(HitSpark.fx_parent(self), muzzle, direction, sweep_speed, 0.85)
	AudioManager.play_sfx(&"enemy_shoot", 0.05, -6.0)
	_gatling_fx(direction)


func _hover() -> void:
	global_position.x = _home_position.x + sin(_flight_t * 0.55) * 28.0
	global_position.y = _home_position.y + sin(_flight_t * 1.8) * 7.0


func _enter(next: State, duration: float) -> void:
	state = next
	_t = duration
	if next == State.IDLE:
		anim.play(&"hover")


func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null


func _on_interrupted() -> void:
	if state in [State.IDLE, State.SWEEP_WARNING, State.SWEEP_FIRE, State.DROPPING, State.RECOVER]:
		_clear_warning()
		_enter(State.RECOVER, maxf(_stun, 0.2))
		FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(-30, -36), "BREAK!", PixelFont.Style.GOLD)


func die() -> void:
	if _dead:
		return
	_dead = true
	active = false
	state = State.DYING
	anim.play(&"wreck")
	remove_from_group(&"enemy")
	_clear_warning()
	if hitbox:
		hitbox.set_deferred("monitoring", false)
	collision_layer = 0
	for bug in _bugs:
		if is_instance_valid(bug):
			bug.queue_free()
	_bugs.clear()
	var parent := HitSpark.fx_parent(self)
	var awarded := Game.report_kill(points, global_position)
	FloatingText.spawn(parent, get_aim_point() + Vector2(0, -34), "+%d" % awarded)
	AudioManager.play_sfx(&"boss_death")
	for i in 5:
		var at := global_position + Vector2(randf_range(-78.0, 78.0), randf_range(-44.0, 28.0))
		Explosion.spawn_fx(parent, at, randf_range(0.65, 1.1), 0.36)
		if i < 4:
			await get_tree().create_timer(0.13).timeout
	if not is_inside_tree():
		return
	state = State.DEAD
	died.emit()
	queue_free()

# --- Flight motion (BossRig) -------------------------------------------------------------

func gun_tip() -> Vector2:
	return to_global(rig.part_point(&"hull", GUN_PX))


func _gatling_fx(direction: Vector2) -> void:
	_gun_shake = 0.16
	_gun_flash = 0.06
	var parent := HitSpark.fx_parent(self)
	var at := gun_tip()
	var fx := OneShotFx.spawn(parent, OneShotFx.MUZZLE_FLASH, at, direction.angle(), false, FxArt.MUZZLE_PIVOT, 6)
	if fx:
		fx.scale = Vector2.ONE * 1.2
		fx.modulate = Color(1.0, 0.75, 0.35)
	# Spent casings tumble down out of the belly.
	var shell := ShellCasing.new()
	shell.velocity = Vector2(randf_range(30.0, 90.0), randf_range(10.0, 70.0))
	parent.add_child(shell)
	shell.global_position = at + Vector2(18, 4)


func _process(delta: float) -> void:
	if rig == null or not visible:
		return
	_anim_t += delta
	var vx := BossRig.frame_velocity(global_position.x - _last_x, delta)
	_last_x = global_position.x
	_vx = lerpf(_vx, vx, minf(delta * 5.0, 1.0))
	# Facing left: flying left (vx < 0) dips the nose (negative rotation).
	_tilt = lerpf(_tilt, clampf(_vx * 0.0011, -0.11, 0.11), minf(delta * 4.0, 1.0))
	_gun_shake = maxf(_gun_shake - delta, 0.0)
	_gun_flash = maxf(_gun_flash - delta, 0.0)
	var float_y := sin(_anim_t * 0.9) * 2.5
	var shudder := Vector2.ZERO
	if _gun_shake > 0.0 or state >= State.DYING:
		shudder = Vector2(randi_range(-2, 2), randi_range(-1, 1))
	rig.pose(&"hull", Vector2(0, float_y) + shudder, _tilt)


func _draw_rig_fx(ci: Node2D) -> void:
	if state >= State.DYING:
		return
	var boost := clampf(absf(_vx) / 200.0, 0.0, 1.0)
	var back := Vector2.from_angle(rig.pivot(&"hull").rotation)
	var up := back.orthogonal()
	for i in JETS_PX.size():
		var base := rig.part_point(&"hull", JETS_PX[i])
		var s: float = JET_SIZE[i]
		var flick := 0.75 + 0.25 * sin(_anim_t * 47.0 + i * 2.1) + randf_range(-0.1, 0.1)
		var length := (16.0 + 10.0 * boost) * s * flick
		var half := 6.0 * s
		for layer: Array in [[1.0, 1.0, Color(1.0, 0.5, 0.12, 0.85)], [0.65, 0.7, Color(1.0, 0.85, 0.4, 0.95)], [0.35, 0.45, Color(0.5, 0.85, 1.0, 1.0)]]:
			var w: float = half * layer[0]
			var l: float = length * layer[1]
			ci.draw_colored_polygon(PackedVector2Array([base + up * w, base + back * l, base - up * w]), layer[2])
		ci.draw_rect(Rect2((base - Vector2(1, 2)).round(), Vector2(2, 4)), Color(0.85, 0.97, 1.0))
	if _gun_flash > 0.0:
		var tip := rig.part_point(&"hull", GUN_PX)
		ci.draw_circle(tip, 6.0, Color(1.0, 0.7, 0.25, 0.7))
		ci.draw_circle(tip, 3.0, Color(1.0, 0.95, 0.7, 1.0))
