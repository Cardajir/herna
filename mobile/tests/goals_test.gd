# Farm Rush goals: every level has a fair, changing set of goals, customers lose patience, rules change the level.
# godot --headless --fixed-fps 60 --path . --script res://tests/goals_test.gd            (checks)
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/goals_test.gd -- /tmp/goals   (and screenshots)
extends SceneTree

var g: Node
var l: Node
var out := ""
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func secs(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

func shot(name: String) -> void:
	if out == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false

func start(lvl: int, theme: String, fresh := true) -> void:
	if g:
		g.queue_free()
		await process_frame
	if fresh:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
		var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"lvl": lvl, "theme": theme}))
		f = null
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	l = g.life
	await secs(0.6)

func play() -> void:
	g._on_card_button("ready")
	l.ev_t = 9999.0
	l.order_t = 9999.0
	await secs(0.1)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	RenderingServer.render_loop_enabled = false
	await process_frame
	# the plan of the levels
	for t in FarmData.THEMES:
		var ok := true
		for lvl in range(1, 61):
			var now: Array = FarmData.goals_for(lvl, t).map(func(q): return q.type)
			var next: Array = FarmData.goals_for(lvl + 1, t).map(func(q): return q.type)
			ok = ok and now.size() == 3 and now != next
			for q in FarmData.goals_for(lvl, t):
				ok = ok and q.n > 0 and now.count(q.type) == 1
		check(ok, "%s: three different goals, and other ones in the next level" % t.id)
	check(FarmData.goals_for(200).map(func(q): return q.n).max() < 1000000 and FarmData.patience_for(200) >= 7.0, "the numbers level off")
	check(FarmData.twist_for(3).is_empty() and FarmData.twist_for(4) != FarmData.twist_for(5), "rules start at level 4 and change")
	# patience and the row
	await start(4, "farm")
	check(l.rule("crowd"), "level 4 has its rule")
	await shot("0_card")
	await play()
	g.served = 6
	l.streak = 12
	l.refresh()
	check(l.have(l.goals[2]) == 12, "the row counts")
	await secs(l.patience() * 0.5)
	for i in 600:
		if l.lost > 0 or l.moods[0].visible and l.moods[0].get_meta("bar").value < 0.35:
			break
		await process_frame
	check(l.moods[0].visible, "a bar shows that the customer is losing patience")
	await shot("1_patience")
	for i in 600:
		if l.lost > 0:
			break
		await process_frame
	check(l.lost == 1 and l.streak == 0 and g.served == 6, "the customer left and broke the row")
	await secs(0.2)
	await shot("2_left")
	# far from the counter the warning stays on the screen
	for id in ["zone_w", "zone_n"]:
		g.bought[id] = true
		g._open_zone(id, false)
	g.player.x = -11.0
	g.player.z = -11.0
	for i in 900:
		if l.moods[0].visible:
			break
		await process_frame
	check(root.get_visible_rect().encloses(l.moods[0].get_global_rect()), "the warning is seen from the far field")
	await secs(1.0)
	await shot("2b_far")
	# selling counts only the goods asked for
	l.done.sell = 0
	l.lost = 1
	l.sold(0)
	check(l.done.sell == 0, "other goods do not count")
	l.sold(1)
	check(l.done.sell == 1, "the right goods count")
	l.streak = 7
	g._persist()
	await start(4, "farm", false)
	check(l.streak == 7 and l.done.sell == 1 and l.lost == 1, "saved and restored")
	# a save from before these goals existed
	var s: Dictionary = g._load_json(g.SAVE_PATH)
	s.life = {"done": {"order": 1, "make": 2, "birds": 0, "work": 0, "proc": 0}, "feed": 0, "won": 1}
	g._save_json(g.SAVE_PATH, s)
	await start(4, "farm", false)
	check(l.done.order == 1 and l.done.sell == 0 and l.streak == 0, "an older save still loads")
	# out of time: the level starts again, what was won for good stays, and there is a little more time
	await play()
	g.served = 50
	l.stars = 7
	l.perks.shoes = 2
	var limit: float = g.TIME
	g.t_left = 0.1
	await secs(1.0)
	check(g.state == "end" and not g.finished and not FileAccess.file_exists(g.SAVE_PATH), "the level is lost")
	await shot("6_lose")
	g._go_to("farm")
	g.queue_free()
	await process_frame
	await start(4, "farm", false)
	check(g.lvl == 4 and g.served == 0 and l.stars == 7 and l.perk("shoes") == 2, "same level from the start, stars and upgrades kept")
	check(g.TIME > limit and l.tries == 1, "%d seconds more" % int(g.TIME - limit))
	await shot("7_again")
	await play()
	g.t_left = 0.1
	await secs(0.5)
	g._go_to("deli")
	var moved: Dictionary = g._load_json(g.PROG_PATH)
	check(int(moved.lvl) == 4 and moved.theme == "deli", "another business after a loss is still level 4")
	# a level in progress from before the limit is not lost at once
	await start(4, "farm")
	g._persist()
	s = g._load_json(g.SAVE_PATH)
	s.t_left = -400.0
	s.erase("limit")
	g._save_json(g.SAVE_PATH, s)
	await start(4, "farm", false)
	check(g.t_left >= 90.0, "an older save gets time to finish")
	# express orders and money
	await start(6, "diner")
	await play()
	check(l.goal_num(l.goals[0]).ends_with("k"), "thousands are short: " + l.goal_num(l.goals[0]))
	g.served = 5
	for late in [false, true]:
		for i in g.kinds.size():
			for n in 4:
				g.make_unit(i, Vector3.ZERO)
		l._new_order()
		l.order.st = "wait"
		l.car_u = 1.0
		await secs(0.3)
		if not late:
			await shot("3_express")
		if late:
			l.order.t = l.order.max * 0.4
		for ln in l.order.lines:
			ln.got = ln.n
		await secs(4.5)
		check(l.done.express == 1, "late order is no express" if late else "fast order is express")
	# rules
	await start(5, "deli")
	var slow: float = g.grow_time(0)
	check(slow > g.kinds[0].grow * 1.2 and g.price_of(0) > g.kinds[0].price, "slow day: slower and dearer")
	await start(8, "deli")
	g.R.hire.lv = 2
	check(l.rule("staff") and not g._active_pads().any(func(r): return r.id == "hire"), "only two helpers on offer")
	await start(7, "mill")
	await shot("4_mill_card")
	await play()
	l.start_event("rush")
	l.served_one()
	check(l.done.rush == 1, "rush hour sales count")
	await shot("5_rush")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)
