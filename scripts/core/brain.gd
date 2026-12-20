extends Node
## Engine front end. In the browser it drives Stockfish 18 (WebAssembly) in a
## Web Worker, so searching never blocks rendering. Elsewhere, or if the
## worker fails to load, it runs the GDScript ChessEngine (on a thread when
## threads exist, otherwise in short slices).
##
## Usage: var res: Dictionary = await Brain.analyze(fen, multipv, depth, time_ms)
## res = {"lines": [{"move", "cp", "mate"}], "depth", "source"}

signal engine_status_changed

class Job:
	extends RefCounted
	signal done(result: Dictionary)
	var fen: String
	var multipv: int
	var depth: int
	var time_ms: int
	var cancelled := false

var _queue: Array[Job] = []
var _current: Job = null
var _web := false
var _sf_state := "none"   # none | loading | ready | failed
var _sf_lines := {}
var _sf_depth := 0
var _sf_load_started := 0
var _thread: Thread = null
var _thread_engine: ChessEngine = null
var _sync_engine := ChessEngine.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_web = OS.has_feature("web")
	if _web:
		_start_stockfish()


func source_name() -> String:
	return "Stockfish 18" if _sf_state == "ready" else "Built-in engine"


func is_strong() -> bool:
	return _sf_state == "ready"


func _start_stockfish() -> void:
	var ok = JavaScriptBridge.eval("(window.rcSF && window.rcSF.init()) ? 1 : 0", true)
	if ok == 1:
		_sf_state = "loading"
		_sf_load_started = Time.get_ticks_msec()
	else:
		_sf_state = "failed"


func analyze(fen: String, multipv: int = 1, depth: int = 12, time_ms: int = 1500) -> Dictionary:
	var j := Job.new()
	j.fen = fen
	j.multipv = maxi(1, multipv)
	j.depth = depth
	j.time_ms = time_ms
	_queue.append(j)
	return await j.done


## Drops queued (not yet started) jobs, e.g. when leaving a game.
func cancel_all() -> void:
	for j in _queue:
		j.cancelled = true
		j.done.emit.call_deferred({"lines": [], "depth": 0, "source": "cancelled"})
	_queue.clear()
	if _current != null:
		_current.cancelled = true
		if _sf_state == "ready" and _web:
			JavaScriptBridge.eval("window.rcSF.send('stop')", true)
		if _thread_engine != null:
			_thread_engine.stop = true


func _process(_dt: float) -> void:
	if _web and _sf_state != "none" and _sf_state != "failed":
		_poll_stockfish()
	if _current == null and not _queue.is_empty():
		if _web and _sf_state == "loading" and Time.get_ticks_msec() - _sf_load_started < 12000:
			return  # give the worker a moment to come up
		_current = _queue.pop_front()
		_begin(_current)
	elif _current != null and _thread != null and not _thread.is_alive():
		var res: Dictionary = _thread.wait_to_finish()
		_thread = null
		_thread_engine = null
		_finish(res)


func _begin(j: Job) -> void:
	if _web and _sf_state == "ready":
		_sf_lines.clear()
		_sf_depth = 0
		var cmds := [
			"setoption name MultiPV value %d" % j.multipv,
			"position fen " + j.fen,
			"go depth %d movetime %d" % [j.depth, j.time_ms],
		]
		for c in cmds:
			JavaScriptBridge.eval("window.rcSF.send(%s)" % JSON.stringify(c), true)
	elif OS.get_thread_caller_id() == OS.get_main_thread_id() and not _web:
		_thread_engine = ChessEngine.new()
		_thread = Thread.new()
		_thread.start(_thread_engine.analyze.bind(j.fen, j.multipv, mini(j.depth, 7), j.time_ms))
	else:
		# Browser without the worker: keep each search short so frames keep flowing.
		var res := _sync_engine.analyze(j.fen, j.multipv, mini(j.depth, 4), mini(j.time_ms, 120))
		_finish.call_deferred(res)


func _finish(res: Dictionary) -> void:
	var j := _current
	_current = null
	res["source"] = source_name()
	if j != null:
		j.done.emit(res)


func _poll_stockfish() -> void:
	var raw = JavaScriptBridge.eval("window.rcSF.take()", true)
	if raw == null:
		return
	var text := str(raw)
	if _sf_state == "loading":
		var failed = JavaScriptBridge.eval("window.rcSF.failed ? 1 : 0", true)
		if failed == 1 or Time.get_ticks_msec() - _sf_load_started > 20000:
			_sf_state = "failed"
			engine_status_changed.emit()
			return
	if text == "":
		return
	for line in text.split("\n", false):
		if _sf_state == "loading" and line == "readyok":
			_sf_state = "ready"
			engine_status_changed.emit()
			continue
		if _current == null:
			continue
		if line.begins_with("info ") and line.contains(" pv ") and line.contains(" score "):
			_parse_info(line)
		elif line.begins_with("bestmove"):
			_finish(_collect(line))


func _parse_info(line: String) -> void:
	var t := line.split(" ", false)
	var depth := 0
	var mpv := 1
	var cp := 0
	var mate := 0
	var move := ""
	var i := 0
	while i < t.size():
		match t[i]:
			"depth":
				depth = t[i + 1].to_int(); i += 1
			"multipv":
				mpv = t[i + 1].to_int(); i += 1
			"score":
				if t[i + 1] == "cp":
					cp = t[i + 2].to_int()
				else:
					mate = t[i + 2].to_int()
					cp = 10000 if mate > 0 else -10000
				i += 2
			"lowerbound", "upperbound":
				return
			"pv":
				move = t[i + 1] if i + 1 < t.size() else ""
				break
		i += 1
	if move == "":
		return
	_sf_depth = maxi(_sf_depth, depth)
	_sf_lines[mpv] = {"move": move, "cp": cp, "mate": mate, "depth": depth}


func _collect(bestline: String) -> Dictionary:
	var lines: Array = []
	for k in _sf_lines:
		lines.append(_sf_lines[k])
	lines.sort_custom(func(a, b): return Bot.line_value(a) > Bot.line_value(b))
	if lines.is_empty():
		var bm := bestline.split(" ", false)
		if bm.size() > 1 and bm[1] != "(none)":
			lines.append({"move": bm[1], "cp": 0, "mate": 0})
	return {"lines": lines, "depth": _sf_depth}
