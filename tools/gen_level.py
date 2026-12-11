#!/usr/bin/env python3
"""Generates scenes/levels/game_level.tscn (the 3-5 minute expo stage).
Run:  python3 tools/gen_level.py
3 acts (ActDirector in game_level.gd switches look + banner at these x):
  ACT 1 // SUNSET STREET   x 0-3000     Bugs, turrets, chain oil drums
  ACT 2 // NIGHT SKYWAY    x 3000-5850  elevated platforms, Parachute Bugs, Firewall Troopers
  ACT 3 // RED ALERT CORE  x 5850-9120  dense waves, overheated-server chains, Legacy Code Mech
Layout (world x, ground y = 310):
  warm-up -> Z1 -> supply -> Z2 -> Python tank section -> Z3 -> supply -> Z4 (turret nest)
  -> supply -> Z5 -> Python #2 section -> Z6 (gauntlet) -> pre-boss supply -> BOSS arena
Combat zones lock the camera on [Z, Z+640]; enemies are placed relative to the zone origin.
"""
import os

GROUND = 310
RIGHT = 9120
ZONES = [1200, 2400, 3600, 4800, 6000, 7200]
BOSS_Z = 8400

ext = [
    ('Script', 'res://scenes/levels/game_level.gd', '1_level'),
    ('Texture2D', 'res://assets/backgrounds/sky.png', '2_sky'),
    ('Script', 'res://scripts/world/block.gd', '3_block'),
    ('PackedScene', 'res://scenes/player/player.tscn', '4_player'),
    ('PackedScene', 'res://scenes/ui/hud.tscn', '7_hud'),
    ('Texture2D', 'res://assets/backgrounds/far_city.png', '8_far'),
    ('Texture2D', 'res://assets/backgrounds/mid_industrial.png', '9_mid'),
    ('Script', 'res://scripts/world/scroll_camera.gd', '13_cam'),
    ('Script', 'res://scripts/world/combat_zone.gd', '14_zone'),
    ('Script', 'res://scripts/pickups/supply_crate.gd', '15_crate'),
    ('PackedScene', 'res://scenes/enemies/enemy_bug.tscn', '19_bug'),
    ('PackedScene', 'res://scenes/enemies/enemy_turret.tscn', '20_turret'),
    ('PackedScene', 'res://scenes/enemies/boss_mech.tscn', '21_boss'),
    ('PackedScene', 'res://scenes/pickups/pow_engineer.tscn', '22_pow'),
    ('PackedScene', 'res://scenes/enemies/enemy_fog.tscn', '23_fog'),
    ('Script', 'res://scripts/world/breakable_cover.gd', '24_cover'),
    ('PackedScene', 'res://scenes/enemies/enemy_trooper.tscn', '25_trooper'),
    ('PackedScene', 'res://scenes/enemies/enemy_para.tscn', '26_para'),
    ('Script', 'res://scripts/world/explosive_barrel.gd', '27_barrel'),
    ('Script', 'res://scripts/world/server_tower.gd', '28_tower'),
    ('PackedScene', 'res://scenes/enemies/boss_tank.tscn', '29_boss_tank'),
    ('PackedScene', 'res://scenes/enemies/boss_carrier.tscn', '30_boss_carrier'),
]
out = ['[gd_scene load_steps=%d format=3]\n' % (len(ext) + 1)]
for t, p, i in ext:
    out.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, i))
out.append('')


def node(name, typ, parent=None, props=None, instance=None, groups=None):
    head = '[node name="%s"' % name
    if typ:
        head += ' type="%s"' % typ
    if parent is not None:
        head += ' parent="%s"' % parent
    if instance:
        head += ' instance=ExtResource("%s")' % instance
    if groups:
        head += ' groups=[%s]' % ', '.join('"%s"' % g for g in groups)
    head += ']'
    out.append(head)
    for k, v in (props or {}).items():
        out.append('%s = %s' % (k, v))
    out.append('')


def block(name, x, y, w, h, style=0, parent='World'):
    p = {'position': 'Vector2(%d, %d)' % (x, y), 'script': 'ExtResource("3_block")', 'size': 'Vector2(%d, %d)' % (w, h)}
    if style:
        p['style'] = str(style)
    node(name, 'StaticBody2D', parent, p)


def cover(name, x, y, w, h):
    node(name, 'StaticBody2D', 'World', {'position': 'Vector2(%d, %d)' % (x, y), 'script': 'ExtResource("24_cover")', 'size': 'Vector2(%d, %d)' % (w, h)})


def crate(name, x, y, reward):
    node(name, 'StaticBody2D', 'Supplies', {'position': 'Vector2(%d, %d)' % (x, y), 'script': 'ExtResource("15_crate")', 'reward': '&"%s"' % reward})


