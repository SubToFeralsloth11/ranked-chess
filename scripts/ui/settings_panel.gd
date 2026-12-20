class_name SettingsPanel
extends Dialog
## Sound, visuals and gameplay options.

func _init(m, in_game: bool) -> void:
	super(m, "Settings")
	var v := UI.vbox(12)
	v.add_child(_slider("Volume", "volume", 0.0, 1.0, 0.05))
	v.add_child(_slider("Animation speed", "anim_speed", 0.5, 2.0, 0.1))
	v.add_child(_toggle("Show legal moves", "legal"))
	v.add_child(_toggle("Pass & Play: turn board each move", "autorotate"))
	v.add_child(UI.label("Graphics", 18, UI.MUTED, 800))
	var qs := ["auto", "low", "medium", "high"]
	var cur: String = Profile.setting("quality")
	v.add_child(BotsScreen._segmented(["Auto", "Low", "Medium", "High"], maxi(0, qs.find(cur)), func(i):
		Profile.set_setting("quality", qs[i])
		main.apply_settings()))
	var eng := UI.label("Engine: " + Brain.source_name(), 15, UI.MUTED, 700)
	v.add_child(eng)
	add_content(v)
	if in_game:
		add_button("Quit to menu", "danger", func(): main.show_menu())
	add_button("Done", "primary", Callable())
	open()


func open() -> void:
	main.overlay.add_child.call_deferred(self)
	await ready
	dim.modulate.a = 0.0
	dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	UI.pop_in(card)


func _slider(text: String, key: String, lo: float, hi: float, step: float) -> Control:
	var v := UI.vbox(4)
	v.add_child(UI.label(text, 18, UI.MUTED, 800))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Profile.setting(key))
	s.custom_minimum_size = Vector2(0, 40)
	s.value_changed.connect(func(x):
		Profile.set_setting(key, x)
		main.apply_settings()
		if key == "volume":
			Sfx.play("move"))
	v.add_child(s)
	return v


func _toggle(text: String, key: String) -> Control:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(Profile.setting(key))
	c.custom_minimum_size = Vector2(0, 48)
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(on):
		Profile.set_setting(key, on)
		main.apply_settings())
	return c
