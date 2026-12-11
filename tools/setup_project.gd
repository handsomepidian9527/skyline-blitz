extends SceneTree
## One-shot project setup: writes the input map and physics layer names into project.godot.
## Run: godot --headless --path . -s tools/setup_project.gd

const LAYER_NAMES := {
	1: "world",
	2: "platform",
	3: "player",
	4: "enemy",
	5: "player_projectile",
	6: "enemy_projectile",
	7: "pickup",
	8: "hazard",
}


func _initialize() -> void:
	var actions := {
		"move_left": [_key(KEY_A), _key(KEY_LEFT), _joy_button(JOY_BUTTON_DPAD_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT), _joy_button(JOY_BUTTON_DPAD_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)],
		"move_up": [_key(KEY_W), _key(KEY_UP), _joy_button(JOY_BUTTON_DPAD_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_down": [_key(KEY_S), _key(KEY_DOWN), _joy_button(JOY_BUTTON_DPAD_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)],
		"jump": [_key(KEY_SPACE), _joy_button(JOY_BUTTON_A)],
		"shoot": [_key(KEY_J), _mouse(MOUSE_BUTTON_LEFT), _joy_button(JOY_BUTTON_X)],
		"grenade": [_key(KEY_Q), _mouse(MOUSE_BUTTON_RIGHT), _joy_button(JOY_BUTTON_B)],
		"overdrive": [_key(KEY_E), _joy_button(JOY_BUTTON_Y)],
		"start": [_key(KEY_ENTER), _key(KEY_KP_ENTER), _joy_button(JOY_BUTTON_START)],
		"pause": [_key(KEY_K), _joy_button(JOY_BUTTON_BACK)],
		"back": [_key(KEY_ESCAPE)],
		"crt_filter": [_key(KEY_F2)],
		"mute": [_key(KEY_M)],
		"p2_move_left": [_key(KEY_LEFT)],
		"p2_move_right": [_key(KEY_RIGHT)],
		"p2_move_up": [_key(KEY_UP)],
		"p2_move_down": [_key(KEY_DOWN)],
		"p2_jump": [_key(KEY_KP_0), _key(KEY_CTRL)],
		"p2_shoot": [_key(KEY_ENTER), _key(KEY_KP_1)],
		"p2_grenade": [_key(KEY_SHIFT), _key(KEY_KP_2)],
		"p2_overdrive": [_key(KEY_SLASH), _key(KEY_KP_3)],
	}
	for action: String in actions:
		for e: InputEvent in actions[action]:
			e.device = -1  # match every device (editor default)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.5, "events": actions[action]})
	for layer: int in LAYER_NAMES:
		ProjectSettings.set_setting("layer_names/2d_physics/layer_%d" % layer, LAYER_NAMES[layer])
	var err := ProjectSettings.save()
	print("setup_project: saved project.godot (err=%d)" % err)
	quit(err)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _joy_button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
