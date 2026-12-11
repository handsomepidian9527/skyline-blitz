class_name HeroArt
extends RefCounted
## Procedural Neo Geo style hero ("Rookie" - original design).
##
## Shapes are authored in "design units" (the original 80x88 layout, feet at DESIGN_FEET)
## and rasterized at SCALE into 108x120 frames, so extra resolution becomes extra detail
## (face contour, folds, webbing, laces) instead of bigger pixels.
## ~90 px tall standing = 25% of a 360 px screen. Faces right; feet at FEET.
##
## Every gun kind (pistol / for / nest / while) gets its own full animation set, with and
## without the JVM heavy armor (Java power-up): tools/bake_art.gd writes
## assets/sprites/player/hero_<kind>[_jvm]_sheet.png + _frames.tres.
## Gameplay offsets (muzzle, shell port) come from gun_point(), so keep FRAME / FEET if you
## paint over the sheets.

const FRAME := Vector2i(108, 120)
const FEET := Vector2(54, 116)
const DESIGN_FEET := Vector2(40, 86)
const SCALE := 1.35
const CROUCH_DROP := 16.0

const KINDS: Array[StringName] = [&"pistol", &"for", &"nest", &"while"]
const SUPPORT_HAND := Vector2(-0.6, 2.6)
const LONG_GUN_POSES := {
	&"fwd": [Vector2(41, 52), 0.0],
	&"up": [Vector2(50, 56), -PI / 2.0],
	&"down": [Vector2(47, 46), PI / 2.0],
	&"hurt": [Vector2(40, 50), -0.6],
	&"melee": [Vector2(36, 58), 1.2],
	&"radio": [Vector2(36, 60), 1.3],
}
## Gun-local geometry (barrel along +x). Pistol origin = shooting hand; long guns origin = rear
## grip, "fore" = support-hand grip. Poses: origin (design units) + angle per aim / state.
const GUNS := {
	&"pistol": {
		"tip": Vector2(12.2, -3.0), "eject": Vector2(4.0, -4.8), "long": false,
		"poses": {
			&"fwd": [Vector2(56, 50), 0.0],
			&"up": [Vector2(54.5, 31), -PI / 2.0],
			&"down": [Vector2(47, 67), PI / 2.0],
			&"hurt": [Vector2(52, 44), -0.7],
			&"melee": [Vector2(33, 61), 1.35],
			&"radio": [Vector2(34.5, 63), 1.45],
		},
	},
	&"for": {"tip": Vector2(40.5, -0.5), "eject": Vector2(12, -5), "long": true,
		"rear": Vector2(4, 7), "fore": Vector2(22.5, 5.5), "poses": LONG_GUN_POSES},
	&"nest": {"tip": Vector2(39, -0.5), "eject": Vector2(-11, -1), "long": true,
		"rear": Vector2(4, 7), "fore": Vector2(19.5, 6.5), "poses": LONG_GUN_POSES},
	&"while": {"tip": Vector2(35, -0.5), "eject": Vector2(4, -4), "long": true,
		"rear": Vector2(4, 7), "fore": Vector2(18, 5.5), "poses": LONG_GUN_POSES},
}
## Poses where the far hand holds the lowered gun (near hand is busy).
const FAR_HAND_POSES: Array[StringName] = [&"melee", &"radio"]

const SHOULDER_NEAR := Vector2(42, 49)
const SHOULDER_FAR := Vector2(36, 48)
const NECK := Vector2(40, 43)
const HIP := Vector2(40, 64)
const ARM_LEN := 10.5
const THIGH := 11.0
const SHIN := 10.5

## Random long-idle gags (each plays once, then the player picks another).
const LONG_IDLE_ANIMS: Array[StringName] = [&"idle_radio", &"idle_coding", &"idle_stretch"]
## idle_coding frame where the hero turns to the camera with a thumbs-up ("GOOD!").
const CODING_GOOD_FRAME := 12

enum {
	SKIN = 1, SKIN_BACK, HAIR, BAND, STRAP, LENS, VEST, POUCH, SLEEVE, PANTS, PANTS_BACK,
	BOOT, BOOT_BACK, SOLE, BELT, GLOVE, GUN, GUN_DARK, KNEE, GRENADE, RADIO, BLADE,
	ACCENT, GOLD, EYE, EYE_W, MOUTH, LED, WAVE, SWEAT, ARMOR, ARMOR_TRIM, GLOW, PLASMA,
	TABLE, TABLE_D, LAPTOP, SCREEN, CODE, SCREEN_FLASH, SMOKE,
}

const RAMPS := {
	SKIN: [Color("5a2a1a"), Color("a85a3c"), Color("e8966a"), Color("ffc490"), Color("ffe6c8")],
	SKIN_BACK: [Color("4e2418"), Color("8a4630"), Color("b86c4c"), Color("d88c64")],
	HAIR: [Color("180c08"), Color("30180e"), Color("52301c"), Color("7a4a2a"), Color("a06a40")],
	BAND: [Color("4a0812"), Color("8a1422"), Color("d0302e"), Color("ff6048"), Color("ffa080")],
	STRAP: [Color("101014"), Color("1e1e26"), Color("32323e"), Color("4a4a5a")],
	LENS: [Color("0a3a48"), Color("14708a"), Color("3cc0d8"), Color("9cf4ff"), Color("ffffff")],
	VEST: [Color("1e2410"), Color("343e18"), Color("525f28"), Color("76883a"), Color("9cb050")],
	POUCH: [Color("1a2010"), Color("2a3416"), Color("3e4a20"), Color("58682e")],
	SLEEVE: [Color("4e3a1e"), Color("7e6032"), Color("ae8a54"), Color("d4b478"), Color("f0dca0")],
	PANTS: [Color("3e3020"), Color("6a5434"), Color("967a4a"), Color("bca064"), Color("dcc488")],
	PANTS_BACK: [Color("30241a"), Color("54422a"), Color("7a6240"), Color("9a7e52")],
	BOOT: [Color("120a06"), Color("26180e"), Color("3e2a1a"), Color("5a3e28"), Color("7a5638")],
	BOOT_BACK: [Color("0e0804"), Color("1e140c"), Color("322216"), Color("4a3220")],
	SOLE: [Color("0c0806"), Color("1a120c"), Color("2a1e14"), Color("3a2a1c")],
	BELT: [Color("1a1008"), Color("34200e"), Color("52341e"), Color("744c2c")],
	GLOVE: [Color("101014"), Color("1e2028"), Color("32364a"), Color("4a5068"), Color("6a7088")],
	GUN: [Color("10121a"), Color("242834"), Color("3e4656"), Color("66728a"), Color("a0acc4")],
	GUN_DARK: [Color("0a0b10"), Color("181a22"), Color("282c38"), Color("3e4454")],
	KNEE: [Color("141418"), Color("262630"), Color("3a3c4a"), Color("565a6c")],
	GRENADE: [Color("1a2410"), Color("2e3e18"), Color("4a5e26"), Color("6e8638")],
	RADIO: [Color("0e1010"), Color("1c2020"), Color("2c3232"), Color("445050")],
	BLADE: [Color("6a7a90"), Color("a8b8d0"), Color("dfe8f5"), Color("ffffff")],
	ACCENT: [Color("ff9a1f")],
	GOLD: [Color("ffd24a")],
	EYE: [Color("1a0e10")],
	EYE_W: [Color("ffffff")],
	MOUTH: [Color("6a2018")],
	LED: [Color("6aff5a")],
	WAVE: [Color("8ff4ff")],
	SWEAT: [Color("bfefff")],
	ARMOR: [Color("1a2030"), Color("343e56"), Color("5a6884"), Color("8a9ab8"), Color("c8d4ec")],
	ARMOR_TRIM: [Color("5a1e06"), Color("a84010"), Color("f07a1a"), Color("ffb050"), Color("ffe0a0")],
	GLOW: [Color("ffe46a")],
	PLASMA: [Color("3a0a5a"), Color("8a2ad8"), Color("d070ff"), Color("ffc8ff"), Color("ffffff")],
	TABLE: [Color("2e3020"), Color("4e5236"), Color("72784e"), Color("9aa06a")],
	TABLE_D: [Color("1a1c12"), Color("2e3020"), Color("44482e"), Color("5e6440")],
	LAPTOP: [Color("14161c"), Color("262a34"), Color("3c424e"), Color("5a6270"), Color("8a94a4")],
	SCREEN: [Color("0a1a10")],
	CODE: [Color("6aff7a")],
	SCREEN_FLASH: [Color("c8ffb0")],
	SMOKE: [Color("6a6478"), Color("8e88a0"), Color("b4aec6"), Color("dcd8ea")],
}
const OUTLINE := Color("1a0f14")


