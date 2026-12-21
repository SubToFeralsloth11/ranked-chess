class_name LessonHud
extends BoardSideHud
## Plays one Learn Chess lesson step by step on the 3D board.

var game: ChessGame
var lesson_idx := 0
var step_idx := 0
var _step: Dictionary
var _done := false
var _title: Label
var _counter: Label
var _bar: ProgressBar
var _text: Label
var _feedback: Label
var _hint_btn: Button
var _next: Button
var _advance_token := 0


func _init(m, lesson: int) -> void:
	super(m)
	game = m.game
	lesson_idx = lesson


func _ready() -> void:
	game.puzzle_feedback.connect(_on_feedback)
	super()
	load_step(0)


func _exit_tree() -> void:
	super()
	if game.puzzle_feedback.is_connected(_on_feedback):
		game.puzzle_feedback.disconnect(_on_feedback)


func lesson() -> Dictionary:
	return Lessons.LIST[lesson_idx]


func _build(card: PanelContainer) -> void:
	var v := UI.vbox(12)
	card.add_child(v)
	var head := UI.hbox(10)
	var back := UI.icon_button("back", "Lessons", 52, "ghost")
	back.pressed.connect(main.show_learn)
	head.add_child(back)
	var hv := UI.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = UI.label("", 26, Color.WHITE, 900)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hv.add_child(_title)
	_counter = UI.label("", 16, UI.ACCENT, 800)
	hv.add_child(_counter)
	head.add_child(hv)
	v.add_child(head)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 10)
	_bar.show_percentage = false
	v.add_child(_bar)
	_text = UI.label("", 22, UI.TEXT, 800)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_text)
	_feedback = UI.label("", 20, UI.GOOD, 900)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_feedback)
	auto_hide.append(_feedback)
	if not main.portrait:
		v.add_child(UI.spacer())
	var row := UI.hbox(10)
	v.add_child(row)
	var retry := UI.button("" if card_width() < 440 else "Retry", "ghost", "undo", 60)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.pressed.connect(func(): load_step(step_idx))
	row.add_child(retry)
	_hint_btn = UI.button("" if card_width() < 440 else "Hint", "secondary", "bulb", 60)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_hint)
	row.add_child(_hint_btn)
	_next = UI.button("Next", "primary", "forward", 60)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_on_next)
	row.add_child(_next)
	if not _step.is_empty():
		_show_step()


func load_step(i: int) -> void:
	_advance_token += 1
	step_idx = i
	_step = lesson()["steps"][i]
	_done = _step["kind"] == "info"
	var me := {"kind": "human", "name": Profile.data["name"], "rating": 0, "color": "#f5c542", "id": "me"}
	var other := {"kind": "puzzle", "name": "Lesson", "rating": 0}
	var side := ChessBoard.new(_step["fen"]).side
	var players := [me, other] if side == ChessBoard.WHITE else [other, me]
	var pz := {"moves": _step.get("moves", [])}
	if _step["kind"] == "stars":
		pz["stars"] = _step["stars"]
	elif _step["kind"] == "any":
		pz["any"] = true
	game.setup({"mode": "puzzle", "players": players, "fen": _step["fen"], "puzzle": pz, "base": -1.0, "intro": false}, main.view)
	if _done:
		game.running = false
		game._update_interactive()
	main.view.set_orientation(ChessBoard.WHITE, false)
	main.view._t_pitch = 55.0
	_show_step()
	relayout()


func _show_step() -> void:
	if _title == null:
		return
	var l := lesson()
	var n: int = l["steps"].size()
	_title.text = "%s  %s" % [l["glyph"], l["title"]]
	_counter.text = "Step %d of %d" % [step_idx + 1, n]
	_bar.max_value = n
	_bar.value = step_idx + (1 if _done else 0)
	_text.text = _step["text"]
	_feedback.text = ""
	_hint_btn.visible = _step["kind"] == "moves"
	_set_next_ready(_done)


func _set_next_ready(ready: bool) -> void:
	_next.disabled = not ready
	_next.modulate.a = 1.0 if ready else 0.45


func _hint() -> void:
	if _step.get("kind") != "moves" or not game.running:
		return
	var u: String = _step["moves"][game.puzzle_idx]
	main.view.show_arrow(ChessBoard.sq_from_name(u.substr(0, 2)), ChessBoard.sq_from_name(u.substr(2, 2)), Color(0.35, 0.75, 1.0, 0.75))


func _on_feedback(ok: bool, done: bool) -> void:
	if done:
		_done = true
		_bar.value = step_idx + 1
		_feedback.text = ["Perfect!", "Great job!", "Nailed it!", "Excellent!"].pick_random()
		_feedback.add_theme_color_override("font_color", UI.GOOD)
		Sfx.play("correct")
		main.view.celebrate()
		_set_next_ready(true)
		_pulse(_next)
		relayout()
		# Move on by itself after a moment; Next skips the wait.
		_advance_token += 1
		var tok := _advance_token
		await get_tree().create_timer(1.6).timeout
		if tok == _advance_token and is_inside_tree():
			_on_next()
		return
	if _step["kind"] == "stars":
		_feedback.text = ("Got one! %d to go." % main.view.stars_left()) if ok else ""
		_feedback.add_theme_color_override("font_color", UI.ACCENT)
	elif ok:
		_feedback.text = "Good! Keep going..."
		_feedback.add_theme_color_override("font_color", UI.GOOD)
	else:
		_feedback.text = "Not quite. Try again!"
		_feedback.add_theme_color_override("font_color", UI.BAD)
	relayout()


func _on_next() -> void:
	if not _done:
		return
	_advance_token += 1
	if step_idx + 1 < lesson()["steps"].size():
		Sfx.play("whoosh", -6.0)
		load_step(step_idx + 1)
		return
	_finish_lesson()


func _finish_lesson() -> void:
	var stars := Lessons.complete(lesson_idx)
	Sfx.play("win", -4.0)
	var more := lesson_idx + 1 < Lessons.LIST.size()
	var text := "You finished %s." % lesson()["title"]
	if stars > 0:
		text += "  +%d ★" % stars
	if not more:
		text = "You know how to play chess! Now test it against Pip in Play Bots."
	var d := Dialog.new(main, "Lesson complete!", text)
	if more:
		var nxt: Dictionary = Lessons.LIST[lesson_idx + 1]
		d.add_button("Next: %s" % nxt["title"], "primary", func(): main.start_lesson(lesson_idx + 1))
	else:
		d.add_button("Play Pip", "primary", func(): main.start_bot(Bot.persona("pip"), ChessBoard.WHITE, -1.0, 0.0))
	d.add_button("All lessons", "secondary", main.show_learn)
	d.open()


func _pulse(b: Control) -> void:
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.08, 1.08), 0.15)
	tw.tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
