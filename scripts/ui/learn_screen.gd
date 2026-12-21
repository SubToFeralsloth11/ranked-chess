class_name LearnScreen
extends SidePage
## Lesson list for Learn Chess, with progress and a "start here" marker.


func _init(m) -> void:
	super(m, "Learn Chess")


func build(c: VBoxContainer) -> void:
	var done := Lessons.done_count()
	var total := Lessons.LIST.size()
	var intro := UI.label("Never played before? Start at the top. Each lesson takes about a minute, and every one you finish earns 10 ★.", 18, UI.MUTED, 700)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(intro)
	var prog := UI.hbox(10)
	var bar := ProgressBar.new()
	bar.max_value = total
	bar.value = done
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog.add_child(bar)
	prog.add_child(UI.label("%d/%d" % [done, total], 18, UI.ACCENT, 900))
	c.add_child(prog)
	var next_up := -1
	for i in total:
		if not Lessons.is_done(i):
			next_up = i
			break
	for i in total:
		c.add_child(_lesson_row(i, i == next_up))


func _lesson_row(i: int, highlight: bool) -> Control:
	var l: Dictionary = Lessons.LIST[i]
	var done := Lessons.is_done(i)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 78)
	var bg := UI.PANEL_2 if not highlight else Color(UI.ACCENT, 0.16)
	var n := UI.box(bg, 16, UI.ACCENT if highlight else Color(0, 0, 0, 0), 2 if highlight else 0)
	n.border_width_bottom = 4
	if not highlight:
		n.border_color = bg.darkened(0.4)
	var h := n.duplicate()
	h.bg_color = bg.lightened(0.08)
	var p := n.duplicate()
	p.bg_color = bg.darkened(0.1)
	p.border_width_bottom = 1
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	UI.add_feedback(b)
	b.pressed.connect(func(): main.start_lesson(i))
	var row := UI.hbox(14)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -14
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var av := UI.avatar(l["glyph"], UI.GOOD if done else (UI.ACCENT if highlight else Color("#cbd2e6")), 54)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(av)
	var txt := UI.vbox(0)
	txt.alignment = BoxContainer.ALIGNMENT_CENTER
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.add_child(UI.label("%d. %s" % [i + 1, l["title"]], 22, UI.TEXT, 900))
	var sub := UI.label(l["blurb"], 16, UI.MUTED, 700)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	txt.add_child(sub)
	row.add_child(txt)
	var tag := UI.label("✔" if done else ("START" if highlight else ("%d step" if l["steps"].size() == 1 else "%d steps") % l["steps"].size()), 20 if done else 15, UI.GOOD if done else (UI.ACCENT if highlight else UI.MUTED), 900)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	return b
