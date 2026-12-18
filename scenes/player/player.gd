class_name Player
extends CharacterBody2D
## Hero controller: run, jump (coyote + buffer + variable height), drop through one-way
## platforms, crouch, 4-way aim, auto-melee at close range, 5-segment health with
## i-frames and knockback, weapon pickups (sprite set swaps per gun), BREAK grenades,
## language power-ups (BuffController), JVM shields, camera-provided x bounds.
##
## Origin is at the feet. Art faces right; the sprite is flipped for left.

signal health_changed(current: int, maximum: int)
signal hurt(amount: int)
signal died
signal weapon_changed(weapon: WeaponData, ammo: int)
signal ammo_changed(ammo: int)
signal grenades_changed(count: int)
signal shield_changed(count: int)
signal tank_changed(hp: int, max_hp: int)
signal downed_changed(is_downed: bool)
## Burnout Zombie state: hp > 0 while zombified, (0, max) when cured.
signal zombie_changed(hp: int, max_hp: int)

enum Aim { FORWARD, UP, DOWN }

const MELEE_ANIM_TIME := 0.22
const HURT_STUN_TIME := 0.22
const DROP_THROUGH_TIME := 0.2
const FLICKER_INTERVAL := 0.06
const CROUCH_HEIGHT := 54.0
const SLASH_OFFSET := Vector2(40, -52)
const GRENADE_COOLDOWN := 0.35
const SHIELD_GRACE := 0.6
const REVERT_RADIUS := 360.0
const AUTO_AIM_RANGE := 520.0
const AUTO_AIM_MAX_ANGLE := deg_to_rad(65.0)
## Py-Slug tank (Python power-up): own 3-segment HP, heavier handling, slight auto-aim.
const TANK_MAX_HP := 3
const TANK_BODY := Vector2(72, 60)
const TANK_SPEED := 0.85
const TANK_JUMP := 0.88
const TANK_CROUCH_DROP := 12.0
const TANK_HIT_GRACE := 0.55
## Metal Slug style 360 degree Vulcan turret: rotates smoothly toward the 8-way input.
const CANNON_TURN := deg_to_rad(540.0)
const TANK_SHELL_SPEED := 560.0
## Burnout Zombie (2nd life bar): toxic fog infection, or once per mission instead of dying.
const ZOMBIE_MAX_HP := 3
const ZOMBIE_SPEED := 0.62
const ZOMBIE_JUMP := 0.85
const ZOMBIE_INVULN := 1.5
const ZOMBIE_MOUTH := Vector2(16, -72)
const CURE_HEAL := 3
const EJECT_VELOCITY := Vector2(190, -560)
const EJECT_INVULN := 1.5
const TANK_GUN := preload("res://resources/weapons/tank_gun.tres")
const AFTERIMAGE_INTERVAL := 0.05
const LOADING_BAR_OFFSET := Vector2(0, -128)
## Seconds without any input before the radio-call long idle plays.
const LONG_IDLE_TIME := 3.5
const ACTIVITY_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"shoot", &"grenade", &"overdrive",
]

@export_group("Movement")
@export var run_speed := 145.0
@export var crouch_speed_factor := 0.4
@export var ground_accel := 2150.0
@export var air_accel := 1350.0
@export var gravity := 1480.0
@export var max_fall_speed := 700.0
@export var jump_velocity := -565.0
@export var jump_cut_factor := 0.45
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12

@export_group("Combat")
@export var max_health := 5
@export var invuln_time := 1.5
@export var knockback := Vector2(215, -240)
@export var player_index := 0
## Announcer line per weapon pickup.
const WEAPON_VOICES := {&"for": &"vo_for", &"nest": &"vo_nest", &"while": &"vo_while", &"cpp": &"vo_cpp"}

@export var melee_damage := 3
@export var melee_cooldown := 0.3
@export var start_grenades := 10
@export var max_grenades := 30
@export var grenade_throw := Vector2(290, -340)

## Power-up hooks (driven by BuffController).
var speed_multiplier := 1.0
var damage_multiplier := 1.0
var auto_aim := false
var auto_aim_cone := AUTO_AIM_MAX_ANGLE
var tank_crouched := false
var _recoil_time := 0.0
var _recoil_power := 0.0
var in_tank := false
var tank_hp := 0
## Turret angle in radians (0 = right, screen space).
var cannon_angle := 0.0
var cannon_sprite: Sprite2D
var is_zombie := false
var zombie_hp := 0
var last_stand_used := false
var _vomit: ZombieBeam
var _zombie_t := 0.0
var _saved_weapon: WeaponData
var _saved_ammo := -1
var afterimages := false
var armored := false
var shield := 0

var health := max_health
var grenades := 10
var facing := 1
var aim := Aim.FORWARD
var is_crouching := false
var is_dead := false
var downed := false
var controls_enabled := true
## Cutscene guard (intro drop): hits are ignored without the i-frame blink.
var damage_immune := false
## Cutscene pose (intro drop landing): replaces the ground animation while set.
var pose_anim: StringName = &""
## Horizontal limits for the feet (set by ScrollCamera every frame).
var x_bounds := Vector2(-INF, INF)
var aim_target: Node2D
var character_id: StringName = &"cloud"

var _coyote := 0.0
var _jump_buffer := 0.0
var _invuln := 0.0
var _hurt_stun := 0.0
var _melee_anim := 0.0
var _melee_cd := 0.0
var _grenade_cd := 0.0
var _drop_timer := 0.0
var _was_on_floor := true
var _shoot_was_held := false
var _flash_tween: Tween
var _muzzle_fx: Node2D
var _idle_time := 0.0
var _afterimage_t := 0.0
var _frames_cache: Dictionary = {}
var _gun_kind: StringName = &"pistol"
var _long_idle_anim: StringName = &""
var _last_long_idle: StringName = &""
var _player_tag: PixelLabel
## Seedable so tests can verify the random long-idle rotation.
var long_idle_rng := RandomNumberGenerator.new()

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_shape: CollisionShape2D = $BodyShape
@onready var muzzle: Marker2D = $Muzzle
@onready var melee_area: Area2D = $MeleeArea
@onready var melee_shape: CollisionShape2D = $MeleeArea/CollisionShape2D
@onready var weapons: WeaponController = $WeaponController
@onready var buffs: BuffController = $BuffController
@onready var tank_sprite: AnimatedSprite2D = $TankSprite
@onready var drone: AIDrone = get_node_or_null(^"AIDrone")

