# modelz: bishop.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 0.13s, checks 0.66s, render 2.12s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/bishop.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/bishop.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/bishop.modelz/view1.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/bishop.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/bishop.glb

## Expectations
- PASS bishop size: ok
- PASS bishop on_ground: bottom y = 0.0000
- PASS bishop max_tris: 6900 tris

## Scene
parts 1 | tris 6,900 | bbox min (-0.3200, 0.0000, -0.3200) max (0.3200, 1.1500, 0.3200) | size 0.6400 x 1.1500 x 0.6400
solid volume 75.474 L | center of mass (0.000, 0.323, -0.001) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
bishop | plastic_white | 0.6400 x 1.1500 x 0.6400 | (0.0000, 0.5750, 0.0000) | (-0.3200, 0.0000, -0.3200) | (0.3200, 1.1500, 0.3200) | 6900 | 
