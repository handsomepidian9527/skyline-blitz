class_name V4Art
extends RefCounted
## Procedural art for the v4 units: Firewall Trooper (shield bug), Parachute Bug canopy,
## explosive oil drum and overheated server. All original designs; units face RIGHT.
## Baked by tools/bake_art_v4.gd.

const TROOPER_SIZE := Vector2i(64, 84)
const SHIELD_SIZE := Vector2i(30, 62)
const CANOPY_SIZE := Vector2i(80, 56)
const DRUM_SIZE := Vector2i(32, 42)
const SERVER_SIZE := Vector2i(38, 54)
const HERO_CANOPY_SIZE := Vector2i(104, 73)
const TOWER_SIZE := Vector2i(64, 112)

enum {
	CARAPACE = 1, CARAPACE_D, LEG, STEEL, STEEL_D, RED_EYE, BRICK, BRICK_D, FRAME, FLAME,
	FLAME_CORE, CANOPY_A, CANOPY_B, STRING, DRUM, BAND, GLOW, GLOW_HOT, RACK, LED, VENT, GUN,
	CANOPY_HA, CANOPY_HB, TIN, SOOT,
}

const RAMPS := {
	CARAPACE: [Color("1e2a0e"), Color("38501a"), Color("5a7e28"), Color("86ae3e"), Color("c0e070")],
	CARAPACE_D: [Color("141c0a"), Color("263812"), Color("3c561c"), Color("567a2a")],
	LEG: [Color("10141e"), Color("262c3c"), Color("3e4658"), Color("5e6880")],
	STEEL: [Color("1a2030"), Color("343e56"), Color("5a6884"), Color("8a9ab8"), Color("c8d4ec")],
	STEEL_D: [Color("10141e"), Color("1e2434"), Color("2e3648"), Color("444e66")],
	RED_EYE: [Color("ff3a3a")],
	BRICK: [Color("4a1208"), Color("8a2410"), Color("c8401a"), Color("ee6a2a"), Color("ffa860")],
	BRICK_D: [Color("2a0a06"), Color("4a140a"), Color("6a2010"), Color("8a3018")],
	FRAME: [Color("1a2030"), Color("3a4460"), Color("6a7898"), Color("a0b0cc"), Color("e2e8f2")],
	FLAME: [Color("ffb02a")],
	FLAME_CORE: [Color("fff0a0")],
	CANOPY_A: [Color("0a3a48"), Color("14708a"), Color("3cc0d8"), Color("9cf4ff"), Color("ffffff")],
	CANOPY_B: [Color("3a1040"), Color("6a2070"), Color("a040b0"), Color("d070ff"), Color("f0c0ff")],
	STRING: [Color("c8d4ec")],
	DRUM: [Color("3a0a0a"), Color("6a1414"), Color("a82020"), Color("d84030"), Color("ff8a6a")],
	BAND: [Color("1a1410"), Color("3a3020"), Color("c8a020"), Color("ffd24a")],
	GLOW: [Color("ff6a1a")],
	GLOW_HOT: [Color("ffe080")],
	RACK: [Color("0a0a10"), Color("161822"), Color("242836"), Color("3a4052"), Color("5a6278")],
	LED: [Color("ff2a2a")],
	VENT: [Color("ff8a2a")],
	GUN: [Color("10121a"), Color("242834"), Color("3e4656"), Color("66728a"), Color("a0acc4")],
	CANOPY_HA: [Color("6a5a48"), Color("b0a088"), Color("e8dcc0"), Color("fff8e8"), Color("ffffff")],
	CANOPY_HB: [Color("4a0c0c"), Color("8a1a1a"), Color("d03028"), Color("ff6a50"), Color("ffb090")],
	TIN: [Color("1c2a24"), Color("34483c"), Color("56705c"), Color("82a088"), Color("b8d0b8")],
	SOOT: [Color("0c0a0e")],
}
const OUTLINE := Color("1a0f14")


# --- Firewall Trooper ------------------------------------------------------------------

## { "walk": 4 frames (shield carried), "guard": 2 frames (braced), "exposed": 4 frames
## (shield lost: arms flail) }. Origin = bottom center. The shield itself is a separate sprite.
static func trooper_animations() -> Dictionary:
	var walk: Array[Image] = []
	var exposed: Array[Image] = []
	for f in 4:
		walk.append(_trooper(f, false, true))
		exposed.append(_trooper(f, false, false))
	var guard: Array[Image] = []
	for f in 2:
		guard.append(_trooper(f, true, true))
	return {"walk": walk, "guard": guard, "exposed": exposed}


