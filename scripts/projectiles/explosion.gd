class_name Explosion
extends Node2D
## Area blast: fireball FX + one-shot radial damage. Targets with interrupt(seconds) are
## stunned (BREAK grenade "breaks" the enemy's current loop).

var radius := 80.0
var damage := 5
var interrupt_time := 1.2
var break_style := false
var hits: Array[Node] = []


const SCRAP := preload("res://assets/sprites/items/scrap.png")

## Visual-only blast (enemy deaths, boss chain explosions): fireball, thick smoke puffs,
## flying scrap parts, sound and screen shake.
static func spawn_fx(parent: Node, at: Vector2, size := 1.0, shake := 0.25) -> void:
	var fx := OneShotFx.spawn(parent, OneShotFx.EXPLOSION, at, 0.0, false, Vector2.ZERO, 6)
	if fx:
		fx.scale = Vector2.ONE * size
	for i in (2 if size < 1.0 else 3 + int(size)):
		var puff := OneShotFx.spawn(parent, OneShotFx.SMOKE,
			at + Vector2(randf_range(-18.0, 18.0), randf_range(-22.0, 4.0)) * size, 0.0, false, Vector2.ZERO, 5)
		if puff:
			puff.scale = Vector2.ONE * randf_range(1.0, 1.7) * maxf(size, 0.8)
			puff.speed_scale = randf_range(0.45, 0.8)
	for i in mini(4 + int(size * 3.0), 10):
		ShellCasing.eject_custom(parent, at + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 6.0)) * size,
			Vector2(randf_range(-250.0, 250.0), randf_range(-430.0, -160.0)), SCRAP)
	AudioManager.play_sfx(&"explosion", 0.12, -2.0 if size >= 1.0 else -6.0)
	ScrollCamera.shake_at(parent, shake)


static func spawn(parent: Node, at: Vector2, blast_radius := 80.0, dmg := 5, stun := 1.2, break_fx := false) -> Explosion:
	var e := Explosion.new()
	e.break_style = break_fx
	e.radius = blast_radius
	e.damage = dmg
	e.interrupt_time = stun
	# Position before entering the tree: _ready() spawns the visuals at global_position.
	e.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(e)
	return e


func _ready() -> void:
	AudioManager.play_sfx(&"explosion", 0.08)
	OneShotFx.spawn(get_parent(), OneShotFx.EXPLOSION, global_position + Vector2(0, -24), 0.0, false, Vector2.ZERO, 6)
	ScrollCamera.shake_at(self, 0.35)
	var fx_parent := get_parent()
	for i in 3:
		var puff := OneShotFx.spawn(fx_parent, OneShotFx.SMOKE, global_position + Vector2(randf_range(-22.0, 22.0), randf_range(-34.0, -6.0)), 0.0, false, Vector2.ZERO, 5)
		if puff:
			puff.scale = Vector2.ONE * randf_range(1.2, 1.9)
			puff.speed_scale = randf_range(0.45, 0.8)
	for i in 7:
		ShellCasing.eject_custom(fx_parent, global_position + Vector2(randf_range(-10.0, 10.0), -16.0 + randf_range(-8.0, 6.0)),
			Vector2(randf_range(-260.0, 260.0), randf_range(-440.0, -170.0)), SCRAP)
	if break_style:
		AudioManager.play_sfx(&"break_glitch")
		BreakFx.burst(fx_parent, global_position + Vector2(0, -20), radius)
		Game.hitstop(3)


## Space queries are only reliable inside the physics step, so damage lands on the next tick.
func _physics_process(_delta: float) -> void:
	_apply_damage()
	set_physics_process(false)
	queue_free()


func _apply_damage() -> void:
	var q := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	q.shape = circle
	q.transform = Transform2D(0.0, global_position + Vector2(0, -20))
	q.collision_mask = Layers.ENEMY | Layers.WORLD
	q.collide_with_areas = true
	for r in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var c: Node = r.collider
		if hits.has(c):
			continue
		hits.append(c)
		if c.has_method("interrupt"):
			c.interrupt(interrupt_time)
		if c.has_method("take_damage"):
			c.take_damage(damage, global_position)
