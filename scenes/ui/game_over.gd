extends Node2D
## Result screen for both MISSION COMPLETE and GAME OVER.
## Shows score, clear time, bonus tally, rank badge (BRONZE .. SKY LEGEND) and the local top 10.
## 3-letter name entry: type letters directly, or W/S / arrows + Enter/Space like an arcade
## cabinet (Backspace = previous letter). Then Space / Enter = play again (same agent),
## Esc = title. Returns to the title by itself after IDLE_TIMEOUT seconds (expo attract loop).

enum State { TALLY, ENTRY, DONE }

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const IDLE_TIMEOUT := 45.0
const TALLY_STEP := 0.32
const LEFT := Rect2(16, 52, 296, 236)
const RIGHT := Rect2(328, 52, 296, 236)

var state := State.TALLY
var result: Dictionary
var letters: Array[String] = ["A", "A", "A"]
var slot := 0
var saved_index := -1
var idle_timeout := IDLE_TIMEOUT
var _t := 0.0
var _idle := 0.0
var _guard := 0.0
var _tally_shown := 0
var _tally_t := 0.0
var _ui: CanvasLayer
var _panel: Control
var _rows: Array[PixelLabel] = []
var _tally_labels: Array[PixelLabel] = []
var _total_label: PixelLabel
var _rank_label: PixelLabel
var _badge: TextureRect
var _prompt: PixelLabel
var _sub_prompt: PixelLabel
var _rank: Dictionary


func _ready() -> void:
	if Game.demo_mode:
		Game.exit_demo()
		return
	Engine.time_scale = 1.0
	result = Game.last_result if not Game.last_result.is_empty() else {
		"cleared": false, "missions": 0, "base_score": Game.score, "bonuses": [], "score": Game.score, "time": Game.run_time,
		"agent": String(Game.character_id), "rank": Ranks.for_score(Game.score)["name"],
	}
	_rank = Ranks.for_score(int(result["score"]))
	var bg := MenuBackground.new()
	bg.show_runner = false
	bg.dim = 0.6
	add_child(bg)
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_panel = Control.new()
	_panel.size = UiKit.SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_ui.add_child(_panel)
	UiKit.centered(_ui, "GAME OVER", PixelFont.Style.RED, 3, 12)
	_build_left()
	_build_right()
	_prompt = UiKit.centered(_ui, "", PixelFont.Style.GOLD, 2, 298)
	_sub_prompt = UiKit.centered(_ui, "", PixelFont.Style.SILVER, 1, 330)
	AudioManager.play_bgm(&"victory" if bool(result.get("cleared", false)) else &"game_over")
	_update_prompt()


func _build_left() -> void:
	var x := LEFT.position.x + 12
	var y := LEFT.position.y + 10
	var agent := Characters.get_data(StringName(result["agent"]))
	UiKit.label(_ui, "AGENT  " + agent["name"], PixelFont.Style.CYAN, 1, Vector2(x, y))
	var rows: Array = [["SCORE", "%07d" % int(result["base_score"])], ["TIME", Game.format_time(float(result["time"]))],
		["MISSIONS", "%d CLEARED" % int(result.get("missions", 0))]]
	for b: Array in result["bonuses"]:
		rows.append([b[0], "+%d" % int(b[1])])
	for i in rows.size():
		var l := UiKit.label(_ui, rows[i][0], PixelFont.Style.SILVER, 1, Vector2(x, y + 20 + i * 15))
		var v := UiKit.label(_ui, rows[i][1], PixelFont.Style.GOLD, 1, Vector2(x + 70, y + 20 + i * 15), PixelLabel.Align.RIGHT, 92)
		_tally_labels.append(l)
		_tally_labels.append(v)
		l.visible = false
		v.visible = false
	UiKit.label(_ui, "TOTAL", PixelFont.Style.GOLD, 1, Vector2(x, LEFT.end.y - 58))
	_total_label = UiKit.label(_ui, "%07d" % int(result["score"]), PixelFont.Style.GOLD, 2, Vector2(x, LEFT.end.y - 44))
	_total_label.visible = false
	_badge = TextureRect.new()
	_badge.texture = ImageTexture.create_from_image(ItemArt.rank_badge(_rank["index"], _rank["color"]))
	_badge.size = Vector2(96, 96)
	_badge.stretch_mode = TextureRect.STRETCH_SCALE
	_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_badge.position = Vector2(LEFT.end.x - 112, LEFT.position.y + 52)
	_badge.visible = false
	_ui.add_child(_badge)
	_rank_label = UiKit.label(_ui, _rank["name"], PixelFont.Style.GOLD, 1, Vector2(LEFT.end.x - 136, LEFT.position.y + 152), PixelLabel.Align.CENTER, 144)
	_rank_label.visible = false
	if _rank["next"] > 0:
		var to_next := UiKit.label(_ui, "NEXT %d" % (int(_rank["next"]) - int(result["score"])), PixelFont.Style.SILVER, 1,
			Vector2(LEFT.end.x - 136, LEFT.position.y + 166), PixelLabel.Align.CENTER, 144)
		_tally_labels.append(to_next)
		to_next.visible = false


