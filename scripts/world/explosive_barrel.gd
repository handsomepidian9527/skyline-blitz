class_name ExplosiveBarrel
extends StaticBody2D
## Chain-reaction prop: red smoking oil drum (style 0) or overheated server rack (style 1).
## Shoot it (on screen only) and it blows up with a big radius: hurts enemies, stuns them
## (knocks Firewall Trooper shields away) and sets off other barrels nearby after a short
## fuse, so a row of them goes off as a chain. Solid like cover: stand on it, Bugs hop it.

signal exploded

const DRUM_FRAMES := preload("res://assets/sprites/world/drum_frames.tres")
const SERVER_FRAMES := preload("res://assets/sprites/world/server_frames.tres")

@export var style := 0
@export var hp := 3
@export var blast_radius := 105.0
@export var blast_damage := 6
@export var blast_stun := 0.8
@export var chain_fuse := 0.16
@export var points := 50

var armed := false
var _smoke_t := 0.0
var _sprite: AnimatedSprite2D
var _size := Vector2.ZERO


func _ready() -> void:
	add_to_group(&"explosive")
	collision_layer = Layers.WORLD
	collision_mask = 0
	var server := style == 1
	_size = Vector2(V4Art.SERVER_SIZE if server else V4Art.DRUM_SIZE) - Vector2(4, 2)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SERVER_FRAMES if server else DRUM_FRAMES
	_sprite.position = Vector2(0, -(V4Art.SERVER_SIZE.y if server else V4Art.DRUM_SIZE.y) * 0.5)
	_sprite.play(&"default")
	_sprite.frame = randi() % 2
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _size
	shape.shape = rect
	shape.position = Vector2(0, -_size.y * 0.5)
	add_child(shape)
	_smoke_t = randf() * 0.5


func get_aim_point() -> Vector2:
	return global_position + Vector2(0, -_size.y * 0.5)


func can_be_hit() -> bool:
	return not armed and ScrollCamera.is_on_screen(self, get_aim_point(), -2.0)


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if armed or amount <= 0 or not can_be_hit():
		return false
	hp -= amount
	_sprite.modulate = Color(2.2, 1.6, 1.3)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	AudioManager.play_sfx(&"enemy_hit", 0.1, -6.0)
	if hp <= 0:
		arm()
	return true


## Lights the fuse: flashes, then explodes after chain_fuse seconds.
func arm() -> void:
	if armed:
		return
	armed = true
	var tw := create_tween().set_loops(4)
	tw.tween_property(_sprite, "modulate", Color(3, 2.4, 1.6), 0.02)
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.02)
	get_tree().create_timer(chain_fuse, false).timeout.connect(_detonate)


func _detonate() -> void:
	if not is_inside_tree():
		return
	var parent := HitSpark.fx_parent(self)
	var at := global_position
	collision_layer = 0
	Explosion.spawn(parent, at, blast_radius, blast_damage, blast_stun)
	Explosion.spawn_fx(parent, at + Vector2(0, -_size.y * 0.6), 1.4 if style == 1 else 1.1, 0.4)
	for i in 6:
		HitSpark.spawn(parent, at + Vector2(randf_range(-20, 20), randf_range(-50, -5)), Color("ff8a2a"))
	var awarded := Game.add_score(points)
	FloatingText.spawn(parent, at + Vector2(-12, -70), "+%d" % awarded)
	exploded.emit()
	queue_free()


func _process(delta: float) -> void:
	_smoke_t -= delta
	if _smoke_t > 0.0:
		return
	_smoke_t = 0.5 if style == 0 else 0.4
	if not ScrollCamera.is_on_screen(self, get_aim_point(), 40.0):
		return
	var puff := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE,
		global_position + Vector2(randf_range(-6, 6), -_size.y - 6), 0.0, false, Vector2.ZERO, 2)
	if puff:
		puff.scale = Vector2.ONE * randf_range(0.5, 0.8)
		puff.speed_scale = 0.5
		puff.create_tween().tween_property(puff, "position:y", puff.position.y - 26.0, 1.2)
		puff.modulate = Color(0.55, 0.5, 0.5, 0.75) if style == 0 else Color(0.8, 0.45, 0.4, 0.75)
