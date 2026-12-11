class_name BossArt
extends RefCounted
## Procedural art for the Act 1 server tank and Act 2 cloud carrier.

const TANK_SIZE := Vector2i(232, 136)
const CARRIER_SIZE := Vector2i(240, 104)
const MECH_SIZE := Vector2i(240, 240)

enum {
	STEEL = 1, STEEL_D, TRACK, TRACK_D, ORANGE, YELLOW, RED, GLASS, VOID, RUST, BLUE, WHITE,
	MECH_ARMOR, MECH_ARMOR_D, CORE, CORE_GLOW,
}

const RAMPS := {
	STEEL: [Color("18202c"), Color("303c50"), Color("566982"), Color("8799b2"), Color("d0dce8")],
	STEEL_D: [Color("10141c"), Color("202836"), Color("344456"), Color("52647a")],
	TRACK: [Color("111318"), Color("252a32"), Color("424954"), Color("69717a")],
	TRACK_D: [Color("0b0d12"), Color("191d24"), Color("303640"), Color("505762")],
	ORANGE: [Color("64240e"), Color("a84216"), Color("e66a24"), Color("ffad42")],
	YELLOW: [Color("7a4c10"), Color("bb8618"), Color("f0c63c"), Color("fff0a0")],
	RED: [Color("541012"), Color("a51c24"), Color("ed3036"), Color("ff9290")],
	GLASS: [Color("07303c"), Color("0b6576"), Color("27b4c4"), Color("a5f4ed")],
	VOID: [Color("080a10")],
	RUST: [Color("32170f"), Color("67301c"), Color("a84d24"), Color("d87c3c")],
	BLUE: [Color("102448"), Color("1d4b8c"), Color("397ac0"), Color("9bc9ff")],
	WHITE: [Color("d4dbe2")],
	MECH_ARMOR: [Color("202936"), Color("354354"), Color("53657a"), Color("7e90a5"), Color("b7c4cf")],
	MECH_ARMOR_D: [Color("111820"), Color("202b38"), Color("354354"), Color("526276")],
	CORE: [Color("4d0b14"), Color("941321"), Color("e42a39"), Color("ff6973")],
	CORE_GLOW: [Color("ffadb0"), Color("fff0d6")],
}
const OUTLINE := Color("0a0d13")


static func mech_animations() -> Dictionary:
	var idle: Array[Image] = []
	var charge: Array[Image] = []
	var summon: Array[Image] = []
	var hot_idle: Array[Image] = []
	var hot_charge: Array[Image] = []
	var hot_summon: Array[Image] = []
	for f in 2:
		idle.append(_mech(f, false, 0))
		charge.append(_mech(f, false, 1))
		summon.append(_mech(f, false, 2))
		hot_idle.append(_mech(f, true, 0))
		hot_charge.append(_mech(f, true, 1))
		hot_summon.append(_mech(f, true, 2))
	return {"idle": idle, "charge": charge, "summon": summon,
		"overheat_idle": hot_idle, "overheat_charge": hot_charge,
		"overheat_summon": hot_summon, "wreck": [_mech(0, false, 0, true)]}


