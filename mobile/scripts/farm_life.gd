## Everything in Farm Rush besides selling at the counter: the three goals of a level, the delivery
## orders, the workshop (cows, sandwich grill, packing table), the things that happen on the farm and
## the lasting upgrades bought with stars. farm.gd owns the world and calls step() and draw().
extends Node

const EV_FIRST := 32.0
const EV_GAP := Vector2(24.0, 36.0)
const EVENT_TIME := {"birds": 24.0, "pig": 26.0, "rush": 16.0, "wind": 17.0}
const EVENT_COLOR := {"birds": Color("#3b4358"), "pig": Color("#d8628a"), "rush": Color("#e8842a"), "wind": Color("#22a35a")}
const FLOCK := 6
const LOAD_R := 1.35
const EXPRESS := 0.5       # an express order leaves with at least this much of its time left
const ORDER_STARS := 3     # so many orders of a level earn a star even when they are not a goal
const WANTED_EVENT := ["birds", "rush"]

var g: Node3D  # farm.gd
var ki := 3    # the workshop's goods

var goals: Array = []
var done := {"order": 0, "make": 0, "birds": 0, "work": 0, "proc": 0, "express": 0, "rush": 0, "streak": 0, "sell": 0}
var streak := 0         # customers served since the last one who left
var lost := 0
var twist := {}         # the rule of this level, see FarmData.TWISTS
var moods: Array = []   # a bar over each customer who is losing patience
var stars := 0          # in the bank
var stars_won := 0      # earned in this level, for the win card
var perks := {}
var tries := 0          # how many times this level has been lost
var ranks := {}         # business: how many times it has been finished

# the order on the road: st = "in" | "wait" | "out"
var order := {}
var order_t := 14.0
var car: Node3D
var car_u := 0.0
var wheels: Array = []
var spot: Node3D
var spot_mat: ShaderMaterial
# the workshop
var feed := 0
var feed_spot: Node3D
var feed_lbl: Label3D
var animals: Array = []
var workshop: Array = []
# events
var ev := {}
var ev_t := EV_FIRST
var ev_last := ""
var birds: Array = []
var pig: Node3D
var notes: Array = []   # banknotes lying about
# interface
var rows: Array = []
var order_panel: PanelContainer
var order_row: HBoxContainer
var order_bar: ProgressBar
var order_fill: StyleBoxFlat
var order_lbl: Label
var pill: PanelContainer
var pill_lbl: Label
var give_t := 0.0

# ================================================================ lasting progress
func load_progress(prog: Dictionary) -> void:
	# players from before the upgrades existed get the stars of the levels they have finished
	stars = int(prog.get("stars", (g.lvl - 1) * 3))
	var p = prog.get("perks", {})
	if p is Dictionary:
		for d in FarmData.PERKS:
			perks[d.id] = clampi(int(p.get(d.id, 0)), 0, FarmData.PERK_MAX)

	ranks = FarmData.ranks_from(prog, g.seen)
	tries = clampi(int(prog.get("tries", 0)), 0, FarmData.MERCY_MAX)

func rank(id: String) -> int:
	return int(ranks.get(id, 0))

func rank_up(id: String) -> void:
	ranks[id] = mini(rank(id) + 1, FarmData.RANK_MAX)

func perk(id: String) -> int:
	return int(perks.get(id, 0))

func save_progress(lvl: int) -> void:
	g._save_json(g.PROG_PATH, {"lvl": lvl, "stars": stars, "perks": perks, "ranks": ranks, "tries": tries, "theme": g.seen.back(), "seen": g.seen})

func add_stars(n: int) -> void:
	stars += n
	stars_won += n

func buy_perk(id: String) -> bool:
	var l := perk(id)
	if l >= FarmData.PERK_MAX or stars < FarmData.perk_cost(l):
		return false
	stars -= FarmData.perk_cost(l)
	perks[id] = l + 1
	return true

# ================================================================ set-up and saving
func setup() -> void:
	goals = FarmData.goals_for(g.lvl, g.theme)
	for q in goals:
		if q.type == "serve":
			g.GOAL = q.n
	twist = FarmData.twist_for(g.lvl)

func rule(id: String) -> bool:
	return twist.get("id", "") == id

func patience(lane := 0) -> float:
	return (g.crew.CALM if g.crew.staffed(lane) else 1.0) * FarmData.patience_for(g.lvl) * (0.65 if rule("crowd") else 1.0) * (1.4 if g.theme.has("work_goal") else 1.0)

## Called for every customer who walks away with goods.
func served_one() -> void:
	streak += 1
	done.streak = maxi(done.streak, streak)
	if rush():
		done.rush += 1

## Called for every customer who got nothing and had enough.
func lost_one() -> void:
	var mattered := streak >= 3 and wants("streak")
	streak = 0
	lost += 1
	if mattered:
		g._hint("A customer left. The row starts again", 3.0)
	elif lost == 1:
		g._hint("Customers leave when the counter stays empty", 4.0)
	refresh()

## Called for every unit sold, at the counter or in an order.
func sold(k: int) -> void:
	for q in goals:
		if q.type == "sell" and q.k == k:
			done.sell += 1

func save_state() -> Dictionary:
	return {"done": done, "feed": feed, "won": stars_won, "streak": streak, "lost": lost}

