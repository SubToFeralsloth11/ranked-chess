class_name GameHud
extends Control
## In-game interface. Landscape: side panel. Portrait: bars above and below
## the board. Also handles promotion, draw offers, results and review.

var main
var cfg: Dictionary
var game: ChessGame
var cards: Array[PlayerCard] = []
var panel: PanelContainer
var moves_scroll: ScrollContainer
var moves_grid: GridContainer
var moves_strip: HBoxContainer
var opening_label: Label
var status_label: Label
var actions: HBoxContainer
var review: GameReview
var review_ply := -1
var review_bar: Control
var _built_portrait := -1
var _result_shown := false
var _move_buttons: Array[Button] = []


func _init(m, c: Dictionary) -> void:
	main = m
	cfg = c
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind_game(g: ChessGame) -> void:
	game = g
	g.moved.connect(_on_moved)
	g.ended.connect(_on_ended)
	g.turn_started.connect(_on_turn)
	g.thinking.connect(func(c, on): cards[c].set_thinking(on))
	g.chat.connect(func(c, text): cards[c].say(text))
	g.promotion_needed.connect(_on_promotion)
	g.synced.connect(_rebuild_moves)
	relayout()


func _ready() -> void:
	relayout()


func relayout() -> void:
	if game == null:
		return
	var p := 1 if main.portrait else 0
	if p != _built_portrait:
		_built_portrait = p
		_build()
	_place()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	cards.clear()
	var compact: bool = main.portrait
	for c in 2:
		var card := PlayerCard.new(c, game.players[c], compact)
		add_child(card)
		cards.append(card)
	opening_label = UI.label("", 19, UI.MUTED, 700)
	opening_label.clip_text = true
	opening_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label = UI.label("", 20, UI.TEXT, 800)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions = UI.hbox(10)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_fill_actions()
	if main.portrait:
		panel = null
		var bottom := UI.vbox(8)
		bottom.name = "Bottom"
		add_child(bottom)
		var strip_scroll := TouchScroll.new()
		strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		strip_scroll.custom_minimum_size = Vector2(0, 40)
		moves_strip = UI.hbox(4)
		strip_scroll.add_child(moves_strip)
		moves_scroll = strip_scroll
		bottom.add_child(strip_scroll)
		bottom.add_child(actions)
		var top := UI.vbox(2)
		top.name = "Top"
		add_child(top)
		top.add_child(opening_label)
		top.add_child(status_label)
		moves_grid = null
	else:
		panel = UI.panel(Color(UI.PANEL, 0.88), 22, 14)
		add_child(panel)
		var v := UI.vbox(10)
		panel.add_child(v)
		v.add_child(opening_label)
		moves_scroll = TouchScroll.new()
		moves_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		moves_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		moves_grid = GridContainer.new()
		moves_grid.columns = 3
		moves_grid.add_theme_constant_override("h_separation", 6)
		moves_grid.add_theme_constant_override("v_separation", 4)
		moves_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moves_scroll.add_child(moves_grid)
		v.add_child(moves_scroll)
		v.add_child(status_label)
		v.add_child(actions)
		moves_strip = null
	_rebuild_moves()
	_refresh_cards()
	_fit_actions.call_deferred()
	if review != null and review.done:
		_enter_review(review_ply)


func _place() -> void:
	var s: Vector2 = main.logical_size()
	var m := 14.0
	var bottom_color: int = main.view.orientation
	var top_card: PlayerCard = cards[bottom_color ^ 1]
	var bot_card: PlayerCard = cards[bottom_color]
	if main.portrait:
		var card_h := maxf(80.0, maxf(top_card.get_combined_minimum_size().y, bot_card.get_combined_minimum_size().y))
		top_card.position = Vector2(m, m)
		top_card.size = Vector2(s.x - m * 2, card_h)
		var top := get_node_or_null("Top") as Control
		if top:
			top.position = Vector2(m + 6, m + card_h + 6)
			top.size = Vector2(s.x - m * 2 - 12, 0)
		var bottom := get_node_or_null("Bottom") as Control
		var bottom_h := 40.0 + 8 + 64.0
		if review_bar:
			bottom_h += 74
		if bottom:
			bottom.position = Vector2(m, s.y - m - bottom_h)
			bottom.size = Vector2(s.x - m * 2, bottom_h)
		bot_card.position = Vector2(m, s.y - m - bottom_h - 8 - card_h)
		bot_card.size = Vector2(s.x - m * 2, card_h)
		var top_y := m + card_h + 52
		var bot_y := bot_card.position.y - 6
		main.view.set_board_rect(Rect2(Vector2(0, top_y), Vector2(s.x, bot_y - top_y)))
	else:
		var w := clampf(s.x * 0.33, 330, 470)
		var x := s.x - w - m
		var ch := maxf(92.0, maxf(top_card.get_combined_minimum_size().y, bot_card.get_combined_minimum_size().y))
		top_card.position = Vector2(x, m)
		top_card.size = Vector2(w, ch)
		bot_card.position = Vector2(x, s.y - m - ch)
		bot_card.size = Vector2(w, ch)
		panel.position = Vector2(x, m + ch + 10)
		panel.size = Vector2(w, s.y - (m + ch + 10) * 2)
		main.view.set_board_rect(Rect2(Vector2(m, m), Vector2(x - m * 2, s.y - m * 2)))


