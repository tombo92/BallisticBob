#!/usr/bin/env python3
"""Makes the sounds of guns, hits and engines (godot/sounds/*.ogg).

    python3 godot/tools/sounds/make.py            # all of them
    python3 godot/tools/sounds/make.py cannon     # one
    python3 godot/tools/sounds/make.py --wav DIR  # as .wav, to listen to

Computed from nothing (no samples, no recordings), but built the way a real
bang is: a pressure wave of a few milliseconds, noise whose high notes die
long before the low ones, a push in the stomach, what falls down afterwards,
and the echo of the landscape. Whatever is heard often has several takes, so
no two shots in a row are the same. scenes/sfx.gd plays them; soft and short
sounds are still computed there.

Needs numpy and ffmpeg with libvorbis.
"""
from __future__ import annotations

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[2] / "sounds"
TAU = 2 * np.pi


def clock(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def between(x: np.ndarray, low: float, high: float) -> np.ndarray:
    """Only what lies between two pitches, with soft edges."""
    size = 2 * len(x)
    f = np.maximum(np.fft.rfftfreq(size, 1 / RATE), 1e-3)
    keep = 1 / np.sqrt((1 + (low / f) ** 4) * (1 + (f / high) ** 6))
    return np.fft.irfft(np.fft.rfft(x, size) * keep, size)[: len(x)]


def swell(t: np.ndarray, attack: float, decay: float) -> np.ndarray:
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay)


def noise(t: np.ndarray, rng, low: float, high: float) -> np.ndarray:
    x = between(rng.standard_normal(len(t)), low, high)
    return x / np.sqrt(np.mean(x**2))


def fire(t: np.ndarray, rng, decay: float, bright=1.0) -> np.ndarray:
    """The roar of burning gas: the higher a note, the sooner it is gone."""
    out = np.zeros(len(t))
    for low, high, loud, share in [(45, 130, 0.7, 1.0), (110, 320, 0.9, 0.72), (280, 800, 0.95, 0.5),
                                   (700, 2000, 0.8 * bright, 0.28), (1800, 5200, 0.62 * bright, 0.15),
                                   (4500, 12000, 0.4 * bright, 0.06)]:
        flicker = 1 + 0.45 * noise(t, rng, 3, 22 + low / 20)  # gas tumbles, it does not hiss evenly
        out += loud * noise(t, rng, low, high) * swell(t, 0.0012, decay * share) * np.clip(flicker, 0.1, 2.5)
    return out


def shock(t: np.ndarray, width: float) -> np.ndarray:
    """The pressure wave: a jump, then a longer pull the other way."""
    return (1 - t / width) * np.exp(-t / width)


def push(t: np.ndarray, top: float, bottom: float, fall: float, decay: float) -> np.ndarray:
    """A deep note that sinks, felt more than heard."""
    pitch = bottom + (top - bottom) * np.exp(-t / fall)
    return np.sin(TAU * np.cumsum(pitch) / RATE) * swell(t, 0.002, decay)


def debris(t: np.ndarray, rng, start: float, count: int, low: float, high: float) -> np.ndarray:
    """Clods and splinters that come down again, more at first, then fewer."""
    out = np.zeros(len(t))
    for _ in range(count):
        at = int((start + rng.exponential(0.32)) * RATE)
        size = int(rng.uniform(0.012, 0.05) * RATE)
        if at + size < len(t):
            u = np.arange(size) / RATE
            grain = between(rng.standard_normal(size), low, rng.uniform(low * 2, high))
            out[at:at + size] += grain * np.exp(-u * 5 * RATE / size) * rng.uniform(0.2, 1.0) ** 2
    return out / (np.max(np.abs(out)) + 1e-9)


def outdoors(x: np.ndarray, rng, seconds: float, much: float, dark=1800.0) -> np.ndarray:
    """The echo of hills: a few clear answers, then a soft dark cloud."""
    t = clock(seconds)
    cloud = noise(t, rng, 70, dark) * np.exp(-t / (seconds * 0.24)) * (1 - np.exp(-t / 0.03))
    cloud /= np.sqrt(np.sum(cloud**2))
    for late, loud in [(0.031, 0.4), (0.067, 0.3), (0.118, 0.24), (0.19, 0.16)]:
        at = int(late * rng.uniform(0.9, 1.1) * RATE)
        if at < len(cloud):
            cloud[at] += loud * rng.choice([-1, 1])
    size = len(x) + len(cloud)
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(cloud, size), size)[: len(x)]
    return x + much * between(wet, 60, dark)


