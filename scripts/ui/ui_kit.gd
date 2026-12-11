class_name UiKit
extends RefCounted
## Shared arcade UI helpers for menus / result screens (640x360 virtual screen).

const SCREEN := Vector2(640, 360)
const STEEL_HI := Color("e2e8f2")
const STEEL := Color("8a94ac")
const STEEL_LO := Color("4a5270")
const DARK := Color("1a0f14")
const RECESS := Color("15122a")


static func label(parent: Node, text: String, style: PixelFont.Style, px: int, pos: Vector2,
		align := PixelLabel.Align.LEFT, width := 0.0) -> PixelLabel:
	var l := PixelLabel.new()
	l.text = text
	l.style = style
	l.pixel_scale = px
	l.align = align
	l.position = pos
	parent.add_child(l)
	if width > 0.0:
		l.size = Vector2(width, l.custom_minimum_size.y)
	return l


## Full-width centered label.
static func centered(parent: Node, text: String, style: PixelFont.Style, px: int, y: float) -> PixelLabel:
	return label(parent, text, style, px, Vector2(0, y), PixelLabel.Align.CENTER, SCREEN.x)


## Riveted steel frame with a dark recessed panel (Neo Geo HUD look).
static func metal_frame(ci: CanvasItem, r: Rect2, fill := RECESS) -> void:
	ci.draw_rect(r, DARK)
	var o := r.grow(-1)
	ci.draw_rect(o, STEEL)
	ci.draw_rect(Rect2(o.position, Vector2(o.size.x, 1)), STEEL_HI)
	ci.draw_rect(Rect2(o.position, Vector2(1, o.size.y)), STEEL_HI)
	ci.draw_rect(Rect2(o.position.x, o.end.y - 1, o.size.x, 1), STEEL_LO)
	ci.draw_rect(Rect2(o.end.x - 1, o.position.y, 1, o.size.y), STEEL_LO)
	var inner := r.grow(-3)
	ci.draw_rect(inner, DARK)
	ci.draw_rect(inner.grow(-1), fill)
	for c: Vector2 in [r.position + Vector2(1, 1), Vector2(r.end.x - 3, r.position.y + 1),
			Vector2(r.position.x + 1, r.end.y - 3), r.end - Vector2(3, 3)]:
		ci.draw_rect(Rect2(c, Vector2(2, 2)), STEEL_LO)
		ci.draw_rect(Rect2(c, Vector2(1, 1)), STEEL_HI)


# --- v4 "Neo-Geo x esports cyber" style -----------------------------------------------------

const PANEL_FILL := Color(0.025, 0.03, 0.075, 0.78)
const PANEL_FILL_SOLID := Color(0.03, 0.035, 0.09, 0.94)
const NEON_CYAN := Color("3ce8ff")
const NEON_GOLD := Color("ffb02a")
const NEON_RED := Color("ff3a4a")
const NEON_MAGENTA := Color("e05aff")
const NEON_GREEN := Color("6aff8a")
const TRACK := Color(0.09, 0.1, 0.18, 0.9)


## Chamfered rect outline (top-left + bottom-right corners cut by `cut` px).
static func bevel_points(r: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(r.position.x + cut, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y),
		Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + cut),
	])


## Dark semi-transparent beveled glass panel with a thin glowing neon border, a bright
## accent tab on the top edge and corner ticks.
static func bevel_panel(ci: CanvasItem, r: Rect2, accent: Color, cut := 7.0, fill := PANEL_FILL) -> void:
	var pts := bevel_points(r, cut)
	ci.draw_colored_polygon(pts, fill)
	# Soft outer glow (two faint rings), then the crisp 1 px border.
	for g: Array in [[2.0, 0.10], [1.0, 0.24]]:
		var ring := bevel_points(r.grow(g[0]), cut + g[0] * 0.4)
		ring.append(ring[0])
		ci.draw_polyline(ring, Color(accent, g[1]), 1.0)
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Color(accent, 0.9), 1.0)
	# Inner top sheen + accent tab + bottom-left tick.
	ci.draw_rect(Rect2(r.position.x + cut + 1, r.position.y + 1, r.size.x - cut - 2, 1), Color(1, 1, 1, 0.07))
	ci.draw_rect(Rect2(r.position.x + cut + 2, r.position.y - 1, minf(26.0, r.size.x * 0.3), 2), accent)
	ci.draw_rect(Rect2(r.end.x - cut - 12, r.end.y - 1, 8, 2), Color(accent, 0.7))
	ci.draw_rect(Rect2(r.position.x - 1, r.end.y - 8, 2, 6), Color(accent, 0.7))


## Slanted (parallelogram) bar segment, esports style.
static func slant_rect(ci: CanvasItem, r: Rect2, col: Color, skew := 3.0) -> void:
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x + skew, r.position.y), Vector2(r.end.x + skew, r.position.y),
		Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]), col)


## Slanted bar: track + fill (ratio 0..1) + 1 px top highlight. `ticks` draws dividers.
static func slant_bar(ci: CanvasItem, r: Rect2, ratio: float, col: Color, ticks := 0, skew := 3.0) -> void:
	slant_rect(ci, r, TRACK, skew)
	var w := floorf(r.size.x * clampf(ratio, 0.0, 1.0))
	if w > 0.0:
		slant_rect(ci, Rect2(r.position, Vector2(w, r.size.y)), col, skew)
		slant_rect(ci, Rect2(r.position, Vector2(w, 1)), col.lightened(0.55), skew * 1.0 / maxf(r.size.y, 1.0))
	for i in range(1, ticks):
		var x := r.position.x + roundf(r.size.x * i / ticks)
		ci.draw_line(Vector2(x + skew, r.position.y), Vector2(x, r.end.y), Color(0.02, 0.02, 0.05, 0.9), 1.0)


## Full-screen dim + a centered beveled dialog (pause / result screens).
static func dialog(ci: CanvasItem, r: Rect2, accent: Color, dim := 0.6) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.01, 0.01, 0.04, dim))
	bevel_panel(ci, r, accent, 10.0, PANEL_FILL_SOLID)


static var _tex_cache: Dictionary = {}


static func text_tex(text: String, style: PixelFont.Style) -> Texture2D:
	var key := "%d|%s" % [style, text]
	if not _tex_cache.has(key):
		_tex_cache[key] = ImageTexture.create_from_image(PixelFont.render(text, style))
	return _tex_cache[key]


## Draws a keyboard keycap with a legend; returns its width.
static func keycap(ci: CanvasItem, pos: Vector2, legend: String, pressed := false) -> float:
	var t := text_tex(legend, PixelFont.Style.SILVER)
	var w := maxf(t.get_width() + 8.0, 16.0)
	var y := pos.y + (2.0 if pressed else 0.0)
	ci.draw_rect(Rect2(pos.x, pos.y + 2, w, 16), DARK)
	ci.draw_rect(Rect2(pos.x + 1, pos.y + 3, w - 2, 14), STEEL_LO)
	ci.draw_rect(Rect2(pos.x, y, w, 15), DARK)
	ci.draw_rect(Rect2(pos.x + 1, y + 1, w - 2, 13), Color("3a3f58"))
	ci.draw_rect(Rect2(pos.x + 1, y + 1, w - 2, 1), STEEL)
	ci.draw_texture(t, Vector2(pos.x + roundf((w - t.get_width()) * 0.5), y + 3))
	return w
