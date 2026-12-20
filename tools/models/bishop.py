import sys; sys.path.insert(0, "/Users/lastminuteplays/Code/ranked-chess/tools/models")
from modelz import *
from common import *

quality(48)
b, s = base(0.32)
prof = P(
    b,
    S([(0.266, 0.099), (0.235, 0.11), (0.2, 0.135), (0.17, 0.17)], 4),
    S([(0.17, 0.17), (0.14, 0.23), (0.112, 0.33), (0.095, 0.45), (0.088, 0.56), (0.092, 0.6)], 8),
    S([(0.092, 0.6), (0.14, 0.608), (0.168, 0.618), (0.176, 0.632), (0.166, 0.645), (0.12, 0.652), (0.1, 0.658)], 9),
    S([(0.1, 0.658), (0.118, 0.667), (0.116, 0.68), (0.096, 0.688)], 4),
    S([(0.096, 0.688), (0.088, 0.70), (0.105, 0.74), (0.13, 0.80), (0.138, 0.86), (0.128, 0.93),
       (0.1, 0.99), (0.06, 1.04), (0.03, 1.062)], 14),
    S([(0.03, 1.062), (0.022, 1.068), (0.02, 1.075)], 3),
    arc(1.11, 0.04, -60, 90, 8),
)
bishop = revolve('bishop', prof, mat='plastic_white')
slit = box('slit', (0.34, 0.028, 0.2), at=(0, 0.90, 0.085)).rotate(z=38)
cut(bishop, slit)
decimate('bishop', tris=6900)
expect('bishop', size=(0.64, 1.15, 0.64), tol=0.01)
expect('bishop', on_ground=True, max_tris=7000)
view('bishop', mode='normals', views=('iso', 'front'))
export(OUT + 'bishop.glb')
