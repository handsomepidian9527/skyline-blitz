class_name AgentGear
extends Node2D
## Distinct pixel-art silhouette gear shared by Agent Select and in-game Player.
## Attached as a child of the hero's AnimatedSprite2D so it inherits exact position,
## scale, visibility, and never drifts across run / jump / crouch / aim_up / hurt.
## Automatically hides when the player transforms into Burnout Zombie or Py-Slug tank.

var character_id: StringName = &"cloud"
var source_sprite: AnimatedSprite2D
var player_owner: Node
var _t := 0.0


static func attach(spr: AnimatedSprite2D, char_id: StringName, owner_node: Node = null) -> AgentGear:
	var gear := AgentGear.new()
	gear.name = &"AgentGear"
	gear.character_id = char_id
	gear.source_sprite = spr
	gear.player_owner = owner_node
	gear.z_index = 1
	spr.add_child(gear)
	return gear


func _process(delta: float) -> void:
	_t += delta
	if player_owner and is_instance_valid(player_owner):
		var in_tank := bool(player_owner.get("in_tank"))
		var is_zombie := bool(player_owner.get("is_zombie"))
		visible = not in_tank and not is_zombie and (source_sprite == null or source_sprite.visible)
	else:
		visible = source_sprite == null or source_sprite.visible
	if visible:
		queue_redraw()


func _draw() -> void:
	if source_sprite == null:
		return
	var dir := -1.0 if source_sprite.flip_h else 1.0
	var anim_name := source_sprite.animation
	var crouch := anim_name == &"crouch" or anim_name == &"crouch_shoot"
	var aim_up := anim_name == &"aim_up" or anim_name == &"shoot_up"
	var run_bob := 0.0
	if anim_name == &"run" or anim_name == &"run_shoot":
		run_bob = -1.0 if source_sprite.frame % 2 == 1 else 0.0
	var head_y := (-16.0 if crouch else -30.0) + run_bob + (-1.0 if aim_up else 0.0)
	var torso_y := (-4.0 if crouch else -16.0) + run_bob
	match character_id:
		&"cloud":
			_draw_cloud_gear(dir, head_y, torso_y)
		&"hyper":
			_draw_hyper_gear(dir, head_y, torso_y)
		&"iron":
			_draw_iron_gear(dir, head_y, torso_y)


func _draw_cloud_gear(dir: float, head_y: float, torso_y: float) -> void:
	# Crimson tactical headband + fluttering twin tails + tactical chest rig.
	var wave := sin(_t * 11.0) * 2.5
	var band_col := Color("e8303a")
	var band_hi := Color("ff7a70")
	var dark := Color("1a0f14")
	# Headband wrap
	draw_rect(Rect2(-9.0, head_y - 3.0, 18.0, 4.0), dark)
	draw_rect(Rect2(-8.0, head_y - 2.0, 16.0, 2.0), band_col)
	draw_rect(Rect2(-6.0, head_y - 2.0, 10.0, 1.0), band_hi)
	# Fluttering tails trailing behind facing direction
	var tx := -dir * 9.0
	var tail1 := PackedVector2Array([
		Vector2(tx, head_y - 2.0),
		Vector2(tx - dir * 10.0, head_y - 4.0 + wave),
		Vector2(tx - dir * 12.0, head_y + 0.0 + wave),
		Vector2(tx, head_y + 1.0),
	])
	var tail2 := PackedVector2Array([
		Vector2(tx, head_y + 0.0),
		Vector2(tx - dir * 8.0, head_y + 3.0 - wave * 0.7),
		Vector2(tx - dir * 9.0, head_y + 6.0 - wave * 0.7),
		Vector2(tx, head_y + 2.0),
	])
	draw_colored_polygon(tail1, band_col)
	draw_colored_polygon(tail2, Color("b81c1c"))
	# Tactical vest cross-strap & pouches
	draw_rect(Rect2(-7.0, torso_y, 14.0, 12.0), Color("2b3244"))
	draw_rect(Rect2(-6.0, torso_y + 1.0, 12.0, 10.0), Color("404c66"))
	draw_rect(Rect2(-5.0, torso_y + 3.0, 4.0, 4.0), Color("1a0f14"))
	draw_rect(Rect2(-4.0, torso_y + 4.0, 2.0, 2.0), band_col)
	draw_rect(Rect2(1.0, torso_y + 3.0, 4.0, 4.0), Color("1a0f14"))
	draw_rect(Rect2(2.0, torso_y + 4.0, 2.0, 2.0), Color("ffd24a"))


