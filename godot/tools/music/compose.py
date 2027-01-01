#!/usr/bin/env python3
"""Compose the music of Bob The Conqueror: seamless loops, and the score of
the opening film.

Everything here is original and generated from code (no samples, no
recordings): CC0, see godot/music/LICENSE.md. The .ogg files are committed, so
the game build never needs numpy or ffmpeg. godot/music/ has a .gdignore:
Godot never imports the tracks, so they stay out of conquest.pck and are
fetched only after the first tap (scenes/music.gd). The way notes are mixed
comes from PhysicsGame, whose music is made the same way.

    python3 godot/tools/music/compose.py            # all tracks
    python3 godot/tools/music/compose.py village    # one track

Needs numpy and ffmpeg with libvorbis. Output: godot/music/<id>.ogg
(mono, 32 kHz, Vorbis q1).
"""
from __future__ import annotations

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 32000
LOUDNESS = -17.0  # dB, mean power of a track
OUT = Path(__file__).resolve().parents[2] / "music"
NOTE_NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name: str) -> int:
    """'C4' -> 60, 'F#3' -> 54, 'Bb2' -> 46."""
    n = NOTE_NAMES[name[0]]
    rest = name[1:]
    while rest and rest[0] in "#b":
        n += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return n + 12 * (int(rest) + 1)


def hz(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


# ── Instruments: each returns a mono float array for one note ─────────────

def _env(n: int, attack: float, decay: float) -> np.ndarray:
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    return a * np.exp(-t / decay)


def pluck(f: float, dur: float, vel: float) -> np.ndarray:
    """A short, bright, rounded pluck (marimba-ish)."""
    n = int((dur + 0.5) * RATE)
    t = np.arange(n) / RATE
    tone = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t * 30)
    return tone * _env(n, 0.002, 0.16) * vel


def bell(f: float, dur: float, vel: float) -> np.ndarray:
    n = int((dur + 2.5) * RATE)
    t = np.arange(n) / RATE
    tone = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 2.5)
            + 0.2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 5))
    return tone * _env(n, 0.003, 1.1) * vel


def pad(f: float, dur: float, vel: float) -> np.ndarray:
    """Soft chord pad: detuned sines with a slow swell and release."""
    rel = 1.2
    n = int((dur + rel) * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    for det, amp in ((-0.06, 1.0), (0.0, 0.8), (0.07, 1.0), (12.0, 0.18)):
        ff = f * 2 ** (det / 12.0)
        tone += amp * np.sin(2 * np.pi * ff * t + det * 7.0)
    swell = np.clip(t / 0.9, 0.0, 1.0)
    release = np.clip((dur + rel - t) / rel, 0.0, 1.0)
    return tone * swell * release * vel * 0.35


def bass(f: float, dur: float, vel: float) -> np.ndarray:
    n = int((dur + 0.2) * RATE)
    t = np.arange(n) / RATE
    tone = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2 * t) + 0.12 * np.sin(2 * np.pi * f * 3 * t)
    body = np.clip(t / 0.01, 0.0, 1.0) * np.exp(-t / max(dur * 0.9, 0.08))
    release = np.clip((dur + 0.2 - t) / 0.2, 0.0, 1.0)
    return tone * body * release * vel


def kick(_f: float, _dur: float, vel: float) -> np.ndarray:
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    f = 45 + 90 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 11) * vel


def _noise(n: int, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).uniform(-1.0, 1.0, n)


def hat(_f: float, _dur: float, vel: float) -> np.ndarray:
    n = int(0.06 * RATE)
    noise = np.diff(_noise(n + 1, 7))  # first difference = crude high-pass
    return noise * np.exp(-np.arange(n) / RATE * 70) * vel * 0.5


def shaker(_f: float, _dur: float, vel: float) -> np.ndarray:
    n = int(0.09 * RATE)
    t = np.arange(n) / RATE
    noise = np.diff(_noise(n + 1, 11))
    return noise * np.clip(t / 0.02, 0, 1) * np.exp(-t * 45) * vel * 0.35


