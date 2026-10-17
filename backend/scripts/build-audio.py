"""Original synthesized madal-inspired answer beats, not traditional recordings.
Run `py backend/scripts/build-audio.py`. Includes a quiet explorer selection tap.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / 'mobile/assets/audio'
OUT.mkdir(parents=True, exist_ok=True)


def drum(track, start, bass, level, seed):
    rng = random.Random(seed)
    duration = .22 if bass else .12
    frequency = 125 if bass else 340
    for i in range(round(duration * RATE)):
        t = i / RATE
        phase = 2 * math.pi * (frequency * t + 25 * .02 * (1 - math.exp(-t / .02)))
        tone = (math.sin(phase) + .35 * math.sin(1.49 * phase)
                + .18 * math.sin(2.03 * phase)) * math.exp(-t * (22 if bass else 38))
        attack = rng.uniform(-1, 1) * math.exp(-90 * t) * (.12 if bass else .32)
        env = min(1, t / .002) * min(1, (duration - t) / .02)
        index = round(start * RATE) + i
        if index < len(track): track[index] += (tone + attack) * env * level


def flute(track, start, midi, length, level):
    frequency = 440 * 2 ** ((midi - 69) / 12)
    for i in range(round(length * RATE)):
        t = i / RATE
        env = min(1, t / .025) * min(1, (length - t) / .08)
        phase = 2 * math.pi * frequency * t + .03 * math.sin(2 * math.pi * 5 * t)
        value = (math.sin(phase) + .13 * math.sin(2 * phase)) * env * level
        index = round(start * RATE) + i
        if index < len(track): track[index] += value


for name, duration, beats, notes in [
    ('select', .10, [(0, False, .10)], []),
    ('correct', 1.02,
     [(0, True, .36), (.13, False, .25), (.26, False, .23),
      (.40, True, .35), (.53, False, .27), (.68, True, .30)],
     [(.12, 72, .16), (.29, 76, .16), (.46, 79, .36)]),
    ('incorrect', .68,
     [(0, True, .30), (.16, False, .20), (.34, True, .23)],
     [(.10, 67, .17), (.29, 64, .23)]),
]:
    track = [0.] * round(duration * RATE)
    for n, (start, bass, level) in enumerate(beats): drum(track, start, bass, level, n + 42)
    for start, midi, length in notes: flute(track, start, midi, length, .075)
    peak = max(map(abs, track))
    gain = min(1, .7 / peak)
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as output:
        output.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        output.writeframes(b''.join(struct.pack('<h', round(v * gain * 32767)) for v in track))
    print(f'{name}: {duration:.2f}s, peak {peak * gain:.3f}')
