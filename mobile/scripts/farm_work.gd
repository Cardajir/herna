## Raw materials and what is made of them, for the harbour, the sawmill, the gold mine and the mill: the fish pen, the grove,
## the ore field and the wheat, the worker who fishes, fells, digs or reaps, the player doing the same by hand, and the machines that turn raw goods into better ones.
## farm.gd owns the world and calls step() and draw(); the numbers and places are in data.gd.
extends Node

const RAW_CAP := 12
const HAND_TIME := 1.05     # seconds the player needs for one fish or tree
const HAND_EXTRA := 10       # what the player brings in may lie on top of a full pile
const WORK_R := 0.95
const HALF := 1.7           # half the side of the pen or the grove
const WATER_Y := -0.45
## What stands in the field and is cut, per kind of work: the plant or rock, what stays behind, how many in a row, metres
## between them, how many go at one stroke, how they go down ("lean" or "crumble"), sound, splinters (size, colour).
const FIELDS := {
	"chop": {"tool": "axe.glb", "model": "spruce_young.glb", "rest": "stump.glb", "row": 3, "gap": 1.16, "cut": 1, "down": "lean", "sound": "chop", "chip": Vector3(0.09, 0.02, 0.05), "color": Color("#c99a5e")},
	"mine": {"tool": "pick.glb", "model": "ore_rock.glb", "rest": "rubble.glb", "row": 3, "gap": 1.14, "cut": 1, "down": "crumble", "sound": "dig", "chip": Vector3(0.07, 0.06, 0.06), "color": Color("#d9a032")},
	"reap": {"tool": "scythe.glb", "model": "wheat_patch.glb", "rest": "stubble.glb", "row": 7, "gap": 0.49, "cut": 7, "down": "lean", "sound": "reap", "chip": Vector3(0.012, 0.012, 0.16), "color": Color("#d8b25c")},
}
## Machines with something that turns [model, place, axis], and those with a chimney [its mouth].
const SPIN := {"saw_bench.glb": ["saw_blade.glb", Vector3(0.1, 0.8, 0.12), Vector3.BACK, 16.0], "millstones.glb": ["mill_runner.glb", Vector3(0, 0.82, 0), Vector3.UP, 5.0]}
const SMOKE := {"smokehouse.glb": Vector3(0.32, 3.35, -0.15), "smelter.glb": Vector3(0.3, 3.4, -0.15), "bread_oven.glb": Vector3(0.0, 2.95, -0.1)}
const WORKER_TINT := Color("#2f8fb8")

var g: Node3D  # farm.gd
var src := -1  # the kind that is fished or felled, -1 in businesses without one
var by_hand := 0
var hand_t := 0.0
var hand_on := false
var free_t := 0.0
var raw := {}               # per processing kind: goods waiting at the machine
var busy := {}              # per processing kind: a piece is on the machine
var spots := {}             # per processing kind: {root, mat, label}
var spot: Node3D
var worker: Dictionary
var fishers: Array = []     # who has a pose and a tool: {ch, pose, line, bob, seat}
var trees: Array = []
var tree_mm: Array = []
var stump_mm: Array = []
var fish: Array = []
var fish_mm: Array = []
var leaps: Array = []
var field: Dictionary
var blade: Node3D
var spin := []
var burst: CPUParticles3D
var floaters: Array = []

func active() -> bool:
	return src >= 0

func center() -> Vector2:
	return Vector2(g.kinds[src].px, g.kinds[src].pz)

func fishing() -> bool:
	return g.kinds[src].work == "fish"

# ================================================================ set-up and saving
func setup() -> void:
	for ki in g.kinds.size():
		var k: Dictionary = g.kinds[ki]
		if k.has("work"):
			src = ki
		if k.has("from"):
			raw[ki] = []
			busy[ki] = false

func save_state() -> Dictionary:
	var d := {}
	for ki in raw:
		d[str(ki)] = raw[ki].size()
	return d

func restore(d: Dictionary) -> void:
	for ki in raw:
		for i in clampi(int(d.get(str(ki), 0)), 0, RAW_CAP):
			var it := {"k": g.kinds[ki].from, "pos": Vector3.ZERO, "from": Vector3.ZERO, "t": 1.0, "s": 1.0, "where": {"type": "raw", "ki": ki, "i": i}}
			it.pos = raw_slot(ki, i)
			raw[ki].append(it)
			g.items.append(it)