static func design_xform() -> Transform2D:
	return Transform2D(0.0, Vector2(SCALE, SCALE), 0.0, FEET) * Transform2D(0.0, -DESIGN_FEET)


static func sheet_name(kind: StringName, armored: bool) -> String:
	return "hero_%s%s" % [kind, "_jvm" if armored else ""]


## Point on the gun (gun-local, e.g. GUNS[kind].tip) relative to the Player origin (feet),
## facing right, in pixels.
static func gun_point(kind: StringName, local: Vector2, aim: StringName, crouch: bool) -> Vector2:
	var g: Array = GUNS[kind]["poses"][aim]
	var origin: Vector2 = g[0] + Vector2(0, CROUCH_DROP if crouch else 0.0)
	return design_xform() * (origin + local.rotated(g[1])) - FEET


static func muzzle_point(kind: StringName, aim: StringName, crouch: bool) -> Vector2:
	return gun_point(kind, GUNS[kind]["tip"], aim, crouch)


static func eject_point(kind: StringName, aim: StringName, crouch: bool) -> Vector2:
	return gun_point(kind, GUNS[kind]["eject"], aim, crouch)


static var _kind: StringName = &"pistol"
static var _armored := false


## { anim_name: {"fps": float, "loop": bool, "frames": Array[Image]} } in sheet order.
static func build_animations(kind: StringName = &"pistol", armored := false) -> Dictionary:
	_kind = kind
	_armored = armored
	var anims := {}
	var stance := _legs_ik(Vector2(37, 64), Vector2(34, 81), Vector2(43, 64), Vector2(47, 81))

	# Idle: heavy Metal Slug breathing. Chest/shoulders/head heave; the gun hand rises less.
	var idle: Array[Image] = []
	var breath := [0.0, 0.7, 1.6, 2.2, 1.6, 0.7]
	for i in 6:
		var b: float = breath[i]
		idle.append(_paint({"up": b, "sway": -b * 0.55, "head_lag": -b * 0.3, "legs": stance,
			"tail": [0.0, 0.6, 1.2, 1.6, 1.2, 0.6][i], "face": &"pant" if i == 3 else &"normal"}))
	anims[&"idle"] = {"fps": 7.0, "loop": true, "frames": idle}

	var run: Array[Image] = []
	for i in 6:
		var bob: float = [1.0, 0.0, -1.0, 1.0, 0.0, -1.0][i]
		var phase := TAU * i / 6.0
		var fh := Vector2(42, 64 + bob)
		var bh := Vector2(38, 64 + bob)
		run.append(_paint({"up": bob, "sway": bob * -0.4,
			"legs": _legs_ik(bh, _run_foot(bh, phase + PI), fh, _run_foot(fh, phase)), "tail": 1.0 + i % 3}))
	anims[&"run"] = {"fps": 14.0, "loop": true, "frames": run}

	anims[&"jump"] = _single(_paint({"up": -1, "tail": 3,
		"legs": _legs(Vector2(37, 63), Vector2(41, 71), Vector2(34, 77), Vector2(43, 63), Vector2(50, 66), Vector2(48, 76))}))
	anims[&"fall"] = _single(_paint({"up": 0, "tail": 2,
		"legs": _legs(Vector2(37, 64), Vector2(36, 74), Vector2(31, 82), Vector2(43, 64), Vector2(46, 74), Vector2(50, 82))}))

	var crouch: Array[Image] = []
	for i in 2:
		crouch.append(_paint(_crouch_pose(0, i)))
	anims[&"crouch"] = {"fps": 3.0, "loop": true, "frames": crouch}
	var crouch_walk: Array[Image] = []
	for i in 4:
		crouch_walk.append(_paint(_crouch_pose([0, 2, 0, -2][i], 0)))
	anims[&"crouch_walk"] = {"fps": 9.0, "loop": true, "frames": crouch_walk}

	# Aim up: head tilts back, eyes look up along the barrel.
	anims[&"aim_up"] = _single(_paint({"up": 0, "gun": &"up", "look": -0.4, "pupil": &"up",
		"legs": _legs_ik(Vector2(37, 64), Vector2(33, 81), Vector2(43, 64), Vector2(48, 81))}))
	anims[&"aim_down"] = _single(_paint({"up": 0, "gun": &"down", "look": 0.28, "pupil": &"down", "tail": 3,
		"legs": _legs(Vector2(37, 64), Vector2(33, 71), Vector2(27, 77), Vector2(43, 64), Vector2(49, 69), Vector2(53, 77))}))

	var melee: Array[Image] = []
	var lunge := _legs_ik(Vector2(37, 64), Vector2(30, 81), Vector2(43, 64), Vector2(52, 81))
	for i in 4:
		melee.append(_paint({"up": [0, 1, 2, 1][i], "gun": &"melee", "arm": i, "legs": lunge, "tail": 1.0 + i % 2}))
	anims[&"melee"] = {"fps": 18.0, "loop": false, "frames": melee}

	anims[&"hurt"] = _single(_paint({"up": 0, "gun": &"hurt", "lean": -0.22, "face": &"hurt", "tail": 3,
		"legs": _legs(Vector2(37, 64), Vector2(34, 73), Vector2(30, 81), Vector2(43, 64), Vector2(49, 70), Vector2(51, 79))}))
	anims[&"dead"] = _single(_paint_dead())
	anims[&"idle_radio"] = {"fps": 7.0, "loop": false, "frames": _radio_frames()}
	anims[&"idle_coding"] = {"fps": 9.0, "loop": false, "frames": _coding_frames()}
	anims[&"idle_stretch"] = {"fps": 6.0, "loop": false, "frames": _stretch_frames()}
	return anims


