extends Node
## App shell: window scaling for phones/desktop, adaptive 3D resolution,
## and switching between menu, game and other screens.

var view: BoardView
var game: ChessGame
var ui: Control
var screen: Control
var overlay: Control
var portrait := false
var touch := false

var _fps_acc := 0.0
var _fps_frames := 0
var _scale_3d := 1.0
var _scale_cap := 1.0
var _shadows_off_auto := false
var _menu_spin := true
var _last_size := Vector2i.ZERO


func _ready() -> void:
	touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	view = BoardView.new()
	add_child(view)
	game = ChessGame.new()
	add_child(game)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = UI.theme()
	layer.add_child(ui)
	var vignette := TextureRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.texture = _vignette_tex()
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui.add_child(vignette)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.theme = UI.theme()
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	top.add_child(overlay)
	Profile.achievement_unlocked.connect(_on_achievement)
	Net.message.connect(_on_net_message)
	Net.closed.connect(_on_net_closed)
	get_tree().root.size_changed.connect(_on_resize)
	_apply_quality()
	_on_resize()
	view.sync(ChessBoard.new(), true)
	view.warmup()
	show_menu()
	if OS.has_feature("web"):
		_install_web_hook()


var _js_cb: JavaScriptObject


## window.rcTest(cmd) lets browser automation drive and inspect the game.
## Commands: "state", "bot <id> <w|b>", "move <uci>", "menu", "puzzles", "local".
func _install_web_hook() -> void:
	_js_cb = JavaScriptBridge.create_callback(func(args: Array):
		var cmd := str(args[0]) if args.size() > 0 else "state"
		var parts := cmd.split(" ", false)
		match parts[0] if parts.size() > 0 else "state":
			"bot":
				start_bot(Bot.persona(parts[1]), 0 if parts.size() < 3 or parts[2] == "w" else 1, -1.0, 0.0)
			"move":
				var m := game.board.move_from_uci(parts[1])
				if m and game.running:
					game._on_move_input(ChessBoard.m_from(m), ChessBoard.m_to(m))
			"menu":
				show_menu()
			"puzzles":
				start_puzzles()
			"learn":
				show_learn()
			"lesson":
				start_lesson(int(parts[1]))
			"step":
				if screen is LessonHud:
					screen.load_step(int(parts[1]))
			"local":
				start_local(-1.0, 0.0)
			"online":
				show_online()
			"host":
				if screen is OnlineScreen:
					screen._host()
			"join":
				if screen is OnlineScreen:
					screen._code_input.text = parts[1]
					screen._join()
			"resign":
				game.resign(game.local_color)
		var sqpos := {}
		if parts.size() > 1 and parts[0] == "sqpos":
			# Square centre in CSS pixels, for synthetic taps.
			var p := view.cam.unproject_position(BoardView.sq_pos(ChessBoard.sq_from_name(parts[1])) + Vector3(0, 0.3, 0))
			var k := Vector2(get_window().size) / Vector2(get_window().content_scale_size)
			var dpr: float = JavaScriptBridge.eval("window.devicePixelRatio", true)
			sqpos = {"x": p.x * k.x / dpr, "y": p.y * k.y / dpr}
		var lesson := {}
		if screen is LessonHud:
			lesson = {"lesson": screen.lesson_idx, "step": screen.step_idx, "done": screen._done, "stars_left": view.stars_left(), "feedback": screen._feedback.text}
		var st := {"lesson": lesson, "lessons_done": Lessons.done_count(), "sqpos": sqpos, "net": {"code": Net.code, "connected": Net.is_connected, "host": Net.is_host}, "clocks": game.clocks, "local_color": game.local_color, "engine": Brain.source_name(), "fps": Engine.get_frames_per_second(), "scale3d": _scale_3d,
			"mode": game.mode, "running": game.running, "sans": game.sans, "fen": game.board.get_fen() if game.board else "",
			"result": game.result, "screen": screen.get_class() if screen else ""}
		JavaScriptBridge.get_interface("window").rcLast = JSON.stringify(st))
	JavaScriptBridge.get_interface("window").rcTest = _js_cb


func _vignette_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.55))
	g.set_offset(0, 0.55)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.05, 1.05)
	t.width = 256
	t.height = 256
	return t


# --- scaling -------------------------------------------------------------------

func _on_resize() -> void:
	var win := get_window()
	var ws := win.size
	if ws == _last_size:
		return
	_last_size = ws
	var short := float(mini(ws.x, ws.y))
	# Logical units across the short side: bigger UI on touch screens,
	# biggest on phones (short side under 600 CSS pixels).
	var dpr := 1.0
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
		dpr = maxf(1.0, float(v)) if v != null else 1.0
	else:
		dpr = maxf(1.0, DisplayServer.screen_get_scale())
	var base := 780.0
	if short / dpr < 600.0:
		base = 540.0
	elif touch:
		base = 640.0
	var s := maxf(short / base, 0.35)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(roundi(ws.x / s), roundi(ws.y / s))
	var was := portrait
	portrait = ws.y > ws.x * 1.05
	_update_scale_cap()
	if screen and screen.has_method("relayout"):
		screen.call_deferred("relayout")
	elif screen and was != portrait and screen.has_meta("rebuild"):
		(screen.get_meta("rebuild") as Callable).call_deferred()
	_menu_board_rect.call_deferred()


