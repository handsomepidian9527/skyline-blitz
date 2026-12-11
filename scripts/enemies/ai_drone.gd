class_name AIDrone
extends Node2D
## AI support drone. Hovers behind the hero's shoulder and snipes the nearest enemy in range.
## Player damage on enemies charges OVERDRIVE energy; when full, E (action "overdrive") triggers
## AI OVERDRIVE for 5 s: the drone glows and machine-guns every enemy on screen in rotation.
## Fire rate scales with Game.drone_fire_rate_multiplier (Kotlin x2).

signal energy_changed(energy: float, max_energy: float)
signal overdrive_changed(active: bool)

const BULLET := preload("res://scenes/projectiles/drone_bullet.tscn")
const MAX_ENERGY := 100.0

@export var follow_offset := Vector2(-34, -100)
@export var follow_speed := 7.0
@export var fire_interval := 0.6
@export var fire_range := 400.0
@export var bullet_speed := 640.0
@export var overdrive_time := 5.0
@export var overdrive_interval := 0.07
@export var energy_per_hit := 1.5
@export var energy_per_kill := 12.0
const MELEE_ENERGY_MULT := 3.0

var player: Player
## Agent multiplier on energy from hits / kills (HYPER RUNNER 1.5).
var energy_gain := 1.0
var energy := 0.0
var overdrive_left := 0.0
var shots_fired := 0
var _fire_t := 0.5
var _t := 0.0
var _cycle := 0
var _last_target: Node2D

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	top_level = true
	z_index = 4
	player = get_parent() as Player
	if player:
		global_position = player.global_position + Vector2(follow_offset.x * player.facing, follow_offset.y)
	Game.enemy_hit.connect(func(amount: int) -> void: add_energy(energy_per_hit * mini(amount, 3) * energy_gain))
	Game.enemy_killed.connect(_on_enemy_killed)
	sprite.play(&"default")
	energy_changed.emit.call_deferred(energy, MAX_ENERGY)


func is_overdrive() -> bool:
	return overdrive_left > 0.0


func is_ready() -> bool:
	return energy >= MAX_ENERGY and not is_overdrive()


## Knife kills pay MELEE_ENERGY_MULT x the normal kill energy (close-range risk = reward).
func _on_enemy_killed(_p: int, at: Vector2) -> void:
	var mult := MELEE_ENERGY_MULT if Game.melee_strike else 1.0
	add_energy(energy_per_kill * energy_gain * mult)
	if Game.melee_strike and not is_overdrive():
		FloatingText.spawn(HitSpark.fx_parent(self), at + Vector2(-20, -96), "KNIFE AI X3", PixelFont.Style.CYAN)


func add_energy(amount: float) -> void:
	if is_overdrive():
		return
	energy = minf(energy + amount, MAX_ENERGY)
	energy_changed.emit(energy, MAX_ENERGY)


func current_interval() -> float:
	return (overdrive_interval if is_overdrive() else fire_interval) / maxf(Game.drone_fire_rate_multiplier, 0.01)


## Returns true if OVERDRIVE started.
func try_overdrive() -> bool:
	if not is_ready():
		AudioManager.play_sfx(&"empty_click")
		return false
	overdrive_left = overdrive_time
	AudioManager.play_sfx(&"overdrive")
	ScrollCamera.shake_at(self, 0.35)
	Game.announce(&"vo_vibe_coding", PixelFont.Style.CYAN)
	overdrive_changed.emit(true)
	return true


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	var od := is_overdrive()
	var want := player.global_position + Vector2(follow_offset.x * player.facing, follow_offset.y + sin(_t * 3.0) * 3.0)
	if od:
		want = player.global_position + Vector2(0, -130 + sin(_t * 9.0) * 4.0)
	global_position = global_position.lerp(want, minf(1.0, follow_speed * delta))
	if od:
		overdrive_left -= delta
		energy = MAX_ENERGY * maxf(overdrive_left, 0.0) / overdrive_time
		energy_changed.emit(energy, MAX_ENERGY)
		if overdrive_left <= 0.0:
			overdrive_left = 0.0
			energy = 0.0
			energy_changed.emit(energy, MAX_ENERGY)
			overdrive_changed.emit(false)
	if player.is_dead:
		return
	_fire_t -= delta
	if _fire_t <= 0.0:
		var target := _pick_target(od)
		if target:
			_fire_t = current_interval()
			_shoot(target)
		else:
			_fire_t = 0.1
	sprite.flip_h = (_last_target.global_position.x < global_position.x) if is_instance_valid(_last_target) else player.facing < 0
	queue_redraw()


func _pick_target(all_on_screen: bool) -> Node2D:
	var cam := get_viewport().get_camera_2d()
	var view := Rect2()
	if cam:
		var size := get_viewport_rect().size / cam.zoom
		view = Rect2(cam.get_screen_center_position() - size * 0.5, size)
	var candidates: Array[Node2D] = []
	for e in get_tree().get_nodes_in_group(&"enemy"):
		var n := e as Node2D
		if n == null or (e.has_method("is_alive") and not e.is_alive()):
			continue
		var pt := _aim_point(n)
		if cam and not view.has_point(pt):
			continue
		if not all_on_screen and pt.distance_to(global_position) > fire_range:
			continue
		candidates.append(n)
	if candidates.is_empty():
		return null
	if all_on_screen:
		_cycle = (_cycle + 1) % candidates.size()
		return candidates[_cycle]
	var best: Node2D = candidates[0]
	for c in candidates:
		if _aim_point(c).distance_to(global_position) < _aim_point(best).distance_to(global_position):
			best = c
	return best


func _aim_point(n: Node2D) -> Vector2:
	return n.get_aim_point() if n.has_method("get_aim_point") else n.global_position + Vector2(0, -36)


func _shoot(target: Node2D) -> void:
	_last_target = target
	var from := global_position + Vector2(10 if not sprite.flip_h else -10, 6)
	var dir := (_aim_point(target) - from).normalized()
	var b: Bullet = BULLET.instantiate()
	b.setup(dir, bullet_speed * (1.4 if is_overdrive() else 1.0), 1)
	HitSpark.fx_parent(self).add_child(b)
	b.global_position = from
	shots_fired += 1
	AudioManager.play_sfx(&"drone_shoot", 0.1, -6.0)


func _draw() -> void:
	if not is_overdrive():
		return
	var pulse := 0.5 + 0.5 * sin(_t * 30.0)
	for i in 3:
		var r := 16.0 + i * 6.0 + pulse * 3.0
		var segs := 20
		for k in segs:
			var a := TAU * k / segs + _t * (4.0 if i % 2 == 0 else -4.0)
			var pt := (Vector2.from_angle(a) * r).round()
			draw_rect(Rect2(pt - Vector2(1, 1), Vector2(2, 2)), Color(0.55, 1.0, 1.0, 0.8 - i * 0.22))
	if is_instance_valid(_last_target):
		var to := (_aim_point(_last_target) - global_position).round()
		draw_line(Vector2.ZERO, to, Color(0.55, 1.0, 1.0, 0.35 + pulse * 0.3), 1.0)