static func _trooper(f: int, braced: bool, armed: bool) -> Image:
	var p := PixelPainter.new(TROOPER_SIZE.x, TROOPER_SIZE.y)
	var phase := f * PI * 0.5
	var bob := 0.0 if braced else absf(sin(phase)) * 1.5
	var lean := 0.10 if braced else 0.0
	p.push(Transform2D(lean, Vector2(30, 70)) * Transform2D(0.0, Vector2(-30, -70 + bob)))
	# Back leg / back arm (dark, behind the body).
	var swing := 0.0 if braced else sin(phase) * 6.0
	_leg(p, Vector2(26, 58), Vector2(22 - swing, 83), -1.0)
	p.capsule(Vector2(24, 36), Vector2(18, 48), 2.2, LEG)
	# Thorax + abdomen (upright beetle in armor).
	p.ellipse(Vector2(27, 54), 12, 9, CARAPACE_D)
	p.ellipse(Vector2(29, 40), 13, 14, CARAPACE)
	p.shade_line(Vector2(19, 32), Vector2(33, 28), 1, CARAPACE)
	p.shade_line(Vector2(29, 27), Vector2(29, 53), -1, CARAPACE)
	p.rect(20, 46, 18, 4, STEEL)  # belt
	p.rect(27, 46.5, 4, 3, BAND)
	# Helmet head with a red visor slit.
	p.ellipse(Vector2(33, 20), 10, 9, CARAPACE_D)
	p.ellipse(Vector2(32, 15), 11, 6.5, STEEL)
	p.shade_line(Vector2(24, 12), Vector2(36, 10), 1, STEEL)
	p.rect(31, 18.5, 11, 3, RED_EYE)
	p.line(Vector2(28, 9), Vector2(24, 1 + (f % 2)), LEG)
	p.line(Vector2(35, 9), Vector2(40, 2 - (f % 2)), LEG)
	# Front leg.
	_leg(p, Vector2(31, 58), Vector2(35 + swing, 83), 1.0)
	# Front arm: holds the shield handle (or flails when the shield is gone).
	if armed:
		var reach := 46.0 if braced else 44.0
		p.capsule(Vector2(32, 34), Vector2(reach - 4, 40), 2.6, LEG)
		p.capsule(Vector2(reach - 4, 40), Vector2(reach, 38), 2.4, LEG)
		# Little blaster poking over the shield top.
		p.rect(36, 23, 16, 3.4, GUN)
		p.rect(34, 25, 5, 5, GUN)
	else:
		var wave := sin(phase * 2.0) * 7.0
		p.capsule(Vector2(32, 34), Vector2(42, 24 + wave), 2.4, LEG)
		p.capsule(Vector2(24, 36), Vector2(14, 26 - wave), 2.2, LEG)
	p.pop()
	return p.render(RAMPS, OUTLINE)


static func _leg(p: PixelPainter, hip: Vector2, foot: Vector2, bend: float) -> void:
	var knee := PixelPainter.ik(hip, foot, 13.0, 13.5, bend)
	p.capsule(hip, knee, 2.6, LEG)
	p.capsule(knee, foot, 2.2, LEG)
	p.rect(foot.x - 3, foot.y - 2.5, 8, 2.5, STEEL_D)


