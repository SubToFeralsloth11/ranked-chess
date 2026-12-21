class_name MenuScreen
extends Control
## Home screen: rank card, play buttons, daily quests, coach nudge.

var main
var _built_portrait := -1


func _init(m) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	relayout()


func relayout() -> void:
	var p := 1 if main.portrait else 0
	if p == _built_portrait:
		main._menu_board_rect()
		return
	_built_portrait = p
	for c in get_children():
		c.queue_free()
	var s: Vector2 = main.logical_size()
	var scroll := TouchScroll.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	if main.portrait:
		scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scroll.offset_top = s.y * 0.40
	else:
		scroll.anchor_bottom = 1.0
		scroll.anchor_right = 0.0
		scroll.offset_right = clampf(s.x * 0.42, 420, 620)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(k, 22)
	scroll.add_child(margin)
	var col := UI.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(col)
	if not main.portrait:
		col.add_child(_title())
	else:
		var t := _title()
		add_child(t)
		t.position = Vector2(22, 16)
	col.add_child(_rank_card())
	col.add_child(_play_buttons())
	col.add_child(_daily_card())
	col.add_child(_tip_card())
	var i := 0
	for c in col.get_children():
		UI.pop_in.call_deferred(c, 0.04 * i)
		i += 1
	main._menu_board_rect()


func _title() -> Control:
	var v := UI.vbox(0)
	var t := UI.label("♚ RANKED CHESS", 44, Color.WHITE, 900)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	t.add_theme_constant_override("shadow_offset_y", 3)
	v.add_child(t)
	var sub := UI.label("Climb from Wood to Grandmaster", 18, UI.MUTED, 700)
	v.add_child(sub)
	return v


func _rank_card() -> Control:
	var p := UI.panel(UI.PANEL, 20, 16)
	var row := UI.hbox(16)
	p.add_child(row)
	var r := Profile.rating()
	var em := RankEmblem.new(r, 84)
	em.unranked = Profile.placement_left() > 0 and int(Profile.data["ranked_games"]) == 0
	row.add_child(em)
	var info := UI.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var tier_c: Color = Ranks.tier(r)["glow"]
	if Profile.placement_left() > 0:
		info.add_child(UI.label("Placement %d/%d" % [int(Profile.data["ranked_games"]), Ranks.PLACEMENT_GAMES], 26, UI.TEXT, 900))
	else:
		info.add_child(UI.label(Ranks.tier_name(r), 28, tier_c, 900))
	var line := UI.hbox(10)
	line.add_child(UI.label("%d" % r, 22, UI.TEXT, 800))
	var streak := int(Profile.data["streak"])
	if streak >= 2:
		line.add_child(UI.label("▲ %d win streak" % streak, 18, UI.GOOD, 800))
	info.add_child(line)
	var nxt := Ranks.next_threshold(r)
	if nxt > 0:
		var bar := ProgressBar.new()
		var lo := Ranks.prev_threshold(r)
		bar.min_value = lo
		bar.max_value = nxt
		bar.value = r
		bar.custom_minimum_size = Vector2(0, 12)
		bar.add_theme_stylebox_override("fill", UI.box(tier_c, 6))
		info.add_child(bar)
		info.add_child(UI.label("%d to %s" % [nxt - r, Ranks.tier_name(nxt)], 16, UI.MUTED, 700))
	return p


