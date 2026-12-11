class_name PixelPainter
extends RefCounted
## Paints shapes into a material-ID grid, then renders it to an Image with
## Neo Geo style auto shading (light from top-left), cast shadows from overlapping
## parts, hand-placed shade strokes (folds / highlights) and a dark outer outline.
##
## Shapes are defined in local space and filled by inverse-mapping each canvas
## pixel through the current transform, so rotated / scaled parts stay pixel-clean.
##
## Ramps: Dictionary[int material -> Array[Color]].
##   4-5 colors = [deep, shadow, base, light, (specular)] (auto shaded)
##   1 color    = flat (eyes, glow cores, stencils)
##
## Shade strokes (shade_* methods) add an offset to the ramp index of already painted
## pixels: -1 for folds/creases, +1 for highlights. Painting over a pixel resets its shade.

var width: int
var height: int
var mats := PackedInt32Array()
var order := PackedInt32Array()
var shades := PackedInt32Array()
var xform := Transform2D.IDENTITY
var cast_shadows := true
var _stack: Array[Transform2D] = []
var _draw_index := 0


func _init(w: int, h: int) -> void:
	width = w
	height = h
	mats.resize(w * h)
	order.resize(w * h)
	shades.resize(w * h)
	mats.fill(0)
	order.fill(0)
	shades.fill(0)


func push(t: Transform2D) -> void:
	_stack.append(xform)
	xform = xform * t


func pop() -> void:
	xform = _stack.pop_back()


## Size of one canvas pixel in current local units (for crisp 1 px strokes under scaling).
func px_size() -> float:
	return 1.0 / xform.get_scale().x


func get_mat(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return 0
	return mats[y * width + x]


# --- Shapes -------------------------------------------------------------------

static func _in_rect(x: float, y: float, w: float, h: float) -> Callable:
	return func(l: Vector2) -> bool: return l.x >= x and l.x < x + w and l.y >= y and l.y < y + h


static func _in_ellipse(c: Vector2, rx: float, ry: float) -> Callable:
	return func(l: Vector2) -> bool: return ((l - c) / Vector2(rx, ry)).length_squared() <= 1.0


static func _in_capsule(a: Vector2, b: Vector2, r: float) -> Callable:
	return func(l: Vector2) -> bool:
		return Geometry2D.get_closest_point_to_segment(l, a, b).distance_squared_to(l) <= r * r


static func _in_poly(points: PackedVector2Array) -> Callable:
	return func(l: Vector2) -> bool: return Geometry2D.is_point_in_polygon(l, points)


static func _poly_box(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box


func rect(x: float, y: float, w: float, h: float, mat: int) -> void:
	fill(Rect2(x, y, w, h), mat, _in_rect(x, y, w, h))


func ellipse(c: Vector2, rx: float, ry: float, mat: int) -> void:
	fill(Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0), mat, _in_ellipse(c, rx, ry))


func capsule(a: Vector2, b: Vector2, r: float, mat: int) -> void:
	fill(Rect2(a, Vector2.ZERO).expand(b).grow(r), mat, _in_capsule(a, b, r))


func poly(points: PackedVector2Array, mat: int) -> void:
	fill(_poly_box(points), mat, _in_poly(points))


## Ring segment (arc) centered on c, angles in radians.
func arc(c: Vector2, radius: float, thickness: float, a0: float, a1: float, mat: int) -> void:
	fill(Rect2(c - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), mat, func(l: Vector2) -> bool:
		var d := l - c
		var ang := d.angle()
		var r := d.length()
		return ang >= a0 and ang <= a1 and r <= radius and r >= radius - thickness)


func px(x: int, y: int, mat: int) -> void:
	rect(x, y, 1, 1, mat)


# --- Shade strokes ------------------------------------------------------------

func shade_rect(x: float, y: float, w: float, h: float, delta: int, only_mat := -1) -> void:
	shade_fill(Rect2(x, y, w, h), delta, _in_rect(x, y, w, h), only_mat)


func shade_ellipse(c: Vector2, rx: float, ry: float, delta: int, only_mat := -1) -> void:
	shade_fill(Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0), delta, _in_ellipse(c, rx, ry), only_mat)


## 1 px wide line in canvas space (width_px canvas pixels), regardless of local scale.
func shade_line(a: Vector2, b: Vector2, delta: int, only_mat := -1, width_px := 1.0) -> void:
	var r := px_size() * width_px * 0.5
	shade_fill(Rect2(a, Vector2.ZERO).expand(b).grow(r), delta, _in_capsule(a, b, r), only_mat)


