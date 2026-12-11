class_name MenuBackground
extends Node2D
## Self-scrolling attract-mode backdrop: sunset sky, parallax skyline layers, steel road,
## and (optionally) the hero running with the AI drone, chased by a Bug.

const SKY := preload("res://assets/backgrounds/sky.png")
const FAR := preload("res://assets/backgrounds/far_city.png")
const MID := preload("res://assets/backgrounds/mid_industrial.png")
const HERO := preload("res://assets/sprites/player/hero_pistol_frames.tres")
const DRONE := preload("res://assets/sprites/units/drone_frames.tres")
const BUG := preload("res://assets/sprites/units/bug_frames.tres")
const HERO_SHADER := preload("res://assets/shaders/hero_palette.gdshader")
const SPEED := 175.0

@export var show_runner := true
@export var dim := 0.0

var hero: AnimatedSprite2D
var _drone: AnimatedSprite2D
var _t := 0.0


func _ready() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	var sky := TextureRect.new()
	sky.texture = SKY
	sky.size = UiKit.SCREEN
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(sky)
	_layer(FAR, -SPEED * 0.15)
	_layer(MID, -SPEED * 0.4)
	var road := Parallax2D.new()
	road.repeat_size = Vector2(640, 0)
	road.repeat_times = 3
	road.autoscroll = Vector2(-SPEED, 0)
	add_child(road)
	var ground := Block.new()
	ground.position = Vector2(0, 310)
	ground.size = Vector2(640, 50)
	road.add_child(ground)
	if show_runner:
		var bug := AnimatedSprite2D.new()
		bug.sprite_frames = BUG
		bug.position = Vector2(46, 286)
		bug.play(&"charge")
		add_child(bug)
		hero = AnimatedSprite2D.new()
		hero.sprite_frames = HERO
		hero.position = Vector2(150, 254)
		var mat := ShaderMaterial.new()
		mat.shader = HERO_SHADER
		hero.material = mat
		hero.play(&"run")
		add_child(hero)
		_drone = AnimatedSprite2D.new()
		_drone.sprite_frames = DRONE
		_drone.play(&"default")
		add_child(_drone)
	if dim > 0.0:
		var shade_layer := CanvasLayer.new()
		shade_layer.layer = 0
		add_child(shade_layer)
		var shade := ColorRect.new()
		shade.color = Color(0.04, 0.02, 0.08, dim)
		shade.size = UiKit.SCREEN
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade_layer.add_child(shade)


func set_agent(id: StringName) -> void:
	if hero:
		Characters.apply_palette(hero.material as ShaderMaterial, id)


func _process(delta: float) -> void:
	_t += delta
	if _drone:
		_drone.position = Vector2(112, 160 + sin(_t * 3.0) * 3.0)


func _layer(tex: Texture2D, speed: float) -> void:
	var p := Parallax2D.new()
	p.repeat_size = Vector2(640, 0)
	p.repeat_times = 3
	p.autoscroll = Vector2(speed, 0)
	add_child(p)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	p.add_child(s)
