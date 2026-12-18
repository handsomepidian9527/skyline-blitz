extends Node2D
## Attract / title screen (v1.1+): scrolling skyline, SKYLINE BLITZ logo, HI-SCORE,
## today's top 3, centered vertical arcade menu with pixel flame cursor, keyboard + mouse
## support (clicking blank space never starts a run), and modal sub-screens for
## HOW TO PLAY, LEADERBOARD, and SETTINGS. Idle attract demo triggers after 25 s when enabled.

const BLINK := 0.55
## TODAY'S TOP 3 box: tall enough that the 3RD row clears the bottom border.
const TOP3_BOX := Rect2(466, 112, 166, 72)
const MENU_X := 178.0
const MENU_W := 262.0
const MENU_START_Y := 112.0
const MENU_ROW_H := 28.0
const IDLE_DEMO_TIME := 25.0
## Flipped to true once v1.2 ARCADE DEMO is wired.
const DEMO_ENABLED := false
const FLAME_ARROW := preload("res://assets/sprites/fx/flame_arrow_frames.tres")

var _t := 0.0
var _idle_t := 0.0
var _started := false
var _selected := 0
var _modal: StringName = &""
var _settings_row := 0
var _items: Array[Dictionary] = []
var _item_labels: Array[PixelLabel] = []
var _press: PixelLabel
var _coin: PixelLabel
var _hi: PixelLabel
var _top_rows: Array[PixelLabel] = []
var _ui: CanvasLayer
var _panel: Control
var _modal_layer: Control
var _cursor: AnimatedSprite2D


func _ready() -> void:
	Engine.time_scale = 1.0
	Game.reset()
	add_child(MenuBackground.new())
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_panel = Control.new()
	_panel.size = UiKit.SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_ui.add_child(_panel)

	_hi = UiKit.centered(_ui, "", PixelFont.Style.GOLD, 1, 6)
	UiKit.centered(_ui, "SKYLINE BLITZ", PixelFont.Style.GOLD, 5, 24)
	UiKit.centered(_ui, "CLOUD9 X JETBRAINS  SKY'S THE LIMIT 2026", PixelFont.Style.SILVER, 1, 86)

	_build_menu_items()
	_cursor = AnimatedSprite2D.new()
	_cursor.sprite_frames = FLAME_ARROW
	_cursor.scale = Vector2(0.75, 0.75)
	_cursor.play(&"default")
	_ui.add_child(_cursor)
	_sync_cursor()

	_press = UiKit.centered(_ui, "PRESS START", PixelFont.Style.GOLD, 1, 294)
	_coin = UiKit.centered(_ui, "INSERT COIN", PixelFont.Style.RED, 1, 294)

	UiKit.label(_ui, "TODAY'S TOP 3", PixelFont.Style.CYAN, 1, Vector2(474, 120))
	for i in 3:
		_top_rows.append(UiKit.label(_ui, "", PixelFont.Style.SILVER, 1, Vector2(474, 138 + i * 14)))

	var hints := KeyHints.new()
	hints.position = Vector2(0, 334)
	hints.size = Vector2(640, 20)
	_ui.add_child(hints)

	_modal_layer = Control.new()
	_modal_layer.size = UiKit.SCREEN
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.visible = false
	_modal_layer.draw.connect(_draw_modal)
	_ui.add_child(_modal_layer)

	Leaderboard.changed.connect(_refresh_scores)
	_refresh_scores()
	AudioManager.play_bgm(&"menu")
	AudioManager.warm_up()


func _build_menu_items() -> void:
	_items = [
		{"id": &"solo", "label": "1P SOLO"},
		{"id": &"coop", "label": "2P CO-OP"},
	]
	if DEMO_ENABLED:
		_items.append({"id": &"demo", "label": "ARCADE DEMO"})
	_items.append({"id": &"how_to_play", "label": "HOW TO PLAY"})
	_items.append({"id": &"leaderboard", "label": "LEADERBOARD"})
	_items.append({"id": &"settings", "label": "SETTINGS"})
	_item_labels.clear()
	for i in _items.size():
		var r := _row_rect(i)
		var lbl := UiKit.label(_ui, _items[i]["label"], PixelFont.Style.SILVER, 2,
			Vector2(r.position.x + 28.0, r.position.y + 4.0))
		_item_labels.append(lbl)


