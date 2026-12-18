extends Node2D
## Agent select: 3 original agents sharing the hero skeleton, told apart by the hero_palette
## shader and their stats. A/D or arrows choose, Enter / Space confirm, Esc back to the title.

const HERO := preload("res://assets/sprites/player/hero_pistol_frames.tres")
const HERO_SHADER := preload("res://assets/shaders/hero_palette.gdshader")
const CARD_W := 190.0
const CARD_H := 232.0
const CARD_Y := 52.0
const STAT_MAX := {"life": 6, "speed": 1.15, "bomb": 15, "ai": 1.5}

var index := 0
var index2 := 1
var confirmed := false
var p1_confirmed := false
var p2_confirmed := false
var _t := 0.0
var _previews: Array[AnimatedSprite2D] = []
var _panel: Control
var _ui: CanvasLayer
var _prompt: PixelLabel


func _ready() -> void:
	Engine.time_scale = 1.0
	index = maxi(Characters.ORDER.find(Game.character_id), 0)
	index2 = maxi(Characters.ORDER.find(Game.p2_character), 0)
	var bg := MenuBackground.new()
	bg.show_runner = false
	bg.dim = 0.55
	add_child(bg)
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_panel = Control.new()
	_panel.size = UiKit.SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_cards)
	_ui.add_child(_panel)
	UiKit.centered(_ui, "SELECT YOUR AGENT", PixelFont.Style.GOLD, 2, 12)
	for i in Characters.ORDER.size():
		var id := Characters.ORDER[i]
		var c := Characters.get_data(id)
		var x := _card_x(i)
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = HERO
		var mat := ShaderMaterial.new()
		mat.shader = HERO_SHADER
		spr.material = mat
		Characters.apply_palette(mat, id)
		spr.position = Vector2(x + CARD_W * 0.5, CARD_Y + 74)
		spr.play(&"idle")
		_ui.add_child(spr)
		AgentGear.attach(spr, id)
		_previews.append(spr)
		UiKit.label(_ui, c["name"], PixelFont.Style.GOLD, 1, Vector2(x, CARD_Y + 136), PixelLabel.Align.CENTER, CARD_W)
		UiKit.label(_ui, c["role"], PixelFont.Style.CYAN, 1, Vector2(x, CARD_Y + 148), PixelLabel.Align.CENTER, CARD_W)
		for r in 4:
			UiKit.label(_ui, ["LIFE", "SPEED", "BOMB", "CHARGE"][r], PixelFont.Style.SILVER, 1, Vector2(x + 10, CARD_Y + 166 + r * 13))
		UiKit.label(_ui, c["tagline"], PixelFont.Style.SILVER, 1, Vector2(x - 6, CARD_Y + 218), PixelLabel.Align.CENTER, CARD_W + 12)
	var prompt := "P1 A/D + SPACE/J   P2 ARROWS + ENTER" if Game.mode == Game.Mode.COOP else "A/D SELECT   SPACE / ENTER  GO!   ESC BACK"
	_prompt = UiKit.centered(_ui, prompt, PixelFont.Style.SILVER, 1, 342)
	_select(index, false)
	AudioManager.play_bgm(&"char_select")


func selected_id() -> StringName:
	return Characters.ORDER[index]


func selected_id2() -> StringName:
	return Characters.ORDER[index2]


func _card_x(i: int) -> float:
	return 20.0 + i * (CARD_W + 15.0)


func _select(i: int, sound := true) -> void:
	if p1_confirmed:
		return
	index = posmod(i, Characters.ORDER.size())
	_refresh_previews(sound)


func _select_p2(i: int, sound := true) -> void:
	if p2_confirmed:
		return
	index2 = posmod(i, Characters.ORDER.size())
	_refresh_previews(sound)


func _refresh_previews(sound: bool) -> void:
	for k in _previews.size():
		var p1_on := k == index
		var p2_on := Game.mode == Game.Mode.COOP and k == index2
		var on := p1_on or p2_on
		_previews[k].modulate = Color.WHITE if on else Color(0.45, 0.45, 0.55)
		if p1_on and p1_confirmed or p2_on and p2_confirmed:
			_previews[k].play(&"aim_up")
		elif on:
			_previews[k].play(&"run")
		else:
			_previews[k].play(&"idle")
			_previews[k].pause()
	if sound:
		AudioManager.play_sfx(&"ui_move")


func _unhandled_input(event: InputEvent) -> void:
	if confirmed:
		return
	if event.is_action_pressed(&"back"):
		Game.goto(Game.SCENE_MENU)
		get_viewport().set_input_as_handled()
		return
	if Game.mode == Game.Mode.COOP:
		var handled := false
		if not p1_confirmed:
			if event.is_action_pressed(&"move_left"):
				_select(index - 1)
				handled = true
			elif event.is_action_pressed(&"move_right"):
				_select(index + 1)
				handled = true
			elif event.is_action_pressed(&"jump") or event.is_action_pressed(&"shoot"):
				_confirm_player(0)
				handled = true
		if not p2_confirmed:
			if event.is_action_pressed(&"p2_move_left"):
				_select_p2(index2 - 1)
				handled = true
			elif event.is_action_pressed(&"p2_move_right"):
				_select_p2(index2 + 1)
				handled = true
			elif event.is_action_pressed(&"p2_shoot"):
				_confirm_player(1)
				handled = true
		if handled:
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"move_left"):
		_select(index - 1)
	elif event.is_action_pressed(&"move_right"):
		_select(index + 1)
	elif event.is_action_pressed(&"start") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"shoot") \
			or (event is InputEventMouseButton and event.pressed):
		confirm()
	else:
		return
	get_viewport().set_input_as_handled()


