extends CanvasLayer
## Global screen effects, registered as the "ScreenFx" autoload (above every scene, works
## while paused): the F2 CRT scanline filter and small status toasts ("SOUND OFF").

## Flip to true to ship with the CRT filter on (e.g. for the expo cabinet).
const CRT_DEFAULT_ON := false
const CRT_SHADER := preload("res://assets/shaders/crt_scanlines.gdshader")
const TOAST_TIME := 1.3
const TOAST_Y := 304.0

var crt_enabled := CRT_DEFAULT_ON
var _overlay: ColorRect
var _toast: PixelLabel
var _toast_plate: ColorRect
var _toast_t := 0.0
var _slow_mo_generation := 0
var _rewind_overlay: ColorRect
var _rewind_left := 0.0
var _rewind_duration := 0.0
var _combo_edges: Array[ColorRect] = []
var _combo_flash_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_toast_plate = ColorRect.new()
	_toast_plate.name = &"ToastPlate"
	_toast_plate.color = Color(0.02, 0.02, 0.06, 0.8)
	_toast_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_plate.visible = false
	add_child(_toast_plate)
	_toast = PixelLabel.new()
	_toast.name = &"Toast"
	_toast.text = ""
	_toast.style = PixelFont.Style.CYAN
	_toast.visible = false
	add_child(_toast)
	_overlay = ColorRect.new()
	_overlay.name = &"CRTOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = crt_enabled
	var shader_material := ShaderMaterial.new()
	shader_material.shader = CRT_SHADER
	_overlay.material = shader_material
	add_child(_overlay)
	_rewind_overlay = ColorRect.new()
	_rewind_overlay.name = &"RewindFlash"
	_rewind_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rewind_overlay.color = Color(0.35, 0.85, 1.0, 0.0)
	_rewind_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewind_overlay.visible = false
	_rewind_overlay.z_index = 2
	add_child(_rewind_overlay)
	for rect in [Rect2(0, 0, 640, 10), Rect2(0, 350, 640, 10), Rect2(0, 0, 10, 360), Rect2(630, 0, 10, 360)]:
		var edge := ColorRect.new()
		edge.position = rect.position
		edge.size = rect.size
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.color = Color(1.0, 0.55, 0.15, 0.0)
		add_child(edge)
		_combo_edges.append(edge)
	AudioManager.mute_changed.connect(func(muted: bool) -> void: toast("SOUND OFF" if muted else "SOUND ON"))


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"crt_filter") and not event.is_echo():
		toggle_crt()
		toast("CRT FILTER ON" if crt_enabled else "CRT FILTER OFF")
		get_viewport().set_input_as_handled()


func toggle_crt() -> bool:
	crt_enabled = not crt_enabled
	_overlay.visible = crt_enabled
	return crt_enabled


func slow_mo(scale := 0.3, real_seconds := 2.5) -> void:
	_slow_mo_generation += 1
	var generation := _slow_mo_generation
	Game.set_time_scale(clampf(scale, 0.05, 1.0))
	var timer := get_tree().create_timer(maxf(real_seconds, 0.05), true, false, true)
	timer.timeout.connect(func() -> void:
		if generation == _slow_mo_generation:
			Game.set_time_scale(1.0))


func cancel_slow_mo() -> void:
	_slow_mo_generation += 1
	Game.set_time_scale(1.0)


func combo_flash() -> void:
	_combo_flash_left = 0.22
	AudioManager.play_sfx(&"combo_rise", 0.0)


func rewind_flash(duration := 0.35) -> void:
	_rewind_duration = maxf(duration, 0.05)
	_rewind_left = _rewind_duration
	_rewind_overlay.visible = true
	_rewind_overlay.color.a = 0.28


func is_rewind_flash_active() -> bool:
	return _rewind_left > 0.0


## Small status line at the bottom of the screen for a moment.
func toast(text: String) -> void:
	_toast.text = text
	var w := _toast.custom_minimum_size
	_toast.position = Vector2(roundf((640.0 - w.x) * 0.5), TOAST_Y)
	_toast_plate.position = _toast.position - Vector2(8, 4)
	_toast_plate.size = w + Vector2(16, 8)
	_toast_t = TOAST_TIME


func get_toast_text() -> String:
	return _toast.text if _toast_t > 0.0 else ""


func _process(delta: float) -> void:
	if _combo_flash_left > 0.0:
		_combo_flash_left = maxf(0.0, _combo_flash_left - delta / maxf(Engine.time_scale, 0.01))
		for edge in _combo_edges:
			edge.color.a = 0.65 * _combo_flash_left / 0.22
	if _toast_t > 0.0:
		_toast_t -= delta / maxf(Engine.time_scale, 0.01)
	var on := _toast_t > 0.0
	_toast.visible = on
	_toast_plate.visible = on
	if _rewind_left > 0.0:
		_rewind_left -= delta / maxf(Engine.time_scale, 0.01)
		_rewind_overlay.color.a = 0.28 * clampf(_rewind_left / _rewind_duration, 0.0, 1.0)
		_rewind_overlay.visible = _rewind_left > 0.0


func _exit_tree() -> void:
	cancel_slow_mo()
