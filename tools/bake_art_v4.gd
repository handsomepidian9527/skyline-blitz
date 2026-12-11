extends "res://tools/bake_art.gd"
## Bakes only the v4 assets (Firewall Trooper, Parachute Bug canopy, explosive props).
## Run:  godot --headless --path . -s tools/bake_art_v4.gd  &&  godot --headless --path . --import


func _initialize() -> void:
	var t := V4Art.trooper_animations()
	_write_sheet(OUT + "units/trooper", {&"walk": {"fps": 8.0, "loop": true, "frames": t["walk"]},
		&"guard": {"fps": 4.0, "loop": true, "frames": t["guard"]},
		&"exposed": {"fps": 12.0, "loop": true, "frames": t["exposed"]}}, V4Art.TROOPER_SIZE)
	_save(V4Art.trooper_shield(), OUT + "units/trooper_shield.png")
	_save(V4Art.para_canopy(), OUT + "units/para_canopy.png")
	_save(V4Art.hero_canopy(), OUT + "player/hero_canopy.png")
	var tower := V4Art.tower_animations()
	_write_sheet(OUT + "world/tower", {&"intact": {"fps": 3.0, "loop": true, "frames": tower["intact"]},
		&"cracked": {"fps": 6.0, "loop": true, "frames": tower["cracked"]},
		&"wreck": {"fps": 1.0, "loop": false, "frames": tower["wreck"]}}, V4Art.TOWER_SIZE)
	_save(ItemArt.glow_texture(Color(1.0, 0.28, 0.08, 0.9)), OUT + "fx/glow_orange.png")
	_write_sheet(OUT + "world/drum", {&"default": {"fps": 4.0, "loop": true, "frames": V4Art.drum_frames()}}, V4Art.DRUM_SIZE)
	_write_sheet(OUT + "world/server", {&"default": {"fps": 5.0, "loop": true, "frames": V4Art.server_frames()}}, V4Art.SERVER_SIZE)
	var tank := BossArt.tank_animations()
	_write_sheet(OUT + "units/boss_tank", {&"idle": {"fps": 3.0, "loop": true, "frames": tank["idle"]},
		&"drive": {"fps": 8.0, "loop": true, "frames": tank["drive"]},
		&"wreck": {"fps": 1.0, "loop": false, "frames": tank["wreck"]}}, BossArt.TANK_SIZE, 4)
	var carrier := BossArt.carrier_animations()
	_write_sheet(OUT + "units/boss_carrier", {&"hover": {"fps": 3.0, "loop": true, "frames": carrier["hover"]},
		&"attack": {"fps": 7.0, "loop": true, "frames": carrier["attack"]},
		&"wreck": {"fps": 1.0, "loop": false, "frames": carrier["wreck"]}}, BossArt.CARRIER_SIZE, 4)
	print("bake_art_v4: done")
	quit()
