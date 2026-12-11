class_name ActDirector
extends Node
## Splits the stage into 3 acts by world x. Crossing an act line slides in the HUD chapter
## banner ("ACT 2 // NIGHT SKYWAY") and cross-fades the sky + parallax layers and the world
## tint to that act's look. Act 3 adds the red alert-light siren overlay.

signal act_changed(index: int)

const FADE_TIME := 1.6
const GRADE_SHADER := preload("res://assets/shaders/arcade_grade.gdshader")
const GRADE_TINTS := [Color(1.0, 0.98, 0.94), Color(0.94, 0.98, 1.0), Color(1.0, 0.94, 0.92)]
const ACTS := [
	{"x": -INF, "name": "SUNSET STREET", "theme": 0, "tint": Color(1.0, 0.97, 0.93), "style": PixelFont.Style.GOLD},
	{"x": 3000.0, "name": "NIGHT SKYWAY", "theme": 1, "tint": Color(0.86, 0.9, 1.0), "style": PixelFont.Style.CYAN},
	{"x": 5850.0, "name": "RED ALERT CORE", "theme": 2, "tint": Color(1.0, 0.84, 0.82), "style": PixelFont.Style.RED},
]
const THEME_SUFFIX := ["", "_1", "_2"]

var act := -1
## False while the intro drop plays: the chapter banner waits for show_banner().
var banner_enabled := true
var level: Node
var player: Node2D
var _sky: TextureRect
var _sky_next: TextureRect
var _layers: Array[Sprite2D] = []
var _layer_next: Array[Sprite2D] = []
var _tint: CanvasModulate
var _siren: ColorRect
var _siren_tw: Tween
var _fade_tw: Tween
var _grade: ShaderMaterial


func setup(level_root: Node, hero: Node2D) -> void:
	level = level_root
	player = hero
	_sky = level.get_node_or_null(^"SkyLayer/Sky") as TextureRect
	if _sky:
		_sky_next = _sky.duplicate() as TextureRect
		_sky_next.name = "SkyNext"
		_sky_next.modulate.a = 0.0
		_sky.get_parent().add_child(_sky_next)
	for path: NodePath in [^"FarCity/Sprite2D", ^"MidIndustrial/Sprite2D"]:
		var s := level.get_node_or_null(path) as Sprite2D
		if s == null:
			continue
		var n := s.duplicate() as Sprite2D
		n.name = "Next"
		n.modulate.a = 0.0
		s.get_parent().add_child(n)
		_layers.append(s)
		_layer_next.append(n)
	_tint = CanvasModulate.new()
	_tint.name = "ActTint"
	level.add_child(_tint)
	var grade_layer := CanvasLayer.new()
	grade_layer.name = "WorldGrade"
	grade_layer.layer = 8
	level.add_child(grade_layer)
	var grade_rect := ColorRect.new()
	grade_rect.size = UiKit.SCREEN
	grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade = ShaderMaterial.new()
	_grade.shader = GRADE_SHADER
	grade_rect.material = _grade
	grade_layer.add_child(grade_rect)
	var layer := CanvasLayer.new()
	layer.name = "SirenLayer"
	layer.layer = 9
	level.add_child(layer)
	_siren = ColorRect.new()
	_siren.name = "Siren"
	_siren.color = Color(1.0, 0.08, 0.04, 0.0)
	_siren.size = UiKit.SCREEN
	_siren.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_siren)
	enter_act(act_for_x(player.global_position.x if player else 0.0), false)


static func act_for_x(x: float) -> int:
	var idx := 0
	for i in ACTS.size():
		if x >= float(ACTS[i]["x"]):
			idx = i
	return idx


func theme() -> int:
	return int(ACTS[maxi(act, 0)]["theme"])


func is_siren_on() -> bool:
	return _siren != null and _siren_tw != null and _siren_tw.is_valid()


func _physics_process(_delta: float) -> void:
	if Game.mode == Game.Mode.COOP:
		var leader := _leader_player()
		if leader == null:
			return
		player = leader
	if player == null or not is_instance_valid(player):
		return
	var want := act_for_x(player.global_position.x)
	if want > act and not (want == 1 and _tank_boss_alive()):
		enter_act(want, true)


func _leader_player() -> Player:
	var leader: Player
	for candidate in get_tree().get_nodes_in_group(&"player"):
		if candidate is Player and not candidate.is_dead and not candidate.downed:
			if leader == null or candidate.global_position.x > leader.global_position.x:
				leader = candidate
	return leader


func _tank_boss_alive() -> bool:
	for boss in get_tree().get_nodes_in_group(&"boss_tank"):
		if is_instance_valid(boss) and boss is BossTank and boss.state not in [BossTank.State.DORMANT, BossTank.State.DEAD]:
			return true
	return false


func enter_act(index: int, animate: bool) -> void:
	if index == act:
		return
	act = index
	var data: Dictionary = ACTS[index]
	var t := int(data["theme"])
	_grade.set_shader_parameter(&"scene_tint", GRADE_TINTS[t])
	var sfx: String = THEME_SUFFIX[t]
	var sky_tex := load("res://assets/backgrounds/sky%s.png" % sfx) as Texture2D
	var tex := [load("res://assets/backgrounds/far_city%s.png" % sfx), load("res://assets/backgrounds/mid_industrial%s.png" % sfx)]
	if _fade_tw:
		_fade_tw.kill()
	if animate:
		_fade_tw = create_tween().set_parallel()
		if _sky:
			_sky_next.texture = sky_tex
			_sky_next.modulate.a = 0.0
			_fade_tw.tween_property(_sky_next, "modulate:a", 1.0, FADE_TIME)
		for i in _layers.size():
			_layer_next[i].texture = tex[i]
			_layer_next[i].modulate.a = 0.0
			_fade_tw.tween_property(_layer_next[i], "modulate:a", 1.0, FADE_TIME)
		_fade_tw.tween_property(_tint, "color", data["tint"], FADE_TIME)
		_fade_tw.chain().tween_callback(_commit.bind(sky_tex, tex))
		AudioManager.play_sfx(&"act_sting")
	else:
		_commit(sky_tex, tex)
		_tint.color = data["tint"]
	_set_siren(t == 2)
	if banner_enabled:
		show_banner()
	act_changed.emit(index)


## Slides in the chapter banner of the current act.
func show_banner() -> void:
	if act < 0:
		return
	var data: Dictionary = ACTS[act]
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud and hud.has_method("show_act_banner"):
		hud.show_act_banner(act + 1, data["name"], data["style"])


func _commit(sky_tex: Texture2D, tex: Array) -> void:
	if _sky:
		_sky.texture = sky_tex
		_sky_next.modulate.a = 0.0
	for i in _layers.size():
		_layers[i].texture = tex[i]
		_layer_next[i].modulate.a = 0.0


func _set_siren(on: bool) -> void:
	if _siren_tw:
		_siren_tw.kill()
		_siren_tw = null
	if not on:
		_siren.color.a = 0.0
		return
	_siren_tw = create_tween().set_loops()
	_siren_tw.tween_property(_siren, "color:a", 0.13, 0.55)
	_siren_tw.tween_property(_siren, "color:a", 0.0, 0.55)
