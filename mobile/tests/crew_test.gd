# The people with a job of their own in Farm Rush: cashiers, the order helper and the workshop helper.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/crew_test.gd -- farm /tmp/crew
extends SceneTree

var g: Node
var l: Node
var out := "/tmp/crew"
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func secs(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

## Needs --fixed-fps: only the frames of a shot are drawn.
func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false

func stock(n: int) -> void:
	for k in g.kinds.size():
		if k == l.ki and g.crew.crafter != null:     # room for what the workshop makes
			while g.prods[k].pile.size() > 2:
				g.items.erase(g.prods[k].pile.pop_back())
			continue
		while g.prods[k].pile.size() < n:
			g.make_unit(k, Vector3.ZERO)

func fill_counter(n: int) -> void:
	for i in maxi(0, n - g.table_stack.size()):
		var it := {"k": 0, "pos": Vector3.ZERO, "from": Vector3.ZERO, "t": 1.0, "s": 1.0, "where": {"type": "table", "i": g.table_stack.size()}}
		g.table_stack.append(it)
		g.items.append(it)

func hire(id: String) -> void:
	g.bought[id] = true
	g._apply_unlock(id, true)

func look_at_spot(x: float, z: float) -> void:
	g.player.x = x
	g.player.z = z

func load_game() -> void:
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	l = g.life
	await secs(0.6)
	g._on_card_button("ready")
	l.ev_t = 9999.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var theme := args[0] if args.size() > 0 else "farm"
	if args.size() > 1:
		out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	RenderingServer.render_loop_enabled = false
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": 5, "theme": theme}))
	f = null
	await load_game()
	l.order_t = 9999.0
	# nobody at the counters: the money lies on the tray
	look_at_spot(1.6, -2.5)
	hire("stall")
	fill_counter(20)
	await secs(9.0)
	check(g.pile_amount > 0 and g.cash == 0, "without a cashier the money waits on the tray: %d" % g.pile_amount)
	var lying: int = g.pile_amount
	g.customers.filter(func(c): return c.st == "queue").map(func(c): c.want = 99)
	# the first cashier takes what lies there and what is paid at the first counter, not at the second one
	hire("cashier")
	await secs(1.0)
	check(g.cash >= lying, "the cashier counts the money from the tray")
	fill_counter(20)
	await secs(0.8)
	look_at_spot(0.6, 1.2)
	await secs(0.5)
	await shot("1_one_cashier")
	check(g.pile_amount > 0 and g.cash > lying, "one counter is served, the other one pays onto the tray")
	hire("cashier2")
	g.pile_amount = 0
	var cash0: float = g.cash
	fill_counter(20)
	await secs(1.3)
	check(g.pile_amount == 0 and g.cash > cash0, "two cashiers: all the money comes by itself")
	check(l.patience(0) > FarmData.patience_for(g.lvl), "customers wait longer for a cashier")
	for c in g.customers.filter(func(c): return c.st == "queue"):
		for it in c.held:
			g.items.erase(it)
		c.held = []
		c.got = 0
		c.want = 4
	look_at_spot(3.2, 1.0)
	await secs(0.6)
	fill_counter(5)
	await secs(0.5)
	await shot("2_two_cashiers")
	# the order helper loads a whole order while the player stands elsewhere
	for id in ["zone_w", "zone_n", "zone_e"]:
		g.bought[id] = true
		g._open_zone(id, false)
	hire("courier")
	look_at_spot(-2.2, 0.0)
	stock(8)
	l._new_order()
	var shown := false
	for i in 60 * 80:
		if i % 300 == 0:
			stock(8)
		if not shown and l.order.get("load", []).size() > 1 and g.crew.courier.stack.size() > 1:
			shown = true
			await shot("3_order_helper")
		if l.done.order > 0:
			break
		await process_frame
	check(l.done.order == 1, "the order helper delivers an order alone")
	# the workshop helper keeps the workshop going
	l.order_t = 9999.0
	hire("crafter")
	look_at_spot(10.4, 1.6)
	var made: int = l.done.make
	shown = false
	for i in 60 * 30:
		if i % 300 == 0:
			stock(8)
		if not shown and l.feed > 2 and g.crew.crafter.stack.size() > 1 and g.crew.crafter.mode == "give":
			shown = true
			await shot("4_workshop_helper")
		await process_frame
	check(l.done.make > made + 2, "the workshop helper keeps the workshop going: %d" % (l.done.make - made))
	if not g.work.raw.is_empty():
		check(l.done.proc > 2, "and the machines: %d" % l.done.proc)
	for h in [g.crew.courier, g.crew.crafter]:
		var tidy := true
		for i in h.stack.size():
			tidy = tidy and h.stack[i].where.i == i
		check(tidy and h.stack.size() <= g.crew.HOLD, "tidy hands")
	# the prices come after the cheap things
	var cost := {}
	for t in g.tiles:
		cost[t.id] = t.cost
	check(cost.crafter > cost.courier and cost.courier > 2 * cost.cashier2, "skilled helpers are dear: %s" % cost)
	g._persist()
	g.queue_free()
	await process_frame
	await load_game()
	check(g.crew.all_staffed() and g.crew.courier != null and g.crew.crafter != null, "everybody is back after leaving the game")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)