static func _mech(frame: int, overheat: bool, action: int, wreck := false) -> Image:
	var p := PixelPainter.new(MECH_SIZE.x, MECH_SIZE.y)
	var bob := float(frame % 2) * (1.0 if action == 0 else 0.0)
	var armor := RUST if wreck else MECH_ARMOR
	var armor_d := TRACK_D if wreck else MECH_ARMOR_D
	var gun := TRACK_D if wreck else STEEL_D
	# Heavy legs, broad boots, and a reinforced central chassis.
	p.capsule(Vector2(143, 148 + bob), Vector2(158, 190 + bob), 14, TRACK_D)
	p.capsule(Vector2(158, 190 + bob), Vector2(170, 222), 12, armor_d)
	p.capsule(Vector2(95, 150 + bob), Vector2(77, 188 + bob), 13, armor_d)
	p.capsule(Vector2(77, 188 + bob), Vector2(92, 222), 11, gun)
	p.ellipse(Vector2(158, 185 + bob), 13, 12, STEEL_D)
	p.ellipse(Vector2(77, 185 + bob), 12, 12, STEEL_D)
	p.rect(64, 218, 48, 16, TRACK_D)
	p.rect(145, 218, 54, 16, TRACK_D)
	p.shade_line(Vector2(66, 219), Vector2(109, 219), 1, STEEL)
	p.shade_line(Vector2(147, 219), Vector2(196, 219), 1, STEEL)
	for x in [72.0, 89.0, 154.0, 176.0, 191.0]:
		p.rect(x, 230, 5, 3, ORANGE if overheat and not wreck else STEEL_D)
	# Right shoulder missile bay: layered hatches, rails, and exposed rockets.
	p.poly(PackedVector2Array([Vector2(157, 57 + bob), Vector2(211, 51 + bob), Vector2(232, 70 + bob),
		Vector2(229, 111 + bob), Vector2(186, 121 + bob), Vector2(158, 100 + bob)]), armor_d)
	p.poly(PackedVector2Array([Vector2(165, 61 + bob), Vector2(207, 57 + bob), Vector2(223, 73 + bob),
		Vector2(219, 101 + bob), Vector2(187, 108 + bob), Vector2(165, 91 + bob)]), armor)
	p.rect(174, 69 + bob, 38, 6, VOID)
	p.rect(174, 82 + bob, 38, 6, VOID)
	p.rect(174, 95 + bob, 38, 6, VOID)
	for y in [70.0, 83.0, 96.0]:
		p.rect(181, y + bob, 5, 4, RED if overheat and not wreck else ORANGE)
		p.rect(193, y + bob, 5, 4, GLASS)
	for x in [166.0, 218.0]:
		p.ellipse(Vector2(x, 64 + bob), 2.4, 2.4, WHITE)
		p.ellipse(Vector2(x, 105 + bob), 2.4, 2.4, WHITE)
	# Main torso: thick armor plates, vents, access seams, and rows of rivets.
	p.poly(PackedVector2Array([Vector2(59, 70 + bob), Vector2(83, 53 + bob), Vector2(157, 54 + bob),
		Vector2(181, 75 + bob), Vector2(175, 143 + bob), Vector2(151, 160 + bob),
		Vector2(77, 151 + bob), Vector2(56, 125 + bob)]), armor)
	p.shade_line(Vector2(84, 56 + bob), Vector2(153, 57 + bob), 1, armor)
	p.shade_line(Vector2(65, 123 + bob), Vector2(166, 139 + bob), -1, armor)
	p.rect(67, 87 + bob, 19, 39, armor_d)
	var vent_y := 92 + frame % 2 * 2
	for i in 2:
		p.rect(71, vent_y + i * 6 + bob, 12, 3, STEEL_D)
	for x in [65.0, 86.0, 147.0, 168.0]:
		for y in [75.0, 118.0, 139.0]:
			p.ellipse(Vector2(x, y + bob), 2.0, 2.0, WHITE)
			p.ellipse(Vector2(x, y + bob), 0.8, 0.8, VOID)
	# Floppy-disk auxiliary cannon on the right half of the chest.
	p.rect(133, 101 + bob, 44, 32, TRACK_D)
	p.rect(137, 105 + bob, 36, 23, armor_d)
	p.rect(141, 110 + bob, 26, 5, VOID)
	p.rect(145, 111 + bob, 18, 2, GLASS if not wreck else TRACK)
	p.rect(142, 120 + bob, 24, 3, ORANGE if overheat and not wreck else YELLOW)
	p.ellipse(Vector2(169, 108 + bob), 2.0, 2.0, RED if overheat else WHITE)
	# Arm cannon faces left, with vents and a bright muzzle ring.
	p.ellipse(Vector2(71, 96 + bob), 20, 20, armor_d)
	p.ellipse(Vector2(71, 96 + bob), 10, 10, STEEL_D)
	p.rect(16, 82 + bob, 56, 28, gun)
	p.shade_line(Vector2(18, 84 + bob), Vector2(69, 84 + bob), 1, gun)
	for x in [30.0, 43.0, 56.0]:
		p.rect(x, 79 + bob, 4, 34, ORANGE if overheat and not wreck else YELLOW)
	p.rect(6, 77 + bob, 13, 38, TRACK_D)
	p.ellipse(Vector2(7, 96 + bob), 6, 12, RED if overheat and not wreck else ORANGE)
	if action == 1:
		p.ellipse(Vector2(7, 96 + bob), 8 + frame * 2, 8 + frame * 2, CORE)
		p.ellipse(Vector2(7, 96 + bob), 4, 4, CORE_GLOW)
	# CRT head, exhaust stack, and red target optics.
	p.rect(92, 18 + bob, 68, 42, armor_d)
	p.rect(99, 24 + bob, 54, 29, VOID)
	p.rect(104, 29 + bob, 17, 7, CORE if overheat and not wreck else GLASS)
	p.rect(132, 29 + bob, 14, 7, CORE if overheat and not wreck else GLASS)
	p.rect(110, 43 + bob, 28, 4, RED if overheat and not wreck else ORANGE)
	p.ellipse(Vector2(155, 37 + bob), 3, 3, CORE_GLOW if overheat and not wreck else YELLOW)
	p.rect(169, 31 + bob, 12, 29, TRACK_D)
	p.rect(173, 25 + bob, 5, 8, ORANGE)
	p.line(Vector2(131, 18 + bob), Vector2(145, 6 + bob), STEEL_D, 2)
	p.ellipse(Vector2(147, 5 + bob), 3, 3, CORE if overheat and not wreck else RED)
	# Phase two tears away a torso panel to expose a pulsing CPU core.
	if overheat and not wreck:
		p.poly(PackedVector2Array([Vector2(107, 128 + bob), Vector2(121, 119 + bob), Vector2(132, 130 + bob),
			Vector2(146, 122 + bob), Vector2(157, 135 + bob), Vector2(147, 155 + bob),
			Vector2(119, 151 + bob), Vector2(105, 142 + bob)]), VOID)
		p.ellipse(Vector2(132, 138 + bob), 15 + frame * 2, 15 + frame * 2, CORE)
		# Dark vent slats break up the reactor glow; red seams expose heat beneath.
		for y in [130.0, 135.0, 140.0, 145.0]:
			p.rect(120, y + bob, 24, 2, TRACK_D)
			p.rect(123, y + 2 + bob, 18, 1, RED)
		p.line(Vector2(126, 125 + bob), Vector2(131, 134 + bob), RED, 2)
		p.line(Vector2(131, 134 + bob), Vector2(128, 141 + bob), CORE, 2)
		p.line(Vector2(128, 141 + bob), Vector2(136, 150 + bob), RED, 2)
		if frame == 1:
			p.line(Vector2(113, 125 + bob), Vector2(119, 128 + bob), CORE_GLOW, 1)
			p.line(Vector2(119, 128 + bob), Vector2(116, 133 + bob), WHITE, 1)
			p.rect(149, 147 + bob, 3, 2, CORE_GLOW)
		p.line(Vector2(108, 117 + bob), Vector2(117, 129 + bob), RUST, 3)
		p.line(Vector2(155, 116 + bob), Vector2(146, 128 + bob), RUST, 3)
	if wreck:
		p.poly(PackedVector2Array([Vector2(99, 24 + bob), Vector2(136, 35 + bob), Vector2(125, 45 + bob),
			Vector2(147, 53 + bob), Vector2(111, 58 + bob)]), RUST)
		p.rect(109, 31 + bob, 28, 15, VOID)
		p.rect(142, 70 + bob, 24, 43, VOID)
	return p.render(RAMPS, OUTLINE)


