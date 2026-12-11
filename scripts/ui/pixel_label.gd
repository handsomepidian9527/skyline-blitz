@tool
class_name PixelLabel
extends Control
## Arcade bitmap-font label (see PixelFont). Integer scale keeps pixels crisp.

enum Align { LEFT, RIGHT, CENTER }

@export_multiline var text := "1UP":
	set(v):
		if v == text:
			return
		text = v
		_refresh()
@export var style: PixelFont.Style = PixelFont.Style.GOLD:
	set(v):
		style = v
		_refresh()
@export_range(1, 4) var pixel_scale := 1:
	set(v):
		pixel_scale = v
		_refresh()
@export var align := Align.LEFT:
	set(v):
		align = v
		queue_redraw()

var _tex: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh()


func _refresh() -> void:
	var img := PixelFont.render(text, style)
	if _tex == null or Vector2i(_tex.get_size()) != img.get_size():
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	custom_minimum_size = Vector2(img.get_size()) * pixel_scale
	queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var s := _tex.get_size() * pixel_scale
	var x := 0.0
	match align:
		Align.RIGHT: x = size.x - s.x
		Align.CENTER: x = roundf((size.x - s.x) * 0.5)
	draw_texture_rect(_tex, Rect2(Vector2(x, 0), s), false)
