class_name LoadingBar
extends Node2D
## Java pickup gag: "LOADING DEPENDENCIES..." over the hero's head with a progress bar that
## stalls and jumps like a real dependency resolver. Lives for `duration` seconds.

const W := 96
const H := 7
const STEPS := [0.0, 0.08, 0.11, 0.11, 0.34, 0.36, 0.61, 0.62, 0.62, 0.93, 1.0]

var duration := 1.0
var position_offset := Vector2(0, -128)
var _t := 0.0
var _label: Sprite2D
var _percent: Sprite2D
var _last_pct := -1


func _ready() -> void:
	z_index = 30
	_label = Sprite2D.new()
	_label.texture = ImageTexture.create_from_image(PixelFont.render("LOADING DEPENDENCIES...", PixelFont.Style.SILVER))
	_label.position = Vector2(0, -14)
	add_child(_label)
	_percent = Sprite2D.new()
	_percent.position = Vector2(W * 0.5 + 18, 3)
	add_child(_percent)


func progress() -> float:
	var k := clampf(_t / duration, 0.0, 1.0) * (STEPS.size() - 1)
	var i := mini(int(k), STEPS.size() - 2)
	return lerpf(STEPS[i], STEPS[i + 1], k - i)


func _process(delta: float) -> void:
	# Stay above the hero but never run off the screen edge.
	var parent := get_parent() as Node2D
	if parent:
		var want := parent.global_position + position_offset
		global_position = Vector2(FloatingText.clamp_to_view(self, want.x, 86.0), want.y)
	_t += delta
	if _t >= duration:
		queue_free()
		return
	var pct := int(progress() * 100.0)
	if pct != _last_pct:
		_last_pct = pct
		_percent.texture = ImageTexture.create_from_image(PixelFont.render("%d%%" % pct, PixelFont.Style.GOLD))
	queue_redraw()


func _draw() -> void:
	var x0 := -W * 0.5
	draw_rect(Rect2(x0 - 2, -2, W + 4, H + 4), Color("1a0f14"))
	draw_rect(Rect2(x0 - 1, -1, W + 2, H + 2), Color("8a94ac"))
	draw_rect(Rect2(x0, 0, W, H), Color("15122a"))
	var fill := floorf(W * progress() / 4.0) * 4.0
	for x in range(0, int(fill), 4):
		draw_rect(Rect2(x0 + x, 0, 3, H), Color("ff9a2a"))
		draw_rect(Rect2(x0 + x, 0, 3, 2), Color("ffd070"))
