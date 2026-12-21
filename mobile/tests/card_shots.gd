# Menu card pictures from the real games, interface hidden:
# xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1560 --script res://tests/card_shots.gd -- assets/cards [game ...]
# (Block Puzzle's card comes from tests/card_blocks.gd, which fills the board first.)
extends SceneTree

const CARDS := {"farm": ["farm", 200, 564], "squad": ["squad", 700, 412], "cars": ["parking", 580, 412], "water": ["water", 440, 412]}

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var out: String = only[0]
	only.remove_at(0)
	for n in CARDS:
		if not only.is_empty() and not only.has(n):
			continue
		var g: Node = load("res://%s.tscn" % n).instantiate()
		root.add_child(g)
		if n == "squad":
			# a grown squad on the march, with the first zombies ahead
			for i in 5:
				await process_frame
			var t := InputEventScreenTouch.new()
			t.pressed = true
			t.position = Vector2(360, 900)
			g._unhandled_input(t)
			g._set_n(26)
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
		img.get_region(Rect2i(0, spec[1], 720, spec[2])).save_png("%s/%s.png" % [out, spec[0]])
		g.queue_free()
		await process_frame
	quit()