@onready var _stand_size: Vector2 = (body_shape.shape as RectangleShape2D).size
@onready var _crouch_size := Vector2(_stand_size.x, CROUCH_HEIGHT)
@onready var _reticle := AimReticle.new()


func _ready() -> void:
	add_to_group(&"player")
	body_shape.shape = body_shape.shape.duplicate()
	sprite.material = sprite.material.duplicate() if sprite.material else null
	tank_sprite.material = tank_sprite.material.duplicate() if tank_sprite.material else null
	tank_sprite.visible = false
	cannon_sprite = Sprite2D.new()
	cannon_sprite.name = "TankCannon"
	cannon_sprite.texture = preload("res://assets/sprites/units/tank_cannon.png")
	cannon_sprite.hframes = TankArt.CANNON_DIRS
	cannon_sprite.visible = false
	cannon_sprite.z_index = 1
	add_child(cannon_sprite)
	add_child(_reticle)
	# Load every hero sheet up front so weapon / armor swaps never hitch (web friendly).
	for kind in HeroArt.KINDS:
		for arm in [false, true]:
			var n := HeroArt.sheet_name(kind, arm)
			_frames_cache[n] = load("res://assets/sprites/player/%s_frames.tres" % n)
	sprite.play(&"idle")
	sprite.frame_changed.connect(_on_sprite_frame_changed)
	long_idle_rng.randomize()
	weapons.weapon_changed.connect(_on_weapon_changed)
	weapons.ammo_changed.connect(func(a: int) -> void: ammo_changed.emit(a))
	weapons.fired.connect(_on_fired)
	_apply_character(Game.p2_character if player_index == 1 else Game.character_id)
	AgentGear.attach(sprite, character_id, self)
	health = max_health
	grenades = start_grenades
	_apply_carry()
	_on_weapon_changed(weapons.current, weapons.ammo)
	if Game.mode == Game.Mode.COOP:
		_player_tag = PixelLabel.new()
		_player_tag.name = "PlayerTag"
		_player_tag.text = "1P" if player_index == 0 else "2P"
		_player_tag.style = PixelFont.Style.CYAN if player_index == 1 else PixelFont.Style.GOLD
		_player_tag.position = Vector2(-11, -139)
		_player_tag.z_index = 8
		add_child(_player_tag)
	health_changed.emit.call_deferred(health, max_health)
	grenades_changed.emit.call_deferred(grenades)
	shield_changed.emit.call_deferred(shield)


func _act(name: StringName) -> StringName:
	return name if player_index == 0 else StringName("p2_" + String(name))


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	if is_dead or downed:
		weapons.process_beam(false, Vector2.ZERO, Vector2.RIGHT, 1.0, delta)
		velocity.x = move_toward(velocity.x, 0.0, ground_accel * delta)
		_apply_gravity(delta)
		move_and_slide()
		return

	var can_act := controls_enabled and _hurt_stun <= 0.0 and not is_instance_valid(_vomit)
	var input_x := Input.get_axis(_act(&"move_left"), _act(&"move_right")) if can_act else 0.0
	var up := can_act and Input.is_action_pressed(_act(&"move_up"))
	var down := can_act and Input.is_action_pressed(_act(&"move_down"))

	if absf(input_x) > 0.1 and _melee_anim <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	var on_floor := is_on_floor()
	if in_tank:
		_set_tank_crouch(on_floor and down and not up)
		_update_cannon(input_x, up, down, delta)
	_update_crouch(on_floor and down and not up and not in_tank)
	_update_aim(on_floor, up, down)

	# Horizontal
	var target_speed := input_x * run_speed * speed_multiplier * (TANK_SPEED if in_tank else 1.0) * (ZOMBIE_SPEED if is_zombie else 1.0)
	if is_crouching:
		target_speed *= crouch_speed_factor
	if _hurt_stun <= 0.0:
		var accel := ground_accel if on_floor else air_accel
		velocity.x = move_toward(velocity.x, target_speed, accel * speed_multiplier * delta)

	# Jump / drop-through
	if on_floor:
		_coyote = coyote_time
	if can_act and Input.is_action_just_pressed(_act(&"jump")):
		_jump_buffer = jump_buffer_time
	if _jump_buffer > 0.0:
		if down and on_floor and _standing_on_one_way():
			_drop_through()
			_jump_buffer = 0.0
		elif _coyote > 0.0:
			velocity.y = jump_velocity * (TANK_JUMP if in_tank else (ZOMBIE_JUMP if is_zombie else 1.0))
			_coyote = 0.0
			_jump_buffer = 0.0
			_update_crouch(false)
			AudioManager.play_sfx(&"jump")
	if velocity.y < 0.0 and not Input.is_action_pressed(_act(&"jump")) and _hurt_stun <= 0.0:
		velocity.y = maxf(velocity.y, jump_velocity * (TANK_JUMP if in_tank else (ZOMBIE_JUMP if is_zombie else 1.0)) * jump_cut_factor)

	_apply_gravity(delta)
	move_and_slide()
	_apply_bounds()

	if is_on_floor() and not _was_on_floor:
		AudioManager.play_sfx(&"land", 0.1, -6.0)
	_was_on_floor = is_on_floor()

	_update_auto_aim()
	var beaming := false
	if can_act:
		beaming = _handle_attack(delta)
		_handle_grenade()
		if drone and Input.is_action_just_pressed(_act(&"overdrive")):
			drone.try_overdrive()
	if beaming:
		ScrollCamera.shake_at(self, 0.035)
	if not beaming:
		weapons.process_beam(false, muzzle.global_position, get_fire_direction(), damage_multiplier, delta)
	_update_idle_timer(delta)
	_update_animation()
	_update_recoil(delta)
	_update_afterimages(delta)


# --- Combat -----------------------------------------------------------------

