class_name ServerTower
extends StaticBody2D
## Destructible enemy server watchtower (tin server shack on a steel lattice tower).
## On the "enemy" physics layer like a SupplyCrate (bullets, melee, grenades and blasts hit
## it) but not in the "enemy" group and not solid for the hero, so it never blocks the road,
## a combat zone or auto-aim. Three stages: sparks on every hit -> at half HP the tin cracks
## and it pours black smoke -> at 0 HP it caves in with a chain of explosions, spraying fun
## score items and a few panicked troopers. Origin = bottom center.

signal destroyed

const FRAMES := preload("res://assets/sprites/world/tower_frames.tres")
const DEBRIS := preload("res://assets/sprites/items/debris.png")
const LOOT_IDS: Array[StringName] = [&"coffee", &"donut", &"duck", &"snack"]
const HITBOX := Vector2(52, 104)
const COLLAPSE_TIME := 0.62
## Seconds into the collapse at which each explosion of the chain goes off (top to bottom).
const BLAST_TIMES: Array[float] = [0.0, 0.14, 0.3, 0.46]
const SMOKE_INTERVAL := 0.2

@export var max_hp := 24
@export var points := 500
@export var loot_min := 5
@export var loot_max := 6
@export var grunts_min := 2
@export var grunts_max := 3

var hp := 24
var cracked := false
var collapsing := false
var _sprite: AnimatedSprite2D
var _flash := 0.0
var _smoke_t := 0.0
var _collapse_t := 0.0
var _blasts := 0


func _ready() -> void:
	hp = max_hp
	collision_layer = Layers.ENEMY
	collision_mask = 0
	add_to_group(&"server_tower")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HITBOX
	shape.shape = rect
	shape.position = Vector2(0, -HITBOX.y * 0.5)
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.centered = false
	_sprite.offset = Vector2(-V4Art.TOWER_SIZE.x * 0.5, -V4Art.TOWER_SIZE.y)
	_sprite.play(&"intact")
	add_child(_sprite)


func get_aim_point() -> Vector2:
	return global_position + Vector2(0, -HITBOX.y * 0.5)


func can_be_hit() -> bool:
	return not collapsing and ScrollCamera.is_on_screen(self, get_aim_point(), -2.0)


func is_cracked() -> bool:
	return cracked


func get_stage() -> StringName:
	return _sprite.animation if _sprite else &"intact"


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if amount <= 0 or not can_be_hit():
		return false
	hp = maxi(hp - amount, 0)
	_flash = 0.07
	_sprite.modulate = Color(2.0, 1.8, 1.5)
	AudioManager.play_sfx(&"enemy_hit", 0.1, -5.0)
	var parent := HitSpark.fx_parent(self)
	for i in 2:
		HitSpark.spawn(parent, global_position + Vector2(randf_range(-22, 22), randf_range(-98, -30)), Color("ffd24a"))
	if hp <= 0:
		_collapse()
	elif not cracked and hp * 2 <= max_hp:
		_crack()
	return true


## Half HP: split tin plates, hot breach, black smoke from now on.
func _crack() -> void:
	cracked = true
	_sprite.play(&"cracked")
	var parent := HitSpark.fx_parent(self)
	Explosion.spawn_fx(parent, global_position + Vector2(-10, -62), 0.6, 0.2)
	for i in 5:
		ShellCasing.eject_custom(parent, global_position + Vector2(randf_range(-20, 20), randf_range(-90, -40)),
			Vector2(randf_range(-170, 170), randf_range(-300, -140)), DEBRIS)
	AudioManager.play_sfx(&"crate_break", 0.1, -2.0)


func _collapse() -> void:
	collapsing = true
	set_deferred(&"collision_layer", 0)
	_collapse_t = 0.0
	_blasts = 0
	_flash = 0.0
	_sprite.modulate = Color.WHITE
	_sprite.play(&"cracked")
	var parent := HitSpark.fx_parent(self)
	_spray_loot(parent)
	_release_grunts(parent)
	var awarded := Game.add_score(points)
	FloatingText.spawn(parent, global_position + Vector2(-12, -124), "+%d" % awarded)
	AudioManager.play_sfx(&"crate_break")
	destroyed.emit()


