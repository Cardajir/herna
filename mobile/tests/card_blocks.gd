# Renders a mid-game Block Puzzle frame for the menu card: xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/card_blocks.gd -- out.png
extends SceneTree

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var g: Node = load("res://blocks.tscn").instantiate()
	root.add_child(g)
	for i in 10:
		await process_frame
	var pal := [Color("#ff5a6e"), Color("#ffa024"), Color("#ffd23b"), Color("#3ecf6e"), Color("#2ec4e6"), Color("#4a7dff"), Color("#a66bff"), Color("#ff6fc8")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 64:
		var r := i / 8
		var c := i % 8
		if r >= 3 and (rng.randf() < 0.55 or r == 7) and c != 5:
			var col: Color = pal[(r + c / 3) % pal.size()]
			var b: Node3D = g._block(col)
			b.position = g._cell_pos(i)
			g.add_child(b)
			g.grid[i] = {"c": col, "n": b}
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
