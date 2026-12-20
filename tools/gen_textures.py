"""Generates board theme textures (square surfaces + frame) into assets/themes/.

Run: python3 tools/gen_textures.py
Each theme gets light.png, dark.png, frame.png (512x512) and optionally emit.png.
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "themes")
N = 512
rng = np.random.default_rng(7)


def value_noise(n, cells, seed):
    r = np.random.default_rng(seed)
    g = r.random((cells + 1, cells + 1))
    g[-1, :] = g[0, :]
    g[:, -1] = g[:, 0]
    x = np.linspace(0, cells, n, endpoint=False)
    xi = x.astype(int)
    xf = x - xi
    xf = xf * xf * (3 - 2 * xf)
    a = g[np.ix_(xi, xi)]
    b = g[np.ix_(xi + 1, xi)]
    c = g[np.ix_(xi, xi + 1)]
    d = g[np.ix_(xi + 1, xi + 1)]
    u = xf[:, None]
    v = xf[None, :]
    return (a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + d * u * v)


def fbm(n, base, octaves, seed):
    acc = np.zeros((n, n))
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        acc += amp * value_noise(n, base * (2 ** o), seed + o * 31)
        tot += amp
        amp *= 0.5
    return acc / tot


def mix(c1, c2, t):
    c1 = np.array(c1, float)
    c2 = np.array(c2, float)
    return c1[None, None, :] * (1 - t[..., None]) + c2[None, None, :] * t[..., None]


def hexc(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def wood(c_light, c_dark, seed, rings=18.0, warp=0.7, fine=0.3):
    # Grain runs along y: low-frequency warp, plus fine pores stretched along the grain.
    y, x = np.mgrid[0:N, 0:N] / N
    n = fbm(N, 2, 4, seed)
    grain = np.sin((x * rings + n * warp * rings / 6.0 + np.sin(y * np.pi * 2) * 0.15) * np.pi * 2)
    grain = (grain * 0.5 + 0.5) ** 2.6
    pores = fbm(N, 96, 2, seed + 9)
    pores = np.repeat(pores[:, :1].T, N, axis=0) * 0.6 + pores * 0.4
    pores = np.clip((pores - 0.5) * 2.5 + 0.5, 0, 1)
    tone = fbm(N, 3, 3, seed + 17)
    t = np.clip(grain * 0.55 + pores * fine + tone * 0.2, 0, 1)
    return mix(hexc(c_light), hexc(c_dark), t)


def brushed(c, seed, amount=0.12):
    s = fbm(N, 128, 2, seed)
    s = np.repeat(s[:1, :], N, axis=0) * 0.7 + fbm(N, 8, 3, seed + 1) * 0.3
    col = np.array(hexc(c), float)[None, None, :]
    return col * (1 + (s[..., None] - 0.5) * amount * 2)


def marble(c_base, c_vein, seed, scale=2.5, sharp=6.0):
    y, x = np.mgrid[0:N, 0:N] / N
    n = fbm(N, 2, 6, seed)
    v = np.abs(np.sin((x * scale + y * scale * 0.6 + n * 3.0) * np.pi))
    v = 1 - v ** (1.0 / sharp)
    cloud = fbm(N, 6, 4, seed + 3)
    base = mix(hexc(c_base), np.array(hexc(c_base)) * 0.9, cloud)
    vein = np.clip(v * 1.4, 0, 1)
    return base * (1 - vein[..., None]) + np.array(hexc(c_vein))[None, None, :] * vein[..., None]


def flat(c, seed, amount=0.05):
    n = fbm(N, 16, 4, seed)
    col = np.array(hexc(c), float)[None, None, :]
    return col * (1 + (n[..., None] - 0.5) * amount * 2)


def glass(c1, c2, seed):
    n = fbm(N, 3, 5, seed)
    caust = np.abs(np.sin(fbm(N, 5, 3, seed + 5) * 18.0))
    t = np.clip(n * 0.7 + caust * 0.25, 0, 1)
    return mix(hexc(c1), hexc(c2), t)


def cracks(seed):
    n = fbm(N, 6, 5, seed)
    c = np.abs(n - 0.5)
    m = np.clip(1 - c * 30, 0, 1) ** 2
    return m


def save(theme, name, arr):
    os.makedirs(os.path.join(OUT, theme), exist_ok=True)
    img =     Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    img.save(os.path.join(OUT, theme, name + ".png"))


def main():
    save("walnut", "light", wood("#f0d6a8", "#d4a86a", 1))
    save("walnut", "dark", wood("#8a5a36", "#4e2f1a", 2))
    save("walnut", "frame", wood("#5a3220", "#2a140a", 3, rings=10))

    save("tournament", "light", flat("#eeeed2", 4, 0.03))
    save("tournament", "dark", flat("#769656", 5, 0.04))
    save("tournament", "frame", wood("#4a3526", "#2b1d12", 6, rings=12))

    save("marble", "light", marble("#f2f0ea", "#8d8f94", 7))
    save("marble", "dark", marble("#4a5a55", "#c9d1cc", 8, sharp=8.0))
    save("marble", "frame", marble("#1c1d20", "#6b6e75", 9, sharp=10.0))

    save("ocean", "light", glass("#c9f1ff", "#7fd4f0", 10))
    save("ocean", "dark", glass("#1d6fa3", "#0b3a66", 11))
    save("ocean", "frame", brushed("#2a3b4c", 12, 0.15))

    save("neon", "light", flat("#3a3f5c", 13, 0.06))
    save("neon", "dark", flat("#12131f", 14, 0.06))
    save("neon", "frame", flat("#0c0d16", 15, 0.08))

    save("royal", "light", marble("#fbf3df", "#d8c69a", 16, sharp=10.0))
    save("royal", "dark", wood("#7a1f2b", "#4a0d16", 17, rings=14))
    save("royal", "frame", brushed("#c9a227", 18, 0.15))

    m = cracks(19)
    dark = flat("#1b1b1f", 20, 0.15) * (1 - m[..., None]) + np.array(hexc("#ff6a1a"))[None, None, :] * m[..., None]
    save("obsidian", "light", marble("#4a4a52", "#8a8a95", 21, sharp=9.0))
    save("obsidian", "dark", dark)
    save("obsidian", "frame", flat("#121215", 22, 0.1))
    save("obsidian", "emit", np.stack([m * 255, m * 110, m * 20], -1))

    save("sakura", "light", wood("#fde8ec", "#f4c6d0", 23, rings=8, fine=0.1))
    save("sakura", "dark", wood("#a8566b", "#6e2c40", 24))
    save("sakura", "frame", wood("#4b2a2f", "#24121a", 25, rings=10))

    save("frost", "light", marble("#f4fbff", "#b9dcf0", 26, sharp=12.0))
    save("frost", "dark", glass("#7fb3d5", "#4a7fa8", 27))
    save("frost", "frame", flat("#dfeef7", 28, 0.08))

    # Table cloth / felt under the board (shared).
    os.makedirs(os.path.join(OUT, "..", "env"), exist_ok=True)
    felt = flat("#808080", 29, 0.12)
    Image.fromarray(np.clip(felt, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "..", "env", "felt.png"))
    tw = wood("#7a5236", "#3e2414", 30, rings=6)
    Image.fromarray(np.clip(tw, 0, 255).astype(np.uint8)).save(os.path.join(OUT, "..", "env", "table.png"))


if __name__ == "__main__":
    main()
