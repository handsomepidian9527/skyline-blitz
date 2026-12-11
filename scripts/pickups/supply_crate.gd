class_name SupplyCrate
extends StaticBody2D
## Breakable crate on the "enemy" physics layer (bullets, melee and grenades hit it) but not
## in the "enemy" group, so it never blocks a combat zone or attracts auto-aim.
## Origin = bottom center. Drops a Pickup when broken. The hitbox is taller than the art so
## standing shots (muzzle ~53 px up) connect, like arcade crates.

const TEX := preload("res://assets/sprites/items/supply_crate.png")
const DEBRIS := preload("res://assets/sprites/items/debris.png")

@export var drop_kind := Pickup.Kind.WEAPON
@export var weapon: WeaponData
@export var powerup_id: StringName = &"python"
@export var bomb_amount := 5
@export var max_hp := 3
@export var points := 50
## Reward id understood by Pickup.from_reward (for / nest / while / bomb / python / java /
## kotlin / energy / coffee / donut / duck / snack / random). Empty = use the fields above.
@export var reward: StringName = &""

var hp := 3
var _sprite: Sprite2D
var _flash := 0.0
var _broken := false


func _ready() -> void:
	hp = max_hp
	collision_layer = Layers.ENEMY
	collision_mask = 0
	add_to_group(&"crate")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 64)
	shape.shape = rect
	shape.position = Vector2(0, -32)
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.position = Vector2(0, -22)
	add_child(_sprite)


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if _broken:
		return false
	hp -= amount
	_flash = 0.06
	_sprite.modulate = Color(2.2, 2.2, 2.2)
	AudioManager.play_sfx(&"enemy_hit", 0.1, -4.0)
	if hp <= 0:
		_break()
	return true


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			_sprite.modulate = Color.WHITE


func _break() -> void:
	_broken = true
	AudioManager.play_sfx(&"crate_break")
	var parent := HitSpark.fx_parent(self)
	for i in 8:
		ShellCasing.eject_custom(parent, global_position + Vector2(randf_range(-16, 16), randf_range(-38, -6)),
			Vector2(randf_range(-160, 160), randf_range(-320, -150)), DEBRIS)
	var awarded := Game.add_score(points)
	FloatingText.spawn(parent, global_position + Vector2(-10, -40), "+%d" % awarded)
	var p := Pickup.from_reward(reward) if reward != &"" else Pickup.create(drop_kind, weapon, powerup_id, bomb_amount)
	parent.add_child.call_deferred(p)
	var drop_at := global_position + Vector2(0, -22)
	p.position = (parent as Node2D).to_local(drop_at) if parent is Node2D else drop_at
	queue_free()
