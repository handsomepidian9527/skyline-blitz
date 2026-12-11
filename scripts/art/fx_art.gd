class_name FxArt
extends RefCounted
## Procedural combat effects: muzzle flash, bullet, shell casing, knife slash, hit spark.

enum { RED = 1, ORANGE, YELLOW, WHITE, CYAN, BLUE, BRASS, SMOKE, SMOKE_D, MAGENTA, GREEN, LIME, SMOKE_R }

const RAMPS := {
	RED: [Color("d8341c")],
	ORANGE: [Color("ff8a1a")],
	YELLOW: [Color("ffe14a")],
	WHITE: [Color("fffbe8")],
	CYAN: [Color("8ff4ff")],
	BLUE: [Color("3a8cff")],
	BRASS: [Color("7a4a10"), Color("b8801e"), Color("f0c040"), Color("fff0a0")],
	SMOKE: [Color("5a4a5e")],
	SMOKE_D: [Color("3a2e40")],
	MAGENTA: [Color("ff4a9a")],
	GREEN: [Color("2ec46a")],
	LIME: [Color("c8ff6a")],
	SMOKE_R: [Color("221a28"), Color("40344c"), Color("665a76"), Color("968ca8"), Color("c0b8d0")],
}
const EXPLOSION_SIZE := Vector2i(112, 112)
const ARROW_SIZE := Vector2i(48, 26)

const MUZZLE_SIZE := Vector2i(40, 28)
const MUZZLE_PIVOT := Vector2(1, 14)
const SLASH_SIZE := Vector2i(96, 96)
const SPARK_SIZE := Vector2i(32, 32)
const K := 4.0 / 3.0  # scale vs. the original 480x270 design


## Big Metal Slug style starburst. Pivot on the left-center sits on the muzzle.
static func muzzle_flash() -> Array[Image]:
	var out: Array[Image] = []
	var cfg := [[1.0, 1.0], [0.85, 1.25], [0.55, 0.8]]
	for c: Array in cfg:
		var p := PixelPainter.new(MUZZLE_SIZE.x, MUZZLE_SIZE.y)
		var layers := [[RED, 1.0], [ORANGE, 0.78], [YELLOW, 0.56], [WHITE, 0.3]]
		for layer: Array in layers:
			var s: float = c[0] * layer[1]
			var spike: float = c[1]
			p.push(Transform2D(0.0, MUZZLE_PIVOT) * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO))
			p.ellipse(Vector2(10, 0), 10, 9, layer[0])
			p.poly(PackedVector2Array([Vector2(4, -5), Vector2(38 * spike, 0), Vector2(4, 5)]), layer[0])
			p.poly(PackedVector2Array([Vector2(6, -2), Vector2(18 * spike, -13), Vector2(16, -2)]), layer[0])
			p.poly(PackedVector2Array([Vector2(6, 2), Vector2(18 * spike, 13), Vector2(16, 2)]), layer[0])
			p.pop()
		out.append(p.render(RAMPS, Color("6a1406")))
	return out


static func bullet() -> Image:
	var p := PixelPainter.new(14, 6)
	p.rect(0, 2, 6, 2, ORANGE)
	p.ellipse(Vector2(8.5, 3), 4.5, 2.2, YELLOW)
	p.ellipse(Vector2(9.5, 3), 2.5, 1.2, WHITE)
	return p.render(RAMPS, Color("8a2a08"))


static func cpp_bolt() -> Image:
	var p := PixelPainter.new(72, 18)
	p.poly(PackedVector2Array([Vector2(1, 9), Vector2(23, 4), Vector2(62, 4), Vector2(71, 9), Vector2(62, 14), Vector2(23, 14)]), BLUE)
	p.poly(PackedVector2Array([Vector2(8, 9), Vector2(25, 6), Vector2(61, 6), Vector2(68, 9), Vector2(61, 12), Vector2(25, 12)]), CYAN)
	p.rect(23, 8, 40, 2, WHITE)
	p.line(Vector2(5, 3), Vector2(14, 6), CYAN, 1)
	p.line(Vector2(14, 6), Vector2(19, 2), CYAN, 1)
	p.line(Vector2(3, 15), Vector2(12, 12), BLUE, 1)
	p.line(Vector2(12, 12), Vector2(18, 16), CYAN, 1)
	return p.render(RAMPS, Color(0, 0, 0, 0), false)