## Long idle gag: poof! a folding table + laptop, frantic two-hand typing with code symbols,
## screen flashes green, hero turns to the camera, winks and gives a thumbs-up ("GOOD!").
static func _coding_frames() -> Array[Image]:
	var legs := _legs_ik(Vector2(37, 64), Vector2(35, 81), Vector2(43, 64), Vector2(46, 81))
	var out: Array[Image] = []
	for f in 16:
		var o := {"up": 0.0, "gun": &"none", "arm": &"coding", "legs": legs, "tail": 0.5 + (f % 2) * 0.5, "frame": f}
		if f == 0:
			o["poof"] = 1
			o["arm"] = &"limp"
		elif f == 1:
			o["poof"] = 2
		elif f <= 9:
			o["look"] = 0.15
			o["pupil"] = &"down"
			o["up"] = 0.4 * (f % 2)
		elif f == 10:
			o["flash"] = true
		else:
			o["face"] = &"front"
			o["thumb"] = f >= CODING_GOOD_FRAME
		out.append(_paint(o))
	return out


## Long idle gag: big stretch with a yawn, then a tired sigh.
static func _stretch_frames() -> Array[Image]:
	var legs := _legs_ik(Vector2(37, 64), Vector2(35, 81), Vector2(43, 64), Vector2(46, 81))
	var seq := [
		[Vector2(46, 40), Vector2(34, 40), &"normal", 0.0, 0.0, false],
		[Vector2(47, 21), Vector2(36, 21), &"blink", -0.2, -0.5, false],
		[Vector2(47.5, 19.5), Vector2(36.5, 20), &"yawn", -0.28, -1.2, false],
		[Vector2(47.5, 19.5), Vector2(36.5, 20), &"yawn", -0.28, -1.2, false],
		[Vector2(47, 38), Vector2(34, 38), &"blink", -0.1, 0.0, false],
		[Vector2(48, 62), Vector2(30, 60), &"pant", 0.1, 1.6, true],
	]
	var out: Array[Image] = []
	for st: Array in seq:
		out.append(_paint({"up": st[4], "gun": &"none", "arm": &"stretch", "near_hand": st[0], "far_hand": st[1],
			"face": st[2], "look": st[3], "lean": -0.06 if st[2] == &"yawn" else 0.0, "sweat": st[5], "legs": legs, "tail": 1.0}))
	return out


static func _single(img: Image) -> Dictionary:
	return {"fps": 1.0, "loop": false, "frames": [img]}


## Long idle: lowers the pistol, calls in on the radio (signal waves), then pants with sweat.
static func _radio_frames() -> Array[Image]:
	var relaxed := _legs_ik(Vector2(37, 64), Vector2(35, 81), Vector2(43, 64), Vector2(46, 81))
	var at_mouth := Vector2(49.5, 41)
	var at_chest := Vector2(47, 51)
	# [radio hand, waves, face, up, sweat]
	var seq := [
		[at_chest, 0, &"normal", 0.0, false],
		[at_mouth, 1, &"talk", 0.0, false],
		[at_mouth, 2, &"normal", 0.0, false],
		[at_mouth, 3, &"talk", 0.0, false],
		[at_mouth, 1, &"normal", 0.0, false],
		[at_mouth, 2, &"talk", 0.0, false],
		[at_mouth, 3, &"normal", 0.0, false],
		[at_mouth, 0, &"blink", 0.0, false],
		[at_mouth, 0, &"normal", 0.0, false],
		[at_chest, 0, &"pant", 2.6, true],
		[at_chest, 0, &"normal", 1.0, true],
		[at_chest, 0, &"pant", 2.6, true],
		[at_chest, 0, &"normal", 1.0, false],
	]
	var out: Array[Image] = []
	for s: Array in seq:
		out.append(_paint({"up": s[3], "gun": &"radio", "arm": &"radio", "radio_hand": s[0], "waves": s[1],
			"face": s[2], "sweat": s[4], "legs": relaxed, "tail": 0.5, "look": 0.08 if s[1] > 0 else 0.0}))
	return out


# --- Poses --------------------------------------------------------------------

static func _legs(bh: Vector2, bk: Vector2, ba: Vector2, fh: Vector2, fk: Vector2, fa: Vector2) -> Dictionary:
	return {"bh": bh, "bk": bk, "ba": ba, "fh": fh, "fk": fk, "fa": fa}


static func _legs_ik(bh: Vector2, ba: Vector2, fh: Vector2, fa: Vector2) -> Dictionary:
	return _legs(bh, PixelPainter.ik(bh, ba, THIGH, SHIN, -1.0), ba, fh, PixelPainter.ik(fh, fa, THIGH, SHIN, -1.0), fa)


static func _run_foot(hip: Vector2, phase: float) -> Vector2:
	var lift := maxf(0.0, -sin(phase)) * 8.0
	return Vector2(hip.x + 10.0 * cos(phase), 81.0 - lift)


static func _crouch_pose(shift: int, breath: int) -> Dictionary:
	return {
		"up": CROUCH_DROP + breath,
		"sway": -breath * 0.5,
		"tail": breath + 1,
		"legs": _legs(Vector2(37, 77), Vector2(33, 83), Vector2(25 - shift, 81),
			Vector2(43, 77), Vector2(51 + shift, 71), Vector2(50 + shift, 81)),
	}


# --- Painting -----------------------------------------------------------------

static func _paint(o: Dictionary) -> Image:
	var p := PixelPainter.new(FRAME.x, FRAME.y)
	p.push(design_xform())
	_paint_body(p, o)
	p.pop()
	return p.render(RAMPS, OUTLINE)


static func _gun_xform(pose: StringName, sway: float) -> Transform2D:
	var g: Array = GUNS[_kind]["poses"][pose]
	return Transform2D(g[1], g[0] + Vector2(0, sway))


