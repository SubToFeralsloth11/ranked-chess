extends Node
## Sound effects with a small voice pool and slight pitch variation so
## repeated moves never sound mechanical.

const NAMES := ["move", "move2", "capture", "castle", "check", "promote", "select", "illegal", "click", "hover",
	"start", "win", "lose", "draw", "rankup", "tick", "clock", "correct", "wrong", "notify", "whoosh"]

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)


func play(name: String, volume_db: float = 0.0, pitch_jitter: float = 0.04) -> void:
	var s: AudioStream = _streams.get(name)
	if s == null:
		return
	var vol: float = Profile.setting("volume")
	if vol <= 0.001:
		return
	if name == "move":
		s = _streams["move" if randf() < 0.5 else "move2"]
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	p.volume_db = volume_db + linear_to_db(vol)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()