## Returns true while a beam weapon is firing this frame.
func _handle_attack(delta: float) -> bool:
	# Edge detected from our own previous state so press/hold are always consistent.
	var held := Input.is_action_pressed(_act(&"shoot"))
	var pressed := held and not _shoot_was_held
	_shoot_was_held = held
	if not (pressed or held) or _melee_anim > 0.0:
		return false
	if pressed and _melee_cd <= 0.0 and aim != Aim.DOWN and not in_tank:
		var targets := _melee_targets()
		if not targets.is_empty():
			_do_melee(targets)
			return false
	if weapons.is_beam():
		return weapons.process_beam(held, muzzle.global_position, get_fire_direction(), damage_multiplier, delta)
	weapons.try_fire(held, pressed, muzzle.global_position, get_fire_direction(), damage_multiplier)
	return false


func _handle_grenade() -> void:
	if not Input.is_action_just_pressed(_act(&"grenade")) or _grenade_cd > 0.0 or grenades <= 0:
		return
	if is_zombie and is_instance_valid(_vomit):
		return
	_grenade_cd = GRENADE_COOLDOWN
	grenades -= 1
	grenades_changed.emit(grenades)
	if in_tank:
		_fire_tank_shell()
		return
	if is_zombie:
		_zombie_vomit()
		return
	var vel := Vector2(grenade_throw.x * facing + velocity.x * 0.4, grenade_throw.y)
	if aim == Aim.UP:
		vel = Vector2(110.0 * facing, -560.0)
	Grenade.throw(HitSpark.fx_parent(self), global_position + Vector2(10 * facing, -62), vel)
	AudioManager.play_sfx(&"grenade_throw")


## Same-frame shape query (Area2D overlaps lag one physics step, which hit targets behind
## the player right after turning around).
func _melee_targets() -> Array[Node]:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = melee_shape.shape
	q.transform = melee_shape.global_transform
	q.collision_mask = melee_area.collision_mask
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var result: Array[Node] = []
	for r in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var n: Node = r.collider
		if n != self and n.has_method("take_damage") and not result.has(n):
			result.append(n)
	return result


func _do_melee(targets: Array[Node]) -> void:
	_melee_anim = MELEE_ANIM_TIME
	_melee_cd = melee_cooldown
	AudioManager.play_sfx(&"melee")
	var dmg := int(ceil(melee_damage * damage_multiplier))
	Game.melee_strike = true
	for t in targets:
		if t.has_method("take_melee"):
			t.take_melee(dmg, global_position)
		else:
			t.take_damage(dmg, global_position)
		HitSpark.spawn(get_parent(), (t as Node2D).global_position + Vector2(-facing * 8, -40), Color("c8f8ff"))
	Game.melee_strike = false
	sprite.play(&"melee")
	Game.hitstop(2)
	var slash := OneShotFx.spawn(self, OneShotFx.SLASH, global_position, 0.0, facing < 0)
	if slash:
		slash.position = Vector2(SLASH_OFFSET.x * facing, SLASH_OFFSET.y)


func _on_fired(weapon: WeaponData) -> void:
	_recoil_power = 5.0 if weapon.id in [&"for", &"nest", &"cpp", &"tank"] else 2.0
	_recoil_time = 0.12
	# Exaggerated muzzle flash that sticks to the barrel, plus a brass casing thrown backwards.
	if is_instance_valid(_muzzle_fx):
		_muzzle_fx.queue_free()
	_muzzle_fx = OneShotFx.spawn(muzzle, OneShotFx.MUZZLE_FLASH, muzzle.global_position,
		get_fire_direction().angle(), false, FxArt.MUZZLE_PIVOT, 6)
	_muzzle_fx.scale = Vector2.ONE * weapon.flash_scale
	if weapon.id == &"cpp":
		_muzzle_fx.modulate = Color(0.35, 0.65, 1.0, 1.0)
	if weapon.shake > 0.0:
		ScrollCamera.shake_at(self, weapon.shake)
	if weapon.eject_shell:
		var eject := HeroArt.eject_point(_gun_kind, _aim_name(), is_crouching)
		ShellCasing.eject(get_parent(), global_position + Vector2(eject.x * facing, eject.y), facing)
	if weapon.id == &"cpp":
		_emit_memory_leak()


func _emit_memory_leak() -> void:
	var parent := HitSpark.fx_parent(self)
	FloatingText.spawn(parent, muzzle.global_position + Vector2(-30, -36), "MEMORY LEAK!", PixelFont.Style.RED)
	for i in 12:
		var dot := GlitchDot.spawn(parent, muzzle.global_position)
		dot.color = Color("ff344f")
		dot.size = randf_range(2.0, 4.0)
		dot.life = randf_range(0.18, 0.34)
		dot.vel = Vector2(randf_range(-130.0, 130.0), randf_range(-135.0, 40.0))


func get_aim_vector() -> Vector2:
	match aim:
		Aim.UP: return Vector2.UP
		Aim.DOWN: return Vector2.DOWN
	return Vector2(facing, 0)


## Aim vector, bent toward the locked target while Python auto-aim is active.
func get_fire_direction() -> Vector2:
	if in_tank:
		return Vector2.from_angle(cannon_angle)
	var base := get_aim_vector()
	if aim_target == null or not is_instance_valid(aim_target):
		return base
	var to := (_target_point(aim_target) - muzzle.global_position).normalized()
	return to if absf(base.angle_to(to)) <= auto_aim_cone else base


func _target_point(t: Node2D) -> Vector2:
	return t.get_aim_point() if t.has_method("get_aim_point") else t.global_position + Vector2(0, -36)


func _update_auto_aim() -> void:
	aim_target = null
	if auto_aim:
		var base := get_aim_vector()
		var best := INF
		for e: Node in get_tree().get_nodes_in_group(&"enemy"):
			var n := e as Node2D
			if n == null or (e.has_method("is_alive") and not e.is_alive()):
				continue
			var d := _target_point(n) - muzzle.global_position
			if d.length() > AUTO_AIM_RANGE or absf(base.angle_to(d)) > auto_aim_cone:
				continue
			if d.length() < best:
				best = d.length()
				aim_target = n
	_reticle.target = aim_target


