class_name FleeingGrunt
extends Node2D
## Pure show: a panicked trooper thrown out of a collapsing server tower. Hops out, then
## sprints away from the hero with flailing arms. Not an enemy (no group, no collision,
## no score); frees itself once it has left the screen.

const FRAMES := preload("res://assets/sprites/units/trooper_frames.tres")
const GRAVITY := 1100.0
const LIFETIME := 6.0
const OFFSCREEN_MARGIN := 40.0

@export var run_speed := 185.0

var direction := 1
var ground_y := 0.0
var _vel := Vector2.ZERO
var _age := 0.0
var _airborne := true
var _sprite: AnimatedSprite2D


## `at` = where it pops out (global), `floor_y` = global y of the ground it lands on.
static func spawn(parent: Node, at: Vector2, floor_y: float, dir: int, hop := Vector2(70, -260)) -> FleeingGrunt:
	var g := FleeingGrunt.new()
	g.direction = 1 if dir >= 0 else -1
	g.ground_y = floor_y
	g._vel = Vector2(hop.x * g.direction, hop.y)
	parent.add_child(g)
	g.global_position = at
	return g


func _ready() -> void:
	add_to_group(&"fleeing_grunt")
	z_index = 1
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.position = Vector2(0, -V4Art.TROOPER_SIZE.y * 0.5)
	_sprite.flip_h = direction < 0
	_sprite.speed_scale = 1.6
	_sprite.play(&"exposed")
	add_child(_sprite)


func is_airborne() -> bool:
	return _airborne


func _physics_process(delta: float) -> void:
	_age += delta
	if _airborne:
		_vel.y += GRAVITY * delta
		global_position += _vel * delta
		if _vel.y > 0.0 and global_position.y >= ground_y:
			global_position.y = ground_y
			_airborne = false
			_vel = Vector2(run_speed * direction, 0.0)
	else:
		global_position.x += _vel.x * delta
		_sprite.position.y = -V4Art.TROOPER_SIZE.y * 0.5 - absf(sin(_age * 18.0)) * 2.0
	if _age > LIFETIME - 0.5:
		modulate.a = maxf((LIFETIME - _age) / 0.5, 0.0)
	if _age >= LIFETIME or (_age > 0.4 and not ScrollCamera.is_on_screen(self, global_position + Vector2(0, -40), OFFSCREEN_MARGIN)):
		queue_free()
