class_name ZombieBeam
extends Node2D
## Burnout Zombie super (Q): a thick gush of black coffee mixed with red "bug" garbage text
## that melts everything in front of the zombie for DURATION seconds.

const DURATION := 1.1
const RANGE := 460.0
const WIDTH := 30.0
const TICK := 0.06
const DAMAGE := 3
const JUNK: Array[String] = ["ERR", "0xDEAD", "NULL", "BUG", "!!", "#@?", "NaN", "SEGV"]

var dir := 1
var _t := 0.0
var _tick := 0.0
var _length := RANGE
var _query := RectangleShape2D.new()
var _junk: Array[Texture2D] = []


func _ready() -> void:
	z_index = 6
	for j in JUNK:
		_junk.append(UiKit.text_tex(j, PixelFont.Style.RED))
	AudioManager.play_sfx(&"zombie_vomit")


func is_active() -> bool:
	return _t < DURATION


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	var from := global_position
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(dir * RANGE, 0), Layers.WORLD)
	var hit := space.intersect_ray(ray)
	_length = absf(hit.position.x - from.x) if hit else RANGE
	ScrollCamera.shake_at(self, 0.06)
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		_query.size = Vector2(maxf(_length, 1.0), WIDTH)
		var q := PhysicsShapeQueryParameters2D.new()
		q.shape = _query
		q.transform = Transform2D(0.0, from + Vector2(dir * _length * 0.5, 0))
		q.collision_mask = Layers.ENEMY
		q.collide_with_areas = true
		var done: Array[Node] = []
		for r in space.intersect_shape(q, 32):
			var c: Node = r.collider
			if c.has_method("take_damage") and not done.has(c):
				done.append(c)
				c.take_damage(DAMAGE, from)
	queue_redraw()


func _draw() -> void:
	var grow := minf(_t / 0.12, 1.0)
	var fade := 1.0 if _t < DURATION - 0.2 else (DURATION - _t) / 0.2
	var len := _length * grow
	var w := WIDTH * (0.85 + 0.15 * sin(_t * 50.0))
	# Wobbling coffee stream: dark outer, brown body, foamy highlight.
	var x := 0.0
	while x < len:
		var wob := 3.0 * sin(_t * 30.0 + x * 0.08)
		var seg := Rect2(Vector2(x * dir - (8.0 if dir < 0 else 0.0), -w * 0.5 + wob), Vector2(8.0, w))
		draw_rect(seg.grow(2.0), Color(0.04, 0.02, 0.01, 0.9 * fade))
		draw_rect(seg, Color(0.22, 0.11, 0.05, fade))
		draw_rect(Rect2(seg.position + Vector2(0, w * 0.25), Vector2(8.0, w * 0.18)), Color(0.45, 0.25, 0.12, fade))
		x += 8.0
	# Red bug garbage riding the stream.
	for i in 7:
		var d := fmod(_t * 520.0 + i * 71.0, maxf(len, 1.0))
		var tex := _junk[(i + int(_t * 10.0)) % _junk.size()]
		var y := -w * 0.5 + fmod(i * 13.0, w - 8.0)
		draw_texture(tex, Vector2(d * dir - (tex.get_width() if dir < 0 else 0.0), y), Color(1, 1, 1, fade))
	# Splash at the impact point.
	var end := Vector2(len * dir, 0)
	for k in 5:
		var a := _t * 20.0 + k * 1.3
		draw_rect(Rect2(end + Vector2(cos(a) * 10.0, sin(a) * 10.0) - Vector2(3, 3), Vector2(6, 6)), Color(0.3, 0.15, 0.06, fade))
