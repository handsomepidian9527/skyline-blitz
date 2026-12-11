@tool
class_name BreakableCover
extends StaticBody2D
## Low cover crate (world geometry: blocks walking and enemy bullets) that player bullets,
## the knife and bombs can smash, so nothing can hide behind it forever.
## Origin = top-left like Block. Kept lower than the standing shot line (muzzle ~53 px up).

const TEX := preload("res://assets/sprites/world/crate.png")
const DEBRIS := preload("res://assets/sprites/items/debris.png")
const MAX_HEIGHT := 40.0

@export var size := Vector2(64, 32):
	set(v):
		size = v
		if is_node_ready():
			_rebuild()
@export var max_hp := 6
@export var points := 30

var hp := 6
var _flash := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	hp = max_hp
	add_to_group(&"cover")
	_rebuild()


func _rebuild() -> void:
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size * 0.5
	collision_layer = Layers.WORLD
	collision_mask = 0
	queue_redraw()


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if hp <= 0:
		return false
	hp -= amount
	_flash = 0.06
	AudioManager.play_sfx(&"enemy_hit", 0.15, -8.0)
	queue_redraw()
	if hp <= 0:
		_smash()
	return true


func _smash() -> void:
	var parent := HitSpark.fx_parent(self)
	AudioManager.play_sfx(&"crate_break")
	var c := global_position + size * 0.5
	for i in 9:
		ShellCasing.eject_custom(parent, c + Vector2(randf_range(-size.x * 0.4, size.x * 0.4), randf_range(-10.0, 10.0)),
			Vector2(randf_range(-200.0, 200.0), randf_range(-360.0, -140.0)), DEBRIS)
	FloatingText.spawn(parent, c + Vector2(0, -30), "+%d" % Game.add_score(points))
	queue_free()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			queue_redraw()


func _draw() -> void:
	draw_texture_rect(TEX, Rect2(Vector2.ZERO, size), true, Color(2.0, 2.0, 2.0) if _flash > 0.0 else Color.WHITE)
	# Cracks show damage.
	var dmg := 1.0 - float(hp) / max_hp
	if dmg > 0.3:
		draw_line(Vector2(size.x * 0.3, 2), Vector2(size.x * 0.45, size.y * 0.6), Color("1e2410"), 1.0)
	if dmg > 0.6:
		draw_line(Vector2(size.x * 0.7, size.y - 2), Vector2(size.x * 0.55, size.y * 0.3), Color("1e2410"), 1.0)
