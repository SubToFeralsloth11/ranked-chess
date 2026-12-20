class_name Openings
## Small named opening book. Each entry: "Name | defining moves | book continuation".
## The name shows once the defining moves were played; bots follow the full line.

const DATA := [
	"King's Pawn Opening|e4|",
	"Queen's Pawn Opening|d4|",
	"English Opening|c4|e5 Nc3 Nf6 g3 d5 cxd5 Nxd5 Bg2 Nb6 Nf3 Nc6 O-O Be7",
	"Réti Opening|Nf3 d5 c4|e6 g3 Nf6 Bg2 Be7 O-O O-O",
	"Bird's Opening|f4|d5 Nf3 Nf6 e3 g6 Be2 Bg7 O-O O-O",
	"Open Game|e4 e5|",
	"King's Knight Opening|e4 e5 Nf3|",
	"Italian Game|e4 e5 Nf3 Nc6 Bc4|",
	"Giuoco Piano|e4 e5 Nf3 Nc6 Bc4 Bc5|c3 Nf6 d4 exd4 cxd4 Bb4+ Bd2 Bxd2+ Nbxd2 d5",
	"Giuoco Pianissimo|e4 e5 Nf3 Nc6 Bc4 Bc5 d3|Nf6 c3 d6 O-O O-O Re1 a6",
	"Evans Gambit|e4 e5 Nf3 Nc6 Bc4 Bc5 b4|Bxb4 c3 Ba5 d4 exd4 O-O",
	"Two Knights Defense|e4 e5 Nf3 Nc6 Bc4 Nf6|d3 Be7 O-O O-O Re1 d6 c3",
	"Fried Liver Attack|e4 e5 Nf3 Nc6 Bc4 Nf6 Ng5 d5 exd5 Nxd5 Nxf7|Kxf7 Qf3+ Ke6 Nc3",
	"Ruy Lopez|e4 e5 Nf3 Nc6 Bb5|",
	"Ruy Lopez: Morphy Defense|e4 e5 Nf3 Nc6 Bb5 a6|Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6 c3 O-O h3",
	"Ruy Lopez: Berlin Defense|e4 e5 Nf3 Nc6 Bb5 Nf6|O-O Nxe4 d4 Nd6 Bxc6 dxc6 dxe5 Nf5",
	"Ruy Lopez: Exchange Variation|e4 e5 Nf3 Nc6 Bb5 a6 Bxc6|dxc6 O-O f6 d4 exd4 Nxd4",
	"Scotch Game|e4 e5 Nf3 Nc6 d4|exd4 Nxd4 Nf6 Nxc6 bxc6 e5 Qe7 Qe2 Nd5 c4",
	"Petrov's Defense|e4 e5 Nf3 Nf6|Nxe5 d6 Nf3 Nxe4 d4 d5 Bd3",
	"Stafford Gambit|e4 e5 Nf3 Nf6 Nxe5 Nc6|Nxc6 dxc6 d3 Bc5",
	"Philidor Defense|e4 e5 Nf3 d6|d4 Nf6 Nc3 Nbd7 Bc4 Be7 O-O O-O",
	"King's Gambit|e4 e5 f4|exf4 Nf3 g5 h4 g4 Ne5",
	"Vienna Game|e4 e5 Nc3|Nf6 f4 d5 fxe5 Nxe4 Nf3",
	"Sicilian Defense|e4 c5|",
	"Sicilian: Open|e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3|",
	"Sicilian: Najdorf|e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3 a6|Be3 e5 Nb3 Be6 f3 Be7 Qd2 O-O",
	"Sicilian: Dragon|e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3 g6|Be3 Bg7 f3 O-O Qd2 Nc6 Bc4 Bd7",
	"Sicilian: Sveshnikov|e4 c5 Nf3 Nc6 d4 cxd4 Nxd4 Nf6 Nc3 e5|Ndb5 d6 Bg5 a6 Na3 b5",
	"Sicilian: Alapin|e4 c5 c3|Nf6 e5 Nd5 d4 cxd4 Nf3 Nc6 cxd4 d6",
	"Sicilian: Closed|e4 c5 Nc3|Nc6 g3 g6 Bg2 Bg7 d3 d6",
	"French Defense|e4 e6|d4 d5 Nc3 Nf6 Bg5 Be7 e5 Nfd7 Bxe7 Qxe7",
	"French: Advance Variation|e4 e6 d4 d5 e5|c5 c3 Nc6 Nf3 Qb6 a3",
	"Caro-Kann Defense|e4 c6|d4 d5 Nc3 dxe4 Nxe4 Bf5 Ng3 Bg6 h4 h6",
	"Caro-Kann: Advance Variation|e4 c6 d4 d5 e5|Bf5 Nf3 e6 Be2 c5",
	"Scandinavian Defense|e4 d5|exd5 Qxd5 Nc3 Qa5 d4 Nf6 Nf3 Bf5",
	"Pirc Defense|e4 d6 d4 Nf6 Nc3 g6|Nf3 Bg7 Be2 O-O O-O",
	"Alekhine's Defense|e4 Nf6|e5 Nd5 d4 d6 Nf3 Bg4 Be2 e6",
	"Modern Defense|e4 g6|d4 Bg7 Nc3 d6 Be3 a6",
	"Queen's Gambit|d4 d5 c4|",
	"Queen's Gambit Declined|d4 d5 c4 e6|Nc3 Nf6 Bg5 Be7 e3 O-O Nf3 h6 Bh4",
	"Queen's Gambit Accepted|d4 d5 c4 dxc4|Nf3 Nf6 e3 e6 Bxc4 c5 O-O a6",
	"Slav Defense|d4 d5 c4 c6|Nf3 Nf6 Nc3 dxc4 a4 Bf5 e3 e6 Bxc4",
	"London System|d4 d5 Bf4|Nf6 e3 e6 Nf3 c5 c3 Nc6 Nbd2 Bd6",
	"London System|d4 Nf6 Bf4|d5 e3 e6 Nf3 c5 c3 Nc6",
	"Indian Defense|d4 Nf6|",
	"King's Indian Defense|d4 Nf6 c4 g6 Nc3 Bg7 e4|d6 Nf3 O-O Be2 e5 O-O Nc6 d5 Ne7",
	"Grünfeld Defense|d4 Nf6 c4 g6 Nc3 d5|cxd5 Nxd5 e4 Nxc3 bxc3 Bg7 Nf3 c5",
	"Nimzo-Indian Defense|d4 Nf6 c4 e6 Nc3 Bb4|e3 O-O Bd3 d5 Nf3 c5 O-O",
	"Queen's Indian Defense|d4 Nf6 c4 e6 Nf3 b6|g3 Ba6 b3 Bb4+ Bd2 Be7",
	"Catalan Opening|d4 Nf6 c4 e6 g3|d5 Bg2 Be7 Nf3 O-O O-O dxc4",
	"Benoni Defense|d4 Nf6 c4 c5 d5|e6 Nc3 exd5 cxd5 d6 e4 g6",
	"Dutch Defense|d4 f5|g3 Nf6 Bg2 e6 Nf3 Be7 O-O O-O c4 d6",
]

static var _parsed: Array = []


static func entries() -> Array:
	if _parsed.is_empty():
		for line in DATA:
			var p: PackedStringArray = line.split("|")
			var defining := p[1].split(" ", false)
			var full := defining.duplicate()
			full.append_array(p[2].split(" ", false))
			_parsed.append({"name": p[0], "defining": defining, "full": full})
	return _parsed


## Name of the opening matching the SAN history (longest defining line wins).
static func name_for(sans: Array) -> String:
	var best := ""
	var best_len := 0
	for e in entries():
		var d: PackedStringArray = e["defining"]
		if d.size() > sans.size() or d.size() <= best_len:
			continue
		var ok := true
		for i in d.size():
			if d[i] != sans[i]:
				ok = false
				break
		if ok:
			best = e["name"]
			best_len = d.size()
	return best


## Book moves (SAN) that continue a known line from this SAN history.
static func book_moves(sans: Array) -> Array:
	var out: Array = []
	for e in entries():
		var f: PackedStringArray = e["full"]
		if f.size() <= sans.size():
			continue
		var ok := true
		for i in sans.size():
			if f[i] != sans[i]:
				ok = false
				break
		if ok and not out.has(f[sans.size()]):
			out.append(f[sans.size()])
	return out