## 4 rotation frames of a 6x6 shell casing.
static func shell() -> Array[Image]:
	var out: Array[Image] = []
	for a in [0.0, PI / 4.0, PI / 2.0, PI * 0.75]:
		var p := PixelPainter.new(6, 6)
		p.push(Transform2D(a, Vector2(3, 3)))
		p.rect(-2, -1, 4, 2, BRASS)
		p.pop()
		out.append(p.render(RAMPS, Color("3a2208")))
	return out


## Crescent knife slash, sweeping from top to bottom. Centered on the sprite center.
static func slash() -> Array[Image]:
	var out: Array[Image] = []
	# [start angle, end angle, thickness, color layers]
	var cfg := [
		[-1.9, -0.6, 9.0, [WHITE, CYAN]],
		[-1.7, 0.9, 13.0, [WHITE, CYAN, BLUE]],
		[-0.6, 1.3, 9.0, [CYAN, BLUE]],
		[0.4, 1.4, 5.0, [BLUE]],
	]
	var c := Vector2(SLASH_SIZE) * 0.5 + Vector2(-19, 0)
	for f: Array in cfg:
		var p := PixelPainter.new(SLASH_SIZE.x, SLASH_SIZE.y)
		var layers: Array = f[3]
		for i in layers.size():
			var thick: float = f[2] * (1.0 - float(i) / layers.size())
			var a0: float = f[0]
			var a1: float = f[1]
			var mat: int = layers[layers.size() - 1 - i]
			p.fill(Rect2(Vector2.ZERO, Vector2(SLASH_SIZE)), mat, func(l: Vector2) -> bool:
				var d := l - c
				var ang := d.angle()
				if ang < a0 or ang > a1:
					return false
				var t := (ang - a0) / (a1 - a0)
				var r := d.length()
				var outer := 43.0
				var w := thick * sin(t * PI)
				return r <= outer and r >= outer - w)
		out.append(p.render(RAMPS, Color(0, 0, 0, 0), false))
	return out


static func hit_spark() -> Array[Image]:
	var out: Array[Image] = []
	var c := Vector2(SPARK_SIZE) * 0.5
	var cfg := [[4.0, 8.0, WHITE], [5.0, 13.0, YELLOW], [2.5, 14.5, ORANGE], [0.0, 14.5, RED]]
	for f: Array in cfg:
		var p := PixelPainter.new(SPARK_SIZE.x, SPARK_SIZE.y)
		var core: float = f[0]
		var ray: float = f[1]
		var mat: int = f[2]
		for i in 4:
			var dir := Vector2.from_angle(i * PI / 2.0 + PI / 4.0 * float(out.size() % 2))
			var start := core * 0.5 if out.size() < 2 else ray * 0.55
			p.capsule(c + dir * start, c + dir * ray, 1.1, mat)
		if core > 0.0:
			p.ellipse(c, core, core, mat)
			p.ellipse(c, core * 0.5, core * 0.5, WHITE)
		out.append(p.render(RAMPS, Color(0, 0, 0, 0), false))
	return out


## 9-frame fireball: white flash -> yellow/orange ball -> red licks -> drifting smoke.
static func explosion() -> Array[Image]:
	var out: Array[Image] = []
	var c := Vector2(EXPLOSION_SIZE) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var lobes: Array[Vector2] = []
	for i in 7:
		lobes.append(Vector2.from_angle(TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)) * rng.randf_range(0.45, 0.8))
	var cfg := [
		[14.0, [WHITE, WHITE, YELLOW]], [26.0, [ORANGE, YELLOW, WHITE]], [36.0, [RED, ORANGE, YELLOW]],
		[42.0, [RED, ORANGE, YELLOW]], [46.0, [SMOKE_D, RED, ORANGE]], [48.0, [SMOKE_D, SMOKE, RED]],
		[49.0, [SMOKE_D, SMOKE, SMOKE]], [46.0, [SMOKE_D, SMOKE]], [40.0, [SMOKE_D]],
	]
	for f in cfg.size():
		var r: float = cfg[f][0]
		var layers: Array = cfg[f][1]
		var p := PixelPainter.new(EXPLOSION_SIZE.x, EXPLOSION_SIZE.y)
		var rise := Vector2(0, -f * 2.2)
		for li in layers.size():
			var k := 1.0 - li * 0.28
			var lr := r * k
			p.ellipse(c + rise, lr * 0.62, lr * 0.62, layers[li])
			for lobe in lobes:
				p.ellipse(c + rise + lobe * lr * 0.6, lr * 0.42, lr * 0.42, layers[li])
		if f >= 2 and f <= 6:
			for i in 7:
				var angle := TAU * float(i) / 7.0 + f * 0.36
				var dir := Vector2.from_angle(angle)
				var tangent := dir.orthogonal()
				var shard := c + rise + dir * (r * 0.88)
				p.poly(PackedVector2Array([
					shard - dir * 2.0 - tangent * 1.2,
					shard + dir * 5.0,
					shard - dir * 1.0 + tangent * 1.8,
				]), BRASS)
		if f >= 6:
			for i in 10:
				p.ellipse(c + rise + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r)) * 0.7, rng.randf_range(2, 5), rng.randf_range(2, 5), 0)
		out.append(p.render(RAMPS, Color("2a0c08") if f < 5 else Color(0, 0, 0, 0), f < 5))
	return out