def press(x: np.ndarray, drive: float) -> np.ndarray:
    """Loud things overload air and ear: round off the peak, lift the body."""
    x = x / np.max(np.abs(x))
    return np.tanh(x * drive) / np.tanh(drive)


def done(x: np.ndarray) -> np.ndarray:
    x = between(x, 38, 14000)
    end = int(0.12 * RATE)
    x[-end:] *= np.linspace(1, 0, end) ** 2
    return 0.89 * x / np.max(np.abs(x))


def cannon(rng) -> np.ndarray:
    """Bob's cannon: black powder and an iron barrel."""
    t = clock(1.9)
    x = 2.0 * shock(t, rng.uniform(0.0032, 0.0042)) + 0.8 * fire(t, rng, rng.uniform(0.3, 0.38))
    x += 1.1 * push(t, 150, 47, 0.045, 0.2)
    for pitch, loud in [(213, 0.12), (347, 0.08), (561, 0.05)]:  # the barrel answers, briefly
        x += loud * np.sin(TAU * pitch * rng.uniform(0.97, 1.03) * t) * swell(t, 0.004, 0.09)
    return done(outdoors(press(x, 2.6), rng, 1.7, 0.5))


def foe_shot(rng) -> np.ndarray:
    """The Rauscher's guns: heavy and dry, with something hot that tears past."""
    t = clock(1.1)
    x = 2.0 * shock(t, rng.uniform(0.0018, 0.0026)) + 0.5 * fire(t, rng, rng.uniform(0.15, 0.2), 1.5)
    x += 1.0 * push(t, 230, 62, 0.03, 0.1)
    sweep = np.exp(-t / 0.05)
    tear = noise(t, rng, 500, 3800) * (0.5 + 0.5 * np.sin(TAU * np.cumsum(70 + 160 * sweep) / RATE))
    x += 0.32 * tear * swell(t, 0.006, 0.075)
    return done(outdoors(press(x, 2.4), rng, 0.8, 0.2, 2400))


def shot(rng) -> np.ndarray:
    """A watch post: a small gun, far less than a cannon."""
    t = clock(0.5)
    x = 1.6 * shock(t, rng.uniform(0.0009, 0.0013)) + 0.42 * fire(t, rng, 0.085, 1.7)
    x += 0.7 * push(t, 320, 105, 0.02, 0.045)
    return done(outdoors(press(x, 1.9), rng, 0.45, 0.25, 2600))


def boom(rng) -> np.ndarray:
    """A shell that hits: a dull blow, earth and splinters."""
    t = clock(1.7)
    x = 1.7 * shock(t, rng.uniform(0.005, 0.007)) + 0.62 * fire(t, rng, rng.uniform(0.34, 0.42), 0.75)
    x += 1.4 * push(t, 115, 41, 0.06, 0.24)
    x = press(x, 2.5) + 0.2 * debris(t, rng, 0.12, 26, 260, 3600)
    return done(outdoors(x, rng, 1.5, 0.45, 1500))


def explosion(rng) -> np.ndarray:
    """Something big: two blasts close together, a long roar, a rain of parts."""
    t = clock(3.4)
    x = 2.2 * shock(t, 0.008) + 0.66 * fire(t, rng, 0.8)
    x += 1.7 * push(t, 105, 34, 0.09, 0.42)
    late = int(0.085 * RATE)
    second = 1.5 * shock(t, 0.006) + 0.6 * fire(t, rng, 0.55, 1.2)
    x[late:] += 0.8 * second[:-late]
    x = press(x, 3.0) + 0.24 * debris(t, rng, 0.3, 70, 300, 4200)
    return done(outdoors(x, rng, 3.0, 0.6, 1300))


