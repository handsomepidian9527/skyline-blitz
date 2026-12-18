extends Node
## Global audio service, registered as the "AudioManager" autoload.
##
## Usage:
##   AudioManager.play_sfx(&"shoot_pistol")
##   AudioManager.play_bgm(&"stage")
##   AudioManager.start_loop(&"laser_while") / AudioManager.stop_loop(&"laser_while")
##
## Web: browsers block audio until the first key press / click / touch. Until then BGM requests
## are remembered and SFX are skipped; the first gesture (e.g. PRESS START) unlocks audio and
## (re)starts the pending BGM. Godot's web runtime resumes its AudioContext on that same gesture.
##
## Replacing placeholders: drop a file named after the key into
##   res://assets/audio/sfx/<key>.(ogg|wav|mp3)
##   res://assets/audio/bgm/<key>.(ogg|mp3|wav)
## and it is used automatically. Missing SFX fall back to a procedurally
## synthesized chiptune blip; missing BGM stays silent.

const SFX_DIR := "res://assets/audio/sfx/"
const BGM_DIR := "res://assets/audio/bgm/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const SFX_VOICES := 16
const MIN_REPEAT_MS := 30
const MIX_RATE := 44100
const SILENT_DB := -40.0
## The pause menu BGM / SFX bars have this many steps (0 = off .. 10 = full).
const VOLUME_STEPS := 10

## Every BGM slot the game uses. Add files with these names to assets/audio/bgm/.
const BGM_KEYS: Array[StringName] = [
	&"menu", &"char_select", &"stage", &"boss", &"victory", &"game_over", &"ranking",
]
## Jingles that play once (result screens). Every other BGM is forced to loop.
const BGM_ONE_SHOT: Array[StringName] = [&"victory"]