## Big "firewall" riot shield: steel frame, red-hot brick wall, flame glyph. Centered origin.
static func trooper_shield() -> Image:
	var p := PixelPainter.new(SHIELD_SIZE.x, SHIELD_SIZE.y)
	var w := float(SHIELD_SIZE.x)
	var h := float(SHIELD_SIZE.y)
	p.poly(PackedVector2Array([Vector2(3, 1), Vector2(w - 3, 1), Vector2(w - 1, 5), Vector2(w - 1, h - 6),
		Vector2(w / 2, h - 1), Vector2(1, h - 6), Vector2(1, 5)]), FRAME)
	p.poly(PackedVector2Array([Vector2(5, 4), Vector2(w - 5, 4), Vector2(w - 4, 7), Vector2(w - 4, h - 8),
		Vector2(w / 2, h - 4.5), Vector2(4, h - 8), Vector2(4, 7)]), BRICK)
	# Brick courses.
	var y := 9.0
	var row := 0
	while y < h - 10:
		p.shade_line(Vector2(5, y), Vector2(w - 5, y), -2, BRICK)
		var x := 8.0 + (5.0 if row % 2 else 0.0)
		while x < w - 5:
			p.shade_line(Vector2(x, y - 5), Vector2(x, y), -2, BRICK)
			x += 10.0
		y += 6.0
		row += 1
	# Flame glyph.
	p.poly(PackedVector2Array([Vector2(w / 2, 18), Vector2(w / 2 + 6, 30), Vector2(w / 2 + 4, 37),
		Vector2(w / 2 - 4, 37), Vector2(w / 2 - 6, 30)]), FLAME)
	p.poly(PackedVector2Array([Vector2(w / 2, 26), Vector2(w / 2 + 3, 32), Vector2(w / 2 + 2, 36),
		Vector2(w / 2 - 2, 36), Vector2(w / 2 - 3, 32)]), FLAME_CORE)
	p.shade_line(Vector2(3, 3), Vector2(3, h - 8), 1, FRAME)
	return p.render(RAMPS, OUTLINE)


# --- Parachute Bug -----------------------------------------------------------------------

## Striped canopy + shroud lines that meet at the bottom center (the bug's back).
static func para_canopy() -> Image:
	return _canopy(CANOPY_SIZE, CANOPY_A, CANOPY_B)


## Bigger red / white canopy for the hero's intro drop (same shape as the Parachute Bug's).
static func hero_canopy() -> Image:
	return _canopy(HERO_CANOPY_SIZE, CANOPY_HA, CANOPY_HB)


static func _canopy(size: Vector2i, mat_a: int, mat_b: int) -> Image:
	var p := PixelPainter.new(size.x, size.y)
	var zoom := float(size.x) / CANOPY_SIZE.x
	p.push(Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2.ZERO))
	var c := Vector2(CANOPY_SIZE.x * 0.5, 22)
	var stripes := 6
	for i in stripes:
		var a0 := PI + PI * i / stripes
		var a1 := PI + PI * (i + 1) / stripes
		var pts := PackedVector2Array([c])
		for k in 7:
			var a := lerpf(a0, a1, k / 6.0)
			pts.append(c + Vector2(cos(a) * 37.0, sin(a) * 20.0))
		p.poly(pts, mat_a if i % 2 == 0 else mat_b)
	# Scalloped lower hem.
	for i in stripes:
		var x := 3.0 + i * 74.0 / stripes
		p.ellipse(Vector2(x + 6, 22), 6.5, 3.0, mat_a if i % 2 == 0 else mat_b)
	p.shade_line(Vector2(12, 12), Vector2(40, 3), 1)
	var anchor := Vector2(CANOPY_SIZE.x * 0.5, CANOPY_SIZE.y - 1)
	for x: float in [5.0, 22.0, 58.0, 75.0]:
		p.line(Vector2(x, 24), anchor, STRING)
	p.pop()
	return p.render(RAMPS, OUTLINE)


# --- Enemy server watchtower ------------------------------------------------------------------

## { "intact": 2 frames (LEDs blink), "cracked": 2 frames (split tin, hot glow), "wreck": 1 }.
## Tin server shack on a steel lattice tower. Origin = bottom center.
static func tower_animations() -> Dictionary:
	var intact: Array[Image] = []
	var cracked: Array[Image] = []
	for f in 2:
		intact.append(_tower(f, false))
		cracked.append(_tower(f, true))
	var wreck: Array[Image] = [_tower_wreck()]
	return {"intact": intact, "cracked": cracked, "wreck": wreck}


static func _tower_ramps() -> Dictionary:
	var palette := RAMPS.duplicate()
	palette[STEEL] = [Color("192019"), Color("343e33"), Color("586856"), Color("8a9b82"), Color("c2ccb4")]
	palette[STEEL_D] = [Color("111813"), Color("222c24"), Color("37453a"), Color("536455")]
	palette[FRAME] = [Color("18201b"), Color("38463b"), Color("687a69"), Color("9dac98"), Color("c6d1bb")]
	palette[LED] = [Color("59c9cf")]
	return palette