static func _paint_body(p: PixelPainter, o: Dictionary) -> void:
	var up := float(o.get("up", 0.0))
	var lean := float(o.get("lean", 0.0))
	var gun: StringName = o.get("gun", &"fwd")
	var arm: Variant = o.get("arm", &"gun")
	var tail := float(o.get("tail", 1.0))
	var legs: Dictionary = o["legs"]
	var far_hold := gun in FAR_HAND_POSES
	var gun_xf := _gun_xform(gun, float(o.get("sway", 0.0))) if gun != &"none" else Transform2D.IDENTITY

	var upper := Transform2D(0.0, Vector2(0, up)) * Transform2D(lean, HIP) * Transform2D(0.0, -HIP)
	var head_xf := Transform2D(0.0, Vector2(0, float(o.get("head_lag", 0.0)))) \
		* Transform2D(float(o.get("look", 0.0)), NECK) * Transform2D(0.0, -NECK)

	# Back layer: bandana tails, backpack, far arm (+ lowered pistol when held far).
	p.push(upper)
	p.push(head_xf)
	_bandana_tails(p, tail)
	p.pop()
	if _armored:
		_power_pack(p)
	else:
		_backpack(p)
	var long_gun: bool = GUNS[_kind]["long"]
	if gun == &"none":
		_arm(p, SHOULDER_FAR, o.get("far_hand", _coding_far_hand(o) if arm == &"coding" else Vector2(30, 60)), SKIN_BACK, false)
	elif far_hold:
		_draw_gun(p, gun_xf)
		_arm(p, SHOULDER_FAR, gun_xf * (GUNS[_kind]["rear"] if long_gun else Vector2.ZERO), SKIN_BACK, false)
	else:
		_arm(p, SHOULDER_FAR, gun_xf * (GUNS[_kind]["rear"] if long_gun else SUPPORT_HAND), SKIN_BACK, false)
	p.pop()

	_leg(p, legs.bh, legs.bk, legs.ba, PANTS_BACK, BOOT_BACK, false)
	_leg(p, legs.fh, legs.fk, legs.fa, PANTS, BOOT, true)
	p.ellipse((legs.bh + legs.fh) * 0.5 + Vector2(0, 2), 8.5, 4.0, PANTS)
	p.shade_line((legs.bh + legs.fh) * 0.5 + Vector2(-1, 1), (legs.bh + legs.fh) * 0.5 + Vector2(1.5, 5), -1, PANTS)

	# Front layer.
	p.push(upper)
	_torso(p)
	if _armored:
		_chest_plate(p)
	p.push(head_xf)
	_head(p, o)
	if _armored:
		_helmet(p)
	p.pop()
	if gun != &"none" and not far_hold:
		_draw_gun(p, gun_xf)
		_arm(p, SHOULDER_NEAR, gun_xf * (GUNS[_kind]["fore"] if long_gun else Vector2.ZERO), SKIN, true)
	elif arm is int:
		_melee_arm(p, arm)
	elif arm == &"radio":
		_radio_arm(p, o.get("radio_hand", Vector2(49.5, 41)), int(o.get("waves", 0)))
	elif arm == &"limp":
		_arm(p, SHOULDER_NEAR, Vector2(48, 62), SKIN, true)
	elif arm == &"coding":
		_coding_scene(p, o)
	elif arm == &"stretch":
		_arm(p, SHOULDER_NEAR, o["near_hand"], SKIN, true)
		p.ellipse(o["far_hand"], 3.1, 3.1, GLOVE)
	if _armored:
		_pauldron(p)
	p.pop()
	if o.has("poof"):
		_poof(p, int(o["poof"]))


static func _paint_dead() -> Image:
	var p := PixelPainter.new(FRAME.x, FRAME.y)
	p.push(design_xform())
	_draw_gun(p, Transform2D(0.1, Vector2(52 if not GUNS[_kind]["long"] else 40, 83)))
	p.push(Transform2D(-PI / 2.0, Vector2(72, 72)) * Transform2D(0.0, -DESIGN_FEET))
	_paint_body(p, {"up": 0, "gun": &"none", "arm": &"limp", "face": &"dead", "tail": 0,
		"legs": _legs_ik(Vector2(37, 64), Vector2(33, 81), Vector2(43, 64), Vector2(48, 81))})
	p.pop()
	p.pop()
	return p.render(RAMPS, OUTLINE)


# --- Parts --------------------------------------------------------------------

static func _draw_gun(p: PixelPainter, xf: Transform2D) -> void:
	match _kind:
		&"for": _gun_for(p, xf)
		&"nest": _gun_nest(p, xf)
		&"while": _gun_while(p, xf)
		_: _pistol(p, xf)


static func _pistol(p: PixelPainter, xf: Transform2D) -> void:
	p.push(xf)
	p.poly(PackedVector2Array([Vector2(-2, -0.6), Vector2(2.2, -0.6), Vector2(1.4, 6.2), Vector2(-2.8, 6.2)]), GUN_DARK)
	p.rect(-1, -1.6, 11.2, 2.6, GUN_DARK)
	p.capsule(Vector2(1.6, 1.6), Vector2(4.6, 1.6), 0.7, GUN_DARK)
	p.rect(-2.6, -4.7, 13.6, 3.3, GUN)
	for k in 3:
		p.shade_line(Vector2(-1.7 + k * 0.9, -4.2), Vector2(-1.7 + k * 0.9, -1.9), -1, GUN)
	p.shade_line(Vector2(-2.4, -4.5), Vector2(10.6, -4.5), 1, GUN)
	p.rect(1, -3.4, 6, 0.9, ACCENT)
	p.rect(10.6, -4.6, 1.2, 3.0, GUN_DARK)
	p.rect(9.3, -5.6, 1.2, 1.0, GUN_DARK)
	p.rect(-2.4, -5.6, 1.4, 1.0, GUN_DARK)
	p.pop()


## FOR: belt-fed heavy machine gun with a perforated barrel shroud.
static func _gun_for(p: PixelPainter, xf: Transform2D) -> void:
	p.push(xf)
	p.poly(PackedVector2Array([Vector2(-13, -1), Vector2(0, -3.5), Vector2(0, 4.5), Vector2(-10, 6.5), Vector2(-14, 4.5)]), GUN_DARK)
	p.shade_line(Vector2(-12, 0.5), Vector2(-1, -1.5), 1, GUN_DARK)
	p.rect(0, -5, 19, 9.5, GUN)
	p.shade_line(Vector2(0.5, -4.6), Vector2(18.5, -4.6), 1, GUN)
	p.shade_line(Vector2(9.5, -4.5), Vector2(9.5, 4), -1, GUN)
	p.rect(4, -8.4, 10, 1.6, GUN_DARK)  # carry handle
	p.rect(4, -7, 1.4, 2, GUN_DARK)
	p.rect(12.6, -7, 1.4, 2, GUN_DARK)
	p.rect(19, -3.6, 14, 6.4, GUN)
	for k in 4:
		p.rect(21 + k * 3, -2, 1.6, 1.6, GUN_DARK)  # cooling holes
	p.rect(33, -2.2, 5.5, 3.6, GUN_DARK)
	p.rect(37.5, -3.4, 3, 6, GUN_DARK)
	p.rect(6, 4.5, 9.5, 8, POUCH)  # ammo box
	p.shade_line(Vector2(6.5, 7.5), Vector2(15, 7.5), -1, POUCH)
	p.rect(8.5, 5.5, 4, 1.4, GOLD)
	p.rect(21, 2.8, 3, 5.4, GUN_DARK)  # fore grip
	p.rect(2, 4.5, 4, 5.4, GUN_DARK)
	p.rect(2, -2, 14, 1, ACCENT)
	p.pop()


## NEST: fat launcher tube with nested ring bands (each ring = one loop level).
static func _gun_nest(p: PixelPainter, xf: Transform2D) -> void:
	p.push(xf)
	p.rect(-13, -4.4, 2.4, 8, GUN_DARK)  # exhaust
	p.rect(-11, -5.4, 47, 10, GUN)
	p.shade_line(Vector2(-10.5, -4.8), Vector2(35.5, -4.8), 1, GUN)
	p.shade_line(Vector2(-10.5, 3.6), Vector2(35.5, 3.6), -1, GUN)
	for k in 3:
		var x := 1.0 + k * 11.0
		p.rect(x, -6.6, 3.2 - k * 0.4, 12.4, GUN_DARK)
		p.rect(x + 0.6, -6.6, 1.2, 12.4, ACCENT)
	p.poly(PackedVector2Array([Vector2(35, -6.6), Vector2(40, -7.6), Vector2(40, 6.6), Vector2(35, 5.6)]), GUN_DARK)
	p.rect(7, -9.6, 6, 3.4, GUN_DARK)  # sight
	p.rect(11, -9, 2, 2, LENS)
	p.rect(2, 4.5, 4, 5.4, GUN_DARK)
	p.rect(18, 4.5, 3, 5.4, GUN_DARK)
	p.pop()