func input_pos(ki: int) -> Vector2:
	return Vector2(g.kinds[ki].x - 2.2, g.kinds[ki].z + 0.1)

func work_pos() -> Vector2:
	return center() + Vector2(-HALF - 0.55, 0.0)

func build() -> void:
	for ki in raw:
		var m: Array = g.life._marker(input_pos(ki), g.kinds[ki].raw_name, Color("#c98a2b"), 1.7)
		spots[ki] = {"root": m[0], "mat": m[1], "label": m[2]}
		m[0].visible = g.prod_on(ki)
	for q in g.prods:
		if not q.has("machine"):
			continue
		var file: String = String(q.machine.get_meta("path", "")).get_file()
		if SPIN.has(file):
			spin = SPIN[file]
			blade = (load(FarmData.W + spin[0]) as PackedScene).instantiate()
			blade.position = spin[1]
			q.machine.add_child(blade)
			Look.stylize(blade)
		if SMOKE.has(file):
			_make_smoke(q.machine, SMOKE[file])
	if not active():
		return
	var k: Dictionary = g.kinds[src]
	field = FIELDS.get(k.work, {})
	spot = g.life._marker(work_pos(), k.work_name, WORKER_TINT, 1.6)[0]
	_make_burst()
	if fishing():
		_build_pen()
	else:
		_build_grove()
	worker = g._make_char(g.theme.worker, 1.0, g.theme.get("worker_skin", ""), g.theme.get("worker_hat", ""))
	worker.x = center().x + HALF + 0.42
	worker.z = center().y + 0.25
	worker.yaw = -PI / 2.0
	worker.root.position = Vector3(worker.x, 0.03, worker.z)
	worker.root.rotation.y = worker.yaw
	_equip(worker)

## The player joins in once the player character exists.
func equip_player() -> void:
	if active():
		_equip(g.player)

func _equip(ch: Dictionary) -> void:
	var kind: String = g.kinds[src].work
	var tool: Node3D = (load(FarmData.W + field.get("tool", "rod.glb")) as PackedScene).instantiate()
	ch.model.add_child(tool)
	Look.stylize(tool)
	tool.visible = false
	var pose = preload("res://scripts/work_pose.gd").new()
	pose.setup(ch.model, kind, tool)
	ch.model.find_children("*", "Skeleton3D", true, false)[0].add_child(pose)
	var f := {"ch": ch, "pose": pose, "tool": tool, "on": false, "hit": false}
	if kind == "fish":
		f.line = _rod_part(CylinderMesh.new(), Color(0.85, 0.88, 0.9))
		(f.line.mesh as CylinderMesh).top_radius = 0.006
		(f.line.mesh as CylinderMesh).bottom_radius = 0.006
		(f.line.mesh as CylinderMesh).height = 1.0
		(f.line.mesh as CylinderMesh).radial_segments = 4
		f.bob = _rod_part(SphereMesh.new(), Color(0.85, 0.12, 0.06))
		(f.bob.mesh as SphereMesh).radius = 0.055
		(f.bob.mesh as SphereMesh).height = 0.12
		(f.bob.mesh as SphereMesh).radial_segments = 10
		(f.bob.mesh as SphereMesh).rings = 6
	fishers.append(f)

