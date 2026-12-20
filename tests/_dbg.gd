extends Node
func _ready():
	var main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(2.0).timeout
	var sc = main.screen
	for c in sc.get_children():
		print(c.get_class(), " pos ", c.position, " size ", c.size, " vis ", c.visible, " mod ", c.modulate)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png('/tmp/rc_dbg.png')
	get_tree().quit()
