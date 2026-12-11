class_name BossShell
extends Node2D
## A telegraphed mortar shell that follows a ballistic arc and blasts at its marked landing point.

const GRAVITY := 900.0
const HORIZONTAL_SPEED := 260.0
const BLAST_RADIUS := 66.0
const DAMAGE := 1

var target_position := Vector2.ZERO
var warning_time := 0.7
var velocity := Vector2.ZERO
var launched := false
var _warning_left := 0.0
var _spent := false


static func fire(parent: Node, at: Vector2, target: Vector2, warning := 0.7) -> BossShell:
	var shell := BossShell.new()
	shell.target_position = target
	shell.warning_time = warning
	shell._warning_left = warning
	shell.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(shell)
	return shell


func _ready() -> void:
	z_index = 5
	add_to_group(&"boss_shell")


func has_ground_warning() -> bool:
	return not launched and not _spent


func _physics_process(delta: float) -> void:
	if _spent:
		return
	if not launched:
		_warning_left -= delta
		if _warning_left <= 0.0:
			_launch()
		queue_redraw()
		return
	velocity.y += GRAVITY * delta
	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, next, Layers.WORLD)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit:
		_burst(hit.position)
	elif velocity.y > 0.0 and next.y >= target_position.y:
		_burst(target_position)
	else:
		global_position = next
		rotation = velocity.angle()
		GlitchDot.spawn(HitSpark.fx_parent(self), global_position).color = Color("ffd24a")
	queue_redraw()


func _launch() -> void:
	launched = true
	var dx := target_position.x - global_position.x
	var flight_time := maxf(absf(dx) / HORIZONTAL_SPEED, 0.45)
	velocity.x = dx / flight_time
	velocity.y = (target_position.y - global_position.y - 0.5 * GRAVITY * flight_time * flight_time) / flight_time
	rotation = velocity.angle()
	AudioManager.play_sfx(&"enemy_shoot", 0.05, -2.0)


func _burst(at: Vector2) -> void:
	_spent = true
	var parent := HitSpark.fx_parent(self)
	for player in get_tree().get_nodes_in_group(&"player"):
		if player is Player and player.collision_layer & Layers.PLAYER != 0 and not player.is_dead and player.global_position.distance_to(at) <= BLAST_RADIUS:
			player.take_damage(DAMAGE, at)
	Explosion.spawn(parent, at, BLAST_RADIUS, DAMAGE, 0.2, false)
	Explosion.spawn_fx(parent, at, 0.9, 0.35)
	queue_free()


func _draw() -> void:
	if not launched:
		var offset := target_position - global_position
		draw_arc(offset, 18.0, 0.0, TAU, 28, Color(1.0, 0.22, 0.18, 0.9), 2.0)
		draw_line(offset + Vector2(-22, 0), offset + Vector2(22, 0), Color(1.0, 0.55, 0.2, 0.9), 2.0)
		draw_line(offset + Vector2(0, -5), offset + Vector2(0, 5), Color(1.0, 0.55, 0.2, 0.9), 2.0)
	draw_rect(Rect2(-8, -5, 15, 10), Color("11151d"))
	draw_rect(Rect2(-6, -4, 10, 7), Color("d44824"))
	draw_rect(Rect2(3, -3, 5, 6), Color("ffd24a"))
	draw_rect(Rect2(-11, -2, 4, 4), Color("ff9a32"))