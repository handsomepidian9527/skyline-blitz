@tool
extends Node2D
## Procedural pixel city silhouette for parallax backgrounds.

@export var width := 480
@export var base_y := 232.0
@export var min_height := 40
@export var max_height := 150
@export var seed_value := 9
@export var color := Color("2a2550")
@export var window_color := Color(1.0, 0.82, 0.4, 0.55)
@export var window_chance := 0.3


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := 0
	while x < width:
		var w := mini(rng.randi_range(24, 56), width - x)
		var h := rng.randi_range(min_height, max_height)
		var top := base_y - h
		draw_rect(Rect2(x, top, w - 2, h), color)
		if rng.randf() < 0.3:
			draw_rect(Rect2(x + w / 2 - 1, top - 10, 2, 10), color)
		for wy in range(int(top) + 6, int(base_y) - 6, 8):
			for wx in range(x + 4, x + w - 6, 6):
				if rng.randf() < window_chance:
					draw_rect(Rect2(wx, wy, 2, 3), window_color)
		x += w
