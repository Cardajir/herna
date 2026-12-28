# Pictures of the businesses for the map (assets/places). With an output folder it also saves big views of every corner.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/place_shots.gd -- all|<business> [outdir]
extends SceneTree

## Where the camera looks for the picture: x, z, zoom.
const VIEW := {"farm": Vector3(-7.0, -9.6, 2.3), "deli": Vector3(-7.5, -11.5, 2.2), "diner": Vector3(-7.5, -11.0, 2.2), "harbor": Vector3(0.5, -10.5, 2.3),
	"sawmill": Vector3(-6.5, -10.5, 2.3), "mine": Vector3(1.5, -12.0, 2.4), "mill": Vector3(3.0, -15.0, 2.7)}
const CORNERS := {"nw": Vector3(-9, -9, 1.15), "n": Vector3(1.5, -9.5, 1.15), "ne": Vector3(10, -9, 1.15), "e": Vector3(11, -1, 1.0), "work": Vector3(1.5, -3.0, 0.75), "front": Vector3(1, 5, 1.2)}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for th in FarmData.THEMES:
		if args[0] != "all" and args[0] != th.id:
			continue
		if FileAccess.file_exists("user://farm_save.json"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
		var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"lvl": 4, "theme": th.id}))
		f = null
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(720, 450)
		await process_frame
		var g: Node = load("res://farm.tscn").instantiate()
		root.add_child(g)
		await process_frame
		g._on_card_button("ready")
		g.life.ev_t = 999.0
		for id in ["zone_w", "zone_n", "zone_e"]:
			g.bought[id] = true
			g._open_zone(id, false)
		for i in 2:
			g._add_helper(i)
		for i in 900:
			await process_frame
		g.ui.visible = false
		var views := {"": VIEW[th.id]}
		if args.size() > 1:
			DirAccess.make_dir_recursive_absolute(args[1])
			views = CORNERS
		for t in g.tiles + g.reps:
			t.node.scale = Vector3.ZERO
		for v in views:
			g.set_process(false)
			var c: Vector3 = views[v]
			g.arrow.visible = false
			for t in g.tiles + g.reps:
				t.node.visible = false
			for m in g.find_children("*", "Label3D", true, false):
				m.get_parent().visible = m.get_parent().get_child_count() > 3
			for k in g.prods:
				k.track.visible = false
			g.cam.position = Vector3(c.x, 0, c.y) + g.CAM_OFF * c.z * 0.8 * (Vector3(1.0, 0.62, 1.0) if v == "" else Vector3.ONE)
			g.cam.look_at(Vector3(c.x, 0, c.y), Vector3.UP)
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			var h := mini(img.get_height(), img.get_width() * 5 / 8)
			img = img.get_region(Rect2i(0, (img.get_height() - h) / 2, img.get_width(), h))
			if v == "":
				img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
				img.save_jpg("res://assets/places/%s.jpg" % th.id, 0.86)
			else:
				img.save_png("%s/%s_%s.png" % [args[1], th.id, v])
		g.queue_free()
		await process_frame
	quit()