## 5-6 score items (Americano / donut / debug duck / server snacks) thrown out in a fan.
func _spray_loot(parent: Node) -> void:
	var n := randi_range(loot_min, loot_max)
	for i in n:
		var p := Pickup.from_reward(LOOT_IDS[randi() % LOOT_IDS.size()])
		var spread := lerpf(-1.0, 1.0, (i + 0.5) / n)
		p.launch(Vector2(spread * 175.0 + randf_range(-25, 25), randf_range(-430, -300)))
		var at := global_position + Vector2(spread * 14.0, -70)
		p.position = (parent as Node2D).to_local(at) if parent is Node2D else at
		parent.add_child.call_deferred(p)


## 2-3 panicked troopers jump out and run away from the hero.
func _release_grunts(parent: Node) -> void:
	var hero := Player.nearest_alive(global_position)
	var away := 1 if hero == null or global_position.x >= hero.global_position.x else -1
	for i in randi_range(grunts_min, grunts_max):
		var g := FleeingGrunt.spawn(parent, global_position + Vector2(randf_range(-14, 14), -56.0 - i * 8.0),
			global_position.y, away, Vector2(randf_range(50, 120), randf_range(-330, -220)))
		g.run_speed *= randf_range(0.85, 1.2)
	FloatingText.spawn(parent, global_position + Vector2(away * 30.0, -100), "HELP!", PixelFont.Style.RED)


func _blast(index: int) -> void:
	var parent := HitSpark.fx_parent(self)
	var last := index == BLAST_TIMES.size() - 1
	Explosion.spawn_fx(parent, global_position + Vector2(randf_range(-18, 18), -96.0 + index * 26.0), 1.3 if last else 0.9, 0.45 if last else 0.3)
	for i in 4:
		ShellCasing.eject_custom(parent, global_position + Vector2(randf_range(-24, 24), randf_range(-100, -20)),
			Vector2(randf_range(-220, 220), randf_range(-380, -160)), DEBRIS)


## Leaves the smoking heap behind (plain sprite: not shootable, not solid).
func _leave_wreck() -> void:
	var wreck := Sprite2D.new()
	wreck.name = "TowerWreck"
	wreck.texture = FRAMES.get_frame_texture(&"wreck", 0)
	wreck.centered = false
	wreck.offset = _sprite.offset
	wreck.position = position
	wreck.add_to_group(&"tower_wreck")
	get_parent().add_child(wreck)


func _process(delta: float) -> void:
	if collapsing:
		_collapse_t += delta
		while _blasts < BLAST_TIMES.size() and _collapse_t >= BLAST_TIMES[_blasts]:
			_blast(_blasts)
			_blasts += 1
		var k := clampf(_collapse_t / COLLAPSE_TIME, 0.0, 1.0)
		_sprite.scale.y = lerpf(1.0, 0.3, k * k)
		_sprite.position.x = randf_range(-2.0, 2.0) * (1.0 - k)
		if _collapse_t >= COLLAPSE_TIME:
			_leave_wreck()
			queue_free()
		return
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			_sprite.modulate = Color.WHITE
	if not cracked:
		return
	_smoke_t -= delta
	if _smoke_t > 0.0:
		return
	_smoke_t = SMOKE_INTERVAL
	if not ScrollCamera.is_on_screen(self, get_aim_point(), 60.0):
		return
	var puff := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE,
		global_position + Vector2(randf_range(-16, 6), -V4Art.TOWER_SIZE.y + 14.0), 0.0, false, Vector2.ZERO, 2)
	if puff:
		puff.scale = Vector2.ONE * randf_range(0.7, 1.1)
		puff.speed_scale = 0.5
		puff.modulate = Color(0.2, 0.19, 0.22, 0.85)
		puff.create_tween().tween_property(puff, "position:y", puff.position.y - 34.0, 1.2)
