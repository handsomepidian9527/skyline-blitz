extends SceneTree
## Renders all procedural placeholder art to PNG + SpriteFrames .tres.
## Run:  godot --headless --path . -s tools/bake_art.gd  &&  godot --headless --path . --import
##
## Output is regular art assets: edit the PNGs in Aseprite / replace them with final art.
## Re-running this script overwrites them, so stop running it once you hand-edit.

const OUT := "res://assets/sprites/"
const BG_OUT := "res://assets/backgrounds/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "player"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "fx"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "world"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "items"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "units"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BG_OUT))
	var t0 := Time.get_ticks_msec()

	# Hero: one sheet per gun kind, plain + JVM armor. Frames packed 8 per row (web VRAM).
	for kind in HeroArt.KINDS:
		for armored in [false, true]:
			var anims := HeroArt.build_animations(kind, armored)
			_write_sheet(OUT + "player/" + HeroArt.sheet_name(kind, armored), anims, HeroArt.FRAME, 8)
	for old in ["hero_sheet.png", "hero_sheet.png.import", "hero_frames.tres"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + "player/" + old))

	# FX
	_write_sheet(OUT + "fx/muzzle_flash", {&"default": {"fps": 30.0, "loop": false, "frames": FxArt.muzzle_flash()}}, FxArt.MUZZLE_SIZE)
	_write_sheet(OUT + "fx/slash", {&"default": {"fps": 22.0, "loop": false, "frames": FxArt.slash()}}, FxArt.SLASH_SIZE)
	_write_sheet(OUT + "fx/hit_spark", {&"default": {"fps": 24.0, "loop": false, "frames": FxArt.hit_spark()}}, FxArt.SPARK_SIZE)
	_write_sheet(OUT + "fx/explosion", {&"default": {"fps": 20.0, "loop": false, "frames": FxArt.explosion()}}, FxArt.EXPLOSION_SIZE)
	_write_sheet(OUT + "fx/flame_arrow", {&"default": {"fps": 12.0, "loop": true, "frames": FxArt.flame_arrow()}}, FxArt.ARROW_SIZE)
	_save(FxArt.enemy_bullet(), OUT + "fx/enemy_bullet.png")
	_write_sheet(OUT + "fx/smoke", {&"default": {"fps": 12.0, "loop": false, "frames": FxArt.smoke_puff()}}, Vector2i(48, 48))
	_save(FxArt.nest_shell(), OUT + "fx/nest_shell.png")
	_save(FxArt.nest_pellet(), OUT + "fx/nest_pellet.png")
	_save(FxArt.bullet(), OUT + "fx/bullet.png")
	_save(FxArt.cpp_bolt(), OUT + "fx/cpp_bolt.png")
	_save(_strip(FxArt.shell()), OUT + "fx/shell.png")

	# Units: AI drone, Bug crawler, 999ms turret, Legacy Code Mech.
	_write_sheet(OUT + "units/drone", {&"default": {"fps": 14.0, "loop": true, "frames": UnitArt.drone_frames()}}, UnitArt.DRONE_SIZE)
	var bug := UnitArt.bug_animations()
	_write_sheet(OUT + "units/bug", {&"walk": {"fps": 10.0, "loop": true, "frames": bug["walk"]},
		&"charge": {"fps": 16.0, "loop": true, "frames": bug["charge"]}}, UnitArt.BUG_SIZE)
	_write_sheet(OUT + "units/turret", {&"default": {"fps": 3.0, "loop": true, "frames": [UnitArt.turret_base(true), UnitArt.turret_base(false)]}}, UnitArt.TURRET_SIZE)
	_save(_strip(UnitArt.turret_barrels()), OUT + "units/turret_barrel.png")
	var boss := UnitArt.boss_animations()
	_write_sheet(OUT + "units/boss", {&"idle": {"fps": 3.0, "loop": true, "frames": boss["idle"]},
		&"charge": {"fps": 10.0, "loop": true, "frames": boss["charge"]},
		&"summon": {"fps": 4.0, "loop": true, "frames": boss["summon"]},
		&"overheat_idle": {"fps": 3.0, "loop": true, "frames": boss["overheat_idle"]},
		&"overheat_charge": {"fps": 10.0, "loop": true, "frames": boss["overheat_charge"]},
		&"overheat_summon": {"fps": 4.0, "loop": true, "frames": boss["overheat_summon"]},
		&"wreck": {"fps": 1.0, "loop": false, "frames": boss["wreck"]}}, BossArt.MECH_SIZE, 4)

	# Py-Slug tank + POW engineer.
	_write_sheet(OUT + "units/tank", TankArt.animations(), TankArt.SIZE, 8)
	_write_sheet(OUT + "units/pow", PowArt.animations(), PowArt.SIZE, 8)
	_save(_strip(TankArt.cannon_frames()), OUT + "units/tank_cannon.png")
	_write_sheet(OUT + "units/fog_monster", FogArt.animations(), FogArt.SIZE)
	_save(FogArt.toxic_blob(), OUT + "fx/toxic_blob.png")

	# Items: HUD icons, pickup boxes, supply crate.
	for id: StringName in ItemArt.POWERUP_COLORS:
		_save(ItemArt.icon(id), OUT + "items/icon_%s.png" % id)
		_save(ItemArt.pickup_box(ItemArt.icon(id, 20), ItemArt.POWERUP_COLORS[id]), OUT + "items/pickup_%s.png" % id)
	var letters := {&"for": ["F", PixelFont.Style.GOLD, Color("ffd23a")], &"nest": ["N", PixelFont.Style.GOLD, Color("5cf28a")],
		&"while": ["W", PixelFont.Style.CYAN, Color("d070ff")], &"bomb": ["B", PixelFont.Style.RED, Color("ff6a50")]}
	for id: StringName in letters:
		var l: Array = letters[id]
		_save(ItemArt.pickup_box(ItemArt.letter(l[0], l[1]), l[2]), OUT + "items/pickup_%s.png" % id)
	_save(ItemArt.supply_crate(), OUT + "items/supply_crate.png")
	_save(ItemArt.grenade(), OUT + "items/grenade.png")
	_save(ItemArt.scrap(), OUT + "items/scrap.png")
	_save(ItemArt.glow_texture(Color(0.3, 0.95, 1.0, 0.9)), OUT + "fx/glow_cyan.png")
	_save(ItemArt.glow_texture(Color(1.0, 1.0, 1.0, 0.9)), OUT + "fx/glow_white.png")
	_save(ItemArt.glow_texture(Color(1.0, 0.28, 0.08, 0.9)), OUT + "fx/glow_orange.png")
	for id: StringName in [&"energy", &"coffee", &"donut", &"duck", &"snack"]:
		_save(ItemArt.item_icon(id), OUT + "items/item_%s.png" % id)
	_save(ItemArt.pickup_box(ItemArt.item_icon(&"energy", 20), Color("5aa0f0")), OUT + "items/pickup_energy.png")
	_save(ItemArt.pickup_box(ItemArt.item_icon(&"pto", 20), Color("3ad880")), OUT + "items/pickup_pto.png")
	_save(ItemArt.pickup_box(ItemArt.icon(&"cpp", 20), Color("35aaff")), OUT + "items/pickup_cpp.png")
	_save(ItemArt.pickup_box(ItemArt.icon(&"revert", 20), Color("ff3f58")), OUT + "items/pickup_revert.png")
	_save(_strip(ItemArt.debris()), OUT + "items/debris.png")

	# World
	_save(WorldArt.ground_top(), OUT + "world/ground_top.png")
	_save(WorldArt.ground_fill(), OUT + "world/ground_fill.png")
	_save(WorldArt.girder(), OUT + "world/girder.png")
	_save(WorldArt.crate(), OUT + "world/crate.png")
	_save(WorldArt.spikes(), OUT + "world/spikes.png")
	_save(WorldArt.dummy(), OUT + "world/dummy.png")
	for t in 3:
		var sfx := "" if t == 0 else "_%d" % t
		_save(WorldArt.sky(t), BG_OUT + "sky%s.png" % sfx)
		_save(WorldArt.far_city(t), BG_OUT + "far_city%s.png" % sfx)
		_save(WorldArt.mid_industrial(t), BG_OUT + "mid_industrial%s.png" % sfx)

	print("bake_art: done in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _save(img: Image, path: String) -> void:
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("  %s %s" % ["wrote" if err == OK else "FAILED", path])


func _strip(frames: Array[Image]) -> Image:
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var img := Image.create_empty(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		img.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	return img


## Writes <base>_sheet.png and <base>_frames.tres.
## packed_cols = 0: one animation per row. > 0: all frames in order, packed_cols per row.
func _write_sheet(base: String, anims: Dictionary, frame: Vector2i, packed_cols := 0) -> void:
	var cols := 1
	var total := 0
	for a: StringName in anims:
		cols = maxi(cols, (anims[a]["frames"] as Array).size())
		total += (anims[a]["frames"] as Array).size()
	var rows := anims.size()
	if packed_cols > 0:
		cols = packed_cols
		rows = ceili(float(total) / cols)
	var sheet := Image.create_empty(cols * frame.x, rows * frame.y, false, Image.FORMAT_RGBA8)
	var cell := 0
	var sub := ""
	var anim_text: Array[String] = []
	var sub_id := 0
	var row := 0
	for a: StringName in anims:
		var frames: Array = anims[a]["frames"]
		var frame_refs: Array[String] = []
		for i in frames.size():
			var cx := i if packed_cols == 0 else cell % cols
			var cy := row if packed_cols == 0 else cell / cols
			cell += 1
			sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frame), Vector2i(cx * frame.x, cy * frame.y))
			sub += '[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("1_sheet")\nregion = Rect2(%d, %d, %d, %d)\n\n' % [
				sub_id, cx * frame.x, cy * frame.y, frame.x, frame.y]
			frame_refs.append('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % sub_id)
			sub_id += 1
		anim_text.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}' % [
			", ".join(frame_refs), "true" if anims[a]["loop"] else "false", a, anims[a]["fps"]])
		row += 1
	var png_path := base + "_sheet.png"
	_save(sheet, png_path)
	var tres := '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (sub_id + 2)
	tres += '[ext_resource type="Texture2D" path="%s" id="1_sheet"]\n\n' % png_path
	tres += sub
	tres += "[resource]\nanimations = [%s]\n" % ", ".join(anim_text)
	var f := FileAccess.open(base + "_frames.tres", FileAccess.WRITE)
	f.store_string(tres)
	f.close()
	print("  wrote %s_frames.tres" % base)
