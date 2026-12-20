class_name QueueScreen
extends Control
## Ranked matchmaking: a short search animation, then the opponent card.

var main
var _status: Label
var _card_box: VBoxContainer
var _cancelled := false
var _spinner: Label
var _t := 0.0


func _init(m) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UI.panel(UI.PANEL, 26, 26)
	center.add_child(p)
	var v := UI.vbox(16)
	v.custom_minimum_size = Vector2(minf(480, main.logical_size().x - 40), 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var r := Profile.rating()
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(RankEmblem.new(r, 64))
	var info := UI.vbox(0)
	info.add_child(UI.label(Ranks.tier_name(r), 26, Ranks.tier(r)["glow"], 900))
	info.add_child(UI.label("%d  ·  %s" % [r, {"bullet": "3+2 Bullet", "blitz": "5 min Blitz", "rapid": "10 min Rapid"}[Profile.data.get("tc", "blitz")]], 18, UI.MUTED, 700))
	row.add_child(info)
	v.add_child(row)
	_spinner = UI.label("♟", 64, UI.ACCENT, 900)
	_spinner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_spinner)
	_status = UI.label("Finding an opponent near your rating...", 20, UI.TEXT, 800)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	_card_box = UI.vbox(10)
	v.add_child(_card_box)
	var cancel := UI.button("Cancel", "ghost", "", 56)
	cancel.pressed.connect(func():
		_cancelled = true
		main.show_menu())
	v.add_child(cancel)
	_search()


func _process(dt: float) -> void:
	_t += dt
	if _spinner:
		_spinner.text = ["♟", "♞", "♝", "♜", "♛", "♚"][int(_t * 6.0) % 6]


func _search() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	await get_tree().create_timer(rng.randf_range(1.2, 2.6)).timeout
	if _cancelled or not is_inside_tree():
		return
	var opp := Bot.ranked_opponent(Profile.rating(), rng)
	Sfx.play("notify")
	_status.text = "Opponent found!"
	_spinner.text = "♚"
	var card := UI.panel(UI.PANEL_2, 18, 14)
	var row := UI.hbox(12)
	card.add_child(row)
	row.add_child(UI.avatar(opp["name"].substr(0, 1), Color(opp["color"]), 58))
	var v := UI.vbox(0)
	v.add_child(UI.label(opp["name"], 24, Color.WHITE, 900))
	var sub := UI.hbox(6)
	sub.add_child(RankEmblem.new(opp["rating"], 20))
	sub.add_child(UI.label("%d  ·  %s" % [opp["rating"], Ranks.tier_name(opp["rating"])], 18, Ranks.tier(opp["rating"])["glow"], 800))
	v.add_child(sub)
	var win := Ranks.delta(Profile.rating(), opp["rating"], 1.0, int(Profile.data["ranked_games"]))
	var loss := Ranks.delta(Profile.rating(), opp["rating"], 0.0, int(Profile.data["ranked_games"]))
	v.add_child(UI.label("Win +%d   ·   Loss %d" % [win, loss], 17, UI.MUTED, 800))
	row.add_child(v)
	_card_box.add_child(card)
	var note := UI.label("Ranked opponents are human-like AI players tuned to their rating.", 14, UI.MUTED, 600)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_box.add_child(note)
	UI.pop_in(card)
	await get_tree().create_timer(1.6).timeout
	if _cancelled or not is_inside_tree():
		return
	main.start_ranked(opp)
