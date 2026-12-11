extends Node
## Headless tests for 2P controls, camera cooperation, HUD, downing, and revive rules.
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_phase10.tscn

const LEVEL := preload("res://scenes/levels/game_level.tscn")
const SELECT := preload("res://scenes/ui/char_select.tscn")


class TestDamageTarget:
	extends Node2D

	var damage_taken := 0

	func can_be_hit() -> bool:
		return true

	func take_damage(amount: int, _source := Vector2.INF) -> void:
		damage_taken += amount

var _failures := 0
var _routed_scene := ""
var level: Node2D
var player: Player
var player2: Player
var cam: ScrollCamera
var hud: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioManager.audio_unlocked = true
	await _test_key_map()
	await _test_character_selection()
	await _test_coop_intro()
	await _fresh_level(Game.Mode.SOLO)
	_check((level.get("players") as Array).size() == 1 and player2 == null, "SOLO creates exactly one player")
	_check(not bool(hud.call("is_p2_panel_showing")), "SOLO keeps the existing HUD layout")
	_check(player._act(&"shoot") == &"shoot", "P1 keeps its original action names")
	await _dispose_level()
	await _fresh_level(Game.Mode.COOP)
	await _test_coop_play()
	await _dispose_level()
	await _fresh_level(Game.Mode.COOP)
	await _test_cpp_revert()
	await _dispose_level()
	Game.route_hook = Callable()
	Game.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures else 0)


func _test_key_map() -> void:
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	for action in [&"p2_move_left", &"p2_move_right", &"p2_move_up", &"p2_move_down"]:
		_check(InputMap.has_action(action), "%s input action is registered" % action)
	_check(_has_key(&"p2_move_left", KEY_LEFT) and _has_key(&"p2_move_right", KEY_RIGHT), "P2 horizontal arrows are mapped")
	_check(_has_key(&"p2_move_up", KEY_UP) and _has_key(&"p2_move_down", KEY_DOWN), "P2 aim and crouch arrows are mapped")
	_check(_has_key(&"p2_jump", KEY_KP_0) and _has_key(&"p2_jump", KEY_CTRL), "P2 jump has Numpad 0 and Right Ctrl")
	_check(_has_key(&"p2_shoot", KEY_ENTER) and _has_key(&"p2_shoot", KEY_KP_1), "P2 shoot has Enter and Numpad 1")
	_check(_has_key(&"p2_grenade", KEY_SHIFT) and _has_key(&"p2_grenade", KEY_KP_2), "P2 grenade has Right Shift and Numpad 2")
	_check(_has_key(&"p2_overdrive", KEY_SLASH) and _has_key(&"p2_overdrive", KEY_KP_3), "P2 overdrive has slash and Numpad 3")
	_check(not _has_key(&"move_left", KEY_LEFT) and not _has_key(&"move_right", KEY_RIGHT), "CO-OP removes arrow keys from P1 movement")
	Game.set_mode(Game.Mode.SOLO)
	_check(_has_key(&"move_left", KEY_LEFT) and _has_key(&"move_right", KEY_RIGHT), "SOLO restores the existing arrow alternatives")


func _test_character_selection() -> void:
	print("-- dual character select")
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.route_hook = Callable(self, "_capture_route")
	_routed_scene = ""
	var select := SELECT.instantiate()
	add_child(select)
	await _frames(2)
	select.call("_select", 1, false)
	select.call("_select_p2", 2, false)
	await select.call("confirm")
	_check(select.get("p1_confirmed") and not select.get("p2_confirmed") and not select.get("confirmed"), "P1 confirmation waits for P2")
	select.call("_confirm_player", 1)
	await _frames(50)
	_check(select.get("confirmed") and Game.character_id == Characters.ORDER[1] and Game.p2_character == Characters.ORDER[2], "each player keeps their selected character")
	_check(_routed_scene == Game.SCENE_LEVEL and Game.intro_drop, "both confirmations start the parachute level")
	select.queue_free()
	await _frames(2)
	Game.route_hook = Callable()


func _fresh_level(mode: int) -> void:
	Game.reset()
	Game.set_mode(mode)
	Game.character_id = Characters.ORDER[0]
	Game.p2_character = Characters.ORDER[1]
	Game.intro_drop = false
	level = LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	player = level.get_node(^"Player") as Player
	player2 = level.get_node_or_null(^"Player2") as Player
	cam = level.get_node(^"Camera") as ScrollCamera
	hud = level.get_node(^"HUD")
	player.controls_enabled = true
	player.damage_immune = false
	player.collision_layer = Layers.PLAYER
	if player2:
		player2.controls_enabled = true
		player2.damage_immune = false
		player2.collision_layer = Layers.PLAYER
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED
	if player2:
		player2.drone.process_mode = Node.PROCESS_MODE_DISABLED