func _rod_part(m: Mesh, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Look.pbr(c, {"grain": false})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	g.add_child(mi)
	return mi

func _build_pen() -> void:
	var c := center()
	# sandy bottom, fish and see-through water in the opening of the deck
	var bed := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(HALF, HALF) * 2.0
	bed.mesh = bm
	bed.material_override = Look.ground("coast_sand_01", 2.0, {"tint": Color(0.5, 0.75, 0.72)})
	bed.position = Vector3(c.x, -1.25, c.y)
	g.add_child(bed)
	for i in 4: # dark sides under the deck
		var side := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(HALF * 2.0, 1.25)
		side.mesh = qm
		side.material_override = Look.pbr(Color("#16302f"), {"grain": false})
		side.rotation.y = i * PI / 2.0
		side.position = Vector3(c.x, -0.62, c.y) - Vector3(sin(side.rotation.y), 0, cos(side.rotation.y)) * HALF
		g.add_child(side)
	var top := MeshInstance3D.new()
	top.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color = Color(0.04, 0.3, 0.33, 0.5)
	wm.roughness = 0.1
	wm.normal_enabled = true
	wm.normal_texture = load(Look.TEX_DIR + "water_normal.png")
	wm.normal_scale = 0.6
	wm.uv1_scale = Vector3(1.3, 1.3, 1.3)
	top.material_override = wm
	top.position = Vector3(c.x, WATER_Y, c.y)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.set_meta("water", true)
	g.add_child(top)
	pen_water = wm
	# planks round the edge, floats on a rope across the water
	for i in 4:
		var a := i * PI / 2.0
		var d := Vector2(sin(a), cos(a)) * (HALF + 0.02)
		var b: Node3D = g._inst(FarmData.W + "pen_edge.glb", Vector3(c.x + d.x, 0.03, c.y + d.y), 1.0, rad_to_deg(a))
		b.scale.x = HALF * 2.0 / 3.4
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		g._inst(FarmData.W + "pier_pole.glb", Vector3(c.x + q.x * HALF, 0.0, c.y + q.y * HALF), 0.8, 40.0 * q.x)
	fish_mm = g._mm_for(g._mesh_parts(FarmData.W + "fish_one.glb"), 24)
	for i in 13:
		fish.append({"r": randf_range(0.45, 1.25), "a": randf() * TAU, "w": randf_range(0.45, 0.9) * (1.0 if i % 4 else -1.0), "y": randf_range(-0.85, -0.6), "s": randf_range(0.75, 1.15), "e": randf_range(0.75, 1.0), "ph": randf() * 6.0})

var pen_water: StandardMaterial3D

func _build_grove() -> void:
	var c := center()
	var n: int = field.row
	tree_mm = g._mm_for(g._mesh_parts(FarmData.W + field.model), n * n)
	stump_mm = g._mm_for(g._mesh_parts(FarmData.W + field.rest), n * n)
	for i in n * n:
		var p: Vector2 = c + (Vector2(i % n, i / n) - Vector2.ONE * (n - 1) / 2.0) * float(field.gap) + Vector2(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1)) * float(field.gap)
		trees.append({"p": p, "s": 1.0, "fall": 0.0, "wait": 0.0, "ry": randf() * TAU, "k": randf_range(0.88, 1.12), "to": 0.0, "hit": 0.0})

func _make_burst() -> void:
	burst = CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = field.get("chip", Vector3(0.05, 0.05, 0.05))
	m.material = Look.pbr(field.get("color", Color("#cfe6ea")), {"grain": false})
	burst.mesh = m
	burst.amount = 16
	burst.lifetime = 0.6
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.emitting = false
	burst.direction = Vector3.UP
	burst.spread = 50.0
	burst.initial_velocity_min = 1.6
	burst.initial_velocity_max = 3.2
	burst.gravity = Vector3(0, -9.0, 0)
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.2
	burst.angular_velocity_max = 300.0
	g.add_child(burst)

func _make_smoke(on: Node3D, at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.7))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	mat.albedo_texture = gt
	q.material = mat
	smoke.mesh = q
	smoke.amount = 14
	smoke.lifetime = 2.8
	smoke.direction = Vector3(0.25, 1, 0)
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.15, 0.25, 0)
	smoke.initial_velocity_min = 0.45
	smoke.initial_velocity_max = 0.7
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = cv
	var cr := Gradient.new()
	cr.set_color(0, Color(0.82, 0.82, 0.84, 0.6))
	cr.set_color(1, Color(0.9, 0.9, 0.92, 0.0))
	smoke.color_ramp = cr
	smoke.position = at
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(smoke)

func zone_opened(anim: bool) -> void:
	for ki in spots:
		if g.prod_on(ki) and not spots[ki].root.visible:
			spots[ki].root.visible = true
			if anim:
				g._hint("Bring %s to the machine" % String(g.kinds[g.kinds[ki].from].label).to_lower(), 6.0)