## WHILE: sleek plasma rifle with glowing coil stack.
static func _gun_while(p: PixelPainter, xf: Transform2D) -> void:
	p.push(xf)
	p.poly(PackedVector2Array([Vector2(-12, -1.5), Vector2(0, -4.5), Vector2(25, -4.5), Vector2(31, -2.2), Vector2(31, 2.4), Vector2(0, 4.5), Vector2(-9, 5.5)]), GUN)
	p.shade_line(Vector2(-11, -0.8), Vector2(24, -4), 1, GUN)
	p.poly(PackedVector2Array([Vector2(8, -4.5), Vector2(19, -4.5), Vector2(16.5, -8), Vector2(10, -8)]), GUN_DARK)
	for k in 5:
		p.rect(5 + k * 3.2, -3, 2, 5, PLASMA)
	p.rect(4.4, -3.4, 17, 0.8, GUN_DARK)
	p.rect(31, -3.2, 4, 5.6, GUN_DARK)
	p.rect(33.4, -1.6, 1.6, 2.4, PLASMA)
	p.rect(8, 4.5, 8, 5, GUN_DARK)  # power cell
	p.rect(9, 5.5, 1.4, 1.4, LED)
	p.rect(2, 4.5, 4, 5.4, GUN_DARK)
	p.pop()


## JVM armor: steel plates with orange trim (Java power-up).
static func _power_pack(p: PixelPainter) -> void:
	p.rect(22.5, 44.5, 10, 18, ARMOR)
	p.shade_line(Vector2(23, 45), Vector2(23, 62), 1, ARMOR)
	for k in 3:
		p.rect(24, 49 + k * 4, 5, 1.4, GLOW)
	p.rect(22.5, 44.5, 10, 2, ARMOR_TRIM)
	p.ellipse(Vector2(27.5, 63.5), 3, 2, GUN_DARK)  # thruster


static func _chest_plate(p: PixelPainter) -> void:
	p.poly(PackedVector2Array([Vector2(31, 46.5), Vector2(48.5, 46.5), Vector2(50.5, 51.5), Vector2(49.5, 58), Vector2(30.5, 58), Vector2(29.5, 51.5)]), ARMOR)
	p.shade_line(Vector2(31.5, 47.2), Vector2(48, 47.2), 1, ARMOR)
	p.shade_line(Vector2(40.4, 47.5), Vector2(40.4, 57.5), -1, ARMOR)
	p.rect(30.5, 56.5, 19.5, 2.2, ARMOR_TRIM)
	# Coffee-cup core emblem.
	p.rect(42.5, 50, 4, 3.6, ARMOR_TRIM)
	p.rect(46.5, 50.8, 1.2, 1.8, ARMOR_TRIM)
	p.rect(43.2, 48.4, 0.9, 1.2, GLOW)
	p.rect(45, 48.0, 0.9, 1.4, GLOW)


static func _helmet(p: PixelPainter) -> void:
	p.ellipse(Vector2(39.5, 27.5), 11.2, 7.2, ARMOR)
	p.rect(28.5, 27.5, 24, 3.4, ARMOR)
	p.shade_line(Vector2(31, 22.5), Vector2(44, 21.2), 1, ARMOR)
	p.rect(28.5, 29.4, 24.5, 1.8, ARMOR_TRIM)
	p.rect(44, 25, 7.5, 3.2, LENS)  # visor slit
	p.shade_rect(44, 25, 2.4, 1.2, 2, LENS)
	p.rect(36, 19.6, 2.4, 3.5, ARMOR_TRIM)  # crest


static func _pauldron(p: PixelPainter) -> void:
	p.ellipse(SHOULDER_NEAR + Vector2(-0.5, -0.5), 6.6, 5.4, ARMOR)
	p.shade_line(SHOULDER_NEAR + Vector2(-4.5, -3.5), SHOULDER_NEAR + Vector2(2.5, -4.8), 1, ARMOR)
	p.capsule(SHOULDER_NEAR + Vector2(-5.5, 3.2), SHOULDER_NEAR + Vector2(5, 3.2), 1.1, ARMOR_TRIM)
	p.rect(SHOULDER_NEAR.x + 1, SHOULDER_NEAR.y - 2.4, 1.4, 1.4, GLOW)


static func _backpack(p: PixelPainter) -> void:
	p.rect(25, 47, 7, 14, POUCH)
	p.ellipse(Vector2(28.5, 46.5), 4.2, 2.6, SLEEVE)  # bedroll
	p.shade_line(Vector2(26, 46.5), Vector2(31, 46.5), -1, SLEEVE)
	p.shade_line(Vector2(25.5, 53), Vector2(31.5, 53), -1, POUCH)
	p.rect(27, 54, 3, 2, STRAP)


static func _leg(p: PixelPainter, hip: Vector2, knee: Vector2, ankle: Vector2, pants: int, boot: int, front: bool) -> void:
	p.capsule(hip, knee, 4.7, pants)
	p.capsule(knee, ankle, 4.0, pants)
	var t := (knee - hip).normalized()
	var n := t.orthogonal()
	var s := (ankle - knee).normalized()
	# Fabric folds around the knee.
	p.shade_line(knee - t * 3.2 + n * 2.6, knee - t * 0.6 - n * 0.8, -1, pants)
	p.shade_line(knee + s * 2.6 + n * 2.0, knee + s * 5.0 - n * 0.6, -1, pants)
	if front:
		# Cargo pocket on the thigh.
		p.push(Transform2D(t.angle() - PI / 2.0, hip.lerp(knee, 0.5)))
		p.shade_rect(-3.0, -2.6, 6.0, 1.3, 1, pants)
		p.shade_line(Vector2(-3.0, -1.3), Vector2(3.0, -1.3), -1, pants)
		p.shade_line(Vector2(-3.0, -2.6), Vector2(-3.0, 3.2), -1, pants)
		p.shade_line(Vector2(-3.0, 3.2), Vector2(3.0, 3.2), -1, pants)
		p.pop()
		if _armored:
			p.capsule(knee + s * 1.5, ankle - s * 1.5, 4.4, ARMOR)
			p.shade_line(knee + s * 2.0 + n * 2.6, ankle - s * 2.0 + n * 2.6, 1, ARMOR)
			p.ellipse(knee + Vector2(0.8, 0), 3.8, 3.6, ARMOR_TRIM)
		else:
			p.ellipse(knee + Vector2(0.8, 0), 3.0, 3.0, KNEE)
		p.shade_line(knee + Vector2(-0.6, -1.6), knee + Vector2(1.6, -1.6), 1, ARMOR_TRIM if _armored else KNEE)
	p.poly(PackedVector2Array([
		ankle + Vector2(-4.2, -2), ankle + Vector2(3, -2), ankle + Vector2(8, 1),
		ankle + Vector2(9.2, 3.8), ankle + Vector2(-4.2, 3.8),
	]), boot)
	p.rect(ankle.x - 4.4, ankle.y + 3.6, 13.8, 1.5, SOLE)
	for k in 3:
		p.shade_line(ankle + Vector2(0.4 + k * 1.7, -1.2 + k * 0.7), ankle + Vector2(1.4 + k * 1.7, -1.2 + k * 0.7), 1, boot)
	p.rect(ankle.x - 5, ankle.y - 4.2, 9.5, 2.4, pants)  # rolled cuff
	p.shade_line(Vector2(ankle.x - 5, ankle.y - 2.2), Vector2(ankle.x + 4.5, ankle.y - 2.2), -1, pants)