func _play_buttons() -> Control:
	var v := UI.vbox(12)
	var ranked := UI.button("PLAY RANKED", "primary", "lightning", 78)
	ranked.add_theme_font_size_override("font_size", 30)
	ranked.pressed.connect(main.show_ranked_queue)
	v.add_child(ranked)
	var tc_row := UI.hbox(8)
	var cur: String = Profile.data.get("tc", "blitz")
	var group := ButtonGroup.new()
	for opt in [["bullet", "3+2 Bullet"], ["blitz", "5 min Blitz"], ["rapid", "10 min Rapid"]]:
		var b := UI.button(opt[1], "ghost", "", 46)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = cur == opt[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		var on := UI.box(Color(UI.ACCENT, 0.22), 14, UI.ACCENT, 2)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		var id: String = opt[0]
		b.toggled.connect(func(pressed):
			if pressed:
				Profile.data["tc"] = id
				Profile.save())
		tc_row.add_child(b)
	v.add_child(tc_row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var items := [
		["Play Bots", "robot", main.show_bots],
		["Puzzles", "puzzle", main.start_puzzles],
		["Pass & Play", "people", _local_dialog],
		["Online Room", "globe", main.show_online],
	]
	for it in items:
		var b := UI.button(it[0], "secondary", it[1], 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(it[2])
		grid.add_child(b)
	v.add_child(grid)
	var done := Lessons.done_count()
	var total := Lessons.LIST.size()
	var learn_text := "Learn Chess" if done == 0 else ("Learn Chess  %d/%d" % [done, total] if done < total else "Lessons  ✔")
	var learn := UI.button(learn_text, "info" if done == 0 else "secondary", "book", 60)
	learn.pressed.connect(main.show_learn)
	v.add_child(learn)
	var row := UI.hbox(12)
	var prof := UI.button("Profile", "ghost", "chart", 56)
	prof.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof.pressed.connect(main.show_profile)
	row.add_child(prof)
	var coll := UI.button("Collection  %d★" % int(Profile.data["stars"]), "ghost", "palette", 56)
	coll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coll.pressed.connect(main.show_collection)
	row.add_child(coll)
	var set := UI.icon_button("gear", "Settings", 56, "ghost")
	set.pressed.connect(func(): main.show_settings(false))
	row.add_child(set)
	v.add_child(row)
	return v


func _local_dialog() -> void:
	var d := Dialog.new(main, "Pass & Play", "Two players, one device. The board turns to whoever moves.")
	for opt in [["No clock", -1.0, 0.0], ["5 min", 300.0, 0.0], ["10 min", 600.0, 0.0], ["3 + 2", 180.0, 2.0]]:
		var base: float = opt[1]
		var inc: float = opt[2]
		d.add_button(opt[0], "secondary", func(): main.start_local(base, inc))
	d.add_button("Cancel", "ghost", Callable())
	d.open()


func _daily_card() -> Control:
	var p := UI.panel(UI.PANEL, 20, 16)
	var v := UI.vbox(8)
	p.add_child(v)
	var head := UI.hbox(10)
	head.add_child(UI.label("Daily Goals", 22, UI.TEXT, 900))
	head.add_child(UI.spacer())
	var streak := int(Profile.data["daily"]["streak"])
	head.add_child(UI.label("Day streak %d" % streak, 18, UI.ACCENT if streak > 0 else UI.MUTED, 800))
	v.add_child(head)
	for q in Profile.QUESTS:
		var prog := mini(Profile.quest_progress(q["id"]), q["goal"])
		var done: bool = prog >= q["goal"]
		var row := UI.hbox(10)
		var mark := UI.label("✔" if done else "☆", 22, UI.GOOD if done else UI.MUTED, 900)
		mark.custom_minimum_size = Vector2(26, 0)
		row.add_child(mark)
		var l := UI.label(q["text"], 19, UI.MUTED if done else UI.TEXT, 700)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.label("%d/%d" % [prog, q["goal"]], 18, UI.MUTED, 700))
		row.add_child(UI.label("+%d★" % q["stars"], 18, UI.ACCENT, 900))
		v.add_child(row)
	return p


func _tip_card() -> Control:
	var p := UI.panel(Color("#1b2233"), 20, 16)
	var v := UI.vbox(6)
	p.add_child(v)
	var n := UI.label(Coach.nudge(), 20, Color("#cfe3ff"), 800)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	var t := UI.label("Coach tip: " + Coach.tip_of_the_moment(), 17, UI.MUTED, 600)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	return p
