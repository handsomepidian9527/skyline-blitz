extends CanvasLayer
## v4 HUD, "Neo-Geo arcade x esports cyber": dark semi-transparent beveled glass panels with
## thin glowing cyan / gold borders.
##   STATUS panel (top-left, cyan): 1UP + big score (+ multiplier), LIFE bar + JVM shield pips,
##     VIBE CODING (AI drone) energy bar with an "E READY" hint.
##   ARMS panel (gold): weapon name, ammo, BOMB count with a grenade icon.
##   Buff rows under STATUS (Py-Slug HP, Java loading, Kotlin / Java timers).
##   Mission tag (top-right), FTJ! -> prompt, ACT chapter banner sliding across the top,
##   big announcer callouts ("VIBE CODING!"), WARNING!, boss HP bar, MISSION COMPLETE!.
##   HIT COMBO counter (right side, under the FTJ prompt): "N HIT COMBO!" pops bigger on
##     every kill, with the kill-score multiplier and the remaining combo window as a bar.

const SHIELD := Color("8ff4ff")
const CYAN := UiKit.NEON_CYAN
const GOLD := UiKit.NEON_GOLD

const STATUS_BOX := Rect2(4, 4, 206, 52)
const ARMS_BOX := Rect2(214, 4, 152, 52)
const SCORE_BOX := Rect2(470, 4, 166, 52)
const P1_COOP_BOX := Rect2(4, 4, 236, 52)
const CENTER_SCORE_BOX := Rect2(244, 4, 152, 52)
const P2_BOX := Rect2(400, 4, 236, 52)
const MISSION_BOX := Rect2(470, 4, 166, 17)
const LIFE_BAR := Rect2(44, 29, 108, 7)
const AI_BAR := Rect2(44, 42, 108, 6)
const SEG_GAP := 3
const BUFF_ORIGIN := Vector2(6, 62)
const BUFF_ROW_H := 19
const BOSS_BAR := Rect2(170, 338, 300, 8)
const WARNING_TIME := 2.4
const FTJ_TIME := 3.5
const FTJ_BLINK := 0.18
const ACT_TIME := 3.2
const ACT_SLIDE := 0.35
const ACT_Y := 64.0
const CALLOUT_TIME := 1.5
const CALLOUT_Y := 104.0
## Right edge / top of the HIT COMBO counter and how long its pop-in scale lasts.
const COMBO_RIGHT := 632.0
## 24 px below the old spot so it clears the ACT chapter banner plate (y 57..89).
const COMBO_Y := 100.0
const COMBO_POP_TIME := 0.2
const COMBO_POP_SCALE := 0.7
const COMBO_BAR_W := 96.0

const ICONS := {
	&"python": preload("res://assets/sprites/items/icon_python.png"),
	&"java": preload("res://assets/sprites/items/icon_java.png"),
	&"kotlin": preload("res://assets/sprites/items/icon_kotlin.png"),
}
const GRENADE_ICON := preload("res://assets/sprites/items/grenade.png")
const FLAME_ARROW := preload("res://assets/sprites/fx/flame_arrow_frames.tres")

var _health := 5
var _max_health := 5
var _shield := 0
var _shake := 0.0
var _blink := 0.0
var _ftj_t := 0.0
var _player: Player
var _player2: Player
var _p1_downed := false
var _p2_downed := false
var _p2_health := 5
var _p2_max_health := 5
var _p2_shield := 0
var _p2_zombie_hp := 0
var _p2_zombie_max := 3
var _p2_energy := 0.0
var _p2_overdrive := false
var _p2_ammo := -1
var _p2_weapon_name := "PISTOL"
var _p2_weapon_color := Color.WHITE
var _p2_grenades := 0
var _energy := 0.0
var _overdrive := false
var _layout_coop := false
var _warning_t := 0.0
var _boss: EnemyBase
var _boss_ratio := 1.0
var _boss_shown := 0.0
var _mission := false
var _ai_hint: PixelLabel
var _warning_label: PixelLabel
var _boss_label: PixelLabel
var _mission_label: PixelLabel
var _mission_sub: PixelLabel
var _banner_label: PixelLabel
var _banner_t := 0.0
var _mission_tag: PixelLabel
var _next_label: PixelLabel
var _act_label: PixelLabel
var _act_t := 0.0
var _act_style: PixelFont.Style = PixelFont.Style.GOLD
var _callout_label: PixelLabel
var _callout_t := 0.0
var _callout_big := false
var _combo := 0
var _combo_pop := 0.0
var _combo_label: PixelLabel
var _combo_mult: PixelLabel
var _weapon_color := Color.WHITE
var _in_tank := false
var _zombie_hp := 0
var _zombie_max := 3
var _tank_hp := 0
var _tank_max := 3

@onready var _panel: Control = $Root/Panel
@onready var _one_up: PixelLabel = $Root/OneUp
@onready var _score_label: PixelLabel = $Root/Score
@onready var _mult_label: PixelLabel = $Root/Multiplier
@onready var _arms_value: PixelLabel = $Root/ArmsValue
@onready var _bomb_value: PixelLabel = $Root/BombValue
@onready var _weapon_label: PixelLabel = $Root/WeaponName
@onready var _ftj: Control = $Root/FTJ
@onready var _ftj_arrow: AnimatedSprite2D = $Root/FTJ/Arrow
@onready var _fx: Control = $Root/Fx


