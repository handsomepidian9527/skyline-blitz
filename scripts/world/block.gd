@tool
class_name Block
extends StaticBody2D
## Rectangular level geometry drawn with tiled pixel textures. Origin = top-left corner.
## GIRDER is a jump-through one-way platform (physics layer "platform").

enum Style { GROUND, GIRDER, CRATE, WALL }

const TEX_GROUND_TOP := preload("res://assets/sprites/world/ground_top.png")
const TEX_GROUND_FILL := preload("res://assets/sprites/world/ground_fill.png")
const TEX_GIRDER := preload("res://assets/sprites/world/girder.png")
const TEX_CRATE := preload("res://assets/sprites/world/crate.png")

@export var size := Vector2(64, 16):
	set(v):
		size = v
		if is_node_ready():
			_rebuild()
@export var style := Style.GROUND:
	set(v):
		style = v
		if is_node_ready():
			_rebuild()

var _shape: CollisionShape2D


func is_one_way() -> bool:
	return style == Style.GIRDER


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rebuild()


func _rebuild() -> void:
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	var shape_h := minf(size.y, 6.0) if is_one_way() else size.y
	rect.size = Vector2(size.x, shape_h)
	_shape.shape = rect
	_shape.position = Vector2(size.x * 0.5, shape_h * 0.5)
	_shape.one_way_collision = is_one_way()
	collision_layer = Layers.PLATFORM if is_one_way() else Layers.WORLD
	collision_mask = 0
	queue_redraw()


func _draw() -> void:
	match style:
		Style.GROUND:
			var top_h := float(TEX_GROUND_TOP.get_height())
			draw_texture_rect(TEX_GROUND_TOP, Rect2(0, 0, size.x, minf(top_h, size.y)), true)
			if size.y > top_h:
				draw_texture_rect(TEX_GROUND_FILL, Rect2(0, top_h, size.x, size.y - top_h), true)
		Style.GIRDER:
			draw_texture_rect(TEX_GIRDER, Rect2(0, 0, size.x, TEX_GIRDER.get_height()), true)
			# End caps so the beam doesn't look cut off.
			draw_rect(Rect2(0, 0, 2, TEX_GIRDER.get_height()), Color("3e4b3d"))
			draw_rect(Rect2(size.x - 2, 0, 2, TEX_GIRDER.get_height()), Color("202b25"))
		Style.CRATE:
			draw_texture_rect(TEX_CRATE, Rect2(Vector2.ZERO, size), true)
		Style.WALL:
			draw_texture_rect(TEX_GROUND_FILL, Rect2(Vector2.ZERO, size), true)
			draw_rect(Rect2(size.x - 2, 0, 2, size.y), Color("8a94ac"))
