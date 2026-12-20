# modelz: knight.py   STATUS: OK
units m | +Y up | front=+Z | right=+X | ground y=0 on | built in 6.56s, checks 2.27s, render 3.76s

## Images (open these to see the model)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/knight.modelz/sheet.png  (8 views, same scale, grid + tick labels in meters, red = inside/back faces visible)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/knight.modelz/parts.png  (every part in its own color with its name)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/knight.modelz/view1.png  (extra view)
- /Users/lastminuteplays/Code/ranked-chess/tools/models/knight.modelz/view2.png  (extra view)
exported: /Users/lastminuteplays/Code/ranked-chess/tools/models/knight.modelz/model.glb, /Users/lastminuteplays/Code/ranked-chess/assets/models/knight.glb

## Expectations
- PASS knight size: ok
- PASS knight on_ground: bottom y = 0.0000
- PASS knight max_tris: 11872 tris

## Scene
parts 1 | tris 11,872 | bbox min (-0.3200, 0.0000, -0.3200) max (0.3200, 1.0508, 0.3200) | size 0.6400 x 1.0508 x 0.6400
solid volume 96.661 L | center of mass (0.000, 0.330, -0.021) | stable on ground

## Parts
name | mat | size x*y*z (m) | center | min | max | tris | notes
---|---|---|---|---|---|---|---
knight | plastic_white | 0.6400 x 1.0508 x 0.6400 | (0.0000, 0.5254, 0.0000) | (-0.3200, 0.0000, -0.3200) | (0.3200, 1.0508, 0.3200) | 11872 | 
