import sys; sys.path.insert(0, '/Users/lastminuteplays/Code/ranked-chess/tools/models')
from modelz import *
from common import *

quality(56)
b, s = base(0.28)
x0, y0 = b[-1]
prof = P(
    b,
    S([(x0, y0), (0.2, 0.108), (0.155, 0.135), (0.118, 0.18), (0.098, 0.26), (0.09, 0.35), (0.094, 0.395)], 10),
    S([(0.094, 0.395), (0.13, 0.402), (0.162, 0.412), (0.172, 0.426), (0.165, 0.44), (0.12, 0.45), (0.088, 0.462)], 9),
    S([(0.088, 0.462), (0.076, 0.485), (0.0775, 0.511)], 3),
    arc(0.645, 0.155, -60, 90, 15),
)
pawn = revolve('pawn', prof, mat='plastic_white')
expect('pawn', size=(0.56, 0.80, 0.56), tol=0.01)
expect('pawn', on_ground=True, max_tris=7000)
view('pawn', mode='normals', views=('iso', 'front'))
export(OUT + 'pawn.glb')
