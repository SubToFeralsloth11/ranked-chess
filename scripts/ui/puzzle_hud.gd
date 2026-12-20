class_name PuzzleHud
extends Control
## Tactics trainer: rated puzzles near your puzzle rating, hints, streaks.

static var _puzzles: Array = []

var main
var game: ChessGame
var puzzle: Dictionary
var panel: PanelContainer
var _title: Label
var _prompt: Label
var _info: Label
var _lesson: Label
var _rating: Label
var _streak: Label
var _buttons: HBoxContainer
var _next: Button
var _hint_step := 0
var _counted := false
var _built_portrait := -1


static func all_puzzles() -> Array:
	if _puzzles.is_empty():
		var f := FileAccess.open("res://data/puzzles.json", FileAccess.READ)
		_puzzles = JSON.parse_string(f.get_as_text())
	return _puzzles


func _init(m) -> void:
	main = m
	game = m.game
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	game.puzzle_feedback.connect(_on_feedback)
	relayout()


func _exit_tree() -> void:
	if game.puzzle_feedback.is_connected(_on_feedback):
		game.puzzle_feedback.disconnect(_on_feedback)


func relayout() -> void:
	var p := 1 if main.portrait else 0
	if p != _built_portrait:
		_built_portrait = p
		_build()
	var s: Vector2 = main.logical_size()
	var m := 14.0
	if main.portrait:
		panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.offset_left = m
		panel.offset_right = -m
		panel.offset_bottom = -m
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(panel):
			return
		main.view.set_board_rect(Rect2(Vector2(0, m), Vector2(s.x, s.y - panel.size.y - m * 3)))
	else:
		var w := clampf(s.x * 0.33, 330, 470)
		panel.position = Vector2(s.x - w - m, m)
		panel.size = Vector2(w, s.y - m * 2)
		main.view.set_board_rect(Rect2(Vector2(m, m), Vector2(s.x - w - m * 3, s.y - m * 2)))


func _build() -> void:
	for c in get_children():
		c.queue_free()
	panel = UI.panel(Color(UI.PANEL, 0.9), 22, 16)
	add_child(panel)
	var v := UI.vbox(10)
	panel.add_child(v)
	var head := UI.hbox(10)
	var back := UI.icon_button("back", "Menu", 52, "ghost")
	back.pressed.connect(main.show_menu)
	head.add_child(back)
	var hv := UI.vbox(0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rating = UI.label("", 24, Color.WHITE, 900)
	hv.add_child(_rating)
	_streak = UI.label("", 16, UI.ACCENT, 800)
	hv.add_child(_streak)
	head.add_child(hv)
	v.add_child(head)
	_title = UI.label("", 26, UI.ACCENT, 900)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_prompt = UI.label("", 22, UI.TEXT, 900)
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_prompt)
	_info = UI.label("", 18, UI.MUTED, 700)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_info)
	_lesson = UI.label("", 18, Color("#cfe3ff"), 700)
	_lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lesson)
	if not main.portrait:
		v.add_child(UI.spacer())
	_buttons = UI.hbox(10)
	v.add_child(_buttons)
	var narrow: bool = not main.portrait and clampf(main.logical_size().x * 0.33, 330, 470) < 440
	var hint := UI.button("" if narrow else "Hint", "secondary", "bulb", 60)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.pressed.connect(_hint)
	_buttons.add_child(hint)
	var sol := UI.button("" if narrow else "Solution", "ghost", "search", 60)
	sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sol.pressed.connect(_solution)
	_buttons.add_child(sol)
	_next = UI.button("Next", "primary", "forward", 60)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(next_puzzle)
	_buttons.add_child(_next)
	_refresh()


func _refresh() -> void:
	if _rating == null:
		return
	_rating.text = "Puzzle rating %d" % int(Profile.data["puzzle_rating"])
	var st := int(Profile.data["puzzle_streak"])
	_streak.text = ("Streak %d  ·  " % st if st > 0 else "") + "%d solved" % int(Profile.data["puzzles_solved"])
	if puzzle.is_empty():
		return
	_title.text = puzzle["title"]
	var side := "White" if ChessBoard.new(puzzle["fen"]).side == 0 else "Black"
	if _prompt.text == "":
		_prompt.text = "%s to move. Find the best move!" % side