## Slow red 999ms orb fired by enemies - big and glowing so it can be read and dodged.
static func enemy_bullet() -> Image:
	var p := PixelPainter.new(20, 20)
	p.ellipse(Vector2(10, 10), 9.0, 9.0, RED)
	p.ellipse(Vector2(10, 10), 6.6, 6.6, MAGENTA)
	p.ellipse(Vector2(10, 10), 3.8, 3.8, ORANGE)
	p.ellipse(Vector2(8.6, 8.4), 2.0, 2.0, WHITE)
	return p.render(RAMPS, Color("3a0610"))


## 7 frames of a thick smoke puff that grows, rises and erodes away (48x48).
static func smoke_puff() -> Array[Image]:
	var out: Array[Image] = []
	var c := Vector2(24, 26)
	var lobes: Array[Vector2] = [Vector2(-8, 2), Vector2(7, -1), Vector2(0, -8), Vector2(-3, 7), Vector2(9, 6)]
	for f in 7:
		var p := PixelPainter.new(48, 48)
		var k := 0.5 + f * 0.09
		var rise := Vector2(0, -f * 1.6)
		p.ellipse(c + rise, 10.0 * k, 9.0 * k, SMOKE_R)
		for l in lobes:
			p.ellipse(c + rise + l * k, 7.0 * k, 6.5 * k, SMOKE_R)
		var img := p.render(RAMPS, Color("1a1420"))
		if f >= 3:
			var cut := (f - 2) * 0.17
			for y in 48:
				for x in 48:
					if img.get_pixel(x, y).a > 0.0 and WorldArt._dither(x, y) < cut:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
		out.append(img)
	return out


## NEST shell: chunky green orb with a ring (splits into 5 pellets).
static func nest_shell() -> Image:
	var p := PixelPainter.new(20, 14)
	p.rect(0, 5, 7, 4, ORANGE)
	p.ellipse(Vector2(12, 7), 7, 6, GREEN)
	p.ellipse(Vector2(12, 7), 4.5, 4, LIME)
	p.ellipse(Vector2(13, 6), 2, 2, WHITE)
	return p.render(RAMPS, Color("0a2a14"))


static func nest_pellet() -> Image:
	var p := PixelPainter.new(10, 8)
	p.ellipse(Vector2(5, 4), 4, 3, GREEN)
	p.ellipse(Vector2(5.5, 3.5), 2, 1.5, LIME)
	return p.render(RAMPS, Color("0a2a14"))


## FTJ! flame arrow pointing right, 3 flicker frames.
static func flame_arrow() -> Array[Image]:
	var out: Array[Image] = []
	for f in 3:
		var p := PixelPainter.new(ARROW_SIZE.x, ARROW_SIZE.y)
		var flick: float = [0.0, 2.5, 1.0][f]
		var layers := [[RED, 1.0], [ORANGE, 0.72], [YELLOW, 0.45], [WHITE, 0.2]]
		for layer: Array in layers:
			var k: float = layer[1]
			var m: int = layer[0]
			# Arrow head.
			p.poly(PackedVector2Array([Vector2(28, 13 - 11 * k), Vector2(46, 13), Vector2(28, 13 + 11 * k)]), m)
			# Shaft.
			p.rect(14 - 6 * k, 13 - 4.5 * k, 16 + 6 * k, 9 * k, m)
			# Flickering flame tail.
			p.poly(PackedVector2Array([Vector2(16, 13 - 5 * k), Vector2(1 + flick, 6 + flick * 0.6), Vector2(7, 13), Vector2(0 + flick, 21 - flick * 0.4), Vector2(16, 13 + 5 * k)]), m)
		out.append(p.render(RAMPS, Color("5a1006")))
	return out
