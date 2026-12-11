class_name UnitArt
extends RefCounted
## Procedural art for Phase 3 units: AI drone, Bug crawler, 999ms turret, Legacy Code Mech boss.
## All original designs. Units face RIGHT except the boss, which faces LEFT (toward the player).

const DRONE_SIZE := Vector2i(40, 32)
const BUG_SIZE := Vector2i(72, 48)
const TURRET_SIZE := Vector2i(60, 52)
const BARREL_SIZE := Vector2i(56, 56)
const BARREL_ANGLES := [0.0, -22.5, -45.0, -67.5, -90.0]
const BOSS_SIZE := Vector2i(240, 240)

enum {
	STEEL = 1, STEEL_D, CYAN, CYAN_EYE, RED_EYE, FLAME, FLAME_CORE, BLADE,
	CARAPACE, CARAPACE_D, LEG, CIRCUIT, ARMOR, ARMOR_D, LAMP, LAMP_OFF,
	BEIGE, BEIGE_D, HATCH, CRT, CRT_GLOW, RUST, GUN, GUN_D, ORANGE, VOID, WRECK, WRECK_D,
}

const RAMPS := {
	STEEL: [Color("1a2030"), Color("343e56"), Color("5a6884"), Color("8a9ab8"), Color("c8d4ec")],
	STEEL_D: [Color("10141e"), Color("1e2434"), Color("2e3648"), Color("444e66")],
	CYAN: [Color("0a3a48"), Color("14708a"), Color("3cc0d8"), Color("9cf4ff"), Color("ffffff")],
	CYAN_EYE: [Color("aef8ff")],
	RED_EYE: [Color("ff3a3a")],
	FLAME: [Color("ff8a1a")],
	FLAME_CORE: [Color("fff0a0")],
	BLADE: [Color("8a94ac")],
	CARAPACE: [Color("1e2a0e"), Color("38501a"), Color("5a7e28"), Color("86ae3e"), Color("c0e070")],
	CARAPACE_D: [Color("141c0a"), Color("263812"), Color("3c561c"), Color("567a2a")],
	LEG: [Color("10141e"), Color("262c3c"), Color("3e4658"), Color("5e6880")],
	CIRCUIT: [Color("ffd24a")],
	ARMOR: [Color("2a1a14"), Color("4e3024"), Color("7a4a34"), Color("a86a4a"), Color("d8946a")],
	ARMOR_D: [Color("1a100c"), Color("32201a"), Color("4e3226"), Color("6a4634")],
	LAMP: [Color("ff2a2a")],
	LAMP_OFF: [Color("5a1414")],
	BEIGE: [Color("4a3e2a"), Color("7a6a4a"), Color("b0a078"), Color("d8cca4"), Color("f4ecd0")],
	BEIGE_D: [Color("3a3020"), Color("5e5238"), Color("8a7c58"), Color("aea078")],
	HATCH: [Color("2e2618"), Color("4e4430"), Color("6e6248"), Color("8e8262")],
	CRT: [Color("061208")],
	CRT_GLOW: [Color("5aff6a")],
	RUST: [Color("6a2a10"), Color("9a4418"), Color("c8642a"), Color("e89050")],
	GUN: [Color("10121a"), Color("242834"), Color("3e4656"), Color("66728a"), Color("a0acc4")],
	GUN_D: [Color("0a0b10"), Color("181a22"), Color("282c38"), Color("3e4454")],
	ORANGE: [Color("5a1e06"), Color("a84010"), Color("f07a1a"), Color("ffb050")],
	VOID: [Color("080608")],
	WRECK: [Color("141012"), Color("241e20"), Color("3a3234"), Color("524a4c")],
	WRECK_D: [Color("0c0a0a"), Color("181414"), Color("262022"), Color("383032")],
}
const OUTLINE := Color("1a0f14")


# --- AI drone ------------------------------------------------------------------