func _draw_hyper_gear(dir: float, head_y: float, torso_y: float) -> void:
	# Sleek blue tactical visor/goggles + cyan aero light-armor shoulder fins.
	var cyan := Color("3ce8ff")
	var blue := Color("1c7ed6")
	var dark := Color("101828")
	# Blue goggles across eyes
	var gx := -4.0 if dir > 0.0 else -10.0
	draw_rect(Rect2(gx - 1.0, head_y - 1.0, 16.0, 6.0), dark)
	draw_rect(Rect2(gx, head_y, 14.0, 4.0), blue)
	draw_rect(Rect2(gx + (3.0 if dir > 0.0 else 1.0), head_y + 1.0, 9.0, 2.0), cyan)
	draw_rect(Rect2(gx + (7.0 if dir > 0.0 else 2.0), head_y + 1.0, 3.0, 1.0), Color.WHITE)
	# Aero light-armor shoulder fin + glowing speed core
	var fin := PackedVector2Array([
		Vector2(-dir * 6.0, torso_y - 1.0),
		Vector2(-dir * 14.0, torso_y - 6.0),
		Vector2(-dir * 12.0, torso_y + 3.0),
		Vector2(-dir * 5.0, torso_y + 4.0),
	])
	draw_colored_polygon(fin, dark)
	var fin_in := PackedVector2Array([
		Vector2(-dir * 6.0, torso_y),
		Vector2(-dir * 12.0, torso_y - 4.0),
		Vector2(-dir * 10.0, torso_y + 2.0),
		Vector2(-dir * 5.0, torso_y + 3.0),
	])
	draw_colored_polygon(fin_in, cyan)
	draw_rect(Rect2(-5.0, torso_y + 1.0, 10.0, 8.0), Color("1e3a5f"))
	draw_rect(Rect2(-2.0, torso_y + 3.0, 4.0, 4.0), cyan)


func _draw_iron_gear(dir: float, head_y: float, torso_y: float) -> void:
	# Heavy riveted amber/steel shoulder pauldrons + cybernetic mechanical arm cuff.
	var amber := Color("ffb020")
	var steel := Color("8a94ac")
	var dark := Color("1a0f14")
	# Rear heavy pauldron
	var px_back := -dir * 11.0 - 4.0
	draw_rect(Rect2(px_back - 1.0, torso_y - 4.0, 11.0, 10.0), dark)
	draw_rect(Rect2(px_back, torso_y - 3.0, 9.0, 8.0), steel)
	draw_rect(Rect2(px_back + 1.0, torso_y - 2.0, 7.0, 3.0), amber)
	draw_rect(Rect2(px_back + 1.0, torso_y + 3.0, 2.0, 2.0), dark)
	draw_rect(Rect2(px_back + 6.0, torso_y + 3.0, 2.0, 2.0), dark)
	# Front heavy pauldron
	var px_front := dir * 5.0 - 4.0
	draw_rect(Rect2(px_front - 1.0, torso_y - 4.0, 11.0, 10.0), dark)
	draw_rect(Rect2(px_front, torso_y - 3.0, 9.0, 8.0), amber)
	draw_rect(Rect2(px_front + 1.0, torso_y - 2.0, 7.0, 2.0), Color("fff0a0"))
	# Cybernetic mechanical arm cuff & piston on forward arm
	var ax := dir * 10.0 - 4.0
	draw_rect(Rect2(ax - 1.0, torso_y + 4.0, 10.0, 7.0), dark)
	draw_rect(Rect2(ax, torso_y + 5.0, 8.0, 5.0), steel)
	draw_rect(Rect2(ax + 1.0, torso_y + 6.0, 6.0, 2.0), Color("e8303a"))
	# Heavy helmet visor rim
	draw_rect(Rect2(-8.0, head_y - 4.0, 16.0, 3.0), dark)
	draw_rect(Rect2(-7.0, head_y - 3.0, 14.0, 2.0), amber)
