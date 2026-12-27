class_name PauseMenu
extends CanvasLayer
## Arcade pause box for the game level. K opens it (get_tree().paused = true) and K closes it
## again at once. While open: W/S pick the BGM or SFX volume bar and A/D change it (0-10),
## M mutes everything, R restarts the whole run, Esc returns to the main menu.
## Runs in PROCESS_MODE_ALWAYS so it keeps receiving input while the game is frozen.

signal opened
signal closed

enum Row { BGM, SFX }

const BOX := Rect2(170, 62, 300, 236)
const ROW_NAMES: Array[String] = ["BGM", "SFX"]
const ROW_Y: Array[float] = [118.0, 142.0]
const BAR_X := 262.0
const SEG_W := 11.0
const SEG_GAP := 3.0

var enabled := true
var is_open := false
## Volume row the A/D keys change (Row.BGM or Row.SFX).
var selected_row := Row.BGM
var _panel: Control
var _labels: Array[PixelLabel] = []
var _row_labels: Array[PixelLabel] = []
var _value_labels: Array[PixelLabel] = []
var _mute_label: PixelLabel
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	_panel = Control.new()
	_panel.size = UiKit.SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_labels.append(UiKit.centered(self, "PAUSED", PixelFont.Style.GOLD, 3, 74))
	for i in ROW_NAMES.size():
		var name_label := UiKit.label(self, ROW_NAMES[i], PixelFont.Style.SILVER, 2, Vector2(206, ROW_Y[i]))
		_row_labels.append(name_label)
		_labels.append(name_label)
		_value_labels.append(UiKit.label(self, "10", PixelFont.Style.SILVER, 2, Vector2(408, ROW_Y[i]), PixelLabel.Align.RIGHT, 40))
	_labels.append(UiKit.centered(self, "[K] RESUME", PixelFont.Style.CYAN, 2, 180))
	_labels.append(UiKit.centered(self, "[R] RESTART", PixelFont.Style.SILVER, 2, 206))
	_labels.append(UiKit.centered(self, "[ESC] MAIN MENU", PixelFont.Style.SILVER, 2, 232))
	_labels.append(UiKit.centered(self, "W/S SELECT   A/D VOLUME   M MUTE", PixelFont.Style.SILVER, 1, 264))
	_mute_label = UiKit.centered(self, "SOUND OFF  [M]", PixelFont.Style.RED, 1, 280)
	_mute_label.visible = false
	AudioManager.volume_changed.connect(_refresh_rows)
	_refresh_rows()


func get_texts() -> Array[String]:
	var out: Array[String] = []
	for l in _labels:
		out.append(l.text)
	return out


## Volume of a row in bar steps, 0 (off) .. AudioManager.VOLUME_STEPS (full).
func get_volume_step(row: int) -> int:
	var v := AudioManager.get_bgm_volume() if row == Row.BGM else AudioManager.get_sfx_volume()
	return roundi(v * AudioManager.VOLUME_STEPS)


func set_volume_step(row: int, step: int) -> void:
	var v := clampi(step, 0, AudioManager.VOLUME_STEPS) / float(AudioManager.VOLUME_STEPS)
	if row == Row.BGM:
		AudioManager.set_bgm_volume(v)
	else:
		AudioManager.set_sfx_volume(v)


## W / S: moves the volume cursor (wraps around).
func select_row(dir: int) -> void:
	selected_row = posmod(selected_row + dir, ROW_NAMES.size()) as Row
	AudioManager.play_sfx(&"ui_move")
	_refresh_rows()


## A / D: one step down / up on the selected bar.
func adjust(dir: int) -> void:
	var before := get_volume_step(selected_row)
	set_volume_step(selected_row, before + dir)
	if get_volume_step(selected_row) != before:
		AudioManager.play_sfx(&"ui_move")


func _refresh_rows() -> void:
	for i in _row_labels.size():
		var on := i == selected_row
		_row_labels[i].style = PixelFont.Style.GOLD if on else PixelFont.Style.SILVER
		_value_labels[i].style = PixelFont.Style.GOLD if on else PixelFont.Style.SILVER
		_value_labels[i].text = str(get_volume_step(i))


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	if not enabled or is_open:
		return
	is_open = true
	visible = true
	get_tree().paused = true
	AudioManager.stop_all_loops()
	AudioManager.play_sfx(&"ui_confirm")
	_mute_label.visible = AudioManager.is_muted()
	_refresh_rows()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	AudioManager.play_sfx(&"ui_move")
	closed.emit()


func _process(delta: float) -> void:
	_t += delta
	if is_open:
		_mute_label.visible = AudioManager.is_muted() and fmod(_t, 0.8) < 0.55
		_panel.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or event.is_echo():
		return
	if event.is_action_pressed(&"pause"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open or not event.is_pressed():
		return
	var key := event as InputEventKey
	if key and key.physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		is_open = false
		Game.in_run = false
		if Game.demo_mode:
			Game.start_demo(Game.demo_attract)
		else:
			Game.goto(Game.SCENE_LEVEL)
	elif event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
		is_open = false
		Game.in_run = false
		Game.goto(Game.SCENE_MENU)
	elif event.is_action_pressed(&"move_up"):
		get_viewport().set_input_as_handled()
		select_row(-1)
	elif event.is_action_pressed(&"move_down"):
		get_viewport().set_input_as_handled()
		select_row(1)
	elif event.is_action_pressed(&"move_left"):
		get_viewport().set_input_as_handled()
		adjust(-1)
	elif event.is_action_pressed(&"move_right"):
		get_viewport().set_input_as_handled()
		adjust(1)


func _draw_panel() -> void:
	UiKit.dialog(_panel, BOX, UiKit.NEON_CYAN, 0.62)
	_panel.draw_rect(Rect2(BOX.position.x + 16, 104, BOX.size.x - 32, 1), Color(UiKit.NEON_CYAN, 0.3))
	_panel.draw_rect(Rect2(BOX.position.x + 16, 168, BOX.size.x - 32, 1), Color(UiKit.NEON_CYAN, 0.3))
	# Volume bars: 10 slanted segments each, the selected row in gold with a cursor arrow.
	for i in ROW_NAMES.size():
		var on := i == selected_row
		var step := get_volume_step(i)
		var col := UiKit.NEON_GOLD if on else UiKit.NEON_CYAN
		for s in AudioManager.VOLUME_STEPS:
			UiKit.slant_bar(_panel, Rect2(BAR_X + s * (SEG_W + SEG_GAP), ROW_Y[i] + 2, SEG_W, 10), 1.0 if s < step else 0.0, col, 0, 3.0)
		if on and fmod(_t, 0.6) < 0.4:
			var y := ROW_Y[i] + 7
			_panel.draw_colored_polygon(PackedVector2Array([Vector2(190, y - 6), Vector2(190, y + 6), Vector2(200, y)]), Color("ffd24a"))
	# Blinking arrow next to RESUME.
	if fmod(_t, 0.6) < 0.35:
		_panel.draw_colored_polygon(PackedVector2Array([Vector2(204, 184), Vector2(204, 196), Vector2(214, 190)]), Color("ffd24a"))
