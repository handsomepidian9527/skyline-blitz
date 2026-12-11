class_name EnemyFog
extends EnemyBase
## Overtime Fog Monster: shambles toward the hero, stops at spitting range and lobs slow
## purple/green toxic globs. A glob that touches the hero turns him into a Burnout Zombie.
## BREAK interrupts the spit loop.

@export var walk_speed := 32.0
@export var keep_distance := 300.0
@export var spit_interval := 2.8
@export var first_spit := 1.3
@export var blob_speed := 165.0

var facing := -1
var _spit_t := 1.3
var _windup := 0.0

@onready var anim: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super()
	_spit_t = first_spit
	anim.play(&"idle")


func _enemy_process(delta: float) -> void:
	var p := get_player()
	var target_vx := 0.0
	if active and p and not is_interrupted():
		var dx := p.global_position.x - global_position.x
		facing = 1 if dx > 0.0 else -1
		if absf(dx) > keep_distance:
			target_vx = walk_speed * facing
		_spit_t -= delta
		if _windup > 0.0:
			_windup -= delta
			if _windup <= 0.0:
				_spit(p)
		elif _spit_t <= 0.0 and absf(dx) < 620.0:
			_spit_t = spit_interval
			_windup = 0.25
			anim.play(&"spit")
	velocity.x = move_toward(velocity.x, target_vx, 400.0 * delta)
	move_and_slide()
	anim.flip_h = facing < 0
	if anim.animation == &"spit" and not anim.is_playing():
		anim.play(&"idle")


func get_mouth() -> Vector2:
	return global_position + Vector2(18.0 * facing, -46.0)


## Ballistic lob that lands on the hero's current position.
func _spit(p: Node2D) -> void:
	var from := get_mouth()
	var to := p.global_position + Vector2(0, -36)
	var dx := to.x - from.x
	var t := clampf(absf(dx) / blob_speed, 0.7, 2.2)
	var vx := dx / t
	var vy := (to.y - from.y - 0.5 * ToxicBlob.GRAVITY * t * t) / t
	ToxicBlob.spit(HitSpark.fx_parent(self), from, Vector2(vx, vy))
	AudioManager.play_sfx(&"toxic_spit", 0.08, -2.0)


func _on_interrupted() -> void:
	_windup = 0.0
	_spit_t = maxf(_spit_t, _stun + 0.4)
	anim.play(&"idle")
