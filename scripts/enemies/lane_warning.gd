class_name LaneWarning
extends Node2D
## Boss attack telegraph: a flashing dashed line across the lane the next orb volley will use,
## with a DUCK! / JUMP! hint, so every barrage can be read before it is fired.

var lane_y := 0.0
var from_x := 0.0
var label := "DUCK!"
var ray_mode := false
var ray_start := Vector2.ZERO
var ray_direction := Vector2.LEFT
var ray_length := 620.0
var _t := 0.0
var _tex: Texture2D


func _ready() -> void:
	z_index = 20
	top_level = true
	add_to_group(&"lane_warning")
	_tex = UiKit.text_tex(label, PixelFont.Style.RED if label == "DUCK!" else PixelFont.Style.GOLD)


func configure_ray(start: Vector2, direction: Vector2, length: float, prompt := "DODGE!") -> void:
	ray_mode = true
	ray_start = start
	ray_direction = direction.normalized()
	ray_length = length
	label = prompt


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(_t * 28.0))
	var col := Color(1.0, 0.25, 0.3, pulse) if label in ["DUCK!", "DODGE!"] else Color(1.0, 0.85, 0.2, pulse)
	if ray_mode:
		var offset := -fmod(_t * 220.0, 24.0)
		while offset < ray_length:
			var start := ray_start + ray_direction * maxf(offset, 0.0)
			var finish := ray_start + ray_direction * minf(offset + 12.0, ray_length)
			if offset + 12.0 >= 0.0:
				draw_line(start, finish, col, 3.0)
			offset += 24.0
		if _tex:
			draw_texture(_tex, ray_start + ray_direction * 42.0 + Vector2(8.0, -18.0))
		return
	var left := from_x - 700.0
	if cam:
		left = cam.get_screen_center_position().x - get_viewport_rect().size.x * 0.5 / cam.zoom.x
	# Always visible (pulsing brightness, never fully off) so the lane can't be missed.
	var on := true
	var x := from_x
	var off := fmod(_t * 220.0, 16.0)
	while x > left:
		if on:
			draw_rect(Rect2(x - 10.0 - off, lane_y - 1.0, 10.0, 3.0), col)
		x -= 16.0
	# Hint label + chevrons near the left edge where the player stands.
	if on:
		var lx := left + 56.0
		draw_texture(_tex, Vector2(lx, lane_y - (22.0 if label == "DUCK!" else -8.0)))