static func _mech_leg(p: PixelPainter, hip: Vector2, knee: Vector2, ankle: Vector2, material: int) -> void:
	p.capsule(hip, knee, 13, material)
	p.capsule(knee, ankle, 10, material)
	p.ellipse(knee, 12, 12, STEEL_D)
	p.rect(ankle.x - 26, ankle.y - 5, 54, 19, TRACK_D)
	p.shade_line(Vector2(ankle.x - 24, ankle.y - 4), Vector2(ankle.x + 25, ankle.y - 4), 1, STEEL)
	for i in 3:
		p.rect(ankle.x - 18 + i * 16, ankle.y + 8, 5, 4, ORANGE)


static func tank_animations() -> Dictionary:
	var idle: Array[Image] = []
	var drive: Array[Image] = []
	for f in 2:
		idle.append(_tank(f, false))
		drive.append(_tank(f, true))
	return {"idle": idle, "drive": drive, "wreck": [_tank(0, false, true)]}


static func _tank(frame: int, rolling: bool, wreck := false) -> Image:
	var p := PixelPainter.new(TANK_SIZE.x, TANK_SIZE.y)
	var bob := (frame % 2) * 1.0 if rolling else 0.0
	var hull := RUST if wreck else STEEL
	var dark := TRACK_D if wreck else STEEL_D
	# Track housing and individual road wheels.
	p.capsule(Vector2(24, 91 + bob), Vector2(208, 91 + bob), 18, TRACK_D)
	p.rect(31, 86 + bob, 170, 34, TRACK)
	p.shade_line(Vector2(34, 88 + bob), Vector2(196, 88 + bob), 1, TRACK)
	for i in 8:
		var x := 43.0 + i * 21.0 + (3.0 if rolling and frame == 1 else 0.0)
		p.ellipse(Vector2(x, 103 + bob), 9, 9, STEEL_D)
		p.ellipse(Vector2(x, 103 + bob), 4, 4, TRACK)
		p.ellipse(Vector2(x, 103 + bob), 1.6, 1.6, YELLOW)
	for i in 10:
		var x := 31.0 + i * 18.0 + (9.0 if rolling and frame == 1 else 0.0)
		p.rect(x, 85 + bob, 5, 4, TRACK_D)
		p.rect(x, 117 + bob, 5, 4, TRACK_D)
	# Broad sloped chassis with bright top armor and warning bands.
	p.poly(PackedVector2Array([Vector2(27, 73 + bob), Vector2(51, 52 + bob), Vector2(177, 52 + bob),
		Vector2(205, 69 + bob), Vector2(215, 91 + bob), Vector2(194, 99 + bob), Vector2(34, 99 + bob)]), hull)
	p.shade_line(Vector2(50, 54 + bob), Vector2(175, 54 + bob), 1, hull)
	p.shade_line(Vector2(35, 96 + bob), Vector2(195, 96 + bob), -1, hull)
	p.rect(40, 78 + bob, 147, 6, dark)
	p.rect(48, 80 + bob, 16, 3, ORANGE)
	p.rect(67, 80 + bob, 16, 3, YELLOW)
	for x in [45.0, 76.0, 111.0, 147.0, 183.0]:
		p.ellipse(Vector2(x, 67 + bob), 2.4, 2.4, WHITE)
		p.ellipse(Vector2(x, 67 + bob), 0.8, 0.8, VOID)
	# Command turret and heavy main cannon pointing left.
	p.rect(72, 39 + bob, 89, 27, dark)
	p.poly(PackedVector2Array([Vector2(82, 35 + bob), Vector2(98, 26 + bob), Vector2(151, 28 + bob),
		Vector2(167, 40 + bob), Vector2(159, 58 + bob), Vector2(76, 58 + bob)]), hull)
	p.shade_line(Vector2(99, 29 + bob), Vector2(151, 30 + bob), 1, hull)
	p.rect(20, 38 + bob, 78, 13, STEEL_D)
	p.rect(23, 39 + bob, 71, 3, STEEL)
	p.rect(12, 35 + bob, 17, 19, TRACK_D)
	p.rect(12, 35 + bob, 4, 19, ORANGE)
	p.ellipse(Vector2(92, 45 + bob), 13, 13, STEEL_D)
	p.ellipse(Vector2(92, 45 + bob), 6, 6, YELLOW)
	# Server rack, heat vents, and red target LEDs.
	p.rect(160, 19 + bob, 42, 42, STEEL_D)
	p.rect(164, 23 + bob, 34, 34, STEEL)
	p.rect(169, 29 + bob, 23, 4, VOID)
	p.rect(169, 38 + bob, 23, 4, VOID)
	p.rect(169, 47 + bob, 23, 4, VOID)
	for y in [31.0, 40.0, 49.0]:
		p.rect(173, y + bob, 5, 2, RED)
		p.rect(182, y + bob, 5, 2, GLASS)
	p.rect(169, 18 + bob, 25, 3, ORANGE)
	for x in [166.0, 197.0]:
		p.ellipse(Vector2(x, 24 + bob), 2.0, 2.0, WHITE)
	if wreck:
		p.poly(PackedVector2Array([Vector2(101, 28 + bob), Vector2(125, 35 + bob), Vector2(116, 46 + bob),
			Vector2(136, 55 + bob), Vector2(112, 63 + bob), Vector2(96, 49 + bob)]), RUST)
		p.rect(174, 27 + bob, 12, 23, VOID)
	return p.render(RAMPS, OUTLINE)