## Generic damage entry point used by enemies, bullets and hazards.
## JVM shields absorb hits first. Returns true if the hit landed (health or shield).
func take_damage(amount: int = 1, source_position: Vector2 = Vector2.INF) -> bool:
	if is_dead or downed or damage_immune or _invuln > 0.0 or amount <= 0:
		return false
	if in_tank:
		return _damage_tank(source_position)
	if is_zombie:
		return _damage_zombie(source_position)
	if shield > 0:
		set_shield(shield - 1)
		_invuln = SHIELD_GRACE
		AudioManager.play_sfx(&"shield_hit")
		_flash(Color("8ff4ff"))
		return true
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	hurt.emit(amount)
	_flash()
	if health == 0:
		if not last_stand_used:
			# Last stand: once per mission the hero burns out into a zombie instead of dying.
			last_stand_used = true
			become_zombie("BURNOUT!")
			return true
		if Game.mode == Game.Mode.COOP:
			_down()
		else:
			_die()
		return true
	AudioManager.play_sfx(&"hurt")
	_invuln = invuln_time
	_hurt_stun = HURT_STUN_TIME
	_melee_anim = 0.0
	var dir := -facing
	if source_position != Vector2.INF and not is_equal_approx(source_position.x, global_position.x):
		dir = 1 if global_position.x > source_position.x else -1
	velocity = Vector2(knockback.x * dir, knockback.y)
	return true


func heal(amount: int = 1) -> void:
	if is_dead or downed:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func is_invulnerable() -> bool:
	return _invuln > 0.0


## Grants i-frames without damage (respawn, Java loading, cutscenes).
func set_invulnerable(seconds: float) -> void:
	_invuln = maxf(_invuln, seconds)


func set_shield(count: int) -> void:
	shield = maxi(count, 0)
	shield_changed.emit(shield)


func set_armored(on: bool) -> void:
	if armored == on:
		return
	armored = on
	_flash(Color("ffd070"))
	_refresh_frames()


func show_loading_bar(seconds: float) -> void:
	var bar := LoadingBar.new()
	bar.duration = seconds
	bar.position_offset = LOADING_BAR_OFFSET
	bar.position = LOADING_BAR_OFFSET
	add_child(bar)


## Called by Pickup on contact. Returns true if the pickup was consumed.
func collect(p: Pickup) -> bool:
	if is_dead or downed:
		return false
	var parent := HitSpark.fx_parent(self)
	var at := global_position + Vector2(-24, -110)
	match p.kind:
		Pickup.Kind.WEAPON:
			if p.weapon == null:
				return false
			if in_tank:
				# The weapon waits in your pocket until you leave the tank.
				if _saved_weapon == p.weapon and p.weapon.max_ammo >= 0:
					_saved_ammo = mini(_saved_ammo + p.weapon.max_ammo, p.weapon.max_ammo * 2)
				else:
					_saved_weapon = p.weapon
					_saved_ammo = p.weapon.max_ammo
			else:
				weapons.equip(p.weapon)
			AudioManager.play_sfx(&"pickup_weapon")
			var callout := p.weapon.pickup_callout if p.weapon.pickup_callout != "" else p.weapon.display_name + "!"
			FloatingText.spawn(parent, at, callout, PixelFont.Style.GOLD)
			if WEAPON_VOICES.has(p.weapon.id):
				Game.announce(WEAPON_VOICES[p.weapon.id])
		Pickup.Kind.BOMBS:
			grenades = mini(grenades + p.amount, max_grenades)
			grenades_changed.emit(grenades)
			AudioManager.play_sfx(&"pickup_weapon")
			FloatingText.spawn(parent, at, "BOMB +%d" % p.amount, PixelFont.Style.RED)
		Pickup.Kind.POWERUP:
			if p.powerup_id == &"python":
				if is_zombie:
					return false  # zombies can't drive: cure first, the tank waits
				board_tank()
			else:
				buffs.apply(p.powerup_id)
		Pickup.Kind.CURE:
			if is_zombie:
				cure()
			else:
				heal(1)
				FloatingText.spawn(parent, at, "PTO +%d" % Game.add_score(500), PixelFont.Style.CYAN)
				AudioManager.play_sfx(&"heal")
		Pickup.Kind.HEAL:
			if health < max_health:
				heal(1)
				FloatingText.spawn(parent, at, "HP +1", PixelFont.Style.CYAN)
			else:
				FloatingText.spawn(parent, at, "+%d" % Game.add_score(300))
			AudioManager.play_sfx(&"heal")
		Pickup.Kind.SCORE:
			var info: Array = Pickup.SCORE_ITEMS.get(p.powerup_id, [p.amount, "BONUS"])
			var got := Game.add_score(p.amount)
			AudioManager.play_sfx(&"coin")
			FloatingText.spawn(parent, at + Vector2(-20, 0), "%s +%d" % [info[1], got], PixelFont.Style.GOLD)
		Pickup.Kind.REVERT:
			_collect_revert(parent, at)
	return true


func _collect_revert(parent: Node, at: Vector2) -> void:
	var previous_health := health
	health = mini(health + 2, max_health)
	if health != previous_health:
		health_changed.emit(health, max_health)
	var cleared := 0
	for group: StringName in [&"enemy_bullet", &"homing_missile", &"boss_shell"]:
		for projectile in get_tree().get_nodes_in_group(group):
			if not (projectile is Node2D) or (projectile as Node2D).global_position.distance_squared_to(global_position) > REVERT_RADIUS * REVERT_RADIUS:
				continue
			if projectile.has_method("pop"):
				projectile.pop()
			else:
				projectile.queue_free()
			cleared += 1
	FloatingText.spawn(parent, at + Vector2(-36, -4), "git revert HEAD", PixelFont.Style.CYAN)
	if cleared > 0:
		FloatingText.spawn(parent, at + Vector2(-12, 14), "REWIND %d" % cleared, PixelFont.Style.GOLD)
	ScreenFx.rewind_flash()
	for i in 4:
		var ghost := Afterimage.spawn_from(sprite, Color(0.32, 0.92, 1.0, 0.72 - i * 0.14))
		if ghost:
			ghost.global_position += Vector2(-facing * (i + 1) * 14.0, -i * 2.0)
			ghost.add_to_group(&"rewind_afterimage")
	AudioManager.play_sfx(&"gc_clear")
	AudioManager.play_voice(&"vo_revert")
	if Game.mode != Game.Mode.COOP:
		return
	var teammate: Player
	var nearest_distance: float = INF
	for candidate in get_tree().get_nodes_in_group(&"player"):
		var hero := candidate as Player
		if hero and hero != self and hero.downed and not hero.is_dead:
			var distance: float = hero.global_position.distance_squared_to(global_position)
			if distance < nearest_distance:
				teammate = hero
				nearest_distance = distance
	if teammate:
		teammate.global_position = global_position + Vector2(34.0 * facing, 0.0)
		teammate.revive(2)