func _fill_actions() -> void:
	for c in actions.get_children():
		c.queue_free()
	var sz := 64
	if review != null and review.done and review_ply >= -1 and not game.running:
		return
	var mode := game.mode
	if game.running:
		if mode == "bot":
			_action("undo", "Take back", func(): if not game.takeback(): Sfx.play("illegal"), sz)
			_action("bulb", "Hint (%d left)" % game.hints_left, _hint, sz)
		if mode == "local":
			_action("undo", "Take back", func(): if not game.takeback(): Sfx.play("illegal"), sz)
		_action("handshake", "Offer draw", _offer_draw, sz)
		_action("flag", "Resign", _resign, sz)
	_action("flip", "Flip board", _flip, sz)
	_action("gear", "Settings", func(): main.show_settings(true), sz)
	if not game.running:
		var b := UI.button("Menu", "ghost", "home", sz)
		b.pressed.connect(main.show_menu)
		actions.add_child(b)
	_fit_actions.call_deferred()


## Shrinks the action buttons so the row always fits its panel.
func _fit_actions() -> void:
	if actions == null or not is_instance_valid(actions):
		return
	var s: Vector2 = main.logical_size()
	var avail := (s.x - 28.0) if main.portrait else clampf(s.x * 0.33, 330, 470) - 28.0
	var n := 0
	for c in actions.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	if n == 0:
		return
	var sep := 10.0
	var each := floorf((avail - sep * (n - 1)) / n)
	for c in actions.get_children():
		var b := c as Button
		if b == null or b.is_queued_for_deletion():
			continue
		if b.text == "":
			var sz := clampf(each, 44.0, 64.0)
			b.custom_minimum_size = Vector2(sz, sz)
			b.add_theme_constant_override("icon_max_width", int(sz * 0.5))

func _action(icon_name: String, tip: String, cb: Callable, sz: int) -> Button:
	var b := UI.icon_button(icon_name, tip, sz)
	b.pressed.connect(cb)
	actions.add_child(b)
	return b


func _flip() -> void:
	main.view.set_orientation(main.view.orientation ^ 1)
	_place()


func _hint() -> void:
	if game.hints_left <= 0:
		main.toast("No hints left this game", UI.MUTED, "bulb")
		return
	status_label.text = "Looking for a good move..."
	await game.hint()
	status_label.text = "Hint: the blue arrow. %d left." % game.hints_left


func _resign() -> void:
	if game.mode == "local":
		var d := Dialog.new(main, "Resign?", "%s resigns the game." % ("White" if game.board.side == 0 else "Black"))
		d.add_button("Resign", "danger", func(): game.resign(game.board.side))
		d.add_button("Keep playing", "ghost", Callable())
		d.open()
		return
	var d := Dialog.new(main, "Resign this game?", "Ranked games count as a loss." if game.mode == "ranked" else "")
	d.add_button("Resign", "danger", func(): game.resign(game.local_color))
	d.add_button("Keep playing", "ghost", Callable())
	d.open()


func _offer_draw() -> void:
	match game.mode:
		"local":
			var other := "Black" if game.board.side == 0 else "White"
			var d := Dialog.new(main, "Draw offered", "%s, do you accept a draw?" % other)
			d.add_button("Accept draw", "secondary", game.agree_draw)
			d.add_button("Decline", "ghost", Callable())
			d.open()
		"online":
			Net.send({"k": "draw_offer"})
			main.toast("Draw offer sent", UI.INFO, "handshake")
		_:
			var bot_c: int = game.local_color ^ 1
			var hist: Array = game.bot_evals[bot_c]
			var v: float = hist[-1] if not hist.is_empty() else 0.0
			var accept := (game.sans.size() >= 30 and absf(v) < 60.0) or v < -250.0
			if accept:
				game.chat.emit(bot_c, "Okay, a draw it is.")
				game.agree_draw()
			else:
				game.chat.emit(bot_c, "No thanks, let's play on." if v > 0 else "Not yet.")


