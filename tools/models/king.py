import sys; sys.path.insert(0, "/Users/lastminuteplays/Code/ranked-chess/tools/models")
from modelz import *
from common import *

quality(48)
b, s = base(0.36)
prof = P(
    b,
    S([b[-1], (0.268, 0.123), (0.232, 0.148), (0.198, 0.185)], 4),
    S([(0.198, 0.185), (0.162, 0.26), (0.132, 0.39), (0.112, 0.53), (0.102, 0.66), (0.103, 0.75)], 9),
    S([(0.103, 0.75), (0.16, 0.758), (0.192, 0.77), (0.2, 0.786), (0.19, 0.80), (0.15, 0.806), (0.12, 0.81)], 9),
    S([(0.12, 0.81), (0.136, 0.82), (0.134, 0.834), (0.11, 0.84)], 4),
    S([(0.11, 0.84), (0.1, 0.87), (0.106, 0.97), (0.128, 1.08), (0.158, 1.15), (0.185, 1.19), (0.196, 1.205)], 10),
    S([(0.196, 1.205), (0.2, 1.22), (0.19, 1.232), (0.17, 1.235)], 4),
    S([(0.17, 1.235), (0.15, 1.23), (0.13, 1.24), (0.10, 1.275), (0.065, 1.30), (0.04, 1.31)], 8),
    [(0.05, 1.315), (0.05, 1.325), (0.035, 1.33), (0.0, 1.33)],
)
king = revolve('king', prof, mat='plastic_white')
post = box('cross_v', (0.066, 0.23, 0.058), bevel=0.008, at=(0, 1.435, 0), mat='plastic_white')
arm = box('cross_h', (0.19, 0.06, 0.058), bevel=0.008, at=(0, 1.465, 0), mat='plastic_white')
join(king, post, arm)
decimate('king', tris=6900)
expect('king', size=(0.72, 1.55, 0.72), tol=0.01)
expect('king', on_ground=True, max_tris=7000)
view('king', mode='normals', views=('iso', 'front'))
export(OUT + 'king.glb')
