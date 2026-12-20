"""Synthesises the game's sound effects into assets/sfx/*.wav (mono 16-bit 44.1 kHz).

Run: python3 tools/gen_sounds.py
Wooden piece knocks are modal syntheses (a few damped resonances plus a
short noise transient), chimes are additive bells with soft attacks.
"""
import os
import wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
rng = np.random.default_rng(3)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def knock(dur=0.22, modes=((620, 0.030, 1.0), (1340, 0.018, 0.55), (2650, 0.010, 0.3), (180, 0.05, 0.5)),
          click=0.35, seed=0):
    t = t_axis(dur)
    r = np.random.default_rng(seed)
    s = np.zeros_like(t)
    for f, decay, amp in modes:
        f2 = f * r.uniform(0.97, 1.03)
        s += amp * np.sin(2 * np.pi * f2 * t + r.uniform(0, 6.28)) * np.exp(-t / decay)
    n = r.standard_normal(len(t)) * np.exp(-t / 0.0025)
    # Soften the noise with a one-pole low-pass.
    y = np.zeros_like(n)
    a = 0.35
    for i in range(1, len(n)):
        y[i] = y[i - 1] + a * (n[i] - y[i - 1])
    s += click * y
    att = np.minimum(1, t / 0.0008)
    return s * att


def bell(freqs, dur=1.2, decay=0.45, amp=1.0, partials=((1, 1.0), (2.01, 0.35), (3.02, 0.12), (4.2, 0.06))):
    t = t_axis(dur)
    s = np.zeros_like(t)
    for f in freqs:
        for mult, a in partials:
            s += a * np.sin(2 * np.pi * f * mult * t) * np.exp(-t / (decay / mult ** 0.5))
    att = np.minimum(1, t / 0.004)
    return amp * s * att / len(freqs)


def place(dst, src, at):
    i = int(at * SR)
    end = min(len(dst), i + len(src))
    dst[i:end] += src[:end - i]


def norm(s, peak=0.85):
    m = np.max(np.abs(s)) or 1.0
    return s / m * peak


