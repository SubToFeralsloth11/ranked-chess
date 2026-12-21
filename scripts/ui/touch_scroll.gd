class_name TouchScroll
extends ScrollContainer
## ScrollContainer that scrolls by dragging anywhere inside it, including on
## buttons and panels, with fling momentum. A press that turns into a drag
## cancels the button under the finger, so scrolling never triggers a tap.

const SLOP := 12.0          # logical pixels before a press becomes a drag
const FRICTION := 5.0       # momentum decay per second

var _tracking := false
var _dragging := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _scroll_start := Vector2.ZERO
var _vel := Vector2.ZERO
var _last_t := 0
var _synth := false
var _fling := Vector2.ZERO


func _init() -> void:
	# The built-in touch drag only works where no child stops the event;
	# this class handles all drags itself.
	scroll_deadzone = 1000000


func _input(event: InputEvent) -> void:
	if _synth or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_tracking = get_global_rect().has_point(event.position) and _owns_point(event.position)
			_dragging = false
			_vel = Vector2.ZERO
			_start = event.position
			_last = event.position
			_last_t = Time.get_ticks_usec()
			_scroll_start = Vector2(scroll_horizontal, scroll_vertical)
		elif _tracking:
			_tracking = false
			if _dragging:
				_dragging = false
				# A finger that stopped before lifting should not fling.
				if Time.get_ticks_usec() - _last_t > 100000:
					_vel = Vector2.ZERO
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _tracking and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var d: Vector2 = event.position - _start
		if not _dragging:
			var along := absf(d.y) if vertical_scroll_mode != SCROLL_MODE_DISABLED else 0.0
			along = maxf(along, absf(d.x) if horizontal_scroll_mode != SCROLL_MODE_DISABLED else 0.0)
			if along < SLOP:
				return
			_dragging = true
			_cancel_press(event.position)
			_start = event.position
			_scroll_start = Vector2(scroll_horizontal, scroll_vertical)
			d = Vector2.ZERO
		var now := Time.get_ticks_usec()
		var dt := maxf((now - _last_t) / 1e6, 0.001)
		var step: Vector2 = event.position - _last
		_vel = _vel.lerp(-step / dt, 0.4)
		_last = event.position
		_last_t = now
		if horizontal_scroll_mode != SCROLL_MODE_DISABLED:
			scroll_horizontal = int(_scroll_start.x - d.x)
		if vertical_scroll_mode != SCROLL_MODE_DISABLED:
			scroll_vertical = int(_scroll_start.y - d.y)
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if _tracking or _vel == Vector2.ZERO:
		return
	_fling += _vel * dt
	if horizontal_scroll_mode != SCROLL_MODE_DISABLED:
		scroll_horizontal += int(_fling.x)
	if vertical_scroll_mode != SCROLL_MODE_DISABLED:
		scroll_vertical += int(_fling.y)
	_fling -= Vector2(int(_fling.x), int(_fling.y))
	_vel *= exp(-FRICTION * dt)
	if _vel.length_squared() < 400.0:
		_vel = Vector2.ZERO
		_fling = Vector2.ZERO


## True when the topmost control at p belongs to this scroll area, so drags
## on a dialog or overlay above it do not scroll the page underneath.
func _owns_point(p: Vector2) -> bool:
	var top := _control_at(get_tree().root, p)
	return top == null or top == self or is_ancestor_of(top)


func _control_at(n: Node, p: Vector2) -> Control:
	# Walk canvas layers from the highest, children from the last drawn.
	var layers: Array = []
	_collect_layers(n, layers)
	layers.sort_custom(func(a, b): return a[0] > b[0])
	for entry in layers:
		var hit := _hit(entry[1], p)
		if hit:
			return hit
	return null


func _collect_layers(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			if c.visible:
				for cc in c.get_children():
					if cc is Control:
						out.append([c.layer, cc])
		elif c is Control:
			if n == get_tree().root or not (n is Control):
				out.append([0, c])
		elif not (c is Control):
			_collect_layers(c, out)


func _hit(c: Control, p: Vector2) -> Control:
	if not c.visible:
		return null
	for i in range(c.get_child_count() - 1, -1, -1):
		var ch := c.get_child(i)
		if ch is Control:
			var h := _hit(ch, p)
			if h:
				return h
	if c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(p):
		return c
	return null


## Moves the pointer off the pressed control and releases it there, so the
## button resets without emitting `pressed`.
func _cancel_press(at: Vector2) -> void:
	_synth = true
	var far := Vector2(-10000, -10000)
	var mm := InputEventMouseMotion.new()
	mm.position = far
	mm.global_position = far
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(mm, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = far
	up.global_position = far
	get_viewport().push_input(up, true)
	var back := InputEventMouseMotion.new()
	back.position = at
	back.global_position = at
	get_viewport().push_input(back, true)
	_synth = false
