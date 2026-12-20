class_name OnlineScreen
extends SidePage
## Room codes: create a room and share the code, or type a friend's code.

var _code_label: Label
var _status: Label
var _code_input: LineEdit
var _tc := 2
const TCS := [["No clock", -1.0, 0.0], ["10 min", 600.0, 0.0], ["5 min", 300.0, 0.0], ["3 + 2", 180.0, 2.0]]


func _init(m) -> void:
	super(m, "Play a Friend Online")


func build(c: VBoxContainer) -> void:
	if not Net.available():
		var warn := UI.label("Online rooms work in the web version of Ranked Chess (open it in your browser). On this device you can use Pass & Play.", 19, UI.MUTED, 700)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(warn)
	var host_card := UI.panel(UI.PANEL, 20, 16)
	var hv := UI.vbox(10)
	host_card.add_child(hv)
	hv.add_child(UI.label("Create a room", 24, Color.WHITE, 900))
	hv.add_child(UI.label("You play White. Share the code with your friend.", 17, UI.MUTED, 700))
	var names: Array = []
	for t in TCS:
		names.append(t[0])
	hv.add_child(BotsScreen._segmented(names, _tc, func(i): _tc = i))
	var host_b := UI.button("Create Room", "primary", "globe", 64)
	host_b.pressed.connect(_host)
	hv.add_child(host_b)
	_code_label = UI.label("", 56, UI.ACCENT, 900)
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(_code_label)
	var copy := UI.button("Copy code", "ghost", "copy", 50)
	copy.pressed.connect(func():
		if Net.code != "":
			DisplayServer.clipboard_set(Net.code)
			main.toast("Code copied", UI.GOOD, "copy"))
	hv.add_child(copy)
	c.add_child(host_card)

	var join_card := UI.panel(UI.PANEL, 20, 16)
	var jv := UI.vbox(10)
	join_card.add_child(jv)
	jv.add_child(UI.label("Join a room", 24, Color.WHITE, 900))
	_code_input = LineEdit.new()
	_code_input.placeholder_text = "CODE"
	_code_input.max_length = 5
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.custom_minimum_size = Vector2(0, 70)
	_code_input.add_theme_font_size_override("font_size", 40)
	_code_input.text_changed.connect(func(t):
		var up: String = t.to_upper()
		if up != t:
			var cp := _code_input.caret_column
			_code_input.text = up
			_code_input.caret_column = cp)
	_code_input.text_submitted.connect(func(_t): _join())
	jv.add_child(_code_input)
	var join_b := UI.button("Join", "info", "play", 64)
	join_b.pressed.connect(_join)
	jv.add_child(join_b)
	c.add_child(join_card)
	_status = UI.label("", 19, UI.TEXT, 800)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(_status)
	if not Net.hosting.is_connected(_on_hosting):
		Net.hosting.connect(_on_hosting)
		Net.connected.connect(_on_connected)
		Net.failed.connect(_on_failed)
		Net.message.connect(_on_message)


func _exit_tree() -> void:
	for pair in [[Net.hosting, _on_hosting], [Net.connected, _on_connected], [Net.failed, _on_failed], [Net.message, _on_message]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])


func _on_back() -> void:
	Net.leave()
	main.show_menu()


func _host() -> void:
	_status.text = "Creating room..."
	Net.host()


func _join() -> void:
	var code := _code_input.text.strip_edges().to_upper()
	if code.length() != 5:
		_status.text = "Codes have 5 characters."
		Sfx.play("illegal")
		return
	_status.text = "Connecting to %s..." % code
	Net.join(code)


func _on_hosting(code: String) -> void:
	_code_label.text = code
	UI.pop_in(_code_label)
	_status.text = "Waiting for your friend to join..."


func _on_connected() -> void:
	Sfx.play("notify")
	if Net.is_host:
		_status.text = "Friend connected! Starting..."
		Net.send({"k": "hello", "name": Profile.data["name"], "rating": Profile.rating()})
	else:
		_status.text = "Connected! Waiting for the host..."
		Net.send({"k": "hello", "name": Profile.data["name"], "rating": Profile.rating()})


func _on_failed(reason: String) -> void:
	_status.text = reason
	Sfx.play("wrong")


func _on_message(msg: Dictionary) -> void:
	match msg.get("k", ""):
		"hello":
			if Net.is_host:
				var tc: Array = TCS[_tc]
				Net.send({"k": "setup", "base": tc[1], "inc": tc[2], "name": Profile.data["name"], "rating": Profile.rating(), "host_white": true})
				main.start_online(true, str(msg.get("name", "Friend")), int(msg.get("rating", 0)), tc[1], tc[2], true)
		"setup":
			if not Net.is_host:
				main.start_online(false, str(msg.get("name", "Friend")), int(msg.get("rating", 0)), float(msg.get("base", -1)), float(msg.get("inc", 0)), bool(msg.get("host_white", true)))