def pow_(name, x, reward, hanging=False):
    y = 262 if hanging else GROUND
    p = {'position': 'Vector2(%d, %d)' % (x, y), 'reward': '&"%s"' % reward}
    if hanging:
        p['hanging'] = 'true'
    node(name, None, 'Pows', p, instance='22_pow')


def inst(name, parent, scene, x, y, extra=None):
    p = {'position': 'Vector2(%d, %d)' % (x, y)}
    p.update(extra or {})
    node(name, None, parent, p, instance=scene)


def barrel(name, x, style=0, y=GROUND):
    p = {'position': 'Vector2(%d, %d)' % (x, y), 'script': 'ExtResource("27_barrel")'}
    if style:
        p['style'] = str(style)
    node(name, 'StaticBody2D', 'World', p)


def tower(name, x, y=GROUND):
    node(name, 'StaticBody2D', 'World', {'position': 'Vector2(%d, %d)' % (x, y), 'script': 'ExtResource("28_tower")'})


def para(name, parent, x, delay):
    inst(name, parent, '26_para', x, GROUND, {'drop_delay': '%.1f' % delay})


def zone(name, z, boss=False, finale_boss=None):
    props = {'position': 'Vector2(%d, 0)' % z, 'script': 'ExtResource("14_zone")',
             'lock_center_x': '%d.0' % (z + 320), 'camera_path': 'NodePath("../Camera")'}
    if boss:
        props['boss_fight'] = 'true'
    if finale_boss:
        props['finale_boss_path'] = 'NodePath("%s")' % finale_boss
    node(name, 'Node2D', '.', props)


node('GameLevel', 'Node2D', None, {'script': 'ExtResource("1_level")'})
node('SkyLayer', 'CanvasLayer', '.', {'layer': '-10'})
node('Sky', 'TextureRect', 'SkyLayer', {'offset_right': '640.0', 'offset_bottom': '360.0', 'mouse_filter': '2', 'texture': 'ExtResource("2_sky")'})
for n, sc, tex in [('FarCity', '0.15', '8_far'), ('MidIndustrial', '0.4', '9_mid')]:
    node(n, 'Parallax2D', '.', {'scroll_scale': 'Vector2(%s, 1)' % sc, 'repeat_size': 'Vector2(640, 0)', 'repeat_times': '3'})
    node('Sprite2D', 'Sprite2D', n, {'texture': 'ExtResource("%s")' % tex, 'centered': 'false'})

# --- Static world ------------------------------------------------------------------------
node('World', 'Node2D', '.')
block('Ground', -64, GROUND, RIGHT + 192, 90)
block('LeftWall', -16, 0, 16, GROUND, 3)
block('RightWall', RIGHT, 0, 16, GROUND, 3)
# Warm-up
cover('CoverCrate', 300, 278, 64, 32)
block('WarmP1', 620, 235, 140, 12, 1)
# Z1
cover('Z1Cover', 1320, 278, 32, 32)
block('Z1P1', 1400, 235, 140, 12, 1)
# Section A
block('SecAP1', 2120, 235, 150, 12, 1)
# Z2
block('Z2P1', 2580, 235, 150, 12, 1)
block('Z2P2', 2730, 160, 120, 12, 1)
cover('Z2Cover', 2500, 278, 32, 32)
# Section B (tank)
block('SecBP1', 3330, 235, 130, 12, 1)
# Z3
block('Z3P1', 3850, 235, 140, 12, 1)
cover('Z3Cover', 3750, 278, 64, 32)
# Section C
block('SecCP1', 4560, 235, 150, 12, 1)
block('SecCP2', 4700, 160, 120, 12, 1)
# Z4 turret nest
block('Z4P1', 4960, 235, 120, 12, 1)
block('Z4P2', 5100, 160, 120, 12, 1)
block('Z4P3', 5270, 235, 120, 12, 1)
# Section D
block('SecDP1', 5650, 235, 140, 12, 1)
# Z5
block('Z5P1', 6200, 235, 140, 12, 1)
block('Z5P2', 6420, 235, 140, 12, 1)
cover('Z5Cover', 6120, 278, 32, 32)
# Section E
block('SecEP1', 6840, 235, 130, 12, 1)
# Z6
block('Z6P1', 7380, 235, 140, 12, 1)
block('Z6P2', 7560, 160, 120, 12, 1)
block('Z6P3', 7740, 235, 120, 12, 1)
cover('Z6Cover', 7300, 278, 64, 32)
# Section F + boss
block('SecFP1', 8040, 235, 140, 12, 1)
block('BossP1', 8460, 225, 120, 12, 1)
# ACT 2 night skyway: extra elevated walkways.
block('SkyW1', 3060, 200, 120, 12, 1)
block('SkyW2', 3560, 190, 110, 12, 1)
block('SkyW3', 4090, 165, 150, 12, 1)
block('SkyW4', 4300, 225, 110, 12, 1)
block('SkyW5', 5460, 190, 140, 12, 1)
block('SkyW6', 5640, 140, 110, 12, 1)
# Chain oil drums (ACT 1) and overheated servers (ACT 3).
for i, x in enumerate([700, 730]):
    barrel('WarmDrum%d' % (i + 1), x)
