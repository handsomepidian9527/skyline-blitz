class_name AimReticle
extends Node2D
## Python auto-aim lock-on marker drawn over the current target.

var target: Node2D
var _t := 0.0


func _ready() -> void:
	top_level = true
	z_index = 22
	visible = false


func _process(delta: float) -> void:
	_t += delta
	visible = is_instance_valid(target)
	if visible:
		global_position = target.global_position + Vector2(0, -40)
		queue_redraw()


func _draw() -> void:
	var c := Color("5cf28a")
	var r := 16.0 + 2.0 * sin(_t * 10.0)
	# Four L-shaped corner brackets around the target.
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var corner := (s * r).round()
		var hx := 0.0 if s.x < 0 else -6.0
		var hy := 0.0 if s.y < 0 else -2.0
		draw_rect(Rect2(corner.x + hx, corner.y + hy, 6, 2), c)
		var vx := 0.0 if s.x < 0 else -2.0
		var vy := 0.0 if s.y < 0 else -6.0
		draw_rect(Rect2(corner.x + vx, corner.y + vy, 2, 6), c)
	draw_rect(Rect2(-1, -1, 2, 2), c)