func _test_coop_intro() -> void:
	print("-- co-op parachute intro")
	Game.reset()
	Game.set_mode(Game.Mode.COOP)
	Game.intro_drop = true
	level = LEVEL.instantiate()
	add_child(level)
	await _frames(3)
	player = level.get_node(^"Player") as Player
	player2 = level.get_node(^"Player2") as Player
	_check(not Game.intro_drop and player.global_position.y < 0.0 and player2.global_position.y < 0.0, "both co-op heroes start above the screen")
	_check(not player.controls_enabled and not player2.controls_enabled and player.damage_immune and player2.damage_immune, "both heroes are locked and invulnerable during the drop")
	_check(player.get_node_or_null(^"IntroCanopy") != null and player2.get_node_or_null(^"IntroCanopy") != null, "both heroes receive their own parachute canopy")
	var hp1 := player.health
	var hp2 := player2.health
	_check(not player.take_damage(1) and not player2.take_damage(1) and player.health == hp1 and player2.health == hp2, "neither hero can be hurt during the co-op intro")
	await _dispose_level()


func _dispose_level() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(level):
		level.queue_free()
		await _frames(3)


func _test_coop_play() -> void:
	print("-- local co-op")
	_check(player2 != null and level.players.size() == 2, "CO-OP creates two independent players")
	_check(player._act(&"shoot") == &"shoot" and player2._act(&"shoot") == &"p2_shoot", "action prefixes isolate P1 and P2")
	_check(bool(hud.call("is_p2_panel_showing")), "CO-OP HUD shows the P2 panel")
	_check(player.get_node_or_null(^"PlayerTag") != null and player2.get_node_or_null(^"PlayerTag") != null, "both players show their identity badges")
	_check(player.weapons != player2.weapons, "each player owns an independent weapon controller")
	var p1_start := player.global_position.x
	var p2_start := player2.global_position.x
	Input.action_press(&"p2_move_right")
	await _frames(8)
	Input.action_release(&"p2_move_right")
	_check(player2.global_position.x > p2_start + 2.0 and is_equal_approx(player.global_position.x, p1_start), "P2 movement does not move P1")
	await _frames(12)
	var p1_before := player.global_position.x
	var p2_before := player2.global_position.x
	Input.action_press(&"move_left")
	await _frames(8)
	Input.action_release(&"move_left")
	_check(player.global_position.x < p1_before - 2.0 and is_equal_approx(player2.global_position.x, p2_before), "P1 movement does not move P2")
	_check(Player.nearest_alive(player2.global_position) == player2, "nearest_alive chooses the closer active player")
	var p1_health := player.health
	player2.health = 1
	player2.last_stand_used = true
	player2.set("_invuln", 0.0)
	_check(player2.take_damage(1), "P2 can be downed independently")
	_check(player2.downed and not player2.is_dead and player.health == p1_health, "one downed player does not kill the teammate")
	_check(int(hud.get("_p2_health")) == 0 and int(hud.get("_health")) == p1_health, "P2 HUD follows P2 health without changing P1")
	_check(bool(hud.call("is_p2_panel_showing")), "P2 HUD remains visible while P2 is downed")
	_check(Player.nearest_alive(player2.global_position) == player, "nearest_alive skips a downed player")
	var zone := level.get_node(^"Zone1") as CombatZone
	player.global_position = Vector2(600.0, 310.0)
	zone.activate()
	for enemy in zone.get_enemies():
		if enemy is EnemyBase:
			enemy.die()
	await _frames(3)
	_check(not player2.downed and player2.health == 2 and player2.is_invulnerable(), "clearing a combat zone revives P2 with two health and i-frames")
	_check(int(hud.get("_p2_health")) == 2, "P2 HUD updates after the team revive")
	_check(player2.global_position.distance_to(player.global_position) <= 48.0, "revived player returns beside the surviving teammate")
	for combat_zone in get_tree().get_nodes_in_group(&"combat_zone"):
		combat_zone.state = CombatZone.State.CLEARED
	player.global_position = Vector2(4800.0, 310.0)
	player2.global_position = Vector2(4200.0, 310.0)
	cam.unlock()
	cam.snap_to_target()
	await _frames(2)
	_check(cam.target == player, "camera chooses the leading living player")
	_check(cam.view_left() <= player2.global_position.x and player.global_position.x <= cam.view_right() - cam.edge_margin + 1.0, "camera holds the lagger at the left edge and leader inside the right edge")
	player._down()
	_check(not level.ending, "one downed player leaves the match active")
	player2._down()
	_check(bool(level.get("ending")), "both downed players trigger Game Over")


