# modelz: pawn.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 0.03s, checks 0.80s, render 2.18s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/pawn.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/pawn.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/pawn.modelz/view1.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/pawn.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/pawn.glb

## Expectations
- PASS pawn size: ok
- PASS pawn on_ground: bottom y = 0.0000
- PASS pawn max_tris: 6720 tris

## Scene
parts 1 | tris 6,720 | bbox min (-0.2800, 0.0000, -0.2800) max (0.2800, 0.8000, 0.2800) | size 0.5600 x 0.8000 x 0.5600
solid volume 54.824 L | center of mass (-0.000, 0.290, 0.000) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
pawn | plastic_white | 0.5600 x 0.8000 x 0.5600 | (0.0000, 0.4000, 0.0000) | (-0.2800, 0.0000, -0.2800) | (0.2800, 0.8000, 0.2800) | 6720 | 