## Every SFX slot and its placeholder synth recipe.
## wave: square | saw | tri | sine | noise. f0 -> f1 is an exponential pitch sweep.
## "notes" + "step" builds a short arpeggio instead of a sweep.
const SFX_SPECS := {
	# Weapons
	# Arcade pistol point-shot: low, short, punchy. A sine thump (180 -> 50 Hz) carries the body,
	# a low sample-and-hold noise layer adds the crack without high-frequency hiss, and a tiny
	# triangle click gives the attack. Steep curves keep the tail clean.
	&"shoot_pistol": {"drive": 1.7, "layers": [
		{"wave": "sine", "f0": 180.0, "f1": 50.0, "dur": 0.095, "vol": 0.95, "curve": 2.4, "attack": 0.0015},
		{"wave": "noise", "f0": 1500.0, "f1": 350.0, "dur": 0.045, "vol": 0.38, "curve": 3.0, "attack": 0.0008},
		{"wave": "tri", "f0": 700.0, "f1": 260.0, "dur": 0.014, "vol": 0.30, "curve": 1.4, "attack": 0.0004},
	]},	&"shoot_for": {"wave": "square", "f0": 1200.0, "f1": 500.0, "dur": 0.05, "vol": 0.22, "duty": 0.25},
	&"shoot_nest": {"wave": "square", "f0": 320.0, "f1": 80.0, "dur": 0.18, "vol": 0.40},
	&"nest_split": {"wave": "noise", "f0": 4000.0, "f1": 1200.0, "dur": 0.12, "vol": 0.30},
	&"laser_while": {"wave": "saw", "f0": 220.0, "f1": 230.0, "dur": 0.5, "vol": 0.18, "curve": 0.0},
	&"grenade_throw": {"wave": "tri", "f0": 300.0, "f1": 700.0, "dur": 0.12, "vol": 0.30},
	&"explosion": {"wave": "noise", "f0": 2200.0, "f1": 60.0, "dur": 0.6, "vol": 0.55},
	&"melee": {"wave": "noise", "f0": 6000.0, "f1": 1500.0, "dur": 0.10, "vol": 0.35},
	&"empty_click": {"wave": "square", "f0": 200.0, "f1": 180.0, "dur": 0.03, "vol": 0.2},
	# Player
	&"jump": {"wave": "square", "f0": 250.0, "f1": 620.0, "dur": 0.12, "vol": 0.20, "duty": 0.25},
	&"land": {"wave": "noise", "f0": 600.0, "f1": 120.0, "dur": 0.05, "vol": 0.18},
	&"hurt": {"wave": "square", "f0": 420.0, "f1": 110.0, "dur": 0.25, "vol": 0.40, "duty": 0.25},
	&"player_death": {"wave": "square", "f0": 600.0, "f1": 55.0, "dur": 0.8, "vol": 0.40},
	&"shield_hit": {"wave": "tri", "f0": 1400.0, "f1": 900.0, "dur": 0.1, "vol": 0.3},
	# Enemies
	&"enemy_shoot": {"wave": "square", "f0": 500.0, "f1": 250.0, "dur": 0.10, "vol": 0.18, "duty": 0.25},
	&"enemy_hit": {"wave": "square", "f0": 700.0, "f1": 480.0, "dur": 0.04, "vol": 0.18},
	&"enemy_death": {"wave": "noise", "f0": 1800.0, "f1": 200.0, "dur": 0.25, "vol": 0.38},
	&"boss_roar": {"wave": "saw", "f0": 90.0, "f1": 45.0, "dur": 0.9, "vol": 0.40},
	&"boss_death": {"wave": "noise", "f0": 900.0, "f1": 30.0, "dur": 1.5, "vol": 0.60},
	# Pickups / buffs
	&"pickup_weapon": {"wave": "square", "notes": [523.0, 659.0, 784.0, 1047.0], "step": 0.06, "vol": 0.25},
	&"pickup_powerup": {"wave": "tri", "notes": [392.0, 523.0, 659.0, 784.0, 1047.0], "step": 0.05, "vol": 0.35},
	&"java_loading": {"wave": "square", "notes": [262.0, 0.0, 262.0, 0.0, 330.0, 0.0, 392.0], "step": 0.12, "vol": 0.2, "duty": 0.125},
	&"gc_clear": {"wave": "noise", "f0": 200.0, "f1": 6000.0, "dur": 0.35, "vol": 0.35},
	&"overdrive": {"wave": "saw", "f0": 200.0, "f1": 1600.0, "dur": 0.5, "vol": 0.30},
	&"drone_shoot": {"wave": "square", "f0": 1500.0, "f1": 900.0, "dur": 0.04, "vol": 0.15, "duty": 0.125},
	# Stage / UI
	&"ftj_alert": {"wave": "square", "notes": [880.0, 0.0, 880.0, 0.0, 1175.0], "step": 0.08, "vol": 0.25},
	&"warning": {"wave": "square", "notes": [440.0, 330.0, 440.0, 330.0], "step": 0.2, "vol": 0.35},
	&"crate_break": {"wave": "noise", "f0": 1200.0, "f1": 300.0, "dur": 0.15, "vol": 0.35},
	&"ui_move": {"wave": "square", "f0": 660.0, "f1": 660.0, "dur": 0.04, "vol": 0.2},
	&"ui_confirm": {"wave": "square", "notes": [660.0, 990.0], "step": 0.06, "vol": 0.25},
	&"radio_beep": {"wave": "square", "notes": [1320.0, 0.0, 1320.0, 1760.0], "step": 0.045, "vol": 0.16, "duty": 0.25},
	# Rocket ignition for FTJ! (FUEL THE JET): click, roar sweep, low rumble.
	&"jet_ignite": {"drive": 1.8, "layers": [
		{"wave": "square", "f0": 900.0, "f1": 400.0, "dur": 0.03, "vol": 0.3, "curve": 1.0},
		{"wave": "noise", "f0": 900.0, "f1": 9000.0, "dur": 0.75, "vol": 0.45, "curve": 1.2, "attack": 0.08, "delay": 0.03},
		{"wave": "saw", "f0": 55.0, "f1": 120.0, "dur": 0.8, "vol": 0.35, "curve": 1.0, "attack": 0.05, "delay": 0.03},
	]},
	&"armor_up": {"wave": "square", "notes": [262.0, 392.0, 523.0, 784.0, 1047.0, 1568.0], "step": 0.05, "vol": 0.25, "duty": 0.25},
	&"good": {"wave": "square", "notes": [784.0, 988.0, 1175.0, 1568.0, 0.0, 1568.0], "step": 0.06, "vol": 0.3, "duty": 0.25},
	&"mission_complete": {"wave": "square", "notes": [523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0, 1319.0, 1568.0], "step": 0.11, "vol": 0.3},
	# BREAK bomb detonation: glitchy digital burst on top of the normal explosion.
	&"break_glitch": {"drive": 1.6, "layers": [
		{"wave": "noise", "f0": 9000.0, "f1": 2000.0, "dur": 0.16, "vol": 0.4, "curve": 2.0, "highpass": 0.8},
		{"wave": "square", "f0": 1900.0, "f1": 180.0, "dur": 0.30, "vol": 0.28, "duty": 0.125, "curve": 1.2},
		{"wave": "square", "notes": [1760.0, 0.0, 1320.0, 0.0, 990.0, 660.0, 0.0, 440.0], "step": 0.035, "vol": 0.22, "duty": 0.25, "delay": 0.04},
	]},
	&"alert": {"wave": "square", "f0": 1100.0, "f1": 1700.0, "dur": 0.09, "vol": 0.25, "duty": 0.25},
	&"tank_board": {"wave": "square", "notes": [196.0, 262.0, 330.0, 392.0, 523.0, 659.0, 784.0], "step": 0.05, "vol": 0.3, "duty": 0.5},
	&"shoot_tank": {"drive": 1.8, "layers": [
		{"wave": "noise", "f0": 6000.0, "f1": 900.0, "dur": 0.05, "vol": 0.45, "curve": 2.5, "highpass": 0.7},
		{"wave": "sine", "f0": 170.0, "f1": 60.0, "dur": 0.09, "vol": 0.7, "curve": 1.5},
	]},
	&"eject": {"drive": 1.5, "layers": [
		{"wave": "noise", "f0": 3000.0, "f1": 100.0, "dur": 0.5, "vol": 0.5, "curve": 1.4},
		{"wave": "square", "f0": 220.0, "f1": 1400.0, "dur": 0.4, "vol": 0.25, "duty": 0.25, "curve": 0.6},
	]},
	&"badge_beep": {"wave": "square", "notes": [1568.0, 0.0, 1568.0, 2093.0], "step": 0.07, "vol": 0.28, "duty": 0.25},
	&"rope_snap": {"wave": "noise", "f0": 5000.0, "f1": 400.0, "dur": 0.14, "vol": 0.4, "curve": 2.0, "highpass": 0.6},
	&"heal": {"wave": "tri", "notes": [523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0], "step": 0.06, "vol": 0.35},
	&"toxic_spit": {"drive": 1.4, "layers": [
		{"wave": "noise", "f0": 900.0, "f1": 200.0, "dur": 0.22, "vol": 0.35, "curve": 1.6},
		{"wave": "sine", "f0": 260.0, "f1": 90.0, "dur": 0.18, "vol": 0.5, "curve": 1.8},
	]},
	&"infect": {"wave": "square", "notes": [392.0, 370.0, 311.0, 262.0, 233.0, 196.0], "step": 0.09, "vol": 0.3, "duty": 0.25},
	&"zombie_vomit": {"drive": 2.0, "layers": [
		{"wave": "noise", "f0": 700.0, "f1": 160.0, "dur": 1.0, "vol": 0.45, "curve": 0.8, "attack": 0.03},
		{"wave": "saw", "f0": 85.0, "f1": 55.0, "dur": 1.0, "vol": 0.4, "curve": 0.9, "attack": 0.03},
	]},
	&"cure": {"wave": "tri", "notes": [523.0, 659.0, 784.0, 1047.0, 1319.0, 1568.0], "step": 0.07, "vol": 0.35},
	&"tank_cannon": {"drive": 2.2, "layers": [
		{"wave": "sine", "f0": 140.0, "f1": 38.0, "dur": 0.3, "vol": 0.95, "curve": 1.6},
		{"wave": "noise", "f0": 2200.0, "f1": 300.0, "dur": 0.18, "vol": 0.5, "curve": 2.0},
	]},
	&"coin": {"wave": "square", "notes": [988.0, 1319.0], "step": 0.07, "vol": 0.25},
	# Temporary announcer placeholders until the two official voice recordings are supplied.
	&"vo_cpp": {"wave": "square", "notes": [523.0, 659.0, 784.0, 1047.0], "step": 0.07, "vol": 0.28},
	&"vo_revert": {"wave": "tri", "notes": [784.0, 659.0, 523.0, 392.0], "step": 0.08, "vol": 0.3},
	# Firewall Trooper shield deflect: bright metallic "ting" (two detuned sines + click).
	&"shield_ding": {"drive": 1.3, "layers": [
		{"wave": "sine", "f0": 2350.0, "f1": 2300.0, "dur": 0.22, "vol": 0.45, "curve": 2.2, "attack": 0.001},
		{"wave": "sine", "f0": 3520.0, "f1": 3480.0, "dur": 0.16, "vol": 0.25, "curve": 2.6, "attack": 0.001},
		{"wave": "noise", "f0": 8000.0, "f1": 3000.0, "dur": 0.02, "vol": 0.3, "curve": 2.0, "highpass": 0.8},
	]},
	&"shield_break": {"drive": 1.5, "layers": [
		{"wave": "noise", "f0": 5000.0, "f1": 500.0, "dur": 0.3, "vol": 0.45, "curve": 1.6},
		{"wave": "sine", "f0": 1800.0, "f1": 300.0, "dur": 0.25, "vol": 0.35, "curve": 1.4},
	]},
	&"act_sting": {"wave": "square", "notes": [392.0, 523.0, 0.0, 784.0, 1047.0], "step": 0.07, "vol": 0.28, "duty": 0.25},
	&"parachute": {"wave": "noise", "f0": 900.0, "f1": 2400.0, "dur": 0.25, "vol": 0.22, "curve": 1.0},
}

