# The full-screen posters of the menu and the loading screens, staged in the real game scenes:
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --script res://tests/posters.gd -- assets/posters [game ...]
extends SceneTree

const SIZE := Vector2i(900, 1950)
const WEB := "res://web/site/posters"
const SUPER := 2 # drawn this much larger, then scaled down

var vp: SubViewport
var cam: Camera3D
var g: Node

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var out: String = only[0]
	only.remove_at(0)
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(WEB)
	root.size = Vector2i(360, 780)
	root.disable_3d = true
	vp = SubViewport.new()
	vp.size = SIZE * SUPER
	vp.msaa_3d = Viewport.MSAA_4X
	vp.positional_shadow_atlas_size = 4096
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	vp.world_3d = root.find_world_3d()
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	vp.add_child(cam)
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	for n in ["farm", "squad", "cars", "water", "blocks"]:
		if not only.is_empty() and not only.has(n):
			continue
		for f in DirAccess.get_files_at("user://"):
			if f.ends_with(".json"):
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
		seed(7)
		g = load("res://%s.tscn" % n).instantiate()
		root.add_child(g)
		await frames(40)
		await call("_" + n)
		for l in g.find_children("*", "Label3D", true, false):
			(l as Label3D).visible = false
		await frames(2)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await frames(3)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		img.convert(Image.FORMAT_RGB8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		img.save_jpg("%s/%s.jpg" % [out, {"cars": "parking"}.get(n, n)], 0.92)
		var at: Vector2i = {"farm": Vector2i(180, 480), "squad": Vector2i(210, 380), "cars": Vector2i(60, 470), "water": Vector2i(20, 200), "blocks": Vector2i(120, 560)}[n]
		var thumb := img.get_region(Rect2i(at, Vector2i(620, 620)))
		thumb.resize(232, 232, Image.INTERPOLATE_LANCZOS)
		thumb.save_jpg("%s/%s_s.jpg" % [out, {"cars": "parking"}.get(n, n)], 0.92)
		img.resize(600, 1300, Image.INTERPOLATE_LANCZOS) # for the web page while the app itself loads
		img.save_jpg("%s/%s.jpg" % [WEB, {"cars": "parking"}.get(n, n)], 0.8)
		g.queue_free()
		await frames(2)
	quit()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func look(from: Vector3, to: Vector3, fov: float, roll := 0.0) -> void:
	cam.fov = fov
	cam.position = from
	cam.look_at(to, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	cam.current = true

## The farmer walks towards us with crates of tomatoes, the field and the trees behind.
func _farm() -> void:
	var env: Environment = (g.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	Look.hdri(env, "kloofendal_48d_partly_cloudy_puresky", 1.0, true, 200.0)
	g.sun.rotation_degrees = Vector3(-32, 42, 0)
	var ch: Dictionary = g.player
	ch.x = 1.5
	ch.z = -0.6
	ch.yaw = 0.16
	for i in 1:
		g.make_unit(0, Vector3(1.5, 1, 0))
		var it: Dictionary = g.prods[0].pile.pop_back()
		g._move_item(it, {"type": "hands", "ch": ch, "i": i})
		it.t = 1.0
		it.s = 1.0
		ch.stack.append(it)
	ch.root.position = Vector3(ch.x, 0.03, ch.z)
	ch.root.rotation.y = ch.yaw
	g._set_anim(ch, "walk")
	for k in 12:
		g._animate(ch, 0.03)
		g._draw(0.0)
		await process_frame
	g.set_process(false)
	for m in g.find_children("*", "MeshInstance3D", true, false): # marks on the ground belong to the game, not the poster
		if m.mesh is PlaneMesh and m.material_override is ShaderMaterial and m.material_override.shader.resource_path.get_file() in ["bar.gdshader", "pad.gdshader"]:
			m.visible = false
	look(Vector3(1.2, 1.05, 1.75), Vector3(1.62, 0.88, -1.0), 44.0, 3.0)

## The squad storms at us out of a street full of zombies, the boss above all of them.
func _squad() -> void:
	g.set_process(false)
	g.hud.visible = false
	g.env.fog_density = 0.016
	var z := -6.0
	g.soldiers.begin()
	g.boss_look.begin()
	for p in g.people:
		p.begin()
	for p in [Vector2(0.1, 0.6), Vector2(-0.85, -0.2), Vector2(1.0, -0.3), Vector2(-1.8, -1.1), Vector2(1.95, -1.2), Vector2(0.15, -1.3), Vector2(-0.9, -2.2), Vector2(1.05, -2.3), Vector2(-2.7, -2.3), Vector2(2.8, -2.4)]:
		g.soldiers.put(Transform3D(Basis(), Vector3(p.x, 0.0, z + p.y)), "walk", randf())
	for i in 190:
		var at := Vector3(randf_range(-3.9, 3.9), 0.0, z - 4.0 - randf() * 20.0)
		var far := at.z < z - 10.0
		g.people[i % 5 if i % 7 else 5].put(Transform3D(Basis(Vector3.UP, randf_range(-0.35, 0.35)), at), "walk", randf(), 0.0, far)
	g.boss_look.put(Transform3D(Basis().scaled(Vector3.ONE * 2.6), Vector3(-0.9, 0, z - 6.5)), "roar", 0.45)
	for h in g.people + [g.soldiers, g.boss_look]:
		h.end()
	g.env.adjustment_enabled = true
	g.env.adjustment_saturation = 1.2
	g.env.adjustment_contrast = 1.1
	g.sun.light_energy = 2.6
	look(Vector3(0.6, 2.75, z + 4.0), Vector3(0.0, 1.05, z - 2.0), 47.0, -4.0)

## A red car nose to nose with the jam.
func _cars() -> void:
	Look.hdri(g.env, "kloofendal_48d_partly_cloudy_puresky", 1.0, true, 200.0)
	for car in g.cars:
		car.node.visible = false
	var spots := [[0, Vector3(0.15, 0.03, 0.85), 38.0], [1, Vector3(-1.05, 0.03, 0.1), 90.0], [2, Vector3(1.1, 0.03, -0.35), 90.0], [3, Vector3(-0.1, 0.03, -0.8), 180.0], [4, Vector3(-1.9, 0.03, -0.9), 90.0], [5, Vector3(1.9, 0.03, -1.9), 0.0]]
	for s in spots:
		if s[0] < g.cars.size():
			var n: Node3D = g.cars[s[0]].node
			n.visible = true
			n.position = s[1]
			n.rotation_degrees.y = s[2]
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				if mi.material_override == g.mats["arrow"]:
					mi.visible = false
	look(Vector3(-0.95, 1.0, 2.9), Vector3(0.12, -0.12, 0.3), 42.0, 4.0)

func _water() -> void:
	look(Vector3(1.3, 3.9, 5.2), Vector3(0.0, 1.95, -0.6), 40.0, -5.0)

func _blocks() -> void:
	var rows := ["3...1...", "33.11.44", "0.55.622", "00556677", "0.55.667", "33.1.244"]
	for r in rows.size():
		for c in 8:
			if rows[r][c] != ".":
				var b: Node3D = g._block(g.PAL[int(rows[r][c]) % g.PAL.size()])
				b.position = g._cell_pos((r + 2) * 8 + c)
				g.add_child(b)
	look(Vector3(3.2, 7.6, 7.6), Vector3(0.35, -0.6, 1.75), 41.0, -9.0)
