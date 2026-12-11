class_name Layers
extends RefCounted
## Physics layer bit values. Keep in sync with tools/setup_project.gd layer names.

const WORLD := 1             # layer 1: solid ground / walls
const PLATFORM := 2          # layer 2: one-way platforms
const PLAYER := 4            # layer 3
const ENEMY := 8             # layer 4
const PLAYER_PROJECTILE := 16  # layer 5
const ENEMY_PROJECTILE := 32   # layer 6
const PICKUP := 64           # layer 7
const HAZARD := 128          # layer 8