static func _tower(f: int, cracked: bool) -> Image:
	var p := PixelPainter.new(TOWER_SIZE.x, TOWER_SIZE.y)
	# Lattice legs + cross braces.
	p.capsule(Vector2(16, 68), Vector2(48, 104), 1.4, STEEL_D)
	p.capsule(Vector2(48, 68), Vector2(16, 104), 1.4, STEEL_D)
	p.rect(10, 64, 5, 45, STEEL)
	p.rect(49, 64, 5, 45, STEEL)
	p.rect(10, 84, 44, 3, STEEL)
	for y: float in [70.0, 78.0, 92.0, 100.0]:
		p.rect(28, y, 8, 1.5, STEEL_D)  # ladder rungs
	p.rect(27, 64, 1.5, 44, STEEL_D)
	p.rect(35.5, 64, 1.5, 44, STEEL_D)
	p.rect(5, 108, 54, 4, STEEL_D)
	for x: float in [8.0, 30.0, 53.0]:
		p.rect(x, 109, 2, 2, FRAME)
	# Antenna + dish.
	p.line(Vector2(46, 3), Vector2(46, 17), FRAME)
	p.ellipse(Vector2(41, 8), 4.5, 3.0, STEEL)
	p.rect(45, 1.5, 3, 3, LED if f == 0 else GLOW_HOT)
	# Corrugated roof.
	p.poly(PackedVector2Array([Vector2(2, 21), Vector2(62, 15), Vector2(62, 21), Vector2(2, 27)]), STEEL)
	for x in range(6, 62, 5):
		p.shade_line(Vector2(x, 26.5 - x * 0.1), Vector2(x, 21.5 - x * 0.1), -1, STEEL)
	# Tin shack.
	p.rect(6, 26, 52, 36, TIN)
	for x in range(10, 58, 4):
		p.shade_line(Vector2(x, 27), Vector2(x, 61), -1, TIN)
	p.shade_line(Vector2(7, 27), Vector2(57, 27), 1, TIN)
	# Lookout slit with the guard's red visor.
	p.rect(10, 31, 18, 8, RACK)
	p.rect(13 + f * 5, 34, 5, 2, RED_EYE)
	# Open server bay.
	p.rect(32, 30, 22, 28, RACK)
	for u in 4:
		var y := 32.0 + u * 6.5
		p.rect(34, y, 18, 5, STEEL_D)
		p.rect(36, y + 1.5, 8, 2, VENT if cracked and (u + f) % 2 == 0 else GLOW if cracked else STEEL)
		p.rect(46, y + 1.5, 2, 2, (GLOW_HOT if (u + f) % 2 == 0 else LED) if cracked else (LED if (u + f) % 3 == 0 else FLAME_CORE))
		p.rect(49, y + 1.5, 2, 2, LED)
	# Hazard band + rivets.
	p.rect(6, 59, 52, 4, BAND)
	for k in 7:
		p.poly(PackedVector2Array([Vector2(7 + k * 8, 63), Vector2(11 + k * 8, 59), Vector2(14 + k * 8, 59), Vector2(10 + k * 8, 63)]), RACK)
	for c: Vector2 in [Vector2(8, 29), Vector2(55, 29), Vector2(8, 56), Vector2(29, 44)]:
		p.rect(c.x, c.y, 1.5, 1.5, FRAME)
	# Power cable down a leg.
	p.line(Vector2(52, 62), Vector2(56, 84), RACK)
	p.line(Vector2(56, 84), Vector2(53, 108), RACK)
	if cracked:
		# Split tin plates, scorch marks and a red-hot breach.
		for seg: Array in [[Vector2(9, 42), Vector2(15, 47)], [Vector2(15, 47), Vector2(12, 53)], [Vector2(12, 53), Vector2(20, 58)],
				[Vector2(24, 27), Vector2(28, 33)], [Vector2(28, 33), Vector2(25, 40)], [Vector2(40, 16), Vector2(44, 23)]]:
			p.line(seg[0], seg[1], SOOT)
		p.shade_ellipse(Vector2(19, 50), 9, 7, -2, TIN)
		p.shade_ellipse(Vector2(50, 24), 8, 5, -2)
		p.poly(PackedVector2Array([Vector2(17, 46), Vector2(24, 44), Vector2(27, 50), Vector2(22, 55), Vector2(16, 52)]), SOOT)
		p.rect(19, 48, 5, 3, GLOW_HOT if f == 1 else GLOW)
		p.poly(PackedVector2Array([Vector2(2, 21), Vector2(12, 20), Vector2(9, 30), Vector2(1, 31)]), STEEL_D)  # bent roof corner
		p.line(Vector2(33, 58), Vector2(30, 70), GLOW if f == 0 else GLOW_HOT)  # sparking loose wire
	return p.render(_tower_ramps(), OUTLINE)


