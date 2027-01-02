## The people of Farm Rush with a job of their own: a cashier behind each counter, the order helper who loads the
## vehicle and the workshop helper who keeps the workshop and the machines supplied. Each is bought on a pad during
## a level (data.gd, tree_defs). farm.gd owns the world and calls step(); ordinary helpers live in farm.gd.
extends Node

const CASHIERS := ["cashier", "cashier2"]
const DESK := Vector2(-0.72, -0.98)   # the cash desk, from the middle of its counter
const STAND := Vector2(0.0, -1.02)    # where the cashier stands
const CALM := 1.4                     # customers wait this much longer when somebody serves them
const HOLD := 5                       # what a skilled helper carries at once

var g: Node3D  # farm.gd
var tills: Array = [null, null]
var courier = null
var crafter = null

func counter(i: int) -> Vector2:
	return g.TABLE if i == 0 else g.TABLE2

func staffed(i: int) -> bool:
	return i < 2 and tills[i] != null

func any_staffed() -> bool:
	return staffed(0) or staffed(1)

func all_staffed() -> bool:
	for i in g.lanes():
		if not staffed(i):
			return false
	return true

func hire(id: String, at: Vector2, anim: bool) -> void:
	match id:
		"cashier", "cashier2":
			_hire_cashier(CASHIERS.find(id), anim)
		"courier":
			if courier == null:
				courier = _person(g.theme.courier, at)
				if anim:
					g._hint("The order helper loads the %s for you" % g.theme.vehicle_name, 5.0)
		"crafter":
			if crafter == null:
				crafter = _person(g.theme.crafter, at)
				crafter.job = -1     # what the trip under way is for, and the one before it
				crafter.last = -1
				if anim:
					g._hint("The workshop helper brings what the workshop needs", 5.0)

func _person(look: Array, at: Vector2) -> Dictionary:
	var h: Dictionary = g._make_char(look[0], 1.0, look[1], look[2])
	h.x = at.x
	h.z = at.y
	h.mode = "fetch"
	h.pt = 0.0
	return h

# ================================================================ cashiers
func _hire_cashier(i: int, anim: bool) -> void:
	if tills[i] != null:
		return
	var c := counter(i)
	var ch: Dictionary = g._make_char(g.theme.cashier)
	ch.x = c.x + STAND.x
	ch.z = c.y + STAND.y
	ch.root.position = Vector3(ch.x, 0.03, ch.z)
	# the keys of the register look at the cashier, who stands to the right of it
	var desk: Node3D = g._inst(g.W + "till.glb", Vector3(c.x + DESK.x, 0.03, c.y + DESK.y), 1.0, 90.0)
	var pose = preload("res://scripts/work_pose.gd").new()
	pose.setup(ch.model, "till", null)
	ch.model.find_children("*", "Skeleton3D", true, false)[0].add_child(pose)
	tills[i] = {"ch": ch, "pose": pose, "busy": 0.0, "at": Vector3(c.x + DESK.x, 1.3, c.y + DESK.y)}
	if anim:
		g._pop_in(desk, 0.0)
		g._hint("The cashier takes the money at this counter", 5.0)
	if g.pile_amount > 0:       # the cashier counts what is lying on the tray
		g._fly_bill(Vector3(g.MONEY.x, 0.4, g.MONEY.y), tills[i].at, g.pile_amount)
		g.pile_amount = 0

## A customer pays at a counter: to the cashier, or onto the tray where the player has to pick it up.
func pay(i: int, c: Dictionary, v: int) -> void:
	if not staffed(i):
		g.pile_amount += v
		return
	tills[i].busy = 0.9
	g._fly_bill(Vector3(c.x, 1.3, c.z), tills[i].at, v)

func _step_till(i: int, dt: float) -> void:
	var t: Dictionary = tills[i]
	t.busy = maxf(0.0, t.busy - dt)
	var work: bool = t.busy > 0.0
	# turned to the register while there is something to ring up, otherwise to the customers
	t.ch.yaw = lerp_angle(t.ch.yaw, -PI / 2.0 if work else 0.0, minf(1.0, dt * 9.0))
	t.ch.root.rotation.y = t.ch.yaw
	t.pose.weight = move_toward(t.pose.weight, 1.0 if work else 0.0, dt * 5.0)
	t.pose.phase = fmod(t.pose.phase + dt * 2.6, 1.0)

# ================================================================ skilled helpers
func step(dt: float) -> void:
	for i in 2:
		if tills[i] != null:
			_step_till(i, dt)
	if courier != null:
		courier.pt -= dt
		_step_courier(courier, dt)
	if crafter != null:
		crafter.pt -= dt
		_step_crafter(crafter, dt)

## Walks towards a place; true once it is reached.
func _go(h: Dictionary, x: float, z: float, dt: float, near := 0.3) -> bool:
	var d := Vector2(x - h.x, z - h.z)
	var l := d.length()
	var on := l > near
	g._move_char(h, d.x / l if on else 0.0, d.y / l if on else 0.0, g.helper_speed() * 1.15, dt)
	return not on

