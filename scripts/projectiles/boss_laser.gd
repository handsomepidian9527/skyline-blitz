class_name BossLaser
extends Area2D
## Brief high/low lane laser; its telegraph is shown by LaneWarning before this is spawned.

const BEAM_WIDTH := 12.0

var lane: StringName = &"high"
var beam_length := 560.0
var active_time := 0.7
var damage := 1
var _age := 0.0
var _hit_players: Dictionary = {}


static func fire(parent: Node, at: Vector2, lane_id: StringName, length := 560.0, duration := 0.7) -> BossLaser:
	var laser := BossLaser.new()
	laser.lane = lane_id
	laser.beam_length = length
	laser.active_time = duration
	laser.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(laser)
	return laser


func _ready() -> void:
	z_index = 8
	collision_layer = 0
	collision_mask = Layers.PLAYER
	add_to_group(&"boss_laser")
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(beam_length, BEAM_WIDTH)
	shape.shape = rectangle
	shape.position = Vector2(-beam_length * 0.5, 0)
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	if _age >= active_time:
		queue_free()
	else:
		queue_redraw()


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group(&"player") or _hit_players.has(body.get_instance_id()):
		return
	_hit_players[body.get_instance_id()] = true
	if body.has_method("take_damage"):
		body.take_damage(damage, global_position)


func _draw() -> void:
	var fade := 0.7 + 0.3 * sin(_age * 36.0)
	draw_line(Vector2.ZERO, Vector2(-beam_length, 0), Color(1.0, 0.08, 0.12, fade * 0.55), 14.0)
	draw_line(Vector2.ZERO, Vector2(-beam_length, 0), Color(1.0, 0.24, 0.25, fade), 7.0)
	draw_line(Vector2.ZERO, Vector2(-beam_length, 0), Color(1.0, 0.9, 0.78, fade), 2.0)