func restore(d: Dictionary) -> void:
	var dn = d.get("done", {})
	if dn is Dictionary:
		for k in done:
			done[k] = int(dn.get(k, 0))
	feed = clampi(int(d.get("feed", 0)), 0, FarmData.FEED_CAP)
	stars_won = int(d.get("won", 0))
	streak = int(d.get("streak", 0))
	lost = int(d.get("lost", 0))

func build() -> void:
	# loading place inside the fence, next to where the vehicle stops
	var a := _marker(FarmData.LOAD, "Load here", Color("#2aa7a0"), 1.9)
	spot = a[0]
	spot_mat = a[1]
	var b := _marker(FarmData.FEED, g.theme.feed_name, Color("#c98a2b"), 2.0)
	feed_spot = b[0]
	feed_lbl = b[2]
	for d in g.theme.workshop:
		var n: Node3D = g._inst(d[0], Vector3(d[1], 0, d[2]), d[3], d[4])
		n.visible = open()
		workshop.append(n)
		if String(d[0]).ends_with("cow.glb"):
			animals.append({"node": n, "ph": randf() * 6.0, "s": n.scale.x})
	feed_spot.visible = open()
	car = Node3D.new()
	g.add_child(car)
	for d in g.theme.vehicle:
		var n: Node3D = g._inst(d[0], Vector3(d[1], 0, d[2]), d[3], d[4])
		n.reparent(car, false)
	if g.theme.has("van_paint"):
		Look.paint_van(car, g.theme.van_paint[0], g.theme.van_paint[1], g.theme.van_paint[2])
		wheels = car.find_children("wheel_*", "Node3D", true, false)
	Look.contact_shadow(car, Vector2(5.6, 2.2) if g.theme.vehicle.size() > 1 else Vector2(4.7, 2.3), 0.5, 0.015)
	car.visible = false

## Materials of everyone who only comes during play, see Look.warm_up. Their models are loaded here, too,
## and stay loaded, so the first customer does not stop the game.
var later: Array = []
func later_materials() -> Array:
	var out := []
	for path in g.theme.customers + [g.theme.helper, g.theme.cashier, g.theme.courier[0], g.theme.crafter[0]]:
		later.append(load(path))
		var ch: Dictionary = g._make_char(path)
		for m in ch.model.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				out.append(m.get_active_material(i))
		g.chars.erase(ch)
		ch.root.free()
	for path in [FarmData.R + "pig.glb", FarmData.W + g.theme.get("bird", "crow.glb"), FarmData.W + g.theme.get("bird", "crow_fly.glb")]:
		later.append(load(path))
		var n: Node3D = g._inst(path, Vector3.ZERO)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				out.append(m.get_active_material(i))
		n.free()
	return out

func _marker(at: Vector2, text: String, col: Color, size: float) -> Array:
	var root := Node3D.new()
	g.add_child(root)
	root.position = Vector3(at.x, 0, at.y)
	root.rotation.y = g.CAM_YAW
	var quad := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(size, size)
	quad.mesh = qm
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://scripts/pad.gdshader")
	pm.set_shader_parameter("tint", col)
	pm.set_shader_parameter("fill", 0.0)
	pm.render_priority = -1
	quad.material_override = pm
	quad.position.y = 0.065
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quad)
	var t: Label3D = g._flat_label(36, Color("#fffaf0"), col.darkened(0.6))
	t.text = text
	var tw: float = g.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.font_size).x
	t.pixel_size = minf(0.0024, size * 0.84 / maxf(tw, 1.0))
	t.position = Vector3(0, 0.1, -size * 0.34)
	root.add_child(t)
	var n: Label3D = g._flat_label(50, Color("#fffbe8"), Color.BLACK)
	n.position = Vector3(0, 0.1, size * 0.14)
	root.add_child(n)
	return [root, pm, n]

func open() -> bool:
	return g.zone_open.has(g.kinds[ki].zone)

func zone_opened(anim: bool) -> void:
	g.work.zone_opened(anim)
	if not open() or feed_spot.visible:
		return
	feed_spot.visible = true
	for i in workshop.size():
		if anim:
			g._pop_in(workshop[i], 0.8 + i * 0.15)
		else:
			workshop[i].visible = true
	if anim:
		g._hint(g.theme.feed_hint, 6.0)

# ================================================================ goals
func have(q: Dictionary) -> int:
	match q.type:
		"serve": return g.served
		"areas": return g.zone_open.size() - 1
		"helpers": return g.R.hire.lv
		"earn": return int(g.earned)
		"upgrade": return g.lv("p%d" % q.k) + 1
		"streak": return done.streak if done.streak >= q.n else streak
	return done[q.type]

func complete() -> bool:
	for q in goals:
		if have(q) < q.n:
			return false
	return true

func goal_text(q: Dictionary) -> String:
	match q.type:
		"serve": return "Serve customers"
		"order": return "Deliver orders"
		"express": return "Express orders"
		"rush": return "Rush hour sales"
		"streak": return "Serve in a row"
		"earn": return "Earn money"
		"sell": return "Sell %s" % g.kinds[q.k].label.to_lower()
		"upgrade": return "Improve %s" % g.kinds[q.k].label.to_lower()
		"make": return g.theme.make_goal
		"work": return g.theme.work_goal
		"proc": return g.theme.proc_goal
		"birds": return "Chase off crows"
		"areas": return "Open new areas"
	return "Hire helpers"

