class_name EnemyPara
extends EnemyBug
## Parachute Bug (drop pod trooper): when its combat zone activates it waits `drop_delay`,
## then floats down from above the screen under a striped canopy, swaying and spitting shots
## at the hero - aim up (W) to pick it off. On landing the canopy detaches and it fights as
## a normal Bug crawler.

const CANOPY_TEX := preload("res://assets/sprites/units/para_canopy.png")
## World y the drop starts from (screen top is y = 0).
const START_Y := -40.0

@export var drop_speed := 62.0
@export var drop_delay := 0.0
@export var sway := 26.0
@export var spit_interval := 1.5
@export var spit_speed := 115.0

var dropping := true
var landed := false
var _wait := 0.0
var _sway_t := 0.0
var _spit_t := 0.8
var _base_x := 0.0
var _canopy: Sprite2D


func _ready() -> void:
	super()
	alert_time = 0.0
	uses_gravity = false
	_base_x = position.x
	position.y = START_Y
	_wait = drop_delay
	_canopy = Sprite2D.new()
	_canopy.name = "Canopy"
	_canopy.texture = CANOPY_TEX
	_canopy.centered = true
	_canopy.position = Vector2(0, -38 - V4Art.CANOPY_SIZE.y * 0.5)
	add_child(_canopy)
	visible = false


func is_dropping() -> bool:
	return dropping


func _enemy_process(delta: float) -> void:
	if not dropping:
		super(delta)
		return
	if not active:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if not visible:
		visible = true
		AudioManager.play_sfx(&"parachute", 0.1, -4.0)
	_sway_t += delta
	var target_x := _base_x + sin(_sway_t * 1.6) * sway
	velocity.x = (target_x - position.x) * 3.0
	velocity.y = drop_speed * (0.4 if is_interrupted() else 1.0)
	_canopy.rotation = sin(_sway_t * 1.6 + 0.6) * 0.18
	var anim := sprite as AnimatedSprite2D
	if anim:
		var p0 := get_player()
		if p0:
			anim.flip_h = p0.global_position.x < global_position.x
		anim.speed_scale = 0.4
	move_and_slide()
	var p := get_player()
	if p and not is_interrupted() and ScrollCamera.is_on_screen(self, get_aim_point(), -8.0):
		_spit_t -= delta
		if _spit_t <= 0.0:
			_spit_t = spit_interval
			var at := global_position + Vector2(0, -10)
			EnemyBullet.fire(HitSpark.fx_parent(self), at, (p.global_position + Vector2(0, -40) - at).normalized(), spit_speed)
			AudioManager.play_sfx(&"enemy_shoot", 0.1, -6.0)
	if is_on_floor():
		_land()


func _land() -> void:
	dropping = false
	landed = true
	uses_gravity = true
	var c := _canopy
	_canopy = null
	var parent := HitSpark.fx_parent(self)
	var at := c.global_position
	remove_child(c)
	c.position = at
	parent.add_child(c)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position", at + Vector2(randf_range(-30, 30), 30), 0.8)
	tw.tween_property(c, "scale:y", 0.3, 0.8)
	tw.tween_property(c, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(c.queue_free)
	state = State.RECOVER
	_t = 0.3
