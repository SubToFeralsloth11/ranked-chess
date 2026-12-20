import sys; sys.path.insert(0, "/Users/lastminuteplays/Code/ranked-chess/tools/models")
from modelz import *
from common import *

quality(48)
b, s = base(0.35)
prof = P(
    b,
    S([b[-1], (0.26, 0.12), (0.225, 0.145), (0.19, 0.18)], 4),
    S([(0.19, 0.18), (0.155, 0.25), (0.125, 0.37), (0.105, 0.50), (0.095, 0.62), (0.096, 0.70)], 9),
    S([(0.096, 0.70), (0.15, 0.708), (0.182, 0.72), (0.19, 0.735), (0.18, 0.75), (0.14, 0.756), (0.112, 0.76)], 9),
    S([(0.112, 0.76), (0.128, 0.77), (0.126, 0.784), (0.104, 0.79)], 4),
    S([(0.104, 0.79), (0.095, 0.82), (0.1, 0.92), (0.12, 1.03), (0.15, 1.10), (0.175, 1.14), (0.185, 1.155)], 10),
    S([(0.185, 1.155), (0.19, 1.17), (0.182, 1.18), (0.165, 1.182)], 4),
    S([(0.165, 1.182), (0.15, 1.175), (0.13, 1.18), (0.10, 1.22), (0.07, 1.255), (0.04, 1.27)], 8),
    S([(0.04, 1.27), (0.05, 1.28), (0.045, 1.292), (0.028, 1.30), (0.025, 1.307)], 5),
    arc(1.35, 0.05, -60, 90, 10),
)
queen = revolve('queen', prof, mat='plastic_white')
ball = sphere('ball', r=0.026, segments=12, at=(0, 1.195, 0.172), mat='plastic_white')
balls = radial(ball, 8)
scal = sphere('scallop', r=0.04, segments=14, at=(0, 1.198, 0.19)).rotate(y=22.5, about=(0, 0, 0))
scallops = radial(scal, 8)
cut(queen, *scallops)
join(queen, *balls)
decimate('queen', tris=6900)
expect('queen', size=(0.70, 1.40, 0.70), tol=0.01)
expect('queen', on_ground=True, max_tris=7000)
view('queen', mode='normals', views=('iso', 'front'))
export(OUT + 'queen.glb')