## Money goals run into thousands and have to fit next to the bar.
func goal_num(q: Dictionary) -> String:
	var h := mini(have(q), q.n)
	if q.type != "earn":
		return "%d/%d" % [h, q.n]
	return "%s/%s" % [_short(h), _short(q.n)]

func _short(v: int) -> String:
	return str(v) if v < 1000 else "%.1fk" % (floorf(v / 100.0) / 10.0)

func wants(type: String) -> bool:
	for q in goals:
		if q.type == type and have(q) < q.n:
			return true
	return false

func count(type: String) -> void:
	done[type] += 1
	refresh()

## Redraws the goal list; a goal that has just been met gets its moment.
func refresh() -> void:
	for i in rows.size():
		var q: Dictionary = goals[i]
		var r: Dictionary = rows[i]
		var h := mini(have(q), q.n)
		r.num.text = goal_num(q)
		r.bar.value = h
		var full := h >= int(q.n)
		if full != r.full:
			r.full = full
			r.num.add_theme_color_override("font_color", g.GREEN if full else g.TEXT)
			r.name.add_theme_color_override("font_color", g.MUTED if full else g.TEXT)
			if full and g.state == "play" and not complete():
				Sfx.play("unlock", 1.15)
				g._banner("Goal complete", goal_text(q))
				g._confetti(Vector3(g.player.x, 1.4, g.player.z), 50)
	if g.state == "play" and not g.finished and complete():
		g._level_done()

# ================================================================ loop
func step(dt: float) -> void:
	for i in range(g.items.size() - 1, -1, -1):
		if swallows(g.items[i]):
			g.items.remove_at(i)
	_step_order(dt)
	_step_feed(dt)
	_step_event(dt)

# ---------------------------------------------------------------- delivery orders
func _new_order() -> void:
	var avail := []
	for i in g.kinds.size():
		if g.prod_on(i) and (not g.prods[i].pile.is_empty() or (feed > 0 if i == ki else g.work.has_raw(i))):
			avail.append(i)
	avail.shuffle()
	avail = avail.slice(0, 3)
	var units := clampi(4 + g.lvl / 2 + done.order, 4, 12)
	if avail.size() == 1:
		units = mini(units, 6)
	if rule("bulk"):
		units = units * 3 / 2
	var lines := []
	var value := 0
	for j in avail.size():
		var n := units / avail.size() + (1 if j < units % avail.size() else 0)
		if avail[j] == ki:
			n = mini(n, 3)
		if n > 0:
			lines.append({"k": avail[j], "n": n, "got": 0})
			value += n * int(g.kinds[avail[j]].price)
	var t := 48.0 + units * 5.0
	order = {"st": "in", "lines": lines, "t": t, "max": t, "pay": int(value * (2.8 if rule("bulk") else 2.2)), "load": []}
	car_u = 0.0
	car.visible = true
	_fill_order_panel()
	g._banner("New order", "Load it while the bar is gold" if wants("express") else "Load the %s" % g.theme.vehicle_name)
	Sfx.play("newpad", 0.85)

func need(k: int) -> int:
	if order.is_empty() or order.st == "out":
		return 0
	for l in order.lines:
		if l.k == k:
			return l.n - l.got
	return 0

## Helpers leave this many units of an ordered kind on the pile for the player.
func reserve(k: int) -> int:
	return mini(need(k), 5)

func _step_order(dt: float) -> void:
	if order.is_empty():
		order_t -= dt
		if order_t <= 0.0 and g.served >= 4:
			_new_order()
		return
	match order.st:
		"in":
			car_u = minf(1.0, car_u + dt / 3.4)
			if car_u >= 1.0:
				order.st = "wait"
		"wait":
			order.t -= dt
			give_t -= dt
			if give_t <= 0.0 and g._near(g.player, FarmData.LOAD.x, FarmData.LOAD.y, LOAD_R) and _load_one(g.player):
				give_t = 0.09
			var left := 0
			for l in order.lines:
				left += l.n - l.got
			if left == 0:
				_order_out(true)
			elif order.t <= 0.0:
				_order_out(false)
		"out":
			car_u += dt / 3.6
			if car_u >= 1.0:
				for it in order.load:
					g.items.erase(it)
				car.visible = false
				order = {}
				order_t = 11.0
				return
	var u := 1.0 - pow(1.0 - car_u, 2.0) if order.st != "out" else car_u * car_u
	var c: Array = FarmData.ROAD_IN if order.st != "out" else FarmData.ROAD_OUT
	var p: Vector2 = c[0].bezier_interpolate(c[1], c[2], c[3], u)
	var d: Vector2 = c[0].bezier_derivative(c[1], c[2], c[3], minf(u, 0.985))
	var went := Vector2(p.x - car.position.x, p.y - car.position.z).length()
	if went < 2.0:
		for w in wheels:
			w.rotate_object_local(Vector3.BACK, went / 0.3)
	car.position = Vector3(p.x, 0.0, p.y)
	car.rotation.y = atan2(d.y, -d.x)
	if order.st != "wait":
		car.position.y = absf(sin(g.time * 17.0)) * 0.012