for i, x in enumerate([1560, 1592]):
    barrel('Z1Drum%d' % (i + 1), x)
for i, x in enumerate([2650, 2682, 2714]):
    barrel('Z2Drum%d' % (i + 1), x)
for i, x in enumerate([6210, 6246, 6400]):
    barrel('Z5Server%d' % (i + 1), x, 1)
for i, x in enumerate([7450, 7486, 7522, 7640]):
    barrel('Z6Server%d' % (i + 1), x, 1)
for i, x in enumerate([8230, 8266]):
    barrel('PreServer%d' % (i + 1), x, 1)
# Destructible enemy server watchtowers: ACT 1 x2, ACT 2 x1, ACT 3 x1. All stand between the
# camera-locked zones, so they are off screen (unhittable) during a zone fight.
for i, x in enumerate([940, 1880, 3520, 6770]):
    tower('Tower%d' % (i + 1), x)

# --- Supplies (crates) -------------------------------------------------------------------
node('Supplies', 'Node2D', '.')
# ~45% fewer crates than v2 (15 instead of 28): weapons have to be earned and saved.
crate('WarmFor', 420, GROUND, 'for')
crate('WarmCoffee', 520, GROUND, 'coffee')
crate('SecANest', 1980, GROUND, 'nest')
crate('SecARand', 2190, 235, 'random')
crate('SecBBomb', 3300, GROUND, 'bomb')
crate('SecBSnack', 3390, 235, 'snack')
crate('SecCWhile', 4330, GROUND, 'while')
crate('SecCRand', 4760, 160, 'random')
crate('SecDBomb', 5900, GROUND, 'bomb')
crate('SecDDuck', 5720, 235, 'duck')
crate('SecEPto', 6980, GROUND, 'pto')
crate('SecERand', 6860, 235, 'random')
crate('PreNest', 7900, GROUND, 'nest')
crate('PreBomb', 8020, GROUND, 'bomb')
crate('PreRand', 8100, 235, 'cpp')

# --- POW engineers (bound by Bug worms) ---------------------------------------------------
# 9 instead of 16. Exactly ONE Python tank per mission, placed mid-stage before the turret nest.
node('Pows', 'Node2D', '.')
pow_('WarmPowHang', 800, 'random', True)
pow_('SecAPowEnergy', 2150, 'energy')
pow_('SecBPowJava', 3420, 'java', True)
pow_('SecCPowPython', 4480, 'python')
pow_('SecCPowPto', 4620, 'pto')
pow_('SecDPowKotlin', 5700, 'kotlin', True)
pow_('SecEPowEnergy', 7120, 'energy')
pow_('PrePowPto', 8180, 'pto', True)
pow_('PrePowSnack', 8330, 'revert')

# --- Scouts: lone bugs between zones ------------------------------------------------------
node('Scouts', 'Node2D', '.')
for i, x in enumerate([880, 1960, 3160, 4300, 5560, 7880]):
    inst('Scout%d' % (i + 1), 'Scouts', '19_bug', x, GROUND)
inst('ScoutFog', 'Scouts', '23_fog', 6700, GROUND)
inst('ScoutPara1', 'Scouts', '26_para', 3250, GROUND)
inst('ScoutPara2', 'Scouts', '26_para', 5300, GROUND)
inst('ScoutTrooper', 'Scouts', '25_trooper', 4460, GROUND)

# --- Combat zones (enemy x are relative to the zone origin) ---------------------------------
Z = ZONES
zone('Zone1', Z[0])
inst('Turret', 'Zone1', '20_turret', 270, 235)
inst('Bug1', 'Zone1', '19_bug', 420, GROUND)
inst('Bug2', 'Zone1', '19_bug', 520, GROUND)
inst('GroundTurret', 'Zone1', '20_turret', 590, GROUND, {'first_shot_delay': '2.0'})
inst('Bug3', 'Zone1', '19_bug', 610, GROUND)

zone('Zone2', Z[1], finale_boss='ServerTank')
inst('GroundTurret', 'Zone2', '20_turret', 150, GROUND)
inst('PlatformTurret', 'Zone2', '20_turret', 390, 160, {'first_shot_delay': '1.8'})
for i, x in enumerate([320, 430, 520, 600, 630]):
    inst('Bug%d' % (i + 1), 'Zone2', '19_bug', x, GROUND)
