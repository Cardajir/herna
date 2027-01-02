# Renders the small pictures of goods for the order panel into assets/icons.
# xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://assets/tools/icons.gd [-- goods ...]
extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	var vp := SubViewport.new()
	vp.size = Vector2i(384, 384)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.6
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for th in FarmData.THEMES:
		for k in th.products:
			if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(k.id):
				continue
			var n: Node3D = (load(k.item) as PackedScene).instantiate()
			vp.add_child(n)
			Look.stylize(n, {"band_lo": -0.25})
			n.rotation_degrees.y = 25.0
			cam.size = 1.0
			cam.position = Vector3(0, 2.2, 2.6)
			cam.look_at_from_position(cam.position, Vector3(0, 0.18, 0))
			for i in 5:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img = img.get_region(img.get_used_rect())
			if OS.has_environment("BIG"): # full size, for posters
				img.save_png("%s/%s.png" % [OS.get_environment("BIG"), k.id])
			var s := 128.0 / maxi(img.get_width(), img.get_height())
			img.resize(int(img.get_width() * s), int(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
			img.save_png("res://assets/icons/%s.png" % k.id)
			n.queue_free()
	quit()