func remote_draw_offer() -> void:
	var d := Dialog.new(main, "Draw offered", "%s offers a draw." % game.players[game.local_color ^ 1].get("name", "Opponent"))
	d.add_button("Accept", "secondary", func():
		Net.send({"k": "draw_accept"})
		game.agree_draw())
	d.add_button("Decline", "ghost", func(): Net.send({"k": "draw_decline"}))
	d.open()


# --- game events -------------------------------------------------------------------

func _on_turn(c: int) -> void:
	for i in 2:
		cards[i].set_active(i == c and game.running)
	var p: Dictionary = game.players[c]
	if not game.running:
		return
	if p.get("kind") == "human":
		if game.mode == "local":
			status_label.text = "%s to move" % ("White" if c == 0 else "Black")
		elif game.mode == "puzzle":
			pass
		else:
			status_label.text = "Your move" if not game.board.in_check() else "Check! Protect your king."
	elif p.get("kind") == "bot":
		status_label.text = "%s is thinking..." % p.get("name", "Bot")
	else:
		status_label.text = "Waiting for %s..." % p.get("name", "opponent")
	if game.mode == "local":
		_place()


func _on_moved(info: Dictionary) -> void:
	if str(info.get("opening", "")) != "":
		opening_label.text = info["opening"]
	_add_move_button(game.sans.size() - 1)
	_refresh_cards()
	_scroll_moves_end()


func _scroll_moves_end() -> void:
	await get_tree().process_frame
	if moves_scroll:
		if moves_grid:
			moves_scroll.scroll_vertical = int(moves_scroll.get_v_scroll_bar().max_value)
		else:
			moves_scroll.scroll_horizontal = int(moves_scroll.get_h_scroll_bar().max_value)


func _rebuild_moves() -> void:
	_move_buttons.clear()
	if moves_grid:
		for c in moves_grid.get_children():
			c.queue_free()
	if moves_strip:
		for c in moves_strip.get_children():
			c.queue_free()
	if game == null:
		return
	for i in game.sans.size():
		_add_move_button(i)
	opening_label.text = Openings.name_for(game.sans)
	_refresh_cards()


func _add_move_button(i: int) -> void:
	var first_black := ChessBoard.new(game.fens[0]).side == ChessBoard.BLACK
	var idx := i + (1 if first_black else 0)
	var num := idx / 2 + 1
	var b := Button.new()
	b.text = game.sans[i]
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", UI.TEXT)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var hb := UI.box(Color(1, 1, 1, 0.08), 8)
	b.add_theme_stylebox_override("hover", hb)
	b.add_theme_stylebox_override("pressed", hb)
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(func(): _review_goto(i))
	_move_buttons.append(b)
	if moves_grid:
		if idx % 2 == 0 or i == 0:
			var n := UI.label("%d." % num, 18, UI.MUTED, 700)
			n.custom_minimum_size = Vector2(44, 0)
			moves_grid.add_child(n)
			if idx % 2 == 1:
				var dots := UI.label("...", 18, UI.MUTED, 700)
				dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				moves_grid.add_child(dots)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moves_grid.add_child(b)
	elif moves_strip:
		if idx % 2 == 0:
			moves_strip.add_child(UI.label("%d." % num, 17, UI.MUTED, 700))
		moves_strip.add_child(b)


func _refresh_cards() -> void:
	if game == null or cards.is_empty():
		return
	var start := {1: 8, 2: 2, 3: 2, 4: 2, 5: 1}
	var have := [{1: 0, 2: 0, 3: 0, 4: 0, 5: 0}, {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}]
	for s in 64:
		var p := game.board.sq[s]
		if p and (p & 7) != ChessBoard.KING:
			have[p >> 3][p & 7] += 1
	var mat := [game.board.material(0), game.board.material(1)]
	for c in 2:
		var opp := c ^ 1
		var text := ""
		for t in [5, 4, 3, 2, 1]:
			var missing: int = maxi(0, start[t] - have[opp][t])
			for k in missing:
				text += UI.PIECE_GLYPH[t]
		var diff: int = mat[c] - mat[opp]
		if diff > 0:
			text += "  +%d" % diff
		cards[c].set_captures(text)


