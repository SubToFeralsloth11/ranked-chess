class_name CollectionScreen
extends SidePage
## Boards and piece sets: equip, or unlock by rank / buy with stars.

func _init(m) -> void:
	super(m, "Collection")


func build(c: VBoxContainer) -> void:
	c.add_child(UI.label("★ %d stars  ·  earn them from wins, puzzles and daily goals" % int(Profile.data["stars"]), 18, UI.ACCENT, 800))
	c.add_child(UI.label("Boards", 24, Color.WHITE, 900))
	for t in Themes.BOARDS:
		c.add_child(_item(t, "theme"))
	c.add_child(UI.label("Pieces", 24, Color.WHITE, 900))
	for t in Themes.PIECES:
		c.add_child(_item(t, "pieces"))


func _item(t: Dictionary, slot: String) -> Control:
	var id: String = t["id"]
	var owned := Profile.owns(id)
	var equipped: bool = Profile.data[slot] == id
	var p := PanelContainer.new()
	var st := UI.box(UI.PANEL_2 if not equipped else Color(UI.ACCENT, 0.16), 16, UI.ACCENT if equipped else Color(0, 0, 0, 0), 2)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	var row := UI.hbox(12)
	p.add_child(row)
	if slot == "theme":
		var tex := TextureRect.new()
		tex.texture = load("res://assets/themes/%s/dark.png" % id)
		tex.custom_minimum_size = Vector2(56, 56)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.add_child(tex)
	else:
		var sw_row := UI.hbox(0)
		for col in [t["white"], t["black"]]:
			var r := ColorRect.new()
			r.color = col
			r.custom_minimum_size = Vector2(28, 56)
			sw_row.add_child(r)
		row.add_child(sw_row)
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(t["name"], 21, Color.WHITE, 900))
	var req := ""
	var u: int = t.get("unlock", -1)
	if owned:
		req = "Owned"
	elif u > 0:
		req = "Reach %s or buy" % Ranks.tier(u)["name"]
	else:
		req = "Buy with stars"
	v.add_child(UI.label(req, 16, UI.MUTED, 700))
	row.add_child(v)
	var b: Button
	if equipped:
		b = UI.button("Equipped", "ghost", "", 50)
		b.disabled = true
	elif owned:
		b = UI.button("Equip", "good", "", 50)
		b.pressed.connect(func():
			Profile.data[slot] = id
			Profile.save()
			main.view.apply_theme(Profile.data["theme"], Profile.data["pieces"])
			rebuild())
	else:
		b = UI.button("%d ★" % int(t["price"]), "primary", "", 50)
		b.disabled = int(Profile.data["stars"]) < int(t["price"])
		b.pressed.connect(func():
			if Profile.buy(id, int(t["price"])):
				Sfx.play("promote")
				Profile.data[slot] = id
				Profile.save()
				main.view.apply_theme(Profile.data["theme"], Profile.data["pieces"])
				rebuild())
	row.add_child(b)
	return p