## Arcade announcer lines (assets/audio/sfx/vo_*.ogg).
## They play on a dedicated voice so a new line cuts the previous one instead of stacking.
const VOICE_LINES := {
	&"vo_for": "FOR LOOP MACHINE GUN!",
	&"vo_nest": "NESTED SHOTGUN!",
	&"vo_while": "WHILE TRUE LASER!",
	&"vo_python": "IMPORT PYTHON TANK!",
	&"vo_java": "JAVA GARBAGE COLLECTION!",
	&"vo_vibe_coding": "VIBE CODING!",
	&"vo_ftj": "FUEL THE JET!",
	&"vo_clock_out": "CLOCKING OUT!",
	&"vo_mission_complete": "MISSION COMPLETE!",
	&"vo_cpp": "C PLUS PLUS RAILGUN!",
	&"vo_revert": "GIT REVERT!",
	&"vo_warning": "WARNING! BOSS APPROACHING!",
}

var _sfx_cache: Dictionary = {}  # StringName -> AudioStream
var _bgm_cache: Dictionary = {}  # StringName -> AudioStream (or null when missing)
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _last_played: Dictionary = {}  # StringName -> msec
var _loops: Dictionary = {}  # StringName -> AudioStreamPlayer
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_bgm: StringName = &""
var _music_tween: Tween
var _warned_missing_bgm: Dictionary = {}
var audio_unlocked := not OS.has_feature("web")
var _announcer: AudioStreamPlayer
## Last announcer key requested (tests read this; set even while audio is still locked).
var last_voice: StringName = &""
## False while a screen takes typed letters (name entry), so M stays a letter there.
var mute_hotkey_enabled := true
var _bgm_volume := 1.0
var _sfx_volume := 1.0
signal unlocked
signal volume_changed
signal mute_changed(muted: bool)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_voices.append(p)
	_announcer = AudioStreamPlayer.new()
	_announcer.bus = SFX_BUS
	add_child(_announcer)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	_active_music = _music_a


