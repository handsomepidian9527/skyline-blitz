class_name ToxicBlob
extends Area2D
## Slow arcing overtime-sludge glob. Touching the hero calls Player.infect() (Burnout Zombie).
## Counts as an enemy bullet: Java's GC deletes it and the bullet speed scale slows it.

const TEX := preload("res://assets/sprites/fx/toxic_blob.png")
const GRAVITY := 520.0

var velocity := Vector2.ZERO
var lifetime := 4.0
var _age := 0.0
var _sprite: Sprite2D


static func spit(parent: Node, at: Vector2, vel: Vector2) -> ToxicBlob:
	var b := ToxicBlob.new()
	b.velocity = vel
	b.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(b)
	return b


func _ready() -> void:
	add_to_group(&"enemy_bullet")
	add_to_group(&"toxic")
	collision_layer = Layers.ENEMY_PROJECTILE
	collision_mask = Layers.PLAYER | Layers.WORLD
	z_index = 3
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 8.0
	shape.shape = c
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	add_child(_sprite)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	var k := Game.enemy_bullet_speed_scale
	velocity.y += GRAVITY * delta * k * k
	global_position += velocity * delta * k
	_sprite.frame = int(_age * 8.0) % 2
	if int(_age * 30.0) % 3 == 0:
		GlitchDot.spawn(get_parent(), global_position).color = Color("8ae04a")


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"player"):
		if body.has_method("infect"):
			body.infect(global_position)
		pop()
	elif body is CollisionObject2D and (body as CollisionObject2D).collision_layer & Layers.WORLD:
		pop()


func pop() -> void:
	if is_queued_for_deletion():
		return
	for i in 4:
		HitSpark.spawn(get_parent(), global_position + Vector2(randf_range(-6, 6), randf_range(-6, 6)), Color("9aff6a"))
	queue_free()
