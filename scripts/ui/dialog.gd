class_name Dialog
extends Control
## Modal card over a dimmed screen. Buttons close it and run their callback.

var main
var card: PanelContainer
var body: VBoxContainer
var buttons: VBoxContainer
var dim: ColorRect
var scroll: TouchScroll


func _init(m, title: String, text: String = "") -> void:
	main = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	card = UI.panel(UI.PANEL, 24, 22)
	center.add_child(card)
	scroll = TouchScroll.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	body = UI.vbox(12)
	body.custom_minimum_size = Vector2(minf(460, m.logical_size().x - 40), 0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var t := UI.label(title, 30, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(t)
	if text != "":
		var l := UI.label(text, 20, UI.MUTED, 600)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(l)
	buttons = UI.vbox(10)
	body.add_child(buttons)


func add_content(c: Control) -> void:
	body.add_child(c)
	body.move_child(buttons, -1)


func add_button(text: String, kind: String, cb: Callable, close: bool = true) -> Button:
	var b := UI.button(text, kind, "", 60)
	b.pressed.connect(func():
		if close:
			self.close()
		if cb.is_valid():
			cb.call())
	buttons.add_child(b)
	return b


func open() -> void:
	main.overlay.add_child(self)
	dim.modulate.a = 0.0
	dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	_fit()
	body.minimum_size_changed.connect(_fit)
	await get_tree().process_frame
	UI.pop_in(card)


## Card grows with its content up to the screen height, then scrolls.
func _fit() -> void:
	var h := body.get_combined_minimum_size().y
	var room: float = main.logical_size().y - 90.0
	scroll.custom_minimum_size = Vector2(body.custom_minimum_size.x, minf(h, room))


func close() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)
