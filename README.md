# Ranked Chess

3D chess made in Godot 4.7. You climb a ranked ladder from Wood to Grandmaster against human-like bots. It also has tactics puzzles, pass-and-play on one device, and online rooms you join with a code.

**Play:** https://subtoferalsloth11.github.io/ranked-chess/

## Features
- **Ranked:** 5 placement matches, then Elo rating with tiers (Wood, Bronze, Silver, Gold, Platinum, Diamond, Master, Grandmaster), three divisions per tier, promotions, demotions and win streaks. Ranked opponents are AI players tuned to their rating.
- **Bots:** 11 bots rated from 400 (Pip) to 3000 (Titan, which is full-strength Stockfish). Each bot asks Stockfish for several candidate moves and picks one the way a player of its rating would. Weaker bots miss tactics, grab material and sometimes blunder. Stronger bots almost always play the best move. Bots play real named openings, use their clock like people do, and chat during the game.
- **Post-game review:** your accuracy, plus each move labelled great, best, inaccuracy, mistake or blunder. It shows the key moment, draws an arrow for the best move, and gives a coach tip.
- **Puzzles:** 80 tactics from the public-domain Lichess database, each checked with Stockfish. You get a puzzle rating, streaks, hints and a short lesson for each one.
- **Pass & Play:** two players on one device. The board turns to whoever is moving.
- **Online rooms:** one player creates a 5-letter code and the friend types it in. This uses WebRTC through PeerJS and only works in the browser.
- **Unlocks:** 9 board themes and 5 piece sets, unlocked by reaching a rank or bought with stars. Daily goals and 23 achievements.
- **Works on phone and desktop:** portrait and landscape layouts, large touch targets, tap or drag to move, pinch to zoom.

## Performance on the web
- The build is single-threaded, so it runs on plain GitHub Pages without special headers.
- Stockfish runs in a Web Worker, so engine thinking never blocks the game's frames.
- 3D resolution scales with the screen and frame rate (Auto quality). The interface always renders at full sharpness.
- Effect shaders compile during loading, so the first capture doesn't stutter.

## Development
- `~/.agents/bin/gt smoke .` loads every script and scene.
- `~/.agents/bin/gt test . --scene res://tests/run_tests.tscn` runs the rules (perft), engine, bot, opening, rank, puzzle and review tests.
- `tools/build_web.sh` exports to `build/web`. Add `--deploy` to publish to the `gh-pages` branch.
- `tools/gen_textures.py` and `tools/gen_sounds.py` regenerate the board textures and sound effects.
- `tools/models/*.py` are the modelz scripts for the Staunton pieces.
- `tools/puzzles/` holds the scripts that build and verify the puzzles.

## Credits
- Stockfish 18 (stockfish.js by Nathan Rugg / Chess.com), GPLv3: `web/vendor/STOCKFISH-COPYING.txt`
- PeerJS, MIT
- Puzzles from the Lichess puzzle database (CC0). Source IDs are in `tools/puzzles/sources.csv`.
- Fonts: Nunito and Noto Sans Symbols 2 (SIL Open Font License)
