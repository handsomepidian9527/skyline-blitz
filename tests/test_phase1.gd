extends Node
## Headless smoke test for Phase 1. Runs as a scene so autoloads are registered normally.
## Run: godot --headless --path . res://tests/test_phase1.tscn

var _failures := 0
var level: Node
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var audio := get_tree().root.get_node_or_null(^"AudioManager")
	_check(audio != null, "AudioManager autoload exists")
	for key: StringName in audio.SFX_SPECS:
		_check(audio.get_sfx_stream(key) != null, "SFX placeholder '%s' synthesizes" % key)
	audio.play_sfx(&"shoot_pistol")
	audio.play_bgm(&"stage")  # no file yet: must stay silent without error

	level = (load("res://scenes/test/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	player = level.get_node(^"Player")
	player.drone.process_mode = Node.PROCESS_MODE_DISABLED  # Phase 3 drone would add bullets
	await _frames(30)

	_check(player.is_on_floor(), "player lands on ground")
	_check(player.health == 5, "player starts with 5 health")
	_check(player.sprite.sprite_frames.has_animation(&"run"), "baked hero frames loaded")
	var frame_tex := player.sprite.sprite_frames.get_frame_texture(&"idle", 0)
	var opaque_rows := 0
	var img := frame_tex.get_image()
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				opaque_rows += 1
				break
	var ratio := float(opaque_rows) / 360.0
	_check(ratio >= 0.22 and ratio <= 0.28, "hero is %d px tall = %.1f%% of screen height" % [opaque_rows, ratio * 100.0])
	_check(ProjectSettings.get_setting("display/window/size/viewport_width") == 640
		and ProjectSettings.get_setting("display/window/size/viewport_height") == 360, "viewport is 640x360")
	var fsize := frame_tex.get_size()
	_check(fsize == Vector2(108, 120), "hero frame is %dx%d" % [fsize.x, fsize.y])
	_check(player.sprite.sprite_frames.has_animation(&"idle_radio"), "idle_radio animation baked")
	_check(player.sprite.sprite_frames.get_frame_count(&"idle") >= 4, "idle breathing has %d frames" % player.sprite.sprite_frames.get_frame_count(&"idle"))
	var pistol_audio: AudioStream = audio.get_sfx_stream(&"shoot_pistol")
	_check(pistol_audio is AudioStreamOggVorbis and pistol_audio.get_length() > 0.1, "pistol uses the layered Ogg recording")
	_check_pistol_sfx(audio._synthesize(&"shoot_pistol", audio.SFX_SPECS[&"shoot_pistol"]))
	_check(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter") == 0, "default texture filter is Nearest")
	_check(level.get_node(^"HUD/Root/Score").text == "0000000", "HUD score shows 0000000")
	_check(level.get_node(^"HUD/Root/BombValue").text == "10", "HUD bomb count shows 10")

	# Move right
	var x0 := player.global_position.x
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	_check(player.global_position.x > x0 + 20.0, "moves right (%.1f -> %.1f)" % [x0, player.global_position.x])
	_check(player.facing == 1, "faces right")

	# Jump
	await _frames(10)
	var y0 := player.global_position.y
	Input.action_press(&"jump")
	await _frames(12)
	_check(player.global_position.y < y0 - 20.0, "jumps (%.1f -> %.1f)" % [y0, player.global_position.y])
	Input.action_release(&"jump")
	await _frames(60)
	_check(player.is_on_floor(), "lands after jump")

	# Crouch shrinks hitbox
	Input.action_press(&"move_down")
	await _frames(3)
	var crouch_h := (player.body_shape.shape as RectangleShape2D).size.y
	_check(player.is_crouching and crouch_h < player._stand_size.y, "crouch shrinks hitbox %d -> %d" % [player._stand_size.y, crouch_h])
	Input.action_release(&"move_down")
	await _frames(3)
	_check(not player.is_crouching, "stands back up")

	# Shoot forward spawns a bullet
	var projectiles := level.get_node(^"Projectiles")
	_clear(projectiles)
	_teleport(Vector2(80, 310))
	player.facing = 1
	await _frames(3)
	_tap(&"shoot")
	await _frames(2)
	_check(projectiles.get_child_count() >= 1, "shoot spawns bullet")
	_check(_count(player.muzzle, "OneShotFx") == 1, "muzzle flash spawned on the barrel")
	_check(_count(level, "ShellCasing") >= 1, "shell casing ejected")
	if projectiles.get_child_count() > 0:
		var b := projectiles.get_child(0) as Bullet
		_check(b.direction.x > 0.9, "bullet flies forward")

	# Aim up
	_clear(projectiles)
	await _frames(15)
	Input.action_press(&"move_up")
	await _frames(2)
	_tap(&"shoot")
	await _frames(2)
	Input.action_release(&"move_up")
	var up_ok := projectiles.get_child_count() > 0 and (projectiles.get_child(0) as Bullet).direction.y < -0.9
	_check(up_ok, "aim up shoots upward")

	# Bullet damages dummy 1 (x=160)
	var dummy := level.get_node(^"Dummies/Dummy1")
	var hp0: int = dummy.hp
	_clear(projectiles)
	await _frames(15)
	_tap(&"shoot")
	await _frames(25)
	_check(dummy.hp < hp0, "bullet damages dummy (%d -> %d)" % [hp0, dummy.hp])

	# Melee when adjacent
	_teleport(Vector2(165, 310))
	player.facing = 1
	await _frames(15)
	_clear(projectiles)
	hp0 = dummy.hp
	_tap(&"shoot")
	await _frames(2)
	_check(dummy.hp == hp0 - 3, "close range triggers melee for 3 dmg (%d -> %d)" % [hp0, dummy.hp])
	_check(projectiles.get_child_count() == 0, "melee does not fire a bullet")
	_check(_count(player, "OneShotFx") >= 1, "slash arc effect spawned")
	await _frames(30)

	# Air down-shot
	_teleport(Vector2(80, 310))
	await _frames(10)
	_clear(projectiles)
	Input.action_press(&"jump")
	await _frames(8)
	Input.action_press(&"move_down")
	await _frames(1)
	_tap(&"shoot")
	await _frames(2)
	Input.action_release(&"jump")
	Input.action_release(&"move_down")
	var down_ok := projectiles.get_child_count() > 0 and (projectiles.get_child(0) as Bullet).direction.y > 0.9
	_check(down_ok, "airborne + down shoots downward")
	await _frames(60)

	# One-way platform: jump up through, then drop down
	_teleport(Vector2(330, 310))
	await _frames(10)
	Input.action_press(&"jump")
	await _frames(40)
	Input.action_release(&"jump")
	await _frames(30)
	_check(player.is_on_floor() and absf(player.global_position.y - 235.0) < 1.5,
		"jumps up through one-way platform (y=%.1f)" % player.global_position.y)
	Input.action_press(&"move_down")
	await _frames(2)
	_tap(&"jump")
	await _frames(40)
	Input.action_release(&"move_down")
	await _frames(5)
	_check(absf(player.global_position.y - 310.0) < 1.5, "drops through platform (y=%.1f)" % player.global_position.y)

	await _test_long_idle()

	# Damage, i-frames, knockback
	_teleport(Vector2(80, 310))
	await _frames(10)
	_check(player.take_damage(1, player.global_position + Vector2(10, 0)), "damage applies")
	_check(player.health == 4, "health 5 -> 4")
	_check(player.velocity.x < 0.0, "knocked back away from source")
	_check(not player.take_damage(1), "i-frames block follow-up hit")
	_check(player.health == 4, "health still 4 during i-frames")
	await _frames(95)
	_check(player.take_damage(1), "damage applies again after 1.5 s")
	_check(player.health == 3, "health 4 -> 3")

	# Spikes hurt
	await _frames(95)
	_teleport(Vector2(724, 310))
	await _frames(5)
	_check(player.health == 2, "spikes deal damage (health=%d)" % player.health)

	# Death
	player.set("_invuln", 0.0)
	player.take_damage(5)
	_check(player.is_zombie and not player.is_dead, "first time at 0 health: Burnout Zombie last stand")
	for i in 3:
		player.set("_invuln", 0.0)
		player.take_damage(1)
	_check(player.is_dead, "zombie bar empty: player dies")

	print("\n%s: %d failure(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	AudioManager.release_audio_resources()
	await get_tree().process_frame
	get_tree().quit(1 if _failures else 0)


func _test_long_idle() -> void:
	_teleport(Vector2(80, 310))
	await _frames(20)
	await _frames(180)
	_check(player.sprite.animation == &"idle" and not player.is_long_idle(), "still normal idle after ~3.0 s")
	await _frames(40)
	_check(player.sprite.animation in HeroArt.LONG_IDLE_ANIMS, "a long-idle gag starts after 3.5 s without input (anim=%s)" % player.sprite.animation)
	# Each input must cut the radio call on the very next physics frame.
	var cases := [[&"move_right", &"run"], [&"jump", &"jump"], [&"move_down", &"crouch"], [&"shoot", &"idle"]]
	for c: Array in cases:
		var ok := await _wait_long_idle()
		_clear(level.get_node(^"Projectiles"))
		Input.action_press(c[0])
		await _frames(1)
		var left_radio: bool = not player.sprite.animation in HeroArt.LONG_IDLE_ANIMS
		await _frames(1)  # scripted presses register just_pressed one physics frame late
		var anim: StringName = player.sprite.animation
		var shot_ok: bool = c[0] != &"shoot" or level.get_node(^"Projectiles").get_child_count() > 0
		_check(ok and left_radio and anim == c[1] and shot_ok,
			"%s cuts the long-idle gag on the first frame -> %s" % [c[0], anim])
		Input.action_release(c[0])
		await _frames(45)
		_teleport(Vector2(80, 310))


func _wait_long_idle() -> bool:
	for i in 300:
		if player.sprite.animation in HeroArt.LONG_IDLE_ANIMS:
			return true
		await get_tree().physics_frame
	return false


## The pistol shot must start with a bright noise crack and end in a low thump.
func _check_pistol_sfx(stream: AudioStreamWAV) -> void:
	var rate := stream.mix_rate
	var n := stream.data.size() / 2
	var samples := PackedFloat32Array()
	samples.resize(n)
	var peak := 0.0
	for i in n:
		samples[i] = stream.data.decode_s16(i * 2) / 32768.0
		peak = maxf(peak, absf(samples[i]))
	var dur := float(n) / rate
	_check(dur >= 0.06 and dur <= 0.12, "pistol shot is short and dry (%.0f ms)" % (dur * 1000.0))
	_check(peak > 0.6, "pistol shot is loud and punchy (peak %.2f)" % peak)
	var attack_zcr := _zcr(samples, 0, int(0.01 * rate), rate)
	var body_zcr := _zcr(samples, int(0.015 * rate), int(0.06 * rate), rate)
	_check(attack_zcr < 2500.0, "no harsh high-frequency hiss in the attack (%.0f zero-crossings/s)" % attack_zcr)
	_check(body_zcr < 900.0, "body is a low-mid punch (%.0f zero-crossings/s)" % body_zcr)
	var tail_peak := 0.0
	for i in range(int(n * 0.8), n):
		tail_peak = maxf(tail_peak, absf(samples[i]))
	_check(tail_peak < peak * 0.12, "tail ends clean (last 20%% peaks at %.0f%% of the attack)" % (tail_peak / peak * 100.0))


func _zcr(s: PackedFloat32Array, a: int, b: int, rate: int) -> float:
	var z := 0
	for i in range(a + 1, mini(b, s.size())):
		if (s[i - 1] < 0.0) != (s[i] < 0.0):
			z += 1
	return z / (float(b - a) / rate)


func _teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	(level.get_node(^"Camera") as ScrollCamera).snap_to_target()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _count(node: Node, cls: String) -> int:
	var n := 0
	for c in node.get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			n += 1
	return n


func _clear(container: Node) -> void:
	for c in container.get_children():
		c.queue_free()


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
