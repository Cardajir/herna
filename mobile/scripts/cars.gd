## Car Out: tap a car and it drives straight ahead. Clear the lot; a blocked car bumps and comes back.
extends GameBase

const SAVE := "user://parking.json"
const DIRS := {"U": Vector2i(-1, 0), "D": Vector2i(1, 0), "L": Vector2i(0, -1), "R": Vector2i(0, 1)}
const YAW := {"L": 0.0, "R": 180.0, "D": 90.0, "U": -90.0}
const COLS := [Color("#ff5a6e"), Color("#ffb020"), Color("#3ecf6e"), Color("#2fa8ff"), Color("#a66bff"), Color("#ff6fc8"), Color("#ffe14d"), Color("#1fc9b0")]

var lvl := 1
var n := 5
var cars := []         # {"r","c","d","node","gone"}
var busy := false
var bumps := 0
var left_lbl: Label

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	n = mini(5 + (lvl - 1) / 2, 8)
	palette(Color("#c9f0b0"), Color("#2c5a6e"))
	setup(Color("#3d7a3a"), Vector3(0, 13, 6.5), Vector3(0, 0, 0.6), 46.0)
	hud_chip("Level", str(lvl), 110)
	left_lbl = hud_chip("Cars", "0", 110)
	_lot()
	_gen()
	var dist := (n / 2.0 + 1.2) / tan(deg_to_rad(cam.fov / 2.0))
	cam_look = Vector3(0, 0, 0.4)
	cam_base = cam_look + Vector3(0, 1, 0.42).normalized() * dist
	cam.position = cam_base
	cam.look_at(cam_look, Vector3.UP)

func _cell(r: int, c: int) -> Vector3:
	return Vector3(c - (n - 1) / 2.0, 0, r - (n - 1) / 2.0)

func _lot() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	g.mesh = pm
	g.material_override = Look.floor_mat(Color("#7ccf5a"), Color("#2f6e33"), 14.0, Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7 + 3
	var ring := n / 2.0 + 1.0
	for i in 34:
		var a := rng.randf() * TAU
		var r := ring + rng.randf_range(0.4, 4.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 1.25)
		if absf(p.x) < ring and absf(p.z) < ring:
			continue
		var model: String = ["tree_round.glb", "bush.glb", "tree_pine.glb", "bush.glb", "flowers.glb", "rock.glb"][i % 6]
		inst(W + model, p, rng.randf_range(0.35, 0.6), rng.randf() * 360.0)
	g.position.y = -0.02
	add_child(g)
	var asphalt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(n + 0.4, 0.06, n + 0.4)
	asphalt.mesh = bm
	asphalt.material_override = mat(Color("#3a3f4c"), 0.9)
	add_child(asphalt)
	var line := mat(Color("#e9edf3"), 0.6)
	for i in n + 1:
		for vertical in [true, false]:
			var l := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.05, 0.02, n) if vertical else Vector3(n, 0.02, 0.05)
			l.mesh = lm
			l.material_override = line
			l.position = Vector3(i - n / 2.0, 0.04, 0) if vertical else Vector3(0, 0.04, i - n / 2.0)
			add_child(l)
	var curb := mat(Color("#f2c94c"), 0.6)
	for side in 4:
		var c := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(n + 0.8, 0.16, 0.2) if side < 2 else Vector3(0.2, 0.16, n + 0.8)
		c.mesh = cm
		c.material_override = curb
		var o := n / 2.0 + 0.3
		c.position = [Vector3(0, 0.08, -o), Vector3(0, 0.08, o), Vector3(-o, 0.08, 0), Vector3(o, 0.08, 0)][side]
		add_child(c)

func _cells_of(car: Dictionary) -> Array:
	var d: Vector2i = DIRS[car.d]
	return [Vector2i(car.r, car.c), Vector2i(car.r - d.x, car.c - d.y)]

func _occ(list: Array) -> Dictionary:
	var o := {}
	for car in list:
		if not car.get("gone", false):
			for p in _cells_of(car):
				o[p] = car
	return o

## Cells ahead of the car up to the edge.
func _path(car: Dictionary) -> Array:
	var d: Vector2i = DIRS[car.d]
	var out := []
	var p := Vector2i(car.r, car.c) + d
	while p.x >= 0 and p.x < n and p.y >= 0 and p.y < n:
		out.append(p)
		p += d
	return out

func _solvable(list: Array) -> bool:
	var left := list.duplicate()
	var moved := true
	while moved and not left.is_empty():
		moved = false
		var o := _occ(left)
		for car in left:
			if _path(car).all(func(p): return not o.has(p)):
				left.erase(car)
				moved = true
				break
	return left.is_empty()

