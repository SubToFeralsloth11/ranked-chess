import sys; sys.path.insert(0, '/Users/lastminuteplays/Code/ranked-chess/tools/models')
import numpy as np
from modelz import *
from common import *

quality(56)

# ---- turned Staunton base with a plinth collar the head grows out of ----
b, s = base(0.32)
prof = P(
    b,
    S([(0.266, 0.099), (0.252, 0.108), (0.246, 0.12)], 3),
    S([(0.246, 0.12), (0.254, 0.13), (0.256, 0.142), (0.248, 0.154), (0.232, 0.16)], 5),
    [(0.0, 0.16)],
)
base_p = revolve('knight', prof, mat='plastic_white')

# ---- horse head and neck (side profile in y/z, muzzle toward +Z) ----
FLAT = 1.25   # neck squash in x: classic knights have flat carved sides
FLAT_H = 1.12  # head squash


MANE = [(0.975, -0.075), (0.92, -0.125), (0.82, -0.165), (0.69, -0.195), (0.55, -0.215),
        (0.41, -0.222), (0.29, -0.205), (0.21, -0.185)]


def horse(x, y, z):
    z = z + 0.022  # nudge the head back so the muzzle stays over the base
    p = (x, y, z)
    q = (x * FLAT, y, z)
    h = (x * FLAT_H, y, z)
    # neck + chest mass, with a concave throat in front
    d = sd_capsule(q, (0, 0.18, -0.04), (0, 0.64, -0.065), r=0.165, r2=0.115)
    d = smin(d, sd_ellipsoid(q, (0, 0.30, 0.06), (0.17, 0.15, 0.14)), 0.08)
    d = smin(d, sd_ellipsoid(q, (0, 0.45, -0.10), (0.15, 0.27, 0.12)), 0.05)
    d = smin(d, sd_ellipsoid(q, (0, 0.80, -0.085), (0.12, 0.13, 0.09)), 0.05)  # poll fills behind the skull
    # skull, jowl, long tapering face, lower jaw, soft nose
    head = sd_ellipsoid(h, (0, 0.865, -0.005), (0.12, 0.105, 0.115))
    head = smin(head, sd_ellipsoid(h, (0, 0.735, 0.015), (0.125, 0.10, 0.105)), 0.04)
    head = smin(head, sd_capsule(h, (0, 0.85, 0.02), (0, 0.605, 0.25), r=0.095, r2=0.072), 0.04)
    head = smin(head, sd_capsule(h, (0, 0.67, 0.04), (0, 0.565, 0.215), r=0.055, r2=0.05), 0.03)
    head = smin(head, sd_sphere(h, (0, 0.59, 0.262), 0.075), 0.03)
    d = smin(d, head, 0.035)
    # ears + forelock tuft
    for sx in (-1, 1):
        ear = sd_capsule(p, (sx * 0.045, 0.925, -0.035), (sx * 0.04, 1.038, -0.068), r=0.033, r2=0.01)
        d = smin(d, ear, 0.02)
    d = smin(d, sd_ellipsoid(p, (0, 0.945, 0.015), (0.03, 0.035, 0.05)), 0.025)
    # mane ridge with carved strand grooves
    mane = 1e9
    for (y0, z0), (y1, z1) in zip(MANE[:-1], MANE[1:]):
        mane = np.minimum(mane, sd_capsule((x * 1.9, y, z), (0, y0, z0), (0, y1, z1), r=0.052))
    mane = mane + 0.0045 * np.sin((y + 0.5 * z) * 2 * np.pi / 0.07)
    d = smin(d, mane, 0.03)
    # eye sockets with eyeballs
    for sx in (-1, 1):
        d = smax(d, -sd_sphere(p, (sx * 0.118, 0.85, 0.045), 0.03), 0.012)
        d = smin(d, sd_sphere(p, (sx * 0.1, 0.85, 0.047), 0.02), 0.008)
    # nostrils
    for sx in (-1, 1):
        d = smax(d, -sd_sphere(p, (sx * 0.045, 0.595, 0.30), 0.019), 0.008)
    # mouth line along the underside of the muzzle
    d = smax(d, -sd_capsule((x * 0.05, y, z), (0, 0.588, 0.222), (0, 0.532, 0.31), r=0.0075), 0.006)
    # sits into the base plinth
    d = np.maximum(d, 0.13 - y)
    return d


head = sdf('head', horse, ((-0.2, 0.12, -0.34), (0.2, 1.08, 0.38)), voxel=0.0045, mat='plastic_white')
decimate(head, tris=8800)
join(base_p, head)
expect('knight', size=(0.64, 1.05, 0.64), tol=0.03)
expect('knight', on_ground=True, max_tris=12000)
view('knight', views=('right', 'left', 'iso', 'front'), size=768)
view('knight', mode='normals', views=('iso', 'right'))
export(OUT + 'knight.glb')
