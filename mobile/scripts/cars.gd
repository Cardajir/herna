## Car Out: tap a car and it drives straight ahead. Clear the lot; a blocked car bumps and comes back.
extends GameBase

const SAVE := "user://parking.json"
const DIRS := {"U": Vector2i(-1, 0), "D": Vector2i(1, 0), "L": Vector2i(0, -1), "R": Vector2i(0, 1)}
const YAW := {"L": 0.0, "R": 180.0, "D": 90.0, "U": -90.0}
const COLS := [Color("#ff5a6e"), Color("#ffb020"), Color("#3ecf6e"), Color("#2fa8ff"), Color("#a66bff"), Color("#ff6fc8"), Color("#ffe14d"), Color("#1fc9b0")]
## Real factory paints for the realistic look: still easy to tell apart, none of them candy.
const PAINTS := [Color("#b3161c"), Color("#e2e2de"), Color("#1d4b8f"), Color("#c9821c"), Color("#2c5e3c"), Color("#8d9198"), Color("#7a1f3d"), Color("#1d1f24")]

var lvl := 1
var n := 5
var cars := []         # {"r","c","d","node","gone"}
var busy := false
var bumps := 0
var left_lbl: Label
var barrier: Node3D
var ring := 4.0

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	n = mini(5 + (lvl - 1) / 2, 8)
	palette(Color("#c9f0b0"), Color("#2c5a6e"))
	setup(Color("#3d7a3a"), Vector3(0, 13, 6.5), Vector3(0, 0, 0.6), 46.0)
	if Look.realistic:
		Look.hdri(env, "kloofendal_48d_partly_cloudy_puresky", 0.9)
		sun.light_energy = 2.2
		sun.light_color = Color("#fff3e2")
		sun.shadow_blur = 1.6
	hud_chip("Level", str(lvl), 110)
	left_lbl = hud_chip("Cars", "0", 110)
	_lot()
	_gen()
	var dist := (n / 2.0 + 1.9) / tan(deg_to_rad(cam.fov / 2.0))
	cam_look = Vector3(0, 0, 0.5)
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
	g.material_override = Look.ground("leafy_grass", 3.2, {"macro": 0.6, "tint": Color(0.62, 0.78, 0.45), "saturation": 1.25}) if Look.realistic else Look.floor_mat(Color("#6fae47"), Color("#2f5e2c"), 14.0, Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7 + 3
	ring = n / 2.0 + 1.05
	var rim := ring + 1.6
	for i in 40:
		var a := rng.randf() * TAU
		var r := rim + rng.randf_range(0.3, 4.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 1.25)
		if absf(p.x) < rim and absf(p.z) < rim or (absf(p.x) < 1.6 and p.z > 0):
			continue
		var model: String = ["tree_round.glb", "bush.glb", "tree_pine.glb", "bush.glb", "flowers.glb", "rock.glb"][i % 6]
		inst(W + model, p, rng.randf_range(0.35, 0.6), rng.randf() * 360.0)
	g.position.y = -0.02
	add_child(g)
	var road_m: Material = Look.ground("asphalt_02", 3.0, {"tint": Color(0.82, 0.82, 0.84)}) if Look.realistic else mat(Color("#4a505e"), 0.9)
	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(2.0 * ring + 1.3, 0.04, 2.0 * ring + 1.3)
	road.mesh = rm
	road.material_override = road_m
	road.position.y = -0.01
	add_child(road)
	var exit_road := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(1.4, 0.04, 30.0)
	exit_road.mesh = em
	exit_road.material_override = road_m
	exit_road.position = Vector3(0, -0.01, ring + 15.0)
	add_child(exit_road)
	# dashed centre line around the ring and down the exit
	var dash := mat(Color("#d8d8d2") if Look.realistic else Color("#f4f6fa"), 0.6)
	var pts := []
	var k := -ring
	while k < ring:
		pts.append([Vector3(k, 0.03, -ring), 0.0])
		pts.append([Vector3(-ring, 0.03, k), 90.0])
		pts.append([Vector3(ring, 0.03, k), 90.0])
		if absf(k) > 0.9:
			pts.append([Vector3(k, 0.03, ring), 0.0])
		k += 0.9
	var z := ring + 0.9
	while z < ring + 24.0:
		pts.append([Vector3(0, 0.03, z), 90.0])
		z += 0.9
	for d in pts:
		var m := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.42, 0.02, 0.07)
		m.mesh = dm
		m.material_override = dash
		m.position = d[0]
		m.rotation_degrees.y = d[1]
		add_child(m)
	# exit barrier: a booth and an arm that lifts for every car
	var booth := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.5, 0.8, 0.5)
	booth.mesh = bb
	booth.material_override = Look.surface("painted_plaster_wall", 1.0) if Look.realistic else mat(Color("#f2f4f8"), 0.5)
	booth.position = Vector3(1.05, 0.4, ring + 1.3)
	add_child(booth)
	var roof := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(0.62, 0.1, 0.62)
	roof.mesh = rb
	roof.material_override = mat(Color("#8e2a24") if Look.realistic else Color("#ef5350"), 0.4)
	roof.position = Vector3(1.05, 0.85, ring + 1.3)
	add_child(roof)
	barrier = Node3D.new()
	barrier.position = Vector3(0.8, 0.5, ring + 1.3)
	add_child(barrier)
	for i in 4:
		var seg := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.3, 0.07, 0.07)
		seg.mesh = sb
		seg.material_override = mat(Color("#ef5350") if i % 2 == 0 else Color("#f4f6fa"), 0.4)
		seg.position = Vector3(-0.15 - i * 0.3, 0, 0)
		barrier.add_child(seg)
	var asphalt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(n + 0.4, 0.06, n + 0.4)
	asphalt.mesh = bm
	asphalt.material_override = Look.ground("asphalt_04", 2.4, {"tint": Color(0.62, 0.62, 0.64)}) if Look.realistic else mat(Color("#3a3f4c"), 0.9)
	add_child(asphalt)
	var line := mat(Color("#dcdcd4") if Look.realistic else Color("#e9edf3"), 0.6)
	for i in n + 1:
		for vertical in [true, false]:
			var l := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.05, 0.02, n) if vertical else Vector3(n, 0.02, 0.05)
			l.mesh = lm
			l.material_override = line
			l.position = Vector3(i - n / 2.0, 0.04, 0) if vertical else Vector3(0, 0.04, i - n / 2.0)
			add_child(l)
	var curb: Material = Look.surface("concrete_floor_02", 1.2, {"tint": Color(1.15, 1.12, 1.05)}) if Look.realistic else mat(Color("#f2c94c"), 0.6)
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
				if Look.realistic:
					(mi as MeshInstance3D).material_override = Look.pbr(PAINTS[i % PAINTS.size()], {"paint": true})
				else:
					(mi as MeshInstance3D).material_override = mat(COLS[i % COLS.size()], 0.25, 0.3)
			elif mi.name == "glass" and Look.realistic:
				(mi as MeshInstance3D).material_override = Look.pbr(Color("#26323d"), {"paint": true})
		Look.contact_shadow(node, Vector2(4.4, 2.6), 0.6)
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
		_leave(node, dv)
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

