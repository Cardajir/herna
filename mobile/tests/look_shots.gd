# Quick still of each game's opening view: xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/look_shots.gd -- <outdir> [scene names]
extends SceneTree

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var names: Array = a.slice(1) if a.size() > 1 else ["squad", "cars", "water", "blocks", "farm"]
	for n in names:
		var g: Node = load("res://%s.tscn" % n).instantiate()
		root.add_child(g)
		for i in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
		g.queue_free()
		await process_frame
	quit()
