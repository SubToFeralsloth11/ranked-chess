# modelz: king.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 0.25s, checks 1.27s, render 2.65s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/king.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/king.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/king.modelz/view1.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/king.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/king.glb

## Expectations
- PASS king size: ok
- PASS king on_ground: bottom y = 0.0000
- PASS king max_tris: 6900 tris

## Scene
parts 1 | tris 6,900 | bbox min (-0.3600, 0.0000, -0.3600) max (0.3600, 1.5500, 0.3600) | size 0.7200 x 1.5500 x 0.7200
solid volume 117.988 L | center of mass (0.000, 0.437, 0.000) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
king | plastic_white | 0.7200 x 1.5500 x 0.7200 | (0.0000, 0.7750, 0.0000) | (-0.3600, 0.0000, -0.3600) | (0.3600, 1.5500, 0.3600) | 6900 | 
