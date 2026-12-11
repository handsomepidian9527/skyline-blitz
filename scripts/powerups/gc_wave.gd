class_name GcWave
extends Node2D
## Java GC shockwave: expanding pixel ring + "SYSTEM.GC()" callout.

const LIFE := 0.45
const MAX_R := 360.0

var _t := 0.0


static func spawn(parent: Node, at: Vector2) -> void:
	var w := GcWave.new()
	parent.add_child(w)
	w.global_position = at
	FloatingText.spawn(parent, at + Vector2(0, -95), "SYSTEM.GC()", PixelFont.Style.CYAN)


func _ready() -> void:
	z_index = 25


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var r := MAX_R * (1.0 - pow(1.0 - k, 3.0))
	var a := 1.0 - k
	var segs := 48
	for i in segs:
		var ang := TAU * i / segs
		var p := Vector2.from_angle(ang) * r
		draw_rect(Rect2(p.round() - Vector2(3, 3), Vector2(6, 6)), Color(0.6, 1.0, 1.0, a))
		draw_rect(Rect2((p * 0.92).round() - Vector2(2, 2), Vector2(4, 4)), Color(1, 1, 1, a * 0.7))