static func _torso(p: PixelPainter) -> void:
	p.rect(37.5, 41.5, 6, 5.5, SKIN_BACK)  # neck
	p.poly(PackedVector2Array([Vector2(31, 46), Vector2(48, 46), Vector2(50.5, 51), Vector2(49.5, 64), Vector2(30.5, 64), Vector2(29, 51)]), VEST)
	p.rect(35, 44, 9, 3, SLEEVE)  # T-shirt collar
	p.shade_line(Vector2(35, 46.6), Vector2(44, 46.6), -1, SLEEVE)
	# MOLLE webbing rows + stitching.
	for yy in [50.6, 53.2]:
		p.shade_line(Vector2(30.5, yy), Vector2(49.5, yy), -1, VEST)
	for xx in [33.0, 37.0, 44.0, 48.0]:
		p.shade_line(Vector2(xx, 50.6), Vector2(xx, 53.2), -1, VEST)
	p.shade_line(Vector2(40.6, 47), Vector2(40.6, 63), -1, VEST)  # front seam
	p.shade_line(Vector2(31, 55), Vector2(33.5, 61), -1, VEST)  # armpit crease
	# Magazine pouches with flaps and snaps.
	for x0 in [32.5, 42.0]:
		p.rect(x0, 55.5, 6.5, 7.5, POUCH)
		p.rect(x0 - 0.3, 55.3, 7.1, 2.4, VEST)
		p.shade_line(Vector2(x0, 57.7), Vector2(x0 + 6.5, 57.7), -1, VEST)
		p.rect(x0 + 2.6, 56.2, 1.4, 1.2, GOLD)
	# Shoulder radio pouch with antenna.
	p.rect(44.6, 46.8, 3.6, 6.4, STRAP)
	p.line(Vector2(45.6, 46.8), Vector2(45.6, 42.4), STRAP)
	p.rect(46.6, 47.6, 1.0, 1.0, LED)
	p.capsule(Vector2(34, 47), Vector2(47, 61), 1.1, STRAP)
	# Belt, buckle, grenade.
	p.rect(30, 63, 21, 3.2, BELT)
	p.shade_line(Vector2(30, 63.3), Vector2(51, 63.3), 1, BELT)
	p.rect(39, 63, 3.2, 3.2, GOLD)
	p.rect(39.9, 63.9, 1.4, 1.4, BELT)
	p.ellipse(Vector2(33.5, 66.8), 2.5, 2.7, GRENADE)
	p.shade_line(Vector2(32, 66.8), Vector2(35, 66.8), -1, GRENADE)
	p.rect(33, 63.6, 1.2, 1.2, GOLD)


static func _head(p: PixelPainter, o: Dictionary) -> void:
	var face: StringName = o.get("face", &"normal")
	if face == &"front":
		_head_front(p, o)
		return
	var pupil: StringName = o.get("pupil", &"fwd")
	p.ellipse(Vector2(38, 32), 10, 10, HAIR)
	p.ellipse(Vector2(43, 35), 8.5, 9, SKIN)
	p.poly(PackedVector2Array([Vector2(36, 37), Vector2(50.6, 37), Vector2(50.6, 40.6), Vector2(47.6, 44), Vector2(40, 44.6), Vector2(36, 41)]), SKIN)
	p.ellipse(Vector2(40, 27), 10, 5.5, HAIR)
	p.poly(PackedVector2Array([Vector2(45, 23), Vector2(54.5, 27.5), Vector2(47, 29.5)]), HAIR)
	p.poly(PackedVector2Array([Vector2(35, 22), Vector2(45.5, 19.5), Vector2(42, 25)]), HAIR)
	p.poly(PackedVector2Array([Vector2(28.5, 26), Vector2(32, 21.5), Vector2(34, 26)]), HAIR)
	for s: Array in [[Vector2(33, 25), Vector2(38.5, 22.6)], [Vector2(37, 27), Vector2(43, 24.4)], [Vector2(30.5, 30), Vector2(33.5, 26.5)]]:
		p.shade_line(s[0], s[1], 1, HAIR)
	p.rect(37, 32.5, 1.8, 5.5, HAIR)  # sideburn
	p.ellipse(Vector2(38.6, 36.2), 2.0, 2.6, SKIN)  # ear
	p.shade_line(Vector2(39.6, 34.6), Vector2(39.6, 37.8), -1, SKIN)
	p.shade_line(Vector2(38.4, 35.6), Vector2(38.4, 36.8), -1, SKIN)
	# Headband with knot.
	p.rect(30, 30, 21, 3, BAND)
	p.shade_line(Vector2(30, 32.4), Vector2(51, 32.4), -1, BAND)
	p.ellipse(Vector2(30.5, 31.5), 2.2, 2.0, BAND)
	# Goggles pushed up on the forehead, strap around the hair.
	p.rect(31, 26.4, 11, 1.6, STRAP)
	p.rect(41.5, 24.4, 10.2, 5.2, STRAP)
	p.rect(42.5, 25.4, 3.7, 3.1, LENS)
	p.rect(47.2, 25.4, 3.7, 3.1, LENS)
	p.shade_rect(42.5, 25.4, 1.4, 1.2, 2, LENS)
	p.shade_rect(47.2, 25.4, 1.4, 1.2, 2, LENS)
	p.poly(PackedVector2Array([Vector2(50.3, 34.4), Vector2(52.5, 37.6), Vector2(50.3, 38.4)]), SKIN)  # nose
	p.shade_ellipse(Vector2(41.0, 42.6), 3.4, 1.5, -1, SKIN)  # jaw shadow
	p.shade_line(Vector2(48.6, 34.6), Vector2(48.6, 37.6), 1, SKIN)  # brow-to-nose highlight
	p.shade_line(Vector2(44, 44.2), Vector2(47.6, 43.6), -1, SKIN)  # chin contour
	match face:
		&"hurt":
			p.poly(PackedVector2Array([Vector2(44.5, 32.6), Vector2(50.2, 33.6), Vector2(50.2, 34.8), Vector2(44.5, 33.8)]), HAIR)
			p.rect(45.6, 35.4, 3.8, 1.1, EYE)
			p.rect(46.8, 39.8, 3.4, 2.4, MOUTH)
		&"dead":
			p.rect(45.6, 35.4, 3.8, 1.1, EYE)
			p.rect(47.2, 40.6, 2.4, 0.9, MOUTH)
		_:
			p.poly(PackedVector2Array([Vector2(44.5, 32.8), Vector2(50.2, 32), Vector2(50.2, 33.4), Vector2(44.5, 34.1)]), HAIR)
			if face == &"blink" or face == &"yawn":
				p.rect(45.8, 35.8, 3.4, 1.0, EYE)
			else:
				p.rect(45.8, 34.3, 3.4, 3.4, EYE_W)
				match pupil:
					&"up": p.rect(47.3, 34.3, 2.0, 1.9, EYE)
					&"down": p.rect(47.3, 35.8, 2.0, 1.9, EYE)
					_: p.rect(47.6, 34.3, 1.8, 3.4, EYE)
				p.rect(45.6, 34.0, 3.8, 0.8, EYE)  # upper lash line
			match face:
				&"yawn": p.rect(46.4, 39.2, 3.8, 4.0, MOUTH)
				&"talk": p.rect(46.8, 40.0, 3.4, 2.3, MOUTH)
				&"pant": p.rect(47.2, 40.0, 2.6, 1.8, MOUTH)
				_: p.rect(47.0, 40.6, 3.0, 0.9, MOUTH)
	if o.get("sweat", false):
		p.ellipse(Vector2(35.4, 28.8), 0.9, 1.5, SWEAT)
		p.ellipse(Vector2(52.6, 30.6), 0.8, 1.3, SWEAT)