func _ready() -> void:
	add_to_group(&"hud")
	_panel.draw.connect(_draw_panel)
	_fx.draw.connect(_draw_fx)
	_ai_hint = _make_label("E READY", PixelFont.Style.GOLD, 1, Vector2(156, 40))
	_warning_label = _make_label("WARNING!", PixelFont.Style.RED, 3, Vector2(0, 130))
	_center(_warning_label)
	_boss_label = _make_label("LEGACY CODE MECH", PixelFont.Style.RED, 1, Vector2(BOSS_BAR.position.x, BOSS_BAR.position.y - 13))
	_mission_label = _make_label("MISSION COMPLETE!", PixelFont.Style.GOLD, 3, Vector2(138, 128))
	_mission_sub = _make_label("LEGACY CODE DEPRECATED", PixelFont.Style.SILVER, 1, Vector2(243, 168))
	_banner_label = _make_label("", PixelFont.Style.GOLD, 2, Vector2(0, 112))
	_next_label = _make_label("", PixelFont.Style.CYAN, 1, Vector2(0, 192))
	_mission_tag = _make_label("MISSION %d" % Game.mission, PixelFont.Style.CYAN, 1, Vector2(SCORE_BOX.position.x + 8, 9))
	_mission_tag.align = PixelLabel.Align.LEFT
	_mission_tag.size = Vector2(92, 11)
	_mission_tag.visible = true
	_act_label = _make_label("", PixelFont.Style.GOLD, 2, Vector2(0, ACT_Y))
	_callout_label = _make_label("", PixelFont.Style.GOLD, 3, Vector2(0, CALLOUT_Y))
	_combo_label = _make_label("", PixelFont.Style.GOLD, 2, Vector2(0, COMBO_Y))
	_combo_mult = _make_label("", PixelFont.Style.CYAN, 1, Vector2(0, COMBO_Y + 30.0))
	Game.combo_changed.connect(_on_combo_changed)
	_on_combo_changed(Game.combo, Game.combo_multiplier())
	Game.mission_complete.connect(show_mission_complete)
	_ftj.visible = false
	_ftj.position = Vector2(476.0, 62.0)
	_ftj_arrow.sprite_frames = FLAME_ARROW
	Game.score_changed.connect(_on_score_changed)
	_on_score_changed(Game.score, Game.score_multiplier)
	for candidate in get_tree().get_nodes_in_group(&"player"):
		if candidate is Player and candidate.player_index == 0:
			bind(candidate)
			break
	_apply_layout()


