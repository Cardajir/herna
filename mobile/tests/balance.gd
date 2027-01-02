# Balance probe: a greedy bot plays a whole level at fixed 20 fps, headless.
# godot --headless --fixed-fps 20 --path . --script res://tests/balance.gd -- <lvl> [walking speed of the bot, 1 = perfect player] [business, e.g. harbor] ["bare": no lasting upgrades] ["crew": saves for the cashiers and skilled helpers]
extends SceneTree

var main: Node
var pace := 1.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lvl := int(args[0]) if args.size() > 0 else 1
	saving = "crew" in args
	pace = float(args[1]) if args.size() > 1 else 1.0
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	# a player who has come this far has bought upgrades for about five stars a level, spread evenly
	var perks := {}
	var purse := (lvl - 1) * 5 if not "bare" in args else 0
	for step in FarmData.PERK_MAX:
		for d in FarmData.PERKS:
			if purse >= FarmData.perk_cost(step):
				purse -= FarmData.perk_cost(step)
				perks[d.id] = step + 1
	var prog := {"lvl": lvl, "perks": perks, "stars": 0, "theme": args[2] if args.size() > 2 else FarmData.THEMES[(lvl - 1) % 3].id}
	f.store_string(JSON.stringify(prog))
	f = null
	await process_frame
	main = load("res://farm.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._on_card_button("ready")
	var log_t := 0.0
	var hired := {}
	var met := {}     # when each goal was reached
	while main.state == "play" and main.t_left > -900.0:
		_think()
		await process_frame
		log_t += 0.05
		for id in CREW:
			if main.has(id) and not hired.has(id):
				hired[id] = int(main.TIME - main.t_left)
		for q in main.life.goals:
			if not met.has(q.type) and main.life.have(q) >= q.n:
				met[q.type] = int(main.TIME - main.t_left)
		if log_t >= 20.0:
			log_t = 0.0
			print("  t=%3d served=%d cash=%d pile=%d stack=%d raw=%d table=%d pos=(%.1f,%.1f) mode=%s joy=%s" % [int(main.TIME - main.t_left), main.served, int(main.cash), main.pile_amount, main.player.stack.size(), main.prods[0].pile.size(), main.table_stack.size(), main.player.x, main.player.z, mode, main.joy])
	print("GOALS lvl=%d t=%d/%d stars=%d won=%d %s" % [lvl, int(main.TIME - main.t_left), int(main.PAR), main.stars_now() if main.finished else 0, main.life.stars_won, main.life.goals.map(func(q): return "%s %d/%d" % [q.type, main.life.have(q), q.n])])
	print("RESULT lvl=%d state=%s served=%d/%d time_left=%.0f bought=%s reps=%s" % [lvl, main.state, main.served, main.GOAL, main.t_left, main.bought.keys(), main.reps.map(func(r): return "%s:%d" % [r.id, r.lv])])
	print("INFO lvl=%d met=%s earned=%d/%.1f lost=%d done=%s rule=%s orders=%d hired=%s" % [lvl, met, int(main.earned), main.earned / main.pay_mul, main.life.lost, main.life.done, main.life.twist.get("id", "-"), main.life.done.order, hired])
	quit(0)

func _go(x: float, z: float) -> void:
	var d := Vector2(x - main.player.x, z - main.player.z)
	if d.length() < 0.3:
		main.joy = Vector2.ZERO
		return
	d = d.normalized()
	var fwd: Vector2 = main.FWD
	var rg := Vector2(-fwd.y, fwd.x)
	main.joy = Vector2(d.dot(rg), -d.dot(fwd)) * pace

var mode := "load"

## Things to do besides the counter: chase birds and the pig, grab cash, load the order, feed the workshop.
func _side_job() -> bool:
	var l: Node = main.life
	var p: Dictionary = main.player
	if not l.ev.is_empty():
		if l.ev.id == "birds":
			_go(l.ev.c.x, l.ev.c.y)
			return true
		if l.ev.id == "pig":
			_go(l.ev.p.x, l.ev.p.y)
			return true
		if l.ev.id == "wind" and not l.notes.is_empty():
			var best: Dictionary = l.notes[0]
			for n in l.notes:
				if Vector2(n.at.x - p.x, n.at.z - p.z).length() < Vector2(best.at.x - p.x, best.at.z - p.z).length():
					best = n
			_go(best.at.x, best.at.z)
			return true
	if not l.order.is_empty() and l.order.st == "wait":
		var held := 0
		for it in p.stack:
			if l.need(it.k) > 0:
				held += 1
		var pile := -1
		for ln in l.order.lines:
			if ln.got < ln.n and not main.prods[ln.k].pile.is_empty():
				pile = ln.k
		if held > 0 and (p.stack.size() >= main.cap() or held >= 4 or pile < 0):
			_go(FarmData.LOAD.x, FarmData.LOAD.y)
			return true
		if p.stack.size() < main.cap() and pile >= 0:
			_go(main.kinds[pile].x, main.kinds[pile].z + 0.7)
			return true
	# raw goods go to the machines, and now and then the bot fishes or fells trees itself
	var w: Node = main.work
	if feeding_raw >= 0 or (not sell_first and w.wants(p, 5) >= 0 and p.stack.size() >= mini(main.cap(), 5)):
		feeding_raw = w.wants(p, 12)
		if feeding_raw >= 0:
			_go(w.input_pos(feeding_raw).x, w.input_pos(feeding_raw).y)
			return true
		sell_first = true     # after the machines the counter gets its turn
	if w.active() and l.wants("work") and main.served >= 5 and work_t <= 0.0:
		work_t = 12.0
	work_t -= 0.05
	if work_t > 5.0 and p.stack.size() < 5 and l.wants("work"):
		_go(w.work_pos().x, w.work_pos().y)
		return true
	if l.open() and l.wants("make") and l.feed < 4 and p.stack.size() >= 4 and p.stack.any(func(it): return it.k != l.ki):
		feeding = true
	if feeding:
		_go(FarmData.FEED.x, FarmData.FEED.y)
		if l.feed >= FarmData.FEED_CAP or not p.stack.any(func(it): return it.k != l.ki):
			feeding = false
		return true
	return false

const CREW := ["cashier", "cashier2", "courier", "crafter"]
var saving := false   # "crew": puts money aside for the people with a job of their own
var feeding := false
var feeding_raw := -1
var sell_first := false
var work_t := 0.0     # counts down through 7 s of walking and working and a 5 s break

func _think() -> void:
	var p: Dictionary = main.player
	var has_cashier: bool = main.crew.all_staffed() or (main.crew.staffed(0) and main.pile_amount < 60 * main.pay_mul)
	if _side_job():
		return
	if mode == "load":
		var bk := -1
		var bn := 0
		for ki in main.kinds.size():
			# where goods are processed, the dearer ones are worth the walk
			var worth: int = main.prods[ki].pile.size() * (1 if main.work.src < 0 else int(main.kinds[ki].price))
			if main.prod_on(ki) and worth > bn:
				bn = worth
				bk = ki
		if p.stack.size() >= main.cap() or (bk < 0 and not p.stack.is_empty()):
			mode = "unload"
		elif bk >= 0:
			_go(main.kinds[bk].x, main.kinds[bk].z + 0.7)
		else:
			main.joy = Vector2.ZERO
	elif mode == "unload":
		_go(main.DROP.x, main.DROP.y)
		if p.stack.is_empty() or main.table_stack.size() >= main.table_cap():
			mode = "cash" if not has_cashier else "shop"
			sell_first = false
	elif mode == "cash":
		_go(main.MONEY.x, main.MONEY.y - 0.2)
		if main.pile_amount <= 0 and main.bills_fly.is_empty():
			mode = "shop"
	elif mode == "shop":
		var wants_zone: bool = main.life.wants("areas") or main.life.wants("make") or main.life.wants("proc") or (main.life.wants("sell") and not main.prod_on(2))
		var best = null
		var pads: Array = main._active_pads()
		if saving and pads.any(func(t): return t.id in CREW):
			pads = pads.filter(func(t): return t.id in CREW)
		for t in pads:
			if t.left <= main.cash and (best == null or t.left < best.left or (t.kind == "zone" and wants_zone) or (main.life.wants("upgrade") and t.id == "p1")):
				best = t
		if best == null:
			mode = "load"
		else:
			_go(best.x, best.z)