func _test_cpp_revert() -> void:
	print("-- CPP / GIT REVERT equipment")
	_check(AudioManager.VOICE_LINES.size() == 12, "all twelve voice interfaces are registered")
	var crate := level.get_node(^"Supplies/PreRand")
	var pow := level.get_node(^"Pows/PrePowSnack")
	_check(crate.get("reward") == &"cpp" and pow.get("reward") == &"revert", "the existing head crates become CPP and GIT REVERT")
	var rare_revert := false
	for entry: Array in Pickup.LOOT:
		if entry[0] == &"revert" and entry[1] < 5:
			rare_revert = true
			break
	_check(rare_revert, "GIT REVERT remains a rare random drop")
	var cpp_pickup := Pickup.from_reward(&"cpp")
	_check(cpp_pickup.kind == Pickup.Kind.WEAPON and cpp_pickup.weapon.id == &"cpp", "CPP reward creates its dedicated weapon pickup")
	_check(cpp_pickup.weapon.max_ammo == 15 and cpp_pickup.weapon.projectile_speed > 800.0 and cpp_pickup.weapon.icon_id == &"cpp", "CPP has 15 rounds, a fast projectile, and its own icon")
	_check(player.collect(cpp_pickup), "P1 collects the CPP weapon")
	_check(player.weapons.current.id == &"cpp" and player.weapons.ammo == 15 and AudioManager.last_voice == &"vo_cpp", "CPP equips with 15 rounds and plays its voice")
	var ammo_before := player.weapons.ammo
	var bullets_before := get_tree().get_nodes_in_group(&"player_bullet").size()
	var fired := player.weapons.try_fire(true, true, player.muzzle.global_position, Vector2.RIGHT)
	var bullets := get_tree().get_nodes_in_group(&"player_bullet")
	_check(fired and player.weapons.ammo == ammo_before - 1 and bullets.size() == bullets_before + 1, "CPP consumes one round and emits a blue bolt")
	var bolt := bullets.back() as Bullet
	_check(bolt.pierce and is_equal_approx(bolt.speed, cpp_pickup.weapon.projectile_speed), "CPP bolt is fast and pierces targets")
	_check(_has_floating_text("MEMORY LEAK!") and get_tree().get_nodes_in_group(&"glitch_dot").size() >= 12, "each CPP shot emits red memory-leak text and particles")
	AudioManager.play_voice(&"vo_revert")
	_check(AudioManager.last_voice == &"vo_revert", "Revert voice is triggered")
	cpp_pickup.free()
	var projectile_container := get_tree().get_first_node_in_group(&"projectile_container")
	var test_bolt := player.weapons.current.projectile_scene.instantiate() as Bullet
	projectile_container.add_child(test_bolt)
	test_bolt.setup(Vector2.RIGHT, 920.0, 12)
	var target_a := TestDamageTarget.new()
	var target_b := TestDamageTarget.new()
	add_child(target_a)
	add_child(target_b)
	test_bolt._on_hit(target_a)
	test_bolt._on_hit(target_b)
	_check(target_a.damage_taken == 12 and target_b.damage_taken == 12 and not test_bolt.is_queued_for_deletion(), "one piercing bolt damages multiple targets")
	test_bolt.queue_free()
	target_a.queue_free()
	target_b.queue_free()
	var revert_pickup := Pickup.from_reward(&"revert")
	_check(revert_pickup.kind == Pickup.Kind.REVERT, "Revert reward creates the dedicated item")
	player.health = 2
	player.health_changed.emit(player.health, player.max_health)
	player2.health = 1
	player2.last_stand_used = true
	player2.set("_invuln", 0.0)
	_check(player2.take_damage(1) and player2.downed, "Revert test has a downed teammate")
	var near_bullet := Node2D.new()
	near_bullet.add_to_group(&"enemy_bullet")
	level.add_child(near_bullet)
	near_bullet.global_position = player.global_position + Vector2(70.0, 0.0)
	var far_bullet := Node2D.new()
	far_bullet.add_to_group(&"enemy_bullet")
	level.add_child(far_bullet)
	far_bullet.global_position = player.global_position + Vector2(500.0, 0.0)
	_check(player.collect(revert_pickup), "P1 collects GIT REVERT")
	revert_pickup.free()
	await _frames(2)
	_check(player.health == 4 and player2.health == 2 and not player2.downed and player2.is_invulnerable(), "Revert restores two health and immediately revives P2")
	_check(ScreenFx.is_rewind_flash_active(), "Revert triggers the brief screen rewind flash")
	_check(not is_instance_valid(near_bullet) and is_instance_valid(far_bullet), "Revert clears nearby enemy bullets but leaves distant ones")
	_check(_has_floating_text("git revert HEAD") and AudioManager.last_voice == &"vo_revert", "Revert shows its git command and plays its voice")
	var full_health_bullet := Node2D.new()
	full_health_bullet.add_to_group(&"enemy_bullet")
	level.add_child(full_health_bullet)
	full_health_bullet.global_position = player.global_position + Vector2(50.0, 0.0)
	player.health = player.max_health
	var full_revert := Pickup.from_reward(&"revert")
	player.collect(full_revert)
	full_revert.free()
	await _frames(2)
	_check(player.health == player.max_health and not is_instance_valid(full_health_bullet), "Revert still clears bullets when P1 is already at full health")


func _has_key(action: StringName, key_code: int) -> bool:
	if not InputMap.has_action(action):
		return false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event.keycode == key_code or event.physical_keycode == key_code):
			return true
	return false


func _capture_route(scene: String) -> void:
	_routed_scene = scene


func _has_floating_text(text: String) -> bool:
	for node in get_tree().get_nodes_in_group(&"floating_text"):
		if node is FloatingText and node.text == text:
			return true
	return false


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok ", message)
	else:
		_failures += 1
		printerr("  FAIL ", message)