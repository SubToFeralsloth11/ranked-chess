"""Shared Staunton profile helpers for the Ranked Chess piece set (modelz)."""
import numpy as np
from modelz import spline

OUT = '/Users/lastminuteplays/Code/ranked-chess/assets/models/'


def S(pts, n):
    """Smooth Catmull-Rom segment through pts with n output points."""
    return [(float(x), float(y)) for x, y in spline(pts, n=n)]


def arc(cy, r, a0, a1, n, cx=0.0):
    """Circular arc (r, y) around center (cx, cy), angles in degrees."""
    return [(cx + r * np.cos(np.radians(a)), cy + r * np.sin(np.radians(a)))
            for a in np.linspace(a0, a1, n)]


def P(*segs):
    """Concatenate segments, dropping duplicate joint points; clamp radius >= 0."""
    out = []
    for seg in segs:
        for x, y in seg:
            p = (max(0.0, float(x)), float(y))
            if out and abs(out[-1][0] - p[0]) < 1e-6 and abs(out[-1][1] - p[1]) < 1e-6:
                continue
            out.append(p)
    return out


def base(R):
    """Common stacked Staunton foot: flat sole, rounded rim, cove, bead, cove into stem.
    Designed at R=0.32; scaled uniformly. Ends at (0.266*s, 0.099*s)."""
    s = R / 0.32
    pts = P(
        [(0.0, 0.0), (0.32, 0.0), (0.32, 0.026)],
        S([(0.32, 0.026), (0.318, 0.04), (0.306, 0.05)], 4),
        S([(0.306, 0.05), (0.288, 0.056), (0.282, 0.064)], 3),
        S([(0.282, 0.064), (0.29, 0.072), (0.296, 0.081), (0.288, 0.092), (0.266, 0.099)], 7),
    )
    return [(x * s, y * s) for x, y in pts], s