func _exit_tree() -> void:
	release_audio_resources()


func release_audio_resources() -> void:
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	_current_bgm = &""
	for player: AudioStreamPlayer in _voices:
		player.stop()
		player.stream = null
	for player: AudioStreamPlayer in [_announcer, _music_a, _music_b]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for value in _loops.values():
		var player := value as AudioStreamPlayer
		if is_instance_valid(player):
			player.stop()
			player.stream = null
			player.queue_free()
	_loops.clear()
	_sfx_cache.clear()
	_bgm_cache.clear()


# --- SFX --------------------------------------------------------------------

## Plays a one-shot sound. Repeated calls for the same key within MIN_REPEAT_MS are dropped
## so rapid-fire weapons don't stack into noise.
func play_sfx(key: StringName, pitch_variance: float = 0.05, volume_db: float = 0.0) -> void:
	if not audio_unlocked:
		return
	var stream := get_sfx_stream(key)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(key, -100000)) < MIN_REPEAT_MS:
		return
	_last_played[key] = now
	var p := _pick_voice()
	if p.playing:
		p.stop()
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.volume_db = volume_db
	p.play()


## Plays an announcer line. "VIBE CODING!" gets extra volume.
func play_voice(key: StringName, volume_db: float = 2.0) -> void:
	last_voice = key
	if not audio_unlocked:
		return
	var stream := get_sfx_stream(key)
	if stream == null:
		return
	if _announcer.playing:
		_announcer.stop()
	_announcer.stream = stream
	_announcer.pitch_scale = 1.0
	_announcer.volume_db = volume_db + (4.0 if key == &"vo_vibe_coding" else 0.0)
	_announcer.play()


