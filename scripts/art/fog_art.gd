class_name FogArt
extends RefCounted
## "Overtime Fog Monster" (original): a slumped purple/green sludge office-worker with a crooked
## red tie, eye bags, a cracked coffee mug, and a fog-puffing mouth. Faces right.
## 88x88 frames, feet at FEET. Animations: idle (2), spit (3). Plus the toxic blob projectile.

const SIZE := Vector2i(88, 88)
const FEET := Vector2(44, 86)

enum { SLUDGE = 1, SLUDGE_D, TIE, EYE_G, PUPIL, BAG, MOUTH, MUG, COFFEE, FOG, FOG_D, DRIP, WHITE }

const RAMPS := {
	SLUDGE: [Color("1c0e2a"), Color("3a1c52"), Color("5e2e7a"), Color("8a4aa8"), Color("b878d0")],
	SLUDGE_D: [Color("120a1c"), Color("2a1640"), Color("422260"), Color("5e3080")],
	TIE: [Color("5a0812"), Color("a01828"), Color("e03040"), Color("ff7070")],
	EYE_G: [Color("c8ff6a")],
	PUPIL: [Color("1a0e10")],
	BAG: [Color("1a0a24"), Color("2a1238")],
	MOUTH: [Color("0e0614")],
	MUG: [Color("8a8aa0"), Color("c0c0d0"), Color("eeeef6"), Color("ffffff")],
	COFFEE: [Color("2a1208")],
	FOG: [Color("3a6a1a"), Color("5aa02a"), Color("8ae04a"), Color("c8ff8a")],
	FOG_D: [Color("4a1a5a"), Color("7a3a9a"), Color("a868c8")],
	DRIP: [Color("6ae04a"), Color("9aff6a")],
	WHITE: [Color("ffffff")],
}
const OUTLINE := Color("0c0612")


static func animations() -> Dictionary:
	return {
		&"idle": {"fps": 3.0, "loop": true, "frames": [_monster(0, 0.0), _monster(0, 1.5)]},
		&"spit": {"fps": 8.0, "loop": false, "frames": [_monster(1, -1.0), _monster(2, 1.0), _monster(3, 0.5)]},
	}


static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in a:
		out.append(v)
	return out


## pose: 0 idle, 1 inhale (puffed cheeks), 2 spit (open mouth + fog), 3 recover.
static func _monster(pose: int, bob: float) -> Image:
	var p := PixelPainter.new(SIZE.x, SIZE.y)
	var b := bob
	# Puddle base + drips.
	p.ellipse(Vector2(42, 82), 30.0, 5.0, SLUDGE_D)
	for x: float in [20.0, 34.0, 58.0, 66.0]:
		p.capsule(Vector2(x, 70), Vector2(x, 80), 2.2, SLUDGE)
	# Back arm holding the coffee mug.
	p.capsule(Vector2(26, 50 + b), Vector2(16, 62 + b), 5.0, SLUDGE_D)
	p.rect(8, 56 + b, 12, 12, MUG)
	p.rect(9, 57 + b, 10, 2, COFFEE)
	p.capsule(Vector2(6, 60 + b), Vector2(6, 64 + b), 1.6, MUG)
	p.line(Vector2(14, 58 + b), Vector2(11, 64 + b), PUPIL)  # crack
	# Slumped body mound.
	var puff := 2.0 if pose == 1 else 0.0
	p.poly(_pts([Vector2(14, 82), Vector2(18, 52 + b), Vector2(28, 34 + b), Vector2(46, 28 + b), Vector2(62, 34 + b),
		Vector2(72, 54 + b), Vector2(74, 82)]), SLUDGE)
	p.shade_line(Vector2(26, 38 + b), Vector2(44, 31 + b), 1, SLUDGE)
	p.shade_poly(_pts([Vector2(52, 36 + b), Vector2(72, 56 + b), Vector2(74, 82), Vector2(56, 82)]), -1, SLUDGE)
	for k in 5:
		p.ellipse(Vector2(24 + k * 10, 66 + (k % 2) * 6), 2.4, 1.6, SLUDGE_D)
	# Crooked tie on the "chest".
	p.poly(_pts([Vector2(46, 46 + b), Vector2(52, 46 + b), Vector2(50, 50 + b)]), TIE)
	p.poly(_pts([Vector2(48, 50 + b), Vector2(51, 50 + b), Vector2(55, 66 + b), Vector2(50, 70 + b), Vector2(46, 64 + b)]), TIE)
	p.shade_line(Vector2(49, 52 + b), Vector2(52, 64 + b), 1, TIE)
	# Head lump: tired eyes with heavy bags.
	p.ellipse(Vector2(50, 36 + b), 14.0 + puff, 11.0, SLUDGE)
	p.shade_line(Vector2(40, 29 + b), Vector2(52, 26 + b), 1, SLUDGE)
	for ex: float in [45.0, 56.0]:
		p.ellipse(Vector2(ex, 34 + b), 3.6, 2.6 if pose != 2 else 3.2, EYE_G)
		p.rect(ex - 0.5, 33.5 + b, 1.6, 1.6, PUPIL)
		p.ellipse(Vector2(ex, 38.6 + b), 3.8, 1.4, BAG)
		p.rect(ex - 4, 31 + b, 8, 1.2, SLUDGE_D)  # droopy lid
	# Mouth.
	match pose:
		1:
			p.ellipse(Vector2(56, 44 + b), 4.0, 3.0, SLUDGE_D)
		2:
			p.ellipse(Vector2(60, 44 + b), 5.0, 4.4, MOUTH)
			# Fog plume.
			for k in 5:
				var c := Vector2(66 + k * 4.0, 42 - k * 1.5 + b)
				p.ellipse(c, 4.0 + k * 0.9, 3.4 + k * 0.7, FOG if k % 2 == 0 else FOG_D)
		3:
			p.rect(55, 43 + b, 6, 2, MOUTH)
			p.ellipse(Vector2(68, 38 + b), 3.0, 2.6, FOG_D)
		_:
			p.rect(53, 44 + b, 7, 1.6, MOUTH)
	# Front arm drooping.
	p.capsule(Vector2(66, 52 + b), Vector2(76, 66 + b), 4.6, SLUDGE)
	p.capsule(Vector2(76, 66 + b), Vector2(78, 74 + b), 2.4, DRIP)
	# Steam / fog wisps on top of the head (overtime stress).
	p.capsule(Vector2(44, 22 + b), Vector2(46, 16 + b), 1.4, FOG_D)
	p.capsule(Vector2(54, 21 + b), Vector2(52, 14 + b), 1.4, FOG_D)
	return p.render(RAMPS, OUTLINE)


## 20x20 toxic slime glob (purple shell, green glowing core) + 2nd wobble frame.
static func toxic_blob() -> Image:
	var out := Image.create_empty(40, 20, false, Image.FORMAT_RGBA8)
	for f in 2:
		var p := PixelPainter.new(20, 20)
		var sq := 1.0 if f == 1 else 0.0
		p.ellipse(Vector2(10, 10), 8.6 + sq, 8.6 - sq, SLUDGE)
		p.ellipse(Vector2(10, 10), 5.6 + sq * 0.5, 5.6 - sq * 0.5, FOG)
		p.ellipse(Vector2(8.4, 8.0), 2.0, 2.0, WHITE)
		p.capsule(Vector2(4, 15), Vector2(3, 19), 1.4, DRIP)
		out.blit_rect(p.render(RAMPS, OUTLINE), Rect2i(0, 0, 20, 20), Vector2i(f * 20, 0))
	return out
