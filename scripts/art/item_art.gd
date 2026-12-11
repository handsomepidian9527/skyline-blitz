class_name ItemArt
extends RefCounted
## Pickup and HUD icons: language power-ups (original icons, not official logos),
## lettered weapon boxes and the breakable supply crate.

const ICON := 16
const BOX := 28

enum { FRAME_D = 1, FRAME, PANEL, SNAKE_G, SNAKE_Y, EYE, CUP, COFFEE, STEAM, BOLT_O, BOLT_P, WHITE, RED, BLUE, CYAN }

const RAMPS := {
	FRAME_D: [Color("1a1624"), Color("2a2638"), Color("3e3a52"), Color("56526e")],
	FRAME: [Color("3e4560"), Color("7e88a0"), Color("b8c2d6"), Color("eef2fa")],
	PANEL: [Color("15122a")],
	SNAKE_G: [Color("0e3a1e"), Color("1e7a3a"), Color("34b85a"), Color("7ae890"), Color("c8ffd0")],
	SNAKE_Y: [Color("5a4a0a"), Color("a88a16"), Color("f0cc2a"), Color("fff07a")],
	EYE: [Color("1a0e10")],
	CUP: [Color("5a2a12"), Color("a85a2a"), Color("e89050"), Color("ffc890"), Color("fff0d8")],
	COFFEE: [Color("2a1208")],
	STEAM: [Color("e8e8f8")],
	BOLT_O: [Color("6a1e00"), Color("c85a10"), Color("ff9a2a"), Color("ffd070"), Color("fff4c8")],
	BOLT_P: [Color("2a0a4a"), Color("5a1e9a"), Color("9a4ae8"), Color("c890ff")],
	WHITE: [Color("ffffff")],
	RED: [Color("e8303a")],
	BLUE: [Color("082448"), Color("1554a0"), Color("3190ee"), Color("74d8ff"), Color("d5f6ff")],
	CYAN: [Color("0d3d50"), Color("1c8aac"), Color("46cbe8"), Color("b0f4ff")],
}
const OUTLINE := Color("1a0f14")

## HUD tint per power-up id.
const POWERUP_COLORS := {
	&"python": Color("5cf28a"),
	&"java": Color("ff9a2a"),
	&"kotlin": Color("b070ff"),
}


static func icon(id: StringName, size := ICON) -> Image:
	var p := PixelPainter.new(size, size)
	p.push(Transform2D(0.0, Vector2.ONE * (size / float(ICON)), 0.0, Vector2.ZERO))
	match id:
		&"python": _snake(p)
		&"java": _cup(p)
		&"kotlin": _bolt(p)
		&"cpp": _cpp_icon(p)
		&"revert": _revert_icon(p)
	p.pop()
	return p.render(RAMPS, OUTLINE)


static func _cpp_icon(p: PixelPainter) -> void:
	p.poly(PackedVector2Array([Vector2(9, 0.5), Vector2(4, 8), Vector2(7.5, 8),
		Vector2(5.5, 15.5), Vector2(13, 6), Vector2(9.5, 6), Vector2(12, 0.5)]), BLUE)
	p.shade_poly(PackedVector2Array([Vector2(9, 1), Vector2(11, 1), Vector2(8, 7), Vector2(10, 7), Vector2(6.5, 13)]), 1, BLUE)
	p.rect(1, 7, 3, 2, CYAN)
	p.rect(12, 10, 3, 2, CYAN)
	p.px(2, 4, WHITE)
	p.px(14, 5, WHITE)


static func _revert_icon(p: PixelPainter) -> void:
	p.ellipse(Vector2(8, 8), 7, 7, BLUE)
	p.ellipse(Vector2(8, 8), 4.8, 4.8, PANEL)
	p.poly(PackedVector2Array([Vector2(9, 2), Vector2(3, 2), Vector2(3, 0), Vector2(0, 4), Vector2(3, 7),
		Vector2(3, 5), Vector2(9, 5)]), RED)
	p.rect(7, 7, 2, 2, WHITE)
	p.rect(7, 10, 2, 3, CYAN)