## Keeps walkers out of the water and out from under the falling trees.
func keep_out(p: Vector2) -> Vector2:
	if not active():
		return p
	var d := p - center()
	var h := HALF + 0.16
	if absf(d.x) >= h or absf(d.y) >= h:
		return p
	if h - absf(d.x) < h - absf(d.y):
		d.x = h * (1.0 if d.x >= 0.0 else -1.0)
	else:
		d.y = h * (1.0 if d.y >= 0.0 else -1.0)
	return center() + d

# ================================================================ raw goods at the machines
func raw_slot(ki: int, i: int) -> Vector3:
	var p := input_pos(ki)
	return Vector3(p.x - 0.36 + (i % 2) * 0.72, 0.03 + (i / 4) * g.STEP, p.y - 0.95 - (i / 2 % 2) * 0.6)

## The machine that is waiting for what this person carries, or -1.
func wants(ch: Dictionary, below := RAW_CAP) -> int:
	var best := -1
	for ki in raw:
		if g.prod_on(ki) and raw[ki].size() < below and (best < 0 or raw[ki].size() < raw[best].size()):
			for it in ch.stack:
				if it.k == g.kinds[ki].from:
					best = ki
					break
	return best

func put(ch: Dictionary) -> bool:
	for ki in raw:
		var p := input_pos(ki)
		if not g.prod_on(ki) or raw[ki].size() >= RAW_CAP or not g._near(ch, p.x, p.y, 1.05):
			continue
		for i in range(ch.stack.size() - 1, -1, -1):
			var it: Dictionary = ch.stack[i]
			if it.k != g.kinds[ki].from:
				continue
			ch.stack.remove_at(i)
			for j in ch.stack.size():
				ch.stack[j].where.i = j
			g._move_item(it, {"type": "raw", "ki": ki, "i": raw[ki].size()})
			raw[ki].append(it)
			return true
	return false

## Called by the production loop: takes the next raw piece onto the machine if it is free.
func take_raw(ki: int) -> bool:
	if busy[ki]:
		return true
	if raw[ki].is_empty():
		return false
	var it: Dictionary = raw[ki].pop_back()
	g._move_item(it, {"type": "machine", "ki": ki})
	busy[ki] = true
	return true

func processed(ki: int) -> void:
	busy[ki] = false
	g.life.count("proc")

func machine_pos(ki: int) -> Vector3:
	return Vector3(g.kinds[ki].px, 1.0, g.kinds[ki].pz + 0.1)

func has_raw(ki: int) -> bool:
	return busy.get(ki, false) or not raw.get(ki, [0]).is_empty()

# ================================================================ fishing and felling
## Where a fresh piece of the raw kind comes from; starts the leap or the fall of a tree.
func harvest(who: Dictionary) -> Vector3:
	var me := Vector2(who.x, who.z)
	if fishing():
		var a := center() + (me - center()).normalized() * 0.55 + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
		var to := Vector2(g.kinds[src].x, g.kinds[src].z)
		leaps.append({"from": Vector3(a.x, WATER_Y, a.y), "to": Vector3(to.x + randf_range(-0.3, 0.3), 0.5, to.y - 0.3), "t": 0.0})
		_puff(Vector3(a.x, WATER_Y + 0.05, a.y))
		return Vector3(to.x, 0.25, to.y - 0.2)
	var t := nearest_tree(me)
	var away: float = atan2(t.p.x - me.x, t.p.y - me.y) # it goes down away from whoever cut it
	for i in int(field.cut):
		var u := nearest_tree(t.p if i > 0 else me)
		if u.fall > 0.0:
			break
		u.fall = 0.001
		u.to = away + (randf_range(-0.4, 0.4) if i > 0 else 0.0)
	return Vector3(t.p.x, 0.5, t.p.y)

func nearest_tree(me: Vector2) -> Dictionary:
	var best: Dictionary = trees[0]
	var bd := INF
	for t in trees:
		var d: float = me.distance_to(t.p) + (0.0 if t.fall == 0.0 else 50.0) + (1.0 - t.s) * 10.0
		if d < bd:
			bd = d
			best = t
	return best

func _puff(at: Vector3) -> void:
	burst.position = at
	burst.restart()