def crash(rng) -> np.ndarray:
    """The ship ploughs into the ground: a blow, bending metal, torn earth."""
    t = clock(2.6)
    x = 1.9 * shock(t, 0.009) + 1.6 * push(t, 90, 36, 0.08, 0.3) + 0.45 * fire(t, rng, 0.4, 0.6)
    plough = noise(t, rng, 60, 700) * (1 + 0.6 * noise(t, rng, 5, 30)) * swell(t, 0.05, 0.6)
    x = press(x, 2.4) + 0.24 * plough
    for _ in range(16):  # plates that bend, buckle and let go
        at = rng.uniform(0.02, 1.2) ** 1.3
        u = np.maximum(t - at, 0)
        base = rng.uniform(170, 620)
        bend = 1 + rng.uniform(-0.12, 0.12) * np.exp(-u / 0.08)
        plate = sum(np.sin(TAU * base * r * bend * u) * np.exp(-u * (7 + 5 * k))
                    for k, r in enumerate([1.0, 1.51, 2.32, 3.17, 4.43]))
        x += 0.055 * plate * (t > at) * np.exp(-at)
    x += 0.24 * debris(t, rng, 0.15, 60, 400, 5000)
    return done(outdoors(x, rng, 2.2, 0.4, 1700))


def fall(rng) -> np.ndarray:
    """A house comes down: beams crack, walls slide, dust."""
    t = clock(1.5)
    x = 0.5 * fire(t, rng, 0.3, 0.5) + 0.9 * push(t, 100, 46, 0.05, 0.14)
    x = press(x, 1.8) * 0.8 + 0.7 * debris(t, rng, 0.0, 60, 180, 2600)
    return done(outdoors(x, rng, 1.1, 0.35, 1500))


def pod(rng) -> np.ndarray:
    """A capsule of the Rauscher bores itself into the ground."""
    t = clock(1.3)
    x = 1.5 * shock(t, 0.007) + 1.6 * push(t, 130, 44, 0.05, 0.18) + 0.45 * fire(t, rng, 0.24, 0.6)
    x = press(x, 2.2) + 0.2 * debris(t, rng, 0.08, 24, 200, 2400)
    return done(outdoors(x, rng, 1.1, 0.4, 1400))


def missile(rng) -> np.ndarray:
    """An engine lights up and pulls away."""
    t = clock(1.5)
    burn = noise(t, rng, 110, 900) + 0.6 * noise(t, rng, 700, 3200) * np.exp(-t / 0.35)
    burn *= 1 + 0.35 * noise(t, rng, 12, 60)
    x = 0.5 * burn * (1 - np.exp(-t / 0.05)) * np.exp(-t / 0.42) + 0.5 * fire(t, rng, 0.12)
    return done(outdoors(press(x, 1.6), rng, 1.0, 0.3))


def whoosh(rng) -> np.ndarray:
    """Bob's rocket goes by: near and bright in the middle, lower when it leaves."""
    t = clock(1.7)
    near = np.exp(-((t - 0.62) * 3.4) ** 2)
    away = 1 / (1 + np.exp(-(t - 0.62) * 9))
    x = noise(t, rng, 70, 420) * near + 0.55 * noise(t, rng, 400, 1700) * near**2 + 0.25 * noise(t, rng, 1500, 6000) * near**4
    x *= 1 + 0.25 * noise(t, rng, 15, 70)
    x += 0.5 * np.sin(TAU * np.cumsum(128 - 40 * away) / RATE) * near
    return done(outdoors(x, rng, 0.9, 0.25))


# Sound -> how it is made, and in how many takes.
ALL = {"cannon": (cannon, 3), "foe_shot": (foe_shot, 4), "shot": (shot, 4), "boom": (boom, 3), "explosion": (explosion, 2),
       "crash": (crash, 1), "fall": (fall, 2), "pod": (pod, 2), "missile": (missile, 2), "whoosh": (whoosh, 1)}


def main() -> None:
    args = sys.argv[1:]
    folder = None
    if "--wav" in args:
        folder = Path(args.pop(args.index("--wav") + 1))
        args.remove("--wav")
        folder.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(exist_ok=True)
    for name in args or ALL:
        make, takes = ALL[name]
        for take in range(takes):
            x = make(np.random.default_rng(sum(map(ord, name)) * 100 + take))
            with tempfile.TemporaryDirectory() as tmp:
                path = (folder or Path(tmp)) / f"{name}_{take}.wav"
                with wave.open(str(path), "wb") as f:
                    f.setparams((1, 2, RATE, len(x), "NONE", ""))
                    f.writeframes((x * 32767).astype("<i2").tobytes())
                if folder is None:
                    target = OUT / f"{name}_{take}.ogg"
                    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-c:a", "libvorbis", "-q:a", "2",
                                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                                    str(target)], check=True)
                    target.with_suffix(".ogg.import").write_text('[remap]\n\nimporter="keep"\n')
                    print(f"{target.name}: {len(x) / RATE:.1f} s, {target.stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
