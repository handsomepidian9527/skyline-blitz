extends Node2D
## The expo stage (3-5 min): warm-up, 6 camera-locked combat zones (each ends with FTJ! ->),
## supply / POW sections between them, then WARNING! and the Legacy Code Mech.
##
## 3 acts per mission (ActDirector): ACT 1 // SUNSET STREET, ACT 2 // NIGHT SKYWAY,
## ACT 3 // RED ALERT CORE - chapter banner + background cross-fade at each act line.
## Endless loop: after the boss the mission summary shows, then MISSION n+1 starts (same
## level, tougher + more enemies, higher score multiplier) until the
## hero dies - only then does the result screen / leaderboard appear.
## K pauses (PauseMenu) at any time.
## Coming from the agent select (Game.intro_drop) the hero parachutes in first: no controls,
## no damage, MISSION n START! on screen; the ACT 1 banner waits until the landing pose ends.

enum Intro { NONE, DROP, POSE }

const DEATH_DELAY := 2.2
const VICTORY_DELAY := 2.4
const ADVANCE_TIME := 5.0
const BUG := preload("res://scenes/enemies/enemy_bug.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const MAX_EXTRA_BUGS := 3
const HERO_CANOPY := preload("res://assets/sprites/player/hero_canopy.png")
## World y of the hero's feet when the drop starts (the whole sprite is above the screen).
const INTRO_START_Y := -10.0
const INTRO_FALL_SPEED := 120.0
const INTRO_POSE_TIME := 0.7
const INTRO_TIMEOUT := 6.0
const INTRO_BANNER_TIME := 1.4
const LEVEL_BANNER_TIME := 1.1
const INTRO_CANOPY_OFFSET := Vector2(0, -106)

var ending := false
var advance_time := ADVANCE_TIME
var pause_menu: PauseMenu
var players: Array[Player] = []
var player2: Player
var theme_index := 0
var acts: ActDirector
var _waiting_for_confirm := false
var _confirm := false
var intro := Intro.NONE
var _intro_t := 0.0
var _intro_canopies: Array[Sprite2D] = []
var _intro_fall_speeds: Dictionary = {}

@onready var player: Player = $Player
@onready var camera: ScrollCamera = $Camera
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	var drop := Game.intro_drop
	Game.intro_drop = false
	if not Game.in_run:
		Game.start_run()
	players = [player]
	if Game.mode == Game.Mode.COOP:
		_spawn_second_player()
	camera.snap_to_target()
	_apply_theme(not drop)
	_apply_difficulty()
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	for hero in players:
		hero.died.connect(_on_player_died)
		hero.downed_changed.connect(_on_player_downed)
	if player2 and hud.has_method("bind_second"):
		hud.bind_second(player2)
	for zone in get_tree().get_nodes_in_group(&"combat_zone"):
		if zone.has_signal(&"cleared"):
			zone.cleared.connect(_on_combat_zone_cleared)
	Game.mission_complete.connect(_on_mission_complete)
	AudioManager.play_bgm(&"stage")
	if drop:
		_begin_intro_drop()
	hud.show_banner("MISSION %d START!" % Game.mission, INTRO_BANNER_TIME if drop else LEVEL_BANNER_TIME)
	AudioManager.play_sfx(&"ftj_alert")


func _spawn_second_player() -> void:
	player2 = PLAYER_SCENE.instantiate() as Player
	player2.name = "Player2"
	player2.player_index = 1
	player2.position = player.position + Vector2(42.0, 0.0)
	add_child(player2)
	players.append(player2)


func _physics_process(delta: float) -> void:
	Game.tick(delta)
	if intro != Intro.NONE:
		_update_intro_drop(delta)


# --- Intro parachute drop -----------------------------------------------------------

func is_intro_active() -> bool:
	return intro != Intro.NONE


func _begin_intro_drop() -> void:
	intro = Intro.DROP
	_intro_t = 0.0
	_intro_canopies.clear()
	_intro_fall_speeds.clear()
	for hero in players:
		hero.controls_enabled = false
		hero.damage_immune = true
		_intro_fall_speeds[hero] = hero.max_fall_speed
		hero.max_fall_speed = INTRO_FALL_SPEED
		hero.global_position.y = INTRO_START_Y
		hero.velocity = Vector2.ZERO
		var canopy := Sprite2D.new()
		canopy.name = "IntroCanopy"
		canopy.texture = HERO_CANOPY
		canopy.position = INTRO_CANOPY_OFFSET
		hero.add_child(canopy)
		_intro_canopies.append(canopy)
	AudioManager.play_sfx(&"parachute", 0.0, -2.0)


func _update_intro_drop(delta: float) -> void:
	_intro_t += delta
	match intro:
		Intro.DROP:
			for canopy in _intro_canopies:
				if is_instance_valid(canopy):
					canopy.rotation = sin(_intro_t * 2.2) * 0.1
			var all_landed := true
			for hero in players:
				if not hero.is_on_floor():
					all_landed = false
					break
			if (_intro_t > 0.2 and all_landed) or _intro_t >= INTRO_TIMEOUT:
				_land_intro_drop()
		Intro.POSE:
			if _intro_t >= INTRO_POSE_TIME:
				_end_intro_drop()


## Touchdown: the canopy folds away, dust kicks up and the hero strikes a pose.
func _land_intro_drop() -> void:
	intro = Intro.POSE
	_intro_t = 0.0
	for hero in players:
		hero.max_fall_speed = float(_intro_fall_speeds.get(hero, hero.max_fall_speed))
		hero.pose_anim = &"aim_up"
	var canopies := _intro_canopies.duplicate()
	_intro_canopies.clear()
	_intro_fall_speeds.clear()
	for canopy: Sprite2D in canopies:
		if not is_instance_valid(canopy):
			continue
		var tw: Tween = canopy.create_tween().set_parallel()
		tw.tween_property(canopy, "scale", Vector2(1.15, 0.2), 0.45)
		tw.tween_property(canopy, "position:y", canopy.position.y + 46.0, 0.45)
		tw.tween_property(canopy, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(canopy.queue_free)
	var parent := HitSpark.fx_parent(self)
	for hero in players:
		for side: float in [-1.0, 1.0]:
			var puff := OneShotFx.spawn(parent, OneShotFx.SMOKE, hero.global_position + Vector2(side * 16.0, -8.0), 0.0, false, Vector2.ZERO, 3)
			if puff:
				puff.scale = Vector2.ONE * 0.7
				puff.modulate = Color(0.8, 0.76, 0.7, 0.8)
				puff.create_tween().tween_property(puff, "position:x", puff.position.x + side * 18.0, 0.5)
	ScrollCamera.shake_at(self, 0.12)


func _end_intro_drop() -> void:
	intro = Intro.NONE
	for hero in players:
		hero.pose_anim = &""
		hero.damage_immune = false
		if not ending and not hero.downed:
			hero.controls_enabled = true
	acts.banner_enabled = true
	acts.show_banner()


# --- Mission look + difficulty ------------------------------------------------------

## The look follows the 3 acts (ActDirector): sunset street -> night skyway -> red alert core.
func _apply_theme(act_banner := true) -> void:
	acts = ActDirector.new()
	acts.name = "ActDirector"
	acts.banner_enabled = act_banner
	add_child(acts)
	acts.setup(self, player)
	theme_index = acts.theme()
	acts.act_changed.connect(func(_i: int) -> void: theme_index = acts.theme())


## More HP, a few extra Bugs per zone and slightly faster enemy bullets each mission.
func _apply_difficulty() -> void:
	var m := Game.mission
	if m <= 1:
		return
	var hp_scale := 1.0 + Game.MISSION_HP_STEP * (m - 1)
	Game.enemy_bullet_speed_scale = minf(1.0 + 0.04 * (m - 1), 1.2)
	var extra := mini(m - 1, MAX_EXTRA_BUGS)
	for zone: Node in get_tree().get_nodes_in_group(&"combat_zone"):
		var ref_x := 0.0
		for e: Node in (zone as CombatZone).get_enemies():
			var eb := e as EnemyBase
			if eb == null:
				continue
			eb.max_hp = int(ceil(eb.max_hp * hp_scale))
			eb.hp = eb.max_hp
			if eb is EnemyBug:
				ref_x = maxf(ref_x, eb.position.x)
		if (zone as CombatZone).boss_fight:
			continue
		for k in extra:
			var bug: EnemyBug = BUG.instantiate()
			bug.max_hp = int(ceil(4 * hp_scale))
			bug.position = Vector2((ref_x if ref_x > 0.0 else 460.0) + 45.0 + 42.0 * k, 310.0)
			zone.add_child(bug)


# --- End of mission / run -----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _waiting_for_confirm and event.is_pressed() and not event.is_echo():
		if event.is_action_pressed(&"start") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"shoot"):
			_confirm = true


func _on_player_died() -> void:
	if Game.mode == Game.Mode.COOP:
		_check_coop_game_over()
		return
	_start_game_over()


func _on_player_downed(_is_downed: bool) -> void:
	_check_coop_game_over()


func _check_coop_game_over() -> void:
	if Game.mode != Game.Mode.COOP or ending:
		return
	for hero in players:
		if not hero.is_dead and not hero.downed:
			return
	_start_game_over()


func _start_game_over() -> void:
	if ending or Game.demo_mode:
		return
	ending = true
	pause_menu.enabled = false
	AudioManager.stop_bgm(0.25)
	await get_tree().create_timer(DEATH_DELAY, true, false, true).timeout
	Game.finish(false, 0)
	Game.goto(Game.SCENE_GAME_OVER)


func _on_combat_zone_cleared() -> void:
	if Game.mode != Game.Mode.COOP:
		return
	var survivor := Player.nearest_alive(player.global_position)
	if survivor == null:
		return
	for hero in players:
		if hero.downed:
			hero.global_position = survivor.global_position + Vector2(34.0 if survivor.facing > 0 else -34.0, 0.0)
			hero.revive(2)


## Boss destroyed: bonus tally, then straight into the next mission.
func _on_mission_complete() -> void:
	if ending or Game.demo_mode or (Game.mode == Game.Mode.SOLO and player.is_dead):
		return
	ending = true
	pause_menu.enabled = false
	if pause_menu.is_open:
		pause_menu.close()
	for hero in players:
		hero.controls_enabled = false
		hero.set_invulnerable(999.0)
	var summary := Game.complete_mission(player.health)
	AudioManager.play_voice(&"vo_mission_complete")
	await get_tree().create_timer(VICTORY_DELAY, true, false, true).timeout
	hud.show_mission_summary(int(summary["total"]), Game.mission + 1)
	_waiting_for_confirm = true
	var waited := 0.0
	while waited < advance_time and not _confirm:
		await get_tree().process_frame
		waited += get_process_delta_time()
	Game.capture_carry(player, 0)
	if player2:
		Game.capture_carry(player2, 1)
	Game.advance_mission()
	Game.goto(Game.SCENE_LEVEL)