## 3 hover frames: twin rotors blur, thruster flickers. Faces right.
static func drone_frames() -> Array[Image]:
	var out: Array[Image] = []
	for f in 3:
		var p := PixelPainter.new(DRONE_SIZE.x, DRONE_SIZE.y)
		# Rotor arms + blurred blades.
		p.rect(7, 7, 26, 2.4, STEEL_D)
		p.rect(5, 4.6, 6, 2, STEEL_D)
		p.rect(29, 4.6, 6, 2, STEEL_D)
		var bw: float = [10.0, 6.0, 8.0][f]
		p.rect(8 - bw * 0.5, 3.4, bw, 1.2, BLADE)
		p.rect(32 - bw * 0.5, 3.4, bw, 1.2, BLADE)
		# Body pod.
		p.ellipse(Vector2(20, 15.5), 11, 7.5, STEEL)
		p.shade_line(Vector2(12, 11.5), Vector2(26, 10), 1, STEEL)
		p.shade_line(Vector2(11, 17), Vector2(29, 17), -1, STEEL)
		p.rect(13, 18.5, 14, 2.4, STEEL_D)
		# Eye lens (front) + side LED.
		p.ellipse(Vector2(27.5, 15), 3.8, 3.8, CYAN)
		p.ellipse(Vector2(28.5, 14.2), 1.4, 1.4, CYAN_EYE)
		p.rect(14, 13.5, 2, 1.6, CYAN_EYE)
		# Little gun under the nose.
		p.rect(26, 19.5, 9, 2.2, GUN)
		# Thruster flame.
		var fl: float = [5.0, 7.5, 4.0][f]
		p.poly(PackedVector2Array([Vector2(16.5, 22), Vector2(23.5, 22), Vector2(20, 22 + fl)]), FLAME)
		p.poly(PackedVector2Array([Vector2(18.3, 22), Vector2(21.7, 22), Vector2(20, 22 + fl * 0.6)]), FLAME_CORE)
		out.append(p.render(RAMPS, OUTLINE))
	return out


# --- Bug crawler ---------------------------------------------------------------

## { "walk": 4 frames, "charge": 2 frames }. Origin = bottom center of the canvas.
static func bug_animations() -> Dictionary:
	var walk: Array[Image] = []
	for f in 4:
		walk.append(_bug(f, false))
	var charge: Array[Image] = []
	for f in 2:
		charge.append(_bug(f * 2, true))
	return {"walk": walk, "charge": charge}


static func _bug(f: int, charging: bool) -> Image:
	var p := PixelPainter.new(BUG_SIZE.x, BUG_SIZE.y)
	var tilt := 0.12 if charging else 0.0
	p.push(Transform2D(tilt, Vector2(36, 30)) * Transform2D(0.0, Vector2(-36, -30)))
	var phase := f * PI * 0.5
	# Back legs (dark), then body, then front legs.
	for i in 3:
		var hip := Vector2(24 + i * 11, 30)
		var swing := sin(phase + i * 2.1) * (6.0 if charging else 4.0)
		var foot := Vector2(hip.x - 4 + swing, 46)
		var knee := Vector2(hip.x - 7 + swing * 0.5, 23)
		p.capsule(hip, knee, 1.6, LEG)
		p.capsule(knee, foot, 1.3, LEG)
	p.ellipse(Vector2(32, 27), 21, 13, CARAPACE)
	p.shade_line(Vector2(14, 22), Vector2(46, 15.5), 1, CARAPACE)
	p.shade_line(Vector2(32, 14.5), Vector2(32, 39), -1, CARAPACE)  # wing split
	p.shade_ellipse(Vector2(30, 34), 16, 4, -1, CARAPACE)
	# Circuit traces on the shell.
	for t: Array in [[Vector2(20, 22), Vector2(27, 22), Vector2(27, 28)], [Vector2(36, 19), Vector2(42, 19), Vector2(42, 26)], [Vector2(18, 30), Vector2(24, 30)]]:
		for k in t.size() - 1:
			p.line(t[k], t[k + 1], CIRCUIT)
	p.rect(26.5, 27.5, 2, 2, CIRCUIT)
	p.rect(41.5, 25.5, 2, 2, CIRCUIT)
	# Head with mandibles and glowing eye.
	p.ellipse(Vector2(55, 30), 9, 8, CARAPACE_D)
	p.capsule(Vector2(60, 35), Vector2(67, 39), 1.4, LEG)
	p.capsule(Vector2(60, 34), Vector2(66, 31), 1.2, LEG)
	p.ellipse(Vector2(58.5, 27.5), 2.6, 2.6, RED_EYE)
	p.line(Vector2(54, 22.5), Vector2(60, 12 + (f % 2)), LEG)
	p.line(Vector2(51, 22.5), Vector2(53, 11 - (f % 2)), LEG)
	for i in 3:
		var hip := Vector2(28 + i * 11, 34)
		var swing := sin(phase + i * 2.1 + PI) * (6.0 if charging else 4.0)
		var foot := Vector2(hip.x + 3 + swing, 46.5)
		var knee := Vector2(hip.x + 6 + swing * 0.5, 29)
		p.capsule(hip, knee, 1.8, LEG)
		p.capsule(knee, foot, 1.5, LEG)
	p.pop()
	if charging:
		for k in 3:
			p.line(Vector2(2, 20 + k * 7), Vector2(9 + k * 2, 20 + k * 7), BLADE)
	return p.render(RAMPS, OUTLINE)


# --- 999ms turret -------------------------------------------------------------