def lute(f: float, dur: float, vel: float) -> np.ndarray:
    """A plucked string: every overtone rings out faster than the one below."""
    n = int((dur + 1.4) * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    for k in range(1, 9):
        if f * k < RATE * 0.45:
            tone += np.sin(2 * np.pi * f * k * t * (1 + 0.0004 * k * k)) / k ** 1.15 * np.exp(-t * (1.6 + 1.1 * k))
    return tone * np.clip(t / 0.002, 0, 1) * np.clip((dur + 1.4 - t) / 0.2, 0, 1) * vel * 0.8


def flute(f: float, dur: float, vel: float) -> np.ndarray:
    """A wooden whistle with a little breath and a late vibrato."""
    rel = 0.12
    n = int((dur + rel) * RATE)
    t = np.arange(n) / RATE
    vib = 1 + 0.005 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.18) / 0.3, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * vib * (1 - 0.03 * np.exp(-t * 45))) / RATE
    tone = np.sin(phase) + 0.28 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    breath = np.convolve(_noise(n, 21), np.ones(5) / 5, mode="same") * (0.03 + 0.25 * np.exp(-t * 40))
    swell = np.clip(t / 0.045, 0, 1) * np.clip((dur + rel - t) / rel, 0, 1)
    return (tone + breath) * swell * vel * 0.6


