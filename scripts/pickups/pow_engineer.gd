class_name PowEngineer
extends StaticBody2D
## Burned-out engineer (POW) bound by glowing, wriggling "Bug worms" (the rope), either standing
## tied up or hanging from the top of the screen. Break the rope (shoot / knife / blast it):
##   hanging -> falls -> lands -> holds up his ID badge ("BEEP! CLOCK OUT!") -> drops loot
##   -> runs off screen happily.
## Not in the "enemy" group, so he never blocks a combat zone or attracts auto-aim.
## Origin = feet.

enum State { TIED, FALL, LANDED, BADGE, RUN }

const FRAMES := preload("res://assets/sprites/units/pow_frames.tres")
const GREEN := Color("6aff7a")
const GREEN_D := Color("0c4a22")
const GREEN_L := Color("d8ffd0")
const HEAD_Y := -90.0

## What he drops: for / nest / while / bomb / python / java / kotlin / energy / coffee / donut / duck / snack / random.
@export var reward: StringName = &"random"
@export var hanging := false
@export var rope_hp := 2
@export var run_speed := 230.0

var state := State.TIED
var _t := 0.0
var _vy := 0.0
var _timer := 0.0
var _flash := 0.0
var _dir := 1

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var rope: Node2D = $Rope
@onready var shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	collision_layer = Layers.ENEMY
	collision_mask = 0
	add_to_group(&"pow")
	sprite.sprite_frames = FRAMES
	sprite.play(&"hang" if hanging else &"tied")
	rope.draw.connect(_draw_rope)


func is_tied() -> bool:
	return state == State.TIED


## Bullets / knife / blasts. Pistol shots take 2 hits, a knife or grenade breaks it at once.
func take_damage(amount: int, _source := Vector2.INF) -> bool:
	if state != State.TIED:
		return false
	rope_hp -= maxi(amount, 1)
	_flash = 0.1
	HitSpark.spawn(HitSpark.fx_parent(self), global_position + Vector2(0, -50), GREEN)
	AudioManager.play_sfx(&"enemy_hit", 0.1, -6.0)
	if rope_hp <= 0:
		_break_rope()
	return true


func _break_rope() -> void:
	var parent := HitSpark.fx_parent(self)
	AudioManager.play_sfx(&"rope_snap")
	for i in 7:
		HitSpark.spawn(parent, global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-84.0, -24.0)), GREEN)
	FloatingText.spawn(parent, global_position + Vector2(-16, -110), "SNAP!", PixelFont.Style.CYAN)
	Game.hitstop(2)
	shape.set_deferred(&"disabled", true)
	state = State.LANDED  # stops the rope drawing on this redraw, refined below
	rope.queue_redraw()
	if hanging and not _on_ground():
		state = State.FALL
		_vy = 0.0
		sprite.play(&"fall")
	else:
		state = State.LANDED
		_timer = 0.35
		sprite.play(&"fall")


func _on_ground() -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -2), global_position + Vector2(0, 3), Layers.WORLD | Layers.PLATFORM)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash -= delta
		sprite.modulate = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color.WHITE
	match state:
		State.TIED:
			rope.queue_redraw()
		State.FALL:
			_vy += 1300.0 * delta
			var motion := _vy * delta
			var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, motion + 2.0), Layers.WORLD | Layers.PLATFORM)
			var hit := get_world_2d().direct_space_state.intersect_ray(q)
			if hit:
				global_position = hit.position
				state = State.LANDED
				_timer = 0.4
				AudioManager.play_sfx(&"land", 0.1)
				ScrollCamera.shake_at(self, 0.08)
				HitSpark.spawn(HitSpark.fx_parent(self), global_position + Vector2(0, -4), Color("c8c8d8"))
			else:
				global_position.y += motion
		State.LANDED:
			_timer -= delta
			if _timer <= 0.0:
				_start_badge()
		State.BADGE:
			_timer -= delta
			if _timer <= 0.0:
				_drop_loot()
				state = State.RUN
				sprite.play(&"run")
				_timer = 4.0
		State.RUN:
			_timer -= delta
			global_position.x += _dir * run_speed * delta
			sprite.flip_h = _dir < 0
			if _timer <= 0.0 or _is_offscreen():
				queue_free()


func _start_badge() -> void:
	state = State.BADGE
	_timer = 1.05
	sprite.play(&"badge")
	AudioManager.play_sfx(&"badge_beep")
	Game.announce(&"vo_clock_out")
	FloatingText.spawn(HitSpark.fx_parent(self), global_position + Vector2(-34, -118), "CLOCK OUT!", PixelFont.Style.GOLD, 2)
	FloatingText.spawn(HitSpark.fx_parent(self), global_position + Vector2(36, -96), "BEEP!", PixelFont.Style.CYAN)


func _drop_loot() -> void:
	var parent := HitSpark.fx_parent(self)
	var p := Pickup.from_reward(reward)
	parent.add_child.call_deferred(p)
	var at := global_position + Vector2(0, -44)
	p.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	AudioManager.play_sfx(&"pickup_weapon", 0.0, -8.0)


func _is_offscreen() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return false
	var half := get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x
	var c := cam.get_screen_center_position().x
	return global_position.x > c + half + 50.0 or global_position.x < c - half - 50.0


# --- Bug-worm rope ---------------------------------------------------------------------

func _draw_rope() -> void:
	if state != State.TIED:
		return
	var agitation := 1.0 + (3.0 if _flash > 0.0 else 0.0) + (1.0 if rope_hp < 2 else 0.0)
	# Coils around the torso.
	for i in 3:
		var y := -52.0 + i * 9.0
		var pts: Array[Vector2] = []
		for k in 12:
			var x := -17.0 + k * 3.2
			pts.append(Vector2(x, y + sin(_t * 7.0 * agitation + k * 0.9 + i * 2.0) * 2.4))
		_draw_worm(pts, i == 2)
	# Hanging line to the top of the screen.
	if hanging:
		var top := -global_position.y - 12.0
		var pts: Array[Vector2] = []
		var y := HEAD_Y
		while y > top:
			pts.append(Vector2(sin(_t * 5.0 * agitation + y * 0.09) * 4.0, y))
			y -= 3.0
		_draw_worm(pts, true)


func _draw_worm(pts: Array[Vector2], with_head: bool) -> void:
	for i in pts.size():
		var p := pts[i].round()
		rope.draw_circle(p, 5.5, Color(GREEN.r, GREEN.g, GREEN.b, 0.16))
	for i in pts.size():
		var p := pts[i].round()
		var seg := 3.0 if i % 2 == 0 else 2.6
		rope.draw_rect(Rect2(p - Vector2(seg, seg), Vector2(seg * 2.0, seg * 2.0)), GREEN_D)
		rope.draw_rect(Rect2(p - Vector2(seg - 1.0, seg - 1.0), Vector2(seg * 2.0 - 2.0, seg * 2.0 - 2.0)), GREEN)
		if i % 2 == 0:
			rope.draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 2)), GREEN_L)
	if with_head and not pts.is_empty():
		var h := pts[pts.size() - 1].round()
		rope.draw_rect(Rect2(h + Vector2(-1, -4), Vector2(3, 3)), Color("ff3a3a"))
		rope.draw_rect(Rect2(h + Vector2(-1, 1), Vector2(3, 3)), Color("ff3a3a"))
