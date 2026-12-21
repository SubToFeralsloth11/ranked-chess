class_name BoardSideHud
extends Control
## Base for screens that pair the 3D board with one card: the card sits on
## the right in landscape and under the board in portrait, sized to its
## content so it never covers the board.

var main
var panel: PanelContainer
var _built_portrait := -1
## Labels that collapse while empty; the card refits when one appears or goes.
var auto_hide: Array[Label] = []


func _init(m) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	main.game.promotion_needed.connect(_on_promotion)
	relayout()


func _exit_tree() -> void:
	if main.game.promotion_needed.is_connected(_on_promotion):
		main.game.promotion_needed.disconnect(_on_promotion)


func _on_promotion(_color: int) -> void:
	GameHud.ask_promotion(main, main.game)


func relayout() -> void:
	var p := 1 if main.portrait else 0
	if p != _built_portrait:
		_built_portrait = p
		for c in get_children():
			c.queue_free()
		panel = UI.panel(Color(UI.PANEL, 0.92), 22, 16)
		add_child(panel)
		auto_hide.clear()
		_build(panel)
		_sync_hidden()
	var s: Vector2 = main.logical_size()
	var m := 14.0
	var card := panel
	if main.portrait:
		# Fixed width first so wrapped text measures its real height, then
		# size the card to its content.
		var w := s.x - m * 2
		card.custom_minimum_size = Vector2(w, 0)
		card.size = Vector2(w, 0)
		card.position = Vector2(m, s.y)
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(card) or card != panel:
			return
		var h := minf(card.get_combined_minimum_size().y, s.y * 0.5)
		card.size = Vector2(w, h)
		card.position = Vector2(m, s.y - card.size.y - m)
		main.view.set_board_rect(Rect2(Vector2(0, m), Vector2(s.x, s.y - card.size.y - m * 3)))
	else:
		var w := clampf(s.x * 0.33, 330, 470)
		card.position = Vector2(s.x - w - m, m)
		card.size = Vector2(w, s.y - m * 2)
		main.view.set_board_rect(Rect2(Vector2(m, m), Vector2(s.x - w - m * 3, s.y - m * 2)))


func _process(_dt: float) -> void:
	if _sync_hidden() and main.portrait:
		relayout()


func _sync_hidden() -> bool:
	var changed := false
	for l in auto_hide:
		var want := l.text != ""
		if l.visible != want:
			l.visible = want
			changed = true
	return changed


## Override: fill the card.
func _build(_card: PanelContainer) -> void:
	pass


func card_width() -> float:
	var s: Vector2 = main.logical_size()
	return s.x - 28.0 if main.portrait else clampf(s.x * 0.33, 330, 470)