func _load_one(ch: Dictionary) -> bool:
	var st: Array = ch.stack
	for i in range(st.size() - 1, -1, -1):
		var it: Dictionary = st[i]
		if need(it.k) <= 0:
			continue
		_take_from_hands(ch, i)
		for l in order.lines:
			if l.k == it.k:
				l.got += 1
		g._move_item(it, {"type": "car", "i": order.load.size()})
		order.load.append(it)
		sold(it.k)
		Sfx.play("drop", 0.95 + order.load.size() * 0.04)
		g._buzz(8)
		_fill_order_panel()
		return true
	return false

## Takes the i-th thing out of somebody's hands and lets the rest slide down.
func _take_from_hands(ch: Dictionary, i: int) -> void:
	var st: Array = ch.stack
	st.remove_at(i)
	for j in st.size():
		st[j].where.i = j

func _order_out(ok: bool) -> void:
	order.st = "out"
	car_u = 0.0
	order_panel.visible = false
	if ok:
		# orders beyond the goal still pay cash, but no more stars, so nobody has to stall for them
		var star: bool = wants("order") or done.order < ORDER_STARS
		var fast: bool = order.t >= order.max * EXPRESS
		if star:
			add_stars(1)
			save_progress(g.lvl)
		var at := Vector3(FarmData.LOAD.x, 1.0, FarmData.LOAD.y)
		for i in 10:
			g._fly_bill(car.position + Vector3(randf_range(-1, 1), 1.0, 0), "player", order.pay / 10 + (order.pay % 10 if i == 0 else 0))
		g._float_text(at + Vector3(0, 1.4, 0), ("+$%d  +1 star" if star else "+$%d") % order.pay, Color("#ffd23f"), 36)
		g._confetti(at, 60)
		g._feel(0.35, 30)
		Sfx.play("register", 0.9)
		if fast:
			done.express += 1
		elif wants("express"):
			g._hint("Delivered, but not in time for express", 3.0)
		count("order")
	else:
		g._hint("The order left without a full load", 3.0)

func car_slot(i: int) -> Vector3:
	# four columns by two rows on the trailer; the van just swallows the goods
	if g.theme.vehicle.size() < 2:
		return car.transform * Vector3(2.0, 0.9, 0.0)
	return car.transform * Vector3(0.95 + (i / 2 % 4) * 0.52, 0.71 + (i / 8) * g.STEP * 0.8, -0.3 + (i % 2) * 0.6)

## True while the player stands at a waiting vehicle; the camera then shows both.
func loading() -> bool:
	return not order.is_empty() and order.st == "wait" and g._near(g.player, FarmData.LOAD.x, FarmData.LOAD.y, 2.0)

func level_over() -> void:
	order_panel.visible = false
	for m in moods:
		m.visible = false
	if not ev.is_empty():
		_end_event("")

func swallows(it: Dictionary) -> bool:
	return it.t >= 1.0 and (it.where.type in ["trough", "machine"] or (it.where.type == "car" and g.theme.vehicle.size() < 2))

# ---------------------------------------------------------------- the workshop
func _step_feed(dt: float) -> void:
	if not open():
		return
	give_t -= dt
	if give_t <= 0.0 and feed < FarmData.FEED_CAP and g._near(g.player, FarmData.FEED.x, FarmData.FEED.y, 1.15):
		if feed_one(g.player):
			give_t = 0.12
			g._buzz(8)
	feed_lbl.text = "%d/%d" % [feed, FarmData.FEED_CAP]

## Puts one thing from somebody's hands into the workshop.
func feed_one(ch: Dictionary) -> bool:
	if feed >= FarmData.FEED_CAP:
		return false
	for i in range(ch.stack.size() - 1, -1, -1):
		var it: Dictionary = ch.stack[i]
		if it.k == ki:
			continue
		_take_from_hands(ch, i)
		g._move_item(it, {"type": "trough"})
		feed += 1
		if is_same(ch, g.player):
			Sfx.play("drop", 0.8 + feed * 0.03)
		return true
	return false

## Called by the production loop: may the workshop start or finish one more unit?
func can_make() -> bool:
	return feed >= FarmData.FEED_PER

func made() -> void:
	feed -= FarmData.FEED_PER
	count("make")

# ---------------------------------------------------------------- things that happen
func _step_event(dt: float) -> void:
	if ev.is_empty():
		ev_t -= dt
		if ev_t <= 0.0:
			start_event(_pick_event())
		return
	ev.t -= dt
	match ev.id:
		"birds": _step_birds(dt)
		"pig": _step_pig(dt)
		"wind":
			for i in range(notes.size() - 1, -1, -1):
				var n: Dictionary = notes[i]
				n.t = minf(1.0, n.t + dt * 1.3)
				if n.t >= 1.0 and g._near(g.player, n.at.x, n.at.z, 1.0):
					g._fly_bill(n.at + Vector3(0, 0.2, 0), "player", n.v)
					notes.remove_at(i)
			if notes.is_empty():
				_end_event("All of it caught!")
				return
	if not ev.is_empty() and ev.t <= 0.0:
		_end_event("")

func _pick_event() -> String:
	for id in WANTED_EVENT:
		if wants(id) and ev_last != id:
			return id
	var list := ["birds", "rush", "wind"]
	if g.theme.id == "farm" or g.theme.has("pig"):
		list.append("pig")
	list.erase(ev_last)
	return list[randi() % list.size()]

