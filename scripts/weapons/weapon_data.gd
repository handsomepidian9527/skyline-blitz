class_name WeaponData
extends Resource
## Data-only weapon definition. One .tres per weapon in res://resources/weapons/.

enum FireMode { PROJECTILE, BEAM }

@export var id: StringName = &"pistol"
@export var display_name := "PISTOL"
## Short gag shown over the hero's head on pickup ("FOR: LOOP RAPID FIRE").
@export var pickup_callout := ""
@export var hud_color := Color.WHITE
## Optional pickup icon id; empty falls back to sprite_set.
@export var icon_id: StringName = &""
## Which hero sheet to show (HeroArt.KINDS): pistol / for / nest / while.
@export var sprite_set: StringName = &"pistol"
@export var fire_mode := FireMode.PROJECTILE
@export var projectile_scene: PackedScene
@export var damage := 1
## Seconds between shots while the button is held.
@export var fire_interval := 0.2
## Minimum seconds between shots when tapping (lets skilled players tap-fire faster).
@export var tap_interval := 0.1
@export var projectile_speed := 420.0
@export var projectiles_per_shot := 1
## Total fan angle when projectiles_per_shot > 1.
@export var spread_deg := 0.0
## Random angle noise per projectile.
@export var random_spread_deg := 0.0
## Random sideways offset of the spawn point, in pixels.
@export var jitter := 0.0
## -1 = infinite. For BEAM weapons every damage tick of the beam uses one round, so the
## count is real laser ammo: holding fire spends it, releasing keeps what is left.
@export var max_ammo := -1
@export var sfx: StringName = &"shoot_pistol"
@export var eject_shell := true
@export var flash_scale := 1.0
## Camera shake per shot (heavy guns).
@export var shake := 0.0

@export_group("Beam")
@export var beam_range := 640.0
@export var beam_width := 10.0
## Seconds between damage ticks on everything inside the beam.
@export var beam_tick := 0.08
@export var beam_color := Color("d070ff")
