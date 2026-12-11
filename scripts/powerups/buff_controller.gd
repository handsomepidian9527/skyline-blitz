class_name BuffController
extends Node
## Timed language power-ups on the player.
##   python: (no timer) boards the Py-Slug tank - see Player.board_tank()
##   java:   1 s "Loading Dependencies..." (invulnerable) -> JVM heavy armor:
##           +3 shields, x2 firepower, one GC that clears all enemy bullets
##   kotlin: faster movement, score x2, AI drone fire-rate x2 hook (Phase 3)
## Picking up an active buff refreshes its timer.

signal buff_started(id: StringName, duration: float)
signal buff_ended(id: StringName)

const DURATIONS := {&"java": 10.0, &"kotlin": 9.0}
const JAVA_LOADING_TIME := 1.0
const JAVA_SHIELDS := 3
const JAVA_DAMAGE_MULT := 2.0
const KOTLIN_SPEED_MULT := 1.35

var player: Player
## id -> remaining seconds
var _remaining: Dictionary = {}
var _java_loading := 0.0


func _ready() -> void:
	player = get_parent() as Player


func is_active(id: StringName) -> bool:
	return _remaining.has(id) or (id == &"java" and _java_loading > 0.0)


func is_java_loading() -> bool:
	return _java_loading > 0.0


func get_remaining(id: StringName) -> float:
	return _remaining.get(id, 0.0)


func get_duration(id: StringName) -> float:
	return DURATIONS.get(id, 1.0)


## Active buffs in pickup order: Array of [id, remaining, duration].
func get_active() -> Array:
	var out := []
	for id: StringName in _remaining:
		out.append([id, _remaining[id], DURATIONS[id]])
	return out


func apply(id: StringName) -> void:
	if not DURATIONS.has(id):
		push_warning("BuffController: unknown power-up '%s'" % id)
		return
	AudioManager.play_sfx(&"pickup_powerup")
	if id == &"java":
		Game.announce(&"vo_java")
	if _remaining.has(id):
		_remaining[id] = DURATIONS[id]
		if id == &"java":
			player.set_shield(JAVA_SHIELDS)
		return
	match id:
		&"kotlin":
			player.speed_multiplier = KOTLIN_SPEED_MULT
			player.afterimages = true
			Game.score_multiplier = 2
			Game.drone_fire_rate_multiplier = 2.0
			_start(id, "KOTLIN TURBO (X2)", PixelFont.Style.CYAN)
		&"java":
			if _java_loading > 0.0:
				return
			_java_loading = JAVA_LOADING_TIME
			player.set_invulnerable(JAVA_LOADING_TIME + 0.05)
			player.show_loading_bar(JAVA_LOADING_TIME)
			AudioManager.play_sfx(&"java_loading")


## Ends a buff immediately (also used by tests).
func end_buff(id: StringName) -> void:
	if not _remaining.has(id):
		return
	_remaining.erase(id)
	match id:
		&"kotlin":
			player.speed_multiplier = 1.0
			player.afterimages = false
			Game.score_multiplier = 1
			Game.drone_fire_rate_multiplier = 1.0
		&"java":
			player.set_armored(false)
			player.set_shield(0)
			player.damage_multiplier = 1.0
	buff_ended.emit(id)


func end_all() -> void:
	for id: StringName in _remaining.keys():
		end_buff(id)
	_java_loading = 0.0


func _start(id: StringName, callout: String, style: PixelFont.Style) -> void:
	_remaining[id] = DURATIONS[id]
	FloatingText.spawn(HitSpark.fx_parent(player), player.global_position + Vector2(0, -120), callout, style)
	buff_started.emit(id, DURATIONS[id])


func _finish_java_loading() -> void:
	player.set_armored(true)
	player.set_shield(JAVA_SHIELDS)
	player.damage_multiplier = JAVA_DAMAGE_MULT
	AudioManager.play_sfx(&"armor_up")
	garbage_collect()
	_start(&"java", "JVM ARMOR", PixelFont.Style.GOLD)


## System.gc(): wipes every enemy bullet on screen.
func garbage_collect() -> int:
	var bullets := get_tree().get_nodes_in_group(&"enemy_bullet")
	for b in bullets:
		if b.has_method("pop"):
			b.pop()
		else:
			b.queue_free()
	AudioManager.play_sfx(&"gc_clear")
	GcWave.spawn(HitSpark.fx_parent(player), player.global_position + Vector2(0, -50))
	return bullets.size()


func _physics_process(delta: float) -> void:
	if player == null or player.is_dead:
		if not _remaining.is_empty() or _java_loading > 0.0:
			end_all()
		return
	if _java_loading > 0.0:
		_java_loading -= delta
		if _java_loading <= 0.0:
			_java_loading = 0.0
			_finish_java_loading()
	for id: StringName in _remaining.keys():
		_remaining[id] -= delta
		if _remaining[id] <= 0.0:
			end_buff(id)
