class_name EnemyBullet
extends Area2D
## Slow enemy orb ("999ms" style). Speed is scaled live by Game.enemy_bullet_speed_scale
## (Python power-up). Java's GC calls pop() on every node in group "enemy_bullet".

const TEX := preload("res://assets/sprites/fx/enemy_bullet.png")
const GLOW := preload("res://assets/sprites/fx/glow_white.png")
const BASE_RADIUS := 7.0

var direction := Vector2.LEFT
var speed := 120.0
var damage := 1
var lifetime := 6.0
## Visual + hitbox scale (boss orbs are 1.5x and glow).
var size_scale := 1.0
var _age := 0.0


static func fire(parent: Node, at: Vector2, dir: Vector2, spd := 120.0, scale := 1.0) -> EnemyBullet:
	var b := EnemyBullet.new()
	b.size_scale = scale
	b.direction = dir.normalized()
	b.speed = spd
	parent.add_child(b)
	b.global_position = at
	return b


func _ready() -> void:
	add_to_group(&"enemy_bullet")
	collision_layer = Layers.ENEMY_PROJECTILE
	collision_mask = Layers.PLAYER | Layers.WORLD
	z_index = 3
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = BASE_RADIUS * size_scale
	shape.shape = circle
	add_child(shape)
	if size_scale > 1.01:
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		var halo := Sprite2D.new()
		halo.texture = GLOW
		halo.modulate = Color(1.0, 0.35, 0.45, 0.8)
		halo.scale = Vector2.ONE * size_scale * 0.95
		halo.material = additive
		add_child(halo)
	var spr := Sprite2D.new()
	spr.texture = TEX
	spr.scale = Vector2.ONE * size_scale
	add_child(spr)
	body_entered.connect(_on_body_entered)


func get_radius() -> float:
	return BASE_RADIUS * size_scale


func current_speed() -> float:
	return speed * Game.enemy_bullet_speed_scale


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	global_position += direction * current_speed() * delta


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"player"):
		body.take_damage(damage, global_position)
		pop()
	elif body is CollisionObject2D and (body as CollisionObject2D).collision_layer & Layers.WORLD:
		pop()


## Destroy with a small burst (also used by Java's GC).
func pop() -> void:
	if is_queued_for_deletion():
		return
	HitSpark.spawn(get_parent(), global_position, Color("ff6a8a"))
	queue_free()