func is_voice_playing() -> bool:
	return _announcer != null and _announcer.playing


## Starts a looping sound (e.g. the WHILE laser hum). Safe to call every frame.
func start_loop(key: StringName, volume_db: float = 0.0) -> void:
	if _loops.has(key):
		var existing: AudioStreamPlayer = _loops[key]
		existing.volume_db = volume_db
		if not existing.playing:
			existing.play()
		return
	var stream := get_sfx_stream(key)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.bus = SFX_BUS
	p.stream = _make_looping(stream)
	p.volume_db = volume_db
	add_child(p)
	p.play()
	_loops[key] = p


func stop_loop(key: StringName) -> void:
	if _loops.has(key):
		var p: AudioStreamPlayer = _loops[key]
		p.stop()


func stop_all_loops() -> void:
	for key: StringName in _loops:
		(_loops[key] as AudioStreamPlayer).stop()


## Overrides a slot at runtime (e.g. for generated or downloaded audio).
func register_sfx(key: StringName, stream: AudioStream) -> void:
	_sfx_cache[key] = stream
	if _loops.has(key):
		(_loops[key] as AudioStreamPlayer).stream = _make_looping(stream)


func get_sfx_stream(key: StringName) -> AudioStream:
	if _sfx_cache.has(key):
		return _sfx_cache[key]
	var stream := _load_from_dir(SFX_DIR, key)
	if stream == null:
		if not SFX_SPECS.has(key):
			push_warning("AudioManager: unknown SFX key '%s'" % key)
			_sfx_cache[key] = null
			return null
		stream = _synthesize(key, SFX_SPECS[key])
	_sfx_cache[key] = stream
	return stream


## Pre-builds every placeholder so the first shot doesn't hitch. Spread over frames.
func warm_up() -> void:
	for key: StringName in SFX_SPECS:
		get_sfx_stream(key)
		await get_tree().process_frame


# --- BGM --------------------------------------------------------------------

func play_bgm(key: StringName, fade_time: float = 0.6, restart: bool = false) -> void:
	if not audio_unlocked:
		_current_bgm = key  # pending until the first user gesture
		return
	if key == _current_bgm and not restart and _active_music.playing:
		return
	_current_bgm = key
	var stream := _get_bgm_stream(key)
	var old := _active_music
	var new := _music_b if _active_music == _music_a else _music_a
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	if not old.playing and stream == null:
		return
	_music_tween = create_tween().set_parallel(true)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", SILENT_DB, fade_time)
		_music_tween.chain().tween_callback(old.stop)
	if stream != null:
		new.stream = stream
		new.volume_db = SILENT_DB
		new.play()
		_music_tween.tween_property(new, "volume_db", 0.0, fade_time)
		_active_music = new