func start_event(id: String) -> void:
	ev = {"id": id, "t": EVENT_TIME[id]}
	ev_last = id
	match id:
		"birds":
			# they go for the fullest pile
			var best := 0
			for i in g.kinds.size():
				if g.prod_on(i) and i != ki and g.prods[i].pile.size() > g.prods[best].pile.size():
					best = i
			var k: Dictionary = g.kinds[best]
			ev.k = best
			ev.c = Vector2(k.x, k.z - (1.5 if k.has("crop") else 0.0))
			ev.eat = 3.0
			for i in FLOCK:
				var to: Vector2 = ev.c + Vector2(randf_range(-1.2, 1.2), randf_range(-0.9, 0.9 if k.has("crop") else 0.6))
				_add_bird(to, i)
			ev.text = "%s on the %s!" % ["Gulls" if g.theme.has("bird") else "Crows", k.label.to_lower()]
		"pig":
			pig = g._inst(FarmData.R + "pig.glb", Vector3(-4.5, 0, -5.0), 1.0)
			ev.p = Vector2(-4.5, -5.0)
			ev.v = Vector2(1, 0)
			ev.turn = 0.0
			ev.text = "The pig got out, catch it!"
		"rush":
			ev.text = "Rush hour, prices +50%"
		"wind":
			var rects: Array = g._zone_rects_open()
			var v := maxi(2, int(ceil(g.kinds[0].price * 0.9)))
			for i in 16:
				var r: Rect2 = rects[0] if i < 9 else rects[randi() % rects.size()]
				var p: Vector2 = g._clamp_pos(randf_range(r.position.x + 1, r.end.x - 1), randf_range(r.position.y + 1, r.end.y - 1.2))
				notes.append({"at": Vector3(p.x, 0.08, p.y), "from": Vector3(p.x + 7, 5.0, p.y - 4), "t": -randf() * 0.5, "r": randf() * TAU, "v": v})
			ev.text = "Cash in the wind, grab it!"
	Sfx.play("newpad", 1.25)
	g._buzz(25)
	_show_pill()

func _end_event(praise: String) -> void:
	if praise != "":
		g._float_text(Vector3(g.player.x, 2.3, g.player.z), praise, Color("#8cff7a"), 34)
	if ev.id == "birds":
		for b in birds:
			b.away = true
	if pig:
		g._pop_out(pig, 0.0)
		pig = null
	notes.clear()
	ev = {}
	ev_t = randf_range(EV_GAP.x, EV_GAP.y) * (0.4 if rule("busy") else 1.0)
	pill.visible = false

func _add_bird(to: Vector2, i: int) -> void:
	var a: Node3D = g._inst(FarmData.W + g.theme.get("bird", "crow.glb"), Vector3.ZERO, 1.25)
	var b: Node3D = g._inst(FarmData.W + g.theme.get("bird", "crow_fly.glb"), Vector3.ZERO, 1.25)
	a.visible = false
	var from := Vector3(to.x - 9.0 - i, 6.5 + i * 0.4, to.y - 7.0)
	birds.append({"sit": a, "fly": b, "pos": from, "to": Vector3(to.x, 0.3 if g.kinds[ev.k].has("crop") else 0.06, to.y), "away": false, "yaw": 0.0, "ph": randf() * 6.0, "wait": i * 0.16})

func _step_birds(dt: float) -> void:
	var settled := 0
	for b in birds:
		if b.pos.distance_to(b.to) < 0.1:
			settled += 1
	if settled == 0:
		return
	if g._near(g.player, ev.c.x, ev.c.y, 2.5):
		var pay := int(g.kinds[0].price) * 4
		g._fly_bill(Vector3(ev.c.x, 0.6, ev.c.y), "player", pay)
		Sfx.play("zone", 1.5)
		g._feel(0.3, 25)
		_end_event("Shoo!  +$%d" % pay)
		count("birds")
		return
	ev.eat -= dt
	if ev.eat <= 0.0:
		ev.eat = 2.2
		var pile: Array = g.prods[ev.k].pile
		if not pile.is_empty():
			var it: Dictionary = pile.pop_back()
			g.items.erase(it)
			g._float_text(it.pos + Vector3(0, 0.5, 0), "-1", Color("#ff8a80"), 28)

func _step_pig(dt: float) -> void:
	var me := Vector2(g.player.x, g.player.z)
	var away: Vector2 = ev.p - me
	if away.length() < 1.05 and ev.t < EVENT_TIME.pig - 1.0:
		var pay := int(g.kinds[0].price) * 7
		g._fly_bill(Vector3(ev.p.x, 0.6, ev.p.y), "player", pay)
		g._confetti(Vector3(ev.p.x, 0.6, ev.p.y), 40)
		g._feel(0.35, 30)
		Sfx.play("unlock")
		_end_event("Got it!  +$%d" % pay)
		return
	ev.turn -= dt
	if ev.turn <= 0.0:
		ev.turn = randf_range(0.7, 1.4)
		ev.v = Vector2.from_angle(randf() * TAU)
	var v: Vector2 = ev.v
	if away.length() < 3.2:
		v = (v * 0.7 + away.normalized()).normalized()
	var sp := 3.1 if away.length() < 3.2 else 1.9
	var np: Vector2 = g._clamp_pos(ev.p.x + v.x * sp * dt, ev.p.y + v.y * sp * dt)
	if np.distance_to(ev.p) < sp * dt * 0.6:
		ev.v = -ev.v.rotated(randf_range(-0.9, 0.9))  # ran into a fence
	ev.p = np
	pig.position = Vector3(np.x, absf(sin(g.time * 13.0)) * 0.07 * sp / 3.1, np.y)
	pig.rotation.y = lerp_angle(pig.rotation.y, atan2(v.x, v.y), minf(1.0, dt * 9.0))
	pig.rotation.x = sin(g.time * 13.0) * 0.07

