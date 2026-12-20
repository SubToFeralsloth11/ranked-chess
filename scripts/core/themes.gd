class_name Themes
## Board themes and piece sets. Each can be unlocked by peak rank or bought with stars.

const BOARDS := [
	{"id": "walnut", "name": "Walnut Classic", "unlock": 0, "price": 0,
		"sky_top": Color("#1b1d26"), "sky_horizon": Color("#3b3540"), "light": Color("#fff1dc"), "table": Color("#4a3426"),
		"edge": Color(0, 0, 0), "edge_strength": 0.0, "emit": 0.0, "rough": 0.42, "inlay": Color("#c8a15a")},
	{"id": "tournament", "name": "Tournament Green", "unlock": 0, "price": 0,
		"sky_top": Color("#18221c"), "sky_horizon": Color("#2f3d33"), "light": Color("#fffaf0"), "table": Color("#2c3a2e"),
		"edge": Color(0, 0, 0), "edge_strength": 0.0, "emit": 0.0, "rough": 0.6, "inlay": Color("#d8d8c0")},
	{"id": "marble", "name": "Carrara Marble", "unlock": 900, "price": 120,
		"sky_top": Color("#1e2228"), "sky_horizon": Color("#4a5058"), "light": Color("#f4f7ff"), "table": Color("#3c3f45"),
		"edge": Color(0, 0, 0), "edge_strength": 0.0, "emit": 0.0, "rough": 0.18, "inlay": Color("#b9bcc4")},
	{"id": "sakura", "name": "Cherry Blossom", "unlock": -1, "price": 150,
		"sky_top": Color("#2a1a24"), "sky_horizon": Color("#7a4a5c"), "light": Color("#ffe6ee"), "table": Color("#4b2a33"),
		"edge": Color(0, 0, 0), "edge_strength": 0.0, "emit": 0.0, "rough": 0.38, "inlay": Color("#f6c9d6")},
	{"id": "ocean", "name": "Ocean Glass", "unlock": 1200, "price": 220,
		"sky_top": Color("#08172a"), "sky_horizon": Color("#1d5a7a"), "light": Color("#e6f6ff"), "table": Color("#11283a"),
		"edge": Color("#7fe3ff"), "edge_strength": 0.35, "emit": 0.0, "rough": 0.12, "inlay": Color("#7fe3ff")},
	{"id": "frost", "name": "Frostbite", "unlock": -1, "price": 260,
		"sky_top": Color("#152235"), "sky_horizon": Color("#8fb6d6"), "light": Color("#f0f8ff"), "table": Color("#5d7a92"),
		"edge": Color("#e0f4ff"), "edge_strength": 0.15, "emit": 0.0, "rough": 0.16, "inlay": Color("#ffffff")},
	{"id": "neon", "name": "Neon Grid", "unlock": 1500, "price": 320,
		"sky_top": Color("#05030d"), "sky_horizon": Color("#2a0f45"), "light": Color("#d9c8ff"), "table": Color("#0c0a14"),
		"edge": Color("#ff3df2"), "edge_strength": 1.6, "emit": 0.0, "rough": 0.3, "inlay": Color("#30e8ff")},
	{"id": "royal", "name": "Royal Court", "unlock": 1800, "price": 400,
		"sky_top": Color("#1a0d12"), "sky_horizon": Color("#5a2a30"), "light": Color("#fff0d0"), "table": Color("#3a1418"),
		"edge": Color("#ffd27a"), "edge_strength": 0.2, "emit": 0.0, "rough": 0.3, "inlay": Color("#ffd27a")},
	{"id": "obsidian", "name": "Obsidian Lava", "unlock": 2100, "price": 520,
		"sky_top": Color("#0a0505"), "sky_horizon": Color("#3a1208"), "light": Color("#ffd2b0"), "table": Color("#140a08"),
		"edge": Color("#ff6a1a"), "edge_strength": 0.25, "emit": 2.2, "rough": 0.22, "inlay": Color("#ff7a2a")},
]

const PIECES := [
	{"id": "classic", "name": "Boxwood & Ebony", "unlock": 0, "price": 0,
		"white": Color("#f1e4c8"), "black": Color("#2b211c"), "w_rough": 0.34, "b_rough": 0.26, "metal": 0.0, "w_emit": Color(0, 0, 0), "b_emit": Color(0, 0, 0)},
	{"id": "plastic", "name": "Club Plastic", "unlock": 0, "price": 60,
		"white": Color("#f7f5ef"), "black": Color("#1a1a1c"), "w_rough": 0.18, "b_rough": 0.16, "metal": 0.0, "w_emit": Color(0, 0, 0), "b_emit": Color(0, 0, 0)},
	{"id": "jade", "name": "Jade & Ruby", "unlock": -1, "price": 180,
		"white": Color("#8fe0b0"), "black": Color("#a3122a"), "w_rough": 0.14, "b_rough": 0.14, "metal": 0.0, "w_emit": Color(0, 0, 0), "b_emit": Color(0, 0, 0)},
	{"id": "metal", "name": "Gold & Silver", "unlock": 1200, "price": 300,
		"white": Color("#e8e8ee"), "black": Color("#d4a640"), "w_rough": 0.22, "b_rough": 0.24, "metal": 0.9, "w_emit": Color(0, 0, 0), "b_emit": Color(0, 0, 0)},
	{"id": "crystal", "name": "Crystal Glow", "unlock": 1800, "price": 450,
		"white": Color("#dff6ff"), "black": Color("#5b2bbf"), "w_rough": 0.06, "b_rough": 0.06, "metal": 0.2, "w_emit": Color("#3a6a80"), "b_emit": Color("#401a90")},
]


static func board(id: String) -> Dictionary:
	for t in BOARDS:
		if t["id"] == id:
			return t
	return BOARDS[0]


static func pieces(id: String) -> Dictionary:
	for t in PIECES:
		if t["id"] == id:
			return t
	return PIECES[0]


static func item(id: String) -> Dictionary:
	for t in BOARDS:
		if t["id"] == id:
			return t
	return pieces(id)


static func rank_unlocked(id: String, peak: int) -> bool:
	var it := item(id)
	var u: int = it.get("unlock", -1)
	return u == 0 or (u > 0 and peak >= u)