static func carrier_animations() -> Dictionary:
	var hover: Array[Image] = []
	var attack: Array[Image] = []
	for f in 2:
		hover.append(_carrier(f, false))
		attack.append(_carrier(f, true))
	return {"hover": hover, "attack": attack, "wreck": [_carrier(0, false, true)]}


static func _carrier(frame: int, firing: bool, wreck := false) -> Image:
	var p := PixelPainter.new(CARRIER_SIZE.x, CARRIER_SIZE.y)
	var bob := 1.0 if frame == 1 else 0.0
	var hull := RUST if wreck else STEEL
	# Wide armored wings and four red-lit turbofans.
	p.poly(PackedVector2Array([Vector2(11, 40 + bob), Vector2(50, 24 + bob), Vector2(184, 24 + bob),
		Vector2(229, 39 + bob), Vector2(210, 56 + bob), Vector2(30, 56 + bob)]), STEEL_D)
	p.shade_line(Vector2(20, 41 + bob), Vector2(220, 41 + bob), 1, STEEL_D)
	for x in [39.0, 78.0, 162.0, 201.0]:
		p.ellipse(Vector2(x, 50 + bob), 10, 10, TRACK_D)
		p.ellipse(Vector2(x, 50 + bob), 6, 6, RED if firing or wreck else BLUE)
		p.ellipse(Vector2(x, 50 + bob), 2, 2, WHITE)
	# Main fuselage, layered armor, rivets, and dark underside.
	p.poly(PackedVector2Array([Vector2(57, 34 + bob), Vector2(83, 20 + bob), Vector2(157, 20 + bob),
		Vector2(184, 34 + bob), Vector2(171, 63 + bob), Vector2(70, 63 + bob)]), hull)
	p.shade_line(Vector2(85, 23 + bob), Vector2(155, 23 + bob), 1, hull)
	p.shade_line(Vector2(75, 58 + bob), Vector2(170, 58 + bob), -1, hull)
	p.rect(88, 42 + bob, 64, 17, STEEL_D)
	p.rect(95, 45 + bob, 50, 5, GLASS)
	p.rect(99, 53 + bob, 42, 3, VOID)
	for x in [64.0, 79.0, 161.0, 177.0]:
		p.ellipse(Vector2(x, 36 + bob), 2.0, 2.0, WHITE)
	# Belly gun and parachute-bug release pods.
	p.rect(87, 62 + bob, 66, 12, TRACK_D)
	p.rect(100, 72 + bob, 40, 5, ORANGE if firing else YELLOW)
	p.rect(66, 59 + bob, 18, 12, STEEL)
	p.rect(156, 59 + bob, 18, 12, STEEL)
	p.rect(71, 63 + bob, 8, 4, RED)
	p.rect(161, 63 + bob, 8, 4, RED)
	# Tail fins, antennas, and hot exhaust trails.
	p.poly(PackedVector2Array([Vector2(185, 26 + bob), Vector2(207, 10 + bob), Vector2(212, 34 + bob), Vector2(190, 41 + bob)]), STEEL)
	p.poly(PackedVector2Array([Vector2(55, 27 + bob), Vector2(34, 12 + bob), Vector2(30, 36 + bob), Vector2(52, 42 + bob)]), STEEL)
	p.line(Vector2(112, 20 + bob), Vector2(112, 6 + bob), STEEL_D, 2)
	p.ellipse(Vector2(112, 5 + bob), 3, 3, RED if wreck else ORANGE)
	if wreck:
		p.poly(PackedVector2Array([Vector2(97, 21 + bob), Vector2(122, 34 + bob), Vector2(107, 46 + bob),
			Vector2(131, 56 + bob), Vector2(112, 64 + bob), Vector2(91, 46 + bob)]), RUST)
	return p.render(RAMPS, OUTLINE)