func _build_right() -> void:
	UiKit.label(_ui, "RANKING", PixelFont.Style.CYAN, 1, Vector2(RIGHT.position.x + 12, RIGHT.position.y + 10))
	for i in Leaderboard.MAX_ENTRIES:
		_rows.append(UiKit.label(_ui, "", PixelFont.Style.SILVER, 1, Vector2(RIGHT.position.x + 12, RIGHT.position.y + 30 + i * 20)))
	_refresh_rows()


func _refresh_rows() -> void:
	var places := ["1ST", "2ND", "3RD", "4TH", "5TH", "6TH", "7TH", "8TH", "9TH", "10TH"]
	for i in _rows.size():
		if i < Leaderboard.entries.size():
			var e: Dictionary = Leaderboard.entries[i]
			var rk := Ranks.for_score(int(e["score"]))
			_rows[i].text = "%-4s %s %7d  %s" % [places[i], e["name"], int(e["score"]), rk["name"]]
			_rows[i].style = PixelFont.Style.GOLD if i == 0 else PixelFont.Style.SILVER
		else:
			_rows[i].text = "%-4s ---" % places[i]
			_rows[i].style = PixelFont.Style.SILVER


func get_row_text(i: int) -> String:
	return _rows[i].text


func get_rank_name() -> String:
	return _rank["name"]


func is_tally_done() -> bool:
	return _tally_shown >= _tally_labels.size() / 2 + 1 and _total_label.visible


func skip_tally() -> void:
	while state == State.TALLY:
		_tally_next()


func entry_name() -> String:
	return "".join(letters)


# --- Flow ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_idle += delta
	_guard = maxf(_guard - delta, 0.0)
	if state == State.TALLY:
		_tally_t -= delta
		if _tally_t <= 0.0:
			_tally_next()
	if _idle >= idle_timeout:
		_idle = -INF
		Game.goto(Game.SCENE_MENU)
	if saved_index >= 0:
		_rows[saved_index].visible = fmod(_t, 0.5) < 0.35
	_update_prompt()
	_panel.queue_redraw()


