class_name HomingMissile
extends Area2D
## Small, destructible missile with limited turn rate and a finite flight lifetime.

const MAX_HP := 1

@export var speed := 178.0
@export var turn_rate := 2.25
@export var lifetime := 4.2
@export var damage := 1

var target: Player
var direction := Vector2.LEFT
var hp := MAX_HP
var _age := 0.0
var _spent := false


static func spawn(parent: Node, at: Vector2, target_player: Player = null) -> HomingMissile:
	var missile := HomingMissile.new()
	missile.target = target_player
	missile.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(missile)
	return missile


func _ready() -> void:
	collision_layer = Layers.ENEMY | Layers.ENEMY_PROJECTILE
	collision_mask = Layers.PLAYER | Layers.WORLD
	monitoring = true
	monitorable = true
	add_to_group(&"homing_missile")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	if target == null:
		target = _nearest_player()


func can_be_hit() -> bool:
	return not _spent and hp > 0 and ScrollCamera.is_on_screen(self, global_position, 18.0)


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if amount <= 0 or not can_be_hit():
		return false
	hp -= amount
	Game.report_hit(amount)
	if hp <= 0:
		pop()
	return true


func _physics_process(delta: float) -> void:
	if _spent:
		return
	_age += delta
	if _age >= lifetime:
		pop()
		return
	if not is_instance_valid(target) or target.is_dead:
		target = _nearest_player()
	if is_instance_valid(target):
		var desired := (target.global_position + Vector2(0, -24) - global_position).normalized()
		var turn := clampf(direction.angle_to(desired), -turn_rate * delta, turn_rate * delta)
		direction = direction.rotated(turn).normalized()
	global_position += direction * speed * delta
	rotation = direction.angle()
	queue_redraw()


func _nearest_player() -> Player:
	var best: Player
	var best_d := INF
	for candidate in get_tree().get_nodes_in_group(&"player"):
		if candidate is Player and not candidate.is_dead:
			var d := global_position.distance_squared_to(candidate.global_position)
			if d < best_d:
				best = candidate
				best_d = d
	return best


func _on_body_entered(body: Node) -> void:
	if body is Player:
		body.take_damage(damage, global_position)
		pop()
	elif body is CollisionObject2D and (body as CollisionObject2D).collision_layer & Layers.WORLD:
		pop()


func pop() -> void:
	if _spent:
		return
	_spent = true
	HitSpark.spawn(HitSpark.fx_parent(self), global_position, Color("ff6a8a"))
	queue_free()


func _draw() -> void:
	draw_line(Vector2(8, 0), Vector2(-5, 0), Color("ffb64a"), 3.0)
	draw_rect(Rect2(-5, -3, 10, 6), Color("9f2430"))
	draw_rect(Rect2(-2, -2, 4, 4), Color("ffd24a"))