## Whoever starts to work puts the goods down first: they go back to the piles they came from.
func _hands_free(dt: float) -> void:
	hand_on = false
	free_t -= dt
	if free_t > 0.0:
		return
	free_t = 0.07
	var it: Dictionary = g.player.stack.pop_back()
	var pile: Array = g.prods[it.k].pile
	g._move_item(it, {"type": "pile", "ki": it.k, "i": pile.size()})
	pile.append(it)
	Sfx.play("drop", 0.85)

func _step_hand(dt: float) -> void:
	var p := work_pos()
	var full: bool = g.prods[src].pile.size() >= g.pile_cap(src) + HAND_EXTRA
	hand_on = g._near(g.player, p.x, p.y, WORK_R) and Vector2(g.player.vx, g.player.vz).length() < 0.9 and not full
	if hand_on and not g.player.stack.is_empty():
		_hands_free(dt)
	if not hand_on:
		hand_t = 0.0
		return
	g.player.yaw = lerp_angle(g.player.yaw, PI / 2.0, minf(1.0, dt * 10.0))
	hand_t += dt * (1.0 + 0.07 * g.life.perk("water"))
	if hand_t >= HAND_TIME:
		hand_t = 0.0
		by_hand += 1
		g.make_unit(src, harvest(g.player))
		g._buzz(12)
		g._float_text(Vector3(g.player.x, 2.2, g.player.z), "+1", Color("#8cff7a"), 28)
		g.life.count("work")

func step(dt: float) -> void:
	for ki in raw:
		if g.give_raw_t <= 0.0 and put(g.player):
			g.give_raw_t = 0.09
			Sfx.play("drop", 0.85)
			g._buzz(8)
	g.give_raw_t -= dt
	if active():
		_step_hand(dt)

func step_trees(dt: float) -> void:
	for t in trees:
		t.hit = maxf(0.0, t.hit - dt * 4.0)
		if t.fall > 0.0:
			t.fall += dt * 2.0
			if t.fall >= 1.25:
				t.fall = 0.0
				t.s = 0.0
				t.wait = 1.0
		elif t.wait > 0.0:
			t.wait -= dt
		else:
			t.s = minf(1.0, t.s + dt * 0.55)

# ================================================================ guide arrow
func arrow_target():
	for ki in raw:
		if g.prod_on(ki) and raw[ki].size() < 2 and wants(g.player) == ki:
			return [input_pos(ki), 1.9]
	if active() and by_hand == 0 and g.served >= 3 and g.life.wants("work"):
		return [work_pos(), 1.9]
	return null

# ================================================================ drawing
func draw(dt: float) -> void:
	for ki in spots:
		var n: int = raw[ki].size()
		spots[ki].label.text = "%d/%d" % [n, RAW_CAP]
		spots[ki].mat.set_shader_parameter("fill", n / float(RAW_CAP))
	floaters = floaters.filter(func(f): return is_instance_valid(f.node)) # those in a new area are gone
	for f in floaters:
		f.node.position.y = f.y + sin(g.time * 1.1 + f.ph) * 0.05
		f.node.rotation.z = sin(g.time * 0.9 + f.ph) * 0.025
		f.node.rotation.x = cos(g.time * 0.7 + f.ph) * 0.02
	if blade:
		blade.rotate_object_local(spin[2], -dt * float(spin[3]) * (1.0 if busy.values().has(true) else 0.1))
	if not active():
		return
	spot.visible = g.state == "play"
	_draw_people(dt)
	if fishing():
		_draw_fish(dt)
	else:
		_draw_trees(dt)

