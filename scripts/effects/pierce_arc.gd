class_name PierceArc
extends Node2D
## Brief blue-white electric arc connecting consecutive targets pierced by the C++ Rail Cannon.

const DURATION := 0.22

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _points: PackedVector2Array = PackedVector2Array()
var _left := DURATION


static func spawn(parent: Node, from_pos: Vector2, to_pos: Vector2) -> PierceArc:
	var arc := PierceArc.new()
	arc._from = from_pos
	arc._to = to_pos
	parent.add_child(arc)
	return arc


func _ready() -> void:
	z_index = 12
	top_level = true
	add_to_group(&"pierce_arc")
	_rebuild_points()


func _rebuild_points() -> void:
	var pts := PackedVector2Array()
	var segs := 6
	var diff := _to - _from
	var perp := Vector2(-diff.y, diff.x).normalized() if diff.length_squared() > 1.0 else Vector2.UP
	pts.append(_from)
	for i in range(1, segs):
		var t := float(i) / float(segs)
		var jitter := randf_range(-9.0, 9.0)
		pts.append(_from.lerp(_to, t) + perp * jitter)
	pts.append(_to)
	_points = pts


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	if Engine.get_process_frames() % 2 == 0:
		_rebuild_points()
	queue_redraw()


func _draw() -> void:
	if _points.size() < 2:
		return
	var a := clampf(_left / DURATION, 0.0, 1.0)
	draw_polyline(_points, Color(0.2, 0.72, 1.0, 0.65 * a), 4.0)
	draw_polyline(_points, Color(0.88, 0.98, 1.0, 0.95 * a), 1.5)
