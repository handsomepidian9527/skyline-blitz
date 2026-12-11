class_name NestShell
extends Bullet
## NEST (nested loop) cannon shell: on hit or after split_distance px it splits into
## `split_count` pellets fanned around its heading - the inner loop.

@export var pellet_scene: PackedScene
@export var split_distance := 260.0
@export var split_count := 5
@export var split_spread_deg := 70.0
@export var pellet_speed := 560.0
@export var pellet_damage := 1

var _split_done := false


func _physics_process(delta: float) -> void:
	super(delta)
	if is_queued_for_deletion():
		return
	if not _split_done and travelled >= split_distance:
		_split(null)
		queue_free()


func _on_impact(target: Node) -> void:
	_split(target)


func _on_expire() -> void:
	_split(null)


func _split(ignore: Node) -> void:
	if _split_done or pellet_scene == null:
		return
	_split_done = true
	AudioManager.play_sfx(&"nest_split")
	var parent := get_parent()
	OneShotFx.spawn(parent, OneShotFx.HIT_SPARK, global_position).modulate = Color("c8ff6a")
	for i in split_count:
		var t := float(i) / maxi(split_count - 1, 1)
		var dir := direction.rotated(deg_to_rad(lerpf(-split_spread_deg * 0.5, split_spread_deg * 0.5, t)))
		var p: Bullet = pellet_scene.instantiate()
		p.setup(dir, pellet_speed, pellet_damage)
		if ignore:
			p._hit_ids[ignore.get_instance_id()] = true
		parent.add_child.call_deferred(p)
		p.position = global_position + dir * 6.0
		p.add_to_group(&"nest_pellet")
