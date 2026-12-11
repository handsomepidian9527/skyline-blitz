class_name GlitchDot
extends Node2D
## One pixel of the BREAK bomb's electronic trail: a tiny cyan / purple / white square that
## drifts and fades.

const COLORS: Array[Color] = [Color("5af0ff"), Color("d050ff"), Color("ffffff"), Color("5af0ff")]

var vel := Vector2.ZERO
var size := 3.0
var color := Color.WHITE
var life := 0.3
var _t := 0.0


static func spawn(parent: Node, at: Vector2) -> GlitchDot:
	var d := GlitchDot.new()
	d.color = COLORS[randi() % COLORS.size()]
	d.size = float(randi_range(2, 4))
	d.vel = Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 20.0))
	d.life = randf_range(0.2, 0.38)
	parent.add_child(d)
	d.global_position = at + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))
	return d


func _ready() -> void:
	z_index = 3
	add_to_group(&"glitch_dot")


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	position += vel * delta
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - _t / life
	draw_rect(Rect2(Vector2.ZERO.round() - Vector2(size, size) * 0.5, Vector2(size, size)), Color(color, a))
