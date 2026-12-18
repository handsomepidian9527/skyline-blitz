class_name Characters
extends RefCounted
## The 3 original agents. They share one skeleton/sprite set; looks differ through the
## hero_palette shader (vest / pants / headband hue swaps), gameplay through these stats.
## palette entries: Vector3(target hue 0-1 or -1 = keep, saturation mul, value mul).

const ORDER: Array[StringName] = [&"cloud", &"hyper", &"iron"]

const DATA := {
	&"cloud": {
		"name": "CLOUD STRIKER", "role": "STANDARD", "tagline": "BALANCED",
		"gear": "RED HEADBAND + TAC VEST", "ai_rate_label": "1.0X",
		"max_health": 5, "speed": 1.0, "grenades": 10, "ai_gain": 1.0,
		"accent": Color("e23a34"), "palette": {},
	},
	&"hyper": {
		"name": "HYPER RUNNER", "role": "SPEED", "tagline": "SPEED+15% AI+50%",
		"gear": "BLUE GOGGLES + LIGHT ARMOR", "ai_rate_label": "1.5X",
		"max_health": 4, "speed": 1.15, "grenades": 10, "ai_gain": 1.5,
		"accent": Color("3cc0ff"),
		"palette": {"vest": Vector3(0.58, 1.0, 1.25), "pants": Vector3(-1.0, 0.12, 1.4), "band": Vector3(0.52, 0.9, 1.15)},
	},
	&"iron": {
		"name": "IRON CODER", "role": "HEAVY", "tagline": "6 LIFE +5 BOMBS",
		"gear": "HEAVY PAULDRONS + MECH ARM", "ai_rate_label": "1.0X",
		"max_health": 6, "speed": 0.9, "grenades": 15, "ai_gain": 1.0,
		"accent": Color("ffb020"),
		"palette": {"vest": Vector3(0.075, 1.15, 1.4), "pants": Vector3(0.12, 1.1, 1.05), "band": Vector3(0.13, 1.0, 1.25)},
	},
}


static func get_data(id: StringName) -> Dictionary:
	return DATA.get(id, DATA[&"cloud"])


static func apply_palette(mat: ShaderMaterial, id: StringName) -> void:
	if mat == null:
		return
	var pal: Dictionary = get_data(id)["palette"]
	mat.set_shader_parameter(&"recolor", not pal.is_empty())
	for part: String in ["vest", "pants", "band"]:
		mat.set_shader_parameter(part, pal.get(part, Vector3(-1.0, 1.0, 1.0)))
