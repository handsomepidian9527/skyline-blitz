class_name PowArt
extends RefCounted
## Original "burned-out engineer" POW: messy hair, round glasses, dark eye bags, gray hoodie,
## ID lanyard. 72x96 frames, faces right, feet at y=92 (FEET). The glowing Bug-worm rope is
## drawn at runtime on top (see PowEngineer), so these frames are the bare character.
## Animations: tied, hang, fall, badge, run.

const SIZE := Vector2i(72, 96)
const FEET := Vector2(36, 93)

enum { SKIN = 1, HAIR, GLASS, FRAME, HOOD, HOOD_D, STRAP, JEANS, SHOE, SOLE, LANYARD, CARD, CARD_B, EYE, EYE_W, MOUTH, EYEBAG, SPARK, SWEAT }

const RAMPS := {
	SKIN: [Color("6a3a28"), Color("b8704c"), Color("eeaa80"), Color("ffd0a8"), Color("ffe8d0")],
	HAIR: [Color("0c0808"), Color("1c1412"), Color("2e2220"), Color("463632")],
	GLASS: [Color("0e4a5a"), Color("2a8ea8"), Color("78d4ea"), Color("d0f8ff"), Color("ffffff")],
	FRAME: [Color("101018"), Color("26262e"), Color("3c3c48"), Color("5a5a6a")],
	HOOD: [Color("202838"), Color("3c4860"), Color("5c6c88"), Color("8494b0"), Color("b4c2d8")],
	HOOD_D: [Color("181e2c"), Color("2c364a"), Color("42506a"), Color("5c6c88")],
	STRAP: [Color("e8e8f0")],
	JEANS: [Color("141c3a"), Color("24346a"), Color("3a52a0"), Color("5a78d0"), Color("8aa4ee")],
	SHOE: [Color("5a5a68"), Color("9a9aaa"), Color("d8d8e4"), Color("ffffff")],
	SOLE: [Color("5a1018"), Color("a02030"), Color("d04050")],
	LANYARD: [Color("a01c28"), Color("e83a48"), Color("ff7a80")],
	CARD: [Color("9a9ab0"), Color("d0d0e0"), Color("f4f4fc"), Color("ffffff")],
	CARD_B: [Color("1a3c8c"), Color("2f6fd0"), Color("5aa0f0")],
	EYE: [Color("140c10")],
	EYE_W: [Color("ffffff")],
	MOUTH: [Color("5a1c18")],
	EYEBAG: [Color("5a3a6a"), Color("7a5a8a")],
	SPARK: [Color("fff6a0")],
	SWEAT: [Color("bfefff")],
}
const OUTLINE := Color("140a10")


static func animations() -> Dictionary:
	var tied: Array[Image] = [
		_eng({"sway": 0.0, "face": "sleepy"}),
		_eng({"sway": 1.0, "face": "dizzy"}),
	]
	var hang: Array[Image] = [
		_eng({"sway": -1.0, "face": "sleepy", "legs": "dangle", "dy": -2.0}),
		_eng({"sway": 1.0, "face": "dizzy", "legs": "dangle2", "dy": 0.0}),
	]
	var fall: Array[Image] = [_eng({"face": "scream", "legs": "fall", "arms": "up"})]
	var badge: Array[Image] = [
		_eng({"face": "happy", "arms": "badge0"}),
		_eng({"face": "happy", "arms": "badge"}),
		_eng({"face": "wink", "arms": "badge", "flash": true}),
		_eng({"face": "wink", "arms": "badge"}),
	]
	var run: Array[Image] = []
	for i in 4:
		run.append(_eng({"face": "happy", "legs": "run", "phase": TAU * i / 4.0, "arms": "swing", "dy": [0.0, -1.0, 0.0, -1.0][i]}))
	return {
		&"tied": {"fps": 3.0, "loop": true, "frames": tied},
		&"hang": {"fps": 2.5, "loop": true, "frames": hang},
		&"fall": {"fps": 1.0, "loop": false, "frames": fall},
		&"badge": {"fps": 6.0, "loop": false, "frames": badge},
		&"run": {"fps": 12.0, "loop": true, "frames": run},
	}


static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in a:
		out.append(v)
	return out