## Hero turned toward the camera: winking, grinning.
static func _head_front(p: PixelPainter, _o: Dictionary) -> void:
	p.ellipse(Vector2(40.5, 32), 10.5, 10, HAIR)
	p.ellipse(Vector2(41, 35.5), 8.6, 9, SKIN)
	p.poly(PackedVector2Array([Vector2(33, 37), Vector2(49, 37), Vector2(47.5, 42), Vector2(43.5, 45), Vector2(38.5, 45), Vector2(34.5, 42)]), SKIN)
	p.ellipse(Vector2(32.4, 36.2), 1.8, 2.5, SKIN)
	p.ellipse(Vector2(49.6, 36.2), 1.8, 2.5, SKIN)
	p.ellipse(Vector2(40.5, 26.8), 10.5, 5.5, HAIR)
	p.poly(PackedVector2Array([Vector2(33, 24), Vector2(36, 18.5), Vector2(39, 23.5)]), HAIR)
	p.poly(PackedVector2Array([Vector2(40, 23), Vector2(43.5, 18), Vector2(46, 23.5)]), HAIR)
	p.poly(PackedVector2Array([Vector2(45.5, 24), Vector2(51, 21), Vector2(49.5, 27)]), HAIR)
	p.shade_line(Vector2(35, 24.5), Vector2(38, 21), 1, HAIR)
	p.rect(30.5, 30, 20.5, 3, BAND)
	p.shade_line(Vector2(30.5, 32.4), Vector2(51, 32.4), -1, BAND)
	p.rect(31.5, 26.4, 18, 1.6, STRAP)
	p.rect(35, 24.4, 11, 5.2, STRAP)
	p.rect(36, 25.4, 3.7, 3.1, LENS)
	p.rect(41.3, 25.4, 3.7, 3.1, LENS)
	p.shade_rect(36, 25.4, 1.4, 1.2, 2, LENS)
	p.shade_rect(41.3, 25.4, 1.4, 1.2, 2, LENS)
	# Brows, wink, open eye.
	p.rect(35.2, 33.6, 4.2, 1.0, HAIR)
	p.rect(42.4, 33.0, 4.2, 1.0, HAIR)
	p.rect(35.6, 35.8, 3.6, 1.0, EYE)
	p.rect(42.6, 34.3, 3.2, 3.2, EYE_W)
	p.rect(43.4, 34.3, 1.8, 3.2, EYE)
	p.shade_line(Vector2(41, 36), Vector2(41, 38.6), -1, SKIN)
	# Big grin with teeth.
	p.rect(37.2, 40.2, 7.6, 2.4, MOUTH)
	p.rect(37.6, 40.2, 6.8, 1.0, EYE_W)
	p.shade_ellipse(Vector2(41, 43.6), 3.6, 1.2, -1, SKIN)


static func _coding_far_hand(o: Dictionary) -> Vector2:
	var f := int(o.get("frame", 2))
	if f >= 11:
		return Vector2(55.5, 61.5)
	return Vector2(55.5, 61.5) + (Vector2(0, -1.4) if f % 2 == 1 else Vector2.ZERO)


## Folding table + laptop, typing hands, floating code symbols, green success flash, thumbs-up.
static func _coding_scene(p: PixelPainter, o: Dictionary) -> void:
	var f := int(o.get("frame", 2))
	# Table.
	p.capsule(Vector2(54, 65.5), Vector2(72, 85.5), 0.9, TABLE_D)
	p.capsule(Vector2(72, 65.5), Vector2(54, 85.5), 0.9, TABLE_D)
	p.rect(51, 63, 24, 2.4, TABLE)
	p.shade_line(Vector2(51.5, 63.2), Vector2(74.5, 63.2), 1, TABLE)
	# Laptop: keyboard base + screen tilted back, facing the viewer.
	p.rect(54.5, 61, 15, 2.2, LAPTOP)
	for k in 4:
		p.shade_line(Vector2(55.5 + k * 3.4, 61.6), Vector2(57.5 + k * 3.4, 61.6), 1, LAPTOP)
	p.poly(PackedVector2Array([Vector2(56, 61.2), Vector2(69.5, 61.2), Vector2(72, 47.5), Vector2(58.5, 47.5)]), LAPTOP)
	var flash: bool = o.get("flash", false) or f >= 11 and f % 2 == 1
	var inner := PackedVector2Array([Vector2(57.4, 60.2), Vector2(68.6, 60.2), Vector2(70.8, 48.6), Vector2(59.6, 48.6)])
	p.poly(inner, SCREEN_FLASH if flash else SCREEN)
	if not flash:
		var lines := mini(f, 7)
		for i in lines:
			var y := 50.0 + i * 1.4
			var x0 := 60.0 - (y - 48.6) * 0.19 + (1.2 if i % 3 == 1 else 0.0)
			var w: float = [6.0, 4.0, 7.5, 3.0, 5.5, 6.5, 2.5][i]
			p.line(Vector2(x0, y), Vector2(x0 + w, y), CODE)
		if f >= 2 and f <= 9 and f % 2 == 0:
			p.rect(60.0, 50.0 + lines * 1.4, 1.2, 1.0, CODE)  # cursor
	else:
		p.line(Vector2(62.5, 54.5), Vector2(64, 56.5), SCREEN)  # check mark
		p.line(Vector2(64, 56.5), Vector2(67.5, 51.5), SCREEN)
	# Floating code symbols while typing.
	if f >= 2 and f <= 9:
		var glyphs := ["{", "}", ";", "<>", "/", "#"]
		for k in 2:
			var g: String = glyphs[(f + k * 3) % glyphs.size()]
			var base := Vector2(60 + k * 9 + (f % 3), 44 - ((f + k * 2) % 4) * 3.2)
			_glyph(p, g, base)
	# Hands.
	var near_hand := Vector2(61, 61.5) + (Vector2(0, -1.4) if f % 2 == 0 else Vector2.ZERO)
	if f >= 11:
		near_hand = Vector2(55, 48) if f == 11 else Vector2(55.5, 43.5)
	_arm(p, SHOULDER_NEAR, near_hand, SKIN, true)
	p.ellipse(_coding_far_hand(o), 3.0, 3.0, GLOVE)
	if o.get("thumb", false):
		p.ellipse(near_hand, 3.4, 3.4, GLOVE)
		p.capsule(near_hand + Vector2(0.4, -2.0), near_hand + Vector2(0.4, -6.2), 1.2, GLOVE)
		p.shade_line(near_hand + Vector2(-0.4, -2.6), near_hand + Vector2(-0.4, -5.8), 1, GLOVE)
		if f % 2 == 0:
			p.rect(near_hand.x + 4.5, near_hand.y - 9, 1.2, 3.6, GOLD)
			p.rect(near_hand.x + 3.3, near_hand.y - 7.8, 3.6, 1.2, GOLD)


