# modelz: rook.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 0.05s, checks 1.25s, render 1.99s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/rook.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/rook.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/rook.modelz/view1.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/rook.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/rook.glb

## Expectations
- PASS rook size: ok
- PASS rook on_ground: bottom y = 0.0000
- PASS rook max_tris: 6848 tris

## Scene
parts 1 | tris 6,848 | bbox min (-0.3200, 0.0000, -0.3200) max (0.3200, 0.9200, 0.3200) | size 0.6400 x 0.9200 x 0.6400
solid volume 134.411 L | center of mass (-0.000, 0.417, 0.000) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
rook | plastic_white | 0.6400 x 0.9200 x 0.6400 | (0.0000, 0.4600, 0.0000) | (-0.3200, 0.0000, -0.3200) | (0.3200, 0.9200, 0.3200) | 6848 | 