func _gen() -> void:
	var want := int(n * n * 0.42 / 2.0) + 1
	var list := []
	for attempt in 400:
		list = []
		var o := {}
		var tries := 0
		while list.size() < want and tries < 600:
			tries += 1
			var d: String = DIRS.keys()[randi() % 4]
			var car := {"r": randi() % n, "c": randi() % n, "d": d}
			var cells := _cells_of(car)
			var ok := true
			for p in cells:
				if p.x < 0 or p.x >= n or p.y < 0 or p.y >= n or o.has(p):
					ok = false
			if ok:
				list.append(car)
				for p in cells:
					o[p] = car
		if list.size() >= want - 1 and _solvable(list):
			break
	cars = list
	for i in cars.size():
		var car: Dictionary = cars[i]
		car.gone = false
		var node := inst(W + "car.glb", Vector3.ZERO, 0.5)
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			if mi.name in ["body", "fins"]:
				(mi as MeshInstance3D).material_override = mat(COLS[i % COLS.size()], 0.25, 0.3)
		var arrow: Node3D = load(W + "roof_arrow.glb").instantiate()
		arrow.position = Vector3(0.1, 1.7, 0)
		arrow.scale = Vector3.ONE * 1.5
		node.add_child(arrow)
		var cells := _cells_of(car)
		var mid: Vector3 = (_cell(cells[0].x, cells[0].y) + _cell(cells[1].x, cells[1].y)) / 2.0
		node.position = mid + Vector3(0, 0.03, 0)
		node.rotation_degrees.y = YAW[car.d]
		car.node = node
		car.home = node.position
		node.scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_interval(i * 0.03)
		tw.tween_property(node, "scale", Vector3.ONE * 0.5, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_info()

func _info() -> void:
	left_lbl.text = str(cars.filter(func(c): return not c.gone).size())

func _unhandled_input(event: InputEvent) -> void:
	if busy or not (event is InputEventScreenTouch and event.pressed):
		return
	var p := ground(event.position)
	var cell := Vector2i(int(round(p.z + (n - 1) / 2.0)), int(round(p.x + (n - 1) / 2.0)))
	var o := _occ(cars)
	if o.has(cell):
		_drive(o[cell])

func _drive(car: Dictionary) -> void:
	var o := _occ(cars)
	var d: Vector2i = DIRS[car.d]
	var dv := Vector3(d.y, 0, d.x)
	var steps := 0
	var blocker = null
	for p in _path(car):
		if o.has(p) and not is_same(o[p], car):
			blocker = o[p]
			break
		steps += 1
	var node: Node3D = car.node
	if blocker == null:
		car.gone = true
		_info()
		Sfx.play("drop", 1.4)
		burst(node.position - dv * 0.9 + Vector3(0, 0.2, 0), Color("#d8dde6"), 6, 2.0, 0.18)
		var tw := create_tween()
		tw.tween_property(node, "position", node.position - dv * 0.15, 0.08)
		tw.tween_property(node, "position", node.position + dv * (n + 6), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(node.queue_free)
		if cars.all(func(c): return c.gone):
			busy = true
			await get_tree().create_timer(0.7).timeout
			_win()
	else:
		busy = true
		bumps += 1
		var stop: Vector3 = car.home + dv * (steps + 0.18)
		var tw := create_tween()
		tw.tween_property(node, "position", stop, 0.1 + steps * 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Sfx.play("pay", 0.6)
		shake(0.35)
		var bn: Node3D = blocker.node
		var bt := create_tween()
		bt.tween_property(bn, "position", bn.position + dv * 0.12, 0.06)
		bt.tween_property(bn, "position", blocker.home, 0.12)
		float_text(stop + Vector3(0, 1.0, 0), "Bump!", Color("#ff8a80"), 30)
		var back := create_tween()
		back.tween_property(node, "position", car.home, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await back.finished
		busy = false

func _win() -> void:
	Sfx.play("win")
	confetti(Vector3(0, 1, 0))
	var done := lvl
	lvl += 1
	save_json(SAVE, {"lvl": lvl})
	var stars := 3 if bumps == 0 else (2 if bumps < 3 else 1)
	sheet("Car Out", "Level %d cleared" % done, "Without a single bump!" if bumps == 0 else "", [["Bumps", str(bumps)], ["Stars", "%d of 3" % stars]], "Next level", func() -> void: get_tree().reload_current_scene())

func _process(dt: float) -> void:
	_update_shake(dt)
