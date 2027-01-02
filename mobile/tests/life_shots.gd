# Farm Rush goals, orders, workshop, events and upgrades: checks them and saves screenshots.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/life_shots.gd -- <lvl> <outdir>
extends SceneTree

var g: Node
var l: Node
var out := "/tmp/life"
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

## Puts n fresh units of a kind on its pile.
func stock(k: int, n: int) -> void:
	for i in n:
		var it := {"k": k, "pos": Vector3.ZERO, "from": Vector3.ZERO, "t": 1.0, "s": 1.0, "where": {"type": "pile", "ki": k, "i": g.prods[k].pile.size()}}
		g.prods[k].pile.append(it)
		g.items.append(it)

func start(lvl: int, extra := {}) -> void:
	if g:
		g.queue_free()
		await process_frame
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var d := {"lvl": lvl}
	d.merge(extra)
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f = null
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	l = g.life
	await secs(0.6)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lvl := int(args[0]) if args.size() > 0 else 1
	if args.size() > 1:
		out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	RenderingServer.render_loop_enabled = false
	await process_frame
	await start(lvl)
	check(l.stars == (lvl - 1) * 3, "old players get stars for finished levels: %d" % l.stars)
	await shot("0_card")
	g._on_card_button("ready")
	l.ev_t = 9999.0
	# an order: it drives in, takes only what it asked for, pays and leaves a star
	g.served = 5
	l.done.order = 3 # a bigger order, so that it takes two trips
	l.order_t = 0.1
	await secs(2.2)
	await shot("1_order_in")
	await secs(2.0)
	check(l.order.st == "wait", "the vehicle has arrived")
	for ln in l.order.lines:
		stock(ln.k, 10)
	l.done.order = 0
	var stars0: int = l.stars
	var cash0: float = g.cash
	for i in 12:
		if l.order.is_empty() or l.order.st != "wait":
			break
		for ln in l.order.lines:
			if ln.got < ln.n:
				put(g.kinds[ln.k].x, g.kinds[ln.k].z + 0.7)
				await secs(1.2)
				break
		put(FarmData.LOAD.x, FarmData.LOAD.y)
		await secs(0.7)
		if i == 0 and l.order.st == "wait":
			await shot("2_loading")
	check(l.done.order == 1, "the order was delivered")
	await secs(1.0)
	check(l.stars == stars0 + 1 and g.cash > cash0, "it paid %d and a star" % int(g.cash - cash0))
	var idx := true
	for i in g.player.stack.size():
		idx = idx and g.player.stack[i].where.i == i
	check(idx, "what is left in the hands is a tidy stack")
	await shot("3_leaving")
	# birds on a field
	put(-3.0, 0.5)
	l.start_event("birds")
	await secs(3.5)
	put(l.ev.c.x - 0.2, l.ev.c.y + 3.2)
	await secs(1.0)
	check(l.blocked(l.ev.k), "crows stop the field")
	await shot("4_crows")
	put(l.ev.c.x, l.ev.c.y + 1.0)
	await secs(0.35)
	check(l.done.birds == 1 and l.ev.is_empty(), "crows chased off")
	await shot("5_shoo")
	await secs(3.0)
	check(l.birds.is_empty(), "the flock is gone")
	# the pig, only on the farm
	if g.theme.id == "farm":
		l.start_event("pig")
		await secs(1.5)
		put(l.ev.p.x + 2.0, l.ev.p.y + 1.6)
		await secs(0.7)
		await shot("6_pig")
		put(l.ev.p.x, l.ev.p.y)
		await secs(0.1)
		check(l.ev.is_empty(), "pig caught")
	l.start_event("wind")
	await secs(1.6)
	await shot("7_wind")
	var many: int = l.notes.size()
	put(l.notes[0].at.x, l.notes[0].at.z)
	await secs(1.0)
	check(l.notes.size() < many, "banknotes picked up")
	l._end_event("")
	var p0: int = g.price_of(0)
	l.start_event("rush")
	check(g.price_of(0) > p0, "rush hour raises prices")
	l._end_event("")
	l.ev_t = 9999.0
	# the workshop
	for id in ["zone_w", "zone_n", "zone_e"]:
		if not g.has(id):
			g.bought[id] = true
			g._open_zone(id, false)
	g.zoom = g._zoom_goal()
	g.focus_t = 0.0
	stock(0, 10)
	put(g.kinds[0].x, g.kinds[0].z + 0.7)
	await secs(1.2)
	var n0: int = l.done.make
	put(FarmData.FEED.x, FarmData.FEED.y)
	await secs(1.0)
	check(l.feed > 0, "the trough takes goods: %d" % l.feed)
	put(FarmData.FEED.x - 1.0, FarmData.FEED.y + 0.9)
	await secs(4.5)
	check(l.done.make > n0, "the workshop made something")
	await shot("8_workshop")
	# saving and coming back
	g._persist()
	var saved: Dictionary = l.done.duplicate()
	var feed: int = l.feed
	g.queue_free()
	await process_frame
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	l = g.life
	await secs(0.5)
	check(l.done == saved and l.feed == feed, "goals survive leaving the game %s" % l.done)
	g._on_card_button("ready")
	# the slower, the fewer stars
	l.ev_t = 9999.0
	g.t_left = g.TIME - g.PAR + 0.05
	check(g.stars_now() == 3, "three stars up to the last moment")
	await secs(0.5)
	check(g.state == "play" and g.stars_now() == 2 and g.stars_shown == 2, "then two")
	await shot("9_two_stars")
	g.served = 9999
	for k in l.done:
		l.done[k] = 9999
	g.R.hire.lv = 6
	g.R.p0.lv = 6
	g.R.p1.lv = 6
	g.earned = 1e9
	l.refresh()
	check(g.state == "end", "meeting all goals ends the level")
	await secs(1.0)
	await shot("a_win")
	l.stars = 9
	l.show_perks(func(): pass)
	await secs(0.3)
	check(l.buy_perk("basket") and l.perk("basket") == 1 and l.stars == 7, "bought an upgrade")
	await shot("b_grow")
	l.save_progress(lvl + 1)
	var back: Dictionary = g._load_json(g.PROG_PATH)
	check(int(back.lvl) == lvl + 1 and int(back.perks.basket) == 1, "upgrades are saved for good")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)
