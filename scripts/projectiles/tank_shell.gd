class_name TankShell
extends Node2D
## Py-Slug main cannon shell (Q in the tank, costs one BOMB): heavy arcing shot that bursts on
## the first wall / floor / enemy it touches.

const GRAVITY := 900.0
const RADIUS := 78.0
const DAMAGE := 9

var velocity := Vector2.ZERO
var _age := 0.0


static func fire(parent: Node, at: Vector2, vel: Vector2) -> TankShell:
	var s := TankShell.new()
	s.velocity = vel
	s.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(s)
	return s


func _ready() -> void:
	z_index = 4
	add_to_group(&"tank_shell")


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y += GRAVITY * delta
	var motion := velocity * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + motion, Layers.WORLD | Layers.ENEMY)
	q.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit or _age > 4.0:
		_burst(hit.position if hit else global_position)
		return
	global_position += motion
	rotation = velocity.angle()
	if int(_age * 60.0) % 2 == 0:
		GlitchDot.spawn(get_parent(), global_position).color = Color("ffd24a")
	queue_redraw()


func _burst(at: Vector2) -> void:
	Explosion.spawn(get_parent(), at, RADIUS, DAMAGE, 0.6, false)
	Explosion.spawn_fx(get_parent(), at + Vector2(0, -10), 1.3, 0.45)
	Game.hitstop(2)
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(-9, -4, 14, 8), Color("10121a"))
	draw_rect(Rect2(-8, -3, 12, 6), Color("f0c828"))
	draw_rect(Rect2(3, -3, 4, 6), Color("2f6fd0"))
	draw_rect(Rect2(-14, -2, 5, 4), Color(1.0, 0.55, 0.1, 0.8))
