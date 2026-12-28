# Cost of a fully opened Farm Rush business from four camera spots: draw calls, primitives, texture memory, frame time.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/place_perf.gd -- <business>
# One business per run (texture memory adds up). Frame time only compares with other runs on the same machine.
extends SceneTree

const SPOTS := {"start": Vector2(1, 2), "west": Vector2(-8, 0), "north": Vector2(-4, -6), "east": Vector2(9, -5)}

func _initialize() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": 8, "theme": id}))
	f = null
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	root.size = Vector2i(390, 844)
	var g: Node = load("res://farm.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._on_card_button("ready")
	g.life.ev_t = 999.0
	for z in ["zone_w", "zone_n", "zone_e"]:
		g.bought[z] = true
		g._open_zone(z, false)
	for i in 3:
		g._add_helper(i)
	var line := "PLACE %-8s" % id
	for s in SPOTS:
		g.player.x = SPOTS[s].x
		g.player.z = SPOTS[s].y
		for i in 60:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 10:
			await process_frame
		line += " | %s draws=%d prims=%dk ms=%.0f" % [s, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, (Time.get_ticks_usec() - t0) / 10000.0]
		RenderingServer.render_loop_enabled = false
	print(line + " | tex=%.0f MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0))
	quit()