## S-shaped snake with a yellow belly, eye and forked tongue.
static func _snake(p: PixelPainter) -> void:
	var path := [Vector2(2.5, 13), Vector2(10.5, 13), Vector2(12.5, 10.5), Vector2(10.5, 8), Vector2(5.5, 8),
		Vector2(3.5, 5.5), Vector2(5.5, 3.2), Vector2(10, 3.2)]
	for i in path.size() - 1:
		p.capsule(path[i], path[i + 1], 1.7 if i > 0 else 1.2, SNAKE_G)
	for i in range(1, path.size() - 1):
		p.shade_line(path[i] + Vector2(0, 1), path[i + 1] + Vector2(0, 1), 2, SNAKE_G)
	p.ellipse(Vector2(11.5, 3.2), 2.6, 2.2, SNAKE_Y)
	p.rect(11.6, 2.2, 1.2, 1.2, EYE)
	p.rect(14, 3.4, 1.6, 0.8, RED)
	p.px(15, 2, RED)
	p.px(15, 4, RED)


## Steaming coffee cup.
static func _cup(p: PixelPainter) -> void:
	p.poly(PackedVector2Array([Vector2(2.5, 6.5), Vector2(11.5, 6.5), Vector2(10.5, 14), Vector2(3.5, 14)]), CUP)
	p.capsule(Vector2(12.5, 8.5), Vector2(12.5, 11.5), 1.6, CUP)
	p.rect(3, 6.5, 8, 1.4, COFFEE)
	p.shade_line(Vector2(4, 8.5), Vector2(4.6, 13), 1, CUP)
	for x in [4.5, 7.5, 10.0]:
		p.capsule(Vector2(x, 1.5), Vector2(x - 0.8, 4.5), 0.6, STEAM)


## Orange/purple lightning bolt.
static func _bolt(p: PixelPainter) -> void:
	p.poly(PackedVector2Array([Vector2(9.5, 0.5), Vector2(3, 9), Vector2(7.5, 9), Vector2(5.5, 15.5), Vector2(13, 6), Vector2(8.5, 6), Vector2(11, 0.5)]), BOLT_O)
	p.shade_poly(PackedVector2Array([Vector2(3, 9), Vector2(7.5, 9), Vector2(5.5, 15.5), Vector2(6, 9.5)]), -1, BOLT_O)
	p.poly(PackedVector2Array([Vector2(1, 12), Vector2(4, 12), Vector2(1, 15)]), BOLT_P)
	p.poly(PackedVector2Array([Vector2(12, 11), Vector2(15, 11), Vector2(15, 14)]), BOLT_P)


## Metal-framed pickup box with a centered icon or a big letter.
static func pickup_box(content: Image, tint: Color) -> Image:
	var p := PixelPainter.new(BOX, BOX)
	p.rect(1, 1, BOX - 2, BOX - 2, FRAME)
	p.rect(3, 3, BOX - 6, BOX - 6, FRAME_D)
	p.rect(4, 4, BOX - 8, BOX - 8, PANEL)
	var img := p.render(RAMPS, OUTLINE)
	# Tinted glow border.
	for i in BOX - 8:
		img.set_pixel(4 + i, 4, tint)
		img.set_pixel(4 + i, BOX - 5, tint.darkened(0.4))
	var off := (Vector2i(BOX, BOX) - content.get_size()) / 2
	img.blend_rect(content, Rect2i(Vector2i.ZERO, content.get_size()), off)
	return img


static func letter(text: String, style: PixelFont.Style) -> Image:
	var img := PixelFont.render(text, style).duplicate() as Image
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return img


## 44x44 breakable supply crate (yellow stencil, cross straps), painted at 1.375x.
static func supply_crate() -> Image:
	var p := PixelPainter.new(44, 44)
	p.push(Transform2D(0.0, Vector2.ONE * 1.375, 0.0, Vector2.ZERO))
	var WOOD := 1
	var WOOD_D := 2
	var STRAP := 3
	var STENCIL := 4
	p.rect(0, 0, 32, 32, WOOD)
	for y in [8.0, 16.0, 24.0]:
		p.shade_line(Vector2(1, y), Vector2(31, y), -1, WOOD)
	p.rect(0, 0, 32, 4, WOOD_D)
	p.rect(0, 28, 32, 4, WOOD_D)
	p.rect(0, 0, 4, 32, WOOD_D)
	p.rect(28, 0, 4, 32, WOOD_D)
	p.capsule(Vector2(5, 5), Vector2(27, 27), 1.4, WOOD_D)
	p.rect(14, 0, 4, 32, STRAP)
	for c: Vector2 in [Vector2(2, 2), Vector2(28, 2), Vector2(2, 28), Vector2(28, 28)]:
		p.rect(c.x, c.y, 2, 2, STENCIL)
	p.rect(7, 13, 5, 6, STENCIL)
	p.rect(20, 13, 5, 6, STENCIL)
	p.rect(8, 14, 3, 4, WOOD)
	p.rect(21, 14, 3, 4, WOOD)
	return p.render({
		WOOD: [Color("4a2410"), Color("7a4220"), Color("a8663a"), Color("d08c58")],
		WOOD_D: [Color("2e160a"), Color("4e2a14"), Color("6e3e20"), Color("8e5630")],
		STRAP: [Color("1a1a20"), Color("2a2a34"), Color("3e3e4c"), Color("56566a")],
		STENCIL: [Color("f0c028")],
	}, OUTLINE)