func bind(player: Node) -> void:
	_player = player as Player
	player.health_changed.connect(_on_health_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	player.grenades_changed.connect(_on_grenades_changed)
	player.shield_changed.connect(func(c: int) -> void: _shield = c)
	if player.has_signal(&"downed_changed"):
		player.downed_changed.connect(func(d: bool) -> void: _p1_downed = d)
	player.zombie_changed.connect(func(hp: int, m: int) -> void:
		_zombie_hp = hp
		_zombie_max = m)
	player.tank_changed.connect(func(hp: int, m: int) -> void:
		_in_tank = hp > 0
		_tank_hp = hp
		_tank_max = m)
	if _player:
		_health = _player.health
		_max_health = _player.max_health
		_p1_downed = _player.downed
		_bomb_value.text = str(_player.grenades)
	if _player and _player.weapons.current:
		_on_weapon_changed(_player.weapons.current, _player.weapons.ammo)
	if _player and _player.drone:
		_player.drone.energy_changed.connect(func(e: float, m: float) -> void: _energy = e / m)
		_player.drone.overdrive_changed.connect(func(on: bool) -> void: _overdrive = on)
	_apply_layout()


func bind_second(player: Player) -> void:
	_player2 = player
	player.health_changed.connect(_on_p2_health_changed)
	player.weapon_changed.connect(_on_p2_weapon_changed)
	player.ammo_changed.connect(_on_p2_ammo_changed)
	player.grenades_changed.connect(_on_p2_grenades_changed)
	player.shield_changed.connect(func(c: int) -> void: _p2_shield = c)
	if player.has_signal(&"downed_changed"):
		player.downed_changed.connect(func(d: bool) -> void: _p2_downed = d)
	player.zombie_changed.connect(func(hp: int, m: int) -> void:
		_p2_zombie_hp = hp
		_p2_zombie_max = m)
	if player.drone:
		player.drone.energy_changed.connect(func(e: float, m: float) -> void: _p2_energy = e / m)
		player.drone.overdrive_changed.connect(func(on: bool) -> void: _p2_overdrive = on)
	_p2_downed = player.downed
	_on_p2_health_changed(player.health, player.max_health)
	_on_p2_weapon_changed(player.weapons.current, player.weapons.ammo)
	_on_p2_grenades_changed(player.grenades)
	_apply_layout()


func _apply_layout() -> void:
	if not is_node_ready():
		return
	var coop := is_p2_panel_showing()
	_layout_coop = coop
	if coop:
		_one_up.position = Vector2(P1_COOP_BOX.position.x + 6.0, 9.0)
		_weapon_label.position = Vector2(P1_COOP_BOX.position.x + 43.0, 9.0)
		_arms_value.pixel_scale = 1
		_arms_value.align = PixelLabel.Align.RIGHT
		_arms_value.size = Vector2(30.0, 11.0)
		_arms_value.position = Vector2(P1_COOP_BOX.position.x + 166.0, 9.0)
		_bomb_value.pixel_scale = 1
		_bomb_value.align = PixelLabel.Align.RIGHT
		_bomb_value.size = Vector2(18.0, 11.0)
		_bomb_value.position = Vector2(P1_COOP_BOX.position.x + 212.0, 9.0)
		_ai_hint.position = Vector2(154.0, 40.0)
		_mission_tag.position = Vector2(CENTER_SCORE_BOX.position.x + 8.0, 9.0)
		_mult_label.align = PixelLabel.Align.RIGHT
		_mult_label.size = Vector2(44.0, 11.0)
		_mult_label.position = Vector2(CENTER_SCORE_BOX.end.x - 50.0, 9.0)
		_score_label.align = PixelLabel.Align.CENTER
		_score_label.size = Vector2(CENTER_SCORE_BOX.size.x - 12.0, 22.0)
		_score_label.position = Vector2(CENTER_SCORE_BOX.position.x + 6.0, 28.0)
	else:
		_one_up.position = Vector2(STATUS_BOX.position.x + 8.0, 9.0)
		_weapon_label.position = Vector2(ARMS_BOX.position.x + 18.0, 9.0)
		_arms_value.pixel_scale = 2
		_arms_value.align = PixelLabel.Align.LEFT
		_arms_value.size = Vector2(68.0, 22.0)
		_arms_value.position = Vector2(ARMS_BOX.position.x + 8.0, 35.0)
		_bomb_value.pixel_scale = 2
		_bomb_value.align = PixelLabel.Align.LEFT
		_bomb_value.size = Vector2(36.0, 22.0)
		_bomb_value.position = Vector2(ARMS_BOX.position.x + 106.0, 35.0)
		_ai_hint.position = Vector2(156.0, 40.0)
		_mission_tag.position = Vector2(SCORE_BOX.position.x + 8.0, 9.0)
		_mult_label.align = PixelLabel.Align.RIGHT
		_mult_label.size = Vector2(50.0, 11.0)
		_mult_label.position = Vector2(SCORE_BOX.end.x - 58.0, 9.0)
		_score_label.align = PixelLabel.Align.RIGHT
		_score_label.size = Vector2(108.0, 22.0)
		_score_label.position = Vector2(SCORE_BOX.end.x - 116.0, 28.0)
	_panel.queue_redraw()


func get_panel_rects() -> Dictionary:
	var rects := {
		"one_up": Rect2(_one_up.position, _one_up.custom_minimum_size),
		"score": Rect2(_score_label.position, _score_label.size),
		"mission": Rect2(_mission_tag.position, _mission_tag.custom_minimum_size),
		"weapon": Rect2(_weapon_label.position, _weapon_label.custom_minimum_size),
		"arms": Rect2(_arms_value.position, _arms_value.custom_minimum_size),
		"bomb": Rect2(_bomb_value.position, _bomb_value.custom_minimum_size),
	}
	if is_p2_panel_showing():
		rects["p1_box"] = P1_COOP_BOX
		rects["score_box"] = CENTER_SCORE_BOX
		rects["p2_box"] = P2_BOX
	else:
		rects["p1_box"] = STATUS_BOX
		rects["arms_box"] = ARMS_BOX
		rects["score_box"] = SCORE_BOX
	return rects


func is_p2_panel_showing() -> bool:
	return Game.mode == Game.Mode.COOP and is_instance_valid(_player2)


func _on_p2_health_changed(current: int, maximum: int) -> void:
	_p2_health = current
	_p2_max_health = maximum
	_panel.queue_redraw()


func _on_p2_weapon_changed(weapon: WeaponData, ammo: int) -> void:
	_p2_weapon_name = weapon.display_name.to_upper() if weapon else "PISTOL"
	_p2_weapon_color = weapon.hud_color if weapon else Color.WHITE
	_p2_ammo = ammo
	_panel.queue_redraw()


func _on_p2_ammo_changed(ammo: int) -> void:
	_p2_ammo = ammo
	_panel.queue_redraw()


func _on_p2_grenades_changed(count: int) -> void:
	_p2_grenades = count
	_panel.queue_redraw()


func set_score(value: int) -> void:
	_score_label.text = "%07d" % value


## FUEL THE JET! - blink the go-right prompt.
func show_ftj() -> void:
	_ftj_t = FTJ_TIME
	_ftj.visible = true
	_ftj_arrow.play(&"default")


func is_ftj_showing() -> bool:
	return _ftj_t > 0.0


func show_warning() -> void:
	_warning_t = WARNING_TIME
	AudioManager.play_sfx(&"warning")


func is_warning_showing() -> bool:
	return _warning_t > 0.0


func _boss_bar_rect() -> Rect2:
	if Game.demo_mode:
		return Rect2(BOSS_BAR.position.x, 290.0, BOSS_BAR.size.x, BOSS_BAR.size.y)
	return BOSS_BAR


func show_boss_bar(boss: EnemyBase) -> void:
	_boss = boss
	var bar := _boss_bar_rect()
	_boss_label.text = boss.boss_title if not boss.boss_title.is_empty() else "LEGACY CODE MECH"
	_center(_boss_label)
	_boss_label.position.y = bar.position.y - 13.0
	_boss_ratio = float(boss.hp) / boss.max_hp
	_boss_shown = 0.0
	boss.hp_changed.connect(func(hp: int, m: int) -> void: _boss_ratio = float(hp) / m)
	var help := get_node_or_null(^"Help")
	if help:
		help.visible = false


func is_boss_bar_showing() -> bool:
	return _boss != null and _boss_label.visible


func show_mission_complete() -> void:
	_mission = true
	_boss = null
	_mission_label.text = "MISSION %d COMPLETE!" % Game.mission
	_center(_mission_label)
	_mission_sub.text = "LEGACY CODE DEPRECATED"
	_center(_mission_sub)
	AudioManager.play_sfx(&"mission_complete")


## Bonus line + "next mission" prompt under MISSION n COMPLETE!.
func show_mission_summary(bonus_total: int, next_mission: int) -> void:
	_mission_sub.text = "BONUS +%d" % bonus_total
	_mission_sub.style = PixelFont.Style.GOLD
	_center(_mission_sub)
	_next_label.text = "MISSION %d NEXT  SPACE TO GO" % next_mission
	_center(_next_label)
	_next_label.visible = true


func is_next_prompt_showing() -> bool:
	return _next_label.visible


func is_mission_complete_showing() -> bool:
	return _mission_label.visible


## Big centered banner ("MISSION 1 START!") for `seconds`.
func show_banner(text: String, seconds := 2.0, style := PixelFont.Style.GOLD) -> void:
	_banner_label.text = text
	_banner_label.style = style
	_center(_banner_label)
	_banner_t = seconds


func is_banner_showing() -> bool:
	return _banner_t > 0.0


## Chapter banner "ACT n // NAME": slides in from the right below the top panels, holds,
## then slides out to the left.
func show_act_banner(number: int, act_name: String, style := PixelFont.Style.GOLD) -> void:
	_act_label.text = "ACT %d // %s" % [number, act_name]
	_act_label.style = style
	_act_style = style
	_center(_act_label)
	_act_t = ACT_TIME


func is_act_banner_showing() -> bool:
	return _act_t > 0.0


func get_act_text() -> String:
	return _act_label.text


## Arcade announcer callout ("NESTED SHOTGUN!"): big text that punches in and fades.
## `big` = VIBE CODING! (4x, screen flash + shake).
func show_callout(text: String, style := PixelFont.Style.GOLD, big := false) -> void:
	_callout_label.text = text
	_callout_label.style = style
	_callout_big = big
	_callout_label.pixel_scale = 4 if big else 3
	if _callout_label.custom_minimum_size.x > 620.0:
		_callout_label.pixel_scale = 2
	_center(_callout_label)
	_callout_label.position.y = CALLOUT_Y - (8.0 if big else 0.0)
	_callout_label.pivot_offset = _callout_label.custom_minimum_size * 0.5
	_callout_t = CALLOUT_TIME + (0.4 if big else 0.0)
	if big:
		_shake = 0.35


func is_callout_showing() -> bool:
	return _callout_t > 0.0


func get_callout_text() -> String:
	return _callout_label.text


func is_combo_showing() -> bool:
	return _combo >= 2


func get_combo_text() -> String:
	return _combo_label.text if _combo >= 2 else ""


func get_combo_multiplier_text() -> String:
	return _combo_mult.text if _combo >= 2 else ""


## Current draw scale of the combo text (1.0 at rest, bigger right after a kill).
func get_combo_scale() -> float:
	return _combo_label.scale.x


func _center(l: PixelLabel) -> void:
	l.position.x = roundf((640.0 - l.custom_minimum_size.x) * 0.5)


func _make_label(text: String, style: PixelFont.Style, px: int, at: Vector2) -> PixelLabel:
	var l := PixelLabel.new()
	l.text = text
	l.style = style
	l.pixel_scale = px
	l.position = at
	l.visible = false
	$Root.add_child(l)
	return l


func _process(delta: float) -> void:
	_blink += delta
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
	_panel.position = Vector2(randi_range(-1, 1), randi_range(-1, 1)) if _shake > 0.0 else Vector2.ZERO
	_panel.queue_redraw()
	_fx.queue_redraw()
	if _ftj_t > 0.0:
		_ftj_t -= delta
		_ftj.visible = _ftj_t > 0.0 and fmod(_ftj_t, FTJ_BLINK * 2.0) > FTJ_BLINK * 0.6
		_ftj_arrow.position.x = 112.0 + 4.0 * sin(_blink * 18.0)
	_ai_hint.visible = _energy >= 1.0 and not _overdrive and fmod(_blink, 0.6) < 0.4
	if _overdrive:
		_ai_hint.visible = true
		_ai_hint.text = "VIBE!"
	else:
		_ai_hint.text = "E READY"
	if _warning_t > 0.0:
		_warning_t -= delta
	_warning_label.visible = _warning_t > 0.0 and fmod(_warning_t, 0.4) > 0.14
	if _boss and is_instance_valid(_boss):
		_boss_shown = minf(_boss_shown + delta * 0.8, 1.0)  # bar fills in on entry
	_boss_label.visible = _boss != null and is_instance_valid(_boss)
	_mission_label.visible = _mission
	if _banner_t > 0.0:
		_banner_t -= delta
	_banner_label.visible = _banner_t > 0.0 and _callout_t <= 0.0 and (_banner_t > 0.6 or fmod(_banner_t, 0.16) > 0.08)
	_mission_sub.visible = _mission and fmod(_blink, 1.0) < 0.7
	_update_act(delta)
	_update_callout(delta)
	_update_combo(delta)


func _act_offset() -> float:
	# 0 = fully shown, 1 = hidden above the screen.
	var shown := ACT_TIME - _act_t
	if shown < ACT_SLIDE:
		return 1.0 - ease(shown / ACT_SLIDE, 0.4)
	if _act_t < ACT_SLIDE:
		return 1.0 - ease(_act_t / ACT_SLIDE, 0.4)
	return 0.0


func _update_act(delta: float) -> void:
	if _act_t > 0.0:
		_act_t = maxf(_act_t - delta, 0.0)
	_act_label.visible = _act_t > 0.0
	# Slides in from the right, holds under the top panels, exits to the left.
	var center_x := roundf((640.0 - _act_label.custom_minimum_size.x) * 0.5)
	var off := _act_offset() * 660.0
	_act_label.position.x = center_x + (off if ACT_TIME - _act_t < ACT_SLIDE else -off)
	_act_label.position.y = ACT_Y


func _update_callout(delta: float) -> void:
	if _callout_t > 0.0:
		_callout_t = maxf(_callout_t - delta, 0.0)
	_callout_label.visible = _callout_t > 0.0
	if not _callout_label.visible:
		return
	var total := CALLOUT_TIME + (0.4 if _callout_big else 0.0)
	var age := total - _callout_t
	# Punch in (1.6 -> 1.0), hold, fade out.
	var s := 1.0 + maxf(0.0, 0.6 * (1.0 - age / 0.12))
	_callout_label.scale = Vector2(s, s)
	_callout_label.modulate.a = clampf(_callout_t / 0.3, 0.0, 1.0)
	if _callout_big:
		_callout_label.position.y = CALLOUT_Y - 8.0 + (randi_range(-1, 1) if age < 0.5 else 0)


## HIT COMBO: shown from 2 kills in a row; every new kill pops the text bigger for a moment.
func _on_combo_changed(count: int, multiplier: float) -> void:
	_combo = count
	if count < 2:
		return
	_combo_label.text = "%d HIT COMBO!" % count
	_combo_label.style = PixelFont.Style.RED if count >= 10 else PixelFont.Style.GOLD
	_combo_mult.text = "KILL SCORE %s" % Game.format_multiplier(multiplier)
	_combo_pop = COMBO_POP_TIME


func _update_combo(delta: float) -> void:
	_combo_pop = maxf(_combo_pop - delta, 0.0)
	var on := _combo >= 2
	_combo_label.visible = on
	_combo_mult.visible = on
	if not on:
		_combo_label.scale = Vector2.ONE
		return
	# Anchored to the right edge: the pop grows towards the middle of the screen.
	var sz := _combo_label.custom_minimum_size
	_combo_label.pivot_offset = Vector2(sz.x, sz.y * 0.5)
	_combo_label.position = Vector2(COMBO_RIGHT - sz.x, COMBO_Y)
	var s := 1.0 + COMBO_POP_SCALE * (_combo_pop / COMBO_POP_TIME)
	_combo_label.scale = Vector2(s, s)
	_combo_mult.position = Vector2(COMBO_RIGHT - _combo_mult.custom_minimum_size.x, COMBO_Y + 30.0)


func _on_score_changed(score: int, multiplier: float) -> void:
	set_score(score)
	_mult_label.visible = multiplier > 1.01
	_mult_label.text = Game.format_multiplier(multiplier)


func _on_health_changed(current: int, maximum: int) -> void:
	if current < _health:
		_shake = 0.3
	_health = current
	_max_health = maximum


func _on_weapon_changed(weapon: WeaponData, ammo: int) -> void:
	if weapon == null:
		return
	_weapon_label.text = weapon.display_name
	_weapon_color = weapon.hud_color
	_on_ammo_changed(ammo if weapon.max_ammo >= 0 else -1)


func _on_ammo_changed(ammo: int) -> void:
	_arms_value.text = "INF" if ammo < 0 else str(ammo)


func _on_grenades_changed(count: int) -> void:
	_bomb_value.text = str(count)


# --- Drawing -------------------------------------------------------------------

func _draw_panel() -> void:
	var coop := is_p2_panel_showing()
	if coop != _layout_coop:
		_apply_layout()
	if coop:
		_draw_p1_coop_panel()
		_draw_center_score_panel()
		_draw_p2_panel()
	else:
		_draw_p1_solo_panel()
		_draw_arms()
		_draw_solo_score_panel()
	_draw_buffs()
	_draw_boss_bar()


func _draw_p1_solo_panel() -> void:
	UiKit.bevel_panel(_panel, STATUS_BOX, CYAN)
	var agent := String(Characters.get_data(Game.character_id)["name"]).to_upper()
	_panel.draw_texture(UiKit.text_tex(agent, PixelFont.Style.CYAN), Vector2(44, 9))
	_panel.draw_rect(Rect2(STATUS_BOX.position.x + 8, 23, STATUS_BOX.size.x - 16, 1), Color(CYAN, 0.25))
	_panel.draw_texture(UiKit.text_tex("LIFE", PixelFont.Style.SILVER), Vector2(12, 27))
	_panel.draw_texture(UiKit.text_tex("VIBE", PixelFont.Style.CYAN), Vector2(12, 40))
	_draw_life()
	_draw_shields()
	_draw_ai_energy()


func _draw_solo_score_panel() -> void:
	UiKit.bevel_panel(_panel, SCORE_BOX, CYAN)
	_panel.draw_rect(Rect2(SCORE_BOX.position.x + 8, 23, SCORE_BOX.size.x - 16, 1), Color(CYAN, 0.25))
	_panel.draw_texture(UiKit.text_tex("SCORE", PixelFont.Style.SILVER), Vector2(SCORE_BOX.position.x + 8, 33))


func _draw_p1_coop_panel() -> void:
	UiKit.bevel_panel(_panel, P1_COOP_BOX, CYAN, 4.0)
	var x := P1_COOP_BOX.position.x
	UiKit.slant_rect(_panel, Rect2(x + 34, 10, 6, 7), _weapon_color, 2.0)
	_panel.draw_texture_rect_region(GRENADE_ICON, Rect2(x + 199, 8, 10, 11), Rect2(0, 0, 26, 28))
	_panel.draw_rect(Rect2(x + 6, 23, P1_COOP_BOX.size.x - 12, 1), Color(CYAN, 0.25))
	_panel.draw_texture(UiKit.text_tex("LIFE", PixelFont.Style.SILVER), Vector2(x + 6, 27))
	_panel.draw_texture(UiKit.text_tex("VIBE", PixelFont.Style.CYAN), Vector2(x + 6, 40))
	_draw_life()
	if _p1_downed:
		_panel.draw_texture(UiKit.text_tex("DOWN!", PixelFont.Style.RED), Vector2(x + 154, 27))
	else:
		_draw_shields()
	_draw_ai_energy()


func _draw_center_score_panel() -> void:
	UiKit.bevel_panel(_panel, CENTER_SCORE_BOX, GOLD, 4.0)
	_panel.draw_rect(Rect2(CENTER_SCORE_BOX.position.x + 6, 23, CENTER_SCORE_BOX.size.x - 12, 1), Color(GOLD, 0.25))


func _draw_p2_panel() -> void:
	UiKit.bevel_panel(_panel, P2_BOX, Color("d06aff"), 4.0)
	var x := P2_BOX.position.x
	var weapon := _p2_weapon_name.left(15)
	var ammo := "INF" if _p2_ammo < 0 else str(_p2_ammo)
	_panel.draw_texture(UiKit.text_tex("2UP", PixelFont.Style.MAGENTA), Vector2(x + 6, 9))
	UiKit.slant_rect(_panel, Rect2(x + 34, 10, 6, 7), _p2_weapon_color, 2.0)
	_panel.draw_texture(UiKit.text_tex(weapon, PixelFont.Style.CYAN), Vector2(x + 43, 9))
	var ammo_tex := UiKit.text_tex(ammo, PixelFont.Style.SILVER)
	_panel.draw_texture(ammo_tex, Vector2(x + 196 - ammo_tex.get_width(), 9))
	_panel.draw_texture_rect_region(GRENADE_ICON, Rect2(x + 199, 8, 10, 11), Rect2(0, 0, 26, 28))
	var bomb_tex := UiKit.text_tex("%02d" % _p2_grenades, PixelFont.Style.GOLD)
	_panel.draw_texture(bomb_tex, Vector2(x + 230 - bomb_tex.get_width(), 9))
	_panel.draw_rect(Rect2(x + 6, 23, P2_BOX.size.x - 12, 1), Color(Color("d06aff"), 0.3))
	_panel.draw_texture(UiKit.text_tex("LIFE", PixelFont.Style.SILVER), Vector2(x + 6, 27))
	var bar_x := x + 40.0
	var bar_w := 108.0
	if _p2_zombie_hp > 0:
		var zn := maxi(_p2_zombie_max, 1)
		var zw := floorf((bar_w - (zn - 1) * SEG_GAP) / zn)
		for i in zn:
			var zr := Rect2(bar_x + i * (zw + SEG_GAP), 29, zw, 7)
			UiKit.slant_bar(_panel, zr, 1.0 if i < _p2_zombie_hp else 0.0, Color("8ae04a"))
		_panel.draw_texture(UiKit.text_tex("ZOMBIE", PixelFont.Style.MAGENTA), Vector2(x + 154, 27))
	else:
		var count := maxi(_p2_max_health, 1)
		var width := floorf((bar_w - (count - 1) * SEG_GAP) / count)
		var low := _p2_health <= 1
		for i in count:
			var r := Rect2(bar_x + i * (width + SEG_GAP), 29, width, 7)
			UiKit.slant_bar(_panel, r, 1.0 if i < _p2_health else 0.0, UiKit.NEON_RED if low else UiKit.NEON_CYAN)
		if _p2_downed:
			_panel.draw_texture(UiKit.text_tex("DOWN!", PixelFont.Style.RED), Vector2(x + 154, 27))
		else:
			for i in _p2_shield:
				var c := Vector2(x + 158 + i * 10, 32)
				_panel.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, -2), c + Vector2(4, 3),
					c + Vector2(0, 5), c + Vector2(-4, 3), c + Vector2(-4, -2)]), SHIELD)
	_panel.draw_texture(UiKit.text_tex("VIBE", PixelFont.Style.CYAN), Vector2(x + 6, 40))
	var p2_ai_col := Color("d06aff")
	if _p2_overdrive:
		p2_ai_col = Color.WHITE if fmod(_blink, 0.12) < 0.06 else Color("d06aff")
	elif _p2_energy >= 1.0:
		p2_ai_col = GOLD if fmod(_blink, 0.3) < 0.15 else Color("fff6a0")
	UiKit.slant_bar(_panel, Rect2(bar_x, 42, bar_w, 6), _p2_energy, p2_ai_col, 4, 2.0)
	if _p2_overdrive:
		_panel.draw_texture(UiKit.text_tex("VIBE!", PixelFont.Style.GOLD), Vector2(x + 154, 40))
	elif _p2_energy >= 1.0 and fmod(_blink, 0.6) < 0.4:
		_panel.draw_texture(UiKit.text_tex("/ READY", PixelFont.Style.GOLD), Vector2(x + 154, 40))