func _row_rect(index: int) -> Rect2:
	return Rect2(MENU_X, MENU_START_Y + index * MENU_ROW_H, MENU_W, MENU_ROW_H - 4.0)


func get_menu_items() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item in _items:
		ids.append(item["id"])
	return ids


func get_selected_id() -> StringName:
	return _items[_selected]["id"] if _selected >= 0 and _selected < _items.size() else &""


func get_active_modal() -> StringName:
	return _modal


func get_item_rect(id: StringName) -> Rect2:
	for i in _items.size():
		if _items[i]["id"] == id:
			return _row_rect(i)
	return Rect2()


func _sync_cursor() -> void:
	for i in _item_labels.size():
		var on := i == _selected
		_item_labels[i].style = PixelFont.Style.GOLD if on else PixelFont.Style.SILVER
	if _cursor:
		var r := _row_rect(_selected)
		_cursor.position = Vector2(r.position.x + 12.0, r.position.y + r.size.y * 0.5)
		_cursor.visible = _modal == &""


func _refresh_scores() -> void:
	_hi.text = "HI-SCORE %07d" % Leaderboard.best_score()
	var top := Leaderboard.today_top(3)
	for i in 3:
		if i < top.size():
			_top_rows[i].text = "%s %s %6d" % [["1ST", "2ND", "3RD"][i], top[i]["name"], top[i]["score"]]
			_top_rows[i].style = PixelFont.Style.GOLD if i == 0 else PixelFont.Style.SILVER
		else:
			_top_rows[i].text = "BE THE FIRST!" if i == top.size() else ""


func get_top_rows() -> Array[String]:
	var out: Array[String] = []
	for r in _top_rows:
		out.append(r.text)
	return out


func get_hiscore_text() -> String:
	return _hi.text


func _process(delta: float) -> void:
	_t += delta
	var phase := int(_t / (BLINK * 2.0)) % 3
	var on := fmod(_t, BLINK * 2.0) < BLINK * (0.35 if _started else 1.3)
	_press.visible = on and (phase != 2 or _started) and _modal == &""
	_coin.visible = on and phase == 2 and not _started and _modal == &""
	if _cursor and _modal == &"":
		var r := _row_rect(_selected)
		_cursor.position.x = r.position.x + 12.0 + sin(_t * 14.0) * 2.0
	if DEMO_ENABLED and not _started and _modal == &"":
		_idle_t += delta
		if _idle_t >= IDLE_DEMO_TIME:
			_start_attract_demo()
	_panel.queue_redraw()
	if _modal != &"":
		_modal_layer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch:
		_idle_t = 0.0
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.is_pressed():
		AudioManager.unlock_audio()
	if _modal != &"":
		_handle_modal_input(event)
		return
	if event is InputEventMouseMotion:
		var pos := _to_virtual(event.position)
		for i in _items.size():
			if _row_rect(i).has_point(pos):
				if _selected != i:
					_selected = i
					_sync_cursor()
					AudioManager.play_sfx(&"ui_move")
				break
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := _to_virtual(event.position)
		for i in _items.size():
			if _row_rect(i).has_point(pos):
				_selected = i
				_sync_cursor()
				get_viewport().set_input_as_handled()
				activate_item(_items[i]["id"])
				return
		# Clicking blank space must NOT start the game.
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"move_up") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_UP):
		_selected = posmod(_selected - 1, _items.size())
		_sync_cursor()
		AudioManager.play_sfx(&"ui_move")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"move_down") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_DOWN):
		_selected = posmod(_selected + 1, _items.size())
		_sync_cursor()
		AudioManager.play_sfx(&"ui_move")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"start") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		get_viewport().set_input_as_handled()
		activate_item(get_selected_id())
		return


