class_name WeaponController
extends Node2D
## Owns the current weapon, its cooldown and ammo. Falls back to default_weapon when ammo runs out.
## PROJECTILE weapons fire through try_fire(); BEAM weapons are driven every frame by process_beam().

signal weapon_changed(weapon: WeaponData, ammo: int)
signal ammo_changed(ammo: int)
signal fired(weapon: WeaponData)

@export var default_weapon: WeaponData

var current: WeaponData
var ammo := -1
var beam: LaserBeam
var _since_shot := 999.0


func _ready() -> void:
	beam = LaserBeam.new()
	add_child(beam)
	equip(default_weapon)


func _physics_process(delta: float) -> void:
	_since_shot += delta


## Picking up the weapon you already hold tops up its ammo.
## ammo_amount < 0 uses the weapon's max_ammo.
func equip(weapon: WeaponData, ammo_amount: int = -1) -> void:
	if beam and beam.active:
		beam.stop()
	var amount := weapon.max_ammo if (weapon and ammo_amount < 0) else ammo_amount
	if weapon != null and weapon == current and weapon.max_ammo >= 0:
		ammo = mini(ammo + amount, weapon.max_ammo * 2)
		ammo_changed.emit(ammo)
		return
	current = weapon
	ammo = 0 if weapon == null else amount
	_since_shot = 999.0
	weapon_changed.emit(current, ammo)


func has_infinite_ammo() -> bool:
	return current != null and current.max_ammo < 0


func is_beam() -> bool:
	return current != null and current.fire_mode == WeaponData.FireMode.BEAM


func scaled_damage(multiplier: float) -> int:
	return maxi(1, int(round(current.damage * multiplier)))


## Returns true if a shot was fired.
func try_fire(held: bool, just_pressed: bool, origin: Vector2, direction: Vector2, damage_mult := 1.0) -> bool:
	if current == null or is_beam() or current.projectile_scene == null:
		return false
	var can_tap := just_pressed and _since_shot >= current.tap_interval
	var can_hold := held and _since_shot >= current.fire_interval
	if not (can_tap or can_hold):
		return false
	_since_shot = 0.0
	_spawn(origin, direction, scaled_damage(damage_mult))
	var glow := Color(0.25, 0.62, 1.0, 0.95) if current.id == &"cpp" else Color(1.0, 0.55, 0.2, 0.9)
	HitSpark.glow(HitSpark.fx_parent(self), origin, glow, 0.7, 0.1)
	AudioManager.play_sfx(current.sfx)
	fired.emit(current)
	_consume(1)
	return true


## Call every physics frame. Returns true while the beam is firing.
func process_beam(firing: bool, origin: Vector2, direction: Vector2, damage_mult: float, delta: float) -> bool:
	if not (firing and is_beam() and ammo > 0):
		if beam.active:
			beam.stop()
		return false
	if beam.fire(origin, direction, current, scaled_damage(damage_mult), delta):
		_consume(1)
	return beam.active


func _consume(amount: int) -> void:
	if has_infinite_ammo():
		return
	ammo = maxi(ammo - amount, 0)
	ammo_changed.emit(ammo)
	if ammo <= 0:
		equip(default_weapon)


func _spawn(origin: Vector2, direction: Vector2, dmg: int) -> void:
	var container := get_tree().get_first_node_in_group(&"projectile_container")
	if container == null:
		container = get_tree().current_scene
	var count := maxi(current.projectiles_per_shot, 1)
	for i in count:
		var angle := 0.0
		if count > 1:
			angle = deg_to_rad(lerpf(-current.spread_deg * 0.5, current.spread_deg * 0.5, float(i) / (count - 1)))
		angle += deg_to_rad(randf_range(-current.random_spread_deg, current.random_spread_deg))
		var dir := direction.rotated(angle)
		var offset := direction.orthogonal() * randf_range(-current.jitter, current.jitter)
		var p := current.projectile_scene.instantiate()
		if p.has_method("setup"):
			p.setup(dir, current.projectile_speed, dmg)
		container.add_child(p)
		p.global_position = origin + offset
