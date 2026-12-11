@tool
class_name KeyHints
extends Control
## A centered row of keycap icons + action names, readable in 3 seconds at an expo booth.
## Each hint: [Array[String] keys, String action].

@export var hints: Array = [
	[["A", "D"], "MOVE"], [["SPACE"], "JUMP"], [["J"], "SHOOT"], [["Q"], "BREAK BOMB"], [["E"], "AI OVERDRIVE"], [["K"], "PAUSE"],
]
@export var gap := 14.0

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _layout_width() -> float:
	var w := 0.0
	for h: Array in hints:
		for k: String in h[0]:
			w += maxf(UiKit.text_tex(k, PixelFont.Style.SILVER).get_width() + 8.0, 16.0) + 2.0
		w += UiKit.text_tex(h[1], PixelFont.Style.GOLD).get_width() + 4.0 + gap
	return w - gap


func _draw() -> void:
	var x := roundf((size.x - _layout_width()) * 0.5)
	var beat := int(_t * 2.0) % hints.size()
	for i in hints.size():
		var h: Array = hints[i]
		for k: String in h[0]:
			x += UiKit.keycap(self, Vector2(x, 0), k, i == beat) + 2.0
		var lt := UiKit.text_tex(h[1], PixelFont.Style.GOLD)
		draw_texture(lt, Vector2(x + 2.0, 4))
		x += lt.get_width() + 4.0 + gap
