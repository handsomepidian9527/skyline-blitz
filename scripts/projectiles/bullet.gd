class_name Bullet
extends Area2D
## Straight-flying projectile. Damages anything with take_damage(amount, source_position).
## Stops on solid world geometry; passes through one-way platforms.
## Subclasses override _on_impact() / _on_expire() (e.g. NEST splitting).

@export var speed := 700.0
@export var damage := 1
@export var lifetime := 1.0
@export var spark_tint := Color.WHITE
@export var pierce := false
## Tiny pixel "code" label riding with the bullet (FOR "i++", NEST "{}"). Stays upright.
@export var code_tag := ""
@export var code_tag_style: PixelFont.Style = PixelFont.Style.CYAN
@export var code_tag_offset := -20.0

const OFFSCREEN_MARGIN := 6.0

var direction := Vector2.RIGHT
var travelled := 0.0
var _age := 0.0
var _hit_ids: Dictionary = {}
var _last_pierce_pos := Vector2.INF


func setup(dir: Vector2, spd: float, dmg: int) -> void:
	direction = dir.normalized()
	speed = spd
	damage = dmg
	rotation = direction.angle()


func _ready() -> void:
	add_to_group(&"player_bullet")
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)
	if code_tag != "":
		var tag := Sprite2D.new()
		tag.name = "CodeTag"
		tag.texture = UiKit.text_tex(code_tag, code_tag_style)
		tag.position = Vector2(code_tag_offset, 0)
		tag.rotation = -rotation
		tag.modulate = Color(1, 1, 1, 0.85)
		add_child(tag)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		_on_expire()
		queue_free()
		return
	var step := direction * speed * delta
	travelled += step.length()
	global_position += step
	# Arcade rule: player shots die the moment they leave the camera view (no sniping
	# enemies that haven't scrolled in yet). No split / expire effect off screen.
	if not ScrollCamera.is_on_screen(self, global_position, OFFSCREEN_MARGIN):
		queue_free()


func _on_hit(target: Node) -> void:
	if is_queued_for_deletion():
		return
	if target.has_method("can_be_hit") and not target.can_be_hit():
		return  # enemy not on screen yet: the shot flies past
	if target.has_method("try_deflect") and target.try_deflect(direction, global_position):
		_on_deflected(target)
		queue_free()
		return
	if target.has_method("take_damage"):
		var id := target.get_instance_id()
		if _hit_ids.has(id):
			return
		_hit_ids[id] = true
		target.take_damage(damage, global_position)
		HitSpark.spawn(get_parent(), global_position, spark_tint)
		if pierce:
			var hit_pos := (target as Node2D).global_position if target is Node2D else global_position
			if _last_pierce_pos != Vector2.INF and get_parent():
				PierceArc.spawn(get_parent(), _last_pierce_pos, hit_pos)
			_last_pierce_pos = hit_pos
			return
		_on_impact(target)
	elif target is CollisionObject2D and (target as CollisionObject2D).collision_layer & Layers.WORLD:
		HitSpark.spawn(get_parent(), global_position, Color("ffd080"))
		_on_impact(target)
	else:
		return
	queue_free()


## Called when the bullet is destroyed by a hit (target or wall).
func _on_impact(_target: Node) -> void:
	pass


## Called when a shield (Firewall Trooper) blocks the shot. NEST shells don't split on it.
func _on_deflected(_target: Node) -> void:
	pass


## Called when the bullet runs out of lifetime.
func _on_expire() -> void:
	pass
