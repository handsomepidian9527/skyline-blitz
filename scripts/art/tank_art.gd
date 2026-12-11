class_name TankArt
extends RefCounted
## Py-Slug: original snake-themed blue/yellow battle tank (Python power-up).
## 128x96 hull frames, faces right, feet (ground contact) at FEET. The hero sits in the glass canopy.
## Hull animations: idle, move (tread cycle). The snake-head Vulcan cannon is a separate sprite
## with CANNON_DIRS baked rotations (Metal Slug style 360 degree turret), see cannon_frames().

const SIZE := Vector2i(128, 96)
const FEET := Vector2(64, 94)
## Cannon muzzle relative to the feet, facing right.
const PIVOT := Vector2(82, 46)
## Turret pivot relative to the feet, facing right (hull sprite is drawn at feet + (0, -46)).
const PIVOT_FROM_FEET := Vector2(18, -48)
const CANNON_DIRS := 16
const CANNON_SIZE := Vector2i(96, 96)
const CANNON_LEN := 41.0

enum { BLUE = 1, YELLOW, STEEL, TREAD, WHEEL, GLASS, SKIN, HAIR, BAND, EYE, RED, WHITE, GLOW }

const RAMPS := {
	BLUE: [Color("161c16"), Color("303c2c"), Color("56664b"), Color("879478"), Color("c1c8a3")],
	YELLOW: [Color("403421"), Color("75613b"), Color("a78e53"), Color("d4b46d"), Color("f3d99b")],
	STEEL: [Color("151a18"), Color("303934"), Color("526058"), Color("829188"), Color("bcc8ba")],
	TREAD: [Color("08080c"), Color("16161e"), Color("26262e"), Color("3a3a46")],
	WHEEL: [Color("10121a"), Color("262a38"), Color("424a60"), Color("66728c")],
	GLASS: [Color("0a3a58"), Color("1a7aa8"), Color("4cc0e8"), Color("a8f0ff"), Color("ffffff")],
	SKIN: [Color("5a2a1a"), Color("a85a3c"), Color("e8966a"), Color("ffc490"), Color("ffe6c8")],
	HAIR: [Color("180c08"), Color("30180e"), Color("52301c"), Color("7a4a2a"), Color("a06a40")],
	BAND: [Color("4a0812"), Color("8a1422"), Color("d0302e"), Color("ff6048"), Color("ffa080")],
	EYE: [Color("1a0e10")],
	RED: [Color("ff3a3a")],
	WHITE: [Color("ffffff")],
	GLOW: [Color("fff2a0")],
}
const OUTLINE := Color("12080e")


static func animations() -> Dictionary:
	var idle: Array[Image] = [_tank(0, 0), _tank(0, 1)]
	var move: Array[Image] = []
	for i in 4:
		move.append(_tank(i, i % 2))
	return {
		&"idle": {"fps": 4.0, "loop": true, "frames": idle},
		&"move": {"fps": 12.0, "loop": true, "frames": move},
	}


## Frame i points at angle i * 360 / CANNON_DIRS (0 = right, clockwise in screen space).
## Left-pointing frames are mirrored vertically so the snake head always stays upright.
static func cannon_frames() -> Array[Image]:
	var out: Array[Image] = []
	var c := Vector2(CANNON_SIZE) * 0.5
	for i in CANNON_DIRS:
		var a := TAU * i / CANNON_DIRS
		var p := PixelPainter.new(CANNON_SIZE.x, CANNON_SIZE.y)
		var flip := -1.0 if cos(a) < -0.01 else 1.0
		p.push(Transform2D(a, c) * Transform2D(0.0, Vector2(1.0, flip), 0.0, Vector2.ZERO))
		_cannon(p)
		p.pop()
		out.append(p.render(RAMPS, OUTLINE))
	return out


