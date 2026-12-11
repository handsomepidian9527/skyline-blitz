class_name BossTank
extends EnemyBase
## DEPLOY SERVER TANK: enters from the right, then alternates mortar fire and short charges.
##
## Track + suspension motion (BossRig): the artwork is cut into the hull (y 0..94) and the
## tracks (y 86..120). The hull has a 1 px engine idle shudder, bounces / compresses on its
## suspension while driving, rears up on the main-gun recoil and slams back down (damped
## spring), and dips its nose while winding up a charge (exhaust pours black smoke). Scrolling
## pixel tread teeth, sparks and dust run along the track bottom.

const FLOOR_Y := 310.0
const HULL_CROP := Rect2(0, 0, 220, 94)
const TRACK_CROP := Rect2(0, 86, 220, 34)
## Hull pivot = rear bottom of the hull, so recoil lifts the gun end (the front).
const HULL_PIVOT := Vector2(96, -26)
const MUZZLE_PX := Vector2(2, 43)
const EXHAUST_PX := Vector2(212, 52)
const TREAD_LEFT := -86.0
const TREAD_RIGHT := 102.0
const TREAD_SPACING := 6.0
const PITCH_K := 170.0
const PITCH_DAMP := 8.0

enum State { DORMANT, ENTRY, IDLE, MORTAR, CHARGE_WINDUP, CHARGE, RECOVER, STAGGER, DYING, DEAD }

@export var entry_distance := 240.0
@export var entry_speed := 360.0
@export var idle_time := 1.0
@export var mortar_warning := 0.7
@export var mortar_recover := 0.8
@export var charge_windup := 0.7
@export var charge_speed := 430.0
@export var charge_distance := 190.0
@export var charge_recover := 0.9

var state := State.DORMANT
var _home_x := 0.0
var _t := 0.0
var _attack_cycle := 0
var _charge_target_x := 0.0
var _track_spark_t := 0.0
var rig: BossRig
var _anim_t := 0.0
var _last_x := 0.0
var _speed := 0.0
var _tread_scroll := 0.0
## Hull pitch spring (radians, + = nose up) and backward recoil shove (px).
var pitch := 0.0
var _pitch_v := 0.0
var _shove := 0.0
var _smoke_t := 0.0
var _dust_t := 0.0

@onready var anim: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super()
	uses_gravity = false
	alert_time = 0.0
	_home_x = global_position.x
	state = State.DORMANT
	visible = false
	anim.play(&"idle")
	add_to_group(&"boss_tank")
	rig = BossRig.new()
	add_child(rig)
	move_child(rig, anim.get_index() + 1)
	rig.setup(anim, [
		{"name": &"tracks", "crop": TRACK_CROP, "pivot": Vector2.ZERO},
		{"name": &"hull", "crop": HULL_CROP, "pivot": HULL_PIVOT},
	])
	rig.draw_overlay = _draw_rig_fx
	_last_x = global_position.x


func set_active(on: bool) -> void:
	if not on or state != State.DORMANT:
		return
	active = true
	state = State.ENTRY
	global_position.x = _home_x + entry_distance
	visible = true
	anim.play(&"drive")
	AudioManager.play_sfx(&"tank_board", 0.0, -3.0)


func get_aim_point() -> Vector2:
	return global_position + Vector2(0, -52)


func take_damage(amount: int, source := Vector2.INF) -> bool:
	if state in [State.DORMANT, State.ENTRY, State.DYING, State.DEAD]:
		return false
	return super(amount, source)


func _enemy_process(delta: float) -> void:
	match state:
		State.ENTRY:
			_emit_track_sparks(delta)
			global_position.x = move_toward(global_position.x, _home_x, entry_speed * delta)
			if is_equal_approx(global_position.x, _home_x):
				_enter(State.IDLE, idle_time)
		State.IDLE:
			_t -= delta
			if _t <= 0.0:
				_attack_cycle += 1
				if _attack_cycle % 2 == 1:
					fire_mortar()
				else:
					begin_charge()
		State.MORTAR:
			_t -= delta
			if _t <= 0.0:
				_enter(State.RECOVER, mortar_recover)
		State.CHARGE_WINDUP:
			_t -= delta
			if _t <= 0.0:
				state = State.CHARGE
				anim.play(&"drive")
				AudioManager.play_sfx(&"tank_board", 0.0, -1.0)
				_pitch_v -= 0.5  # lurch forward off the line
				for i in 3:
					_exhaust_puff(1.3)
		State.CHARGE:
			_emit_track_sparks(delta)
			var remaining := absf(_charge_target_x - global_position.x)
			global_position.x = move_toward(global_position.x, _charge_target_x, charge_speed * delta)
			if remaining <= charge_speed * delta or is_equal_approx(global_position.x, _charge_target_x):
				_enter(State.RECOVER, charge_recover)
		State.RECOVER:
			_t -= delta
			if _t <= 0.0:
				_enter(State.IDLE, idle_time)
		State.STAGGER:
			_t -= delta
			if _t <= 0.0 and not is_interrupted():
				_enter(State.IDLE, 0.4)


