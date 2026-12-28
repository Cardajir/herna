# Harbour, sawmill, gold mine and mill of Farm Rush: work by hand, the machines, helpers and saving. Checks them and saves screenshots.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/work_shots.gd -- harbor|sawmill|mine|mill <outdir>
extends SceneTree

var g: Node
var w: Node
var out := "/tmp/work"
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func secs(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

## The draw loop is off while the game plays (this needs --fixed-fps); only the frames of a shot are drawn.
func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false

func put(x: float, z: float) -> void:
	g.player.x = x
	g.player.z = z
	g.cam_t = Vector3(x, 0, z)

func open(id: String) -> void:
	g.bought[id] = true
	g._open_zone(id, false)
	g.zoom = g._zoom_goal()

func start(theme: String) -> void:
	if g:
		g.queue_free()
		await process_frame
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	w = g.work
	await secs(0.6)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var theme := args[0] if args.size() > 0 else "harbor"
	if args.size() > 1:
		out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	RenderingServer.render_loop_enabled = false
	await process_frame
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": 4, "theme": theme, "seen": ["farm", "deli", "diner", theme]}))
	f = null
	await start(theme)
	check(g.theme.id == theme, "the level is " + theme)
	await shot("0_card")
	g._on_card_button("ready")
	g.hint_lbl.text = ""
	g.life.ev_t = 999.0
	await secs(2.5)
	await shot("1_start")
	check(g.prods[0].pile.size() > 0, "the worker brings in raw goods")
	# by hand
	var before: int = g.prods[0].pile.size()
	put(w.work_pos().x, w.work_pos().y)
	await secs(1.72)
	await shot("2_by_hand")
	await secs(1.5)
	check(w.by_hand >= 2 and g.life.done.work == w.by_hand, "the player works by hand (%d in 3 s)" % w.by_hand)
	check(g.prods[0].pile.size() > before, "it lands on the pile")
	# nobody walks through the pen or the grove
	var c: Vector2 = w.center()
	var q: Vector2 = g._clamp_pos(c.x + 0.4, c.y + 1.3)
	check(absf(q.y - c.y) > w.HALF, "walkers stay out of the water")
	# processing
	open("zone_w")
	put(g.kinds[0].x, g.kinds[0].z + 0.5)
	await secs(1.2)
	check(g.player.stack.size() > 0, "raw goods picked up")
	var had: int = g.player.stack.size() + g.prods[0].pile.size()
	put(w.work_pos().x, w.work_pos().y)
	await secs(0.9)
	check(g.player.stack.is_empty() and g.prods[0].pile.size() >= had, "goods are put down before working")
	put(g.kinds[0].x, g.kinds[0].z + 0.5)
	await secs(1.2)
	put(w.input_pos(1).x, w.input_pos(1).y)
	await secs(0.5)
	await shot("3_machine_in")
	check(w.raw[1].size() > 0 or w.busy[1], "raw goods handed to the machine")
	await secs(5.0)
	check(g.life.done.proc > 0 and g.prods[1].pile.size() > 0, "the machine makes %s" % g.kinds[1].label)
	await shot("4_machine")
	open("zone_n")
	open("zone_e")
	for i in 3:
		g.R.hire.lv = i + 1
		g._add_helper(i)
	for id in ["shop", "ads"]:
		g.R[id].lv = 1
		g._rep_visual(id)
	put(-4.0, -5.6)
	await secs(30.0)
	check(g.life.done.proc > 4, "helpers keep the machines going (%d processed)" % g.life.done.proc)
	put(-4.6, -6.0)
	await secs(0.4)
	await shot("5_north")
	put(9.6, -3.6)
	await secs(0.4)
	await shot("6_east")
	put(-9.0, 1.0)
	await secs(0.4)
	await shot("7_west")
	g.life.order_t = 0.0
	g.served = maxi(g.served, 5)
	put(-2.4, 1.6)
	await secs(4.5)
	await shot("8_order")
	g.life.start_event("birds")
	await secs(3.0)
	await shot("9_birds")
	# saving
	g._persist()
	var raw: int = w.raw[1].size()
	var hand: int = g.life.done.work
	await start(theme)
	check(w.raw[1].size() == raw and g.life.done.work == hand, "saved and restored")
	g._on_card_button("ready")
	g._level_done()
	await secs(1.0)
	await shot("a_win")
	var p: Dictionary = g._load_json(g.PROG_PATH)
	check(int(p.lvl) == 5 and p.theme == ("sawmill" if theme == "harbor" else "harbor") and int(p.ranks[theme]) == 1, "next business is one never seen: %s" % p.theme)
	# players from before
	check(FarmData.pick_theme({"lvl": 7}, {})[0].id == "harbor", "an old save goes to the harbour next")
	check(FarmData.pick_theme({"lvl": 7}, {"lvl": 7, "served": 12})[0].id == "farm", "an old level in progress is kept")
	check(FarmData.pick_theme({"lvl": 1}, {})[0].id == "farm", "a new player starts on the farm")
	print("DONE fails=%d" % fails)
	quit(fails)
