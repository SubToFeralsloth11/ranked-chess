extends Node
## Windowed visual check: walks through the main screens in landscape and
## portrait and saves screenshots to /tmp/rc_shots. Quits on its own.

var main


func _ready() -> void:
	get_tree().create_timer(170.0).timeout.connect(func(): get_tree().quit(2))
	DirAccess.make_dir_recursive_absolute("/tmp/rc_shots")
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(2.5).timeout
	await shot("01_menu")
	main.show_bots()
	await get_tree().create_timer(0.8).timeout
	await shot("02_bots")
	main.start_bot(Bot.persona("theo"), 0, 300.0, 0.0)
	await get_tree().create_timer(2.0).timeout
	for u in ["e2e4", "g1f3", "f1c4"]:
		await human(u)
	await shot("03_game")
	main.view.select(ChessBoard.sq_from_name("b1"))
	await get_tree().create_timer(0.5).timeout
	await shot("04_select")
	main.view.deselect()
	await human("e1g1")
	main.game.resign(0)
	await get_tree().create_timer(2.5).timeout
	await shot("05_result")
	await get_tree().create_timer(4.0).timeout
	await shot("06_result_review")
	main.show_profile()
	await get_tree().create_timer(0.8).timeout
	await shot("07_profile")
	main.show_collection()
	await get_tree().create_timer(0.8).timeout
	await shot("08_collection")
	main.start_puzzles()
	await get_tree().create_timer(1.5).timeout
	await shot("09_puzzle")
	DisplayServer.window_set_size(Vector2i(540, 1040))
	await get_tree().create_timer(1.0).timeout
	await shot("10_puzzle_portrait")
	main.show_menu()
	await get_tree().create_timer(1.5).timeout
	await shot("11_menu_portrait")
	main.start_bot(Bot.persona("pip"), 1, 600.0, 0.0)
	await get_tree().create_timer(5.0).timeout
	await shot("12_game_portrait")
	main.show_ranked_queue()
	await get_tree().create_timer(3.2).timeout
	await shot("13_queue_portrait")
	get_tree().quit(0)


func human(u: String) -> void:
	var g: ChessGame = main.game
	var t := 0.0
	while g.running and g.players[g.board.side].get("kind") != "human" and t < 15.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	var m := g.board.move_from_uci(u)
	if m == 0:
		var legal := g.board.legal_moves()
		m = legal[0]
	g.play_move(m)
	await get_tree().create_timer(0.7).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/rc_shots/%s.png" % name)
	print("shot ", name, " ", img.get_size())
