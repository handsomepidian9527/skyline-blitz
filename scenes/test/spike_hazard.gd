@tool
extends Area2D
## Damages the player on contact. Used in the test level to verify health / i-frames.
## Origin = bottom-left; spikes grow upward.

const TEX := preload("res://assets/sprites/world/spikes.png")

@export var width := 32.0:
	set(v):
		width = v
		queue_redraw()
		_update_shape()
@export var damage := 1


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	collision_layer = Layers.HAZARD
	collision_mask = Layers.PLAYER
	_update_shape()


func _update_shape() -> void:
	var cs := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 8)
	cs.shape = rect
	cs.position = Vector2(width * 0.5, -4)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(damage, global_position + Vector2(width * 0.5, 0))


func _draw() -> void:
	var h := float(TEX.get_height())
	draw_texture_rect(TEX, Rect2(0, -h, width, h), true)