func logical_size() -> Vector2:
	return ui.get_viewport_rect().size


func _update_scale_cap() -> void:
	var ws := get_window().size
	var px := float(ws.x * ws.y)
	var q: String = Profile.setting("quality")
	var budget := 2.4e6 if q == "high" else (1.5e6 if q != "low" else 0.7e6)
	_scale_cap = clampf(sqrt(budget / maxf(px, 1.0)), 0.4, 1.0)
	if q == "low":
		_scale_cap = minf(_scale_cap, 0.6)
	_scale_3d = minf(_scale_3d if _scale_3d > 0 else 1.0, _scale_cap) if q == "auto" else _scale_cap
	_apply_scale()


func _apply_scale() -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _scale_3d


func _apply_quality() -> void:
	var q: String = Profile.setting("quality")
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if q == "low" else (Viewport.MSAA_4X if q == "high" else Viewport.MSAA_2X)
	view.set_quality("low" if q == "low" or _shadows_off_auto else q)
	_scale_3d = 1.0
	_update_scale_cap()


func apply_settings() -> void:
	_shadows_off_auto = false
	_apply_quality()
	view.show_legal = bool(Profile.setting("legal"))
	view.anim_speed = float(Profile.setting("anim_speed"))
	game.autorotate = game.mode == "local" and bool(Profile.setting("autorotate"))


func _process(dt: float) -> void:
	# Adaptive resolution: keep 60 fps by trading 3D pixels, never the UI.
	_fps_acc += dt
	_fps_frames += 1
	if _fps_acc >= 1.5:
		var fps := _fps_frames / _fps_acc
		_fps_acc = 0.0
		_fps_frames = 0
		if Profile.setting("quality") == "auto":
			if fps < 50.0 and _scale_3d > 0.5:
				_scale_3d = maxf(0.5, _scale_3d - 0.1)
				_apply_scale()
			elif fps < 40.0 and _scale_3d <= 0.5 and not _shadows_off_auto:
				_shadows_off_auto = true
				view.set_quality("low")
			elif fps > 58.0 and _scale_3d < _scale_cap:
				_scale_3d = minf(_scale_cap, _scale_3d + 0.05)
				_apply_scale()
	var spinning := _menu_spin and screen != null and screen.has_meta("menu")
	view.fit_spin = spinning
	if spinning:
		view._t_yaw += dt * 4.0


# --- screens ---------------------------------------------------------------------

func _set_screen(c: Control) -> void:
	for d in overlay.get_children():
		if d is Dialog:
			d.queue_free()
	if screen:
		screen.queue_free()
	screen = c
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(c)
	UI.pop_in(c)
	Sfx.play("whoosh", -6.0)


func _menu_board_rect() -> void:
	if screen == null or not screen.has_meta("menu"):
		return
	var s := logical_size()
	if portrait:
		view.set_board_rect(Rect2(Vector2(0, 0), Vector2(s.x, s.y * 0.42)))
	else:
		view.set_board_rect(Rect2(Vector2(s.x * 0.42, 0), Vector2(s.x * 0.58, s.y)))


func show_menu() -> void:
	_menu_board()
	var m := MenuScreen.new(self)
	m.set_meta("menu", true)
	_set_screen(m)
	_menu_board_rect.call_deferred()


## Ends any game and puts the starting position back on the spinning board.
func _menu_board() -> void:
	game.abort()
	Net.leave()
	view.interactive = 0
	view.clear_arrows()
	view.set_stars([])
	view.set_check(-1)
	view.set_last_move(-1, -1)
	if game.board == null or game.board.get_fen() != ChessBoard.START_FEN:
		view.sync(ChessBoard.new(), false)
	view.set_orientation(ChessBoard.WHITE, true)
	view._t_pitch = 40.0
	view._t_zoom = 1.0


func show_bots() -> void:
	var s := BotsScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func show_profile() -> void:
	var s := ProfileScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func show_collection() -> void:
	var s := CollectionScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func show_online() -> void:
	var s := OnlineScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func show_learn() -> void:
	_menu_board()
	var s := LearnScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func start_lesson(i: int) -> void:
	game.abort()
	_set_screen(LessonHud.new(self, i))


func show_ranked_queue() -> void:
	var s := QueueScreen.new(self)
	s.set_meta("menu", true)
	_set_screen(s)
	_menu_board_rect.call_deferred()