func _process(_dt: float) -> void:
	if game == null or cards.is_empty():
		return
	var timed := game.is_timed()
	for c in 2:
		cards[c].set_clock(game.clocks[c], timed)


func _on_promotion(_color: int) -> void:
	ask_promotion(main, game)


## Piece picker for a pawn reaching the last rank. Also used by puzzles and lessons.
static func ask_promotion(main, game: ChessGame) -> void:
	var d := Dialog.new(main, "Promote to")
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in [5, 4, 3, 2]:
		var b := UI.button(UI.PIECE_GLYPH[t], "primary" if t == 5 else "secondary", "", 84)
		b.custom_minimum_size = Vector2(84, 84)
		b.add_theme_font_size_override("font_size", 50)
		var pt: int = t
		b.pressed.connect(func():
			d.close()
			game.choose_promotion(pt))
		row.add_child(b)
	d.add_content(row)
	d.add_button("Cancel", "ghost", func(): game.choose_promotion(0))
	d.open()


# --- results -------------------------------------------------------------------------

func _on_ended(res: Dictionary) -> void:
	if game.mode == "puzzle":
		return
	for c in cards:
		c.set_active(false)
		c.set_thinking(false)
	_fill_actions()
	var winner: int = res["winner"]
	var me := game.local_color
	var score := 0.5 if winner < 0 else (1.0 if winner == me else 0.0)
	var outcome := ""
	if game.mode == "local":
		outcome = "draw" if winner < 0 else "win"
	else:
		outcome = "draw" if winner < 0 else ("win" if winner == me else "loss")
	status_label.text = _reason_text(res)
	var rank_info := {}
	if game.mode == "ranked":
		rank_info = Profile.apply_ranked(int(game.players[me ^ 1].get("rating", 800)), score)
	elif game.mode == "bot":
		Profile.apply_casual(score, str(game.players[me ^ 1].get("id", "")))
	else:
		if game.mode == "online" or game.mode == "local":
			Profile.unlock("friend")
		Profile.bump_quest("games")
		Profile.mark_played()
		Profile.save()
	if score == 1.0 and game.mode != "local":
		Profile.unlock("first_win")
	await get_tree().create_timer(1.1 if res["reason"] == "checkmate" else 0.5).timeout
	if outcome == "win" or game.mode == "local" and winner >= 0:
		Sfx.play("win")
		main.view.celebrate()
	elif outcome == "loss":
		Sfx.play("lose")
	else:
		Sfx.play("draw")
	_show_result(res, outcome, rank_info)


func _reason_text(res: Dictionary) -> String:
	var r: String = res["reason"]
	var w: int = res["winner"]
	if w < 0:
		return "Draw by " + r
	var who := "White" if w == 0 else "Black"
	return "%s wins by %s" % [who, r]


func _show_result(res: Dictionary, outcome: String, rank_info: Dictionary) -> void:
	var winner: int = res["winner"]
	var title := "DRAW"
	var col := UI.INFO
	if game.mode == "local" and winner >= 0:
		title = ("WHITE" if winner == 0 else "BLACK") + " WINS"
		col = UI.ACCENT
	elif outcome == "win":
		title = "VICTORY"
		col = UI.ACCENT
	elif outcome == "loss":
		title = "DEFEAT"
		col = UI.BAD
	var d := Dialog.new(main, title, _reason_text(res))
	var t: Label = d.body.get_child(0)
	t.add_theme_color_override("font_color", col)
	t.add_theme_font_size_override("font_size", 46)
	if game.mode == "ranked" and not rank_info.is_empty():
		d.add_content(_rating_block(rank_info))
	var acc_box := UI.vbox(6)
	d.add_content(acc_box)
	if game.sans.size() >= 2:
		var prog := ProgressBar.new()
		prog.custom_minimum_size = Vector2(0, 10)
		var lab := UI.label("Analyzing your game...", 18, UI.MUTED, 700)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		acc_box.add_child(lab)
		acc_box.add_child(prog)
		_run_review(acc_box, prog, lab, outcome)
	if game.mode == "ranked":
		d.add_button("Next Match", "primary", main.show_ranked_queue)
	elif game.mode == "bot":
		var opp: Dictionary = game.players[game.local_color ^ 1]
		var my_color := game.local_color ^ 1
		d.add_button("Rematch", "primary", func(): main.start_bot(Bot.persona(str(opp.get("id", ""))), my_color, game.tc_base, game.tc_inc))
	elif game.mode == "local":
		d.add_button("Play Again", "primary", func(): main.start_local(game.tc_base, game.tc_inc))
	elif game.mode == "online" and Net.is_host and Net.is_connected:
		d.add_button("Rematch", "primary", main.online_rematch)
	d.add_button("Review Game", "secondary", func(): _enter_review(-1)).disabled = false
	d.add_button("Main Menu", "ghost", main.show_menu)
	d.open()


