class_name BossPart
extends Area2D
## Independently targetable armor component mounted on the Legacy Mainframe Mech.

signal destroyed(part_id: StringName)
signal hp_changed(hp: int, max_hp: int)

@export var part_id: StringName = &""
@export var max_hp := 40
@export var hit_radius := 42.0

var hp := 0
var _destroyed := false
var _smoke_t := 0.0
var _boss: Node


func _ready() -> void:
	hp = max_hp
	_boss = get_parent()
	collision_layer = Layers.ENEMY
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_be_hit() -> bool:
	return (not _destroyed and is_instance_valid(_boss) and _boss.has_method("parts_can_be_hit")
		and bool(_boss.call("parts_can_be_hit")) and ScrollCamera.is_on_screen(self, global_position, 24.0))


func is_destroyed() -> bool:
	return _destroyed


func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if amount <= 0 or not can_be_hit():
		return false
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, max_hp)
	HitSpark.spawn(HitSpark.fx_parent(self), global_position, Color("ffb64a"))
	AudioManager.play_sfx(&"enemy_hit", 0.04, -2.0)
	Game.report_hit(amount)
	if hp == 0:
		_destroy()
	else:
		queue_redraw()
	return true


func disable_for_boss_death() -> void:
	set_deferred("monitorable", false)
	set_deferred("monitoring", false)
	set_deferred("collision_layer", 0)


func _destroy() -> void:
	if _destroyed:
		return
	_destroyed = true
	set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	destroyed.emit(part_id)
	queue_redraw()


func _process(delta: float) -> void:
	if not _destroyed:
		return
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.3
		OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.SMOKE,
			global_position + Vector2(randf_range(-6.0, 6.0), randf_range(-2.0, 4.0)))


func _draw() -> void:
	if _destroyed:
		draw_line(Vector2(-12, -6), Vector2(8, 8), Color("e66a24"), 2.0)
		draw_line(Vector2(10, -8), Vector2(-5, 6), Color("20202a"), 2.0)
		return
	var width := 36.0
	draw_rect(Rect2(Vector2(-width * 0.5 - 1.0, -18.0), Vector2(width + 2.0, 5.0)), Color("11151d"))
	draw_rect(Rect2(Vector2(-width * 0.5, -17.0), Vector2(width * float(hp) / max_hp, 3.0)), Color("f0c63c"))