#!/usr/bin/env python3
"""Generate original layered arcade effects and fallback defeat music.

Requires ffmpeg with libvorbis. Usage: python3 tools/audio/generate_arcade_audio.py /path/to/ffmpeg
Existing user recordings are never overwritten: generated assets are created only if absent.
"""
import math
import random
import struct
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FFMPEG = sys.argv[1] if len(sys.argv) > 1 else 'ffmpeg'
RATE = 44100
rng = random.Random(20261211)


def effect(duration, low_hz, low_decay, noise_decay, metal_hz, tail=0.0, tone=1.0):
    """Pitch-dropping thump, filtered crack, metallic transient and debris tail."""
    samples = []
    noise_low = 0.0
    sub_phase = 0.0
    for i in range(int(duration * RATE)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        noise_low += 0.14 * (noise - noise_low)
        band = noise_low - 0.12 * noise
        sub_phase += math.tau * low_hz * (0.42 + 0.58 * math.exp(-t * 18)) / RATE
        boom = math.sin(sub_phase) * math.exp(-t * low_decay) * 0.62
        crack = band * math.exp(-t * noise_decay) * 1.7
        metal = (math.sin(math.tau * metal_hz * t) + 0.5 * math.sin(math.tau * metal_hz * 1.73 * t)) * math.exp(-t * 60) * 0.18
        debris = band * math.exp(-t * 4) * tail * (0.35 + 0.65 * abs(math.sin(t * 37)))
        attack = min(1.0, t * 1000)
        fade = min(1.0, (duration - t) * 24)
        samples.append(math.tanh((boom * tone + crack + metal + debris) * 1.3) * attack * fade * 0.78)
    return samples


def combo_chime():
    samples = []
    for i in range(int(.48 * RATE)):
        t = i / RATE
        value = 0.0
        for n, hz in enumerate((392.0, 523.25, 659.25, 783.99)):
            x = t - n * .065
            if 0 <= x < .27:
                env = min(x * 120, 1.0) * math.exp(-x * 11)
                value += env * (math.sin(math.tau * hz * x) + .3 * math.sin(math.tau * hz * 2 * x)) * .18
        samples.append(math.tanh(value * 1.4) * min(1.0, (.48 - t) * 30))
    return samples


def defeat_music():
    # Descending minor brass/guitar-like chord phrase: layered harmonics, soft drive, bass.
    duration = 10.0
    notes = [(0, 164.81, 1.2), (1.25, 146.83, 1.2), (2.5, 130.81, 1.2), (3.75, 123.47, 2.1), (6.0, 110.0, 3.5)]
    samples = []
    for i in range(int(duration * RATE)):
        t = i / RATE
        value = 0.0
        for start, hz, length in notes:
            x = t - start
            if 0 <= x < length:
                env = min(x * 12, 1.0) * math.exp(-x * 0.35) * min((length - x) * 2, 1.0)
                for ratio, vol in [(1, .23), (1.5, .14), (2, .09), (.5, .25)]:
                    phase = math.tau * hz * ratio * x
                    value += vol * env * (math.sin(phase) + .28 * math.sin(phase * 2) + .12 * math.sin(phase * 3))
        samples.append(math.tanh(value * 1.35) * min(1.0, (duration - t) * 2) * .7)
    return samples


def write_ogg(path, samples):
    path = ROOT / path
    if path.exists():
        print('kept existing', path)
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix='.wav') as tmp:
        with wave.open(tmp.name, 'wb') as out:
            out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
            out.writeframes(b''.join(struct.pack('<h', max(-32767, min(32767, int(s * 32767)))) for s in samples))
        subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', tmp.name, '-c:a', 'libvorbis', '-q:a', '5', str(path)], check=True)
    print('created', path.relative_to(ROOT))


specs = {
    'shoot_pistol': (.18, 155, 21, 38, 2850, .05, 1),
    'shoot_for': (.13, 180, 24, 44, 3300, .04, .9),
    'shoot_nest': (.30, 115, 12, 17, 2200, .18, 1),
    'shoot_tank': (.21, 130, 16, 24, 2450, .12, 1),
    'explosion': (.95, 75, 4.2, 6, 1350, .7, 1),
    'boss_death': (1.6, 53, 2.5, 4, 1100, .9, 1),
    'break_glitch': (.68, 83, 6, 9, 2100, .6, 1),
    'enemy_hit': (.14, 210, 24, 32, 1650, .05, .8),
    'hurt': (.32, 105, 11, 18, 1300, .13, 1),
    'player_death': (1.0, 65, 3.5, 6, 1150, .65, 1),
    'land': (.18, 95, 20, 24, 900, .08, 1),
    'jump': (.15, 160, 22, 30, 1550, .04, .8),
}
for key, args in specs.items():
    write_ogg('assets/audio/sfx/' + key + '.ogg', effect(*args))
write_ogg('assets/audio/sfx/combo_rise.ogg', combo_chime())
write_ogg('assets/audio/bgm/game_over.ogg', defeat_music())
