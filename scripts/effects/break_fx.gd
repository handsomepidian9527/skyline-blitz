class_name BreakFx
extends Node2D
## BREAK bomb detonation fx: cyan / neon-purple glitch shockwave ring (with torn scanline bars),
## a huge glitching "BREAK!" word and flying "CONTINUE;" / "RETURN;" keyword particles.
## BreakFx.burst(parent, at, radius) spawns the whole package.

const LIFE := 0.55
const KEYWORDS: Array[String] = ["CONTINUE;", "RETURN;", "BREAK;", "CONTINUE;", "RETURN;", "EXIT;"]
const CYAN := Color("5af0ff")
const PURPLE := Color("d050ff")

var radius := 92.0
var _t := 0.0
var _bars: Array[Vector4] = []  # angle, length, thickness, color id


static func burst(parent: Node, at: Vector2, blast_radius := 92.0) -> void:
	var ring := BreakFx.new()
	ring.radius = blast_radius * 1.15
	parent.add_child(ring)
	ring.global_position = at
	BreakText.spawn(parent, at + Vector2(0, -26))
	for i in KEYWORDS.size() + 2:
		KeywordParticle.spawn(parent, at + Vector2(0, -10), KEYWORDS[i % KEYWORDS.size()], i)


func _ready() -> void:
	z_index = 24
	_reroll()


func _reroll() -> void:
	_bars.clear()
	for i in 14:
		_bars.append(Vector4(randf() * TAU, randf_range(14.0, 46.0), randf_range(2.0, 5.0), float(randi() % 3)))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	if int(_t * 30.0) != int((_t - delta) * 30.0):
		_reroll()
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var r := radius * (1.0 - pow(1.0 - k, 3.0))
	var a := 1.0 - k * k
	# Three offset rings (RGB-split look): purple, cyan, white core.
	for ring: Array in [[PURPLE, 4.0, 3.0], [CYAN, -3.0, 3.0], [Color.WHITE, 0.0, 2.0]]:
		var col: Color = ring[0]
		var segs := 72
		for i in segs:
			var ang := TAU * i / segs
			var jitter := 2.0 * sin(ang * 7.0 + _t * 60.0)
			var pt := (Vector2.from_angle(ang) * (r + float(ring[1]) + jitter)).round()
			var sz: float = ring[2]
			draw_rect(Rect2(pt - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(col, a))
	# Torn glitch bars hugging the ring.
	for b in _bars:
		var ang := b.x
		var base := Vector2.from_angle(ang) * r
		var col := CYAN if int(b.w) == 0 else (PURPLE if int(b.w) == 1 else Color.WHITE)
		var horizontal := absf(cos(ang)) < 0.8
		var rect := Rect2(base.round() - Vector2(b.y * 0.5, b.z * 0.5), Vector2(b.y, b.z)) if horizontal \
			else Rect2(base.round() - Vector2(b.z * 0.5, b.y * 0.5), Vector2(b.z, b.y))
		draw_rect(rect, Color(col, a * 0.9))
	# Inner flash.
	if k < 0.25:
		draw_circle(Vector2.ZERO, radius * 0.35 * (1.0 - k * 4.0) + 2.0, Color(0.7, 1.0, 1.0, 0.5 * (1.0 - k * 4.0)))


## "BREAK!" in huge pixel type with a purple / cyan split shadow and a jittering glitch.
class BreakText extends Node2D:
	const LIFE_T := 0.95
	var _t := 0.0
	var _base: Sprite2D
	var _cyan: Sprite2D
	var _purple: Sprite2D

	static func spawn(parent: Node, at: Vector2) -> void:
		var n := BreakText.new()
		parent.add_child(n)
		n.global_position = at

	func _ready() -> void:
		z_index = 26
		var white := ImageTexture.create_from_image(PixelFont.render("BREAK!", PixelFont.Style.SILVER))
		var cy := ImageTexture.create_from_image(PixelFont.render("BREAK!", PixelFont.Style.CYAN))
		var pu := ImageTexture.create_from_image(PixelFont.render("BREAK!", PixelFont.Style.MAGENTA))
		_purple = _make(pu, Vector2(4, 3))
		_cyan = _make(cy, Vector2(-3, -2))
		_base = _make(white, Vector2.ZERO)
		scale = Vector2(0.4, 0.4)

	func _make(tex: Texture2D, off: Vector2) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = tex
		s.position = off
		s.scale = Vector2(3, 3)
		add_child(s)
		return s

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE_T:
			queue_free()
			return
		var k := _t / LIFE_T
		var pop := minf(_t / 0.1, 1.0)
		scale = Vector2.ONE * lerpf(0.4, 1.0, pop) * (1.0 + 0.08 * sin(_t * 40.0))
		position.y -= 22.0 * delta * (1.0 - k)
		# Glitch: split layers jitter, occasionally tear sideways.
		var j := 5.0 if int(_t * 24.0) % 3 == 0 else 2.0
		_purple.position = Vector2(4 + randf_range(-j, j), 3 + randf_range(-1, 1))
		_cyan.position = Vector2(-3 + randf_range(-j, j), -2 + randf_range(-1, 1))
		_base.visible = int(_t * 30.0) % 7 != 3
		var a := 1.0 if k < 0.7 else (1.0 - k) / 0.3
		modulate.a = a


## A programming keyword that bursts outward, tumbles and fades.
class KeywordParticle extends Sprite2D:
	const LIFE_P := 1.0
	var vel := Vector2.ZERO
	var spin := 0.0
	var _t := 0.0

	static func spawn(parent: Node, at: Vector2, word: String, index: int) -> void:
		var p := KeywordParticle.new()
		var style := PixelFont.Style.CYAN if index % 2 == 0 else PixelFont.Style.MAGENTA
		p.texture = ImageTexture.create_from_image(PixelFont.render(word, style))
		p.z_index = 25
		var ang := -PI * 0.5 + randf_range(-1.25, 1.25)
		p.vel = Vector2.from_angle(ang) * randf_range(110.0, 230.0)
		p.spin = randf_range(-2.5, 2.5)
		parent.add_child(p)
		p.global_position = at

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE_P:
			queue_free()
			return
		vel.y += 340.0 * delta
		position += vel * delta
		rotation += spin * delta
		modulate.a = 1.0 if _t < 0.6 else (LIFE_P - _t) / 0.4
		visible = int(_t * 28.0) % 9 != 4  # flicker like corrupted text