func _draw_arms() -> void:
	var gold_flash := GOLD
	UiKit.bevel_panel(_panel, ARMS_BOX, gold_flash)
	var x := ARMS_BOX.position.x
	# Weapon color chip next to the name.
	UiKit.slant_rect(_panel, Rect2(x + 8, 10, 6, 7), _weapon_color, 2.0)
	_panel.draw_rect(Rect2(x + 8, 23, ARMS_BOX.size.x - 16, 1), Color(GOLD, 0.25))
	_panel.draw_texture(UiKit.text_tex("ARMS", PixelFont.Style.SILVER), Vector2(x + 8, 26))
	_panel.draw_rect(Rect2(x + 84, 26, 1, 24), Color(GOLD, 0.3))
	_panel.draw_texture(UiKit.text_tex("BOMB", PixelFont.Style.SILVER), Vector2(x + 92, 26))
	_panel.draw_texture_rect_region(GRENADE_ICON, Rect2(x + 90, 36, 13, 14), Rect2(0, 0, 26, 28))


func is_zombie_bar_showing() -> bool:
	return _zombie_hp > 0


## Burnout Zombie: the LIFE bar turns into a 3-segment purple/green ZOMBIE bar.
func _draw_zombie_life() -> void:
	var n := maxi(_zombie_max, 1)
	var w := floorf((LIFE_BAR.size.x - (n - 1) * SEG_GAP) / n)
	var low := _zombie_hp <= 1 and fmod(_blink, 0.3) < 0.15
	for i in n:
		var r := Rect2(LIFE_BAR.position + Vector2(i * (w + SEG_GAP), 0), Vector2(w, LIFE_BAR.size.y))
		if i < _zombie_hp and not low:
			UiKit.slant_bar(_panel, r, 1.0, Color("8ae04a"))
		else:
			UiKit.slant_bar(_panel, r, 0.0, Color.BLACK)
	_panel.draw_texture(UiKit.text_tex("ZOMBIE", PixelFont.Style.MAGENTA), Vector2(154, 29))