## Armored base with a dome and a warning lamp. lamp_on toggles the light.
static func turret_base(lamp_on: bool) -> Image:
	var p := PixelPainter.new(TURRET_SIZE.x, TURRET_SIZE.y)
	p.capsule(Vector2(12, 40), Vector2(5, 51), 2.0, LEG)
	p.capsule(Vector2(48, 40), Vector2(55, 51), 2.0, LEG)
	p.rect(10, 26, 40, 18, ARMOR)
	p.shade_line(Vector2(10.5, 26.5), Vector2(49.5, 26.5), 1, ARMOR)
	for k in 3:
		p.shade_line(Vector2(15 + k * 13, 30), Vector2(15 + k * 13, 42), -1, ARMOR)
	p.rect(8, 42, 44, 4, ARMOR_D)
	p.ellipse(Vector2(30, 24), 15, 11, ARMOR_D)
	p.shade_line(Vector2(19, 18), Vector2(32, 14), 1, ARMOR_D)
	p.rect(16, 33, 28, 6, STEEL_D)  # vent
	for k in 6:
		p.rect(17.5 + k * 4.4, 34, 2, 4, GUN_D)
	p.rect(27.5, 6, 5, 6, STEEL_D)
	p.ellipse(Vector2(30, 6), 3.4, 3.4, LAMP if lamp_on else LAMP_OFF)
	return p.render(RAMPS, OUTLINE)


## Barrel frames at BARREL_ANGLES (0 = right, -90 = up), pivot at the canvas center.
static func turret_barrels() -> Array[Image]:
	var out: Array[Image] = []
	for a: float in BARREL_ANGLES:
		var p := PixelPainter.new(BARREL_SIZE.x, BARREL_SIZE.y)
		p.push(Transform2D(deg_to_rad(a), Vector2(BARREL_SIZE) * 0.5))
		p.rect(0, -4, 20, 8, GUN)
		p.shade_line(Vector2(0.5, -3.5), Vector2(19.5, -3.5), 1, GUN)
		p.rect(20, -3, 6, 6, GUN_D)
		p.rect(13, -4.4, 2, 8.8, ORANGE)
		p.ellipse(Vector2.ZERO, 6, 6, STEEL)
		p.pop()
		out.append(p.render(RAMPS, OUTLINE))
	return out


# --- Legacy Code Mech (boss) ---------------------------------------------------

## { "idle": 2, "charge": 2, "summon": 2, "wreck": 1 }. Faces LEFT. Feet at (120, 236).
static func boss_animations() -> Dictionary:
	return BossArt.mech_animations()


