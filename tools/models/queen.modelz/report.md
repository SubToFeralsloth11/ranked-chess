# modelz: queen.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 0.21s, checks 1.13s, render 2.86s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/queen.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/queen.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/queen.modelz/view1.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/queen.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/queen.glb

## Changes since last build
- queen: tris 6898 -> 6900

## Expectations
- PASS queen size: ok
- PASS queen on_ground: bottom y = 0.0000
- PASS queen max_tris: 6900 tris

## Scene
parts 1 | tris 6,900 | bbox min (-0.3496, 0.0000, -0.3500) max (0.3500, 1.4000, 0.3500) | size 0.6996 x 1.4000 x 0.7000
solid volume 104.513 L | center of mass (0.000, 0.409, 0.000) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
queen | plastic_white | 0.6996 x 1.4000 x 0.7000 | (0.0002, 0.7000, 0.0000) | (-0.3496, 0.0000, -0.3500) | (0.3500, 1.4000, 0.3500) | 6900 | 
