class_name WorldArt
extends RefCounted
## Procedural environment art at 640x360: sunset sky, 2 parallax skyline layers,
## floor/platform tiles, training dummy and spikes. Backgrounds tile horizontally (640 px).

const W := 640
const H := 360
const HORIZON := 310

const BAYER4 := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

const SKY_BANDS: Array[Color] = [
	Color("120926"), Color("1c0e36"), Color("2a1248"), Color("3e1656"), Color("561a60"),
	Color("742266"), Color("962c66"), Color("b83c60"), Color("d65452"), Color("ee7044"),
	Color("ff903c"), Color("ffb24a"), Color("ffd068"),
]


## Mission themes: 0 sunset, 1 deep-night neon, 2 red alert (cycles every 3 missions).
static func theme(t: int) -> Dictionary:
	match posmod(t, 3):
		1:
			return {
				"bands": [Color("05061a"), Color("080a28"), Color("0c1038"), Color("131650"), Color("1c1a68"), Color("2a1f7a"),
					Color("3d2088"), Color("5a2296"), Color("8a2aa0"), Color("c03aa8"), Color("e85ab0"), Color("ff80c0"), Color("ffa8d0")] as Array[Color],
				"stars": 220, "sun_c": Vector2(470, 150), "sun_r": 34.0, "gaps": false,
				"sun_cols": [Color("ffffff"), Color("e8f0ff"), Color("c8d8f8"), Color("a8c0f0"), Color("88a8e8")] as Array[Color],
				"cloud": [Color("0a0c2a"), Color("1c2060"), Color("2a5aa8"), Color("6ad8ff")],
				"body": Color("0e1230"), "body_lo": Color("0a0e26"), "rim": Color("2ad8ff"),
				"neon": [Color("ff3ad0"), Color("2affe8"), Color("a0ff4a")] as Array[Color], "win_chance": 0.34,
				"haze": Color(0.3, 0.3, 0.9, 0.22), "mid_body": Color("060a1c"), "mid_detail": Color("0e1634"),
				"mid_rim": Color("2a9ad0"), "smoke": Color(0.3, 0.35, 0.6, 0.3),
			}
		2:
			return {
				"bands": [Color("10000a"), Color("240008"), Color("3a0410"), Color("560a14"), Color("781018"), Color("a01820"),
					Color("c82a20"), Color("e84a24"), Color("ff7030"), Color("ffa040"), Color("ffd060"), Color("ffe890"), Color("fff4c0")] as Array[Color],
				"stars": 30, "sun_c": Vector2(450, 236), "sun_r": 72.0, "gaps": true,
				"sun_cols": [Color("ffe0a0"), Color("ffa050"), Color("ff6030"), Color("e03020"), Color("a01818")] as Array[Color],
				"cloud": [Color("1a0408"), Color("4a0c14"), Color("8a1818"), Color("ff5030")],
				"body": Color("2a0a18"), "body_lo": Color("1e0612"), "rim": Color("ff3a30"),
				"neon": [Color("ff3a30"), Color("ff9a2a"), Color("ffe04a")] as Array[Color], "win_chance": 0.22,
				"haze": Color(0.9, 0.2, 0.1, 0.25), "mid_body": Color("1a0408"), "mid_detail": Color("2a0a10"),
				"mid_rim": Color("ff4a20"), "smoke": Color(0.5, 0.15, 0.1, 0.32),
			}
	return {
		"bands": SKY_BANDS, "stars": 110, "sun_c": Vector2(470, 226), "sun_r": 58.0, "gaps": true,
		"sun_cols": [Color("fff6b8"), Color("ffe27a"), Color("ffc058"), Color("ff9a48"), Color("ff7040")] as Array[Color],
		"cloud": [Color("3a1250"), Color("6e2668"), Color("b8446e"), Color("ffa070")],
		"body": Color("38164a"), "body_lo": Color("2e1240"), "rim": Color("a2406c"),
		"neon": [Color("ff5fa8"), Color("5ff0ff"), Color("ffcf6a")] as Array[Color], "win_chance": 0.19,
		"haze": Color(0.85, 0.35, 0.45, 0.25), "mid_body": Color("1e0c24"), "mid_detail": Color("2c1434"),
		"mid_rim": Color("c8543c"), "smoke": Color(0.55, 0.3, 0.5, 0.3),
	}