func _draw_life() -> void:
	if _zombie_hp > 0:
		_draw_zombie_life()
		return
	var low := _health <= 1
	var flash_off := low and fmod(_blink, 0.4) < 0.2
	var seg_w := segment_width()
	for i in _max_health:
		var r := Rect2(LIFE_BAR.position + Vector2(i * (seg_w + SEG_GAP), 0), Vector2(seg_w, LIFE_BAR.size.y))
		var on := i < _health and not flash_off
		UiKit.slant_bar(_panel, r, 1.0 if on else 0.0, UiKit.NEON_RED if low else UiKit.NEON_GREEN)


## Life segments shrink/grow so 4-6 hit points always fill the LIFE bar.
func segment_width() -> float:
	var n := maxi(_max_health, 1)
	return floorf((LIFE_BAR.size.x - (n - 1) * SEG_GAP) / n)


func get_life_segments() -> int:
	return _max_health


## JVM armor shields: cyan hex pips right of the life bar.
func _draw_shields() -> void:
	if _zombie_hp > 0:
		return
	for i in _shield:
		var c := Vector2(158 + i * 10, LIFE_BAR.position.y + 3)
		_panel.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, -2), c + Vector2(4, 3),
			c + Vector2(0, 5), c + Vector2(-4, 3), c + Vector2(-4, -2)]), SHIELD)
		_panel.draw_rect(Rect2(c + Vector2(-2, -3), Vector2(3, 2)), Color.WHITE)


