class_name CombatZone
extends Node2D
## Camera-lock battle area. When the player passes trigger_x the ScrollCamera locks on
## lock_center_x; every descendant in group "enemy" must die (signal `died`) to clear it.
## Clearing unlocks the camera and fires the HUD "FTJ! ->" (FUEL THE JET!) prompt.

signal activated
signal cleared

enum State { IDLE, ACTIVE, CLEARED }

## Global x that triggers the lock. Defaults to this node's x.
@export var trigger_x := NAN
## Global x the camera centers on while locked. Defaults to trigger_x + 300.
@export var lock_center_x := NAN
@export var camera_path: NodePath
## Boss arena: shows WARNING!, switches to the boss BGM; no FTJ prompt on clear
## (the boss fires Game.mission_complete itself).
@export var boss_fight := false
## Optional finale boss that wakes after the regular enemies in this zone are defeated.
@export var finale_boss_path: NodePath

var state := State.IDLE
var _alive: Array[Node] = []
var _finale_boss: EnemyBase
var _finale_started := false


func _ready() -> void:
	if is_nan(trigger_x):
		trigger_x = global_position.x
	if is_nan(lock_center_x):
		lock_center_x = trigger_x + 300.0
	add_to_group(&"combat_zone")
	if not finale_boss_path.is_empty():
		_finale_boss = get_node_or_null(finale_boss_path) as EnemyBase
		if _finale_boss == null:
			push_error("CombatZone finale boss not found: %s" % finale_boss_path)
		else:
			_finale_boss.set_active(false)


func get_enemies() -> Array[Node]:
	var out: Array[Node] = []
	for n in find_children("*", "", true, false):
		if n == _finale_boss or (_finale_boss and _finale_boss.is_ancestor_of(n)):
			continue
		if n.is_in_group(&"enemy"):
			out.append(n)
	return out


func alive_count() -> int:
	return _alive.size()


func _physics_process(_delta: float) -> void:
	if state != State.IDLE:
		return
	for candidate in get_tree().get_nodes_in_group(&"player"):
		if candidate is Player and not candidate.is_dead and not candidate.downed and candidate.global_position.x >= trigger_x:
			activate()
			return


func activate() -> void:
	if state != State.IDLE:
		return
	state = State.ACTIVE
	var cam := _camera()
	if cam:
		cam.lock_at(lock_center_x)
	_alive.clear()
	for e in get_enemies():
		if e.has_method("is_alive") and not e.is_alive():
			continue
		_alive.append(e)
		if e.has_signal(&"died"):
			e.died.connect(_on_enemy_gone.bind(e), CONNECT_ONE_SHOT)
		e.tree_exiting.connect(_on_enemy_gone.bind(e), CONNECT_ONE_SHOT)
		if e.has_method("set_active"):
			e.set_active(true)
	AudioManager.play_sfx(&"warning", 0.0, -6.0 if not boss_fight else 0.0)
	if boss_fight:
		AudioManager.play_voice(&"vo_warning")
		var hud := get_tree().get_first_node_in_group(&"hud")
		if hud and hud.has_method("show_warning"):
			hud.show_warning()
		AudioManager.play_bgm(&"boss")
		for e in _alive:
			if e is EnemyBase and (e is BossMech or not e.boss_title.is_empty()) and hud and hud.has_method("show_boss_bar"):
				hud.show_boss_bar(e)
	activated.emit()
	_check_clear()


func _on_enemy_gone(e: Node) -> void:
	_alive.erase(e)
	_check_clear()


func _check_clear() -> void:
	if state != State.ACTIVE or not _alive.is_empty():
		return
	if _finale_boss and not _finale_started:
		_start_finale_boss()
		return
	_finish_clear()


func _start_finale_boss() -> void:
	_finale_started = true
	if not is_instance_valid(_finale_boss) or not _finale_boss.is_alive():
		_finale_boss = null
		_finish_clear()
		return
	_alive.append(_finale_boss)
	if _finale_boss.has_signal(&"died"):
		_finale_boss.died.connect(_on_enemy_gone.bind(_finale_boss), CONNECT_ONE_SHOT)
	_finale_boss.tree_exiting.connect(_on_enemy_gone.bind(_finale_boss), CONNECT_ONE_SHOT)
	_finale_boss.set_active(true)
	AudioManager.play_voice(&"vo_warning")
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud and hud.has_method("show_warning"):
		hud.show_warning()
	if hud and hud.has_method("show_boss_bar"):
		hud.show_boss_bar(_finale_boss)
	AudioManager.play_bgm(&"boss")


func _finish_clear() -> void:
	if state != State.ACTIVE:
		return
	state = State.CLEARED
	var cam := _camera()
	if cam:
		cam.unlock()
	if not boss_fight:
		var hud := get_tree().get_first_node_in_group(&"hud")
		if hud and hud.has_method("show_ftj"):
			hud.show_ftj()
		AudioManager.play_sfx(&"jet_ignite")
		Game.announce(&"vo_ftj", PixelFont.Style.RED)
		if _finale_started:
			AudioManager.play_bgm(&"stage")
	cleared.emit()


func _camera() -> ScrollCamera:
	var cam := get_node_or_null(camera_path) as ScrollCamera
	if cam == null:
		cam = get_viewport().get_camera_2d() as ScrollCamera
	return cam
