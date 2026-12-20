class_name BotsScreen
extends SidePage
## Bot ladder: pick an opponent, your colour and a time control.

var _selected: Dictionary = {}
var _color := 0   # 0 white, 1 black, 2 random
var _tc := 1


const TCS := [["No clock", -1.0, 0.0], ["10 min", 600.0, 0.0], ["5 min", 300.0, 0.0], ["3 + 2", 180.0, 2.0]]


func _init(m) -> void:
	super(m, "Play Bots")


func build(c: VBoxContainer) -> void:
	var beaten: Dictionary = Profile.data["beaten"]
	c.add_child(UI.label("Beat each bot to climb the ladder. %d / %d defeated." % [beaten.size(), Bot.PERSONAS.size()], 18, UI.MUTED, 700))
	if _selected.is_empty():
		_selected = Bot.PERSONAS[0]
		for p in Bot.PERSONAS:
			if not beaten.has(p["id"]):
				_selected = p
				break
	for p in Bot.PERSONAS:
		c.add_child(_bot_row(p, beaten.has(p["id"])))
	c.add_child(_options())
	var play := UI.button("PLAY  %s" % _selected["name"].to_upper(), "primary", "play", 72)
	play.pressed.connect(func():
		var color := _color if _color < 2 else randi() % 2
		main.start_bot(_selected, color, TCS[_tc][1], TCS[_tc][2]))
	c.add_child(play)


func _bot_row(p: Dictionary, beaten: bool) -> Control:
	var sel: bool = p["id"] == _selected.get("id", "")
	var card := PanelContainer.new()
	var st := UI.box(UI.PANEL_2 if not sel else Color(UI.ACCENT, 0.18), 18, UI.ACCENT if sel else Color(0, 0, 0, 0), 2)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", st)
	var row := UI.hbox(12)
	card.add_child(row)
	var glyph: String = ["♟", "♞", "♝", "♜", "♛", "♚"][clampi(int(p["rating"]) / 500, 0, 5)]
	row.add_child(UI.avatar(glyph, Color(p["color"]), 58))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UI.hbox(8)
	top.add_child(UI.label(p["name"], 24, Color.WHITE, 900))
	top.add_child(UI.label(str(p["rating"]), 20, Ranks.tier(p["rating"])["glow"], 900))
	if beaten:
		top.add_child(UI.label("✔ beaten", 16, UI.GOOD, 800))
	v.add_child(top)
	v.add_child(UI.label(p["title"], 16, UI.ACCENT, 800))
	if sel:
		var bio := UI.label(p["bio"], 16, UI.MUTED, 600)
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(bio)
	row.add_child(v)
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_selected = p
			Sfx.play("select")
			rebuild())
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return card


func _options() -> Control:
	var v := UI.vbox(8)
	v.add_child(UI.label("Play as", 18, UI.MUTED, 800))
	v.add_child(_segmented(["White", "Random", "Black"], [0, 2, 1].find(_color), func(i): _color = [0, 2, 1][i]))
	v.add_child(UI.label("Time control", 18, UI.MUTED, 800))
	var names: Array = []
	for t in TCS:
		names.append(t[0])
	v.add_child(_segmented(names, _tc, func(i): _tc = i))
	return v


static func _segmented(names: Array, current: int, cb: Callable) -> Control:
	var row := UI.hbox(8)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := UI.button(names[i], "ghost", "", 50)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == current
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		var on := UI.box(Color(UI.ACCENT, 0.22), 14, UI.ACCENT, 2)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		var idx := i
		b.toggled.connect(func(p): if p: cb.call(idx))
		row.add_child(b)
	return row
