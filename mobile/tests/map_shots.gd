# The map of businesses: opens from the win card and from the start card, a tap goes there, ranks are kept.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/map_shots.gd -- <outdir>
extends SceneTree

var g: Node
var out := ""
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(n: int) -> void:
	for i in n:
		await process_frame

func start(prog: Dictionary) -> void:
	for p in ["user://farm_save.json", "user://progress.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(prog))
	f = null
	change_scene_to_file("res://farm.tscn")
	await wait(30)
	g = current_scene

func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await wait(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false

func buttons(node: Node) -> Array:
	return node.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())

func by_text(t: String) -> Button:
	for b in buttons(g.ui):
		if b.text.begins_with(t):
			return b
	return null

func places() -> Dictionary:
	var d := {}
	for b in buttons(g.ui):
		if b.has_meta("place"):
			d[b.get_meta("place")] = b
	return d

## A real tap in the middle of the button.
func tap(b: Button) -> void:
	var at: Vector2 = root.get_final_transform() * b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await wait(3)

func fits(what: String) -> void:
	var view: Rect2 = root.get_visible_rect()
	var all := places()
	var ok := all.size() == FarmData.THEMES.size()
	for b in all.values():
		ok = ok and view.encloses(b.get_global_rect())
	check(ok, "%s: all %d businesses are on the screen" % [what, all.size()])

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	root.size = Vector2i(390, 844)
	# after a win
	await start({"lvl": 6, "theme": "mine", "seen": ["farm", "deli", "diner", "harbor", "mine"], "ranks": {"farm": 5, "deli": 1, "diner": 1, "harbor": 2, "mine": 1}})
	g._on_card_button("ready")
	g._level_done()
	await wait(90)
	await shot("1_win")
	await tap(by_text("Choose"))
	await wait(30)
	fits("after a win, iPhone")
	await shot("2_map")
	await tap(places()["deli"])
	await wait(40)
	g = current_scene
	check(g.theme.id == "deli" and g.lvl == 7, "the tapped business is the next level (%s, level %d)" % [g.theme.id, g.lvl])
	check(g.life.rank("mine") == 2 and g.life.rank("farm") == 5, "ranks are kept")
	# from the start card
	await tap(by_text("Choose another"))
	await wait(30)
	fits("start card, iPhone")
	await shot("3_map_start")
	await tap(by_text("Back"))
	await wait(10)
	check(places().is_empty() and g.card != null, "Back returns to the start card")
	await tap(by_text("Choose another"))
	await wait(30)
	await tap(places()["mill"])
	await wait(40)
	g = current_scene
	check(g.theme.id == "mill" and g.lvl == 7, "another business, the same level")
	var plain: int = FarmData.THEMES.filter(func(t): return t.id == "mill")[0].products[0].price
	check(g.life.rank("mill") == 0 and plain > 0, "a business only visited has no rank")
	await shot("4_mill")
	# a small old phone and a tablet
	for s in [Vector2i(375, 667), Vector2i(820, 1180)]:
		root.size = s
		await start({"lvl": 9})
		await tap(by_text("Choose another"))
		await wait(30)
		fits("%d x %d" % [s.x, s.y])
		await shot("5_map_%d" % s.x)
	# saves from before the map
	check(g.life.rank("farm") == 1 and g.life.rank("mine") == 0, "an old save starts with one finish where the player has been")
	await start({"lvl": 2})
	check(by_text("Choose another") == null, "no map in the first levels")
	print("DONE fails=%d" % fails)
	quit(fails)
