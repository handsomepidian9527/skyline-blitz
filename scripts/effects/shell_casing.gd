class_name ShellCasing
extends Sprite2D
## Brass casing ejected backwards from the gun. Spins, bounces once or twice on solid ground, fades.

const TEX := preload("res://assets/sprites/fx/shell.png")
const GRAVITY := 1200.0
const LIFE := 0.9

var velocity := Vector2.ZERO
var custom_texture: Texture2D
var _age := 0.0
var _spin := 0.0
var _bounces := 0


## Generic spinning debris (crate chips etc.) using a 4-frame horizontal strip.
static func eject_custom(parent: Node, global_pos: Vector2, vel: Vector2, tex: Texture2D) -> void:
	if parent == null:
		return
	var s := ShellCasing.new()
	s.velocity = vel
	s.custom_texture = tex
	parent.add_child(s)
	s.global_position = global_pos


static func eject(parent: Node, global_pos: Vector2, facing: int) -> void:
	if parent == null:
		return
	var s := ShellCasing.new()
	s.velocity = Vector2(-facing * randf_range(55.0, 120.0), randf_range(-230.0, -160.0))
	parent.add_child(s)
	s.global_position = global_pos


func _ready() -> void:
	texture = custom_texture if custom_texture else TEX
	hframes = 4
	z_index = 4
	_spin = randf() * 4.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	velocity.y += GRAVITY * delta
	var motion := velocity * delta
	if velocity.y > 0.0 and _bounces < 2:
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + motion + Vector2(0, 2), Layers.WORLD | Layers.PLATFORM)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if hit:
			global_position = hit.position - Vector2(0, 2)
			velocity = Vector2(velocity.x * 0.5, -velocity.y * 0.35)
			_bounces += 1
			motion = Vector2.ZERO
	global_position += motion
	_spin += delta * (24.0 if _bounces == 0 else 10.0)
	frame = int(_spin) % 4
	if _age > LIFE - 0.25:
		modulate.a = (LIFE - _age) / 0.25
