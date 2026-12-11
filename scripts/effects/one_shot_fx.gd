class_name OneShotFx
extends AnimatedSprite2D
## Plays a SpriteFrames "default" animation once, then frees itself.

const MUZZLE_FLASH := preload("res://assets/sprites/fx/muzzle_flash_frames.tres")
const SLASH := preload("res://assets/sprites/fx/slash_frames.tres")
const HIT_SPARK := preload("res://assets/sprites/fx/hit_spark_frames.tres")
const EXPLOSION := preload("res://assets/sprites/fx/explosion_frames.tres")
const SMOKE := preload("res://assets/sprites/fx/smoke_frames.tres")


static func spawn(parent: Node, frames: SpriteFrames, global_pos: Vector2, rot := 0.0,
		flip := false, pivot := Vector2.ZERO, z := 5) -> OneShotFx:
	if parent == null:
		return null
	var fx := OneShotFx.new()
	fx.sprite_frames = frames
	fx.z_index = z
	fx.flip_h = flip
	if pivot != Vector2.ZERO:
		fx.centered = false
		fx.offset = -pivot
	parent.add_child(fx)
	fx.global_position = global_pos
	fx.rotation = rot
	return fx


func _ready() -> void:
	animation_finished.connect(queue_free)
	play(&"default")