## BREAK bomb: 26x28 per frame, 2 frames (core light on / off). Dark steel sphere with neon
## cyan circuit rings and a pulsing magenta core - reads as a "code interrupt" chip bomb.
static func grenade() -> Image:
	var out := Image.create_empty(52, 28, false, Image.FORMAT_RGBA8)
	for f in 2:
		var p := PixelPainter.new(26, 28)
		var BODY := 1
		var NEON := 2
		var CORE := 3
		var CAP := 4
		var SPARKM := 5
		p.ellipse(Vector2(13, 16), 11.0, 11.0, BODY)
		p.shade_line(Vector2(6, 9), Vector2(14, 6), 2, BODY)
		p.shade_ellipse(Vector2(16, 21), 8.0, 4.0, -1, BODY)
		p.arc(Vector2(13, 16), 9.5, 1.2, PI, TAU, NEON)
		p.line(Vector2(3, 17), Vector2(23, 17), NEON)
		p.arc(Vector2(13, 16), 9.5, 1.2, 0.2, PI - 0.2, NEON)
		for x: float in [6.0, 20.0]:
			p.rect(x - 1, 12, 2, 2, NEON)
			p.rect(x - 1, 20, 2, 2, NEON)
		p.rect(9, 12, 8, 8, CORE if f == 0 else BODY)
		p.rect(11, 14, 4, 4, SPARKM)
		p.rect(9, 3, 8, 5, CAP)
		p.rect(12, 0, 2, 3, NEON)
		out.blit_rect(p.render({
			BODY: [Color("080c20"), Color("141c40"), Color("22306a"), Color("3a52a0"), Color("7a96e0")],
			NEON: [Color("5af0ff")],
			CORE: [Color("ff40e0")],
			CAP: [Color("2a2e48"), Color("5a6288"), Color("9aa4c8"), Color("dce4ff")],
			SPARKM: [Color("ffffff")],
		}, Color("04060f")), Rect2i(0, 0, 26, 28), Vector2i(f * 26, 0))
	return out


## Glow halo for the bomb (radial, additive).
static func glow_texture(color: Color, size := 48) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / c
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(color.r, color.g, color.b, a * color.a))
	return img


## 4 frames of 8x8 jagged metal shards (explosion debris), as a 32x8 strip.
static func scrap() -> Image:
	var out := Image.create_empty(32, 8, false, Image.FORMAT_RGBA8)
	for k in 4:
		var p := PixelPainter.new(8, 8)
		p.push(Transform2D(k * PI / 4.0, Vector2(4, 4)))
		p.poly(_poly([Vector2(-3, -2), Vector2(3, -3), Vector2(2.5, 1.5), Vector2(-1, 3)]), 1)
		p.rect(-3, -2, 2, 1.4, 2)
		p.pop()
		out.blit_rect(p.render({
			1: [Color("14141c"), Color("2e2e3c"), Color("565670"), Color("9a9ab4")],
			2: [Color("ff8a1a")],
		}, Color("08080c")), Rect2i(0, 0, 8, 8), Vector2i(k * 8, 0))
	return out