static func _leg(p: PixelPainter, hip: Vector2, ankle: Vector2) -> void:
	var knee := PixelPainter.ik(hip, ankle, 13.0, 13.0, -1.0)
	p.capsule(hip, knee, 5.0, JEANS)
	p.capsule(knee, ankle, 4.4, JEANS)
	p.shade_line(knee + Vector2(-2, -2), knee + Vector2(2, -2), -1, JEANS)
	p.poly(_pts([ankle + Vector2(-4, -2), ankle + Vector2(3, -2), ankle + Vector2(9, 1), ankle + Vector2(9, 4), ankle + Vector2(-4, 4)]), SHOE)
	p.rect(ankle.x - 4, ankle.y + 3.4, 13, 1.8, SOLE)


static func _arm(p: PixelPainter, shoulder: Vector2, hand: Vector2, back: bool) -> void:
	var elbow := PixelPainter.ik(shoulder, hand, 11.0, 11.0, 1.0)
	p.capsule(shoulder, elbow, 4.4, HOOD_D if back else HOOD)
	p.capsule(elbow, hand, 3.8, HOOD_D if back else HOOD)
	p.ellipse(hand, 3.0, 3.0, SKIN)


static func _eng(o: Dictionary) -> Image:
	var p := PixelPainter.new(SIZE.x, SIZE.y)
	var legs: String = o.get("legs", "stand")
	var arms: String = o.get("arms", "down")
	var face: String = o.get("face", "sleepy")
	var phase := float(o.get("phase", 0.0))
	p.push(Transform2D(0.0, Vector2(float(o.get("sway", 0.0)), float(o.get("dy", 0.0)))))
	var hip_b := Vector2(32, 68)
	var hip_f := Vector2(40, 68)
	# Far arm + legs first.
	match arms:
		"up": _arm(p, Vector2(30, 48), Vector2(20, 30), true)
		"swing": _arm(p, Vector2(30, 48), Vector2(30 + 9.0 * cos(phase + PI), 62 - 5.0 * sin(phase + PI)), true)
		_: _arm(p, Vector2(30, 48), Vector2(26, 64), true)
	match legs:
		"dangle":
			_leg(p, hip_b, Vector2(29, 86))
			_leg(p, hip_f, Vector2(42, 88))
		"dangle2":
			_leg(p, hip_b, Vector2(31, 88))
			_leg(p, hip_f, Vector2(40, 85))
		"fall":
			_leg(p, hip_b, Vector2(24, 84))
			_leg(p, hip_f, Vector2(48, 82))
		"run":
			_leg(p, hip_b, Vector2(36 + 12.0 * cos(phase + PI), 90 - maxf(0.0, -sin(phase + PI)) * 10.0))
			_leg(p, hip_f, Vector2(36 + 12.0 * cos(phase), 90 - maxf(0.0, -sin(phase)) * 10.0))
		_:
			_leg(p, hip_b, Vector2(30, 90))
			_leg(p, hip_f, Vector2(42, 90))
	# Hoodie torso, pocket, strings, lanyard + ID badge.
	p.poly(_pts([Vector2(24, 42), Vector2(48, 42), Vector2(51, 52), Vector2(50, 71), Vector2(25, 71), Vector2(23, 52)]), HOOD)
	p.shade_line(Vector2(25, 43), Vector2(47, 43), 1, HOOD)
	p.shade_poly(_pts([Vector2(40, 43), Vector2(50, 52), Vector2(49, 70), Vector2(40, 70)]), -1, HOOD)
	p.ellipse(Vector2(34, 41), 9.0, 4.0, HOOD_D)
	p.rect(28, 60, 17, 7, HOOD_D)
	p.shade_line(Vector2(28, 60), Vector2(45, 60), -1, HOOD_D)
	p.line(Vector2(34, 44), Vector2(33, 54), STRAP)
	p.line(Vector2(38, 44), Vector2(39, 53), STRAP)
	p.line(Vector2(32, 42), Vector2(37, 53), LANYARD, 1.6)
	p.rect(34, 52, 7, 9, CARD)
	p.rect(34, 52, 7, 2.6, CARD_B)
	p.rect(36, 56, 3, 3, SKIN)
	# Head.
	p.rect(33, 36, 9, 7, SKIN)
	p.ellipse(Vector2(38, 29), 11.0, 12.0, SKIN)
	p.ellipse(Vector2(30.6, 31), 2.0, 3.0, SKIN)
	p.shade_ellipse(Vector2(43, 38.5), 7.0, 3.0, -1, SKIN)  # stubble shadow
	p.poly(_pts([Vector2(48.6, 30), Vector2(52.4, 34), Vector2(48.6, 35)]), SKIN)
	# Messy hair + one stray strand.
	p.ellipse(Vector2(37, 21.5), 12.0, 8.0, HAIR)
	p.poly(_pts([Vector2(26, 20), Vector2(23, 11), Vector2(32, 17)]), HAIR)
	p.poly(_pts([Vector2(33, 16), Vector2(35, 6), Vector2(40, 15)]), HAIR)
	p.poly(_pts([Vector2(40, 16), Vector2(47, 9), Vector2(47, 20)]), HAIR)
	p.line(Vector2(35, 7), Vector2(39, 2), HAIR)
	p.shade_line(Vector2(30, 19), Vector2(40, 15), 1, HAIR)
	p.rect(29, 24, 3, 8, HAIR)
	# Round glasses with eye bags.
	p.line(Vector2(38, 28), Vector2(31.5, 27), FRAME)
	p.ellipse(Vector2(44, 29), 5.6, 5.6, FRAME)
	p.ellipse(Vector2(44, 29), 4.4, 4.4, GLASS)
	p.shade_line(Vector2(41.4, 26.6), Vector2(43.6, 25.6), 2, GLASS)
	p.ellipse(Vector2(44, 35.4), 4.8, 1.5, EYEBAG)
	match face:
		"sleepy":
			p.ellipse(Vector2(44.6, 29.4), 2.4, 2.4, EYE_W)
			p.rect(45, 28.6, 2, 2, EYE)
			p.rect(39.6, 24, 9.4, 5.2, SKIN)  # drooping eyelid
			p.rect(39.6, 29, 9.4, 1.0, EYE)
			p.rect(44, 38.4, 5, 1.0, MOUTH)
		"dizzy":
			p.arc(Vector2(44, 29), 3.2, 0.9, -3.0, 2.4, EYE)
			p.rect(43.4, 28.4, 1.2, 1.2, EYE)
			p.rect(43, 38, 6, 1.4, MOUTH)
			p.rect(48, 22, 1.6, 2.4, SWEAT)
		"scream":
			p.ellipse(Vector2(44.4, 29), 3.4, 3.8, EYE_W)
			p.rect(45.4, 28, 2, 2.4, EYE)
			p.rect(44, 36, 6.4, 7, MOUTH)
			p.rect(44.4, 36, 5.6, 1.6, EYE_W)
			p.rect(50, 20, 1.6, 3, SWEAT)
		"wink":
			p.rect(41, 29.2, 7, 1.4, EYE)
			p.rect(43, 37.4, 7, 3.4, MOUTH)
			p.rect(43.4, 37.4, 6.2, 1.4, EYE_W)
		_:
			p.arc(Vector2(44.6, 30.6), 3.0, 1.2, -PI + 0.3, -0.3, EYE)
			p.rect(43, 37.4, 7, 3.4, MOUTH)
			p.rect(43.4, 37.4, 6.2, 1.4, EYE_W)
	# Near arm (and the raised ID badge).
	match arms:
		"up": _arm(p, Vector2(46, 48), Vector2(56, 28), false)
		"swing": _arm(p, Vector2(46, 48), Vector2(46 + 9.0 * cos(phase), 61 - 5.0 * sin(phase)), false)
		"badge0": _arm(p, Vector2(46, 48), Vector2(55, 42), false)
		"badge":
			_arm(p, Vector2(46, 48), Vector2(57, 36), false)
			p.rect(52, 8, 15, 21, CARD)
			p.rect(52, 8, 15, 6, CARD_B)
			p.rect(54, 9.4, 7, 1.6, CARD)
			p.ellipse(Vector2(59.5, 20), 3.6, 3.6, SKIN)
			p.rect(55, 25, 9, 1.4, CARD_B)
			p.line(Vector2(59.5, 8), Vector2(59.5, 4), LANYARD)
			if o.get("flash", false):
				for a in 8:
					var d := Vector2.from_angle(a * PI / 4.0)
					p.line(Vector2(59.5, 18) + d * 15.0, Vector2(59.5, 18) + d * 20.0, SPARK, 1.6)
		_: _arm(p, Vector2(46, 48), Vector2(47, 64), false)
	p.pop()
	return p.render(RAMPS, OUTLINE)
