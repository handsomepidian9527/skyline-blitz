class_name FloatingText
extends Sprite2D
## Arcade pixel text that pops up, rises and fades ("+200", "GC!", "FOR LOOP!").

const LIFE := 0.9

var text := ""
var _age := 0.0
var _rise := 34.0


static func spawn(parent: Node, at: Vector2, text: String, style: PixelFont.Style = PixelFont.Style.GOLD, scale_px := 1) -> FloatingText:
	var t := FloatingText.new()
	t.text = text
	t.texture = ImageTexture.create_from_image(PixelFont.render(text, style))
	t.scale = Vector2.ONE * scale_px
	t.z_index = 20
	parent.add_child(t)
	var pos := Vector2(clamp_to_view(t, at.x, t.texture.get_width() * 0.5 * scale_px + 4.0), at.y)
	t.global_position = _stagger(t, pos)
	t.add_to_group(&"floating_text")
	return t


## Pushes the new text upward until it no longer overlaps a recent callout.
static func _stagger(t: FloatingText, pos: Vector2) -> Vector2:
	var size := t.texture.get_size() * t.scale
	for _i in 8:
		var rect := Rect2(pos - size * 0.5, size)
		var hit := false
		for other: Node in t.get_tree().get_nodes_in_group(&"floating_text"):
			var o := other as FloatingText
			if o == null or o == t or o._age > LIFE * 0.7:
				continue
			var os := o.texture.get_size() * o.scale
			if rect.intersects(Rect2(o.global_position - os * 0.5, os)):
				pos.y = o.global_position.y - os.y * 0.5 - size.y * 0.5 - 2.0
				hit = true
				break
		if not hit:
			break
	return pos


## Keeps a centered element of half-width `half_w` inside the current camera view.
static func clamp_to_view(node: Node, x: float, half_w: float) -> float:
	var cam := node.get_viewport().get_camera_2d()
	if cam == null:
		return x
	var half_view := node.get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x
	var c := cam.get_screen_center_position().x
	return clampf(x, c - half_view + half_w, c + half_view - half_w)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var k := _age / LIFE
	position.y -= _rise * delta * (1.0 - k)
	modulate.a = 1.0 if k < 0.6 else (1.0 - k) / 0.4