## Drives out of the lot onto the ring road, round to the exit, under the barrier and away.
func _leave(node: Node3D, dv: Vector3) -> void:
	var p := node.position
	var pts := []
	var a: Vector3
	# where the car meets the ring
	if dv.x != 0.0:
		a = Vector3(signf(dv.x) * ring, p.y, p.z)
	else:
		a = Vector3(p.x, p.y, signf(dv.z) * ring)
	pts.append(a)
	var y := p.y
	if absf(a.z - ring) < 0.01:
		pass
	elif absf(absf(a.x) - ring) < 0.01:
		pts.append(Vector3(a.x, y, ring))
	else:
		var sx := -ring if a.x < 0.0 else ring
		pts.append(Vector3(sx, y, -ring))
		pts.append(Vector3(sx, y, ring))
	pts.append(Vector3(0, y, ring))
	pts.append(Vector3(0, y, ring + 1.3))
	pts.append(Vector3(0, y, ring + 22.0))
	var tw := create_tween()
	tw.tween_property(node, "position", p - dv * 0.15, 0.08)
	var cur := p - dv * 0.15
	var speed := 11.0
	for q in pts:
		var dir: Vector3 = q - cur
		if dir.length() < 0.01:
			continue
		# car.glb faces -X at yaw 0
		var target_yaw := rad_to_deg(atan2(dir.z, -dir.x))
		tw.tween_property(node, "rotation_degrees:y", _near_angle(node, target_yaw), 0.09)
		tw.tween_property(node, "position", q, dir.length() / speed)
		if q.z > ring + 1.0 and q.z < ring + 2.0:
			tw.tween_callback(_lift_barrier)
		cur = q
	tw.tween_callback(node.queue_free)

var _last_yaw := {}
func _near_angle(node: Node3D, target: float) -> float:
	var from: float = _last_yaw.get(node.get_instance_id(), node.rotation_degrees.y)
	var d := fposmod(target - from + 180.0, 360.0) - 180.0
	_last_yaw[node.get_instance_id()] = from + d
	return from + d

func _lift_barrier() -> void:
	Sfx.play("click", 1.4)
	var tw := create_tween()
	tw.tween_property(barrier, "rotation_degrees:z", -80.0, 0.12)
	tw.tween_interval(0.35)
	tw.tween_property(barrier, "rotation_degrees:z", 0.0, 0.25)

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
