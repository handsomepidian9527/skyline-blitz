extends Node2D
## Phase 1-2 sandbox: movement playground, supply crates for every weapon / language, then
## two camera-locked combat zones. R = restart. Auto-restarts 2 s after the player dies.

@onready var player: Player = $Player
@onready var camera: ScrollCamera = $Camera


func _ready() -> void:
	Game.reset()
	Game.in_run = true  # sandbox: never auto-start a fresh run
	player.died.connect(_on_player_died)
	AudioManager.warm_up()
	AudioManager.play_bgm(&"stage")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		AudioManager.stop_all_loops()
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	await get_tree().create_timer(2.0).timeout
	AudioManager.stop_all_loops()
	get_tree().reload_current_scene()