func _die() -> void:
	if Game.mode == Game.Mode.COOP:
		_down()
		return
	is_dead = true
	_invuln = 0.0
	_update_crouch(false)
	sprite.visible = true
	sprite.modulate.a = 1.0
	sprite.play(&"dead")
	velocity = Vector2(-facing * 60.0, -180.0)
	AudioManager.play_sfx(&"player_death")
	died.emit()


func _down() -> void:
	if downed or is_dead:
		return
	if in_tank:
		_eject()
	if health != 0:
		health = 0
		health_changed.emit(health, max_health)
	downed = true
	controls_enabled = false
	_invuln = 0.0
	_hurt_stun = 0.0
	_melee_anim = 0.0
	velocity = Vector2.ZERO
	if weapons.beam.active:
		weapons.beam.stop()
	if is_instance_valid(_vomit):
		_vomit.stop()
		_vomit = null
	if is_zombie:
		is_zombie = false
		zombie_hp = 0
		_zombie_t = 0.0
		var mat := sprite.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter(&"zombie", false)
			mat.set_shader_parameter(&"zombie_pulse", 0.0)
		zombie_changed.emit(0, ZOMBIE_MAX_HP)
	_update_crouch(false)
	_sprite_up()
	sprite.play(&"dead")
	AudioManager.play_sfx(&"player_death")
	downed_changed.emit(true)


func revive(hp := 2) -> void:
	if not downed:
		return
	downed = false
	is_dead = false
	health = clampi(hp, 1, max_health)
	controls_enabled = true
	velocity = Vector2.ZERO
	_invuln = 0.0
	_update_crouch(false)
	_sprite_up()
	sprite.play(&"idle")
	set_invulnerable(2.0)
	health_changed.emit(health, max_health)
	downed_changed.emit(false)
	AudioManager.play_sfx(&"heal")


func _sprite_up() -> void:
	tank_sprite.visible = false
	if cannon_sprite:
		cannon_sprite.visible = false
	sprite.visible = true
	sprite.modulate.a = 1.0


static func nearest_alive(from: Vector2) -> Player:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var closest: Player
	var best_distance: float = INF
	for candidate in tree.get_nodes_in_group(&"player"):
		var hero := candidate as Player
		if hero and not hero.is_dead and not hero.downed:
			var distance: float = hero.global_position.distance_squared_to(from)
			if distance < best_distance:
				closest = hero
				best_distance = distance
	return closest


func _visual() -> AnimatedSprite2D:
	return tank_sprite if in_tank else sprite


func _flash(color := Color.WHITE) -> void:
	var mat := _visual().material as ShaderMaterial
	if mat:
		if _flash_tween:
			_flash_tween.kill()
		mat.set_shader_parameter(&"flash_color", color)
		mat.set_shader_parameter(&"flash", 1.0)
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"flash", v), 1.0, 0.0, 0.18)
	HitSpark.glow(HitSpark.fx_parent(self), global_position + Vector2(0, -54), color, 1.15, 0.18)


# --- Agent ----------------------------------------------------------------------

## Stats + palette of the selected agent (Characters). Called before health is initialised.
func _apply_character(id: StringName) -> void:
	character_id = id
	var c := Characters.get_data(id)
	max_health = c["max_health"]
	run_speed *= c["speed"]
	start_grenades = c["grenades"]
	if drone:
		drone.energy_gain = c["ai_gain"]
	Characters.apply_palette(sprite.material as ShaderMaterial, id)


# --- Sprite sets ----------------------------------------------------------------

func _on_weapon_changed(w: WeaponData, a: int) -> void:
	_gun_kind = w.sprite_set if w else &"pistol"
	_refresh_frames()
	weapon_changed.emit(w, a)


func get_sprite_set_name() -> String:
	return HeroArt.sheet_name(_gun_kind, armored)


## Swaps to the sheet for the current gun / armor without restarting the animation.
func _refresh_frames() -> void:
	var frames: SpriteFrames = _frames_cache.get(get_sprite_set_name())
	if frames == null or sprite.sprite_frames == frames:
		return
	var anim := sprite.animation
	var f := sprite.frame
	var prog := sprite.frame_progress
	sprite.sprite_frames = frames
	sprite.play(anim if frames.has_animation(anim) else &"idle")
	sprite.set_frame_and_progress(mini(f, frames.get_frame_count(sprite.animation) - 1), prog)


func _update_afterimages(delta: float) -> void:
	if not afterimages or in_tank or absf(velocity.x) < 20.0:
		return
	_afterimage_t -= delta
	if _afterimage_t <= 0.0:
		_afterimage_t = AFTERIMAGE_INTERVAL
		Afterimage.spawn_from(sprite, Color(0.75, 0.45, 1.0, 0.55) if Engine.get_physics_frames() % 6 < 3 else Color(1.0, 0.6, 0.2, 0.55))


# --- Movement helpers -------------------------------------------------------

func _apply_bounds() -> void:
	var half := (body_shape.shape as RectangleShape2D).size.x * 0.5
	var lo := x_bounds.x + half
	var hi := x_bounds.y - half
	if global_position.x < lo:
		global_position.x = lo
		velocity.x = maxf(velocity.x, 0.0)
	elif global_position.x > hi:
		global_position.x = hi
		velocity.x = minf(velocity.x, 0.0)


