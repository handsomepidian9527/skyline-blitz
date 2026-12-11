class_name EnemyBug
extends EnemyBase
## Bug crawler: skitters toward the player, then lunges in a fast charge (contact damage).
## BREAK stuns it in place.

enum State { CRAWL, CHARGE, RECOVER }

@export var crawl_speed := 58.0
@export var charge_speed := 205.0
@export var charge_range := 210.0
@export var charge_time := 0.9
@export var recover_time := 0.7
@export var accel := 900.0
## Hop over cover crates / ledges when blocked while crawling or charging.
@export var hop_velocity := -470.0

var state := State.CRAWL
var facing := -1
var hops := 0
var _t := 0.0


func _enemy_process(delta: float) -> void:
	var anim := sprite as AnimatedSprite2D
	var p := get_player()
	var target_vx := 0.0
	if active and p and not is_interrupted():
		var dx := p.global_position.x - global_position.x
		_t -= delta
		match state:
			State.CRAWL:
				facing = 1 if dx > 0.0 else -1
				target_vx = crawl_speed * facing
				if absf(dx) < charge_range and is_on_floor():
					state = State.CHARGE
					_t = charge_time
					AudioManager.play_sfx(&"enemy_shoot", 0.2, -8.0)
			State.CHARGE:
				target_vx = charge_speed * facing
				if _t <= 0.0:
					state = State.RECOVER
					_t = recover_time
			State.RECOVER:
				target_vx = 0.0
				if _t <= 0.0:
					state = State.CRAWL
	velocity.x = move_toward(velocity.x, target_vx, accel * delta * (2.5 if state == State.CHARGE else 1.0))
	var blocked := is_on_floor() and is_on_wall() and absf(target_vx) > 1.0
	if blocked:
		velocity.y = hop_velocity
		velocity.x = target_vx
		hops += 1
	move_and_slide()
	if anim:
		anim.flip_h = facing < 0
		var want := &"charge" if state == State.CHARGE and not is_interrupted() else &"walk"
		if anim.animation != want:
			anim.play(want)
		anim.speed_scale = 0.0 if (is_interrupted() or not active or absf(velocity.x) < 5.0) else 1.0


func _on_interrupted() -> void:
	state = State.RECOVER
	_t = 0.0
	velocity.x = 0.0