func _draw_people(dt: float) -> void:
	var c := center()
	for f in fishers:
		var mine: bool = is_same(f.ch, g.player)
		var on: bool = hand_on if mine else (g.state != "end" and g.prods[src].pile.size() < g.pile_cap(src))
		var pose = f.pose
		pose.weight = move_toward(pose.weight, 1.0 if on else (0.0 if mine else 0.0), dt * 5.0)
		f.tool.visible = pose.weight > 0.3
		var was: float = pose.phase
		if mine:
			pose.phase = clampf(hand_t / HAND_TIME, 0.0, 1.0)
		else:
			pose.phase = clampf(g.prods[src].grow / g.grow_time(src), 0.0, 1.0)
		var at: float = pose.bite
		if on and was < at and pose.phase >= at and g.state == "play":
			if fishing():
				Sfx.play("splash", 1.0, 0.0 if mine else -9.0)
			else:
				var t := nearest_tree(Vector2(f.ch.x, f.ch.z))
				t.hit = 1.0
				Sfx.play(field.sound, 1.0, 0.0 if mine else -10.0)
				if mine:
					_puff(Vector3(t.p.x, 0.5, t.p.y))
		if not fishing():
			continue
		var show: bool = pose.weight > 0.6
		f.line.visible = show
		f.bob.visible = show
		if show:
			var side := -1.0 if mine else 1.0
			var tip: Vector3 = f.tool.global_transform * Vector3(0, 2.2, 0)
			var bob := Vector3(c.x + side * 0.55, WATER_Y + 0.03 + sin(g.time * 2.6 + side) * 0.02, c.y + 0.1)
			var pull := smoothstep(0.66, 0.8, pose.phase) * (1.0 - smoothstep(0.85, 1.0, pose.phase))
			bob = bob.lerp(tip + Vector3(0, -0.9, 0), pull)
			f.bob.position = bob
			var d := tip - bob
			f.line.position = (tip + bob) / 2.0
			var y := d.normalized()
			var x := y.cross(Vector3.FORWARD).normalized()
			f.line.basis = Basis(x, y * d.length(), x.cross(y))

func _draw_fish(dt: float) -> void:
	var c := center()
	pen_water.uv1_offset += Vector3(dt * 0.035, dt * 0.05, 0.0)
	var out := []
	for f in fish:
		f.a += f.w * dt
		var p: Vector2 = Vector2(cos(f.a), sin(f.a) * f.e) * f.r
		var v := Vector2(-sin(f.a), cos(f.a) * f.e) * signf(f.w)
		var yaw := atan2(v.x, v.y) + sin(g.time * 7.0 + f.ph) * 0.16
		out.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * f.s), Vector3(c.x + p.x, f.y, c.y + p.y)))
	for i in range(leaps.size() - 1, -1, -1):
		var l: Dictionary = leaps[i]
		l.t += dt * 2.1
		if l.t >= 1.0:
			leaps.remove_at(i)
			continue
		var p: Vector3 = l.from.lerp(l.to, l.t)
		p.y += sin(l.t * PI) * 1.7
		var d: Vector3 = l.to - l.from
		out.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, lerpf(-1.1, 1.0, l.t)) * Basis(Vector3.FORWARD, sin(g.time * 30.0) * 0.4), p))
	for mi in fish_mm:
		var mm: MultiMesh = mi.multimesh
		var local: Transform3D = mi.get_meta("local")
		var n := mini(out.size(), mm.instance_count)
		for i in n:
			mm.set_instance_transform(i, out[i] * local)
		mm.visible_instance_count = n

func _draw_trees(dt: float) -> void:
	if g.state == "play":
		step_trees(dt)
	for pair in [[tree_mm, true], [stump_mm, false]]:
		for mi in pair[0]:
			var mm: MultiMesh = mi.multimesh
			var local: Transform3D = mi.get_meta("local")
			for i in trees.size():
				var t: Dictionary = trees[i]
				var b := Basis(Vector3.UP, t.ry)
				var s: float = t.k
				if pair[1]:
					s *= maxf(0.001, t.s * (1.0 - smoothstep(1.0, 1.25, t.fall)))
					var lean: float = pow(clampf(t.fall, 0.0, 1.0), 2.0) * 1.5 + sin(t.hit * 14.0) * t.hit * 0.05
					if field.down == "crumble": # the rock breaks down into its rubble
						lean = sin(t.hit * 20.0) * t.hit * 0.04
						b = b.scaled(Vector3(1.0 + t.fall * 0.25, maxf(0.02, 1.0 - t.fall * 0.8), 1.0 + t.fall * 0.25))
					b = Basis(Vector3(cos(t.to), 0, -sin(t.to)), lean) * b
				elif t.s >= 0.5 and t.fall == 0.0:
					s = 0.001
				mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s), Vector3(t.p.x, 0.02, t.p.y)) * local)
			mm.visible_instance_count = trees.size()