func rush() -> bool:
	return not ev.is_empty() and ev.id == "rush"

## Birds sitting on a field stop it from growing.
func blocked(k: int) -> bool:
	return not ev.is_empty() and ev.id == "birds" and ev.k == k

# ---------------------------------------------------------------- guide arrow
func arrow_target():
	if not ev.is_empty():
		if ev.id == "birds":
			return [ev.c, 1.9]
		if ev.id == "pig":
			return [ev.p, 1.5]
	if not order.is_empty() and order.st == "wait":
		for it in g.player.stack:
			if need(it.k) > 0:
				return [FarmData.LOAD, 1.9]
		if done.order == 0 and g.player.stack.is_empty():
			for l in order.lines:
				if l.got < l.n and not g.prods[l.k].pile.is_empty():
					return [Vector2(g.kinds[l.k].x, g.kinds[l.k].z), 1.8]
	return null

# ================================================================ drawing
func draw(dt: float) -> void:
	var on: bool = not order.is_empty() and order.st != "out"
	spot.visible = on and g.state == "play"
	if on:
		var got := 0
		var all := 0
		for l in order.lines:
			got += l.got
			all += l.n
		spot_mat.set_shader_parameter("fill", float(got) / all)
		order_bar.value = order.t / order.max
		if wants("express"):
			order_fill.bg_color = UI.GOLD if order.t >= order.max * EXPRESS else Color("#2aa7a0")
		order_lbl.text = "%d s" % ceili(order.t)
		order_lbl.add_theme_color_override("font_color", g.RED if order.t < 12.0 else g.MUTED)
	_draw_moods()
	if not ev.is_empty():
		pill_lbl.text = "%s  %d" % [ev.text, ceili(maxf(0.0, ev.t))]
	for a in animals:
		# breathing, and heads down over the trough while there is something in it
		var eat := 1.0 if feed > 0 else 0.0
		a.node.rotation.x = lerpf(a.node.rotation.x, eat * (0.05 + sin(g.time * 3.0 + a.ph) * 0.035), minf(1.0, dt * 4.0))
	for i in range(birds.size() - 1, -1, -1):
		var b: Dictionary = birds[i]
		b.wait -= dt
		if b.away and b.to.y < 5.0:
			b.to = b.pos + Vector3(randf_range(5, 11), 9.0, randf_range(-13, -7))
		var d: Vector3 = b.to - b.pos
		var l := d.length()
		var flying := l > 0.06
		if flying and (b.wait <= 0.0 or b.away):
			b.pos += d / l * minf(l, dt * (9.0 if b.away else clampf(l * 2.2, 2.0, 9.0)))
			b.yaw = lerp_angle(b.yaw, atan2(d.x, d.z), minf(1.0, dt * 8.0))
		b.sit.visible = not flying
		b.fly.visible = flying
		var n: Node3D = b.fly if flying else b.sit
		n.position = b.pos
		n.rotation.y = b.yaw
		if flying:
			n.scale.y = 1.25 * (1.0 + sin(g.time * 24.0 + b.ph) * 0.5)
			n.rotation.z = sin(g.time * 24.0 + b.ph) * 0.12
		else:
			n.rotation.x = maxf(0.0, sin(g.time * 6.0 + b.ph)) * 0.7
		if b.away and not flying:
			b.sit.queue_free()
			b.fly.queue_free()
			birds.remove_at(i)

## A bar over customers at the counter who are losing patience. It stays at the edge of the screen when the
## counter is out of sight.
func _draw_moods() -> void:
	var front: Array = g.customers.filter(func(c): return c.st == "queue").slice(0, g.lanes())
	for i in moods.size():
		var m: PanelContainer = moods[i]
		var left := 1.0
		if i < front.size() and front[i].got == 0 and g.state == "play" and g.served >= g.GRACE:
			left = 1.0 - front[i].wait / patience(i)
		m.visible = left < 0.6
		if m.visible:
			m.get_meta("bar").value = left
			var at: Vector2 = g.cam.unproject_position(Vector3(front[i].x, 2.15, front[i].z))
			var all: Vector2 = get_viewport().get_visible_rect().size
			at = at.clamp(Vector2(90, 420), all - Vector2(90, 200))
			if i == 1 and moods[0].visible and absf(moods[0].position.x + m.size.x / 2.0 - at.x) < m.size.x:
				at.y = moods[0].position.y - m.size.y / 2.0 - 8.0
			m.position = at - m.size / 2.0

## Banknotes on the ground, drawn with the other bills of the farm.
func note_transforms() -> Array:
	var out := []
	for n in notes:
		var t := clampf(n.t, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - t, 2.0)
		var p: Vector3 = n.from.lerp(n.at, e)
		p.x += sin(e * 9.0) * (1.0 - e) * 1.5
		var y := absf(sin(g.time * 4.0 + n.r)) * 0.09 if t >= 1.0 else 0.0
		out.append(Transform3D(Basis.from_euler(Vector3((1.0 - e) * 7.0, n.r + g.time * 0.4, 0)).scaled(Vector3.ONE * 1.35), p + Vector3(0, y, 0)))
	return out