func confirm() -> void:
	if confirmed:
		return
	p1_confirmed = true
	Game.character_id = selected_id()
	if Game.mode == Game.Mode.COOP:
		_refresh_previews(false)
		_prompt.text = "P1 READY!  P2 SELECT / ENTER" if not p2_confirmed else "BOTH PLAYERS READY!"
		_prompt.style = PixelFont.Style.GOLD
		AudioManager.play_sfx(&"ui_confirm")
		if p2_confirmed:
			await _start_level()
		return
	AudioManager.play_sfx(&"ui_confirm")
	await _start_level()


func _confirm_player(player_id: int) -> void:
	if player_id == 0:
		if p1_confirmed:
			return
		p1_confirmed = true
		Game.character_id = selected_id()
	else:
		if p2_confirmed:
			return
		p2_confirmed = true
		Game.p2_character = selected_id2()
	_refresh_previews(false)
	AudioManager.play_sfx(&"ui_confirm")
	if p1_confirmed and p2_confirmed:
		_prompt.text = "BOTH PLAYERS READY!"
		_prompt.style = PixelFont.Style.GOLD
		await _start_level()
	else:
		_prompt.text = "P1 READY!  P2 SELECT / ENTER" if p1_confirmed else "P2 READY!  P1 SELECT / J"
		_prompt.style = PixelFont.Style.GOLD


func _start_level() -> void:
	if confirmed:
		return
	confirmed = true
	Game.character_id = selected_id()
	if Game.mode == Game.Mode.COOP:
		Game.p2_character = selected_id2()
	_refresh_previews(false)
	_prompt.text = "%s  READY!" % Characters.get_data(selected_id())["name"] if Game.mode == Game.Mode.SOLO else "CO-OP  READY!"
	_prompt.style = PixelFont.Style.GOLD
	await get_tree().create_timer(0.7).timeout
	Game.intro_drop = true
	Game.goto(Game.SCENE_LEVEL)


func _process(delta: float) -> void:
	_t += delta
	_panel.queue_redraw()


func _draw_cards() -> void:
	for i in Characters.ORDER.size():
		var id := Characters.ORDER[i]
		var c := Characters.get_data(id)
		var r := Rect2(_card_x(i), CARD_Y, CARD_W, CARD_H)
		var p1_on := i == index
		var p2_on := Game.mode == Game.Mode.COOP and i == index2
		var on := p1_on or p2_on
		var accent: Color = c["accent"]
		if on:
			var pulse := 2.0 + (1.0 if fmod(_t, 0.5) < 0.25 or confirmed and fmod(_t, 0.1) < 0.05 else 0.0)
			var glow := UiKit.bevel_points(r.grow(pulse + 1.0), 11.0)
			_panel.draw_colored_polygon(glow, Color(Color("d06aff") if p2_on and not p1_on else accent, 0.35))
		var card_accent := accent if p1_on else Color("d06aff") if p2_on else Color(UiKit.NEON_CYAN, 0.45)
		UiKit.bevel_panel(_panel, r, card_accent, 10.0,
			UiKit.PANEL_FILL_SOLID if on else UiKit.PANEL_FILL)
		# Spotlight floor under the agent.
		_panel.draw_rect(Rect2(r.position.x + 50, CARD_Y + 128, CARD_W - 100, 3), Color(c["accent"], 0.6 if on else 0.2))
		# Stat bars.
		var stats := [
			float(c["max_health"]) / STAT_MAX["life"], float(c["speed"]) / STAT_MAX["speed"],
			float(c["grenades"]) / STAT_MAX["bomb"], float(c["ai_gain"]) / STAT_MAX["ai"],
		]
		for k in 4:
			var bar := Rect2(r.position.x + 62, CARD_Y + 167 + k * 13, 112, 6)
			if k == 0:
				# Life as slanted segments, like the in-game LIFE bar.
				var n: int = c["max_health"]
				var sw := floorf((bar.size.x - (STAT_MAX["life"] - 1) * 3.0) / STAT_MAX["life"])
				for s in STAT_MAX["life"]:
					UiKit.slant_bar(_panel, Rect2(bar.position.x + s * (sw + 3.0), bar.position.y, sw, bar.size.y),
						1.0 if s < n else 0.0, UiKit.NEON_GREEN, 0, 2.0)
			elif k == 3:
				var rate_bar := Rect2(bar.position.x + 2.0, bar.position.y, 76.0, bar.size.y)
				var col: Color = UiKit.NEON_CYAN if on else Color("8a94ac")
				UiKit.slant_bar(_panel, rate_bar, stats[k], col, 0, 2.0)
				_panel.draw_texture(UiKit.text_tex(String(c.get("ai_rate_label", "1.0X")), PixelFont.Style.GOLD if on else PixelFont.Style.SILVER), Vector2(rate_bar.end.x + 6.0, bar.position.y - 2.0))
			else:
				var col: Color = c["accent"] if on else Color("8a94ac")
				UiKit.slant_bar(_panel, bar, stats[k], col, 0, 2.0)
	# Independent selection arrows.
	var ax := _card_x(index) + CARD_W * 0.5
	var bob := 2.0 * sin(_t * 8.0)
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(ax - 8, 40 + bob), Vector2(ax + 8, 40 + bob), Vector2(ax, 48 + bob)]), Color("ffd24a"))
	if Game.mode == Game.Mode.COOP:
		var ax2 := _card_x(index2) + CARD_W * 0.5
		_panel.draw_colored_polygon(PackedVector2Array([Vector2(ax2 - 8, 296 - bob), Vector2(ax2 + 8, 296 - bob), Vector2(ax2, 288 - bob)]), Color("d06aff"))