func fire_mortar() -> BossShell:
	var player := get_player()
	var target_x := player.global_position.x if player else global_position.x - 300.0
	var zone := get_parent() as Node2D
	if zone is CombatZone:
		target_x = clampf(target_x, zone.global_position.x + 70.0, zone.global_position.x + 570.0)
	state = State.MORTAR
	_t = mortar_warning + 0.1
	anim.play(&"idle")
	AudioManager.play_sfx(&"overdrive", 0.05, -8.0)
	_gun_recoil()
	return BossShell.fire(HitSpark.fx_parent(self), global_position + Vector2(-108, -78), Vector2(target_x, FLOOR_Y), mortar_warning)


func begin_charge() -> void:
	var player := get_player()
	var direction := -1.0 if player == null or player.global_position.x < global_position.x else 1.0
	var zone := get_parent() as Node2D
	var lower := _home_x - charge_distance
	var upper := _home_x + charge_distance
	if zone is CombatZone:
		lower = zone.global_position.x + 80.0
		upper = zone.global_position.x + 560.0
	_charge_target_x = clampf(global_position.x + direction * charge_distance, lower, upper)
	state = State.CHARGE_WINDUP
	_t = charge_windup
	anim.play(&"drive")
	FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(-36, -36), "BRACE!", PixelFont.Style.RED)


func _enter(next: State, duration: float) -> void:
	state = next
	_t = duration
	if next == State.IDLE:
		anim.play(&"idle")
		velocity = Vector2.ZERO


func _emit_track_sparks(delta: float) -> void:
	_track_spark_t -= delta
	if _track_spark_t > 0.0:
		return
	_track_spark_t = 0.08
	var at := global_position + Vector2(randf_range(-82.0, 82.0), -5.0)
	var parent := HitSpark.fx_parent(self)
	HitSpark.spawn(parent, at, Color("ff9a32"))
	ShellCasing.eject_custom(parent, at, Vector2(randf_range(-120.0, 120.0), randf_range(-220.0, -120.0)), Explosion.SCRAP)


func _on_interrupted() -> void:
	if state in [State.IDLE, State.MORTAR, State.CHARGE_WINDUP, State.CHARGE, State.RECOVER]:
		state = State.STAGGER
		_t = maxf(_stun, 0.2)
		anim.play(&"idle")
		FloatingText.spawn(HitSpark.fx_parent(self), get_aim_point() + Vector2(-20, -32), "BREAK!", PixelFont.Style.GOLD)


func die() -> void:
	if _dead:
		return
	_dead = true
	active = false
	state = State.DYING
	anim.play(&"wreck")
	remove_from_group(&"enemy")
	if hitbox:
		hitbox.set_deferred("monitoring", false)
	collision_layer = 0
	var parent := HitSpark.fx_parent(self)
	var awarded := Game.report_kill(points, global_position)
	FloatingText.spawn(parent, get_aim_point() + Vector2(0, -34), "+%d" % awarded)
	AudioManager.play_sfx(&"boss_death")
	for i in 6:
		var at := global_position + Vector2(randf_range(-74.0, 62.0), randf_range(-64.0, -8.0))
		Explosion.spawn_fx(parent, at, randf_range(0.65, 1.15), 0.38)
		if i < 5:
			await get_tree().create_timer(0.11).timeout
	if not is_inside_tree():
		return
	state = State.DEAD
	died.emit()
	queue_free()

# --- Track + suspension motion (BossRig) -----------------------------------------------

func gun_muzzle() -> Vector2:
	return to_global(rig.part_point(&"hull", MUZZLE_PX))