static func _poly(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in a:
		out.append(v)
	return out


## 24x24 score / heal items drawn at `size` px: energy | coffee | donut | duck | snack.
static func item_icon(id: StringName, size := 24) -> Image:
	var p := PixelPainter.new(size, size)
	p.push(Transform2D(0.0, Vector2.ONE * (size / 24.0), 0.0, Vector2.ZERO))
	var ramps := {}
	match id:
		&"energy":
			p.rect(7, 5, 10, 17, 1)
			p.shade_line(Vector2(8, 6), Vector2(8, 21), 1, 1)
			p.rect(7, 3, 10, 3, 2)
			p.rect(9, 1.5, 6, 2, 2)
			p.rect(7, 10, 10, 2, 3)
			p.poly(_poly([Vector2(13.5, 11), Vector2(9.5, 16.5), Vector2(12, 16.5), Vector2(10.5, 21), Vector2(15, 14.5), Vector2(12.5, 14.5)]), 4)
			ramps = {1: [Color("0c1e4a"), Color("1a3c8c"), Color("2f6fd0"), Color("5aa0f0"), Color("a8d4ff")],
				2: [Color("3a4056"), Color("7c88a4"), Color("b8c4dc"), Color("eef2fa")], 3: [Color("f0f4ff")], 4: [Color("ffe448")]}
		&"coffee":
			p.poly(_poly([Vector2(6, 8), Vector2(18, 8), Vector2(16.4, 21.5), Vector2(7.6, 21.5)]), 1)
			p.poly(_poly([Vector2(7, 11.5), Vector2(17, 11.5), Vector2(15.9, 20.6), Vector2(8.1, 20.6)]), 2)
			p.rect(8.5, 12.5, 3, 3, 3)
			p.rect(12.5, 14.5, 3, 3, 3)
			p.rect(5, 6, 14, 3, 4)
			p.line(Vector2(15, 6), Vector2(18, 0.5), 5, 1.6)
			p.px(7, 14, 3)
			ramps = {1: [Color("5a7a9a"), Color("a8c4e0"), Color("d8ecff"), Color("ffffff")],
				2: [Color("1a0c06"), Color("3a1c0e"), Color("5a3018"), Color("7a4a2a")],
				3: [Color("c8e4ff")], 4: [Color("20242e"), Color("3c4254"), Color("5c6480")], 5: [Color("e8303a")]}
		&"donut":
			p.ellipse(Vector2(12, 13.5), 10.5, 9.0, 1)
			p.ellipse(Vector2(12, 12), 9.0, 7.6, 2)
			p.ellipse(Vector2(12, 12.5), 3.4, 2.6, 0)
			for sp: Array in [[7, 9, 3], [15, 8, 4], [17, 13, 5], [8, 15, 4], [13, 16, 3], [11, 7, 5]]:
				p.rect(sp[0], sp[1], 2, 1.2, sp[2])
			ramps = {1: [Color("6a3a10"), Color("a8661e"), Color("d89a44"), Color("f0c070")],
				2: [Color("a01860"), Color("e0408c"), Color("ff74b4"), Color("ffb0d8")],
				3: [Color("ffffff")], 4: [Color("5cf28a")], 5: [Color("5ac0ff")]}
		&"duck":
			p.ellipse(Vector2(11, 16), 9.5, 6.0, 1)
			p.ellipse(Vector2(16, 8.5), 5.2, 5.2, 1)
			p.poly(_poly([Vector2(20, 8), Vector2(24, 9.2), Vector2(20, 11)]), 2)
			p.px(17, 7, 3)
			p.poly(_poly([Vector2(3, 14), Vector2(1, 11), Vector2(6, 13)]), 1)
			p.shade_ellipse(Vector2(10, 17), 6.0, 3.0, -1, 1)
			p.shade_line(Vector2(7, 13), Vector2(13, 12), 1, 1)
			p.rect(7, 15, 6, 1.6, 4)
			ramps = {1: [Color("8a5a08"), Color("d89a10"), Color("ffd424"), Color("ffec7a"), Color("fffbd0")],
				2: [Color("c04a08"), Color("ff8a1a"), Color("ffb450")], 3: [Color("140c10")], 4: [Color("ffb450")]}
		&"pto":
			# Paid-time-off form: white sheet, "PTO" header bar, green APPROVED stamp, palm tree.
			p.rect(4, 2, 16, 21, 1)
			p.shade_line(Vector2(5, 3), Vector2(5, 22), 1, 1)
			p.rect(4, 2, 16, 4, 2)
			for k in 3:
				p.rect(6, 9 + k * 3, 9 - k * 2, 1.2, 3)
			p.ellipse(Vector2(15, 18), 4.6, 3.8, 4)
			p.ellipse(Vector2(15, 18), 3.0, 2.2, 1)
			p.rect(13.4, 17.2, 3.4, 1.4, 4)
			p.capsule(Vector2(19, 9), Vector2(19.5, 15), 0.8, 5)
			p.poly(_poly([Vector2(19, 9), Vector2(23, 10), Vector2(19.5, 8)]), 4)
			p.poly(_poly([Vector2(19, 9), Vector2(15.5, 10.5), Vector2(18.5, 8)]), 4)
			ramps = {1: [Color("9a9ab0"), Color("d4d4e4"), Color("f4f4fc"), Color("ffffff")],
				2: [Color("0c6a3a"), Color("1ea05a"), Color("3ad880")], 3: [Color("5a5a70")],
				4: [Color("1ea05a")], 5: [Color("8a5a2a")]}
		&"snack":
			p.poly(_poly([Vector2(5, 3), Vector2(19, 3), Vector2(20.5, 22), Vector2(3.5, 22)]), 1)
			for k in 7:
				p.poly(_poly([Vector2(5 + k * 2.1, 3), Vector2(6 + k * 2.1, 0.8), Vector2(7.1 + k * 2.1, 3)]), 2)
			p.ellipse(Vector2(12, 13), 5.6, 5.6, 3)
			p.poly(_poly([Vector2(12.5, 9), Vector2(9.5, 14), Vector2(12, 14), Vector2(11, 18), Vector2(15, 12), Vector2(12.5, 12)]), 4)
			p.shade_line(Vector2(6, 5), Vector2(6, 21), 1, 1)
			ramps = {1: [Color("0c3a1e"), Color("1c7a40"), Color("2eb460"), Color("66e090"), Color("b8ffd0")],
				2: [Color("1c7a40"), Color("2eb460"), Color("66e090")], 3: [Color("fff4b8")], 4: [Color("e83a2a")]}
	p.pop()
	return p.render(ramps, OUTLINE)


## Wood chip debris (4 rotation frames, 6x6).
static func debris() -> Array[Image]:
	var out: Array[Image] = []
	for a in [0.0, PI / 4.0, PI / 2.0, PI * 0.75]:
		var p := PixelPainter.new(6, 6)
		p.push(Transform2D(a, Vector2(3, 3)))
		p.rect(-2.5, -1, 5, 2, 1)
		p.pop()
		out.append(p.render({1: [Color("4e2a14"), Color("7a4220"), Color("a8663a"), Color("d08c58")]}, OUTLINE))
	return out


## 48x48 esports rank badge: shield in the tier color, chevrons per tier, diamond for
## PLATINUM, wings + star for SKY LEGEND.
static func rank_badge(index: int, color: Color) -> Image:
	var p := PixelPainter.new(48, 48)
	var SH := 1
	var TRIM := 2
	var MARK := 3
	var WING := 4
	if index >= 4:
		for s in [-1.0, 1.0]:
			for k in 3:
				var y := 14.0 + k * 6.0
				p.poly(PackedVector2Array([Vector2(24 + s * 12, y), Vector2(24 + s * (23 - k * 2), y - 3), Vector2(24 + s * (21 - k * 3), y + 4), Vector2(24 + s * 12, y + 5)]), WING)
	p.poly(PackedVector2Array([Vector2(10, 7), Vector2(38, 7), Vector2(38, 26), Vector2(24, 42), Vector2(10, 26)]), TRIM)
	p.poly(PackedVector2Array([Vector2(13, 10), Vector2(35, 10), Vector2(35, 25), Vector2(24, 38), Vector2(13, 25)]), SH)
	p.shade_line(Vector2(14, 11), Vector2(34, 11), 1, SH)
	p.shade_poly(PackedVector2Array([Vector2(24, 10), Vector2(35, 10), Vector2(35, 25), Vector2(24, 38)]), -1, SH)
	match index:
		0, 1, 2:
			for k in index + 1:
				var y := 25.0 - k * 6.0
				p.poly(PackedVector2Array([Vector2(16, y), Vector2(24, y + 5), Vector2(32, y), Vector2(32, y - 3), Vector2(24, y + 2), Vector2(16, y - 3)]), MARK)
		3:
			p.poly(PackedVector2Array([Vector2(24, 13), Vector2(31, 21), Vector2(24, 31), Vector2(17, 21)]), MARK)
			p.shade_poly(PackedVector2Array([Vector2(24, 13), Vector2(31, 21), Vector2(24, 21)]), 1, MARK)
		_:
			var pts := PackedVector2Array()
			for i in 10:
				var r := 9.0 if i % 2 == 0 else 4.0
				pts.append(Vector2(24, 22) + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
			p.poly(pts, MARK)
	var c := color
	return p.render({
		SH: [c.darkened(0.75), c.darkened(0.5), c.darkened(0.2), c, c.lightened(0.5)],
		TRIM: [Color("1a1624"), Color("3e4560"), Color("8a94ac"), Color("dfe6f2"), Color("ffffff")],
		MARK: [Color("6a4a10"), Color("c89020"), Color("ffe680"), Color("fffbe0"), Color("ffffff")],
		WING: [Color("3a1a5a"), Color("7a3ab0"), Color("c890ff"), Color("f0dcff")],
	}, OUTLINE)
