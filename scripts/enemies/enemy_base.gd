class_name EnemyBase
extends CharacterBody2D
## Shared enemy behaviour: HP, white hit-flash, contact damage, BREAK interrupt, score, death blast.
## Enemies inside a CombatZone wait for set_active(true); others wake when the player gets close.
## Subclasses implement _enemy_process(delta).

signal died
signal hp_changed(hp: int, max_hp: int)

@export var max_hp := 4
@export var points := 100
@export var contact_damage := 1
@export var boss_title := ""
@export var gravity := 1480.0
@export var uses_gravity := true
## Wake-up distance for enemies that are not controlled by a CombatZone.
@export var wake_range := 560.0
@export var start_active := false
@export var aim_offset := Vector2(0, -20)
@export var death_fx_offset := Vector2(0, -20)
@export var death_fx_size := 0.7
## Fraction of interrupt time actually applied (bosses resist BREAK).
@export var stun_resist := 1.0
## Seconds of "!" surprise when the enemy first notices the player (0 = no warning).
@export var alert_time := 0.35
@export var alert_offset := Vector2(0, -64)

## How far inside the screen edge the aim point must be (negative = inside) to take damage.
const ONSCREEN_MARGIN := -4.0

var hp := 4
var active := false
var _dead := false
var _stun := 0.0
var _zone_controlled := false
var _noticed := false
var _alert_left := 0.0
var _alert_mark: Sprite2D
var _flash_tween: Tween
var _hit_recoil: Tween
var _last_hit_direction := 1.0

@onready var sprite: CanvasItem = get_node_or_null(^"Sprite")
@onready var hitbox: Area2D = get_node_or_null(^"Hitbox")


func _ready() -> void:
	add_to_group(&"enemy")
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.PLATFORM
	hp = max_hp
	if sprite and sprite.material:
		sprite.material = sprite.material.duplicate()
	if hitbox:
		hitbox.collision_layer = 0
		hitbox.collision_mask = Layers.PLAYER
	var n := get_parent()
	while n:
		if n.is_in_group(&"combat_zone") or n is CombatZone:
			_zone_controlled = true
			break
		n = n.get_parent()
	if start_active:
		set_active(true)


func is_alive() -> bool:
	return not _dead


func set_active(on: bool) -> void:
	active = on


func is_interrupted() -> bool:
	return _stun > 0.0


func is_alerting() -> bool:
	return _alert_left > 0.0


func _start_alert() -> void:
	_alert_left = alert_time
	AudioManager.play_sfx(&"alert", 0.05, -4.0)
	_alert_mark = Sprite2D.new()
	_alert_mark.texture = ImageTexture.create_from_image(PixelFont.render("!", PixelFont.Style.RED))
	_alert_mark.position = alert_offset
	_alert_mark.z_index = 12
	_alert_mark.scale = Vector2(0.4, 0.4)
	add_child(_alert_mark)
	var tw := create_tween()
	tw.tween_property(_alert_mark, "scale", Vector2(3, 3), 0.1)
	tw.tween_property(_alert_mark, "scale", Vector2(2.4, 2.4), 0.08)


func _end_alert() -> void:
	if is_instance_valid(_alert_mark):
		_alert_mark.queue_free()


## BREAK grenade: cancels the current attack loop for `seconds`.
func interrupt(seconds: float) -> void:
	_stun = maxf(_stun, seconds * stun_resist)
	_on_interrupted()


func get_aim_point() -> Vector2:
	return global_position + aim_offset


func get_player() -> Player:
	return Player.nearest_alive(global_position)


## Arcade rule: an enemy can only be hurt once its aim point is on screen.
func can_be_hit() -> bool:
	return not _dead and ScrollCamera.is_on_screen(self, get_aim_point(), ONSCREEN_MARGIN)


## Knife hit (Player auto-melee). Subclasses can react (Firewall Trooper: shield breaks).
func take_melee(amount: int, source := Vector2.INF) -> bool:
	return take_damage(amount, source)