def _bowed(f: float, dur: float, vel: float, attack: float, rel: float, bright: float) -> np.ndarray:
    n = int((dur + rel) * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    for cents in (-7, 0, 6):
        ff = f * 2 ** (cents / 1200)
        for k in range(1, 10):
            if ff * k < RATE * 0.4:
                tone += np.sin(2 * np.pi * ff * k * t + k * cents) / k ** bright
    return tone * np.clip(t / attack, 0, 1) * np.clip((dur + rel - t) / rel, 0, 1) * vel * 0.16


def strings(f: float, dur: float, vel: float) -> np.ndarray:
    return _bowed(f, dur, vel, 0.22, 0.5, 1.5)


def spicc(f: float, dur: float, vel: float) -> np.ndarray:
    """Short bowed notes, the motor of a fight."""
    note = _bowed(f, dur * 0.4, vel, 0.012, 0.14, 1.15)
    return note * np.exp(-np.arange(note.size) / RATE * 7)


def brass(f: float, dur: float, vel: float) -> np.ndarray:
    """A horn that opens up while it is blown."""
    rel = 0.18
    n = int((dur + rel) * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    for k in range(1, 11):
        if f * k < RATE * 0.4:
            open_up = np.clip(t / (0.035 + 0.014 * k), 0, 1)
            tone += np.sin(2 * np.pi * f * k * t) / k ** 1.05 * open_up
    return tone * np.clip((dur + rel - t) / rel, 0, 1) * np.exp(-t * 0.5) * vel * 0.36


def choir(f: float, dur: float, vel: float) -> np.ndarray:
    """Dark voices on "oo"."""
    rel = 0.9
    n = int((dur + rel) * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    for cents, wobble in ((-9, 4.6), (4, 5.1), (10, 5.7)):
        phase = 2 * np.pi * np.cumsum(f * 2 ** (cents / 1200) * (1 + 0.004 * np.sin(2 * np.pi * wobble * t))) / RATE
        tone += np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.16 * np.sin(3 * phase)
    return tone * np.clip(t / 0.6, 0, 1) * np.clip((dur + rel - t) / rel, 0, 1) * vel * 0.24


def timpani(f: float, _dur: float, vel: float) -> np.ndarray:
    n = int(1.1 * RATE)
    t = np.arange(n) / RATE
    bend = f * (1 + 0.18 * np.exp(-t * 28))
    tone = np.sin(2 * np.pi * np.cumsum(bend) / RATE) + 0.4 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t * 7)
    thud = np.convolve(_noise(n, 31), np.ones(12) / 12, mode="same") * np.exp(-t * 45) * 1.5
    return (tone * np.exp(-t * 4.2) + thud) * vel


def tom(_f: float, _dur: float, vel: float) -> np.ndarray:
    """A hand drum."""
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    f = 105 + 60 * np.exp(-t * 40)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 16) * vel


def crash(_f: float, _dur: float, vel: float) -> np.ndarray:
    n = int(2.4 * RATE)
    t = np.arange(n) / RATE
    return np.diff(_noise(n + 1, 41)) * np.exp(-t * 2.1) * vel * 0.35


INSTRUMENTS = {
    "pluck": pluck, "bell": bell, "pad": pad, "bass": bass, "kick": kick, "hat": hat, "shaker": shaker,
    "lute": lute, "flute": flute, "strings": strings, "spicc": spicc, "brass": brass, "choir": choir,
    "timpani": timpani, "tom": tom, "crash": crash,
}
DRUMS = ("kick", "hat", "shaker", "tom", "crash")


# ── Mixing helpers ────────────────────────────────────────────────────────

def render(events, length_s: float, sends: dict[str, float], reverb_s: float, delay=None) -> np.ndarray:
    """Mix (start_s, dur_s, midi, instrument, vel) events into a loop.

    Everything that rings past the end wraps round to the start, and the
    reverb is a circular convolution, so the loop has no seam.
    """
    n = int(round(length_s * RATE))
    dry = np.zeros(n)
    wet_in = np.zeros(n)
    echo_in = np.zeros(n)
    for start, dur, m, inst, vel in events:
        note = INSTRUMENTS[inst](hz(m) if m else 0.0, dur, vel)
        i0 = int(round(start * RATE)) % n
        idx = (i0 + np.arange(note.size)) % n
        np.add.at(dry, idx, note)
        np.add.at(wet_in, idx, note * sends.get(inst, 0.0))
        if delay and inst in delay["insts"]:
            np.add.at(echo_in, idx, note)
    out = dry
    if delay:
        # Feedback echo, circular: a few decaying taps.
        step = int(round(delay["time"] * RATE))
        for k in range(1, 6):
            out = out + np.roll(echo_in, step * k) * delay["feedback"] ** k
            wet_in = wet_in + np.roll(echo_in, step * k) * delay["feedback"] ** k * 0.5
    # Reverb: exponentially decaying noise impulse response, low-passed.
    ir_n = min(n, int(reverb_s * RATE))
    t = np.arange(ir_n) / RATE
    ir = _noise(ir_n, 5) * np.exp(-t * 6.9 / reverb_s)
    ir = np.convolve(ir, np.ones(6) / 6, mode="same")
    ir[: int(0.012 * RATE)] *= np.linspace(0, 1, int(0.012 * RATE))
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    wet = np.real(np.fft.ifft(np.fft.fft(wet_in) * np.fft.fft(ir, n)))
    out = out + wet * 0.55
    # Gentle low-pass to take the edge off, then normalise with headroom.
    out = np.real(np.fft.ifft(np.fft.fft(out) * _lowpass_response(n, 7000.0)))
    out = np.tanh(out / (np.max(np.abs(out)) + 1e-9) * 1.3) / np.tanh(1.3)
    return out * 0.6


def _lowpass_response(n: int, cutoff: float) -> np.ndarray:
    freqs = np.abs(np.fft.fftfreq(n, 1.0 / RATE))
    return 1.0 / np.sqrt(1.0 + (freqs / cutoff) ** 4)


def chord(names: str) -> list[int]:
    return [midi(x) for x in names.split()]


# ── The tracks ────────────────────────────────────────────────────────────
# A tune is written as "note:beats note:beats", "-" is a rest. The theme of
# the game (THEME) returns in the menu, the village and the opening film.

THEME = ("D5:1 A5:1.5 B5:.5 A5:1 F#5:1 G5:1.5 E5:.5 F#5:1 "
         "D5:1 G5:1.5 A5:.5 B5:1 A5:1 F#5:.5 E5:.5 D5:2")


def tune(text: str, inst: str, at: float, beat: float, vel: float, shift=0, legato=0.92) -> list:
    out = []
    for part in text.split():
        name, _, length = part.partition(":")
        beats = float(length or 1)
        if name != "-":
            out.append((at, beats * beat * legato, midi(name) + shift, inst, vel))
        at += beats * beat
    return out


def held(chords: list[str], bars: float, inst: str, at: float, beat: float, vel: float) -> list:
    out = []
    for i, names in enumerate(chords):
        for m in chord(names):
            out.append((at + i * bars * 4 * beat, bars * 4 * beat, m, inst, vel))
    return out


def picked(chords: list[str], pattern: list[int], inst: str, at: float, beat: float, vel: float) -> list:
    """Breaks one chord per bar into eighths."""
    out = []
    for i, names in enumerate(chords):
        notes = chord(names)
        for j, p in enumerate(pattern):
            if p >= 0:
                start = at + (i * 4 + j * 4 / len(pattern)) * beat
                accent = 1.0 if j % 4 == 0 else 0.72
                out.append((start, beat * 0.5, notes[p % len(notes)] + 12 * (p // len(notes)), inst, vel * accent))
    return out


D, G, A, BM = "D3 A3 D4 F#4", "G2 D3 G3 B3", "A2 E3 A3 C#4", "B2 F#3 B3 D4"
EM, FSM = "E3 B3 E4 G4", "F#2 C#3 F#3 A3"


def track_village():
    """A busy, sunny day: lute, whistle and hand drum. 104 bpm, D major, 24 bars."""
    beat = 60 / 104
    bar = 4 * beat
    part_a, part_b = [D, D, G, D, G, D, A, D], [BM, FSM, G, D, EM, BM, G, A]
    ev = []
    for k, chords in enumerate([part_a, part_b, part_a]):
        at = k * 8 * bar
        ev += picked(chords, [0, 2, 3, 2, 1, 3, 2, 3], "lute", at, beat, 0.34)
        for i, names in enumerate(chords):
            root = chord(names)[0]
            ev.append((at + i * bar, beat * 1.6, root, "bass", 0.42))
            ev.append((at + (i * 4 + 2.5) * beat, beat, root + 7, "bass", 0.26))
        for i in range(8):
            for b, v in ((0, 0.4), (1.5, 0.2), (2, 0.32), (3.5, 0.18)):
                ev.append((at + (i * 4 + b) * beat, 0, 0, "tom", v * (0.6 if k == 0 else 1.0)))
            for b in range(8):
                ev.append((at + (i * 4 + b / 2) * beat, 0, 0, "shaker", 0.2 if b % 2 else 0.32))
    ev += tune(THEME, "flute", 0, beat, 0.34)
    ev += tune("B4:1 G5:1.5 A5:.5 G5:1 F#5:1.5 E5:.5 D5:2 E5:1 F#5:.5 E5:.5 C#5:1 A4:1 D5:3 -:1",
               "flute", 4 * bar, beat, 0.34)
    ev += tune("B4:1.5 D5:.5 F#5:2 A5:1 F#5:1 C#5:2 G5:1.5 F#5:.5 E5:1 D5:1 F#5:3 -:1 "
               "E5:1 G5:1 B5:1.5 A5:.5 F#5:1 D5:1 B4:2 G4:1 B4:1 D5:1 G5:1 E5:3 -:1", "lute", 8 * bar, beat, 0.62)
    ev += held(["B3 D4 F#4", "A3 C#4 F#4", "B3 D4 G4", "A3 D4 F#4", "B3 E4 G4", "B3 D4 F#4", "B3 D4 G4", "A3 C#4 E4"],
               1, "strings", 8 * bar, beat, 0.24)
    ev += tune(THEME, "flute", 16 * bar, beat, 0.32) + tune(THEME, "pluck", 16 * bar, beat, 0.16, 12)
    ev += tune("G5:2 D5:2 F#5:2 D5:2 E5:1 D5:1 C#5:1 A4:1 D5:3 -:1", "flute", 20 * bar, beat, 0.3)
    ev += held(["F#3 A3 D4", "F#3 A3 D4", "G3 B3 D4", "F#3 A3 D4", "G3 B3 D4", "F#3 A3 D4", "E3 A3 C#4", "F#3 A3 D4"],
               1, "strings", 16 * bar, beat, 0.18)
    return ev, 24 * bar, {"flute": 0.35, "lute": 0.2, "strings": 0.4, "pluck": 0.4, "tom": 0.12}, 1.6


def track_menu():
    """Stars over a small planet: the theme, slow and wide. 72 bpm, 16 bars."""
    beat = 60 / 72
    bar = 4 * beat
    chords = [D, BM, G, A, D, FSM, G, A, BM, G, D, A, G, EM, A, D]
    ev = held(chords, 1, "strings", 0, beat, 0.2) + held(chords, 1, "pad", 0, beat, 0.26)
    ev += picked(chords, [0, 1, 2, 3, 5, 3, 2, 1], "lute", 0, beat, 0.24)
    ev += tune("D5:2 A5:2 F#5:3 D5:1 B4:2 D5:1 G5:1 E5:4", "flute", 0, beat, 0.26)
    ev += tune("D5:1 A5:1.5 B5:.5 A5:1 F#5:1 C#5:3 D5:1 G5:1.5 F#5:.5 E5:1 C#5:4", "flute", 4 * bar, beat, 0.26)
    ev += tune("F#5:1.5 E5:.5 D5:2 B4:1.5 D5:.5 G5:2 F#5:2 A5:2 E5:4", "brass", 8 * bar, beat, 0.2, -12)
    ev += tune("B5:1.5 A5:.5 G5:2 G5:1.5 F#5:.5 E5:2 C#5:1 E5:1 A5:1.5 G5:.5 F#5:4", "flute", 12 * bar, beat, 0.26)
    for i, name in enumerate(["F#6", "D6", "B5", "E6", "A6", "C#6", "D6", "E6"]):
        ev.append((i * 2 * bar + 3 * beat, 1, midi(name), "bell", 0.09))
    return ev, 16 * bar, {"flute": 0.6, "strings": 0.5, "lute": 0.4, "bell": 0.9, "brass": 0.6, "pad": 0.4}, 3.0


def track_moon():
    """Snow under the northern lights: bells, slow strings and a far flute. 76 bpm, B minor, 24 bars."""
    beat = 60 / 76
    bar = 4 * beat
    part_a, part_b = [BM, G, D, A, BM, G, EM, FSM], [G, D, A, BM, G, D, EM, A]
    ev = []
    for k, chords in enumerate([part_a, part_b, part_a]):
        at = k * 8 * bar
        ev += held(chords, 1, "strings", at, beat, 0.2) + held(chords, 1, "pad", at, beat, 0.24)
        ev += picked(chords, [0, 2, 3, 2, 1, 2, 3, 2], "pluck", at, beat, 0.2 if k != 1 else 0.26)
        for i, names in enumerate(chords):
            ev.append((at + i * bar, beat * 3, chord(names)[0], "bass", 0.3))
            for b, v in ((0, 0.14), (2.5, 0.08)):  # steps in the snow
                ev.append((at + (i * 4 + b) * beat, 0, 0, "tom", v))
            for b in range(4):
                ev.append((at + (i * 4 + b) * beat, 0, 0, "shaker", 0.1 if b % 2 else 0.16))
    first = "F#5:3 B5:1 G5:2 D5:2 A5:3 F#5:1 E5:4 F#5:2 D5:1 B4:1 B4:2 D5:1 G5:1 G5:2 F#5:1 E5:1 C#5:4"
    ev += tune(first, "flute", 0, beat, 0.26)
    ev += tune("G5:2 B5:2 A5:2 F#5:2 E5:1.5 F#5:.5 A5:2 B5:3 -:1 G5:2 B5:1 D6:1 A5:2 F#5:1 D5:1 E5:2 G5:2 E5:3 -:1",
               "choir", 8 * bar, beat, 0.18)
    ev += tune(first, "flute", 16 * bar, beat, 0.24) + tune(first, "bell", 16 * bar, beat, 0.07, 12)
    for i, name in enumerate(["B5", "D6", "F#6", "E6", "D6", "B5", "G6", "C#6", "B5", "A5", "E6", "F#6"]):
        ev.append((i * 2 * bar + 2.5 * beat, 1, midi(name), "bell", 0.1))
    return ev, 24 * bar, {"flute": 0.65, "strings": 0.5, "pluck": 0.55, "bell": 0.9, "choir": 0.6, "pad": 0.4,
                          "tom": 0.2}, 3.2


def track_battle():
    """The Rauscher are here: low strings that run, drums and horns. 132 bpm, D minor, 20 bars."""
    beat = 60 / 132
    bar = 4 * beat
    roots = ["D2", "D2", "Bb1", "C2", "D2", "F2", "G1", "A1", "D2", "D2",
             "Bb1", "C2", "G1", "Bb1", "A1", "A1", "Bb1", "C2", "D2", "A1"]
    ev = []
    for i, root in enumerate(roots):
        m = midi(root)
        for j, step in enumerate([0, 0, 12, 0, 0, 7, 0, 12]):
            v = 0.55 if j in (0, 3, 6) else 0.36
            ev.append(((i * 4 + j / 2) * beat, beat / 2, m + 12 + step, "spicc", v))
            ev.append(((i * 4 + j / 2) * beat, beat / 2, m + 24 + step, "spicc", v * 0.6))
        for b, v in ((0, 0.6), (1.5, 0.42), (3, 0.5)):
            ev.append(((i * 4 + b) * beat, 0, m + 12, "timpani", v * 0.8))
        for b in range(8):
            ev.append(((i * 4 + b / 2) * beat, 0, 0, "tom", 0.34 if b in (2, 5, 6) else 0.14))
            ev.append(((i * 4 + b / 2) * beat, 0, 0, "hat", 0.2 if b % 2 else 0.1))
    horns = ("D4:3 F4:1 E4:2 D4:2 F4:3 G4:1 E4:4 A4:3 F4:1 A4:2 C5:2 Bb4:2 A4:2 A4:4 ")
    ev += tune(horns, "brass", 0, beat, 0.42) + tune(horns, "brass", 0, beat, 0.2, -12)
    ev += tune("A4:1 D5:2 E5:1 F5:2 E5:1 D5:1 D5:3 F5:1 E5:2 C5:2 Bb4:2 D5:2 F5:3 D5:1 C#5:4 E5:4",
               "strings", 8 * bar, beat, 0.4)
    ev += tune("D5:3 F5:1 E5:3 G5:1 F5:2 D5:2 C#5:2 A4:2", "brass", 16 * bar, beat, 0.36, -12)
    ev += [(0, 0, 0, "crash", 0.5), (8 * bar, 0, 0, "crash", 0.4), (16 * bar, 0, 0, "crash", 0.45)]
    return ev, 20 * bar, {"brass": 0.35, "strings": 0.4, "timpani": 0.2, "spicc": 0.15, "crash": 0.3}, 1.8


def track_foe():
    """On the Rauscher's planet: dark voices, a slow pulse, a bell out of tune. 84 bpm, D phrygian, 14 bars."""
    beat = 60 / 84
    bar = 4 * beat
    chords = ["D3 A3 D4", "D3 A3 Eb4", "C3 G3 Eb4", "D3 A3 D4", "Bb2 F3 D4", "C3 G3 C4", "Eb3 Bb3 Eb4",
              "D3 A3 D4", "D3 A3 F4", "G2 D3 Bb3", "Eb3 Bb3 G4", "C3 G3 Eb4", "A2 Eb3 C4", "D3 A3 D4"]
    ev = held(chords, 1, "choir", 0, beat, 0.4)
    for i, names in enumerate(chords):
        root = chord(names)[0] - 12
        for b, v in ((0, 0.7), (0.5, 0.3), (2, 0.5), (3.5, 0.3)):
            ev.append(((i * 4 + b) * beat, 0, root + 12, "timpani", v * 0.6))
        for j in range(16):
            v = 0.4 if j % 8 == 0 else (0.26 if j % 4 == 3 else 0.13)
            ev.append(((i * 4 + j / 4) * beat, beat / 4, root + 12 + (12 if j % 8 == 3 else 0), "spicc", v))
    ev += tune("-:2 D5:1 Eb5:1 D5:4 -:2 C5:1 Bb4:1 A4:4 -:1 F5:1 Eb5:1 D5:1 C5:4 Eb5:2 D5:2 A4:4 "
               "-:2 F5:1 G5:1 Bb4:4 G5:2 F5:2 Eb5:4 C5:2 Eb5:2 D5:4", "strings", 0, beat, 0.34, -12)
    for at, name in ((3, "D6"), (15, "Eb6"), (27, "A5"), (39, "Bb5"), (47, "D6")):
        ev.append((at * beat, 1, midi(name), "bell", 0.14))
    return ev, 14 * bar, {"choir": 0.6, "strings": 0.6, "bell": 1.0, "timpani": 0.35, "spicc": 0.25}, 3.2


def track_opening():
    """The film of scenes/opening.gd, 34 s, on its seconds: a lazy trip (0),
    the alarm (5.7), the dark planet (7), the chase (9.6) with bangs at 10.6,
    11.5, 13.0 and 13.9, the last hit (15.6), the fall, the ground (22.3), the
    wreck stops (23.6), Bob climbs out (26.4), the title (27.4)."""
    ev = []
    low = midi("D2")
    b = 0.45
    ev += tune("-:1 D5:1 A5:1.5 B5:.5 A5:1 F#5:1 G5:1.5 E5:.5 F#5:1 D5:1 A4:1 B4:.5", "flute", 0, b, 0.42, 0, 0.8)
    ev += picked([D, D, "G2 D3 G3 B3"], [0, 2, 1, 3, 0, 2, 1, 3], "lute", 0, b, 0.5)
    ev += [(5.7, 0, low, "timpani", 1.0)] + [(5.7, 1.2, midi(n), "strings", 0.6) for n in ("D4", "Eb4")]
    # The dark planet: a low drone and horns that climb.
    for name in ("D2", "D3", "A3", "Eb4"):
        ev += [(6.8, 3.0, midi(name), "choir", 0.6), (6.8, 3.0, midi(name), "strings", 0.42)]
    for at, long, name in ((7.0, 0.8, "D3"), (7.8, 0.8, "Eb3"), (8.6, 1.0, "Ab3")):
        ev += [(at, long, midi(name), "brass", 0.7), (at, long, midi(name) - 12, "brass", 0.5)]
    for i in range(12):
        ev.append((7.0 + i * 0.217, 0, low + (1 if i > 6 else 0), "timpani", 0.3 + 0.05 * i))
    # The chase: 150 beats a minute, strings that run and horns in between.
    run = [0, 0, 3, 0, 5, 0, 6, 5, 0, 0, 3, 0, 7, 6, 5, 3]
    for i in range(60):
        t = 9.6 + i * 0.1
        up = 0 if t < 11.5 else (1 if t < 13.0 else 3)
        loud = 0.62 if i % 4 == 0 else 0.42
        ev += [(t, 0.1, low + 12 + up + run[i % 16], "spicc", loud), (t, 0.1, low + 24 + up + run[i % 16], "spicc", loud * 0.7)]
        ev.append((t, 0, 0, "hat", 0.2 if i % 2 else 0.12))
        if i % 8 in (0, 3, 6):
            ev.append((t, 0, low + up, "timpani", 0.75))
        if i % 4 == 2:
            ev.append((t, 0, 0, "tom", 0.4))
    ev += tune("D4:2 F4:1 E4:1 D4:2 Ab4:2", "brass", 9.6, 0.3, 0.6)
    ev += tune("Eb4:2 Gb4:1 F4:1 A4:2", "brass", 12.0, 0.3, 0.6) + tune("F4:1 Ab4:1 B4:3", "brass", 14.0, 0.3, 0.68)
    for at in (10.6, 11.5, 13.0, 13.9):
        ev += [(at, 0, low, "timpani", 1.2), (at, 0, 0, "crash", 0.45)]
    ev += [(15.6, 0, 0, "crash", 1.2), (15.6, 0, low, "timpani", 1.5), (15.6, 1.0, low, "brass", 0.8),
           (15.6, 1.4, midi("Ab2"), "brass", 0.6)]
    # The fall: a breath, then strings race on until the ground is there.
    ev += [(16.0, 2.4, midi(n), "strings", 0.4) for n in ("D4", "Ab4", "D5")]
    t, i = 17.4, 0
    run = [0, 3, 7, 12, 10, 7, 3, 2]
    while t < 22.2:
        k = (t - 17.4) / 4.8
        base = midi("D4") + int(k * 7)
        ev += [(t, 0.13, base + run[i % 8], "spicc", 0.5 + 0.4 * k), (t, 0.13, base - 12 + run[i % 8], "spicc", 0.5)]
        if i % 4 == 0:
            ev.append((t, 0, low + int(k * 7), "timpani", 0.5 + 0.5 * k))
        t += 0.14 - 0.045 * k
        i += 1
    ev += tune("D4:1 F4:1 A4:1 Bb4:1 C#5:1.1", "brass", 17.6, 0.9, 0.62)
    ev += [(20.8, 1.4, midi(n), "strings", 0.6) for n in ("A3", "C#4", "G4", "Bb4")]
    for at, v in ((22.3, 1.4), (23.55, 1.1)):
        ev += [(at, 0, 0, "crash", v * 0.9), (at, 0, low, "timpani", v), (at, 0, 0, "kick", v)]
    ev += [(22.3 + 0.13 * i, 0, low, "timpani", 0.9 - 0.07 * i) for i in range(1, 9)]
    # Silence, then somebody tiptoes.
    ev += tune("D4:1 -:1 F#4:1 -:1 A4:1 F#4:1 D4:1", "pluck", 25.0, 0.18, 0.5, 0, 0.5)
    ev.append((26.4, 0.3, midi("D6"), "pluck", 0.6))
    # The title: the theme, as big as it gets.
    b = 0.3
    ev += tune("D4:1 A4:1.5 B4:.5 A4:1 F#4:1 G4:1 A4:1 D5:6", "brass", 27.4, b, 0.62)
    ev += tune("D5:1 A5:1.5 B5:.5 A5:1 F#5:1 G5:1 A5:1 D6:6", "flute", 27.4, b, 0.3)
    for at, names, long in ((27.4, D, 1.2), (28.6, G, 0.6), (29.2, A, 0.3), (29.5, D, 1.9)):
        for m in chord(names):
            ev += [(at, long, m, "strings", 0.5), (at, long, m, "lute", 0.45)]
        ev.append((at, 0, chord(names)[0] - 12, "timpani", 0.9))
    ev += [(27.4, 0, 0, "crash", 0.8), (29.5, 0, 0, "crash", 0.7)]
    return ev, 34.0, {"flute": 0.5, "brass": 0.45, "strings": 0.5, "choir": 0.6, "timpani": 0.3, "lute": 0.3,
                      "pluck": 0.4, "crash": 0.35, "spicc": 0.15}, 2.2


TRACKS = {"opening": track_opening, "menu": track_menu, "village": track_village, "battle": track_battle,
          "foe": track_foe, "moon": track_moon}


def write(name: str) -> None:
    events, seconds, sends, reverb = TRACKS[name]()
    if name != "opening":  # a loop comes round; the film must not
        audio = render(events, seconds, sends, reverb)
    else:
        audio = render(events, seconds + 4.0, sends, reverb)[: int(seconds * RATE)]
        audio[-RATE:] *= np.linspace(1, 0, RATE)
    # Every track equally loud; the few peaks above that are rounded off.
    audio = np.tanh(audio * 10 ** (LOUDNESS / 20) / np.sqrt(np.mean(audio ** 2))) * 0.95
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "a.wav"
        with wave.open(str(path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((np.clip(audio, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-c:a", "libvorbis", "-q:a", "1",
                        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        str(OUT / f"{name}.ogg")], check=True)
    loud = 20 * np.log10(np.sqrt(np.mean(audio ** 2)) + 1e-9)
    print(f"{name}: {seconds:.1f} s, {(OUT / f'{name}.ogg').stat().st_size // 1024} KB, {loud:.1f} dB")


if __name__ == "__main__":
    for track in sys.argv[1:] or TRACKS:
        write(track)