func _tick_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_hurt_stun = maxf(_hurt_stun - delta, 0.0)
	_melee_anim = maxf(_melee_anim - delta, 0.0)
	_melee_cd = maxf(_melee_cd - delta, 0.0)
	_grenade_cd = maxf(_grenade_cd - delta, 0.0)
	if _drop_timer > 0.0:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			set_collision_mask_value(2, true)
	if _invuln > 0.0:
		_invuln = maxf(_invuln - delta, 0.0)
		var blink := int(_invuln / FLICKER_INTERVAL) % 2 == 0
		_visual().modulate.a = 1.0 if (_invuln <= 0.0 or blink) else 0.25
	elif not is_dead:
		sprite.modulate.a = 1.0
		tank_sprite.modulate.a = 1.0


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _update_recoil(delta: float) -> void:
	_recoil_time = maxf(0.0, _recoil_time - delta)
	var kick := -float(facing) * _recoil_power * (_recoil_time / 0.12)
	if in_tank:
		tank_sprite.position.x = kick
		cannon_sprite.position.x += kick
	elif not is_zombie:
		sprite.position.x = kick
		sprite.rotation = kick * 0.012


func _set_tank_crouch(want: bool) -> void:
	if tank_crouched == want:
		return
	tank_crouched = want
	var rect := body_shape.shape as RectangleShape2D
	rect.size = Vector2(TANK_BODY.x, TANK_BODY.y - (TANK_CROUCH_DROP if want else 0.0))
	body_shape.position.y = -rect.size.y * 0.5
	tank_sprite.position.y = -46.0 + (TANK_CROUCH_DROP if want else 0.0)


func _update_crouch(want: bool) -> void:
	if want == is_crouching:
		return
	is_crouching = want
	var rect := body_shape.shape as RectangleShape2D
	rect.size = _crouch_size if want else _stand_size
	body_shape.position.y = -rect.size.y * 0.5


func _update_aim(on_floor: bool, up: bool, down: bool) -> void:
	if in_tank:
		aim = Aim.FORWARD
		muzzle.position = cannon_pivot() + Vector2.from_angle(cannon_angle) * TankArt.CANNON_LEN
		melee_shape.position.x = absf(melee_shape.position.x) * facing
		return
	if up:
		aim = Aim.UP
	elif down and not on_floor:
		aim = Aim.DOWN
	else:
		aim = Aim.FORWARD
	# Muzzle offsets come from the art definition (HeroArt) so they always match the sprite.
	var p := HeroArt.muzzle_point(_gun_kind, _aim_name(), is_crouching)
	muzzle.position = Vector2(p.x * facing, p.y)
	melee_shape.position.x = absf(melee_shape.position.x) * facing


func _aim_name() -> StringName:
	match aim:
		Aim.UP: return &"up"
		Aim.DOWN: return &"down"
	return &"fwd"


func _standing_on_one_way() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.7:
			var col := c.get_collider() as CollisionObject2D
			if col and col.collision_layer & Layers.PLATFORM:
				return true
	return false


func _drop_through() -> void:
	set_collision_mask_value(2, false)
	_drop_timer = DROP_THROUGH_TIME
	position.y += 1.0
	_update_crouch(false)


func _update_animation() -> void:
	if in_tank:
		_update_tank_animation()
		return
	sprite.flip_h = facing < 0
	if is_zombie:
		# Shambling sway.
		_zombie_t += get_physics_process_delta_time()
		sprite.rotation = sin(_zombie_t * 4.5) * 0.07
		sprite.position.x = sin(_zombie_t * 2.3) * 2.0
		var mat := sprite.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter(&"zombie_pulse", 0.5 + 0.5 * sin(_zombie_t * 3.0))
	var anim: StringName
	if _hurt_stun > 0.0:
		anim = &"hurt"
	elif _melee_anim > 0.0:
		return  # let melee play out
	elif is_on_floor():
		if pose_anim != &"" and sprite.sprite_frames.has_animation(pose_anim):
			anim = pose_anim
		elif is_crouching:
			anim = &"crouch_walk" if absf(velocity.x) > 5.0 else &"crouch"
		elif aim == Aim.UP:
			anim = &"aim_up"
		elif absf(velocity.x) > 5.0:
			anim = &"run"
		elif is_long_idle():
			anim = _current_long_idle()
		else:
			_long_idle_anim = &""
			anim = &"idle"
	else:
		match aim:
			Aim.DOWN: anim = &"aim_down"
			Aim.UP: anim = &"aim_up"
			_: anim = &"jump" if velocity.y < 0.0 else &"fall"
	if sprite.animation != anim:
		if anim == &"idle_radio":
			AudioManager.play_sfx(&"radio_beep")
		sprite.play(anim)


# --- Long idle ------------------------------------------------------------------

## Any held gameplay action, movement, airtime, hurt or melee resets the long-idle timer,
## so the radio animation is interrupted on the very frame the player acts.
func _update_idle_timer(delta: float) -> void:
	var active := not is_on_floor() or absf(velocity.x) > 5.0 or _hurt_stun > 0.0 \
		or _melee_anim > 0.0 or is_crouching or not controls_enabled or weapons.beam.active or in_tank or is_zombie
	if not active:
		for a in ACTIVITY_ACTIONS:
			if Input.is_action_pressed(_act(a)):
				active = true
				break
	_idle_time = 0.0 if active else _idle_time + delta
	if active:
		_long_idle_anim = &"" 


func is_long_idle() -> bool:
	return _idle_time >= LONG_IDLE_TIME


## Each long-idle gag plays once; when it ends a different one is picked at random.
func _current_long_idle() -> StringName:
	var finished := sprite.animation == _long_idle_anim and not sprite.is_playing()
	if _long_idle_anim == &"" or finished:
		_long_idle_anim = choose_long_idle()
		sprite.play(_long_idle_anim)
	return _long_idle_anim