func take_damage(amount: int, source := Vector2.INF) -> bool:
	if _dead or amount <= 0:
		return false
	if not can_be_hit():
		return false
	if source != Vector2.INF and not is_equal_approx(source.x, global_position.x):
		_last_hit_direction = signf(global_position.x - source.x)
	if sprite is Node2D and (self is EnemyBug or self is EnemyShield or self is EnemyFog or self is EnemyPara):
		_hit_nudge()
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, max_hp)
	_flash()
	AudioManager.play_sfx(&"enemy_hit", 0.08, -3.0)
	Game.report_hit(amount)
	if not active:
		set_active(true)
	if hp <= 0:
		die()
	return true


func die() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group(&"enemy")
	var parent := HitSpark.fx_parent(self)
	if (self is EnemyBug or self is EnemyShield or self is EnemyFog or self is EnemyPara) and sprite is AnimatedSprite2D:
		_spawn_death_flyout(parent)
	else:
		Explosion.spawn_fx(parent, global_position + death_fx_offset, death_fx_size, 0.22)
	var awarded := Game.report_kill(points, global_position)
	FloatingText.spawn(parent, global_position + death_fx_offset + Vector2(0, -30), "+%d" % awarded)
	Game.hitstop(2)
	died.emit()
	queue_free()


func _hit_nudge() -> void:
	var visual := sprite as Node2D
	if _hit_recoil:
		_hit_recoil.kill()
	visual.position.x = 4.0 * _last_hit_direction
	_hit_recoil = create_tween()
	_hit_recoil.tween_property(visual, "position:x", 0.0, 0.12)


## A detached visual preserves immediate death, score and arena-clearing semantics.
func _spawn_death_flyout(parent: Node) -> void:
	var original := sprite as AnimatedSprite2D
	var ghost := original.duplicate() as AnimatedSprite2D
	ghost.name = "DeathFlyout"
	ghost.material = null
	ghost.stop()
	parent.add_child(ghost)
	ghost.global_transform = original.global_transform
	ghost.z_index = 5
	var target := ghost.position + Vector2(65.0 * _last_hit_direction, -35.0)
	var size := death_fx_size
	var tween := ghost.create_tween().set_parallel(true)
	tween.tween_property(ghost, "position", target, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "rotation", _last_hit_direction * 2.3, 0.32)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(ghost) and is_instance_valid(parent):
			Explosion.spawn_fx(parent, ghost.global_position, size, 0.22)
			ghost.queue_free())


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_stun = maxf(_stun - delta, 0.0)
	if not active and not _zone_controlled:
		var p := get_player()
		if p and absf(p.global_position.x - global_position.x) <= wake_range:
			set_active(true)
	if active and not _noticed:
		_noticed = true
		if alert_time > 0.0:
			_start_alert()
	if uses_gravity and not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 900.0)
	if _alert_left > 0.0:
		# Frozen in surprise: no attack logic until the "!" is done.
		_alert_left -= delta
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		move_and_slide()
		if _alert_left <= 0.0:
			_end_alert()
		_apply_contact_damage()
		return
	_enemy_process(delta)
	_apply_contact_damage()


func _enemy_process(_delta: float) -> void:
	pass


func _on_interrupted() -> void:
	pass


func _apply_contact_damage() -> void:
	if hitbox == null or contact_damage <= 0 or not active:
		return
	for b in hitbox.get_overlapping_bodies():
		if b.is_in_group(&"player"):
			b.take_damage(contact_damage, global_position)


func _flash() -> void:
	var mat := sprite.material as ShaderMaterial if sprite else null
	if mat:
		if _flash_tween:
			_flash_tween.kill()
		mat.set_shader_parameter(&"flash", 1.0)
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"flash", v), 1.0, 0.0, 0.1)
	HitSpark.glow(HitSpark.fx_parent(self), get_aim_point(), Color(1.0, 0.86, 0.58, 0.8), 1.0, 0.14)