static func _boss(o: Dictionary) -> Image:
	var p := PixelPainter.new(BOSS_SIZE.x, BOSS_SIZE.y)
	var bob := float(o.get("bob", 0))
	var wreck: bool = o.get("wreck", false)
	var beige := WRECK if wreck else BEIGE
	var beige_d := WRECK_D if wreck else BEIGE_D
	var steel := WRECK_D if wreck else STEEL
	var gun := WRECK_D if wreck else GUN
	# Back leg.
	_boss_leg(p, Vector2(150, 150 + bob), Vector2(170, 186), Vector2(160, 222), STEEL_D if not wreck else WRECK_D)
	# Back claw arm + smokestack.
	p.capsule(Vector2(176, 84 + bob), Vector2(196, 116 + bob), 7, steel)
	p.capsule(Vector2(196, 116 + bob), Vector2(190, 132 + bob), 5, gun)
	p.rect(176, 30 + bob, 18, 44, gun)
	p.rect(173, 26 + bob, 24, 6, steel)
	p.shade_line(Vector2(178, 34 + bob), Vector2(178, 72 + bob), 1, gun)
	# Pelvis + front leg.
	p.rect(84, 140 + bob, 84, 22, steel)
	p.shade_line(Vector2(85, 141 + bob), Vector2(167, 141 + bob), 1, steel)
	_boss_leg(p, Vector2(104, 152 + bob), Vector2(80, 190), Vector2(96, 222), steel)
	# Torso: beige retro PC tower.
	p.rect(72, 60 + bob, 112, 86, beige)
	p.shade_line(Vector2(73, 61 + bob), Vector2(183, 61 + bob), 1, beige)
	p.shade_line(Vector2(73, 61 + bob), Vector2(73, 145 + bob), 1, beige)
	for k in 8:
		p.shade_line(Vector2(160, 74 + k * 6 + bob), Vector2(178, 74 + k * 6 + bob), -1, beige)  # vents
	p.rect(88, 72 + bob, 40, 7, beige_d)  # 5.25" floppy drive
	p.rect(92, 75 + bob, 32, 1.4, VOID)
	p.rect(120, 74 + bob, 3, 2, CRT_GLOW if not wreck else VOID)
	p.rect(88, 84 + bob, 40, 7, beige_d)
	p.rect(92, 87 + bob, 32, 1.4, VOID)
	if not wreck:
		p.shade_ellipse(Vector2(150, 132 + bob), 14, 8, -1, beige)  # rust stain
		p.ellipse(Vector2(84, 128 + bob), 5, 3, RUST)
	# Belly hatch (opens to summon Bugs).
	var hatch := int(o.get("hatch", 0))
	p.rect(98, 104 + bob, 46, 32, VOID if hatch > 0 else (WRECK_D if wreck else HATCH))
	if hatch == 0:
		p.shade_line(Vector2(99, 105 + bob), Vector2(143, 105 + bob), 1, HATCH if not wreck else WRECK_D)
		p.rect(118, 118 + bob, 6, 4, steel)
	else:
		p.rect(98, 136 + bob, 46, 4 + hatch * 2, HATCH)  # flap swung down
		for e: Vector2 in [Vector2(110, 120), Vector2(130, 124)]:
			p.rect(e.x, e.y + bob, 3, 2, RED_EYE)
	# Cables to the head.
	p.capsule(Vector2(100, 60 + bob), Vector2(94, 50 + bob), 3, gun)
	p.capsule(Vector2(150, 60 + bob), Vector2(156, 50 + bob), 3, gun)
	# CRT monitor head with an angry green face.
	p.rect(80, 14 + bob, 76, 50, beige_d)
	p.shade_line(Vector2(81, 15 + bob), Vector2(155, 15 + bob), 1, beige_d)
	p.rect(88, 22 + bob, 56, 34, CRT)
	if not wreck:
		# Angry slanted eyes + "ERR" mouth bar.
		p.poly(PackedVector2Array([Vector2(96, 30 + bob), Vector2(112, 35 + bob), Vector2(110, 40 + bob), Vector2(96, 36 + bob)]), CRT_GLOW)
		p.poly(PackedVector2Array([Vector2(136, 30 + bob), Vector2(120, 35 + bob), Vector2(122, 40 + bob), Vector2(136, 36 + bob)]), CRT_GLOW)
		p.rect(102, 46 + bob, 28, 3, CRT_GLOW)
		p.rect(102, 49 + bob, 3, 3, CRT_GLOW)
		p.rect(127, 49 + bob, 3, 3, CRT_GLOW)
	else:
		p.line(Vector2(96, 26 + bob), Vector2(130, 52 + bob), beige_d, 2.0)  # cracked screen
	p.rect(146, 56 + bob, 6, 4, CRT_GLOW if not wreck else VOID)  # power LED
	# Antenna.
	p.line(Vector2(140, 14 + bob), Vector2(150, 2 + bob), gun, 2.0)
	p.ellipse(Vector2(150.5, 3 + bob), 3, 3, LAMP if not wreck else LAMP_OFF)
	# Cannon arm (faces the player, left).
	p.ellipse(Vector2(76, 86 + bob), 16, 16, steel)
	p.shade_line(Vector2(66, 76 + bob), Vector2(84, 72 + bob), 1, steel)
	p.rect(18, 74 + bob, 58, 24, gun)
	p.shade_line(Vector2(19, 75 + bob), Vector2(75, 75 + bob), 1, gun)
	for k in 3:
		p.rect(30 + k * 14, 72 + bob, 4, 28, ORANGE if not wreck else WRECK_D)
	p.rect(8, 70 + bob, 12, 32, GUN_D if not wreck else WRECK_D)
	var glow := int(o.get("glow", 0))
	if glow > 0:
		var r := 8.0 + glow * 3.0
		p.ellipse(Vector2(10, 86 + bob), r, r, FLAME)
		p.ellipse(Vector2(10, 86 + bob), r * 0.55, r * 0.55, FLAME_CORE)
	return p.render(RAMPS, OUTLINE)


static func _boss_leg(p: PixelPainter, hip: Vector2, knee: Vector2, ankle: Vector2, mat: int) -> void:
	p.capsule(hip, knee, 11, mat)
	p.capsule(knee, ankle, 9, mat)
	p.ellipse(knee, 10, 10, GUN)
	p.shade_line(knee + Vector2(-5, -6), knee + Vector2(4, -7), 1, GUN)
	p.rect(ankle.x - 26, ankle.y - 4, 52, 18, mat)
	p.shade_line(Vector2(ankle.x - 25, ankle.y - 3), Vector2(ankle.x + 25, ankle.y - 3), 1, mat)
	for k in 3:
		p.poly(PackedVector2Array([Vector2(ankle.x - 26 + k * 8, ankle.y + 14), Vector2(ankle.x - 30 + k * 8, ankle.y + 8), Vector2(ankle.x - 22 + k * 8, ankle.y + 8)]), GUN_D)