func choose_long_idle() -> StringName:
	var pool := HeroArt.LONG_IDLE_ANIMS.filter(func(a: StringName) -> bool: return a != _last_long_idle)
	var pick: StringName = pool[long_idle_rng.randi_range(0, pool.size() - 1)]
	_last_long_idle = pick
	return pick


func _on_sprite_frame_changed() -> void:
	if sprite.animation == &"idle_coding" and sprite.frame == HeroArt.CODING_GOOD_FRAME:
		AudioManager.play_sfx(&"good")
		FloatingText.spawn(HitSpark.fx_parent(self), global_position + Vector2(18 * facing, -128), "GOOD!", PixelFont.Style.GOLD, 2)
	elif sprite.animation == &"idle_coding" and sprite.frame == 0:
		AudioManager.play_sfx(&"crate_break", 0.1, -10.0)


# --- Py-Slug tank (Python power-up) -------------------------------------------------

## Climb into the tank: own 3-segment HP, machine cannon with slight auto-aim, no time limit.
## Picking up another Python while mounted repairs it.
func board_tank() -> void:
	if is_dead:
		return
	var parent := HitSpark.fx_parent(self)
	if in_tank:
		tank_hp = TANK_MAX_HP
		tank_changed.emit(tank_hp, TANK_MAX_HP)
		FloatingText.spawn(parent, global_position + Vector2(-40, -120), "PY-SLUG REPAIRED", PixelFont.Style.CYAN)
		AudioManager.play_sfx(&"heal")
		return
	in_tank = true
	tank_hp = TANK_MAX_HP
	_update_crouch(false)
	_saved_weapon = weapons.current
	_saved_ammo = weapons.ammo
	if weapons.beam.active:
		weapons.beam.stop()
	weapons.equip(TANK_GUN)
	var rect := body_shape.shape as RectangleShape2D
	rect.size = TANK_BODY
	body_shape.position.y = -TANK_BODY.y * 0.5
	sprite.visible = false
	tank_sprite.visible = true
	tank_sprite.modulate.a = 1.0
	tank_sprite.play(&"idle")
	auto_aim = false
	cannon_angle = 0.0 if facing > 0 else PI
	cannon_sprite.visible = true
	_update_cannon_sprite()
	set_invulnerable(0.6)
	AudioManager.play_sfx(&"tank_board")
	Game.announce(&"vo_python", PixelFont.Style.CYAN)
	ScrollCamera.shake_at(self, 0.3)
	FloatingText.spawn(parent, global_position + Vector2(0, -128), "import tank", PixelFont.Style.GOLD)
	for i in 6:
		HitSpark.spawn(parent, global_position + Vector2(randf_range(-30.0, 30.0), randf_range(-50.0, -6.0)), Color("5aa0f0"))
	tank_changed.emit(tank_hp, TANK_MAX_HP)


func _damage_tank(source_position: Vector2) -> bool:
	tank_hp -= 1
	tank_changed.emit(maxi(tank_hp, 0), TANK_MAX_HP)
	_flash()
	ScrollCamera.shake_at(self, 0.2)
	if tank_hp <= 0:
		_eject()
		return true
	AudioManager.play_sfx(&"hurt")
	_invuln = TANK_HIT_GRACE
	var dir := -facing
	if source_position != Vector2.INF and not is_equal_approx(source_position.x, global_position.x):
		dir = 1 if global_position.x > source_position.x else -1
	velocity.x = 130.0 * dir
	return true


## Tank destroyed: big blast, the hero is thrown up and back with 1.5 s of invulnerability and
## carries on on foot with the weapon he had before.
func _eject() -> void:
	_set_tank_crouch(false)
	var parent := HitSpark.fx_parent(self)
	in_tank = false
	tank_hp = 0
	Explosion.spawn_fx(parent, global_position + Vector2(0, -32), 1.7, 0.7)
	Game.hitstop(3)
	tank_sprite.visible = false
	cannon_sprite.visible = false
	sprite.visible = true
	var rect := body_shape.shape as RectangleShape2D
	rect.size = _stand_size
	body_shape.position.y = -_stand_size.y * 0.5
	auto_aim = false
	auto_aim_cone = AUTO_AIM_MAX_ANGLE
	weapons.equip(_saved_weapon if _saved_weapon else weapons.default_weapon, _saved_ammo)
	_saved_weapon = null
	global_position.y -= 10.0
	velocity = Vector2(-facing * EJECT_VELOCITY.x, EJECT_VELOCITY.y)
	_hurt_stun = 0.3
	_invuln = 0.0
	set_invulnerable(EJECT_INVULN)
	AudioManager.play_sfx(&"eject")
	FloatingText.spawn(parent, global_position + Vector2(-22, -120), "EJECT!", PixelFont.Style.GOLD, 2)
	tank_changed.emit(0, TANK_MAX_HP)


func _update_tank_animation() -> void:
	tank_sprite.flip_h = facing < 0
	var moving := is_on_floor() and absf(velocity.x) > 8.0
	var anim := &"move" if moving else &"idle"
	if tank_sprite.animation != anim:
		tank_sprite.play(anim)
	_update_cannon_sprite()


## Hero state handed over from the previous mission of an endless run.
func _apply_carry() -> void:
	var carried: Dictionary = Game.carry if player_index == 0 else Game.carry_p2
	if Game.mission <= 1 or carried.is_empty():
		return
	var c := carried
	health = clampi(int(c.get("health", max_health)) + Game.MISSION_HEAL, 1, max_health)
	grenades = maxi(int(c.get("grenades", start_grenades)), start_grenades)
	var path := String(c.get("weapon", ""))
	if path != "" and path != weapons.default_weapon.resource_path and ResourceLoader.exists(path):
		weapons.equip(load(path) as WeaponData, int(c.get("ammo", -1)))


# --- Py-Slug 360 degree Vulcan turret ------------------------------------------------

func cannon_pivot() -> Vector2:
	return Vector2(TankArt.PIVOT_FROM_FEET.x * facing, TankArt.PIVOT_FROM_FEET.y + (TANK_CROUCH_DROP if tank_crouched else 0.0))