## Main gun: rear up + shove back (spring brings it slamming down), huge flash + smoke.
func _gun_recoil() -> void:
	_pitch_v += 1.0
	_shove = 6.0
	var at := gun_muzzle()
	var parent := HitSpark.fx_parent(self)
	var fx := OneShotFx.spawn(parent, OneShotFx.MUZZLE_FLASH, at, PI, false, FxArt.MUZZLE_PIVOT, 6)
	if fx:
		fx.scale = Vector2.ONE * 2.6
		fx.modulate = Color(1.0, 0.8, 0.45)
	for i in 4:
		var puff := OneShotFx.spawn(parent, OneShotFx.SMOKE, at + Vector2(randf_range(-14, 4), randf_range(-8, 8)), 0.0, false, Vector2.ZERO, 5)
		if puff:
			puff.scale = Vector2.ONE * randf_range(1.0, 1.6)
			puff.speed_scale = 0.5
			puff.modulate = Color(0.35, 0.32, 0.3, 0.85)
			puff.create_tween().tween_property(puff, "position", puff.position + Vector2(randf_range(-40, -10), randf_range(-26, -6)), 0.9)
	ScrollCamera.shake_at(self, 0.25)


func _exhaust_puff(size := 1.0) -> void:
	var puff := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE, to_global(rig.part_point(&"hull", EXHAUST_PX)), 0.0, false, Vector2.ZERO, 3)
	if puff:
		puff.scale = Vector2.ONE * randf_range(0.6, 0.9) * size
		puff.speed_scale = 0.6
		puff.modulate = Color(0.1, 0.09, 0.09, 0.9)
		puff.create_tween().tween_property(puff, "position", puff.position + Vector2(randf_range(10, 24), randf_range(-34, -20)), 0.9)


func is_winding_up() -> bool:
	return state == State.CHARGE_WINDUP


func _process(delta: float) -> void:
	if rig == null or not visible:
		return
	_anim_t += delta
	var vx := BossRig.frame_velocity(global_position.x - _last_x, delta)
	_last_x = global_position.x
	_speed = lerpf(_speed, absf(vx), minf(delta * 10.0, 1.0))
	_tread_scroll = fposmod(_tread_scroll + vx * delta, TREAD_SPACING * 2.0)
	var moving := _speed > 8.0 and state < State.DYING
	# Pitch spring toward a nose-dip bias while winding up a charge.
	var bias := -0.035 if is_winding_up() else 0.0
	_pitch_v += (-(pitch - bias) * PITCH_K - _pitch_v * PITCH_DAMP) * delta
	pitch += _pitch_v * delta
	_shove = move_toward(_shove, 0.0, delta * 18.0)
	var engine := -1.0 if int(_anim_t * 30.0) % 2 == 0 and state < State.DYING else 0.0
	var bump := absf(sin(_anim_t * 15.0)) if moving else 0.0
	var squash := Vector2(1.0, 1.0 - 0.03 * bump)
	var shake := Vector2.ZERO
	if is_winding_up():
		shake.x = randi_range(-1, 1)
	rig.pose(&"hull", Vector2(_shove, engine - bump * 1.5) + shake, pitch, squash)
	rig.pose(&"tracks")
	# Exhaust: lazy idle smoke, black pouring smoke while winding up.
	_smoke_t -= delta
	if _smoke_t <= 0.0 and state < State.DYING:
		_smoke_t = 0.06 if is_winding_up() else (0.25 if moving else 0.7)
		_exhaust_puff(1.2 if is_winding_up() else 0.8)
	if moving:
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.1
			var at := global_position + Vector2(randf_range(TREAD_LEFT, TREAD_RIGHT), -3.0)
			var puff := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE, at, 0.0, false, Vector2.ZERO, 3)
			if puff:
				puff.scale = Vector2.ONE * 0.6
				puff.modulate = Color(0.7, 0.62, 0.52, 0.7)
			if randf() < 0.5:
				HitSpark.spawn(HitSpark.fx_parent(self), at, Color("ff9a32"))


## Scrolling tread teeth along the bottom run and the top return run of the tracks.
func _draw_rig_fx(ci: Node2D) -> void:
	if state >= State.DYING:
		return
	var x := TREAD_LEFT + _tread_scroll
	var i := 0
	while x < TREAD_RIGHT:
		var light := i % 2 == 0
		ci.draw_rect(Rect2(roundf(x), -5, 3, 3), Color("2a2620") if light else Color("6a5e4a"))
		ci.draw_rect(Rect2(roundf(x), -5, 3, 1), Color("8a7c60") if light else Color("3a342a"))
		var top_x := TREAD_RIGHT - (x - TREAD_LEFT) + TREAD_LEFT
		ci.draw_rect(Rect2(roundf(top_x), -31, 2, 2), Color("4a4236") if light else Color("7a6c52"))
		x += TREAD_SPACING
		i += 1