# ================================================================ interface
func _bar(w: float, h: int, c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for s in [["background", UI.TRACK], ["fill", c]]:
		var st: StyleBoxFlat = g._style(s[1], h / 2, false)
		st.set_content_margin_all(0)
		b.add_theme_stylebox_override(s[0], st)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func build_ui(root: Control, top: float) -> void:
	# the goals of the level, top left
	var gp: PanelContainer = g._chip()
	gp.position = Vector2(20, top)
	gp.custom_minimum_size = Vector2(404, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	gp.add_child(vb)
	for q in goals:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var n: Label = g._label(goal_text(q), 20, g.TEXT, false)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(n)
		if q.type in ["sell", "upgrade"]:
			n.text = "Sell" if q.type == "sell" else "Improve"
			n.size_flags_horizontal = Control.SIZE_FILL
			var ic := _goods_icon(q.k, Vector2(44, 30))
			ic.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
			r.add_child(ic)
		var b := _bar(84, 10, g.GREEN)
		b.max_value = q.n
		r.add_child(b)
		var c: Label = g._label("", 21, g.TEXT)
		c.custom_minimum_size = Vector2(86, 0)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(c)
		vb.add_child(r)
		rows.append({"name": n, "bar": b, "num": c, "full": false})
	root.add_child(gp)
	# the order, top right, only while a vehicle is here
	order_panel = g._chip()
	order_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	order_panel.offset_left = -276
	order_panel.offset_right = -20
	order_panel.offset_top = top
	var ob := VBoxContainer.new()
	ob.add_theme_constant_override("separation", 4)
	order_panel.add_child(ob)
	var head := HBoxContainer.new()
	var ot: Label = g._label("Order", 20, g.TEXT)
	ot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(ot)
	order_lbl = g._label("", 20, g.MUTED)
	head.add_child(order_lbl)
	ob.add_child(head)
	order_row = HBoxContainer.new()
	order_row.alignment = BoxContainer.ALIGNMENT_CENTER
	order_row.add_theme_constant_override("separation", 8)
	ob.add_child(order_row)
	order_bar = _bar(0, 8, Color("#2aa7a0"))
	order_bar.max_value = 1.0
	order_bar.step = 0.001
	order_fill = order_bar.get_theme_stylebox("fill")
	ob.add_child(order_bar)
	order_panel.visible = false
	root.add_child(order_panel)
	for i in 2:
		var m: PanelContainer = g._tag("Waiting", g.SURFACE_SOLID)
		var mb := VBoxContainer.new()
		mb.add_theme_constant_override("separation", 2)
		var t: Label = m.get_child(0)
		t.add_theme_color_override("font_color", g.TEXT)
		t.reparent(mb, false)
		m.add_child(mb)
		var b := _bar(96, 12, g.RED)
		b.max_value = 1.0
		b.step = 0.01
		mb.add_child(b)
		m.set_meta("bar", b)
		m.visible = false
		root.add_child(m)
		moods.append(m)
	# what is going on right now
	pill = g._chip(g.INK)
	pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.offset_top = top + 60 + 30 * goals.size()
	pill_lbl = g._label("", 25, Color.WHITE)
	pill.add_child(pill_lbl)
	pill.visible = false
	root.add_child(pill)
	refresh()

func _show_pill() -> void:
	(pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = EVENT_COLOR[ev.id]
	pill_lbl.text = "%s  %d" % [ev.text, ceili(ev.t)]
	pill.reset_size()
	pill.visible = true
	pill.pivot_offset = pill.size / 2.0
	pill.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(pill, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _goods_icon(k: int, size: Vector2) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = load("res://assets/icons/%s.png" % g.kinds[k].id)
	ic.custom_minimum_size = size
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic

func _fill_order_panel() -> void:
	for c in order_row.get_children():
		order_row.remove_child(c)
		c.queue_free()
	for l in order.lines:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -4)
		box.add_child(_goods_icon(l.k, Vector2(62, 52)))
		var ok: bool = l.got >= l.n
		box.add_child(g._label("%d/%d" % [l.got, l.n], 21, g.GREEN if ok else g.TEXT))
		order_row.add_child(box)
	order_panel.visible = true

## The list of lasting upgrades. closed is called when the player leaves it.
func show_perks(closed: Callable) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.045, 0.07, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	g.ui.add_child(dim)
	var p := PanelContainer.new()
	var st: StyleBoxFlat = g._style(g.SURFACE_SOLID, 36)
	st.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 20
	p.offset_right = -20
	p.offset_bottom = -UI.bottom_pad()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dim.add_child(p)
	_perk_rows(p, dim, closed)

func _perk_rows(p: PanelContainer, dim: Control, closed: Callable) -> void:
	for c in p.get_children():
		p.remove_child(c)
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var head := HBoxContainer.new()
	var t: Label = UI.title("Grow your farm", 62)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(t)
	head.add_child(_star(34))
	head.add_child(g._label(" %d" % stars, 38, g.TEXT))
	vb.add_child(head)
	var sub: Label = g._label("These stay with you in every level.", 23, g.MUTED, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(sub)
	for d in FarmData.PERKS:
		var l := perk(d.id)
		var row := PanelContainer.new()
		var rs: StyleBoxFlat = g._style(UI.TILE, 20, false)
		rs.content_margin_left = 20
		rs.content_margin_right = 12
		row.add_theme_stylebox_override("panel", rs)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row.add_child(hb)
		var tx := VBoxContainer.new()
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.add_theme_constant_override("separation", 0)
		var a: Label = g._label(d.name, 27, g.TEXT)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tx.add_child(a)
		var b: Label = g._label(d.text, 20, g.MUTED, false)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tx.add_child(b)
		var bar := _bar(0, 8, g.GOLD)
		bar.max_value = FarmData.PERK_MAX
		bar.value = l
		tx.add_child(bar)
		hb.add_child(tx)
		var full := l >= FarmData.PERK_MAX
		var ok: bool = not full and stars >= FarmData.perk_cost(l)
		var btn: Button = UI.button("Max" if full else str(FarmData.perk_cost(l)), g.GREEN if ok else UI.TRACK, UI.INK if ok else UI.MUTED, 84)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		btn.custom_minimum_size.x = 132
		btn.disabled = not ok
		btn.add_theme_color_override("font_disabled_color", UI.MUTED)
		btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
		if not full:
			btn.icon = star_icon()
			for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				btn.add_theme_color_override(c, UI.INK)
			btn.add_theme_constant_override("h_separation", 6)
		btn.set_meta("perk", d.id)
		btn.pressed.connect(func() -> void:
			if buy_perk(d.id):
				save_progress(g.lvl + 1 if g.finished else g.lvl)
				Sfx.play("unlock", 1.0 + perk(d.id) * 0.05)
				g._buzz(20)
				_perk_rows(p, dim, closed))
		hb.add_child(btn)
		vb.add_child(row)
	var back: Button = UI.button("Done", UI.accent())
	back.pressed.connect(func() -> void:
		Sfx.play("click")
		dim.queue_free()
		closed.call())
	vb.add_child(back)

## The map: every business with a picture and its rank. go is called with the id of the one the player taps.
func show_map(suggested: String, go: Callable) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.045, 0.07, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	g.ui.add_child(dim)
	var p := PanelContainer.new()
	var st: StyleBoxFlat = g._style(g.SURFACE_SOLID, 36)
	st.set_content_margin_all(24)
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 20
	p.offset_right = -20
	p.offset_bottom = -UI.bottom_pad()
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dim.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	var t: Label = UI.title("Where to next?", 62)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(t)
	var sub: Label = g._label("Finish a business again and it sells for %d%% more." % int(FarmData.RANK_PAY * 100), 23, g.MUTED, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for th in FarmData.THEMES:
		if th.id == suggested:
			vb.add_child(_place(th, Vector2(632, 236), true, go))
		else:
			grid.add_child(_place(th, Vector2(310, 190), false, go))
	vb.add_child(grid)
	if g.state != "end":
		var back: Button = UI.button("Back", UI.TILE, UI.TEXT, 84)
		back.pressed.connect(func() -> void:
			Sfx.play("click")
			dim.queue_free())
		vb.add_child(back)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.2)

func _place(th: Dictionary, size: Vector2, big: bool, go: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	b.set_meta("place", th.id)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, g._style(UI.TILE, 24, false))
	var pic := TextureRect.new()
	pic.texture = load("res://assets/places/%s.jpg" % th.id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	# a dark foot under the name
	var foot := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.05, 0.07, 0.1, 0.62)
	foot.add_theme_stylebox_override("panel", fs)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -70
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(foot)
	var n: Label = g._label(th.name, 34 if big else 26, Color.WHITE)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	n.position = Vector2(16, 0 if big else 4)
	foot.add_child(n)
	var l := rank(th.id)
	var info := "+%d%% prices" % int(round(l * FarmData.RANK_PAY * 100)) if l > 0 else "Not finished yet"
	var i: Label = g._label(info, 19, Color(1, 1, 1, 0.85), false)
	i.position = Vector2(16, 40 if big else 36)
	foot.add_child(i)
	foot.draw.connect(func() -> void:
		var stars_at := foot.size.x - 16.0 - FarmData.RANK_MAX * 22.0
		for k in FarmData.RANK_MAX:
			foot.draw_colored_polygon(star_points(Vector2(stars_at + 11 + k * 22, 50), 10.0), g.GOLD if k < l else Color(1, 1, 1, 0.28)))
	if l == 0:
		var tag: Control = g._tag("New", g.GREEN)
		tag.visible = true
		tag.position = Vector2(12, 12)
		b.add_child(tag)
	b.pressed.connect(func() -> void:
		Sfx.play("unlock")
		go.call(th.id))
	return b

static var _icon: ImageTexture

## A small white star for the price buttons.
static func star_icon() -> ImageTexture:
	if _icon == null:
		var s := 30
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		var poly := star_points(Vector2(s, s) * 2.0, s * 1.95)
		for y in s:
			for x in s:
				var a := 0
				for k in 16:
					if Geometry2D.is_point_in_polygon(Vector2(x * 4 + k % 4 + 0.5, y * 4 + k / 4 + 0.5), poly):
						a += 1
				img.set_pixel(x, y, Color(1, 1, 1, a / 16.0))
		_icon = ImageTexture.create_from_image(img)
	return _icon

static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	return pts

func _star(size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: c.draw_colored_polygon(star_points(c.size / 2.0, size / 2.0), g.GOLD))
	return c
