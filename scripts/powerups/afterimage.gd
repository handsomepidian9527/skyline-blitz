class_name Afterimage
extends Sprite2D
## Kotlin speed trail: a tinted copy of the hero's current frame that fades out.

const LIFE := 0.22


static func spawn_from(sprite: AnimatedSprite2D, tint: Color) -> Afterimage:
	var a := Afterimage.new()
	a.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	a.flip_h = sprite.flip_h
	a.modulate = tint
	a.z_index = sprite.z_index - 1
	HitSpark.fx_parent(sprite).add_child(a)
	a.global_position = sprite.global_position
	return a


func _process(delta: float) -> void:
	modulate.a -= delta / LIFE * 0.55
	if modulate.a <= 0.0:
		queue_free()
