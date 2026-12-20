class_name SidePage
extends Control
## Base for menu pages: a scrolling column beside (landscape) or below
## (portrait) the spinning board, with a back button and title.

var main
var title := ""
var col: VBoxContainer
var _built_portrait := -1


func _init(m, t: String) -> void:
	main = m
	title = t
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
	var bg := UI.panel(Color(UI.BG, 0.82), 0, 0)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	if main.portrait:
		for c in [bg, scroll]:
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c.offset_top = s.y * 0.40
	else:
		for c in [bg, scroll]:
			c.anchor_bottom = 1.0
			c.anchor_right = 0.0
			c.offset_right = clampf(s.x * 0.42, 420, 640)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(k, 20)
	scroll.add_child(margin)
	col = UI.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(col)
	var head := UI.hbox(12)
	var back := UI.icon_button("back", "Back", 56, "ghost")
	back.pressed.connect(_on_back)
	head.add_child(back)
	var t := UI.label(title, 34, Color.WHITE, 900)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	col.add_child(head)
	build(col)
	var i := 0
	for c in col.get_children():
		UI.pop_in.call_deferred(c, 0.03 * i)
		i += 1
	main._menu_board_rect()


func rebuild() -> void:
	_built_portrait = -1
	relayout()


func _on_back() -> void:
	main.show_menu()


## Override: fill the column.
func build(_c: VBoxContainer) -> void:
	pass
