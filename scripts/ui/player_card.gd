class_name PlayerCard
extends PanelContainer
## Player strip: avatar, name, rating badge, captured pieces, clock, thinking
## dots and chat bubbles.

var color := 0
var _name: Label
var _sub: Label
var _caps: Label
var _clock: Label
var _clock_panel: PanelContainer
var _think: Label
var _bubble: PanelContainer
var _bubble_label: Label
var _style: StyleBoxFlat
var _clock_style: StyleBoxFlat
var _active := false
var _t := 0.0
var _thinking := false
var _emblem: RankEmblem


func _init(c: int, p: Dictionary, compact: bool) -> void:
	color = c
	_style = UI.box(Color(UI.PANEL, 0.92), 18, Color(0, 0, 0, 0), 2)
	_style.content_margin_left = 12
	_style.content_margin_right = 12
	_style.content_margin_top = 8
	_style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", _style)
	var row := UI.hbox(12)
	add_child(row)
	var nm: String = str(p.get("name", "Player"))
	var av_text := nm.substr(0, 1).to_upper()
	if p.get("kind") == "bot" and p.get("id", "") != "ranked":
		av_text = ["♟", "♞", "♝", "♜", "♛", "♚"][clampi(int(p.get("rating", 400)) / 500, 0, 5)]
	if p.get("kind") == "human" and p.get("id", "") == "me":
		av_text = "★"
	row.add_child(UI.avatar(av_text, Color(str(p.get("color", "#888888"))), 50 if compact else 56))
	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var name_row := UI.hbox(8)
	_name = UI.label(nm, 22, UI.TEXT, 900)
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name)
	_think = UI.label("", 22, UI.ACCENT, 900)
	name_row.add_child(_think)
	info.add_child(name_row)
	var sub_row := UI.hbox(6)
	var rating := int(p.get("rating", 0))
	if rating > 0:
		_emblem = RankEmblem.new(rating, 18)
		sub_row.add_child(_emblem)
	var title := str(p.get("title", ""))
	if p.get("kind") == "human" and p.get("id", "") == "me":
		title = Ranks.tier_name(rating)
	_sub = UI.label(("%d" % rating if rating > 0 else "") + ("  ·  " + title if title != "" else ""), 16, UI.MUTED, 700)
	_sub.clip_text = true
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(_sub)
	info.add_child(sub_row)
	_caps = UI.label("", 18, UI.MUTED, 700)
	_caps.clip_text = true
	info.add_child(_caps)
	_clock_panel = PanelContainer.new()
	_clock_style = UI.box(Color("#0f1016"), 12)
	_clock_style.content_margin_left = 14
	_clock_style.content_margin_right = 14
	_clock_style.content_margin_top = 4
	_clock_style.content_margin_bottom = 4
	_clock_panel.add_theme_stylebox_override("panel", _clock_style)
	_clock_panel.custom_minimum_size = Vector2(112 if not compact else 100, 0)
	_clock = UI.label("--:--", 34 if not compact else 30, UI.TEXT, 900)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_panel.add_child(_clock)
	row.add_child(_clock_panel)
	_bubble = PanelContainer.new()
	var bs := UI.box(Color.WHITE, 14)
	bs.content_margin_left = 12
	bs.content_margin_right = 12
	bs.content_margin_top = 6
	bs.content_margin_bottom = 6
	_bubble.add_theme_stylebox_override("panel", bs)
	_bubble_label = UI.label("", 18, Color("#15161c"), 800)
	_bubble.add_child(_bubble_label)
	_bubble.visible = false
	_bubble.top_level = true
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble)
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_clock(on: bool) -> void:
	_clock_panel.visible = on


func set_clock(t: float, timed: bool) -> void:
	if not timed:
		_clock_panel.visible = false
		return
	_clock.text = UI.fmt_clock(t)
	var low := t < 20.0
	_clock.add_theme_color_override("font_color", UI.BAD if low and _active else (Color("#15161c") if _active else UI.TEXT))


func set_active(on: bool) -> void:
	_active = on
	_style.border_color = UI.ACCENT if on else Color(0, 0, 0, 0)
	_style.shadow_color = Color(UI.ACCENT, 0.25) if on else Color(0, 0, 0, 0)
	_style.shadow_size = 14 if on else 0
	_clock_style.bg_color = Color.WHITE if on else Color("#0f1016")
	pivot_offset = size * 0.5
	if on:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.02, 1.02), 0.1)
		tw.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_thinking(on: bool) -> void:
	_thinking = on
	if not on:
		_think.text = ""


func set_captures(text: String) -> void:
	_caps.text = text
	_caps.visible = text != ""


func say(text: String) -> void:
	_bubble_label.text = text
	_bubble.visible = true
	_bubble.reset_size()
	var r := get_global_rect()
	var below := r.position.y < 200
	_bubble.global_position = Vector2(r.position.x + 70, r.end.y + 6 if below else r.position.y - _bubble.size.y - 6)
	_bubble.modulate.a = 0.0
	_bubble.pivot_offset = Vector2(20, 0 if below else _bubble.size.y)
	_bubble.scale = Vector2(0.7, 0.7)
	var tw := _bubble.create_tween()
	tw.tween_property(_bubble, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(_bubble, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(_bubble, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): _bubble.visible = false)
	Sfx.play("notify", -10.0)


func _process(dt: float) -> void:
	_t += dt
	if _thinking:
		_think.text = ["·", "··", "···"][int(_t * 3.0) % 3]
