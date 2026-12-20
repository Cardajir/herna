# Rough cost of each game's opening view: draw calls, primitives, texture memory and frame time.
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/perf_probe.gd
# Frame time on a software renderer only means something next to another run on the same machine.
extends SceneTree

func _initialize() -> void:
	for n in ["farm", "squad", "cars", "water", "blocks"]:
		var g: Node = load("res://%s.tscn" % n).instantiate()
		root.add_child(g)
		for i in 90:
			await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		print("PERF %s draws=%d prims=%d tex_mb=%.1f frame_ms=%.1f" % [n,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, ms])
		g.queue_free()
		await process_frame
	quit()
