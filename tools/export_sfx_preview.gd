extends SceneTree
## Writes every synthesized placeholder SFX to docs/audio_preview/<key>.wav for auditioning.
## Run: godot --headless --path . -s tools/export_sfx_preview.gd


func _initialize() -> void:
	var out := ProjectSettings.globalize_path("res://docs/audio_preview/")
	DirAccess.make_dir_recursive_absolute(out)
	var am: Node = load("res://autoload/audio_manager.gd").new()
	for key: StringName in am.SFX_SPECS:
		var wav: AudioStreamWAV = am._synthesize(key, am.SFX_SPECS[key])
		wav.save_to_wav(out + String(key) + ".wav")
	print("export_sfx_preview: wrote %d files to %s" % [am.SFX_SPECS.size(), out])
	am.free()
	quit()