static func _glyph(p: PixelPainter, g: String, at: Vector2) -> void:
	match g:
		"{":
			p.line(at + Vector2(1.5, 0), at + Vector2(0.8, 0.6), CODE)
			p.line(at + Vector2(0.8, 0.6), at + Vector2(0.8, 4), CODE)
			p.line(at + Vector2(0, 2.2), at + Vector2(0.8, 2.2), CODE)
			p.line(at + Vector2(0.8, 4), at + Vector2(1.5, 4.6), CODE)
		"}":
			p.line(at, at + Vector2(0.7, 0.6), CODE)
			p.line(at + Vector2(0.7, 0.6), at + Vector2(0.7, 4), CODE)
			p.line(at + Vector2(0.7, 2.2), at + Vector2(1.5, 2.2), CODE)
			p.line(at + Vector2(0.7, 4), at + Vector2(0, 4.6), CODE)
		";":
			p.rect(at.x, at.y + 1, 1, 1, CODE)
			p.line(at + Vector2(0.5, 3), at + Vector2(0, 4.6), CODE)
		"<>":
			p.line(at + Vector2(1.6, 0.6), at + Vector2(0, 2.2), CODE)
			p.line(at + Vector2(0, 2.2), at + Vector2(1.6, 3.8), CODE)
			p.line(at + Vector2(2.8, 0.6), at + Vector2(4.4, 2.2), CODE)
			p.line(at + Vector2(4.4, 2.2), at + Vector2(2.8, 3.8), CODE)
		"/":
			p.line(at + Vector2(2, 0), at + Vector2(0, 4.6), CODE)
		_:
			p.line(at + Vector2(0.8, 0), at + Vector2(0.4, 4.6), CODE)
			p.line(at + Vector2(2.4, 0), at + Vector2(2.0, 4.6), CODE)
			p.line(at + Vector2(-0.2, 1.4), at + Vector2(3.2, 1.4), CODE)
			p.line(at + Vector2(-0.4, 3.2), at + Vector2(3, 3.2), CODE)


## Summon puff for the folding table.
static func _poof(p: PixelPainter, stage: int) -> void:
	var r := 4.5 if stage == 1 else 3.2
	for c: Vector2 in [Vector2(58, 66), Vector2(66, 62), Vector2(72, 70), Vector2(62, 76), Vector2(70, 80), Vector2(55, 80)]:
		p.ellipse(c + (Vector2(0, -2) if stage == 2 else Vector2.ZERO), r, r * 0.9, SMOKE)


static func _bandana_tails(p: PixelPainter, t: float) -> void:
	p.poly(PackedVector2Array([Vector2(31, 29), Vector2(31, 33), Vector2(22, 35 + t), Vector2(18, 37 + t), Vector2(21, 32 + t * 0.5)]), BAND)
	p.poly(PackedVector2Array([Vector2(31, 31), Vector2(25, 38 + t), Vector2(22, 41 + t), Vector2(29, 34)]), BAND)
	p.shade_line(Vector2(30, 31.5), Vector2(21, 35 + t), -1, BAND)


static func _arm(p: PixelPainter, shoulder: Vector2, hand: Vector2, skin: int, near: bool) -> void:
	var elbow := PixelPainter.ik(shoulder, hand, ARM_LEN, ARM_LEN, 1.0)
	p.capsule(shoulder, elbow, 3.3, skin)
	p.capsule(elbow, hand, 3.0, skin)
	if near:
		p.shade_line(elbow.lerp(hand, 0.2) + Vector2(0, -1.4), elbow.lerp(hand, 0.7) + Vector2(0, -1.6), 1, skin)
		p.ellipse(shoulder + Vector2(0, 1), 4.6, 4.6, SLEEVE)
		var d := (elbow - shoulder).normalized()
		var n := d.orthogonal()
		p.capsule(shoulder + d * 3.4 - n * 3.6, shoulder + d * 3.4 + n * 3.6, 1.1, SLEEVE)  # rolled cuff
		p.shade_line(shoulder + Vector2(-2.5, -1.5), shoulder + Vector2(1.5, -2.8), 1, SLEEVE)
	p.ellipse(hand, 3.1, 3.1, GLOVE)
	p.shade_line(hand + Vector2(-1.5, -1.5), hand + Vector2(1.4, -1.5), 1, GLOVE)


static func _melee_arm(p: PixelPainter, frame: int) -> void:
	var hands := [Vector2(37, 38), Vector2(55, 44), Vector2(58, 54), Vector2(50, 60)]
	var angles := [-1.9, -0.5, 0.4, 1.2]
	var hand: Vector2 = hands[frame]
	var dir := Vector2.from_angle(angles[frame])
	p.capsule(hand, hand + dir * 12.0, 1.3, BLADE)
	p.shade_line(hand + dir * 2.0, hand + dir * 11.0, 1, BLADE)
	var perp := dir.orthogonal()
	p.capsule(hand + dir * 1.5 - perp * 2.5, hand + dir * 1.5 + perp * 2.5, 0.9, GUN_DARK)
	_arm(p, SHOULDER_NEAR, hand, SKIN, true)


static func _radio_arm(p: PixelPainter, hand: Vector2, waves: int) -> void:
	var tilt := -0.25
	var radio := Transform2D(tilt, hand + Vector2(0.6, -1.0))
	p.push(radio)
	p.rect(-2.4, -6, 4.8, 10, RADIO)
	for k in 3:
		p.shade_line(Vector2(-1.4, -3.4 + k * 1.3), Vector2(1.4, -3.4 + k * 1.3), -1, RADIO)
	p.shade_line(Vector2(-2.2, -5.8), Vector2(-2.2, 3.8), 1, RADIO)
	p.rect(-1.6, -5.4, 1.3, 1.0, LED)
	p.line(Vector2(1.4, -6), Vector2(1.4, -13), STRAP)
	p.pop()
	_arm(p, SHOULDER_NEAR, hand + Vector2(0, 1.5), SKIN, true)
	var tip := radio * Vector2(1.4, -13)
	for k in waves:
		p.arc(tip, 3.0 + k * 2.4, p.px_size(), -1.5, -0.1, WAVE)
