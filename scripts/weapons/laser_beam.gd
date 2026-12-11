class_name LaserBeam
extends Node2D
## WHILE(true) beam: continuous piercing ray from the muzzle to the first solid wall.
## Damages everything with take_damage() inside the beam every beam_tick seconds.
## Drives the AudioManager "laser_while" loop while active.

const LOOP_SFX := &"laser_while"

var active := false
var origin := Vector2.ZERO
var end_point := Vector2.ZERO
var color := Color("d070ff")
var width := 10.0
var _tick := 0.0
var _t := 0.0
var _query_shape := RectangleShape2D.new()
var _tag_tex: Texture2D


func _ready() -> void:
	_tag_tex = UiKit.text_tex("while(true)", PixelFont.Style.SILVER)
	top_level = true
	z_index = 5
	visible = false


## Returns true on frames where a damage tick (= one round of ammo) was spent.
func fire(from: Vector2, dir: Vector2, weapon: WeaponData, damage: int, delta: float) -> bool:
	var ticked := false
	if not active:
		active = true
		visible = true
		_tick = 0.0
		AudioManager.start_loop(LOOP_SFX, -4.0)
	color = weapon.beam_color
	width = weapon.beam_width
	origin = from
	dir = dir.normalized()
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(from, from + dir * weapon.beam_range, Layers.WORLD)
	var hit := space.intersect_ray(ray)
	end_point = hit.position if hit else from + dir * weapon.beam_range
	end_point = from + dir * ScrollCamera.clip_length(self, from, dir, from.distance_to(end_point))
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		ticked = true
		_tick = weapon.beam_tick
		for target in _targets_in_beam(space, dir):
			if target.has_method("try_deflect") and target.try_deflect(dir, end_point):
				continue
			target.take_damage(damage, end_point)
			if randf() < 0.5:
				HitSpark.spawn(HitSpark.fx_parent(self), (target as Node2D).global_position + Vector2(randf_range(-6, 6), randf_range(-50, -10)), color.lightened(0.4))
	queue_redraw()
	return ticked


func stop() -> void:
	active = false
	visible = false
	AudioManager.stop_loop(LOOP_SFX)


func get_length() -> float:
	return origin.distance_to(end_point)


func _targets_in_beam(space: PhysicsDirectSpaceState2D, dir: Vector2) -> Array[Node]:
	var length := get_length()
	_query_shape.size = Vector2(maxf(length, 1.0), width)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _query_shape
	q.transform = Transform2D(dir.angle(), origin + dir * length * 0.5)
	q.collision_mask = Layers.ENEMY
	q.collide_with_areas = true
	var out: Array[Node] = []
	for r in space.intersect_shape(q, 32):
		var c: Node = r.collider
		if c.has_method("take_damage") and not out.has(c):
			out.append(c)
	return out


func _draw() -> void:
	if not active:
		return
	var length := get_length()
	var pulse := 1.0 + 0.25 * sin(_t * 40.0)
	draw_set_transform(origin, (end_point - origin).angle())
	var w := width * pulse
	draw_rect(Rect2(0, -w * 0.5 - 2, length, w + 4), Color(color, 0.25))
	draw_rect(Rect2(0, -w * 0.5, length, w), color)
	draw_rect(Rect2(0, -w * 0.25, length, w * 0.5), color.lightened(0.5))
	draw_rect(Rect2(0, -1, length, 2), Color.WHITE)
	# Scrolling "loop" segments along the beam.
	var seg := 24.0
	var off := fmod(_t * 600.0, seg)
	var x := off
	while x < length:
		draw_rect(Rect2(x, -w * 0.5, 4, w), Color(1, 1, 1, 0.35))
		x += seg
	# Flickering "while(true)" code stripes riding along the beam (kept upright).
	draw_set_transform(Vector2.ZERO, 0.0)
	var dir := (end_point - origin).normalized()
	var upright := 0.0 if dir.x >= -0.01 else PI
	var step := 120.0
	var start := fmod(_t * 260.0, step)
	var k := 0
	var d := start + 30.0
	while d < length - 40.0:
		if (int(_t * 8.0) + k) % 3 != 0:
			var at := origin + dir * d - dir.orthogonal() * (w * 0.5 + 7.0)
			draw_set_transform(at, dir.angle() + upright)
			draw_texture(_tag_tex, -_tag_tex.get_size() * 0.5, Color(1, 1, 1, 0.9))
		d += step
		k += 1
	draw_set_transform(origin, (end_point - origin).angle())
	# Muzzle and impact flares.
	var r := 6.0 * pulse
	draw_rect(Rect2(-r, -r, r * 2, r * 2), Color(color, 0.6))
	draw_rect(Rect2(-r * 0.5, -r * 0.5, r, r), Color.WHITE)
	draw_set_transform(end_point, 0.0)
	var e := 8.0 + 4.0 * sin(_t * 55.0)
	draw_rect(Rect2(-e, -2, e * 2, 4), Color.WHITE)
	draw_rect(Rect2(-2, -e, 4, e * 2), Color.WHITE)
	draw_rect(Rect2(-4, -4, 8, 8), color.lightened(0.6))
