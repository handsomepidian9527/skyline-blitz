class_name Pickup
extends Area2D
## Collectible dropped by supply crates: a weapon, a language power-up or extra BREAK bombs.
## Pops up, falls to the ground, bobs, blinks before despawning. The player decides what
## collecting means via Player.collect(pickup).

enum Kind { WEAPON, POWERUP, BOMBS, HEAL, SCORE, CURE, REVERT }

const TEXTURES := {
	&"for": preload("res://assets/sprites/items/pickup_for.png"),
	&"nest": preload("res://assets/sprites/items/pickup_nest.png"),
	&"while": preload("res://assets/sprites/items/pickup_while.png"),
	&"bomb": preload("res://assets/sprites/items/pickup_bomb.png"),
	&"python": preload("res://assets/sprites/items/pickup_python.png"),
	&"java": preload("res://assets/sprites/items/pickup_java.png"),
	&"kotlin": preload("res://assets/sprites/items/pickup_kotlin.png"),
	&"energy": preload("res://assets/sprites/items/pickup_energy.png"),
	&"pto": preload("res://assets/sprites/items/pickup_pto.png"),
	&"coffee": preload("res://assets/sprites/items/item_coffee.png"),
	&"donut": preload("res://assets/sprites/items/item_donut.png"),
	&"duck": preload("res://assets/sprites/items/item_duck.png"),
	&"snack": preload("res://assets/sprites/items/item_snack.png"),
}
const LAZY_TEXTURES := {
	&"cpp": "res://assets/sprites/items/pickup_cpp.png",
	&"revert": "res://assets/sprites/items/pickup_revert.png",
}
const WEAPON_RES := {
	&"for": preload("res://resources/weapons/for.tres"),
	&"nest": preload("res://resources/weapons/nest.tres"),
	&"while": preload("res://resources/weapons/while.tres"),
}
## Fun score items: id -> [points, floating-text name].
const SCORE_ITEMS := {
	&"coffee": [500, "AMERICANO"],
	&"donut": [800, "DONUT"],
	&"duck": [1000, "DEBUG DUCK"],
	&"snack": [1500, "SERVER SNACKS"],
}
## Weighted random loot table for reward = &"random". Python is placed by hand (max one tank
## per mission), so it never comes out of random drops; heavy weapons are rarer than score items.
const LOOT := [
	[&"for", 6], [&"nest", 4], [&"while", 4], [&"bomb", 8], [&"java", 3], [&"kotlin", 5],
	[&"energy", 8], [&"pto", 3], [&"coffee", 16], [&"donut", 13], [&"duck", 9], [&"snack", 5], [&"revert", 2],
]
const GRAVITY := 1100.0
const LIFETIME := 15.0

@export var kind := Kind.WEAPON
@export var weapon: WeaponData
@export var powerup_id: StringName = &"python"
@export var amount := 5

var _vel := Vector2(0, -260)
var _grounded := false
var _age := 0.0
var _sprite: Sprite2D


static func create(p_kind: Kind, p_weapon: WeaponData = null, p_powerup: StringName = &"", p_amount := 5) -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	p.weapon = p_weapon
	p.powerup_id = p_powerup
	p.amount = p_amount
	return p


## Builds a pickup from a reward id: for / nest / while / cpp / revert / bomb / python /
## java / kotlin / energy / coffee / donut / duck / snack / random.
static func from_reward(id: StringName) -> Pickup:
	if id == &"random":
		var total := 0
		for e: Array in LOOT:
			total += int(e[1])
		var roll := randi() % total
		for e: Array in LOOT:
			roll -= int(e[1])
			if roll < 0:
				id = e[0]
				break
	var weapon := _weapon_resource(id)
	if weapon:
		return create(Kind.WEAPON, weapon)
	if SCORE_ITEMS.has(id):
		return create(Kind.SCORE, null, id, int(SCORE_ITEMS[id][0]))
	match id:
		&"bomb": return create(Kind.BOMBS, null, &"", 5)
		&"energy": return create(Kind.HEAL, null, &"energy", 1)
		&"pto": return create(Kind.CURE, null, &"pto", 1)
		&"revert": return create(Kind.REVERT, null, &"revert", 1)
	return create(Kind.POWERUP, null, id)


static func _weapon_resource(id: StringName) -> WeaponData:
	if WEAPON_RES.has(id):
		return WEAPON_RES[id]
	if id == &"cpp":
		return ResourceLoader.load("res://resources/weapons/cpp.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as WeaponData
	return null


## Throws the pickup with its own starting velocity (loot sprayed by a collapsing tower).
func launch(vel: Vector2) -> void:
	_vel = vel
	_grounded = false


func get_icon_id() -> StringName:
	match kind:
		Kind.WEAPON:
			if weapon == null:
				return &"for"
			return weapon.icon_id if weapon.icon_id != &"" else weapon.sprite_set
		Kind.BOMBS: return &"bomb"
		Kind.HEAL: return &"energy"
		Kind.CURE: return &"pto"
	return powerup_id


func _ready() -> void:
	add_to_group(&"pickup")
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	z_index = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 26)
	shape.shape = rect
	shape.position = Vector2(0, -13)
	add_child(shape)
	_sprite = Sprite2D.new()
	var icon_id := get_icon_id()
	var texture: Texture2D = TEXTURES.get(icon_id)
	if texture == null and LAZY_TEXTURES.has(icon_id):
		texture = ResourceLoader.load(LAZY_TEXTURES[icon_id], "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	_sprite.texture = texture if texture else TEXTURES[&"for"]
	_sprite.position = Vector2(0, -14)
	add_child(_sprite)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	if not _grounded:
		_vel.y += GRAVITY * delta
		var motion := _vel * delta
		if _vel.y > 0.0:
			var q := PhysicsRayQueryParameters2D.create(global_position, global_position + motion + Vector2(0, 1), Layers.WORLD | Layers.PLATFORM)
			var hit := get_world_2d().direct_space_state.intersect_ray(q)
			if hit:
				global_position = hit.position
				_grounded = true
				return
		global_position += motion
	else:
		_sprite.position.y = -14.0 - 2.0 * absf(sin(_age * 4.0))
	if _age > LIFETIME - 3.0:
		visible = int(_age * 10.0) % 2 == 0


func _on_body_entered(body: Node) -> void:
	if body.has_method("collect") and body.collect(self):
		queue_free()