inst('ServerTank', 'Zone2', '29_boss_tank', 560, GROUND)

zone('Zone3', Z[2])
inst('GroundTurretL', 'Zone3', '20_turret', 260, GROUND)
inst('GroundTurretR', 'Zone3', '20_turret', 590, GROUND, {'first_shot_delay': '1.8'})
for i, x in enumerate([300, 400, 500, 560]):
    inst('Bug%d' % (i + 1), 'Zone3', '19_bug', x, GROUND)
inst('Trooper1', 'Zone3', '25_trooper', 430, GROUND)
inst('Trooper2', 'Zone3', '25_trooper', 600, GROUND)
for i, (x, d) in enumerate([(180, 0.8), (330, 1.8), (470, 2.8), (250, 4.0)]):
    para('Para%d' % (i + 1), 'Zone3', x, d)
inst('Fog', 'Zone3', '23_fog', 615, GROUND)

zone('Zone4', Z[3], finale_boss='CloudCarrier')
inst('NestTurret1', 'Zone4', '20_turret', 220, 235)
inst('NestTurret2', 'Zone4', '20_turret', 360, 160, {'first_shot_delay': '1.6'})
inst('NestTurret3', 'Zone4', '20_turret', 530, 235, {'first_shot_delay': '2.2'})
inst('GroundTurretL', 'Zone4', '20_turret', 120, GROUND, {'first_shot_delay': '2.6'})
inst('GroundTurretR', 'Zone4', '20_turret', 600, GROUND, {'first_shot_delay': '1.4'})
inst('Bug1', 'Zone4', '19_bug', 330, GROUND)
inst('Bug2', 'Zone4', '19_bug', 430, GROUND)
inst('Trooper1', 'Zone4', '25_trooper', 480, GROUND)
for i, (x, d) in enumerate([(160, 1.0), (300, 2.2), (440, 3.4), (560, 4.4)]):
    para('Para%d' % (i + 1), 'Zone4', x, d)
inst('CloudCarrier', 'Zone4', '30_boss_carrier', 520, 100)

zone('Zone5', Z[4])
inst('PlatformTurretL', 'Zone5', '20_turret', 270, 235)
inst('PlatformTurretR', 'Zone5', '20_turret', 490, 235, {'first_shot_delay': '1.6'})
inst('GroundTurret', 'Zone5', '20_turret', 610, GROUND, {'first_shot_delay': '2.0'})
for i, x in enumerate([280, 350, 430, 520, 580, 620]):
    inst('Bug%d' % (i + 1), 'Zone5', '19_bug', x, GROUND)
inst('Trooper1', 'Zone5', '25_trooper', 460, GROUND)
for i, (x, d) in enumerate([(220, 1.2), (380, 2.6)]):
    para('Para%d' % (i + 1), 'Zone5', x, d)
inst('Fog', 'Zone5', '23_fog', 585, GROUND)

zone('Zone6', Z[5])
inst('PlatformTurret1', 'Zone6', '20_turret', 450, 235)
inst('PlatformTurret2', 'Zone6', '20_turret', 620, 160, {'first_shot_delay': '1.7'})
inst('PlatformTurret3', 'Zone6', '20_turret', 540, 235, {'first_shot_delay': '2.4'})
inst('GroundTurret', 'Zone6', '20_turret', 200, GROUND, {'first_shot_delay': '2.0'})
for i, x in enumerate([300, 360, 420, 480, 540, 590, 630]):
    inst('Bug%d' % (i + 1), 'Zone6', '19_bug', x, GROUND)
inst('Trooper1', 'Zone6', '25_trooper', 380, GROUND)
inst('Trooper2', 'Zone6', '25_trooper', 560, GROUND)
for i, (x, d) in enumerate([(160, 1.0), (300, 2.0), (450, 3.2)]):
    para('Para%d' % (i + 1), 'Zone6', x, d)
inst('Fog', 'Zone6', '23_fog', 610, GROUND)

zone('BossZone', BOSS_Z, boss=True)
inst('Boss', 'BossZone', '21_boss', 460, GROUND)

# --- Hero, camera, HUD ---------------------------------------------------------------------
node('Player', None, '.', {'position': 'Vector2(90, 310)'}, instance='4_player')
node('Camera', 'Camera2D', '.', {'script': 'ExtResource("13_cam")', 'target_path': 'NodePath("../Player")', 'level_right': '%d.0' % RIGHT})
node('Projectiles', 'Node2D', '.', groups=['projectile_container'])
node('HUD', None, '.', instance='7_hud')

os.makedirs('scenes/levels', exist_ok=True)
with open('scenes/levels/game_level.tscn', 'w') as f:
    f.write('\n'.join(out))
print('wrote scenes/levels/game_level.tscn  (%d nodes)' % sum(1 for l in out if l.startswith('[node')))
