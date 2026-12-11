class_name ScrollCamera
extends Camera2D
## One-way side-scrolling camera (Metal Slug style).
## - Follows the target to the right with a lead; never scrolls back left.
## - The player can't leave the left screen edge (sets Player.x_bounds).
## - lock_at(x) pins the view for a combat zone (player boxed in); unlock() resumes.
## - shake(trauma): arcade screen shake (trauma model, decays over time, integer offsets).
##   ScrollCamera.shake_at(node, amount) finds the active camera for you.

signal lock_changed(locked: bool)

@export var target_path: NodePath
@export var lead := 95.0
@export var follow_speed := 9.0
@export var lock_pan_speed := 700.0
@export var level_left := -16.0
@export var level_right := 2800.0
@export var edge_margin := 12.0
@export var view_y := 180.0
@export var max_shake := Vector2(10, 8)
@export var shake_decay := 1.8

## 0..1; offset scales with trauma^2.
var trauma := 0.0
var _shake_t := 0.0

var target: Node2D
var _x := 0.0
var _locked := false
var _lock_x := 0.0


func _ready() -> void:
	position_smoothing_enabled = false
	process_physics_priority = 10  # after the player has moved
	target = get_node_or_null(target_path)
	make_current()
	snap_to_target()


func half_width() -> float:
	return get_viewport_rect().size.x * 0.5 / zoom.x


func view_left() -> float:
	return _x - half_width()


func view_right() -> float:
	return _x + half_width()


func is_locked() -> bool:
	return _locked


## Shake presets: 0.12 heavy gun, 0.3 grenade / enemy blast, 0.6+ boss.
func shake(amount: float) -> void:
	trauma = clampf(maxf(trauma, 0.0) + amount, 0.0, 1.0)


static func shake_at(from: Node, amount: float) -> void:
	if from == null or not from.is_inside_tree():
		return
	var cam := from.get_viewport().get_camera_2d() as ScrollCamera
	if cam:
		cam.shake(amount)


## Visible world rect (without shake), for the off-screen rules.
func view_rect() -> Rect2:
	var size := get_viewport_rect().size / zoom
	return Rect2(Vector2(roundf(_x), view_y) - size * 0.5, size)


## True when `point` is inside the active ScrollCamera's view (grown by `margin`).
## Scenes without a ScrollCamera (sandboxes, unit tests) count everything as on screen.
static func is_on_screen(from: Node, point: Vector2, margin := 0.0) -> bool:
	if from == null or not from.is_inside_tree():
		return true
	var cam := from.get_viewport().get_camera_2d() as ScrollCamera
	if cam == null:
		return true
	return cam.view_rect().grow(margin).has_point(point)


## Shortens a ray (origin + dir * length) so it stops at the screen edge (WHILE laser).
static func clip_length(from: Node, origin: Vector2, dir: Vector2, length: float) -> float:
	if from == null or not from.is_inside_tree():
		return length
	var cam := from.get_viewport().get_camera_2d() as ScrollCamera
	if cam == null:
		return length
	var r := cam.view_rect()
	var t := length
	if dir.x > 0.001:
		t = minf(t, (r.end.x - origin.x) / dir.x)
	elif dir.x < -0.001:
		t = minf(t, (r.position.x - origin.x) / dir.x)
	if dir.y > 0.001:
		t = minf(t, (r.end.y - origin.y) / dir.y)
	elif dir.y < -0.001:
		t = minf(t, (r.position.y - origin.y) / dir.y)
	return maxf(t, 0.0)


## Jump straight to the target (level start, respawn, test teleports). Clears the one-way memory.
func snap_to_target() -> void:
	var players := _alive_players()
	if Game.mode == Game.Mode.COOP and not players.is_empty():
		var bounds := _cooperative_bounds(players)
		_x = clampf(_cooperative_want(players), bounds.x, bounds.y)
		_apply()
		return
	if target:
		_x = _clamp_x(target.global_position.x + lead)
	_apply()


func lock_at(center_x: float) -> void:
	_locked = true
	_lock_x = _clamp_x(maxf(center_x, _x))
	lock_changed.emit(true)


func unlock() -> void:
	_locked = false
	lock_changed.emit(false)


func _physics_process(delta: float) -> void:
	var players := _alive_players()
	if Game.mode == Game.Mode.COOP and players.is_empty():
		return
	if target == null and players.is_empty():
		return
	if _locked:
		_x = move_toward(_x, _lock_x, lock_pan_speed * delta)
	elif Game.mode == Game.Mode.COOP and not players.is_empty():
		var bounds := _cooperative_bounds(players)
		_x = clampf(maxf(_x, _cooperative_want(players)), bounds.x, bounds.y)
	else:
		if target == null:
			return
		var want := _clamp_x(target.global_position.x + lead)
		if want > _x:
			_x = minf(lerpf(_x, want, minf(1.0, follow_speed * delta)) + 0.5, want)
	_apply()
	_update_shake(delta)


func _update_shake(delta: float) -> void:
	if trauma <= 0.0:
		offset = Vector2.ZERO
		return
	trauma = maxf(trauma - shake_decay * delta, 0.0)
	_shake_t += delta * 60.0
	var k := trauma * trauma
	offset = Vector2(roundf(max_shake.x * k * sin(_shake_t * 1.7 + randf())),
		roundf(max_shake.y * k * cos(_shake_t * 2.3 + randf())))


func _apply() -> void:
	global_position = Vector2(roundf(_x), view_y)
	var right := view_right() - edge_margin if _locked else level_right - edge_margin
	var bounds := Vector2(view_left() + edge_margin, right)
	if Game.mode == Game.Mode.COOP:
		for hero in _alive_players():
			if "x_bounds" in hero:
				hero.set("x_bounds", bounds)
	elif target and "x_bounds" in target:
		target.x_bounds = bounds


func _alive_players() -> Array[Node2D]:
	var out: Array[Node2D] = []
	if Game.mode == Game.Mode.COOP:
		for candidate in get_tree().get_nodes_in_group(&"player"):
			if candidate is Node2D and not bool(candidate.get("is_dead")) and not bool(candidate.get("downed")):
				out.append(candidate)
	elif target is Node2D and not bool(target.get("is_dead")) and not bool(target.get("downed")):
		out.append(target)
	return out


func _cooperative_bounds(players: Array[Node2D]) -> Vector2:
	var leader := players[0]
	var lagger := players[0]
	for hero in players:
		if hero.global_position.x > leader.global_position.x:
			leader = hero
		if hero.global_position.x < lagger.global_position.x:
			lagger = hero
	var half := half_width()
	var minimum := maxf(level_left + half, leader.global_position.x - half + edge_margin)
	var maximum := minf(level_right - half, lagger.global_position.x + half - edge_margin)
	if minimum > maximum:
		var center := clampf((leader.global_position.x + lagger.global_position.x) * 0.5, level_left + half, level_right - half)
		return Vector2(center, center)
	return Vector2(minimum, maximum)


func _cooperative_want(players: Array[Node2D]) -> float:
	var leader := players[0]
	for hero in players:
		if hero.global_position.x > leader.global_position.x:
			leader = hero
	target = leader
	return leader.global_position.x + lead


func _clamp_x(x: float) -> float:
	var h := half_width()
	return clampf(x, level_left + h, maxf(level_right - h, level_left + h))