static func _dither(x: int, y: int) -> float:
	return (BAYER4[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0


static func _band(colors: Array[Color], t: float, x: int, y: int) -> Color:
	var f := clampf(t, 0.0, 1.0) * (colors.size() - 1)
	var i := mini(int(f), colors.size() - 2)
	return colors[i + 1] if (f - i) > _dither(x, y) else colors[i]


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	if y < 0 or y >= img.get_height():
		return
	x = posmod(x, img.get_width())
	if c.a < 1.0:
		c = img.get_pixel(x, y).blend(c)
	img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_put(img, xx, yy, c)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(n, 1))
		_put(img, int(p.x), int(p.y), c)


static func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in range(int(c.y - r), int(c.y + r) + 1):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			if Vector2(x, y).distance_to(c) <= r and col.a > _dither(x, y) * 0.5:
				_put(img, x, y, col)


# --- Sky ---------------------------------------------------------------------

static func sky(theme_id := 0) -> Image:
	var th := theme(theme_id)
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, _band(th["bands"], float(y) / (HORIZON - 30), x, y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in int(th["stars"]):
		var sx := rng.randi_range(0, W - 1)
		var sy := rng.randi_range(0, 100)
		var a := rng.randf_range(0.3, 0.9) * (1.0 - sy / 120.0)
		_put(img, sx, sy, Color(1, 0.9, 1, a))
		if rng.randf() < 0.08:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_put(img, sx + d.x, sy + d.y, Color(1, 0.9, 1, a * 0.4))
	# Sun with retro scan gaps and dithered glow.
	var sun_c: Vector2 = th["sun_c"]
	var r: float = th["sun_r"]
	var sun_cols: Array[Color] = th["sun_cols"]
	for y in range(int(sun_c.y - r) - 18, int(sun_c.y + r) + 18):
		for x in range(int(sun_c.x - r) - 18, int(sun_c.x + r) + 18):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(sun_c)
			if d <= r:
				var rel := y - sun_c.y
				if rel > 0 and th["gaps"]:
					var gap := 1 + int(rel / 11.0)
					if posmod(int(rel), 10) < gap:
						continue
				_put(img, x, y, _band(sun_cols, (y - (sun_c.y - r)) / (2.0 * r), x, y))
			elif d <= r + 16.0 and (r + 16.0 - d) / 16.0 > _dither(x, y) + 0.3:
				_put(img, x, y, Color(1, 0.75, 0.4, 0.2))
	var clouds := [[50, 92, 200, 6], [340, 126, 260, 7], [150, 156, 220, 5], [430, 186, 150, 4], [0, 202, 120, 3], [560, 64, 140, 4]]
	for cl: Array in clouds:
		_cloud(img, cl[0], cl[1], cl[2], cl[3], th["cloud"])
	return img


static func _cloud(img: Image, x0: int, y0: int, length: int, thick: int, cols: Array) -> void:
	var dark: Color = cols[0]
	var mid: Color = cols[1]
	var lit: Color = cols[2]
	var rim: Color = cols[3]
	for i in length:
		var t := float(i) / length
		var h := int(round(thick * sin(t * PI) + 1.0 + 1.5 * sin(t * 23.0) * sin(t * PI)))
		h = maxi(h, 1)
		for k in h:
			var c := dark if k == h - 1 else (lit if k == 0 else mid)
			_put(img, x0 + i, y0 - k, c)
		_put(img, x0 + i, y0 + 1, rim)


# --- Far city ----------------------------------------------------------------

static func far_city(theme_id := 0) -> Image:
	var th := theme(theme_id)
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var body: Color = th["body"]
	var body_lo: Color = th["body_lo"]
	var rim: Color = th["rim"]
	var neon: Array[Color] = th["neon"]
	var x := 0
	while x < W:
		var w := rng.randi_range(24, 54)
		var h := rng.randi_range(66, 190)
		var top := HORIZON - h
		_rect(img, x, top, w - 1, h + 50, body)
		_rect(img, x, top + h / 2, w - 1, h, body_lo)
		_rect(img, x + w - 3, top, 2, h + 50, rim)  # sunlit side faces the sun (right)
		_rect(img, x, top, w - 1, 1, rim)
		# Floor ledges.
		for ly in range(top + 14, HORIZON, 22):
			_rect(img, x, ly, w - 1, 1, body_lo.darkened(0.2))
		var roof := rng.randf()
		if roof < 0.4:
			var ah := rng.randi_range(10, 30)
			_rect(img, x + w / 2, top - ah, 2, ah, body)
			_put(img, x + w / 2, top - ah - 1, Color("ff3a3a"))
			_put(img, x + w / 2 + 1, top - ah - 1, Color("ff3a3a"))
		elif roof < 0.65:
			_rect(img, x + 3, top - 6, w - 8, 6, body)
			_rect(img, x + w - 7, top - 6, 2, 6, rim)
		elif roof < 0.8:
			# Rooftop water tank.
			_rect(img, x + 5, top - 10, 9, 8, body)
			_rect(img, x + 6, top - 2, 1, 2, body)
			_rect(img, x + 12, top - 2, 1, 2, body)
		var col := neon[rng.randi_range(0, 2)]
		var lit := rng.randf_range(0.1, 0.28) * float(th["win_chance"]) / 0.19
		for wy in range(top + 6, HORIZON, 6):
			for wx in range(x + 3, x + w - 5, 4):
				if rng.randf() < lit:
					_rect(img, wx, wy, 2, 3, Color(col, 0.75))
		# Occasional neon sign.
		if rng.randf() < 0.22 and h > 90:
			var sy := top + rng.randi_range(16, 40)
			var sc := neon[rng.randi_range(0, 1)]
			_rect(img, x + 4, sy, w - 10, 9, Color("1a0a24"))
			_rect(img, x + 4, sy, w - 10, 1, sc)
			_rect(img, x + 4, sy + 8, w - 10, 1, sc)
			for k in range(x + 7, x + w - 8, 4):
				_rect(img, k, sy + 3, 2, 3, Color(sc, 0.9))
		x += w
	# Distance haze toward the horizon.
	for y in range(200, H):
		for xx in W:
			var a := clampf((y - 200) / 120.0, 0.0, 1.0) * 0.5
			if img.get_pixel(xx, y).a > 0.0 and a > _dither(xx, y) * 0.6:
				_put(img, xx, y, th["haze"])
	return img


# --- Mid industrial ----------------------------------------------------------

static func mid_industrial(theme_id := 0) -> Image:
	var th := theme(theme_id)
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var body: Color = th["mid_body"]
	var detail: Color = th["mid_detail"]
	var rim: Color = th["mid_rim"]
	# Smoke plumes first so structures sit in front.
	for s: Array in [[352, 128], [548, 150]]:
		for i in 10:
			var c := Vector2(s[0] - i * 9 - i * i * 0.8, s[1] - i * 11)
			_disc(img, c, 8.0 + i * 2.1, Color((th["smoke"] as Color).r, (th["smoke"] as Color).g, (th["smoke"] as Color).b, (th["smoke"] as Color).a - i * 0.022))
	_cooling_tower(img, 134, 92, body, rim, detail)
	# Factory with saw-tooth roof, windows and chimney.
	_rect(img, 240, 200, 148, 120, body)
	for i in 5:
		var tx := 240 + i * 29
		for k in 29:
			var hgt := int(k * 0.62)
			_rect(img, tx + k, 200 - hgt, 1, hgt, body)
			if k >= 27:
				_rect(img, tx + k, 200 - hgt, 1, hgt, rim)
		# Skylight glass on the steep face.
		_rect(img, tx + 22, 200 - 14, 4, 12, Color(1.0, 0.6, 0.35, 0.35))
		_rect(img, tx, 199, 20, 1, rim)
	for wx in range(248, 380, 12):
		_rect(img, wx, 222, 6, 10, detail)
		_rect(img, wx, 222, 6, 2, Color(1.0, 0.7, 0.35, 0.5))
	_rect(img, 340, 138, 16, 62, body)
	_rect(img, 353, 138, 3, 62, rim)
	_rect(img, 336, 133, 24, 6, body)
	for ry in range(146, 196, 10):
		_rect(img, 340, ry, 16, 1, detail)
	# Second chimney.
	_rect(img, 538, 160, 13, 150, body)
	_rect(img, 548, 160, 3, 150, rim)
	_rect(img, 535, 155, 19, 5, body)
	# Water tank on legs.
	_rect(img, 440, 170, 54, 34, body)
	_rect(img, 491, 170, 3, 34, rim)
	_rect(img, 443, 162, 48, 8, body)
	_rect(img, 443, 162, 48, 1, rim)
	for ry in [178, 190]:
		_rect(img, 440, ry, 54, 1, detail)
	for lx in [446, 465, 486]:
		_rect(img, lx, 204, 3, 106, body)
	_line(img, Vector2(446, 214), Vector2(486, 266), body)
	_line(img, Vector2(486, 214), Vector2(446, 266), body)
	_line(img, Vector2(446, 266), Vector2(486, 306), body)
	_line(img, Vector2(486, 266), Vector2(446, 306), body)
	# Ladder on the tank.
	for ly in range(164, 204, 3):
		_rect(img, 470, ly, 5, 1, detail)
	# Transmission pylons + sagging wires (tile across the seam).
	var pylons := [40, 360, 600]
	for px_: int in pylons:
		_pylon(img, px_, 82, body, rim)
	for i in pylons.size():
		var a: int = pylons[i]
		var b: int = pylons[(i + 1) % pylons.size()] + (W if i == pylons.size() - 1 else 0)
		for wire: Array in [[92, -21], [92, 21], [110, -16], [110, 16]]:
			var x0: int = a + wire[1]
			var x1: int = b + wire[1]
			for x in range(x0, x1 + 1):
				var t := float(x - x0) / (x1 - x0)
				_put(img, x, wire[0] + int(26.0 * 4.0 * t * (1.0 - t)), Color(body, 0.9))
	# Pipes along the bottom with flanges and valves.
	_rect(img, 0, 272, W, 8, body)
	_rect(img, 0, 272, W, 1, rim)
	_rect(img, 0, 279, W, 1, detail)
	for x in range(0, W, 48):
		_rect(img, x, 269, 5, 14, body)
		_rect(img, x, 269, 5, 1, rim)
	for vx in [96, 304, 520]:
		_rect(img, vx, 262, 2, 10, body)
		_rect(img, vx - 4, 260, 10, 3, body)
		_rect(img, vx - 4, 260, 10, 1, rim)
	_rect(img, 0, 283, W, 40, body)
	for x in range(0, W, 32):
		_rect(img, x, 283, 1, 40, detail)
	# Warning lights.
	for l: Vector2i in [Vector2i(40, 81), Vector2i(360, 81), Vector2i(600, 81), Vector2i(347, 132), Vector2i(544, 154)]:
		_rect(img, l.x, l.y, 2, 2, Color("ff4040"))
		_put(img, l.x - 1, l.y, Color(1, 0.25, 0.25, 0.4))
		_put(img, l.x + 2, l.y + 1, Color(1, 0.25, 0.25, 0.4))
	return img


static func _cooling_tower(img: Image, cx: int, top: int, body: Color, rim: Color, detail: Color) -> void:
	var hgt := HORIZON - top
	for y in range(top, HORIZON + 14):
		var t := float(y - top) / hgt
		var half := int(36.0 + 26.0 * pow(absf(t - 0.35) / 0.65, 1.6))
		_rect(img, cx - half, y, half * 2, 1, body)
		_rect(img, cx + half - 3, y, 3, 1, rim)
		if posmod(y - top, 18) == 0:
			_rect(img, cx - half, y, half * 2 - 3, 1, detail)
	_rect(img, cx - 40, top, 80, 1, rim)


static func _pylon(img: Image, cx: int, top: int, body: Color, rim: Color) -> void:
	var base := HORIZON
	for y in range(top, base):
		var t := float(y - top) / (base - top)
		var half := int(4 + t * 22)
		_put(img, cx - half, y, body)
		_put(img, cx - half + 1, y, body)
		_put(img, cx + half, y, body)
		_put(img, cx + half + 1, y, rim)
	var y := top + 10
	while y < base:
		var y1 := mini(y + 18, base)
		var t0 := float(y - top) / (base - top)
		var t1 := float(y1 - top) / (base - top)
		_line(img, Vector2(cx - 4 - t0 * 22, y), Vector2(cx + 4 + t1 * 22, y1), body)
		_line(img, Vector2(cx + 4 + t0 * 22, y), Vector2(cx - 4 - t1 * 22, y1), body)
		_rect(img, int(cx - 4 - t1 * 22), y1, int(8 + t1 * 44), 1, body)
		y += 18
	for arm: Array in [[top + 8, 22], [top + 26, 17]]:
		_rect(img, cx - arm[1], arm[0], arm[1] * 2 + 1, 2, body)
		_rect(img, cx - arm[1], arm[0], arm[1] * 2 + 1, 1, rim)
		for side: int in [-1, 1]:
			_rect(img, cx + side * arm[1] - 1, arm[0] + 2, 2, 5, body)  # insulators


# --- Tiles -------------------------------------------------------------------

## 32x16 steel deck plate (top of the ground) with tread pattern and rivets.
static func ground_top() -> Image:
	var img := Image.create_empty(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("596153"))
	_rect(img, 0, 0, 32, 1, Color("aeb8a0"))
	_rect(img, 0, 1, 32, 1, Color("929e88"))
	_rect(img, 0, 2, 32, 1, Color("778575"))
	_rect(img, 11, 5, 5, 1, Color("3a3440", 0.55))
	_rect(img, 12, 6, 4, 1, Color("292630", 0.7))
	_rect(img, 13, 7, 2, 1, Color("4a3c38", 0.5))
	_line(img, Vector2(20, 4), Vector2(23, 6), Color("3a443a"))
	_line(img, Vector2(21, 4), Vector2(24, 6), Color("899987"))
	for y in range(4, 12, 3):
		for x in range((y / 3) % 2 * 3, 32, 6):
			_put(img, x, y, Color("839281"))
			_put(img, x + 1, y, Color("839281"))
			_put(img, x + 1, y + 1, Color("37443c"))
	_rect(img, 31, 2, 1, 11, Color("26312b"))
	_rect(img, 0, 2, 1, 11, Color("839281"))
	for r: Vector2i in [Vector2i(3, 5), Vector2i(27, 5), Vector2i(3, 10), Vector2i(27, 10)]:
		_put(img, r.x, r.y, Color("bdc9b1"))
		_put(img, r.x + 1, r.y + 1, Color("26312b"))
	for x in 32:
		var c := Color("f0b828") if posmod(x, 8) < 4 else Color("1e1a22")
		_put(img, x, 13, c)
		_put(img, x, 14, c.darkened(0.25))
	_rect(img, 0, 15, 32, 1, Color("140e18"))
	return img


## 32x32 cracked asphalt / concrete fill under the deck.
static func ground_fill() -> Image:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color("2e2a3c"))
	_disc(img, Vector2(22, 8), 4.0, Color("15141c", 0.55))
	_disc(img, Vector2(21, 7), 2.2, Color("51463e", 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		_put(img, rng.randi_range(0, 31), rng.randi_range(0, 31), Color("3a3550") if rng.randf() < 0.6 else Color("221e2e"))
	for p in [[2, 6, 7, 9], [7, 9, 9, 15], [20, 20, 26, 22], [26, 22, 27, 27]]:
		_line(img, Vector2(p[0], p[1]), Vector2(p[2], p[3]), Color("1a1624"))
	_rect(img, 0, 0, 32, 1, Color("1a1624"))
	_line(img, Vector2(3, 26), Vector2(8, 24), Color("494252"))
	_line(img, Vector2(4, 27), Vector2(9, 25), Color("1a1624"))
	return img


## 32x12 red steel I-beam with open X truss (one-way platform).
static func girder() -> Image:
	var img := Image.create_empty(32, 12, false, Image.FORMAT_RGBA8)
	var light := Color("a7aa83")
	var base := Color("65705b")
	var shadow := Color("3e4b3d")
	var deep := Color("202b25")
	_rect(img, 0, 0, 32, 1, light)
	_rect(img, 0, 1, 32, 2, base)
	_rect(img, 0, 3, 32, 1, shadow)
	_rect(img, 0, 9, 32, 1, shadow)
	_rect(img, 0, 10, 32, 1, base)
	_rect(img, 0, 11, 32, 1, deep)
	for i in 5:
		_put(img, i * 2, 4 + i, base)
		_put(img, i * 2 + 1, 4 + i, shadow)
		_put(img, 16 - i * 2, 4 + i, base)
		_put(img, 17 - i * 2, 4 + i, shadow)
		_put(img, 16 + i * 2, 4 + i, base)
		_put(img, 17 + i * 2, 4 + i, shadow)
		_put(img, 32 - i * 2 - 1, 4 + i, base)
	_rect(img, 0, 4, 1, 5, shadow)
	_rect(img, 16, 4, 1, 5, shadow)
	for x in [4, 12, 20, 28]:
		_put(img, x, 1, Color("c0ceb5"))
		_put(img, x, 2, Color("929f88"))
		_put(img, x + 1, 9, Color("26372e"))
	return img


## 32x32 olive military crate.
static func crate() -> Image:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var light := Color("8a9c44")
	var base := Color("5e6e2e")
	var shadow := Color("3e4a1e")
	var deep := Color("1e2410")
	img.fill(base)
	_rect(img, 0, 0, 32, 1, deep)
	_rect(img, 0, 31, 32, 1, deep)
	_rect(img, 0, 0, 1, 32, deep)
	_rect(img, 31, 0, 1, 32, deep)
	_rect(img, 1, 1, 30, 3, light)
	_rect(img, 1, 28, 30, 3, shadow)
	_rect(img, 1, 1, 3, 30, light)
	_rect(img, 28, 1, 3, 30, shadow)
	_line(img, Vector2(5, 5), Vector2(26, 26), shadow)
	_line(img, Vector2(6, 5), Vector2(27, 26), light)
	_line(img, Vector2(26, 5), Vector2(5, 26), shadow)
	for c: Vector2i in [Vector2i(2, 2), Vector2i(28, 2), Vector2i(2, 28), Vector2i(28, 28)]:
		_rect(img, c.x, c.y, 2, 2, Color("c8d0a0"))
	_rect(img, 10, 13, 12, 6, Color("2a3214"))
	for x in [11, 13, 15, 17, 19]:
		_rect(img, x, 14, 1, 4, Color("e8c84a"))
	return img


## 16x16 steel spike tile.
static func spikes() -> Image:
	var p := PixelPainter.new(16, 16)
	p.poly(PackedVector2Array([Vector2(0, 16), Vector2(4, 0), Vector2(8, 16)]), 1)
	p.poly(PackedVector2Array([Vector2(8, 16), Vector2(12, 0), Vector2(16, 16)]), 1)
	p.rect(0, 13, 16, 3, 2)
	p.rect(3, 0, 2, 3, 3)
	p.rect(11, 0, 2, 3, 3)
	return p.render({
		1: [Color("3e4560"), Color("7e88a0"), Color("b8c2d6"), Color("eef2fa")],
		2: [Color("1a1624"), Color("2e2a3c"), Color("3e3a50"), Color("4e4a60")],
		3: [Color("e8303a")],
	}, Color("140e18"), false)


## 64x86 training target: post on sandbags with a round target board (painted at 4/3 scale).
static func dummy() -> Image:
	var p := PixelPainter.new(64, 86)
	p.push(Transform2D(0.0, Vector2(4.0 / 3.0, 4.0 / 3.0), 0.0, Vector2(0, 0.5)))
	var WOOD := 1
	var WOOD_D := 2
	var SAND := 3
	var RED := 4
	var WHITE := 5
	p.rect(21, 20, 6, 38, WOOD_D)
	p.shade_line(Vector2(22.5, 36), Vector2(22.5, 56), 1, WOOD_D)
	p.rect(14, 34, 20, 4, WOOD)
	p.ellipse(Vector2(24, 21), 15, 15, WOOD)
	p.ellipse(Vector2(24, 21), 12, 12, WHITE)
	p.ellipse(Vector2(24, 21), 9, 9, RED)
	p.ellipse(Vector2(24, 21), 6, 6, WHITE)
	p.ellipse(Vector2(24, 21), 3, 3, RED)
	for k in 4:
		var a := k * PI / 2.0 + PI / 4.0
		p.shade_line(Vector2(24, 21) + Vector2.from_angle(a) * 12.5, Vector2(24, 21) + Vector2.from_angle(a) * 14.5, -1, WOOD)
	for sb: Array in [[Vector2(14, 58), 9.0], [Vector2(34, 58), 9.0], [Vector2(24, 54), 9.0]]:
		p.ellipse(sb[0], sb[1], 5.0, SAND)
		p.shade_line(sb[0] + Vector2(-5, 0), sb[0] + Vector2(5, 0), -1, SAND)
	p.pop()
	return p.render({
		WOOD: [Color("4a2410"), Color("7a4220"), Color("a8663a"), Color("d08c58")],
		WOOD_D: [Color("2e160a"), Color("4e2a14"), Color("6e3e20"), Color("8e5630")],
		SAND: [Color("5a4a2a"), Color("8a7444"), Color("b89c62"), Color("dcc088")],
		RED: [Color("6a0a14"), Color("b01a24"), Color("e83a34"), Color("ff7a5a")],
		WHITE: [Color("8a8aa0"), Color("c0c0d0"), Color("eeeef6"), Color("ffffff")],
	}, Color("1a0f14"))