func _take(h: Dictionary, ki: int, dt: float) -> void:
	if not _go(h, g.kinds[ki].x, g.kinds[ki].z + 0.8, dt) or h.pt > 0.0:
		return
	h.pt = 0.14
	var it: Dictionary = g.prods[ki].pile.pop_back()
	g._move_item(it, {"type": "hands", "ch": h, "i": h.stack.size()})
	h.stack.append(it)

## What is in the hands and no longer wanted goes to the counter.
func _sell_rest(h: Dictionary, dt: float) -> void:
	if _go(h, g.DROP.x - 0.6, g.DROP.y - 0.2, dt) and h.pt <= 0.0 and g._drop(h):
		h.pt = 0.12

func _held(h: Dictionary, k: int) -> int:
	return h.stack.filter(func(it): return it.k == k).size()

func _step_courier(h: Dictionary, dt: float) -> void:
	var l: Node = g.life
	var get := -1
	var useful := false
	for k in g.kinds.size():
		var miss: int = l.need(k) - _held(h, k)
		if l.need(k) > 0 and _held(h, k) > 0:
			useful = true
		if miss > 0 and not g.prods[k].pile.is_empty() and (get < 0 or g.prods[k].pile.size() > g.prods[get].pile.size()):
			get = k
	# one that is already on the way to a pile keeps going there
	if h.tk >= 0 and l.need(h.tk) > _held(h, h.tk) and not g.prods[h.tk].pile.is_empty():
		get = h.tk
	h.tk = get
	if h.stack.size() >= HOLD or get < 0:
		h.mode = "give"
	elif not useful:
		h.mode = "fetch"
	if not useful and h.stack.size() > 0 and (get < 0 or h.stack.size() >= HOLD):
		_sell_rest(h, dt)
	elif h.mode == "fetch" and get >= 0:
		_take(h, get, dt)
	elif useful:
		if _go(h, FarmData.LOAD.x + 0.5, FarmData.LOAD.y - 0.6, dt, 0.4) and l.order.st == "wait" and h.pt <= 0.0 and l._load_one(h):
			h.pt = 0.16
	else:
		_go(h, FarmData.LOAD.x + 0.9, FarmData.LOAD.y - 1.0, dt)

## Where goods are wanted and which: the workshop, and in between the machine that is shortest of raw goods; -1 for nowhere.
func _pick_job() -> Array:
	var l: Node = g.life
	var best := [-1, -1]
	if l.open() and l.feed <= FarmData.FEED_CAP - HOLD:
		var most := 1
		for k in g.kinds.size():
			# raw goods are kept for the machines
			if k != l.ki and g.prod_on(k) and k != g.work.src and g.prods[k].pile.size() - l.reserve(k) > most:
				most = g.prods[k].pile.size() - l.reserve(k)
				best = [l.ki, k]
	# every other trip goes to a machine that is running out
	if best[0] >= 0 and crafter.last != l.ki:
		return best
	var least := 6 if best[0] < 0 else 3
	for ki in g.work.raw:
		var from: int = g.kinds[ki].from
		if g.prod_on(ki) and g.work.raw[ki].size() < least and g.prods[from].pile.size() > l.reserve(from):
			least = g.work.raw[ki].size()
			best = [ki, from]
	return best

func _step_crafter(h: Dictionary, dt: float) -> void:
	var l: Node = g.life
	if h.mode == "fetch":
		# once chosen, a trip is kept, unless somebody else has emptied the pile
		if h.stack.is_empty() and (h.job < 0 or g.prods[h.tk].pile.size() <= l.reserve(h.tk)):
			var j := _pick_job()
			h.job = j[0]
			h.tk = j[1]
		if h.job < 0:
			_go(h, FarmData.FEED.x - 1.6, FarmData.FEED.y + 0.4, dt) if l.open() else _go(h, 1.0, -3.0, dt)
			return
		if h.stack.size() < HOLD and g.prods[h.tk].pile.size() > l.reserve(h.tk):
			_take(h, h.tk, dt)
		elif h.stack.is_empty():
			g._move_char(h, 0, 0, 0, dt)
		else:
			h.mode = "give"
			h.wait = 0.0
		return
	if h.stack.is_empty():
		h.mode = "fetch"
		h.last = h.job
		h.job = -1
		return
	if h.wait > 5.0:            # full up: no point in standing there with full hands
		_sell_rest(h, dt)
		return
	var feed: bool = h.job == l.ki
	var to: Vector2 = FarmData.FEED if feed else g.work.input_pos(h.job)
	if _go(h, to.x, to.y, dt, 0.5):
		h.wait += dt
		if h.pt <= 0.0 and (l.feed_one(h) if feed else g.work.put(h)):
			h.pt = 0.14
			h.wait = 0.0