func show_settings(in_game: bool = false) -> void:
	SettingsPanel.new(self, in_game)


## Starts any game. cfg: see ChessGame.setup.
func start_game(cfg: Dictionary) -> void:
	game.abort()
	var hud := GameHud.new(self, cfg)
	_set_screen(hud)
	game.setup(cfg, view)
	hud.bind_game(game)
	hud.relayout.call_deferred()


func start_ranked(opponent: Dictionary) -> void:
	var tc: String = Profile.data.get("tc", "blitz")
	var base := 180.0 if tc == "bullet" else (300.0 if tc == "blitz" else 600.0)
	var inc := 2.0 if tc == "bullet" else 0.0
	var me_white := randf() < 0.5
	var me := _me()
	var opp := opponent.duplicate()
	opp["kind"] = "bot"
	var players := [me, opp] if me_white else [opp, me]
	start_game({"mode": "ranked", "players": players, "base": base, "inc": inc})


func start_bot(persona: Dictionary, color: int, base: float, inc: float) -> void:
	var opp := persona.duplicate()
	opp["kind"] = "bot"
	var players := [_me(), opp] if color == ChessBoard.WHITE else [opp, _me()]
	start_game({"mode": "bot", "players": players, "base": base, "inc": inc})


func start_local(base: float, inc: float) -> void:
	var w := {"kind": "human", "name": "White", "rating": 0, "color": "#f1e4c8"}
	var b := {"kind": "human", "name": "Black", "rating": 0, "color": "#5b4636"}
	start_game({"mode": "local", "players": [w, b], "base": base, "inc": inc})


var _online_host_white := true


func start_online(host: bool, opp_name: String, opp_rating: int, base: float, inc: float, host_white: bool = true) -> void:
	_online_host_white = host_white
	if opp_name == "You" or opp_name.strip_edges() == "":
		opp_name = "Friend"
	var opp := {"kind": "remote", "name": opp_name, "rating": opp_rating, "color": "#60a5fa", "id": "remote"}
	var me_white := host_white if host else not host_white
	var players := [_me(), opp] if me_white else [opp, _me()]
	start_game({"mode": "online", "players": players, "base": base, "inc": inc})


## Host only: new game with colours swapped.
func online_rematch() -> void:
	if not Net.is_host or not Net.is_connected:
		return
	var hw := not _online_host_white
	var opp: Dictionary = game.players[game.local_color ^ 1]
	Net.send({"k": "setup", "base": game.tc_base, "inc": game.tc_inc, "name": Profile.data["name"], "rating": Profile.rating(), "host_white": hw})
	start_online(true, str(opp.get("name", "Friend")), int(opp.get("rating", 0)), game.tc_base, game.tc_inc, hw)


func _on_net_message(msg: Dictionary) -> void:
	if not (screen is GameHud) or game.mode != "online":
		return
	match msg.get("k", ""):
		"draw_offer":
			if game.running:
				(screen as GameHud).remote_draw_offer()
		"draw_decline":
			toast("Draw declined", UI.MUTED, "handshake")
		"setup":
			if not Net.is_host:
				start_online(false, str(msg.get("name", "Friend")), int(msg.get("rating", 0)), float(msg.get("base", -1)), float(msg.get("inc", 0)), bool(msg.get("host_white", true)))
				toast("Rematch! Colours swapped.", UI.INFO, "flip")
		_:
			game.remote_message(msg)


func _on_net_closed() -> void:
	if game.mode == "online" and game.running:
		toast("Your opponent left the game", UI.BAD, "globe")
		game._finish(game.local_color, "opponent left")


func start_puzzles() -> void:
	game.abort()
	var s := PuzzleHud.new(self)
	_set_screen(s)
	s.next_puzzle()


func _me() -> Dictionary:
	return {"kind": "human", "name": Profile.data["name"], "rating": Profile.rating(), "color": "#f5c542", "id": "me"}


# --- toasts ------------------------------------------------------------------------

func toast(text: String, color: Color = UI.ACCENT, icon_name: String = "") -> void:
	var p := UI.panel(Color("#202330").lerp(color, 0.12), 16, 14)
	var row := UI.hbox(10)
	p.add_child(row)
	if icon_name != "":
		var ic := TextureRect.new()
		ic.texture = UI.icon(icon_name)
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = color
		row.add_child(ic)
	var l := UI.label(text, 20, UI.TEXT, 800)
	row.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(p)
	var s := logical_size()
	p.reset_size()
	await get_tree().process_frame
	p.position = Vector2((s.x - p.size.x) * 0.5, -p.size.y)
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", 18.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(p, "position:y", -p.size.y - 10, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


func _on_achievement(id: String) -> void:
	var a: Array = Profile.ACHIEVEMENTS[id]
	Sfx.play("notify")
	toast("Achievement: %s  (+25 ★)" % a[0], UI.ACCENT, "trophy")