func _draw_ai_energy() -> void:
	var col := CYAN
	if _overdrive:
		col = Color.WHITE if fmod(_blink, 0.12) < 0.06 else CYAN
	elif _energy >= 1.0:
		col = GOLD if fmod(_blink, 0.3) < 0.15 else Color("fff6a0")
	UiKit.slant_bar(_panel, AI_BAR, _energy, col, 4, 2.0)


func _draw_boss_bar() -> void:
	if _boss == null or not is_instance_valid(_boss):
		return
	var bar := _boss_bar_rect()
	UiKit.bevel_panel(_panel, bar.grow(4).grow_individual(0, 14, 0, 0), UiKit.NEON_RED, 6.0)
	UiKit.slant_bar(_panel, bar, minf(_boss_ratio, _boss_shown), UiKit.NEON_RED, 10)


func _draw_tank_row(y: float) -> void:
	var x := BUFF_ORIGIN.x
	_icon_slot(Vector2(x, y), ICONS[&"python"], CYAN)
	for i in _tank_max:
		var r := Rect2(x + 22 + i * 24, y + 6, 20, 7)
		var on := i < _tank_hp
		var flash := _tank_hp == 1 and fmod(_blink, 0.3) < 0.15
		UiKit.slant_bar(_panel, r, 1.0 if on else 0.0, Color("ffd24a") if flash else Color("5aa0f0"))


