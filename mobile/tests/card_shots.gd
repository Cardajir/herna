# Menu card pictures from the real games, interface hidden:
# xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1560 --script res://tests/card_shots.gd -- assets/cards
# (Block Puzzle's card comes from tests/card_blocks.gd, which fills the board first.)
extends SceneTree

const CARDS := {"farm": ["farm", 200, 564], "squad": ["squad", 300, 412], "cars": ["parking", 500, 412], "water": ["water", 580, 412]}

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for n in CARDS:
		var g: Node = load("res://%s.tscn" % n).instantiate()
		root.add_child(g)
		for i in 90:
			await process_frame
		for cl in g.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		for l in g.find_children("*", "Label3D", true, false):
			(l as Label3D).visible = false
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var spec: Array = CARDS[n]
		if OS.get_cmdline_user_args().size() > 1:
			img.save_png("%s/full_%s.png" % [out, n])
		img.get_region(Rect2i(0, spec[1], 720, spec[2])).save_png("%s/%s.png" % [out, spec[0]])
		g.queue_free()
		await process_frame
	quit()