func _handle_modal_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_close_modal()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := _to_virtual(event.position)
		var box := _modal_rect()
		if not box.has_point(pos) or Rect2(box.position.x + box.size.x * 0.5 - 50.0, box.end.y - 26.0, 100.0, 20.0).has_point(pos):
			_close_modal()
			get_viewport().set_input_as_handled()
			return
		if _modal == &"settings":
			_handle_settings_click(pos, box)
			get_viewport().set_input_as_handled()
		return
	if _modal != &"settings":
		if event.is_action_pressed(&"start"):
			_close_modal()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"move_up") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_UP):
		_settings_row = posmod(_settings_row - 1, 4)
		AudioManager.play_sfx(&"ui_move")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_down") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_DOWN):
		_settings_row = posmod(_settings_row + 1, 4)
		AudioManager.play_sfx(&"ui_move")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_left") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_LEFT):
		_adjust_setting(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_right") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_RIGHT):
		_adjust_setting(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"start") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		if _settings_row >= 2:
			_adjust_setting(1)
		get_viewport().set_input_as_handled()


func _handle_settings_click(pos: Vector2, box: Rect2) -> void:
	for row in 4:
		var ry := box.position.y + 46.0 + row * 30.0
		if pos.y >= ry - 6.0 and pos.y <= ry + 18.0:
			_settings_row = row
			if row < 2:
				var bar_x := box.position.x + 170.0
				var bar_w := 140.0
				var ratio := clampf((pos.x - bar_x) / bar_w, 0.0, 1.0)
				var snapped := roundf(ratio * AudioManager.VOLUME_STEPS) / AudioManager.VOLUME_STEPS
				if row == 0:
					AudioManager.set_bgm_volume(snapped)
				else:
					AudioManager.set_sfx_volume(snapped)
				AudioManager.play_sfx(&"ui_move")
			else:
				_adjust_setting(1)
			return


func _adjust_setting(delta_step: int) -> void:
	var step := 1.0 / AudioManager.VOLUME_STEPS
	match _settings_row:
		0:
			AudioManager.set_bgm_volume(clampf(AudioManager.get_bgm_volume() + delta_step * step, 0.0, 1.0))
			AudioManager.play_sfx(&"ui_move")
		1:
			AudioManager.set_sfx_volume(clampf(AudioManager.get_sfx_volume() + delta_step * step, 0.0, 1.0))
			AudioManager.play_sfx(&"ui_move")
		2:
			AudioManager.toggle_mute()
		3:
			ScreenFx.toggle_crt()
			AudioManager.play_sfx(&"ui_move")


func activate_item(id: StringName) -> void:
	if _started:
		return
	match id:
		&"solo":
			Game.set_mode(Game.Mode.SOLO)
			start()
		&"coop":
			Game.set_mode(Game.Mode.COOP)
			start()
		&"demo":
			_start_playable_demo()
		&"how_to_play", &"leaderboard", &"settings":
			_open_modal(id)


func _open_modal(id: StringName) -> void:
	_modal = id
	_settings_row = 0
	_modal_layer.visible = true
	_sync_cursor()
	AudioManager.play_sfx(&"ui_confirm")
	_modal_layer.queue_redraw()


func _close_modal() -> void:
	_modal = &""
	_modal_layer.visible = false
	_sync_cursor()
	AudioManager.play_sfx(&"ui_move")


func start() -> void:
	if _started:
		return
	_started = true
	AudioManager.unlock_audio()
	AudioManager.play_sfx(&"coin")
	await get_tree().create_timer(0.6).timeout
	Game.goto(Game.SCENE_CHAR_SELECT)


func _start_playable_demo() -> void:
	if _started:
		return
	_started = true
	AudioManager.unlock_audio()
	AudioManager.play_sfx(&"ui_confirm")
	if Game.has_method("start_demo"):
		Game.call("start_demo", false)


func _start_attract_demo() -> void:
	if _started:
		return
	_started = true
	if Game.has_method("start_demo"):
		Game.call("start_demo", true)


func _to_virtual(pos: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return pos
	return Vector2(pos.x * UiKit.SCREEN.x / vp.x, pos.y * UiKit.SCREEN.y / vp.y)


func _modal_rect() -> Rect2:
	return Rect2(100, 56, 440, 248)


func _draw_panel() -> void:
	# Logo underline bar + top-3 box.
	var w := 470.0
	var x := (640.0 - w) * 0.5
	_panel.draw_rect(Rect2(x, 78, w, 3), Color("1a0f14"))
	_panel.draw_rect(Rect2(x + 1, 79, w - 2, 1), UiKit.NEON_GOLD)
	_panel.draw_rect(Rect2(x + w * 0.5 - 40, 81, 80, 1), UiKit.NEON_CYAN)
	UiKit.bevel_panel(_panel, TOP3_BOX, UiKit.NEON_CYAN)

	# Vertical arcade menu items.
	for i in _items.size():
		var r := _row_rect(i)
		var on := i == _selected and _modal == &""
		var accent := UiKit.NEON_GOLD if on else Color(UiKit.NEON_CYAN, 0.35)
		var fill := UiKit.PANEL_FILL_SOLID if on else Color(0.025, 0.03, 0.075, 0.58)
		UiKit.bevel_panel(_panel, r, accent, 5.0, fill)
		if on:
			var pulse := 0.25 + 0.15 * sin(_t * 10.0)
			_panel.draw_rect(Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, r.size.y - 4), Color(UiKit.NEON_GOLD, pulse * 0.35))

	# Bottom control strip.
	_panel.draw_rect(Rect2(0, 328, 640, 32), UiKit.PANEL_FILL)
	_panel.draw_rect(Rect2(0, 328, 640, 1), Color(UiKit.NEON_GOLD, 0.9))
	_panel.draw_rect(Rect2(0, 327, 640, 1), Color(UiKit.NEON_GOLD, 0.2))


func _draw_modal() -> void:
	var box := _modal_rect()
	UiKit.dialog(_modal_layer, box, UiKit.NEON_CYAN, 0.72)
	var title := ""
	match _modal:
		&"how_to_play":
			title = "HOW TO PLAY"
		&"leaderboard":
			title = "ARCADE LEADERBOARD"
		&"settings":
			title = "SETTINGS"
	var t_tex := UiKit.text_tex(title, PixelFont.Style.GOLD)
	_modal_layer.draw_texture_rect(t_tex, Rect2(Vector2(box.position.x + roundf((box.size.x - t_tex.get_width() * 2.0) * 0.5), box.position.y + 12.0), Vector2(t_tex.get_size()) * 2.0), false)
	_modal_layer.draw_rect(Rect2(box.position.x + 16, box.position.y + 36, box.size.x - 32, 1), Color(UiKit.NEON_CYAN, 0.45))

	match _modal:
		&"how_to_play":
			_draw_how_to_play(box)
		&"leaderboard":
			_draw_leaderboard(box)
		&"settings":
			_draw_settings(box)

	var footer := UiKit.text_tex("ESC / CLICK OUTSIDE TO BACK", PixelFont.Style.SILVER)
	_modal_layer.draw_texture(footer, Vector2(box.position.x + roundf((box.size.x - footer.get_width()) * 0.5), box.end.y - 18.0))


func _draw_how_to_play(box: Rect2) -> void:
	var rows := [
		["ACTION", "1P CONTROLS", "2P CONTROLS"],
		["MOVE / AIM", "W A S D", "ARROW KEYS"],
		["JUMP", "SPACE", "R-CTRL / NUM 0"],
		["SHOOT", "J / L-CLICK", "ENTER / NUM 1"],
		["BREAK BOMB", "Q / R-CLICK", "R-SHIFT / NUM 2"],
		["AI DRONE", "E", "/  OR  NUM 3"],
		["SHORTCUTS", "K PAUSE   M MUTE", "F2 CRT FILTER"],
	]
	for i in rows.size():
		var y := box.position.y + 46.0 + i * 24.0
		var st := PixelFont.Style.CYAN if i == 0 else (PixelFont.Style.GOLD if i == rows.size() - 1 else PixelFont.Style.SILVER)
		_modal_layer.draw_texture(UiKit.text_tex(rows[i][0], st), Vector2(box.position.x + 20.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(rows[i][1], PixelFont.Style.GOLD if i > 0 and i < rows.size() - 1 else st), Vector2(box.position.x + 148.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(rows[i][2], PixelFont.Style.MAGENTA if i > 0 and i < rows.size() - 1 else st), Vector2(box.position.x + 292.0, y))


func _draw_leaderboard(box: Rect2) -> void:
	var entries: Array[Dictionary] = Leaderboard.entries
	if entries.is_empty():
		var empty := UiKit.text_tex("NO SCORES RECORDED YET!", PixelFont.Style.SILVER)
		_modal_layer.draw_texture(empty, Vector2(box.position.x + roundf((box.size.x - empty.get_width()) * 0.5), box.position.y + 110.0))
		return
	var count := mini(entries.size(), 8)
	for i in count:
		var e: Dictionary = entries[i]
		var y := box.position.y + 48.0 + i * 21.0
		var st := PixelFont.Style.GOLD if i == 0 else (PixelFont.Style.CYAN if i < 3 else PixelFont.Style.SILVER)
		_modal_layer.draw_texture(UiKit.text_tex("#%02d" % (i + 1), st), Vector2(box.position.x + 24.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(String(e.get("name", "ACE")), st), Vector2(box.position.x + 68.0, y))
		_modal_layer.draw_texture(UiKit.text_tex("%07d" % int(e.get("score", 0)), st), Vector2(box.position.x + 148.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(String(e.get("agent", "CLOUD")).to_upper(), PixelFont.Style.SILVER), Vector2(box.position.x + 258.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(Game.format_time(float(e.get("time", 0.0))), PixelFont.Style.SILVER), Vector2(box.position.x + 346.0, y))


func _draw_settings(box: Rect2) -> void:
	var names := ["BGM VOLUME", "SFX VOLUME", "MUTE AUDIO", "CRT FILTER"]
	for row in 4:
		var y := box.position.y + 54.0 + row * 34.0
		var on := row == _settings_row
		if on:
			_modal_layer.draw_rect(Rect2(box.position.x + 18.0, y - 5.0, box.size.x - 36.0, 22.0), Color(UiKit.NEON_CYAN, 0.14))
			_modal_layer.draw_texture(UiKit.text_tex(">", PixelFont.Style.GOLD), Vector2(box.position.x + 24.0, y))
		_modal_layer.draw_texture(UiKit.text_tex(names[row], PixelFont.Style.GOLD if on else PixelFont.Style.SILVER), Vector2(box.position.x + 42.0, y))
		if row < 2:
			var val := AudioManager.get_bgm_volume() if row == 0 else AudioManager.get_sfx_volume()
			var steps := int(round(val * AudioManager.VOLUME_STEPS))
			for s in AudioManager.VOLUME_STEPS:
				var col := (UiKit.NEON_CYAN if row == 0 else UiKit.NEON_GOLD) if s < steps else Color(0.2, 0.22, 0.32, 0.9)
				_modal_layer.draw_rect(Rect2(box.position.x + 170.0 + s * 14.0, y + 1.0, 10.0, 10.0), col)
			_modal_layer.draw_texture(UiKit.text_tex("%d%%" % (steps * 10), PixelFont.Style.CYAN if on else PixelFont.Style.SILVER), Vector2(box.position.x + 324.0, y))
		elif row == 2:
			var muted := AudioManager.is_muted()
			_modal_layer.draw_texture(UiKit.text_tex("MUTED" if muted else "SOUND ON", PixelFont.Style.RED if muted else PixelFont.Style.CYAN), Vector2(box.position.x + 170.0, y))
		else:
			var crt := ScreenFx.crt_enabled
			_modal_layer.draw_texture(UiKit.text_tex("ON" if crt else "OFF", PixelFont.Style.GOLD if crt else PixelFont.Style.SILVER), Vector2(box.position.x + 170.0, y))
	var hint := UiKit.text_tex("W/S SELECT   A/D ADJUST", PixelFont.Style.CYAN)
	_modal_layer.draw_texture(hint, Vector2(box.position.x + roundf((box.size.x - hint.get_width()) * 0.5), box.end.y - 38.0))