def save(name, s, peak=0.85):
    os.makedirs(OUT, exist_ok=True)
    s = norm(s, peak)
    fade = min(len(s), int(0.01 * SR))
    s[-fade:] *= np.linspace(1, 0, fade)
    data = (s * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def main():
    # Piece placed: warm, short wooden "tok" on felt.
    save("move", knock(seed=1), 0.7)
    save("move2", knock(seed=2, modes=((560, 0.028, 1.0), (1250, 0.016, 0.5), (2500, 0.009, 0.25), (170, 0.05, 0.5))), 0.7)
    # Capture: two pieces colliding, brighter and louder with a second knock.
    cap = np.zeros(int(SR * 0.35))
    place(cap, knock(0.3, ((820, 0.03, 1.0), (1900, 0.02, 0.7), (3400, 0.012, 0.4), (210, 0.06, 0.6)), 0.6, 5), 0)
    place(cap, 0.55 * knock(0.25, seed=6), 0.045)
    save("capture", cap, 0.9)
    # Castle: king and rook land one after the other.
    cs = np.zeros(int(SR * 0.4))
    place(cs, knock(seed=7), 0)
    place(cs, 0.8 * knock(seed=8), 0.11)
    save("castle", cs, 0.8)
    # Check: knock plus a bright warning ping.
    ch = np.zeros(int(SR * 0.8))
    place(ch, knock(seed=9), 0)
    place(ch, 0.6 * bell([note(84), note(91)], 0.7, 0.18), 0.02)
    save("check", ch, 0.85)
    # Promotion: rising sparkle arpeggio.
    pr = np.zeros(int(SR * 1.3))
    for i, n in enumerate([72, 76, 79, 84, 88]):
        place(pr, bell([note(n)], 0.9, 0.35, 0.8), i * 0.07)
    save("promote", pr, 0.8)
    # Select: soft high tick.
    save("select", knock(0.08, ((2400, 0.006, 1.0), (4100, 0.004, 0.4)), 0.15, 11), 0.35)
    # Illegal: low muted double-thud.
    il = np.zeros(int(SR * 0.3))
    place(il, knock(0.15, ((220, 0.03, 1.0), (440, 0.015, 0.4)), 0.1, 12), 0)
    place(il, knock(0.15, ((200, 0.03, 1.0), (400, 0.015, 0.4)), 0.1, 13), 0.09)
    save("illegal", il, 0.55)
    # UI click / hover.
    save("click", knock(0.06, ((1800, 0.005, 1.0), (3600, 0.003, 0.3)), 0.1, 14), 0.4)
    save("hover", knock(0.04, ((2600, 0.003, 1.0),), 0.05, 15), 0.18)
    # Game start: soft two-note chime.
    gs = np.zeros(int(SR * 1.4))
    place(gs, bell([note(67), note(74)], 1.2, 0.5, 0.8), 0)
    place(gs, bell([note(72), note(79)], 1.2, 0.5, 0.8), 0.16)
    save("start", gs, 0.7)
    # Win: major arpeggio fanfare with a sustained chord.
    w = np.zeros(int(SR * 2.6))
    for i, n in enumerate([60, 64, 67, 72]):
        place(w, bell([note(n)], 1.6, 0.6), i * 0.11)
    place(w, bell([note(72), note(76), note(79), note(84)], 2.0, 0.9, 1.2), 0.48)
    save("win", w, 0.85)
    # Loss: gentle descending minor phrase (not punishing).
    lo = np.zeros(int(SR * 2.2))
    for i, n in enumerate([67, 63, 60, 55]):
        place(lo, bell([note(n)], 1.4, 0.55, 0.9), i * 0.2)
    save("lose", lo, 0.7)
    # Draw: neutral suspended chord.
    dr = np.zeros(int(SR * 1.8))
    place(dr, bell([note(62), note(67), note(69)], 1.6, 0.7), 0)
    save("draw", dr, 0.7)
    # Rank up: big rising fanfare with shimmer.
    ru = np.zeros(int(SR * 3.2))
    for i, n in enumerate([60, 64, 67, 72, 76, 79, 84]):
        place(ru, bell([note(n)], 1.4, 0.5, 0.9), i * 0.08)
    place(ru, bell([note(72), note(76), note(79), note(88)], 2.4, 1.1, 1.3), 0.6)
    sh = np.zeros(int(SR * 3.2))
    for i in range(24):
        place(sh, 0.25 * bell([note(rng.integers(88, 100))], 0.4, 0.12), 0.6 + i * 0.07)
    save("rankup", ru + sh, 0.9)
    # Rating points tick (counter animation).
    save("tick", knock(0.05, ((3000, 0.004, 1.0),), 0.05, 16), 0.25)
    # Low time warning: clock tick.
    save("clock", knock(0.09, ((1500, 0.01, 1.0), (3100, 0.006, 0.5)), 0.3, 17), 0.5)
    # Puzzle solved: bright two-tone success.
    ok = np.zeros(int(SR * 1.2))
    place(ok, bell([note(76)], 1.0, 0.35), 0)
    place(ok, bell([note(83)], 1.0, 0.45), 0.09)
    save("correct", ok, 0.75)
    # Puzzle wrong: soft low buzz.
    t = t_axis(0.35)
    wr = (np.sin(2 * np.pi * 155 * t) + 0.5 * np.sin(2 * np.pi * 233 * t)) * np.exp(-t / 0.12) * np.minimum(1, t / 0.01)
    save("wrong", wr, 0.5)
    # Notification / opponent joined.
    nt = np.zeros(int(SR * 0.9))
    place(nt, bell([note(79)], 0.8, 0.3), 0)
    place(nt, bell([note(86)], 0.8, 0.3), 0.08)
    save("notify", nt, 0.6)
    # Whoosh for menu transitions: filtered noise sweep.
    t = t_axis(0.4)
    n = rng.standard_normal(len(t))
    y = np.zeros_like(n)
    for i in range(1, len(n)):
        a = 0.02 + 0.25 * (i / len(n))
        y[i] = y[i - 1] + a * (n[i] - y[i - 1])
    save("whoosh", y * np.sin(np.pi * t / 0.4) ** 2, 0.3)


if __name__ == "__main__":
    main()