## Collapsed heap: tilted shack chunk, snapped legs, glowing embers.
static func _tower_wreck() -> Image:
	var p := PixelPainter.new(TOWER_SIZE.x, TOWER_SIZE.y)
	p.capsule(Vector2(12, 110), Vector2(17, 90), 2.2, STEEL)
	p.capsule(Vector2(52, 110), Vector2(46, 96), 2.2, STEEL)
	p.capsule(Vector2(6, 104), Vector2(36, 108), 1.6, STEEL_D)
	p.push(Transform2D(-0.32, Vector2(30, 98)))
	p.rect(-22, -13, 44, 22, TIN)
	for x in range(-18, 22, 4):
		p.shade_line(Vector2(x, -12), Vector2(x, 8), -1, TIN)
	p.rect(-2, -9, 18, 14, RACK)
	for u in 2:
		p.rect(0, -7 + u * 6.0, 14, 4, STEEL_D)
		p.rect(2, -6 + u * 6.0, 5, 2, GLOW)
	p.poly(PackedVector2Array([Vector2(-20, -8), Vector2(-12, -10), Vector2(-9, -3), Vector2(-15, 2)]), SOOT)
	p.pop()
	p.poly(PackedVector2Array([Vector2(34, 104), Vector2(60, 98), Vector2(62, 103), Vector2(38, 110)]), STEEL)  # roof sheet
	p.rect(4, 108, 56, 4, STEEL_D)
	p.ellipse(Vector2(22, 108), 7, 3, SOOT)
	for c: Vector2 in [Vector2(20, 106), Vector2(44, 105), Vector2(31, 109)]:
		p.rect(c.x, c.y, 2, 2, GLOW_HOT)
	return p.render(_tower_ramps(), OUTLINE)


# --- Explosive props ------------------------------------------------------------------------

## Red oil drum with a hazard band; frame 1 glows hotter (blinks while smoking).
static func drum_frames() -> Array[Image]:
	var out: Array[Image] = []
	for f in 2:
		var p := PixelPainter.new(DRUM_SIZE.x, DRUM_SIZE.y)
		p.rect(3, 4, 26, 37, DRUM)
		p.ellipse(Vector2(16, 4.5), 13, 3.2, DRUM)
		p.shade_line(Vector2(7, 6), Vector2(7, 39), 1, DRUM)
		p.shade_line(Vector2(25, 6), Vector2(25, 39), -1, DRUM)
		for y: float in [12.0, 30.0]:
			p.rect(3, y, 26, 2, BAND)
		p.rect(3, 18, 26, 7, BAND)
		for k in 4:
			p.poly(PackedVector2Array([Vector2(4 + k * 7, 25), Vector2(8 + k * 7, 18), Vector2(11 + k * 7, 18), Vector2(7 + k * 7, 25)]), RACK)
		# Heat cracks.
		var hot := GLOW_HOT if f == 1 else GLOW
		p.line(Vector2(10, 33), Vector2(14, 38), hot)
		p.line(Vector2(20, 7), Vector2(23, 11), hot)
		p.rect(14, 1.5, 4, 2, RACK)  # cap
		out.append(p.render(RAMPS, OUTLINE))
	return out


## Overheated server rack: red LEDs, glowing vents; frame 1 = hotter glow.
static func server_frames() -> Array[Image]:
	var out: Array[Image] = []
	for f in 2:
		var p := PixelPainter.new(SERVER_SIZE.x, SERVER_SIZE.y)
		p.rect(2, 2, 34, 51, RACK)
		p.shade_line(Vector2(3, 3), Vector2(35, 3), 1, RACK)
		p.shade_line(Vector2(3, 3), Vector2(3, 52), 1, RACK)
		for u in 5:
			var y := 6.0 + u * 9.0
			p.rect(5, y, 28, 7, STEEL_D)
			p.rect(7, y + 2, 14, 3, VENT if (u + f) % 2 == 0 else GLOW)
			p.rect(25, y + 2.5, 2, 2, LED if (u + f) % 3 != 0 else GLOW_HOT)
			p.rect(29, y + 2.5, 2, 2, LED)
		p.rect(4, 50, 30, 3, STEEL)
		p.line(Vector2(30, 1), Vector2(33, 6), GLOW_HOT if f == 1 else GLOW)
		out.append(p.render(RAMPS, OUTLINE))
	return out
