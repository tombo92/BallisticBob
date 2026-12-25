#!/usr/bin/env python3
"""Paints the surfaces of the world (godot/world/grain/*.png) from numbers.

    python3 godot/tools/textures/make.py [out_dir]

Needs numpy and Pillow. Every picture is a tile that repeats without a seam,
drawn by this script alone: no photos, no foreign files. Light means high:
Grain (world/grain.gd) makes the bumps out of the brightness.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parents[2] / "world" / "grain"
SMALL, LARGE = 128, 256


def noise(n, cells, seed, stretch=1):
    """Smooth noise 0..1 that repeats; `stretch` makes it long along x."""
    rng = np.random.default_rng(seed)
    cx, cy = max(1, cells // stretch), cells
    grid = rng.random((cy, cx))
    y, x = np.mgrid[0:n, 0:n]
    fx, fy = x * cx / n, y * cy / n
    ix, iy = fx.astype(int), fy.astype(int)
    fx, fy = fx - ix, fy - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = grid[iy % cy, ix % cx] * (1 - fx) + grid[iy % cy, (ix + 1) % cx] * fx
    b = grid[(iy + 1) % cy, ix % cx] * (1 - fx) + grid[(iy + 1) % cy, (ix + 1) % cx] * fx
    return a * (1 - fy) + b * fy


def cloud(n, cells, seed, octaves=4, stretch=1):
    out, total = np.zeros((n, n)), 0.0
    for i in range(octaves):
        out += noise(n, cells * 2**i, seed + i, stretch) / 2**i
        total += 1 / 2**i
    return out / total


def cells(n, count, seed, squash=1.0):
    """Distance to the nearest and second nearest of `count` points, and which."""
    rng = np.random.default_rng(seed)
    side = int(round(count**0.5))
    spots = np.array([((i + rng.random() * 0.8 + 0.1) / side, (j + rng.random() * 0.8 + 0.1) / side)
                      for i in range(side) for j in range(side)])
    y, x = np.mgrid[0:n, 0:n] / n
    dist = []
    for sx, sy in spots:
        dx, dy = np.abs(x - sx), np.abs(y - sy)
        dist.append(np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy) * squash))
    dist = np.array(dist)
    order = np.sort(dist, axis=0)
    return order[0] * side, order[1] * side, dist.argmin(axis=0)


def step(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def grey(v):
    return np.repeat(np.clip(v, 0, 1)[..., None], 3, axis=2)


def mix(a, b, k):
    return np.asarray(a) * (1 - k[..., None]) + np.asarray(b) * k[..., None]


# Surfaces of what is built: they multiply the paint, so they are grey around 0.62.

def wood(n=SMALL):
    bend = cloud(n, 2, 3, 2) * 0.5
    y = np.mgrid[0:n, 0:n][0] / n
    rings = 0.5 + 0.5 * np.sin((y * 5 + bend + 0.15 * cloud(n, 16, 9, 2, 8)) * 2 * np.pi)
    v = 0.6 + 0.1 * (rings - 0.5) + 0.24 * (cloud(n, 32, 5, 2, 16) - 0.5)
    for i in range(3):  # joints between the boards
        edge = np.abs((y - (i + 0.5) / 3 + 0.5) % 1 - 0.5)
        v -= 0.26 * (1 - step(0.006, 0.02, edge))
        v += (0.05 * (i - 1)) * ((y * 3 - 0.5) % 3 // 1 == i)
    f1, _, _ = cells(n, 4, 12, 1.8)
    v -= 0.2 * (1 - step(0.05, 0.12, f1))
    return grey(v)


def tiles(n=SMALL):
    """Curved roof tiles side by side, the joints across the ridge."""
    y, x = np.mgrid[0:n, 0:n] / n
    k = (x * 4) % 1
    v = 0.4 + 0.3 * np.sin(k * np.pi) ** 0.7
    rng = np.random.default_rng(4)
    v += (rng.random(4)[(x * 4).astype(int)] - 0.5) * 0.13
    v += 0.2 * (cloud(n, 8, 2) - 0.5)
    v -= 0.12 * step(0.62, 0.78, cloud(n, 5, 21, 3))
    return grey(v)


def masonry(n=SMALL):
    y, x = np.mgrid[0:n, 0:n] / n
    wob = (cloud(n, 6, 31, 2) - 0.5) * 0.05
    rows = 4
    row = np.floor((y + wob) * rows).astype(int) % rows
    fy = ((y + wob) * rows) % 1
    rng = np.random.default_rng(8)
    v = np.zeros((n, n))
    for r in range(rows):
        cuts = np.sort((np.arange(3) + rng.random(3) * 0.45 + 0.5 * (r % 2)) / 3 % 1)
        sx = (x + wob) % 1
        d = np.min([np.abs((sx - c + 0.5) % 1 - 0.5) for c in cuts], axis=0)
        which = np.sum([sx > c for c in cuts], axis=0) % 3
        body = step(0.012, 0.045, d) * step(0.04, 0.17, np.minimum(fy, 1 - fy))
        v = np.where(row == r, body * (0.6 + 0.2 * rng.random(3)[which]) + (1 - body) * 0.34, v)
    return grey(v + 0.24 * (cloud(n, 10, 77) - 0.5))


def plaster(n=SMALL):
    v = 0.63 + 0.16 * (cloud(n, 4, 41) - 0.5) + 0.16 * (cloud(n, 24, 43, 2) - 0.5)
    ridge = np.abs(cloud(n, 3, 47, 3) - 0.5)
    return grey(v - 0.13 * (1 - step(0.004, 0.018, ridge)) * step(0.5, 0.6, cloud(n, 2, 48, 2)))


def metal(n=SMALL):
    y, x = np.mgrid[0:n, 0:n] / n
    v = 0.63 + 0.1 * (cloud(n, 48, 51, 2, 24) - 0.5) + 0.12 * (cloud(n, 3, 55) - 0.5)
    edge = np.minimum(np.abs((x * 2 + 0.5) % 1 - 0.5) / 2, np.abs((y * 2 + 0.5) % 1 - 0.5) / 2)
    v -= 0.2 * (1 - step(0.004, 0.016, edge))
    bx, by = np.abs((x * 8) % 1 - 0.5), np.abs((y * 2 + 0.12) % 1 - 0.24)
    v += 0.2 * (1 - step(0.09, 0.19, np.hypot(bx, by * 4)))
    v -= 0.1 * step(0.63, 0.75, cloud(n, 6, 58, 4))
    return grey(v)


def cloth(n=SMALL):
    y, x = np.mgrid[0:n, 0:n] / n
    a, b = np.sin(x * 2 * np.pi * 20), np.sin(y * 2 * np.pi * 20)
    v = 0.6 + 0.07 * np.where((np.floor(x * 20) + np.floor(y * 20)) % 2 == 0, np.abs(a), np.abs(b))
    return grey(v + 0.12 * (cloud(n, 3, 61, 3) - 0.5))


def bark(n=SMALL):
    x = np.mgrid[0:n, 0:n][1] / n
    bend = cloud(n, 3, 71, 3)
    fold = np.abs(np.sin((x * 5 + 1.3 * bend) * np.pi))
    v = 0.26 + 0.42 * step(0.05, 0.7, fold) + 0.3 * (cloud(n, 20, 73, 3) - 0.5)
    return grey(v)


def ridges(n, count, seed, sharp=0.1):
    """Mountain-like noise: bright crests, dark folds, no closed loops."""
    out, total, keep = np.zeros((n, n)), 0.0, 1.0
    for i in range(5):
        fold = 1 - np.abs(2 * noise(n, count * 2**i, seed + i) - 1)
        out += fold**2 * keep / 2**i
        keep = np.clip(fold * 1.6, 0, 1)
        total += 1 / 2**i
    return out / total


def rock(n=SMALL):
    v = 0.36 + 0.62 * ridges(n, 3, 81) + 0.18 * (cloud(n, 24, 86, 2) - 0.5)
    return grey(v)


def straw(n=SMALL):
    v = 0.36 + 0.5 * cloud(n, 40, 91, 2, 1).T * 0.3
    x = np.arange(n)
    for i, seed in enumerate((93, 95, 97)):
        rng = np.random.default_rng(seed)
        for _ in range(90):
            at, top, long = rng.integers(n), rng.integers(n), rng.integers(n // 5, n // 2)
            lean = rng.normal(0, 0.07)
            for k in range(long):
                v[(top + k) % n, int(at + lean * k) % n] = 0.42 + 0.12 * i + 0.22 * rng.random() * 0.5 + 0.12 * (1 - k / long)
    return grey(v)


# The ground: full colours, the terrain's own paint only tints them.

def grass(n=LARGE):
    rng = np.random.default_rng(101)
    base = mix((0.27, 0.36, 0.12), (0.38, 0.47, 0.17), cloud(n, 6, 103))
    big = Image.new("RGB", (n * 3, n * 3))
    big.paste(Image.fromarray((np.tile(base, (3, 3, 1)) * 255).astype(np.uint8)))
    draw = ImageDraw.Draw(big)
    for i in range(3600):
        x, y = rng.random(2) * n
        lean, long = rng.normal(0, 0.9), 7 + rng.random() * 11
        k = i / 3600
        c = np.array((0.22, 0.34, 0.09)) * (1 - k) + np.array((0.62, 0.72, 0.3)) * k
        c = tuple(int(255 * min(1, v * (0.85 + 0.3 * rng.random()))) for v in c)
        for ox in range(3):
            for oy in range(3):
                a = (x + ox * n, y + oy * n)
                b = (a[0] + np.sin(lean) * long, a[1] - np.cos(lean) * long)
                draw.line([a, b], fill=c, width=2 if rng.random() < 0.3 else 1)
    return np.asarray(big.crop((n, n, 2 * n, 2 * n)), float) / 255


def scatter(base, count, seed, tones, long, wide):
    """Leaves strewn over a picture that repeats."""
    n = len(base)
    rng = np.random.default_rng(seed)
    big = Image.fromarray((np.tile(np.clip(base, 0, 1), (3, 3, 1)) * 255).astype(np.uint8))
    draw = ImageDraw.Draw(big)
    for i in range(count):
        at, turn, size = rng.random(2) * n, rng.random() * 2 * np.pi, long * (0.6 + 0.6 * rng.random())
        tone = np.array(tones[rng.integers(len(tones))]) * (0.5 + 0.45 * i / count + 0.2 * rng.random())
        col, dark = (tuple(int(255 * min(1, c)) for c in tone * k) for k in (1, 0.45))
        to = at + np.array([np.cos(turn), np.sin(turn)]) * size
        for ox in range(3):
            for oy in range(3):
                off = np.array([ox, oy]) * n
                draw.polygon(leaf_shape(at + off + 1, to + off + 1, wide), fill=dark)
                draw.polygon(leaf_shape(at + off, to + off, wide), fill=col)
    return np.asarray(big.crop((n, n, 2 * n, 2 * n)), float) / 255


def forest(n=LARGE):
    base = mix((0.2, 0.17, 0.09), (0.26, 0.27, 0.11), cloud(n, 6, 112)) * (0.7 + 0.6 * cloud(n, 40, 117, 2))[..., None]
    moss = step(0.4, 0.62, cloud(n, 4, 113, 3))
    base = mix(base, grass(n) * 0.72, moss)
    tones = [(0.5, 0.34, 0.16), (0.42, 0.4, 0.17), (0.36, 0.42, 0.17), (0.3, 0.36, 0.14), (0.58, 0.42, 0.2)]
    strewn = scatter(base, 620, 119, tones, 15, 3.2)
    return mix(strewn, base, 0.7 * moss)


def cliff(n=LARGE):
    v = 0.5 + 0.22 * ridges(n, 12, 121) + 0.22 * (cloud(n, 30, 125, 3) - 0.5)
    for seed in (122, 126):  # torn cracks, never closed
        fold = np.abs(cloud(n, 3, seed, 5) - 0.5)
        v -= 0.2 * (1 - step(0.0, 0.016, fold)) * step(0.4, 0.6, cloud(n, 4, seed + 1, 2))
    out = mix((0.94, 0.88, 0.9), (1.08, 0.99, 0.86), cloud(n, 3, 127, 2)) * v[..., None]
    return mix(out, grass(n) * 0.8, 0.55 * step(0.56, 0.78, cloud(n, 7, 129, 5)))


def snow(n=LARGE):
    drift = cloud(n, 2, 135, 3)
    v = 0.8 + 0.2 * (drift - 0.5) + 0.05 * np.sin((np.mgrid[0:n, 0:n][0] / n * 4 + 2.6 * drift) * 2 * np.pi)
    v += 0.07 * (cloud(n, 50, 133, 2) - 0.5)
    v += 0.1 * (np.random.default_rng(137).random((n, n)) > 0.994)
    return mix((0.78, 0.88, 1.03), (1.05, 1.04, 1.02), step(0.76, 0.96, v)) * v[..., None]


def earth(n=LARGE):
    v = 0.62 + 0.34 * (cloud(n, 5, 141, 5) - 0.5)
    out = mix((0.72, 0.54, 0.36), (1.06, 0.86, 0.6), cloud(n, 4, 143)) * v[..., None]
    f1, f2, which = cells(n, 484, 145)
    rng = np.random.default_rng(9)
    size, tone = rng.random(484)[which], rng.random(484)[which]
    f1 = f1 + 0.5 * (cloud(n, 40, 147, 2) - 0.5)
    stone = 1 - step(0.34 * size, 0.34 * size + 0.06, f1 + 0.08)
    stone *= size > 0.72
    ring = (1 - step(0.34 * size + 0.02, 0.34 * size + 0.2, f1 + 0.08)) * (size > 0.72)
    out *= (1 - 0.35 * ring * (1 - stone))[..., None]
    return mix(out, mix((0.55, 0.5, 0.45), (0.8, 0.76, 0.7), tone), stone * 0.75)


def sheet(n, paint):
    """One picture with holes, drawn four times as large."""
    big = 4 * n
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    paint(ImageDraw.Draw(img), big)
    out = img.resize((n, n), Image.LANCZOS)
    # Colour flows under the edge, or far leaves would get a black rim.
    solid = out
    for r in (1, 2, 4, 8):
        soft = out.filter(ImageFilter.GaussianBlur(r))
        solid = Image.alpha_composite(solid.convert("RGBA"), Image.new("RGBA", (n, n), (0, 0, 0, 0)))
        a = np.asarray(soft, float)
        k = np.asarray(solid, float)
        fill = a[..., :3] / np.maximum(a[..., 3:] / 255, 0.004)
        hole = k[..., 3:] < 8
        k[..., :3] = np.where(hole & (a[..., 3:] > 1), np.clip(fill * (a[..., 3:] / 255) ** 0, 0, 255), k[..., :3])
        solid = Image.fromarray(k.astype(np.uint8), "RGBA")
    pix = np.asarray(solid).copy()
    mean = np.asarray(out, float)
    mean = (mean[..., :3] * mean[..., 3:]).sum((0, 1)) / mean[..., 3].sum()
    pix[(pix[..., :3].sum(-1) == 0) & (pix[..., 3] < 8), :3] = mean
    pix[..., 3] = np.asarray(out)[..., 3]
    return Image.fromarray(pix, "RGBA")


def leaf_shape(at, to, wide):
    at, to = np.array(at, float), np.array(to, float)
    along = to - at
    side = np.array([-along[1], along[0]]) / max(np.hypot(*along), 1e-6) * wide
    pts = [at + along * k + side * np.sin(np.pi * k**0.8) for k in np.linspace(0, 1, 9)]
    pts += [at + along * k - side * np.sin(np.pi * k**0.8) for k in np.linspace(1, 0, 9)]
    return [tuple(p) for p in pts]


def shade(low, high, k):
    return tuple(int(255 * np.clip(a + (b - a) * k, 0, 1)) for a, b in zip(low, high)) + (255,)


def fir(draw, n):
    """A branch of a fir: the twig runs up the picture, needles at both sides."""
    rng = np.random.default_rng(201)
    twigs = [((0.5, 1.0), (0.5, 0.07))]
    for i in range(6):
        k = i / 6
        for side in (-1, 1):
            foot = (0.5, 0.93 - 0.72 * k)
            far = 0.41 * (1 - k) ** 0.7 + 0.06
            twigs.append((foot, (0.5 + side * far, foot[1] - 0.24 * (1 - k) - 0.05 - 0.03 * rng.random())))
    for a, b in twigs:
        a, b = np.array(a) * n, np.array(b) * n
        draw.line([tuple(a), tuple(b)], fill=shade((0.42, 0.34, 0.26), (0.42, 0.34, 0.26), 0), width=n // 60)
    for depth in range(2):
        for a, b in twigs[::-1]:
            a, b = np.array(a) * n, np.array(b) * n
            far = np.hypot(*(b - a))
            along = (b - a) / far
            across = np.array([-along[1], along[0]])
            for t in np.arange(0, far * 1.02, n * 0.02):
                p = a + along * t
                for side in (-1, 1):
                    long = n * (0.062 + 0.02 * rng.random()) * (1 - 0.45 * t / far)
                    tip = p + (across * side * 0.75 + along * (0.75 + 0.3 * rng.random())) * long
                    tone = 0.12 + 0.42 * depth + 0.42 * rng.random() * (0.4 + 0.6 * t / far)
                    draw.line([tuple(p), tuple(tip)], fill=shade((0.2, 0.26, 0.2), (1.0, 1.0, 0.86), tone),
                              width=max(1, int(n * 0.013)))


def leaves(draw, n):
    """A bunch of leaves of a broad tree or a bush."""
    rng = np.random.default_rng(211)
    for i in range(190):
        k = i / 190
        r, a = (1 - k * 0.3) * 0.4 * rng.random() ** 0.55, rng.random() * 2 * np.pi
        at = np.array([0.5 + np.cos(a) * r, 0.5 + np.sin(a) * r])
        turn = a + rng.normal(0, 1.1)
        at = at - np.array([np.cos(turn), np.sin(turn)]) * 0.05
        long = 0.1 + 0.05 * rng.random()
        to = at + np.array([np.cos(turn), np.sin(turn)]) * long
        tone = 0.1 + 0.62 * k + 0.2 * rng.random()
        draw.polygon(leaf_shape(at * n, to * n, n * 0.03), fill=shade((0.24, 0.3, 0.24), (1.0, 1.0, 0.86), tone))
        draw.line([tuple(at * n), tuple((at * 0.15 + to * 0.85) * n)],
                  fill=shade((0.24, 0.3, 0.24), (1.0, 1.0, 0.86), tone + 0.14), width=max(1, n // 200))


def blades(draw, n):
    """A tuft of grass standing on the lower edge."""
    rng = np.random.default_rng(221)
    for i in range(58):
        k = i / 58
        foot = 0.5 + rng.normal(0, 0.14)
        high = (0.5 + 0.48 * rng.random()) * (1 - 0.35 * k)
        lean = (foot - 0.5) * 1.3 + rng.normal(0, 0.12)
        wide = 0.016 + 0.01 * rng.random()
        pts = []
        for side in (-1, 1):
            row = []
            for t in np.linspace(0, 1, 9):
                x = foot + lean * t**1.8 + side * wide * (1 - t) ** 0.7
                row.append((x * n, (1.0 - high * t) * n))
            pts += row if side < 0 else row[::-1]
        draw.polygon(pts, fill=shade((0.3, 0.36, 0.22), (1.0, 1.0, 0.8), 0.12 + 0.6 * k + 0.25 * rng.random()))


def fern(draw, n):
    rng = np.random.default_rng(231)
    for i in range(26):
        k = i / 26
        for side in (-1, 1):
            at = np.array([0.5 + 0.02 * np.sin(k * 4), 0.98 - 0.92 * k])
            far = 0.42 * np.sin(np.pi * (0.12 + 0.88 * k) ** 0.75) + 0.02
            to = at + np.array([side * far, -0.13 * (1 - k * 0.5)])
            draw.polygon(leaf_shape(at * n, to * n, n * 0.02), fill=shade((0.25, 0.32, 0.22), (1.0, 1.0, 0.82), 0.3 + 0.4 * k + 0.2 * rng.random()))
    draw.line([(0.5 * n, n), (0.5 * n, 0.06 * n)], fill=shade((0.6, 0.6, 0.4), (0.6, 0.6, 0.4), 0), width=n // 70)


BUILT = [plaster, wood, tiles, masonry, metal, cloth, bark, rock, straw]
GROUND = [grass, forest, cliff, snow, earth]
GREEN = [fir, leaves, blades, fern]


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE
    out.mkdir(parents=True, exist_ok=True)
    for group in (BUILT, GROUND):
        for paint in group:
            img = Image.fromarray((np.clip(paint(), 0, 1) * 255).astype(np.uint8))
            if group is BUILT:
                img = img.convert("L").quantize(40)
            else:
                img = img.quantize(72, dither=Image.Dither.NONE)
            img.save(out / f"{paint.__name__}.png", optimize=True)
    for paint in GREEN:
        sheet(SMALL, paint).quantize(96).save(out / f"{paint.__name__}.png", optimize=True)


if __name__ == "__main__":
    main()