func stop_bgm(fade_time: float = 0.6) -> void:
	_current_bgm = &""
	if _music_tween:
		_music_tween.kill()
		_music_tween = null
	if not (_music_a.playing or _music_b.playing):
		return
	_music_tween = create_tween().set_parallel(true)
	for p: AudioStreamPlayer in [_music_a, _music_b]:
		if p.playing:
			_music_tween.tween_property(p, "volume_db", SILENT_DB, fade_time)
	_music_tween.chain().tween_callback(func() -> void:
		_music_a.stop()
		_music_b.stop())


func get_current_bgm() -> StringName:
	return _current_bgm


func register_bgm(key: StringName, stream: AudioStream) -> void:
	if not key in BGM_ONE_SHOT:
		_set_loop(stream)
	_bgm_cache[key] = stream


# --- Web audio unlock -----------------------------------------------------------

func _input(event: InputEvent) -> void:
	if mute_hotkey_enabled and InputMap.has_action(&"mute") and event.is_action_pressed(&"mute") and not event.is_echo():
		toggle_mute()
	if audio_unlocked:
		return
	var gesture := (event is InputEventKey or event is InputEventMouseButton
		or event is InputEventScreenTouch or event is InputEventJoypadButton) and event.is_pressed()
	if gesture:
		unlock_audio()


func unlock_audio() -> void:
	if audio_unlocked:
		return
	audio_unlocked = true
	if _current_bgm != &"":
		play_bgm(_current_bgm, 0.3, true)
	unlocked.emit()


# --- Volume -----------------------------------------------------------------

## linear: 0.0 - 1.0. bus: &"Master", &"Music" or &"SFX".
func set_bus_volume(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))


func get_bus_volume(bus: StringName) -> float:
	var idx := AudioServer.get_bus_index(bus)
	return db_to_linear(AudioServer.get_bus_volume_db(idx)) if idx >= 0 else 0.0


func set_muted(muted: bool) -> void:
	if muted == is_muted():
		return
	AudioServer.set_bus_mute(0, muted)
	mute_changed.emit(muted)


func is_muted() -> bool:
	return AudioServer.is_bus_mute(0)


## M key: mutes / unmutes everything (master bus). Returns the new muted state.
func toggle_mute() -> bool:
	set_muted(not is_muted())
	return is_muted()


## Music volume, 0.0 (off) - 1.0. Kept across scenes; the pause menu edits it in 10 steps.
func set_bgm_volume(v: float) -> void:
	_bgm_volume = clampf(v, 0.0, 1.0)
	_apply_volume(MUSIC_BUS, _bgm_volume)
	volume_changed.emit()


func get_bgm_volume() -> float:
	return _bgm_volume


## Sound effect + announcer volume, 0.0 (off) - 1.0.
func set_sfx_volume(v: float) -> void:
	_sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volume(SFX_BUS, _sfx_volume)
	volume_changed.emit()


func get_sfx_volume() -> float:
	return _sfx_volume


func _apply_volume(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.0)


# --- Internals --------------------------------------------------------------

func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = MUSIC_BUS
	add_child(p)
	return p


func _pick_voice() -> AudioStreamPlayer:
	for i in SFX_VOICES:
		var idx := (_next_voice + i) % SFX_VOICES
		if not _voices[idx].playing:
			_next_voice = (idx + 1) % SFX_VOICES
			return _voices[idx]
	# All busy: steal round-robin.
	var p := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % SFX_VOICES
	return p


func _load_from_dir(dir: String, key: StringName) -> AudioStream:
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [dir, key, ext]
		if ResourceLoader.exists(path):
			return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStream
	return null


func _get_bgm_stream(key: StringName) -> AudioStream:
	if _bgm_cache.has(key):
		return _bgm_cache[key]
	var stream := _load_from_dir(BGM_DIR, key)
	if stream == null and key == &"game_over":
		# Self-contained fallback if the optional packaged music is removed.
		stream = _synthesize(key, {"drive": 1.2, "layers": [
			{"wave": "saw", "notes": [164.81, 146.83, 130.81, 123.47, 110.0, 110.0], "step": 0.65, "vol": 0.2, "curve": 0.1},
			{"wave": "sine", "notes": [82.4, 73.42, 65.41, 61.74, 55.0, 55.0], "step": 0.65, "vol": 0.35, "curve": 0.1},
		]})
	if stream == null and not _warned_missing_bgm.has(key):
		_warned_missing_bgm[key] = true
		print_verbose("AudioManager: no BGM file for '%s' yet (silent placeholder)" % key)
	if key in BGM_ONE_SHOT:
		if stream and "loop" in stream:
			stream.set("loop", false)
	else:
		_set_loop(stream)
	_bgm_cache[key] = stream
	return stream


