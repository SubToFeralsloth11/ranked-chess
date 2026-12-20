class_name UI
## Small UI kit: theme, styled panels, buttons with tactile feedback, labels.

const BG := Color("#14151c")
const PANEL := Color("#1d1f2b")
const PANEL_2 := Color("#262938")
const LINE := Color("#343850")
const TEXT := Color("#f1f2f6")
const MUTED := Color("#9aa0b8")
const ACCENT := Color("#f5c542")
const GOOD := Color("#4ade80")
const BAD := Color("#f87171")
const INFO := Color("#60a5fa")
const PIECE_GLYPH := ["", "♟", "♞", "♝", "♜", "♛", "♚"]

static var _font: FontVariation
static var _bold: FontVariation
static var _black: FontVariation
static var _theme: Theme


static func font(weight: int = 600) -> Font:
	if _font == null:
		var base: FontFile = load("res://assets/fonts/Nunito.ttf")
		var sym: FontFile = load("res://assets/fonts/ChessSymbols.ttf")
		base.fallbacks = [sym]
		var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
		_font = FontVariation.new()
		_font.base_font = base
		_font.variation_opentype = {wght: 600}
		_bold = FontVariation.new()
		_bold.base_font = base
		_bold.variation_opentype = {wght: 800}
		_black = FontVariation.new()
		_black.base_font = base
		_black.variation_opentype = {wght: 900}
	if weight >= 900:
		return _black
	if weight >= 750:
		return _bold
	return _font


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font(600)
	t.default_font_size = 22
	t.set_color("font_color", "Label", TEXT)
	var normal := box(PANEL_2, 14)
	var hover := box(PANEL_2.lightened(0.08), 14)
	var pressed := box(PANEL_2.darkened(0.15), 14)
	var disabled := box(PANEL_2.darkened(0.3), 14)
	for st in [normal, hover, pressed, disabled]:
		st.content_margin_left = 18
		st.content_margin_right = 18
		st.content_margin_top = 10
		st.content_margin_bottom = 10
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.3))
	t.set_font("font", "Button", font(800))
	t.set_font_size("font_size", "Button", 22)
	t.set_constant("h_separation", "Button", 10)
	t.set_constant("icon_max_width", "Button", 30)
	var le := box(Color("#101118"), 12, LINE, 2)
	le.content_margin_left = 16
	le.content_margin_right = 16
	le.content_margin_top = 10
	le.content_margin_bottom = 10
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", box(Color("#101118"), 12, ACCENT, 2))
	t.set_font("font", "LineEdit", font(800))
	t.set_font_size("font_size", "LineEdit", 30)
	t.set_color("font_color", "LineEdit", TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.18)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("scroll", "HScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("grabber", "HScrollBar", sb)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 18))
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color("#101118")
	slider.set_corner_radius_all(6)
	slider.content_margin_top = 6
	slider.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", slider)
	var fill := slider.duplicate()
	fill.bg_color = ACCENT
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("#101118")
	pb_bg.set_corner_radius_all(8)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = ACCENT
	pb_fill.set_corner_radius_all(8)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	t.set_font("normal_font", "RichTextLabel", font(600))
	t.set_font("bold_font", "RichTextLabel", font(800))
	t.set_font_size("normal_font_size", "RichTextLabel", 20)
	t.set_font_size("bold_font_size", "RichTextLabel", 20)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font("font", "CheckButton", font(700))
	t.set_font_size("font_size", "CheckButton", 22)
	t.set_font("font", "OptionButton", font(800))
	_theme = t
	return t


static func box(c: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.corner_detail = 8
	s.anti_aliasing = true
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s


static func panel(c: Color = PANEL, radius: int = 18, pad: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(c, radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", s)
	return p


static func label(text: String, size: int = 22, color: Color = TEXT, weight: int = 600) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func icon(name: String) -> Texture2D:
	return load("res://assets/icons/%s.svg" % name)


## Big tactile button. kind: primary | secondary | ghost | danger | good
static func button(text: String, kind: String = "secondary", icon_name: String = "", height: int = 64) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	if icon_name != "":
		b.icon = icon(icon_name)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", int(height * 0.48))
	var c := PANEL_2
	var fc := TEXT
	match kind:
		"primary":
			c = ACCENT
			fc = Color("#1b1404")
		"good":
			c = Color("#22c55e")
			fc = Color("#05210f")
		"danger":
			c = Color("#ef4444")
			fc = Color.WHITE
		"ghost":
			c = Color(1, 1, 1, 0.06)
		"info":
			c = Color("#3b82f6")
			fc = Color.WHITE
	var n := box(c, 16)
	n.content_margin_left = 20
	n.content_margin_right = 20
	if kind == "primary" or kind == "good":
		n.border_width_bottom = 5
		n.border_color = c.darkened(0.35)
		n.shadow_color = Color(c.r, c.g, c.b, 0.35)
		n.shadow_size = 12
	elif kind != "ghost":
		n.border_width_bottom = 4
		n.border_color = c.darkened(0.4)
	var h := n.duplicate()
	h.bg_color = c.lightened(0.1)
	var p := n.duplicate()
	p.bg_color = c.darkened(0.1)
	p.border_width_bottom = 1
	p.content_margin_top = 3
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", n)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_color_override("font_disabled_color", Color(fc, 0.4))
	b.add_theme_color_override("icon_disabled_color", Color(fc, 0.4))
	b.add_theme_font_size_override("font_size", clampi(int(height * 0.36), 18, 30))
	add_feedback(b)
	return b


static func icon_button(icon_name: String, tooltip: String = "", size: int = 60, kind: String = "secondary") -> Button:
	var b := button("", kind, icon_name, size)
	b.custom_minimum_size = Vector2(size, size)
	b.tooltip_text = tooltip
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", int(size * 0.5))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(st)
		s.content_margin_left = 6
		s.content_margin_right = 6
	return b


static func add_feedback(b: BaseButton) -> void:
	b.mouse_entered.connect(func():
		if not b.disabled:
			Sfx.play("hover", -8.0))
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(0.95, 0.95), 0.06))
	b.button_up.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.pressed.connect(func(): Sfx.play("click", -2.0))


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func spacer(expand: bool = true) -> Control:
	var c := Control.new()
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func avatar(text: String, color: Color, size: int = 56) -> Control:
	var p := PanelContainer.new()
	var s := box(color, size / 2)
	s.border_color = color.lightened(0.35)
	s.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := label(text, int(size * 0.5), Color("#15161c"), 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func fmt_clock(t: float) -> String:
	if t < 0:
		return "∞"
	t = maxf(t, 0.0)
	if t < 10.0:
		return "%d.%d" % [int(t), int(fmod(t, 1.0) * 10)]
	var m := int(t) / 60
	var s := int(t) % 60
	return "%d:%02d" % [m, s]


static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.92, 0.92)
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
