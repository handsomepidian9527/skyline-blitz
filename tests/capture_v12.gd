extends Node
## Captures v1.2 verification screenshots into docs/screenshots/v12_*.png.
## Run: godot --path . res://tests/capture_v12.tscn

const OUT := "res://docs/screenshots/"
const MENU := preload("res://scenes/ui/main_menu.tscn")
const SELECT := preload("res://scenes/ui/char_select.tscn")
const LEVEL := preload("res://scenes/levels/game_level.tscn")
const DEMO := preload("res://scenes/levels/arcade_demo.tscn")
const CPP_WEAPON := preload("res://resources/weapons/cpp.tres")


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(OUT + name + ".png")
	img.save_png(path)
	print("SHOT OK: ", name)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _run() -> void:
	AudioManager.audio_unlocked = false
	get_window().size = Vector2i(640, 360)
	await _frames(4)

	# 1. Main Menu & modals
	Game.reset()
	var menu := MENU.instantiate()
	add_child(menu)
	await _frames(10)
	await _shot("v12_menu")
	menu.call("activate_item", &"how_to_play")
	await _frames(4)
	await _shot("v12_menu_how_to_play")
	menu.call("activate_item", &"settings")
	await _frames(4)
	await _shot("v12_menu_settings")
	menu.queue_free()
	await _frames(4)

	# 2. Char Select (2P CO-OP with shared AgentGear + CHARGE rates)
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.character_id = &"cloud"
	Game.p2_character = &"iron"
	var select := SELECT.instantiate()
	add_child(select)
	await _frames(8)
	await _shot("v12_char_select")
	select.queue_free()
	await _frames(4)

	# 3. 1P SOLO HUD stress test (7-digit score + C++ RAIL CANNON + HIT COMBO + ACT banner)
	Game.reset()
	Game.set_mode(Game.Mode.SOLO)
	Game.character_id = &"hyper"
	Game.intro_drop = false
	var lvl := LEVEL.instantiate()
	add_child(lvl)
	await _frames(6)
	var p1: Player = lvl.get_node(^"Player")
	var hud: CanvasLayer = lvl.get_node(^"HUD")
	p1.damage_immune = true
	p1.weapons.equip(CPP_WEAPON)
	Game.score = 9999999
	Game.score_multiplier = 2
	Game.score_changed.emit(Game.score, Game.total_multiplier())
	for _i in 20:
		Game.register_kill()
	hud.show_act_banner(1, "SUNSET STREET")
	await _frames(20)
	await _shot("v12_hud_solo_stress")

	# CRT ON capture
	ScreenFx.toggle_crt()
	await _frames(4)
	await _shot("v12_crt_on")
	ScreenFx.toggle_crt()
	lvl.queue_free()
	await _frames(5)

	# 4. 2P CO-OP HUD symmetrical stress test + P2 downed
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.character_id = &"cloud"
	Game.p2_character = &"iron"
	Game.intro_drop = false
	lvl = LEVEL.instantiate()
	add_child(lvl)
	await _frames(6)
	p1 = lvl.get_node(^"Player")
	var p2: Player = lvl.get_node(^"Player2")
	hud = lvl.get_node(^"HUD")
	p1.damage_immune = true
	p2.damage_immune = true
	p1.weapons.equip(CPP_WEAPON)
	p2.weapons.equip(CPP_WEAPON)
	Game.score = 1234567
	Game.score_changed.emit(Game.score, Game.total_multiplier())
	p2.downed = true
	p2.downed_changed.emit(true)
	await _frames(6)
	await _shot("v12_hud_coop_stress")
	lvl.queue_free()
	await _frames(5)

	# 5. ARCADE DEMO segments (Py-Slug, Burnout Zombie, BossMech Overheat)
	Game.reset()
	Game.demo_mode = true
	Game.demo_attract = false
	var demo := DEMO.instantiate() as ArcadeDemo
	add_child(demo)
	await _frames(6)
	demo.seek_time(31.0)
	await _frames(10)
	await _shot("v12_demo_pyslug")
	demo.seek_time(53.0)
	await _frames(10)
	await _shot("v12_demo_java_zombie")
	demo.seek_time(76.0)
	await _frames(20)
	await _shot("v12_boss_mech_overheat")
	demo.queue_free()
	await _frames(5)

	# 6. Mid-Bosses (Tank & Carrier)
	Game.reset()
	Game.intro_drop = false
	lvl = LEVEL.instantiate()
	add_child(lvl)
	await _frames(5)
	p1 = lvl.get_node(^"Player")
	var cam: ScrollCamera = lvl.get_node(^"Camera")
	p1.damage_immune = true
	var z2 := lvl.get_node(^"Zone2") as CombatZone
	var tank := lvl.get_node(^"Zone2/ServerTank") as BossTank
	p1.global_position = Vector2(z2.lock_center_x - 180.0, 310.0)
	cam._x = z2.lock_center_x
	cam._apply()
	tank.set_active(true)
	await _frames(35)
	await _shot("v12_boss_tank")
	var z4 := lvl.get_node(^"Zone4") as CombatZone
	var carrier := lvl.get_node(^"Zone4/CloudCarrier") as BossCarrier
	p1.global_position = Vector2(z4.lock_center_x - 160.0, 310.0)
	cam._x = z4.lock_center_x
	cam._apply()
	carrier.set_active(true)
	await _frames(35)
	await _shot("v12_boss_carrier")
	lvl.queue_free()
	await _frames(4)

	Game.reset()
	print("ALL v12 SCREENSHOTS CAPTURED")
	get_tree().quit(0)