static func _cannon(p: PixelPainter) -> void:
	p.ellipse(Vector2.ZERO, 8.0, 8.0, STEEL)
	p.capsule(Vector2(0, 0), Vector2(14, 0), 6.0, BLUE)
	p.shade_line(Vector2(1, -4), Vector2(13, -4), 1, BLUE)
	p.poly(_pts([Vector2(12, -9), Vector2(30, -7), Vector2(38, -2), Vector2(38, 3), Vector2(30, 7), Vector2(12, 9)]), YELLOW)
	p.poly(_pts([Vector2(12, -9), Vector2(30, -7), Vector2(35, -4), Vector2(14, -3)]), BLUE)
	p.rect(19, -5, 5, 2.4, RED)
	p.px(22, -5, WHITE)
	# Rotary Vulcan barrels.
	p.rect(30, -4.5, 13, 3, STEEL)
	p.rect(30, 1.5, 13, 3, STEEL)
	p.rect(35, -5.6, 2.6, 11.2, YELLOW)
	p.rect(41.5, -2, 1.5, 4, EYE)
	p.poly(_pts([Vector2(24, 6), Vector2(27, 6), Vector2(25.5, 11)]), WHITE)
	p.poly(_pts([Vector2(30, 6), Vector2(33, 6), Vector2(31.5, 10.5)]), WHITE)


static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in a:
		out.append(v)
	return out


static func _tank(phase: int, bob: int) -> Image:
	var p := PixelPainter.new(SIZE.x, SIZE.y)
	var b := float(bob)
	# Rear snake-tail antenna.
	p.capsule(Vector2(22, 52 + b), Vector2(16, 46 + b), 3.0, BLUE)
	p.capsule(Vector2(16, 46 + b), Vector2(17, 36 + b), 2.6, YELLOW)
	p.capsule(Vector2(17, 36 + b), Vector2(12, 30 + b), 2.2, BLUE)
	p.ellipse(Vector2(11, 28 + b), 2.8, 2.8, YELLOW)
	p.px(10, int(27 + b), RED)
	# Treads, wheels, moving lugs.
	p.capsule(Vector2(26, 80), Vector2(102, 80), 12.0, TREAD)
	for i in 14:
		var x := 18 + ((i * 6 + phase * 2) % 84)
		p.rect(x, 66, 3, 2, WHEEL)
		p.rect(x, 91, 3, 2, WHEEL)
	for wx: int in [32, 48, 64, 80, 96]:
		p.ellipse(Vector2(wx, 80), 7.0, 7.0, WHEEL)
		p.ellipse(Vector2(wx, 80), 3.0, 3.0, STEEL)
		p.px(wx, 80, YELLOW)
	# Hull with yellow stripe and scale diamonds.
	p.poly(_pts([Vector2(18, 72 + b), Vector2(24, 56 + b), Vector2(104, 56 + b), Vector2(112, 72 + b)]), BLUE)
	p.shade_line(Vector2(26, 57 + b), Vector2(102, 57 + b), 1, BLUE)
	p.rect(26, 62 + b, 78, 3, YELLOW)
	for i in 7:
		var c := Vector2(31 + i * 11, 69 + b)
		p.poly(_pts([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), YELLOW)
	# Front plow + headlight.
	p.poly(_pts([Vector2(104, 58 + b), Vector2(118, 66 + b), Vector2(116, 78 + b), Vector2(104, 73 + b)]), STEEL)
	p.ellipse(Vector2(112, 67 + b), 2.6, 2.6, GLOW)
	# Turret base + glass canopy + pilot.
	p.poly(_pts([Vector2(36, 56 + b), Vector2(42, 38 + b), Vector2(84, 38 + b), Vector2(90, 56 + b)]), BLUE)
	p.rect(40, 52 + b, 44, 5, STEEL)
	p.ellipse(Vector2(60, 40 + b), 18.0, 14.0, GLASS)
	p.ellipse(Vector2(60, 43 + b), 7.0, 7.0, SKIN)
	p.ellipse(Vector2(58, 38 + b), 6.5, 4.0, HAIR)
	p.rect(53, 40 + b, 14, 3, BAND)
	p.poly(_pts([Vector2(53, 40 + b), Vector2(46, 43 + b), Vector2(47, 46 + b), Vector2(54, 43 + b)]), BAND)
	p.rect(65, 43 + b, 2, 2, EYE)
	p.arc(Vector2(60, 42 + b), 18.0, 2.4, -2.9, -0.9, GLASS)
	p.shade_line(Vector2(46, 34 + b), Vector2(55, 29 + b), 2, GLASS)
	# Turret ring (the rotating cannon sprite sits on top of it).
	p.ellipse(PIVOT + Vector2(0, b), 9.0, 9.0, STEEL)
	p.ellipse(PIVOT + Vector2(0, b), 4.0, 4.0, YELLOW)
	return p.render(RAMPS, OUTLINE)