func _rating_block(info: Dictionary) -> Control:
	var v := UI.vbox(6)
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var em := RankEmblem.new(info["old"], 74)
	row.add_child(em)
	var col := UI.vbox(0)
	var num := UI.label(str(info["old"]), 44, Color.WHITE, 900)
	col.add_child(num)
	var delta: int = info["delta"]
	var dl := UI.label(("+%d" % delta) if delta >= 0 else str(delta), 26, UI.GOOD if delta >= 0 else UI.BAD, 900)
	col.add_child(dl)
	row.add_child(col)
	v.add_child(row)
	var tier_l := UI.label(Ranks.tier_name(info["old"]), 22, Ranks.tier(info["old"])["glow"], 900)
	tier_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tier_l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	v.add_child(bar)
	var nxt_l := UI.label("", 17, UI.MUTED, 700)
	nxt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nxt_l)
	var update := func(r: int):
		num.text = str(r)
		em.rating = r
		var lo := Ranks.prev_threshold(r)
		var hi := Ranks.next_threshold(r)
		if hi > 0:
			bar.min_value = lo
			bar.max_value = hi
			bar.value = r
			bar.add_theme_stylebox_override("fill", UI.box(Ranks.tier(r)["glow"], 7))
			nxt_l.text = "%d to %s" % [hi - r, Ranks.tier_name(hi)]
		else:
			bar.value = bar.max_value
			nxt_l.text = "Top tier!"
	update.call(info["old"])
	var placement := Profile.placement_left()
	if placement > 0:
		nxt_l.text = "Placement: %d match%s left" % [placement, "" if placement == 1 else "es"]
	# Count the rating up/down with ticks, then celebrate tier changes.
	var tw := create_tween()
	tw.tween_interval(0.6)
	var last := [int(info["old"])]
	tw.tween_method(func(x: float):
		var r := roundi(x)
		if r != last[0]:
			last[0] = r
			update.call(r)
			Sfx.play("tick", -6.0, 0.02)
		, float(info["old"]), float(info["new"]), clampf(absf(delta) * 0.04, 0.4, 1.4)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		tier_l.text = Ranks.tier_name(info["new"])
		tier_l.add_theme_color_override("font_color", Ranks.tier(info["new"])["glow"])
		if info["tier_up"] or (info["div_change"] and delta > 0):
			Sfx.play("rankup")
			main.view.celebrate()
			var big := "PROMOTED!" if info["tier_up"] else "RANK UP!"
			main.toast("%s  %s" % [big, Ranks.tier_name(info["new"])], Ranks.tier(info["new"])["glow"], "crown")
			em.pivot_offset = em.size * 0.5
			var pt := em.create_tween()
			pt.tween_property(em, "scale", Vector2(1.35, 1.35), 0.18)
			pt.tween_property(em, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		elif info["div_change"] and delta < 0:
			main.toast("Demoted to %s. Win it back!" % Ranks.tier_name(info["new"]), UI.BAD, "chart"))
	return v


func _run_review(box: VBoxContainer, prog: ProgressBar, lab: Label, outcome: String) -> void:
	review = GameReview.new(game.fens, game.ucis, game.sans)
	review.progress.connect(func(a, n):
		if is_instance_valid(prog):
			prog.max_value = n
			prog.value = a)
	await review.run()
	if review.cancelled or not is_instance_valid(box):
		return
	var me := game.local_color
	var sm := review.summary(me)
	# Very short games (early resignations) say little about accuracy.
	if game.mode != "local" and game.sans.size() >= 20:
		Profile.record_accuracy(sm["accuracy"])
		if outcome == "win" and sm["accuracy"] >= 90.0:
			Profile.unlock("accurate")
	for c in box.get_children():
		c.queue_free()
	var head := UI.label("Accuracy %d%%" % roundi(sm["accuracy"]) if game.mode != "local" else "White %d%%  ·  Black %d%%" % [roundi(review.summary(0)["accuracy"]), roundi(review.summary(1)["accuracy"])], 26, Color.WHITE, 900)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	for k in ["great", "best", "inaccuracy", "mistake", "blunder"]:
		var n: int = sm["counts"][k]
		var l := UI.label("%s %d %s" % [GameReview.CLASS_MARK[k], n, k.capitalize()], 17, GameReview.CLASS_COLORS[k], 800)
		grid.add_child(l)
	box.add_child(grid)
	var lesson := UI.label(Coach.lesson(sm["counts"]["blunder"], sm["counts"]["mistake"], sm["accuracy"], outcome == "win"), 17, Color("#cfe3ff"), 700)
	lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lesson.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lesson)
	UI.pop_in(box)