func next_puzzle() -> void:
	var list := all_puzzles()
	var pr := int(Profile.data["puzzle_rating"])
	var done: Dictionary = Profile.data["puzzle_done"]
	var target := pr + randi_range(-60, 140)
	var best: Dictionary = {}
	var best_d := INF
	for p in list:
		if done.get(p["id"], false):
			continue
		var d := absf(float(p["rating"]) - target) + randf() * 40.0
		if d < best_d:
			best_d = d
			best = p
	if best.is_empty():
		best = list[randi() % list.size()]
	puzzle = best
	_hint_step = 0
	_counted = false
	if _prompt:
		_prompt.text = ""
		_info.text = ""
		_lesson.text = ""
		_prompt.remove_theme_color_override("font_color")
	var fen: String = puzzle["fen"]
	var solver := ChessBoard.new(fen).side
	var me := {"kind": "human", "name": Profile.data["name"], "rating": int(Profile.data["puzzle_rating"]), "color": "#f5c542", "id": "me"}
	var opp := {"kind": "puzzle", "name": "Puzzle", "rating": int(puzzle["rating"])}
	var players := [me, opp] if solver == 0 else [opp, me]
	game.setup({"mode": "puzzle", "players": players, "fen": fen, "puzzle": puzzle, "base": -1.0, "intro": false}, main.view)
	main.view._t_pitch = 55.0
	Sfx.play("start", -6.0)
	_refresh()
	if main.portrait and panel:
		relayout()


func _hint() -> void:
	if puzzle.is_empty() or not game.running:
		return
	_hint_step += 1
	_count_fail()
	if _hint_step == 1:
		_info.text = "Theme: %s. %s" % [puzzle["theme"], puzzle["hint"]]
	else:
		var u: String = puzzle["moves"][game.puzzle_idx]
		var a := ChessBoard.sq_from_name(u.substr(0, 2))
		main.view.set_hint(a, -1)
		_info.text = "Move the highlighted piece."


func _solution() -> void:
	if puzzle.is_empty() or not game.running:
		return
	_count_fail()
	_prompt.text = "Solution"
	_info.text = "Theme: %s" % puzzle["theme"]
	_lesson.text = puzzle["lesson"]
	await game.puzzle_show_solution()


func _count_fail() -> void:
	if _counted:
		return
	_counted = true
	var d := Profile.apply_puzzle(puzzle["id"], int(puzzle["rating"]), false)
	if d != 0:
		_info.text = "Puzzle rating %d" % d
	_refresh()


func _on_feedback(ok: bool, done: bool) -> void:
	if not ok:
		_prompt.text = "Not quite. Try again!"
		_prompt.add_theme_color_override("font_color", UI.BAD)
		_count_fail()
		return
	if not done:
		_prompt.text = "Good move! Keep going..."
		_prompt.add_theme_color_override("font_color", UI.GOOD)
		Sfx.play("correct", -6.0)
		return
	Sfx.play("correct")
	_prompt.add_theme_color_override("font_color", UI.GOOD)
	if not _counted:
		_counted = true
		var d := Profile.apply_puzzle(puzzle["id"], int(puzzle["rating"]), true)
		_prompt.text = "Solved!  %+d" % d if d != 0 else "Solved!"
		main.view.celebrate()
	else:
		_prompt.text = "Solved (with help)."
	_info.text = "Theme: %s" % puzzle["theme"]
	_lesson.text = puzzle["lesson"]
	_refresh()
	if main.portrait:
		relayout()
	_next.pivot_offset = _next.size * 0.5
	var tw := _next.create_tween()
	tw.tween_property(_next, "scale", Vector2(1.08, 1.08), 0.15)
	tw.tween_property(_next, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