func _icon_slot(at: Vector2, icon: Texture2D, accent: Color) -> void:
	UiKit.bevel_panel(_panel, Rect2(at, Vector2(18, 18)), accent, 3.0)
	_panel.draw_texture(icon, at + Vector2(1, 1))


func _draw_buffs() -> void:
	if _player == null:
		return
	var y := BUFF_ORIGIN.y
	if _in_tank:
		_draw_tank_row(y)
		y += BUFF_ROW_H
	if _player.buffs.is_java_loading():
		_draw_buff_row(y, &"java", fmod(_blink * 3.0, 1.0), Color("ff9a2a"))
		y += BUFF_ROW_H
	for b: Array in _player.buffs.get_active():
		var id: StringName = b[0]
		var ratio: float = b[1] / b[2]
		var col: Color = ItemArt.POWERUP_COLORS.get(id, Color.WHITE)
		var blink_out: bool = b[1] < 2.0 and fmod(_blink, 0.25) < 0.12
		if not blink_out:
			_draw_buff_row(y, id, ratio, col)
		y += BUFF_ROW_H


func _draw_buff_row(y: float, id: StringName, ratio: float, col: Color) -> void:
	var x := BUFF_ORIGIN.x
	_icon_slot(Vector2(x, y), ICONS[id], col)
	UiKit.slant_bar(_panel, Rect2(x + 22, y + 7, 64, 5), ratio, col, 0, 2.0)