# --- review mode ------------------------------------------------------------------------

func _enter_review(ply: int) -> void:
	if game.running:
		return
	if review_bar == null:
		review_bar = UI.vbox(6)
		var row := UI.hbox(8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for it in [["first", func(): _review_goto(-1)], ["back", func(): _review_goto(review_ply - 1)],
				["forward", func(): _review_goto(review_ply + 1)], ["last", func(): _review_goto(game.sans.size() - 1)]]:
			var b := UI.icon_button(it[0], "", 58)
			b.pressed.connect(it[1])
			row.add_child(b)
		var narrow: bool = not main.portrait and clampf(main.logical_size().x * 0.33, 330, 470) < 440
		var key := UI.button("" if narrow else "Key moment", "info", "search", 58)
		key.pressed.connect(func():
			if review and review.done:
				var k: int = review.summary(game.local_color)["key_ply"]
				if k >= 0:
					_review_goto(k)
				else:
					main.toast("No big mistakes to review!", UI.GOOD))
		row.add_child(key)
		review_bar.add_child(row)
		if panel:
			(panel.get_child(0) as VBoxContainer).add_child(review_bar)
			(panel.get_child(0) as VBoxContainer).move_child(review_bar, (panel.get_child(0) as VBoxContainer).get_child_count() - 2)
		else:
			var bottom := get_node("Bottom") as VBoxContainer
			bottom.add_child(review_bar)
			bottom.move_child(review_bar, 1)
		_place()
	if review == null or not review.done:
		status_label.text = "Analysis still running... arrows appear when it's done."
	_review_goto(ply if ply >= -1 else game.sans.size() - 1)


func _review_goto(ply: int) -> void:
	if game.running:
		return
	ply = clampi(ply, -1, game.sans.size() - 1)
	review_ply = ply
	var b := ChessBoard.new(game.fens[ply + 1])
	main.view.sync(b)
	main.view.interactive = 0
	main.view.clear_arrows()
	main.view.set_check(b.king_sq[b.side] if b.in_check() else -1)
	for i in _move_buttons.size():
		var mb := _move_buttons[i]
		var c := UI.TEXT
		if review and review.done and i < review.classes.size():
			c = GameReview.CLASS_COLORS[review.classes[i]]
		mb.add_theme_color_override("font_color", c)
		mb.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.14), 8) if i == ply else StyleBoxEmpty.new())
	if ply < 0:
		main.view.set_last_move(-1, -1)
		status_label.text = "Start position"
		return
	var u: String = game.ucis[ply]
	var a := ChessBoard.sq_from_name(u.substr(0, 2))
	var t := ChessBoard.sq_from_name(u.substr(2, 2))
	main.view.set_last_move(a, t)
	Sfx.play("move", -8.0)
	if review and review.done:
		var cls: String = review.classes[ply]
		var best: String = review.evals[ply]["best"]
		var prev := ChessBoard.new(game.fens[ply])
		var text := "%s  %s  %s" % [game.sans[ply], GameReview.CLASS_MARK[cls], cls.capitalize()]
		if best != "" and best != u and cls in ["inaccuracy", "mistake", "blunder", "good"]:
			var bm := prev.move_from_uci(best)
			if bm:
				text += "\nBest was %s" % prev.san(bm)
				main.view.show_arrow(ChessBoard.sq_from_name(best.substr(0, 2)), ChessBoard.sq_from_name(best.substr(2, 2)), Color(0.3, 0.95, 0.5, 0.85))
		var v: float = review.evals[ply + 1]["v"]
		text += "   (eval %s)" % _eval_text(v)
		status_label.text = text
		status_label.add_theme_color_override("font_color", GameReview.CLASS_COLORS[cls])
	else:
		status_label.text = game.sans[ply]


func _eval_text(v: float) -> String:
	if absf(v) >= 2900.0:
		return "mate"
	return "%+.1f" % (v / 100.0)


func _exit_tree() -> void:
	if review:
		review.cancelled = true
