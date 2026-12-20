class_name ProfileScreen
extends SidePage
## Rating graph, stats, accuracy trend, achievements.

func _init(m) -> void:
	super(m, "Profile")


func build(c: VBoxContainer) -> void:
	var d := Profile.data
	var r := Profile.rating()
	var head := UI.panel(UI.PANEL, 20, 16)
	var hr := UI.hbox(16)
	head.add_child(hr)
	hr.add_child(RankEmblem.new(r, 90))
	var hv := UI.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_edit := LineEdit.new()
	name_edit.text = d["name"]
	name_edit.max_length = 16
	name_edit.add_theme_font_size_override("font_size", 26)
	name_edit.text_changed.connect(func(t):
		Profile.data["name"] = t if t.strip_edges() != "" else "You"
		Profile.save())
	hv.add_child(name_edit)
	hv.add_child(UI.label("%s  ·  %d" % [Ranks.tier_name(r), r], 22, Ranks.tier(r)["glow"], 900))
	hv.add_child(UI.label("Peak %d  ·  Puzzle rating %d" % [int(d["peak"]), int(d["puzzle_rating"])], 17, UI.MUTED, 700))
	hr.add_child(hv)
	c.add_child(head)

	var graph_card := UI.panel(UI.PANEL, 20, 14)
	var gv := UI.vbox(6)
	graph_card.add_child(gv)
	gv.add_child(UI.label("Rating history", 20, UI.TEXT, 900))
	var g := RatingGraph.new(d["history"])
	g.custom_minimum_size = Vector2(0, 170)
	gv.add_child(g)
	c.add_child(graph_card)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var games := int(d["ranked_games"])
	var winrate := (100.0 * int(d["wins"]) / games) if games > 0 else 0.0
	var acc := Profile.average_accuracy(10)
	var stats := [
		["Ranked games", str(games)], ["Win rate", "%d%%" % roundi(winrate)], ["Best streak", str(int(d["best_streak"]))],
		["W / D / L", "%d / %d / %d" % [int(d["wins"]), int(d["draws"]), int(d["losses"])]], ["Accuracy (10)", "%d%%" % roundi(acc) if acc >= 0 else "-"],
		["Puzzles solved", str(int(d["puzzles_solved"]))],
	]
	for s in stats:
		var p := UI.panel(UI.PANEL_2, 14, 10)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(0)
		p.add_child(v)
		v.add_child(UI.label(s[1], 26, Color.WHITE, 900))
		v.add_child(UI.label(s[0], 15, UI.MUTED, 700))
		grid.add_child(p)
	c.add_child(grid)

	c.add_child(UI.label("Achievements  %d / %d" % [d["achievements"].size(), Profile.ACHIEVEMENTS.size()], 22, UI.TEXT, 900))
	for id in Profile.ACHIEVEMENTS:
		var a: Array = Profile.ACHIEVEMENTS[id]
		var got: bool = d["achievements"].has(id)
		var row := UI.hbox(10)
		var icon := TextureRect.new()
		icon.texture = UI.icon("trophy")
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = UI.ACCENT if got else Color(1, 1, 1, 0.18)
		row.add_child(icon)
		var v := UI.vbox(0)
		v.add_child(UI.label(a[0], 19, UI.TEXT if got else UI.MUTED, 900))
		v.add_child(UI.label(a[1], 15, UI.MUTED, 600))
		row.add_child(v)
		c.add_child(row)
	var reset := UI.button("Reset profile", "ghost", "", 50)
	reset.pressed.connect(func():
		var dlg := Dialog.new(main, "Reset everything?", "Rating, stats, unlocks and puzzles will be wiped.")
		dlg.add_button("Reset", "danger", func():
			Profile.reset()
			rebuild())
		dlg.add_button("Cancel", "ghost", Callable())
		dlg.open())
	c.add_child(reset)


class RatingGraph:
	extends Control
	var pts: Array

	func _init(h: Array) -> void:
		pts = h

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_style_box(UI.box(Color("#101118"), 12), Rect2(Vector2.ZERO, size))
		if pts.size() < 2:
			var f := UI.font(700)
			draw_string(f, Vector2(16, h * 0.55), "Play ranked games to see your progress.", HORIZONTAL_ALIGNMENT_LEFT, w - 32, 17, UI.MUTED)
			return
		var lo := 99999.0
		var hi := -99999.0
		for p in pts:
			lo = minf(lo, p)
			hi = maxf(hi, p)
		lo -= 30
		hi += 30
		# Tier bands behind the line.
		for t in Ranks.TIERS:
			var y: float = h - (t["min"] - lo) / (hi - lo) * h
			if y > 0 and y < h:
				draw_line(Vector2(0, y), Vector2(w, y), Color(t["color"], 0.35), 1.0)
				draw_string(UI.font(800), Vector2(6, y - 4), t["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(t["color"], 0.8))
		var line := PackedVector2Array()
		for i in pts.size():
			var x := 10 + (w - 20) * i / float(pts.size() - 1)
			var y := h - 10 - (float(pts[i]) - lo) / (hi - lo) * (h - 20)
			line.append(Vector2(x, y))
		var fill := line.duplicate()
		fill.append(Vector2(line[-1].x, h))
		fill.append(Vector2(line[0].x, h))
		draw_colored_polygon(fill, Color(UI.ACCENT, 0.12))
		draw_polyline(line, UI.ACCENT, 3.0, true)
		draw_circle(line[-1], 6, Color.WHITE)