## Screen-space effects above the labels' backgrounds: act banner plate, callout band,
## WARNING! stripes.
func _draw_fx() -> void:
	if _act_label.visible:
		var w := _act_label.custom_minimum_size.x + 40.0
		var r := Rect2(roundf(_act_label.position.x + _act_label.custom_minimum_size.x * 0.5 - w * 0.5), _act_label.position.y - 7, w, _act_label.custom_minimum_size.y + 14)
		var accent: Color = {PixelFont.Style.CYAN: CYAN, PixelFont.Style.RED: UiKit.NEON_RED}.get(_act_style, GOLD)
		UiKit.bevel_panel(_fx, r, accent, 8.0, UiKit.PANEL_FILL_SOLID)
	if _callout_label.visible:
		var a := _callout_label.modulate.a
		var h := _callout_label.custom_minimum_size.y * _callout_label.scale.y + 12.0
		var cy := _callout_label.position.y + _callout_label.custom_minimum_size.y * 0.5
		_fx.draw_rect(Rect2(0, cy - h * 0.5, 640, h), Color(0.02, 0.02, 0.06, 0.55 * a))
		var line := Color(CYAN if _callout_big else GOLD, 0.8 * a)
		_fx.draw_rect(Rect2(0, cy - h * 0.5, 640, 1), line)
		_fx.draw_rect(Rect2(0, cy + h * 0.5, 640, 1), line)
		if _callout_big and CALLOUT_TIME + 0.4 - _callout_t < 0.15:
			_fx.draw_rect(Rect2(Vector2.ZERO, UiKit.SCREEN), Color(0.6, 1.0, 1.0, 0.25))
	if _combo >= 2:
		var hot := _combo >= 10
		UiKit.slant_bar(_fx, Rect2(COMBO_RIGHT - COMBO_BAR_W - 2.0, COMBO_Y + 22.0, COMBO_BAR_W, 4), Game.combo_time_ratio(),
			UiKit.NEON_RED if hot else GOLD, 0, 2.0)
	if _warning_label.visible:
		for y: float in [118.0, 164.0]:
			_fx.draw_rect(Rect2(0, y, 640, 8), Color("1a0f14"))
			var off := fmod(_blink * 80.0, 16.0)
			var x := -16.0 + off
			while x < 640.0:
				_fx.draw_rect(Rect2(x, y + 1, 8, 6), Color("e8303a"))
				x += 16.0
