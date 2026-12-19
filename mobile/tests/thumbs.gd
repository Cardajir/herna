# Renders the menu card pictures into assets/thumbs (transparent PNGs).
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/thumbs.gd
extends SceneTree

const W := "res://assets/models/world/"
const P := "res://assets/models/people/"
var vp: SubViewport

func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	self.vp = vp
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffffff")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.current = true
	for i in 3:
		await process_frame
	await _shot("farm", [[P + "farm_player.glb", Vector3(0, 0, 0), 0.0, 1.0], [W + "crate_tomato.glb", Vector3(0.75, 0, 0.35), 20.0, 1.0],
		[W + "crate_carrot.glb", Vector3(-0.8, 0, 0.3), -15.0, 1.0], [W + "crate_potato.glb", Vector3(0.75, 0.33, 0.35), 5.0, 1.0]], cam, Vector3(0, 0.65, 0.1), 5.0)
	var blocks := []
	var cols := [Color("#ff5a6e"), Color("#ffd23b"), Color("#4a7dff"), Color("#3ecf6e"), Color("#a66bff"), Color("#ffa024")]
	var cells := [[0, 0, 0], [1, 0, 0], [0, 1, 0], [2, 0, 1], [2, 1, 1], [1, 1, 2], [0, 2, 3], [1, 2, 3], [2, 2, 4], [-1, 1, 5], [-1, 2, 5]]
	for c in cells:
		blocks.append([W + "block_cube.glb", Vector3(c[0] - 0.5, 0, c[1] - 1.0), 0.0, 1.0, cols[c[2]]])
	await _shot("blocks", blocks, cam, Vector3(0, 0, 0), 9.5)
	quit()

func _shot(name: String, items: Array, cam: Camera3D, look: Vector3, dist: float) -> void:
	var holder := Node3D.new()
	vp.add_child(holder)
	for it in items:
		var n: Node3D = load(it[0]).instantiate()
		n.position = it[1]
		n.rotation_degrees.y = it[2]
		n.scale = Vector3.ONE * it[3]
		if it.size() > 4:
			var m := StandardMaterial3D.new()
			m.albedo_color = it[4]
			m.roughness = 0.35
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = m
		holder.add_child(n)
	cam.position = look + Vector3(0.55, 0.62, 1.0).normalized() * dist
	cam.look_at(look, Vector3.UP)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://assets/thumbs/%s.png" % name)
	holder.queue_free()
	await process_frame