func shade_poly(points: PackedVector2Array, delta: int, only_mat := -1) -> void:
	shade_fill(_poly_box(points), delta, _in_poly(points), only_mat)


## Crisp canvas-pixel line of a material (antennas, laces, thin straps).
func line(a: Vector2, b: Vector2, mat: int, width_px := 1.0) -> void:
	var r := px_size() * width_px * 0.5
	fill(Rect2(a, Vector2.ZERO).expand(b).grow(r), mat, _in_capsule(a, b, r))


# --- Raster core --------------------------------------------------------------

func _canvas_bounds(local_box: Rect2) -> Rect2i:
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for c: Vector2 in [local_box.position, Vector2(local_box.end.x, local_box.position.y),
			local_box.end, Vector2(local_box.position.x, local_box.end.y)]:
		var q: Vector2 = xform * c
		mn = mn.min(q)
		mx = mx.max(q)
	var x0 := maxi(int(floor(mn.x)) - 1, 0)
	var y0 := maxi(int(floor(mn.y)) - 1, 0)
	var x1 := mini(int(ceil(mx.x)) + 1, width - 1)
	var y1 := mini(int(ceil(mx.y)) + 1, height - 1)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Generic fill: bbox in local space, inside(local_point) -> bool.
func fill(local_box: Rect2, mat: int, inside: Callable) -> void:
	_draw_index += 1
	var inv := xform.affine_inverse()
	var b := _canvas_bounds(local_box)
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			if inside.call(inv * Vector2(x + 0.5, y + 0.5)):
				var i := y * width + x
				mats[i] = mat
				order[i] = _draw_index if mat != 0 else 0
				shades[i] = 0


func shade_fill(local_box: Rect2, delta: int, inside: Callable, only_mat := -1) -> void:
	var inv := xform.affine_inverse()
	var b := _canvas_bounds(local_box)
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			var i := y * width + x
			if mats[i] == 0 or (only_mat >= 0 and mats[i] != only_mat):
				continue
			if inside.call(inv * Vector2(x + 0.5, y + 0.5)):
				shades[i] += delta


# --- Rendering ----------------------------------------------------------------

func render(ramps: Dictionary, outline: Color = Color("1a0f14"), use_outline := true) -> Image:
	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var i := y * width + x
			var m := mats[i]
			if m == 0:
				continue
			var ramp: Array = ramps.get(m, [Color.MAGENTA])
			if ramp.size() == 1:
				img.set_pixel(x, y, ramp[0])
				continue
			var up := get_mat(x, y - 1)
			var left := get_mat(x - 1, y)
			var down := get_mat(x, y + 1)
			var down2 := get_mat(x, y + 2)
			var right := get_mat(x + 1, y)
			var idx := 2
			if down != m:
				# Contact with another opaque part reads as a dark inner line.
				idx = 0 if (down != 0 or right != m) else 1
			elif right != m or down2 != m:
				idx = 1
			elif up != m or left != m:
				idx = 3
			if cast_shadows and idx > 1 and _shadowed(x, y, m, order[i]):
				idx = 1
			idx = clampi(idx + shades[i], 0, ramp.size() - 1)
			img.set_pixel(x, y, ramp[idx])
	if use_outline:
		var src := img.duplicate() as Image
		for y in height:
			for x in width:
				if src.get_pixel(x, y).a > 0.0:
					continue
				if _opaque(src, x + 1, y) or _opaque(src, x - 1, y) or _opaque(src, x, y + 1) or _opaque(src, x, y - 1):
					img.set_pixel(x, y, outline)
	return img


## A pixel is in cast shadow when a different part painted later (in front) sits just above-left.
func _shadowed(x: int, y: int, m: int, o: int) -> bool:
	for d: Vector2i in [Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, -1)]:
		var q := Vector2i(x, y) + d
		if q.x < 0 or q.y < 0:
			continue
		var j := q.y * width + q.x
		if mats[j] != 0 and mats[j] != m and order[j] > o:
			return true
	return false


func _opaque(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height and img.get_pixel(x, y).a > 0.0


# --- Helpers ------------------------------------------------------------------

## Two-bone IK. bend = +1 / -1 picks which side the joint goes.
static func ik(a: Vector2, b: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := clampf(a.distance_to(b), 0.01, l1 + l2 - 0.01)
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	return a + (b - a).normalized().rotated(acos(cos_a) * bend) * l1
