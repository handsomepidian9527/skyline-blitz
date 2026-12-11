class_name EnemyTurret
extends EnemyBase
## "999ms" lag turret: tracks the player with a 5-angle barrel, telegraphs, then fires a slow red
## EnemyBullet (Python slows it, Java GC deletes it, BREAK interrupts the firing loop).

const BARREL_PIVOT := Vector2(0, -28)
const MUZZLE_LEN := 26.0

@export var fire_interval := 2.2
@export var first_shot_delay := 1.0
@export var telegraph := 0.45
@export var fire_range := 620.0
@export var bullet_speed := 112.0

var _fire_t := 1.0
var _aim := Vector2.LEFT
var _label_lag: Texture2D
var _label_break: Texture2D

@onready var barrel: Sprite2D = $Barrel
@onready var label: Sprite2D = $Label


func _ready() -> void:
	super()
	uses_gravity = false
	_fire_t = first_shot_delay
	_label_lag = ImageTexture.create_from_image(PixelFont.render("999ms", PixelFont.Style.RED))
	_label_break = ImageTexture.create_from_image(PixelFont.render("BREAK!", PixelFont.Style.GOLD))
	label.texture = _label_lag


func get_muzzle() -> Vector2:
	return global_position + BARREL_PIVOT + _aim * MUZZLE_LEN


func _enemy_process(delta: float) -> void:
	var p := get_player()
	if p and active:
		var d := p.get_global_position() + Vector2(0, -44) - (global_position + BARREL_PIVOT)
		_aim = d.normalized()
		_update_barrel()
	var stunned := is_interrupted()
	label.texture = _label_break if stunned else _label_lag
	label.visible = stunned or fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.55
	if not active or stunned or p == null or is_alerting():
		barrel.modulate = Color.WHITE
		return
	if global_position.distance_to(p.global_position) > fire_range:
		return
	_fire_t -= delta
	barrel.modulate = Color(2.0, 1.2, 1.2) if _fire_t < telegraph and int(_fire_t * 20.0) % 2 == 0 else Color.WHITE
	if _fire_t <= 0.0:
		_fire_t = fire_interval
		EnemyBullet.fire(HitSpark.fx_parent(self), get_muzzle(), _aim, bullet_speed)
		AudioManager.play_sfx(&"enemy_shoot", 0.05, -2.0)
		HitSpark.spawn(HitSpark.fx_parent(self), get_muzzle(), Color("ff6a50"))


## Picks the nearest of the 5 baked barrel angles; mirrors for targets on the left.
func _update_barrel() -> void:
	var left := _aim.x < 0.0
	barrel.flip_h = left
	var elev := rad_to_deg(atan2(-_aim.y, absf(_aim.x)))  # 0 = level, 90 = straight up
	var best := 0
	for i in UnitArt.BARREL_ANGLES.size():
		if absf(-UnitArt.BARREL_ANGLES[i] - elev) < absf(-UnitArt.BARREL_ANGLES[best] - elev):
			best = i
	barrel.frame = best
	var a := deg_to_rad(UnitArt.BARREL_ANGLES[best])
	_aim = Vector2(cos(a) * (-1.0 if left else 1.0), sin(a))


func _on_interrupted() -> void:
	_fire_t = maxf(_fire_t, _stun + 0.3)