## 8-way input picks the target direction (up, up-forward, forward, down-forward, back ...);
## the turret swings toward it along the shortest arc. No input keeps the current angle.
func _update_cannon(input_x: float, up: bool, down: bool, delta: float) -> void:
	var dir := Vector2(signf(input_x) if absf(input_x) > 0.3 else 0.0, (1.0 if down else 0.0) - (1.0 if up else 0.0))
	if dir != Vector2.ZERO:
		cannon_angle = rotate_toward(cannon_angle, dir.angle(), CANNON_TURN * delta)
	cannon_angle = wrapf(cannon_angle, -PI, PI)


func cannon_frame() -> int:
	return posmod(roundi(cannon_angle / (TAU / TankArt.CANNON_DIRS)), TankArt.CANNON_DIRS)


func _update_cannon_sprite() -> void:
	cannon_sprite.position = cannon_pivot()
	cannon_sprite.frame = cannon_frame()
	# Pointing back over the canopy: tuck the barrel behind the hull instead of across the glass.
	cannon_sprite.z_index = -1 if cos(cannon_angle) * facing < -0.2 else 1
	cannon_sprite.modulate.a = tank_sprite.modulate.a


## Q in the tank: heavy arcing main-cannon shell along the turret direction (costs one BOMB).
func _fire_tank_shell() -> void:
	var d := Vector2.from_angle(cannon_angle)
	var from := global_position + cannon_pivot() + d * (TankArt.CANNON_LEN + 4.0)
	var vel := d * TANK_SHELL_SPEED + Vector2(0, -170.0)
	TankShell.fire(HitSpark.fx_parent(self), from, vel)
	AudioManager.play_sfx(&"tank_cannon")
	ScrollCamera.shake_at(self, 0.25)
	var fx := OneShotFx.spawn(HitSpark.fx_parent(self), OneShotFx.MUZZLE_FLASH, from, cannon_angle, false, FxArt.MUZZLE_PIVOT, 6)
	if fx:
		fx.scale = Vector2.ONE * 2.0


# --- Burnout Zombie ---------------------------------------------------------------------

## Called by toxic fog globs. Returns true if the glob was used up.
func infect(_source := Vector2.INF) -> bool:
	if is_dead or downed or _invuln > 0.0:
		return false
	if in_tank:
		return _damage_tank(_source)
	if is_zombie:
		return false  # already a zombie: immune to more overtime
	if shield > 0:
		set_shield(shield - 1)
		_invuln = SHIELD_GRACE
		AudioManager.play_sfx(&"shield_hit")
		_flash(Color("8ff4ff"))
		return true
	become_zombie("OVERTIME!")
	return true


func cure_zombie() -> void:
	if not is_zombie:
		return
	is_zombie = false
	zombie_hp = 0
	_zombie_t = 0.0
	if is_instance_valid(_vomit):
		_vomit.stop()
		_vomit = null
	var mat := sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"zombie", false)
		mat.set_shader_parameter(&"zombie_pulse", 0.0)
	health = max_health
	zombie_changed.emit(0, ZOMBIE_MAX_HP)
	health_changed.emit(health, max_health)
	sprite.play(&"idle")


func become_zombie(reason: String) -> void:
	is_zombie = true
	zombie_hp = ZOMBIE_MAX_HP
	_hurt_stun = 0.0
	_invuln = 0.0
	set_invulnerable(ZOMBIE_INVULN)
	var mat := sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"zombie", true)
	_flash(Color("9aff6a"))
	AudioManager.play_sfx(&"infect")
	ScrollCamera.shake_at(self, 0.3)
	var parent := HitSpark.fx_parent(self)
	FloatingText.spawn(parent, global_position + Vector2(0, -130), reason, PixelFont.Style.MAGENTA, 2)
	FloatingText.spawn(parent, global_position + Vector2(0, -104), "BURNOUT ZOMBIE  Q = COFFEE BEAM", PixelFont.Style.CYAN)
	for i in 8:
		HitSpark.spawn(parent, global_position + Vector2(randf_range(-20.0, 20.0), randf_range(-80.0, -10.0)), Color("9aff6a"))
	zombie_changed.emit(zombie_hp, ZOMBIE_MAX_HP)


func _damage_zombie(source_position: Vector2) -> bool:
	zombie_hp = maxi(zombie_hp - 1, 0)
	zombie_changed.emit(zombie_hp, ZOMBIE_MAX_HP)
	_flash(Color("c8ff8a"))
	if zombie_hp == 0:
		_die()
		return true
	AudioManager.play_sfx(&"hurt")
	_invuln = invuln_time
	_hurt_stun = HURT_STUN_TIME
	var dir := -facing
	if source_position != Vector2.INF and not is_equal_approx(source_position.x, global_position.x):
		dir = 1 if global_position.x > source_position.x else -1
	velocity = Vector2(knockback.x * 0.7 * dir, knockback.y * 0.7)
	return true


## PTO form: back to human with 3 more life.
func cure() -> void:
	if not is_zombie:
		return
	is_zombie = false
	zombie_hp = 0
	health = mini(health + CURE_HEAL, max_health)
	sprite.rotation = 0.0
	sprite.position.x = 0.0
	var mat := sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"zombie", false)
		mat.set_shader_parameter(&"zombie_pulse", 0.0)
	set_invulnerable(1.0)
	_flash(Color("fff6a0"))
	AudioManager.play_sfx(&"cure")
	FloatingText.spawn(HitSpark.fx_parent(self), global_position + Vector2(0, -124), "PTO APPROVED!", PixelFont.Style.GOLD, 2)
	health_changed.emit(health, max_health)
	zombie_changed.emit(0, ZOMBIE_MAX_HP)


## Zombie super: a gush of black coffee + red bug garbage straight ahead (costs one BOMB).
func _zombie_vomit() -> void:
	_vomit = ZombieBeam.new()
	_vomit.dir = facing
	_vomit.position = Vector2(ZOMBIE_MOUTH.x * facing, ZOMBIE_MOUTH.y)
	add_child(_vomit)
	velocity.x = 0.0
	Game.hitstop(2)
	FloatingText.spawn(HitSpark.fx_parent(self), global_position + Vector2(40 * facing, -120), "BLEEARGH!", PixelFont.Style.RED)
