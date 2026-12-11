class_name HitSpark
extends RefCounted
## Impact burst. HitSpark.spawn(parent, global_pos, tint)

const GLOW_TEX := preload("res://assets/sprites/fx/glow_white.png")


## Where loose world effects (sparks, debris, pickups) should be parented.
static func fx_parent(from: Node) -> Node:
	var c := from.get_tree().get_first_node_in_group(&"projectile_container")
	return c if c else from.get_tree().current_scene


static func spawn(parent: Node, at: Vector2, tint: Color = Color.WHITE) -> void:
	var fx := OneShotFx.spawn(parent, OneShotFx.HIT_SPARK, at + Vector2(randf_range(-2, 2), randf_range(-2, 2)))
	if fx:
		fx.modulate = tint
		fx.rotation = randi_range(0, 3) * PI * 0.5


static func glow(parent: Node, at: Vector2, tint: Color = Color.WHITE, size := 1.0, duration := 0.12) -> Sprite2D:
	var fx := Sprite2D.new()
	fx.texture = GLOW_TEX
	fx.scale = Vector2.ONE * size * 0.55
	fx.modulate = tint
	fx.z_index = 20
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = additive
	parent.add_child(fx)
	if parent is Node2D:
		fx.global_position = at
	else:
		fx.position = at
	var tw := fx.create_tween().set_parallel(true)
	tw.tween_property(fx, "scale", Vector2.ONE * size * 1.8, duration)
	tw.tween_property(fx, "modulate:a", 0.0, duration)
	tw.finished.connect(fx.queue_free)
	return fx