func _set_loop(stream: AudioStream) -> void:
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1)
	elif "loop" in stream:
		stream.set("loop", true)


func _make_looping(stream: AudioStream) -> AudioStream:
	var copy := stream.duplicate() as AudioStream
	_set_loop(copy)
	return copy


## Renders a spec to 16-bit PCM. A spec is either a single layer or {"layers": [...], "drive": k}.
## Layer keys: wave (square|saw|tri|sine|noise), f0 -> f1 exponential sweep, dur, vol, duty,
## attack, curve (decay exponent), delay (s), highpass (0-1, one-pole; crisp noise cracks),
## or notes + step for arpeggios. "drive" soft-clips the mix with tanh for extra punch.
func _synthesize(key: StringName, spec: Dictionary) -> AudioStreamWAV:
	var layers: Array = spec.get("layers", [spec])
	var dur := 0.0
	for l: Dictionary in layers:
		dur = maxf(dur, _layer_duration(l) + float(l.get("delay", 0.0)))
	var count := maxi(int(dur * MIX_RATE), 1)
	var mix := PackedFloat32Array()
	mix.resize(count)
	mix.fill(0.0)
	for li in layers.size():
		_render_layer(layers[li], mix, hash(key) + li)
	var drive := float(spec.get("drive", 0.0))
	var norm := tanh(drive) if drive > 0.0 else 1.0
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var v := mix[i]
		if drive > 0.0:
			v = tanh(v * drive) / norm
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _layer_duration(l: Dictionary) -> float:
	var notes: Array = l.get("notes", [])
	return float(l.get("step", 0.06)) * notes.size() if not notes.is_empty() else float(l.get("dur", 0.1))


func _render_layer(l: Dictionary, mix: PackedFloat32Array, seed_value: int) -> void:
	var notes: Array = l.get("notes", [])
	var step := float(l.get("step", 0.06))
	var dur := _layer_duration(l)
	var wave := String(l.get("wave", "square"))
	var f0 := float(l.get("f0", 440.0))
	var f1 := float(l.get("f1", f0))
	var vol := float(l.get("vol", 0.3))
	var duty := float(l.get("duty", 0.5))
	var attack := float(l.get("attack", 0.004))
	var curve := float(l.get("curve", 1.5 if notes.is_empty() else 0.3))
	var hp := float(l.get("highpass", 0.0))
	var start := int(float(l.get("delay", 0.0)) * MIX_RATE)
	var count := mini(int(dur * MIX_RATE), mix.size() - start)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase := 0.0
	var noise_val := 0.0
	var prev_in := 0.0
	var prev_out := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		var u := t / dur
		var freq: float
		var env := 1.0 if t >= attack else t / attack
		if notes.is_empty():
			freq = f0 * pow(f1 / f0, u)
		else:
			freq = float(notes[mini(int(t / step), notes.size() - 1)])
			env *= 1.0 - 0.6 * (fmod(t, step) / step)
		env *= pow(1.0 - u, curve)
		phase += freq / MIX_RATE
		if phase >= 1.0:
			phase -= floorf(phase)
			noise_val = rng.randf_range(-1.0, 1.0)
		var s := 0.0
		if freq > 0.0:
			match wave:
				"square": s = 1.0 if phase < duty else -1.0
				"saw": s = 2.0 * phase - 1.0
				"tri": s = 4.0 * absf(phase - 0.5) - 1.0
				"sine": s = sin(TAU * phase)
				"noise": s = noise_val
		if hp > 0.0:
			var out := hp * (prev_out + s - prev_in)
			prev_in = s
			prev_out = out
			s = out
		mix[start + i] += s * env * vol
