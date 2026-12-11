extends "res://tools/bake_art.gd"
## Bake the four boss PNGs and optional future art into exported project resources.
## Run: godot --headless --path . -s tools/bake_colab_art.gd
## Then: godot --headless --editor --path . --import
## Optional image contracts: backgrounds 640x360, server tower 64x112, tank hull 128x96.
## Backgrounds replace the sky layer; parallax city layers remain. Tower/tank PNGs are
## single static frames; existing state names, collisions and the independent turret remain.

const SOURCE := "res://docs/colab_art/"
const BOSS_OUT := "res://assets/sprites/bosses/"

func _initialize() -> void:
	var specs := {
		"boss_tank_act1.png": Vector2i(220, 120),
		"boss_carrier_act2.png": Vector2i(240, 128),
		"boss_mech_act3_p1.png": Vector2i(240, 220),
		"boss_mech_act3_p2_overheat.png": Vector2i(240, 220),
	}
	var images := {}
	for name: String in specs:
		var img := _checked_image(SOURCE + name, specs[name])
		if img == null:
			push_error("Boss art validation failed; no assets baked: " + name)
			quit(1)
			return
		images[name] = img
	# Validate optional files before writing any output.
	var optional := {
		"server_tower.png": Vector2i(64, 112), "py_slug_tank.png": Vector2i(128, 96),
		"bg_act1_sunset.png": Vector2i(640, 360), "bg_act2_night.png": Vector2i(640, 360),
		"bg_act3_red_alert.png": Vector2i(640, 360),
	}
	for name: String in optional:
		if FileAccess.file_exists(SOURCE + name):
			var img := _checked_image(SOURCE + name, optional[name])
			if img == null:
				push_error("Optional art has the wrong dimensions: " + name)
				quit(1)
				return
			images[name] = img
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BOSS_OUT))
	for name: String in specs:
		_save(images[name], BOSS_OUT + name)
	var tank: Image = images["boss_tank_act1.png"]
	var carrier: Image = images["boss_carrier_act2.png"]
	var mech: Image = images["boss_mech_act3_p1.png"]
	var hot: Image = images["boss_mech_act3_p2_overheat.png"]
	_write_sheet(BOSS_OUT + "tank", {&"idle": _anim(tank, true), &"drive": _anim(tank, true), &"wreck": _anim(_scorch(tank), false)}, tank.get_size(), 4)
	_write_sheet(BOSS_OUT + "carrier", {&"hover": _anim(carrier, true), &"attack": _anim(carrier, true), &"wreck": _anim(_scorch(carrier), false)}, carrier.get_size(), 4)
	_write_sheet(BOSS_OUT + "mech", {&"idle": _anim(mech, true), &"charge": _anim(mech, true), &"summon": _anim(mech, true),
		&"overheat_idle": _anim(hot, true), &"overheat_charge": _anim(hot, true), &"overheat_summon": _anim(hot, true),
		&"wreck": _anim(_scorch(hot), false)}, mech.get_size(), 4)
	# Rebuild only the selected shared assets, preserving all other hand-edited assets.
	var tower := V4Art.tower_animations()
	if images.has("server_tower.png"):
		var external: Image = images["server_tower.png"]
		tower = {"intact": [external, external], "cracked": [_scorch(external), _scorch(external)], "wreck": [_scorch(external)]}
	_write_sheet(OUT + "world/tower", {&"intact": {"fps": 3.0, "loop": true, "frames": tower["intact"]},
		&"cracked": {"fps": 6.0, "loop": true, "frames": tower["cracked"]}, &"wreck": {"fps": 1.0, "loop": false, "frames": tower["wreck"]}}, V4Art.TOWER_SIZE)
	var player_tank := TankArt.animations()
	if images.has("py_slug_tank.png"):
		var external: Image = images["py_slug_tank.png"]
		player_tank = {&"idle": _anim(external, true), &"move": _anim(external, true)}
	_write_sheet(OUT + "units/tank", player_tank, TankArt.SIZE, 8)
	_save(_strip(TankArt.cannon_frames()), OUT + "units/tank_cannon.png")
	_save(WorldArt.ground_top(), OUT + "world/ground_top.png")
	_save(WorldArt.girder(), OUT + "world/girder.png")
	for pair in [["bg_act1_sunset.png", "sky.png"], ["bg_act2_night.png", "sky_1.png"], ["bg_act3_red_alert.png", "sky_2.png"]]:
		if images.has(pair[0]):
			_save(images[pair[0]], BG_OUT + pair[1])
	print("Colab art baked. Reimport before running or exporting.")
	quit()

func _anim(img: Image, loop: bool) -> Dictionary:
	return {"fps": 4.0, "loop": loop, "frames": [img]}

func _checked_image(path: String, expected: Vector2i) -> Image:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(path)) != OK or img.get_size() != expected:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img

func _scorch(source: Image) -> Image:
	var img := source.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				var value := c.get_luminance()
				img.set_pixel(x, y, Color(value * 0.27 + 0.025, value * 0.23 + 0.014, value * 0.19 + 0.01, c.a))
	return img
