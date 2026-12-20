extends Node
## Room-code multiplayer over WebRTC (PeerJS) in the browser.
## Host gets a 5-letter code; the guest types it to connect peer to peer.

signal hosting(code: String)
signal connected
signal message(msg: Dictionary)
signal closed
signal failed(reason: String)

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var code := ""
var is_host := false
var is_connected := false
var _active := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func available() -> bool:
	if not OS.has_feature("web"):
		return false
	return JavaScriptBridge.eval("(window.rcNet && window.rcNet.available()) ? 1 : 0", true) == 1


static func make_code() -> String:
	var s := ""
	for i in 5:
		s += ALPHABET[randi() % ALPHABET.length()]
	return s


func host() -> void:
	if not available():
		failed.emit("Online play works in the browser version.")
		return
	code = make_code()
	is_host = true
	is_connected = false
	_active = true
	JavaScriptBridge.eval("window.rcNet.host(%s)" % JSON.stringify(code), true)


func join(room: String) -> void:
	if not available():
		failed.emit("Online play works in the browser version.")
		return
	code = room.strip_edges().to_upper()
	is_host = false
	is_connected = false
	_active = true
	JavaScriptBridge.eval("window.rcNet.join(%s)" % JSON.stringify(code), true)


func send(msg: Dictionary) -> void:
	if _active and is_connected:
		JavaScriptBridge.eval("window.rcNet.send(%s)" % JSON.stringify(JSON.stringify(msg)), true)


func leave() -> void:
	if OS.has_feature("web") and _active:
		JavaScriptBridge.eval("window.rcNet.close()", true)
	_active = false
	is_connected = false
	code = ""


func _process(_dt: float) -> void:
	if not _active:
		return
	var raw = JavaScriptBridge.eval("window.rcNet.take()", true)
	if raw == null:
		return
	var events = JSON.parse_string(str(raw))
	if not events is Array:
		return
	for e in events:
		var ev = JSON.parse_string(e)
		if not ev is Dictionary:
			continue
		match ev.get("t", ""):
			"hosting":
				hosting.emit(code)
			"connected":
				is_connected = true
				connected.emit()
			"data":
				var m = JSON.parse_string(str(ev.get("d", "")))
				if m is Dictionary:
					message.emit(m)
			"closed":
				is_connected = false
				closed.emit()
			"error":
				var kind := str(ev.get("d", ""))
				if kind == "unavailable-id" and is_host:
					host()  # code collision: pick another
				else:
					failed.emit(_explain(kind))


func _explain(kind: String) -> String:
	match kind:
		"peer-unavailable":
			return "No room with that code. Check the code and try again."
		"network", "server-error", "socket-error", "socket-closed":
			return "Can't reach the matchmaking server. Check your internet connection."
		"browser-incompatible":
			return "This browser doesn't support online play."
		"disconnected":
			return "Lost connection to the server."
	return "Connection problem (%s)." % kind
