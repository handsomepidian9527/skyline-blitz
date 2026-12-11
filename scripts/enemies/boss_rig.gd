class_name BossRig
extends Node2D
## 2D cut-out rig for the single-image boss artwork.
##
## The boss keeps its AnimatedSprite2D ("Sprite") as the source of truth for the current
## state art (idle / charge / overheat / wreck ...), but it is hidden. Every frame the rig crops
## the current frame texture into parts (AtlasTexture regions, no new image files) and shows
## each part on its own pivot node, so the boss script can bob, sway, tilt and recoil the
## pieces independently. The parts share the source sprite's hit-flash material.
##
## Coordinates: crops are in image pixels of one frame; pivots and offsets are in boss-local
## space (same space as the source sprite's parent).
##
## An `overlay` Node2D drawn above the parts hosts the boss' procedural FX (glows, beams,
## flames, tread teeth) through the `draw_overlay` callable.

const TELEPORT_PX := 30.0

var source: AnimatedSprite2D
var overlay: Node2D
var draw_overlay := Callable()
## name -> {"pivot": Node2D, "sprite": Sprite2D, "crop": Rect2}
var parts: Dictionary = {}
var _key := ""
var _tex_cache: Dictionary = {}


## defs: Array of {"name": StringName, "crop": Rect2 (image px), "pivot": Vector2 (boss-local)}.
## Parts are drawn in array order (later = in front).
func setup(src: AnimatedSprite2D, defs: Array) -> void:
	source = src
	name = "Rig"
	position = Vector2.ZERO
	z_index = 0
	for d: Dictionary in defs:
		var pivot := Node2D.new()
		pivot.name = String(d["name"])
		pivot.position = d["pivot"]
		add_child(pivot)
		var s := Sprite2D.new()
		s.name = "Art"
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.material = src.material
		pivot.add_child(s)
		parts[d["name"]] = {"pivot": pivot, "sprite": s, "crop": d["crop"], "home": d["pivot"]}
	overlay = Node2D.new()
	overlay.name = "Overlay"
	overlay.z_index = 2
	add_child(overlay)
	overlay.draw.connect(func() -> void:
		if draw_overlay.is_valid():
			draw_overlay.call(overlay))
	src.visible = false
	sync(true)


func pivot(part: StringName) -> Node2D:
	return parts[part]["pivot"]


## Rest position of a part's pivot (boss-local).
func home(part: StringName) -> Vector2:
	return parts[part]["home"]


## Places a part relative to its rest pivot: offset (px, rounded for crisp pixels), rotation
## (radians) and scale.
func pose(part: StringName, offset := Vector2.ZERO, rot := 0.0, scl := Vector2.ONE) -> void:
	var p: Node2D = parts[part]["pivot"]
	p.position = (home(part) + offset).round()
	p.rotation = rot
	p.scale = scl


## Image-pixel point of a part -> boss-local position, following the part's current pose.
func part_point(part: StringName, image_px: Vector2) -> Vector2:
	var p: Node2D = parts[part]["pivot"]
	var s: Sprite2D = parts[part]["sprite"]
	var crop: Rect2 = parts[part]["crop"]
	return p.transform * (s.position + image_px - crop.position)


func frame_size() -> Vector2:
	var t := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	return t.get_size() if t else Vector2.ZERO


## Re-crops the parts when the source animation / frame changed.
func sync(force := false) -> void:
	if source == null or source.sprite_frames == null:
		return
	var key := "%s:%d" % [source.animation, source.frame]
	if key == _key and not force:
		return
	_key = key
	var base := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	if base == null:
		return
	var size := base.get_size()
	for part: StringName in parts:
		var info: Dictionary = parts[part]
		var crop: Rect2 = info["crop"]
		var ck := "%s|%s" % [key, part]
		if not _tex_cache.has(ck):
			var at := AtlasTexture.new()
			if base is AtlasTexture:
				at.atlas = (base as AtlasTexture).atlas
				at.region = Rect2((base as AtlasTexture).region.position + crop.position, crop.size)
			else:
				at.atlas = base
				at.region = crop
			_tex_cache[ck] = at
		var s: Sprite2D = info["sprite"]
		s.texture = _tex_cache[ck]
		# Image top-left sits at source.position - size / 2 (source is centered).
		s.position = source.position + source.offset - size * 0.5 + crop.position - (info["home"] as Vector2)


## Per-frame x speed for motion FX; teleports (spawn / entry placement) count as standing still.
static func frame_velocity(dx: float, delta: float) -> float:
	if delta <= 0.0 or absf(dx) > TELEPORT_PX:
		return 0.0
	return dx / delta


func _process(_delta: float) -> void:
	sync()
	overlay.queue_redraw()
