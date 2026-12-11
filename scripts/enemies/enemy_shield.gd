class_name EnemyShield
extends EnemyBase
## Firewall Trooper: advances behind a front "firewall" riot shield and fires over it.
## - Normal shots hitting the shield from the front are deflected (sparks + metal "ting").
## - Beat it by jumping over and shooting its back / straight down, by knifing it (the knife
##   breaks the shield), or with a Q BREAK bomb / barrel blast (the stun knocks the shield away).
## - It turns around slowly (TURN_DELAY), so getting behind it pays off.
## - Without its shield it panics and charges.

enum State { ADVANCE, GUARD, EXPOSED }

const SHIELD_TEX := preload("res://assets/sprites/units/trooper_shield.png")
const TURN_DELAY := 0.75
const SHIELD_OFFSET := Vector2(19, -40)
## Shots steeper than this (downward) slip over the shield top.
const OVER_SHIELD_DOWN := 0.55

@export var walk_speed := 36.0
@export var exposed_speed := 92.0
@export var keep_distance := 175.0
@export var fire_interval := 2.3
@export var first_shot_delay := 1.4
@export var bullet_speed := 125.0
@export var accel := 700.0

var state := State.ADVANCE
var facing := -1
var has_shield := true
var deflects := 0
var _fire_t := 0.0
var _turn_t := 0.0
var _shield_sprite: Sprite2D


func _ready() -> void:
	super()
	_fire_t = first_shot_delay
	_shield_sprite = Sprite2D.new()
	_shield_sprite.name = "Shield"
	_shield_sprite.texture = SHIELD_TEX
	_shield_sprite.z_index = 1
	add_child(_shield_sprite)
	_shield_sprite.position = Vector2(SHIELD_OFFSET.x * facing, SHIELD_OFFSET.y)
	_update_visuals()


func is_shielded() -> bool:
	return has_shield


## Called by player bullets / the laser before they deal damage. Returns true when the
## shot hits the shield (the caller then stops and shows the deflect).
func try_deflect(dir: Vector2, at: Vector2) -> bool:
	if not has_shield or _dead or not can_be_hit():
		return false
	if dir.y > OVER_SHIELD_DOWN:
		return false  # shooting down from above: over the shield
	if dir.x * facing >= -0.05:
		return false  # from behind (or straight up/down)
	deflects += 1
	var spark_at := Vector2(global_position.x + SHIELD_OFFSET.x * facing + 10 * facing, at.y)
	for i in 2:
		HitSpark.spawn(HitSpark.fx_parent(self), spark_at + Vector2(randf_range(-3, 3), randf_range(-6, 6)), Color("ffe080"))
	AudioManager.play_sfx(&"shield_ding", 0.08, -1.0)
	_shield_sprite.position.x = SHIELD_OFFSET.x * facing - 2 * facing  # tiny recoil
	return true


func take_melee(amount: int, source := Vector2.INF) -> bool:
	if has_shield and can_be_hit():
		break_shield(source)
	return take_damage(amount, source)


## BREAK bomb / blast stun knocks the shield away.
func interrupt(seconds: float) -> void:
	super(seconds)
	if has_shield and can_be_hit():
		break_shield(global_position + Vector2(-facing * 40, 0))


func break_shield(from := Vector2.INF) -> void:
	if not has_shield:
		return
	has_shield = false
	state = State.EXPOSED
	AudioManager.play_sfx(&"shield_break")
	var parent := HitSpark.fx_parent(self)
	FloatingText.spawn(parent, global_position + Vector2(-40, -110), "FIREWALL DOWN!", PixelFont.Style.CYAN)
	for i in 5:
		HitSpark.spawn(parent, _shield_sprite.global_position + Vector2(randf_range(-10, 10), randf_range(-24, 24)), Color("ff8a3a"))
	# Shield spins away from the hit.
	var fly := Sprite2D.new()
	fly.texture = SHIELD_TEX
	fly.flip_h = _shield_sprite.flip_h
	fly.z_index = 4
	fly.global_position = _shield_sprite.global_position
	parent.add_child(fly)
	var away := 1.0 if (from == Vector2.INF or from.x < global_position.x) else -1.0
	var tw := fly.create_tween().set_parallel()
	tw.tween_property(fly, "position", fly.position + Vector2(90 * away, -40), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(fly, "position:y", fly.position.y + 80, 0.4).set_delay(0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(fly, "rotation", 6.0 * away, 0.85)
	tw.tween_property(fly, "modulate:a", 0.0, 0.25).set_delay(0.6)
	tw.chain().tween_callback(fly.queue_free)
	_shield_sprite.visible = false
	_update_visuals()


func _enemy_process(delta: float) -> void:
	var p := get_player()
	var target_vx := 0.0
	if active and p and not is_interrupted():
		var dx := p.global_position.x - global_position.x
		var want := 1 if dx > 0.0 else -1
		if want != facing:
			_turn_t += delta
			if _turn_t >= (TURN_DELAY if has_shield else 0.15):
				facing = want
				_turn_t = 0.0
		else:
			_turn_t = 0.0
		match state:
			State.ADVANCE:
				target_vx = walk_speed * facing
				if absf(dx) < keep_distance and want == facing:
					state = State.GUARD
			State.GUARD:
				if absf(dx) > keep_distance + 60.0:
					state = State.ADVANCE
			State.EXPOSED:
				target_vx = exposed_speed * want
		if has_shield and not is_alerting() and ScrollCamera.is_on_screen(self, get_aim_point(), -10.0):
			_fire_t -= delta
			if _fire_t <= 0.0 and want == facing:
				_fire_t = fire_interval
				_fire(p)
	velocity.x = move_toward(velocity.x, target_vx, accel * delta)
	if is_on_floor() and is_on_wall() and absf(target_vx) > 1.0:
		velocity.y = -420.0
	move_and_slide()
	_shield_sprite.position.x = move_toward(_shield_sprite.position.x, SHIELD_OFFSET.x * facing, 30.0 * delta)
	_update_visuals()


func _fire(p: Player) -> void:
	var muzzle := global_position + Vector2(26 * facing, -60)
	var dir := (p.global_position + Vector2(0, -44) - muzzle).normalized()
	EnemyBullet.fire(HitSpark.fx_parent(self), muzzle, dir, bullet_speed)
	AudioManager.play_sfx(&"enemy_shoot", 0.05, -3.0)
	HitSpark.spawn(HitSpark.fx_parent(self), muzzle, Color("ff6a50"))


func _update_visuals() -> void:
	var anim := sprite as AnimatedSprite2D
	if anim == null:
		return
	anim.flip_h = facing < 0
	_shield_sprite.flip_h = facing < 0
	_shield_sprite.position.y = SHIELD_OFFSET.y
	var want := &"exposed" if not has_shield else (&"guard" if state == State.GUARD else &"walk")
	if anim.animation != want:
		anim.play(want)
	anim.speed_scale = 0.0 if (is_interrupted() or not active) else 1.0


func _on_interrupted() -> void:
	_fire_t = maxf(_fire_t, _stun + 0.4)
	velocity.x = 0.0
