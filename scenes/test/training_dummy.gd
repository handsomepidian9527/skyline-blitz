extends StaticBody2D
## Test target on the "enemy" layer and in group "enemy" (auto-aim, combat zones).
## Flashes, shakes, pops. respawn = true for the sandbox; false for combat zones.
## fire_interval > 0 turns it into a test turret that shoots slow EnemyBullets at the player
## (stand-in until the Phase 3 enemies). interrupt() (BREAK grenade) stops it firing.

signal died

@export var max_hp := 12
@export var respawn := true
@export var respawn_time := 1.2
@export var points := 100
@export var fire_interval := 0.0
@export var fire_range := 560.0
@export var bullet_speed := 120.0

var hp := max_hp
var _dead := false
var _flash_tween: Tween
var _shake := 0.0
var _fire_t := 1.0
var _stun := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var _base_x := sprite.position.x


func _ready() -> void:
	hp = max_hp
	add_to_group(&"enemy")
	sprite.material = sprite.material.duplicate()
	_fire_t = fire_interval


func is_alive() -> bool:
	return not _dead


func is_interrupted() -> bool:
	return _stun > 0.0


## BREAK: cancels the current attack loop for `seconds`.
func interrupt(seconds: float) -> void:
	_stun = maxf(_stun, seconds)
	_fire_t = maxf(_fire_t, seconds)


func take_damage(amount: int, _source_position: Vector2 = Vector2.INF) -> bool:
	if _dead:
		return false
	hp -= amount
	_shake = 0.12
	Game.report_hit(amount)
	_flash()
	AudioManager.play_sfx(&"enemy_hit")
	if hp <= 0:
		_pop()
	queue_redraw()
	return true


func _flash() -> void:
	var mat := sprite.material as ShaderMaterial
	if _flash_tween:
		_flash_tween.kill()
	mat.set_shader_parameter(&"flash", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"flash", v), 1.0, 0.0, 0.12)


func _pop() -> void:
	_dead = true
	AudioManager.play_sfx(&"enemy_death")
	var parent := HitSpark.fx_parent(self)
	for i in 6:
		HitSpark.spawn(parent, global_position + Vector2(randf_range(-18, 18), randf_range(-66, -10)), Color("ffb347"))
	var awarded := Game.report_kill(points, global_position)
	FloatingText.spawn(parent, global_position + Vector2(-14, -100), "+%d" % awarded)
	died.emit()
	if not respawn:
		queue_free()
		return
	$CollisionShape2D.set_deferred(&"disabled", true)
	visible = false
	await get_tree().create_timer(respawn_time).timeout
	hp = max_hp
	_dead = false
	visible = true
	$CollisionShape2D.set_deferred(&"disabled", false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_stun = maxf(_stun - delta, 0.0)
	if fire_interval <= 0.0 or _dead:
		return
	_fire_t -= delta
	if _fire_t > 0.0:
		return
	_fire_t = fire_interval
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null or player.global_position.distance_to(global_position) > fire_range:
		return
	var from := global_position + Vector2(0, -60)
	EnemyBullet.fire(HitSpark.fx_parent(self), from, (player.global_position + Vector2(0, -40)) - from, bullet_speed)
	AudioManager.play_sfx(&"enemy_shoot", 0.05, -4.0)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		sprite.position.x = _base_x + (randi_range(-2, 2) if _shake > 0.0 else 0)
	if fire_interval > 0.0 or _shake > 0.0:
		queue_redraw()


func _draw() -> void:
	var ratio := float(maxi(hp, 0)) / max_hp
	draw_rect(Rect2(-17, -96, 34, 5), Color("1a0f14"))
	draw_rect(Rect2(-16, -95, 32 * ratio, 3), Color("7dff5a"))
	if fire_interval > 0.0:
		# Turret barrel + warning light; grey "BREAK" stun stars when interrupted.
		draw_rect(Rect2(-24, -64, 16, 6), Color("1a0f14"))
		draw_rect(Rect2(-23, -63, 14, 4), Color("4c5260"))
		var lit := fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3
		draw_rect(Rect2(-3, -104, 6, 5), Color("ff3a3a") if lit and _stun <= 0.0 else Color("5a1a1a"))
		if _stun > 0.0:
			for i in 3:
				var a := Time.get_ticks_msec() / 200.0 + i * TAU / 3.0
				draw_rect(Rect2(Vector2(cos(a) * 14, -112 + sin(a) * 4) - Vector2(2, 2), Vector2(4, 4)), Color("ffe14a"))