func _tally_next() -> void:
	_tally_t = TALLY_STEP
	var pairs := _tally_labels.size() / 2
	if _tally_shown < pairs:
		_tally_labels[_tally_shown * 2].visible = true
		_tally_labels[_tally_shown * 2 + 1].visible = true
		AudioManager.play_sfx(&"coin", 0.0, -6.0)
		_tally_shown += 1
		return
	for l in _tally_labels:
		l.visible = true
	_total_label.visible = true
	_badge.visible = true
	_rank_label.visible = true
	_tally_shown = pairs + 1
	AudioManager.play_sfx(&"explosion", 0.0, -8.0)
	AudioManager.play_sfx(&"good")
	ScrollCamera.shake_at(self, 0.3)
	state = State.ENTRY if Leaderboard.qualifies(int(result["score"])) else State.DONE
	_guard = 0.3


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	_idle = 0.0
	var key := event as InputEventKey
	var code := key.physical_keycode if key else KEY_NONE
	var confirm := code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or (key == null and (event.is_action_pressed(&"jump")
		or event.is_action_pressed(&"shoot") or event.is_action_pressed(&"start") or event is InputEventMouseButton))
	var back := code == KEY_ESCAPE or (key == null and event.is_action_pressed(&"back"))
	get_viewport().set_input_as_handled()
	if back:
		Game.goto(Game.SCENE_MENU)
		return
	match state:
		State.TALLY:
			if confirm:
				skip_tally()
		State.ENTRY:
			if confirm:
				if _guard <= 0.0:
					_advance()
			elif code == KEY_BACKSPACE:
				slot = maxi(slot - 1, 0)
			elif code == KEY_UP or (key == null and event.is_action_pressed(&"move_up")):
				_cycle(1)
			elif code == KEY_DOWN or (key == null and event.is_action_pressed(&"move_down")):
				_cycle(-1)
			elif code == KEY_LEFT:
				slot = maxi(slot - 1, 0)
			elif code == KEY_RIGHT:
				slot = mini(slot + 1, 2)
			elif key and key.unicode > 0:
				var ch := String.chr(key.unicode).to_upper()
				if LETTERS.contains(ch):
					letters[slot] = ch
					AudioManager.play_sfx(&"ui_move")
					_advance()
		State.DONE:
			if confirm and _guard <= 0.0:
				AudioManager.play_sfx(&"ui_confirm")
				Game.goto(Game.SCENE_LEVEL)


func _cycle(dir: int) -> void:
	var i := LETTERS.find(letters[slot])
	letters[slot] = LETTERS[posmod(i + dir, LETTERS.length())]
	AudioManager.play_sfx(&"ui_move")


func _advance() -> void:
	slot += 1
	if slot >= 3:
		submit()


func submit() -> void:
	if state != State.ENTRY:
		return
	saved_index = Leaderboard.add_entry(entry_name(), int(result["score"]), float(result["time"]), String(result["agent"]))
	_refresh_rows()
	AudioManager.play_sfx(&"ui_confirm")
	state = State.DONE
	_guard = 0.35


func _exit_tree() -> void:
	AudioManager.mute_hotkey_enabled = true


func _update_prompt() -> void:
	# While letters are typed for the name, M is a letter, not the mute hotkey.
	AudioManager.mute_hotkey_enabled = state != State.ENTRY
	match state:
		State.TALLY:
			_prompt.text = ""
			_sub_prompt.text = "SPACE / ENTER  SKIP"
		State.ENTRY:
			var shown := ""
			for i in 3:
				var blink := i == slot and fmod(_t, 0.4) < 0.2
				shown += ("_" if blink else letters[i]) + (" " if i < 2 else "")
			_prompt.text = "NEW RECORD!  NAME: " + shown
			_sub_prompt.text = "TYPE 3 LETTERS  (W/S + ENTER ALSO WORKS)   ESC  MENU"
		State.DONE:
			var on := fmod(_t, 0.9) < 0.6
			_prompt.text = "PLAY AGAIN? SPACE / ENTER" if on else ""
			_sub_prompt.text = "ESC  TITLE" if saved_index >= 0 or not Leaderboard.qualifies(int(result["score"])) else ""


func _draw_panel() -> void:
	UiKit.bevel_panel(_panel, LEFT, UiKit.NEON_GOLD, 10.0, UiKit.PANEL_FILL_SOLID)
	UiKit.bevel_panel(_panel, RIGHT, UiKit.NEON_CYAN, 10.0, UiKit.PANEL_FILL_SOLID)
	if _badge.visible:
		# Rays behind the badge.
		var c: Color = _rank["color"]
		var center := _badge.position + _badge.size * 0.5
		for i in 12:
			var a := TAU * i / 12.0 + _t * 0.6
			_panel.draw_line(center + Vector2.from_angle(a) * 40.0, center + Vector2.from_angle(a) * 58.0, Color(c, 0.5), 2.0)
	if saved_index >= 0:
		var r := Rect2(RIGHT.position.x + 6, RIGHT.position.y + 26 + saved_index * 20, RIGHT.size.x - 12, 16)
		_panel.draw_rect(r, Color(1.0, 0.82, 0.25, 0.18))
