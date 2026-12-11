class_name Grenade
extends RigidBody2D
## BREAK bomb: a glowing chip-bomb with an electronic glitch trail. Thrown in an arc, bounces,
## explodes on the 2nd bounce, on enemy contact, or when the fuse runs out - the blast is a
## glitch shockwave that damages and interrupts ("breaks") enemies.

const TEX := preload("res://assets/sprites/items/grenade.png")
const GLOW := preload("res://assets/sprites/fx/glow_cyan.png")

@export var fuse := 1.6
@export var max_bounces := 2
@export var blast_radius := 92.0
@export var blast_damage := 5
@export var stun_time := 1.2

var _bounces := 0
var _exploded := false
var _t := 0.0
var _sprite: Sprite2D
var _ghost_c: Sprite2D
var _ghost_p: Sprite2D


static func throw(parent: Node, at: Vector2, vel: Vector2) -> Grenade:
	var g := Grenade.new()
	parent.add_child(g)
	g.global_position = at
	g.linear_velocity = vel
	g.angular_velocity = 10.0 * signf(vel.x if vel.x != 0.0 else 1.0)
	return g


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.WORLD | Layers.PLATFORM | Layers.ENEMY
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	gravity_scale = 1.6
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.45
	mat.friction = 0.6
	physics_material_override = mat
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	add_child(shape)
	z_index = 4
	add_to_group(&"grenade")
	body_entered.connect(_on_body_entered)
	# Glow halo (additive) + RGB-split ghosts + the bomb itself.
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var halo := Sprite2D.new()
	halo.texture = GLOW
	halo.scale = Vector2(1.5, 1.5)
	halo.material = additive
	halo.top_level = false
	add_child(halo)
	_ghost_c = _make_sprite(Color(0.2, 1.0, 1.0, 0.55), additive)
	_ghost_p = _make_sprite(Color(1.0, 0.3, 1.0, 0.55), additive)
	_sprite = _make_sprite(Color.WHITE, null)


func _make_sprite(tint: Color, mat: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = TEX
	s.hframes = 2
	s.modulate = tint
	s.material = mat
	add_child(s)
	return s


func _physics_process(delta: float) -> void:
	_t += delta
	fuse -= delta
	if fuse <= 0.0:
		explode()
		return
	# Core blinks faster as the fuse runs out; ghosts jitter apart for the glitch look.
	var rate := 8.0 + 18.0 * (1.0 - clampf(fuse / 1.6, 0.0, 1.0))
	_sprite.frame = int(_t * rate) % 2
	_ghost_c.frame = _sprite.frame
	_ghost_p.frame = _sprite.frame
	var j := 2.0 + 2.0 * (1.0 if int(_t * 30.0) % 4 == 0 else 0.0)
	_ghost_c.position = Vector2(-j, randf_range(-1.0, 1.0))
	_ghost_p.position = Vector2(j, randf_range(-1.0, 1.0))
	for k in 2:
		GlitchDot.spawn(HitSpark.fx_parent(self), global_position)


func _on_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		explode()
		return
	_bounces += 1
	AudioManager.play_sfx(&"land", 0.2, -4.0)
	if _bounces >= max_bounces:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	Explosion.spawn(get_parent(), global_position, blast_radius, blast_damage, stun_time, true)
	queue_free()
