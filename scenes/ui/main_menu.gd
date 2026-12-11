extends Node2D
## Attract / title screen: scrolling skyline, SKYLINE BLITZ logo, HI-SCORE, today's top 3,
## blinking PRESS START / INSERT COIN, keycap controls row. Enter / Space / click starts.
## The PRESS START gesture is also what unlocks browser audio on the web build.

const BLINK := 0.55
## TODAY'S TOP 3 box: tall enough that the 3RD row clears the bottom border.
const TOP3_BOX := Rect2(466, 112, 166, 72)

var _t := 0.0
var _started := false
var _press: PixelLabel
var _coin: PixelLabel
var _hi: PixelLabel
var _mode_label: PixelLabel
var _top_rows: Array[PixelLabel] = []
var _ui: CanvasLayer
var _panel: Control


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
	UiKit.centered(_ui, "SKYLINE BLITZ", PixelFont.Style.GOLD, 5, 30)
	UiKit.centered(_ui, "CLOUD9 X JETBRAINS  SKY'S THE LIMIT 2026", PixelFont.Style.SILVER, 1, 92)
	_mode_label = UiKit.centered(_ui, "1P SOLO", PixelFont.Style.CYAN, 2, 148)
	UiKit.centered(_ui, "A / D  MODE", PixelFont.Style.SILVER, 1, 174)
	_press = UiKit.centered(_ui, "PRESS START", PixelFont.Style.GOLD, 2, 196)
	_coin = UiKit.centered(_ui, "INSERT COIN", PixelFont.Style.RED, 2, 196)
	UiKit.label(_ui, "TODAY'S TOP 3", PixelFont.Style.CYAN, 1, Vector2(474, 120))
	for i in 3:
		_top_rows.append(UiKit.label(_ui, "", PixelFont.Style.SILVER, 1, Vector2(474, 138 + i * 14)))
	var hints := KeyHints.new()
	hints.position = Vector2(0, 334)
	hints.size = Vector2(640, 20)
	_ui.add_child(hints)
	UiKit.centered(_ui, "ENTER / SPACE", PixelFont.Style.SILVER, 1, 222)
	Leaderboard.changed.connect(_refresh_scores)
	_refresh_scores()
	AudioManager.play_bgm(&"menu")
	AudioManager.warm_up()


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
	_press.visible = on and (phase != 2 or _started)
	_coin.visible = on and phase == 2 and not _started
	_panel.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"move_right"):
		var next := Game.Mode.COOP if Game.mode == Game.Mode.SOLO else Game.Mode.SOLO
		Game.set_mode(next)
		_mode_label.text = "2P CO-OP" if next == Game.Mode.COOP else "1P SOLO"
		_mode_label.style = PixelFont.Style.GOLD if next == Game.Mode.COOP else PixelFont.Style.CYAN
		AudioManager.play_sfx(&"ui_move")
		get_viewport().set_input_as_handled()
		return
	var click: bool = event is InputEventMouseButton and event.pressed
	var touch: bool = event is InputEventScreenTouch and event.pressed
	if click or touch or event.is_action_pressed(&"start") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"shoot"):
		get_viewport().set_input_as_handled()
		start()


func start() -> void:
	if _started:
		return
	_started = true
	AudioManager.unlock_audio()
	AudioManager.play_sfx(&"coin")
	await get_tree().create_timer(0.6).timeout
	Game.goto(Game.SCENE_CHAR_SELECT)


func _draw_panel() -> void:
	# Logo underline bar + top-3 box.
	var w := 470.0
	var x := (640.0 - w) * 0.5
	_panel.draw_rect(Rect2(x, 84, w, 3), Color("1a0f14"))
	_panel.draw_rect(Rect2(x + 1, 85, w - 2, 1), UiKit.NEON_GOLD)
	_panel.draw_rect(Rect2(x + w * 0.5 - 40, 87, 80, 1), UiKit.NEON_CYAN)
	UiKit.bevel_panel(_panel, TOP3_BOX, UiKit.NEON_CYAN)
	# Bottom control strip.
	_panel.draw_rect(Rect2(0, 328, 640, 32), UiKit.PANEL_FILL)
	_panel.draw_rect(Rect2(0, 328, 640, 1), Color(UiKit.NEON_GOLD, 0.9))
	_panel.draw_rect(Rect2(0, 327, 640, 1), Color(UiKit.NEON_GOLD, 0.2))
