import sys; sys.path.insert(0, "/Users/lastminuteplays/Code/ranked-chess/tools/models")
from modelz import *
from common import *

quality(56)
b, s = base(0.32)
prof = P(
    b,
    S([(0.266, 0.099), (0.245, 0.108), (0.232, 0.12)], 3),
    S([(0.232, 0.12), (0.242, 0.13), (0.238, 0.142), (0.215, 0.148)], 5),
    S([(0.215, 0.148), (0.198, 0.17), (0.188, 0.25), (0.182, 0.40), (0.186, 0.52), (0.2, 0.60), (0.222, 0.655)], 9),
    S([(0.222, 0.655), (0.238, 0.665), (0.244, 0.678), (0.236, 0.69), (0.226, 0.695)], 5),
    S([(0.226, 0.695), (0.228, 0.75), (0.236, 0.86), (0.24, 0.905)], 5),
    S([(0.24, 0.905), (0.237, 0.916), (0.228, 0.92)], 3),
    [(0.172, 0.92), (0.165, 0.914), (0.165, 0.868), (0.0, 0.868)],
)
rook = revolve('rook', prof, mat='plastic_white')
notch = box('notch', (0.072, 0.10, 0.17), at=(0, 0.92, 0.2))
notches = radial(notch, 6)
cut(rook, *notches)
expect('rook', size=(0.64, 0.92, 0.64), tol=0.01)
expect('rook', on_ground=True, max_tris=7000)
view('rook', mode='normals', views=('iso', 'top'))
export(OUT + 'rook.glb')
