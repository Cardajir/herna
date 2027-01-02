## Water Sort: tap a tube, then another, to pour the top colour. Sort every colour into its own tube.
extends GameBase

const SAVE := "user://water.json"
const COLS := [Color("#ff3b5c"), Color("#2f7bff"), Color("#ffc21a"), Color("#1fd08f"), Color("#ff5fc8"), Color("#a259ff"), Color("#ff7a1a"), Color("#8a5a3a"), Color("#19c6e6"), Color("#b5e61d")]
const LAYER := 0.43
const CAP := 4
const STEP := Vector2(1.28, 2.75)   # between tubes in a row, and from one step of the stand to the next
const DEPTH := 1.25                 # how deep one step of the stand is
const WALL_Z := -3.0

var lvl := 1
var tubes := []        # each: Array of colour indexes, bottom first
var nodes := []        # each: {"root": Node3D, "liquid": [MeshInstance3D], "home": Vector3}
var sel := -1
var hist := []
var busy := false
var added := false
var lvl_lbl: Label
var undo_b: Button
var add_b: Button
var glass_mat: Material
var hidden := []       # per tube, per layer: true while the colour is still a "?"
var mystery := false   # every third level hides the colours under the top one
var title_lbl: Label
var stand: Node3D
var liquids := {}

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	palette(Color("#7fc6d6"), Color("#2f5f8a"))
	setup(Color("#18505f"), Vector3(0, 7.2, 13.5), Vector3(0, 1.6, 0), 36.0)
	Look.vignette(self, 0.5)
	Look.sky(env, Color("#0f3346"), Color("#3f8f9c"), Color("#0f3346"))
	if Look.realistic:
		# window light from the upper left; the room itself is only seen as reflections in the glass
		Look.hdri(env, "brown_photostudio_02_soft", 0.75, false, 200.0)
		sun.light_color = Color("#ffe9cf")
		sun.light_energy = 1.5
		sun.rotation_degrees = Vector3(-42, -38, 0)
		sun.shadow_blur = 3.0
	lvl_lbl = hud_chip("Level", str(lvl), 120)
	mystery = lvl % 3 == 0
	title_lbl = UI.label("Level %d" % lvl, 72, Color.WHITE, true, true)
	title_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_lbl.offset_top = UI.top_pad() + 110
	ui.add_child(title_lbl)
	var sub := UI.label("Hidden colours: pour to reveal them" if mystery else "Sort every colour into its own tube", 26, Color(1, 1, 1, 0.75), false)
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub.offset_top = UI.top_pad() + 200
	ui.add_child(sub)
	undo_b = tool_button("Undo", _undo)
	add_b = tool_button("+ Tube", _add_tube)
	tool_row([undo_b, add_b])
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 20)
	floor.mesh = pm
	floor.material_override = Look.ground("oak_veneer_01", 1.3, {"tint": Color(0.8, 0.68, 0.58), "rough": 0.6, "macro": 0.2}) if Look.realistic else Look.floor_mat(Color("#c98d58"), Color("#4a2c1a"), 11.0, Vector2(0, 0.5))
	floor.position = Vector3(0, -0.02, 6.0)
	add_child(floor)
	var wall := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(40, 24)
	wall.mesh = wm
	wall.rotation_degrees.x = 90.0
	wall.position = Vector3(0, 12.0, WALL_Z)
	wall.material_override = Look.surface("painted_plaster_wall", 5.0, {"tint": Look.tint_for("painted_plaster_wall", Color("#2f5d63"), 1.0), "rough": 0.9}) if Look.realistic else Look.toon(Color("#2f7f8a"))
	add_child(wall)
	if Look.realistic:
		glass_mat = _glass()
	else:
		glass_mat = Look.toon(Color(0.86, 0.95, 1.0, 0.1), {"alpha": true, "spec": 0.9, "gloss": 90.0, "rim": 0.7, "fresnel_alpha": 0.55})
	_gen()

## Clear glass: nearly invisible face on, bright at the edges, with the room's window in it.
func _glass() -> Material:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/glass.gdshader")
	return m

func _gen() -> void:
	for n in nodes:
		n.root.queue_free()
	nodes.clear()
	var k := mini(3 + int(ceil(lvl / 2.0)), 10)
	var pool := []
	for i in k:
		for j in CAP:
			pool.append(i)
	while true:
		pool.shuffle()
		tubes = []
		for i in k:
			tubes.append(pool.slice(i * CAP, i * CAP + CAP))
		if not _won():
			break
	tubes.append([])
	tubes.append([])
	hidden = []
	for t in tubes:
		var h := []
		for j in t.size():
			h.append(mystery and j < t.size() - 1)
		hidden.append(h)
	hist.clear()
	sel = -1
	busy = false
	added = false
	add_b.disabled = false
	undo_b.disabled = true
	lvl_lbl.text = str(lvl)
	_build()

func _rows() -> int:
	var n := tubes.size()
	return 1 if n <= 4 else (2 if n <= 10 else 3)

## The tubes stand on a stepped wooden stand, so on a tall phone they can be large.
func _layout() -> Array:
	var n := tubes.size()
	var rows := _rows()
	var per := int(ceil(n / float(rows)))
	var out := []
	for i in n:
		var r := i / per
		var cnt := mini(per, n - r * per)
		var up := rows - 1 - r
		out.append(Vector3((i % per - (cnt - 1) / 2.0) * STEP.x, up * STEP.y + 0.16, -up * DEPTH + (rows - 1) * DEPTH * 0.5))
	return out

func _build_stand() -> void:
	if stand:
		stand.queue_free()
	stand = Node3D.new()
	add_child(stand)
	var rows := _rows()
	var w := ceilf(tubes.size() / float(rows)) * STEP.x + 0.25
	var top: Material = Look.surface("oak_veneer_01", 1.6, {"tint": Look.tint_for("oak_veneer_01", Color("#8a5a34"), 1.0), "rough": 0.55}) if Look.realistic else Look.toon(Color("#c98d58"))
	var side: Material = Look.surface("weathered_brown_planks", 2.4, {"tint": Look.tint_for("weathered_brown_planks", Color("#4a3020"), 1.0), "rough": 0.8}) if Look.realistic else Look.toon(Color("#8a5a3a"))
	for up in rows:
		var z := -up * DEPTH + (rows - 1) * DEPTH * 0.5
		_board(Vector3(w, 0.16, DEPTH), Vector3(0, up * STEP.y + 0.08, z), top)
		if up > 0:
			_board(Vector3(w - 0.16, up * STEP.y, DEPTH - 0.12), Vector3(0, up * STEP.y / 2.0, z - 0.02), side)
	if Look.realistic:
		_shelf(rows, w, side)
	Look.contact_shadow(stand, Vector2(w * 1.35, (rows * DEPTH) * 1.7), 0.6, 0.0)

## A shelf on the wall above the tubes, with a few real things on it.
func _shelf(rows: int, w: float, m: Material) -> void:
	var y := rows * STEP.y + 0.1 + (rows - 1) * 0.12
	var z := WALL_Z + 0.45
	_board(Vector3(w + 1.6, 0.12, 0.9), Vector3(0, y, z), m)
	for x in [-w * 0.36, w * 0.36]:
		_board(Vector3(0.1, 0.34, 0.6), Vector3(x, y - 0.22, z - 0.1), m)
	var things := [["potted_plant", 0.94, -0.43, 20.0], ["brass_pot", 0.62, -0.19, 40.0], ["books", 0.72, 0.13, 0.0], ["vase", 0.8, 0.43, 0.0]]
	for t in things:
		var n := Look.real(t[0], t[1], t[3])
		n.position = Vector3(t[2] * w, y + 0.06, z + 0.05)
		stand.add_child(n)

func _board(size: Vector3, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	stand.add_child(mi)

func _build() -> void:
	var pos := _layout()
	_build_stand()
	var rows := _rows()
	var per := maxf(ceilf(tubes.size() / float(rows)), 3.0)
	var view := get_viewport().get_visible_rect().size
	var tall := rows * STEP.y + 0.6
	# fit the width, and leave the title and the buttons their part of the height
	var wide := maxf(per * STEP.x + 0.55, tall / 0.6 * view.x / view.y)
	var dist := wide / 2.0 / tan(deg_to_rad(cam.fov / 2.0)) + (rows - 1) * DEPTH * 0.5
	cam_look = Vector3(0, tall * 0.5 - 0.1, 0)
	cam_base = cam_look + Vector3(0, 0.3, 1).normalized() * dist
	cam.position = cam_base
	cam.look_at(cam_look, Vector3.UP)
	for i in tubes.size():
		var root := Node3D.new()
		root.position = pos[i]
		add_child(root)
		var rack: Node3D = load(W + "sort_rack.glb").instantiate()
		Look.stylize(rack)
		rack.scale = Vector3(0.48, 1, 0.6)
		root.add_child(rack)
		Look.contact_shadow(root, Vector2(1.2, 1.2), 0.45, 0.01)
		var holder := Node3D.new()
		holder.position.y = 0.14
		root.add_child(holder)
		var t: Node3D = load(W + "sort_tube.glb").instantiate()
		Look.stylize(t)
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "glass" or Look.realistic:
				(mi as MeshInstance3D).material_override = glass_mat
		holder.add_child(t)
		var liquid := []
		for j in CAP:
			var m := MeshInstance3D.new()
			m.mesh = _portion(j == 0)
			m.position.y = 0.08 + LAYER * (j + 0.5)
			holder.add_child(m)
			liquid.append(m)
			var q := Label3D.new()
			q.text = "?"
			q.font = UI.FONT
			q.font_size = 72
			q.pixel_size = 0.0055
			q.outline_size = 12
			q.outline_modulate = Color("#1c2230")
			q.position = Vector3(0, 0, 0.36)
			q.visible = false
			m.add_child(q)
		var cork := MeshInstance3D.new()
		var ck := CylinderMesh.new()
		ck.top_radius = 0.3
		ck.bottom_radius = 0.25
		ck.height = 0.3
		cork.mesh = ck
		cork.material_override = Look.surface("wood_chip_path", 0.7, {"local": true, "tint": Color(1.35, 1.25, 1.15)}) if Look.realistic else Look.toon(Color("#c98d58"), {"spec": 0.1})
		cork.position.y = 0.08 + LAYER * CAP + 0.22
		cork.visible = false
		holder.add_child(cork)
		nodes.append({"root": root, "holder": holder, "liquid": liquid, "home": pos[i], "cork": cork})
		_paint(i)
		root.scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_interval(i * 0.04)
		tw.tween_property(root, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _paint(i: int) -> void:
	var t: Array = tubes[i]
	var liq: Array = nodes[i].liquid
	var h: Array = hidden[i] if i < hidden.size() else []
	for j in CAP:
		var m: MeshInstance3D = liq[j]
		m.visible = j < t.size()
		m.scale = Vector3.ONE
		var hid: bool = j < h.size() and h[j]
		(m.get_child(0) as Label3D).visible = hid and j < t.size()
		if j < t.size():
			var up_hid: bool = j + 1 < h.size() and h[j + 1]
			var joined: bool = j + 1 < t.size() and (hid and up_hid or not hid and not up_hid and t[j + 1] == t[j])
			m.material_override = _liquid(Color("#5a6273") if hid else COLS[t[j]], joined)
	nodes[i].cork.visible = _full(t)

## joined: the portion above has the same colour.
func _liquid(c: Color, joined := false) -> Material:
	if Look.realistic:
		var key := [c, joined]
		if not liquids.has(key):
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/liquid.gdshader")
			m.set_shader_parameter("color", Color.from_hsv(c.h, minf(c.s * 1.12, 0.96), c.v * 0.95))
			m.set_shader_parameter("line", 0.0 if joined else 1.0)
			liquids[key] = m
		return liquids[key]
	return Look.toon(c, {"spec": 0.8, "gloss": 40.0, "rim": 0.35, "rim_color": c.lightened(0.6), "band_lo": -0.4, "band_hi": 0.4})

static var portions := {}
## One portion of water; the lowest one fills the round bottom of the tube.
static func _portion(bottom: bool) -> Mesh:
	if portions.has(bottom):
		return portions[bottom]
	var prof := [] # radius, height
	var h := LAYER / 2.0
	if bottom:
		for i in 7:
			var a := i * PI / 12.0
			prof.append(Vector2(0.345 * sin(a), -h + 0.2 - 0.24 * cos(a)))
	else:
		prof = [Vector2(0.345, -h)]
	prof.append(Vector2(0.345, h))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	var ring := func(p: Vector2, k: int, nr: Vector2) -> void:
		var t := TAU * k / n
		st.set_normal(Vector3(cos(t) * nr.x, nr.y, sin(t) * nr.x).normalized())
		st.add_vertex(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var na := Vector2(a.x, (a.y + h - 0.2) * 1.4 if bottom and a.y < -h + 0.2 else 0.0)
		var nb := Vector2(b.x, (b.y + h - 0.2) * 1.4 if bottom and b.y < -h + 0.2 else 0.0)
		if na.x < 0.001:
			na = Vector2(0.001, -1.0)
		for k in n:
			for v in [[a, k, na], [b, k, nb], [b, k + 1, nb], [a, k, na], [b, k + 1, nb], [a, k + 1, na]]:
				ring.call(v[0], v[1], v[2])
	for k in n: # the surface
		for v in [[Vector2(0, h), 0], [Vector2(0.345, h), k + 1], [Vector2(0.345, h), k]]:
			ring.call(v[0], v[1], Vector2(0, 1))
	portions[bottom] = st.commit()
	return portions[bottom]

func _full(t: Array) -> bool:
	return t.size() == CAP and t.all(func(c): return c == t[0])

func _won() -> bool:
	return tubes.all(func(t): return t.is_empty() or _full(t))

func _pick(screen: Vector2) -> int:
	var best := -1
	var bd := 130.0
	for i in nodes.size():
		var c: Vector3 = nodes[i].root.position + Vector3(0, 1.1, 0)
		var p := cam.unproject_position(c)
		var d := Vector2(absf(p.x - screen.x), absf(p.y - screen.y) * 0.5).length()
		if d < bd:
			bd = d
			best = i
	return best

func _unhandled_input(event: InputEvent) -> void:
	if busy or not (event is InputEventScreenTouch and event.pressed):
		return
	var i := _pick(event.position)
	if i < 0:
		return
	if sel < 0:
		if not tubes[i].is_empty() and not _full(tubes[i]):
			_select(i)
	elif sel == i:
		_deselect()
	else:
		var a := sel
		if _can_pour(a, i):
			_pour(a, i)
		else:
			Sfx.play("pay", 0.7)
			var h: Node3D = nodes[i].holder
			var tw := create_tween()
			tw.tween_property(h, "position:x", 0.12, 0.05)
			tw.tween_property(h, "position:x", -0.12, 0.08)
			tw.tween_property(h, "position:x", 0.0, 0.05)
			_deselect()
			if not tubes[i].is_empty() and not _full(tubes[i]):
				_select(i)

func _select(i: int) -> void:
	sel = i
	Sfx.play("pick", 1.1)
	create_tween().tween_property(nodes[i].holder, "position:y", 0.75, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _deselect() -> void:
	if sel >= 0:
		create_tween().tween_property(nodes[sel].holder, "position:y", 0.14, 0.15)
	sel = -1

func _can_pour(a: int, b: int) -> bool:
	var A: Array = tubes[a]
	var B: Array = tubes[b]
	if A.is_empty() or B.size() >= CAP:
		return false
	return B.is_empty() or B[-1] == A[-1]

func _pour(a: int, b: int) -> void:
	busy = true
	sel = -1
	hist.append(JSON.stringify([tubes, hidden]))
	undo_b.disabled = false
	var A: Array = tubes[a]
	var B: Array = tubes[b]
	var c: int = A[-1]
	var n := 0
	var HA: Array = hidden[a]
	var HB: Array = hidden[b]
	while not A.is_empty() and A[-1] == c and B.size() < CAP and not HA[A.size() - 1]:
		B.append(A.pop_back())
		HA.pop_back()
		HB.append(false)
		n += 1
	var reveal: bool = not A.is_empty() and HA[A.size() - 1]
	if reveal:
		HA[A.size() - 1] = false
	var src: Dictionary = nodes[a]
	var dst: Dictionary = nodes[b]
	var h: Node3D = src.holder
	var dir := 1.0 if dst.home.x >= src.home.x else -1.0
	var tip: Vector3 = dst.home - src.home + Vector3(-dir * 0.75, 2.35, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(h, "position", tip, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(h, "rotation:z", -dir * deg_to_rad(72), 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	# stream
	var s := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.07
	sm.bottom_radius = 0.07
	sm.height = 1.0
	s.mesh = sm
	s.material_override = mat(COLS[c], 0.2)
	var top_y := 2.4
	var bot_y := 0.14 + 0.08 + LAYER * (B.size() - n)
	s.position = dst.home + Vector3(0, (top_y + bot_y) / 2.0, 0)
	s.scale = Vector3(1, top_y - bot_y, 1)
	add_child(s)
	Sfx.play("drop", 0.8)
	# liquid leaves the source top-down and fills the target bottom-up
	var tl := create_tween()
	tl.set_parallel(true)
	for j in n:
		var from: MeshInstance3D = src.liquid[A.size() + j]
		tl.tween_property(from, "scale:y", 0.01, 0.12).set_delay(0.12 * (n - 1 - j))
		var to: MeshInstance3D = dst.liquid[B.size() - n + j]
		to.visible = true
		to.material_override = _liquid(COLS[c])
		to.scale = Vector3(1, 0.01, 1)
		tl.tween_property(to, "scale:y", 1.0, 0.12).set_delay(0.12 * j)
	await tl.finished
	s.queue_free()
	_paint(a)
	_paint(b)
	var back := create_tween()
	back.set_parallel(true)
	back.tween_property(h, "position", Vector3(0, 0.14, 0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(h, "rotation:z", 0.0, 0.3)
	if reveal:
		Sfx.play("pick", 1.4)
		var top: MeshInstance3D = src.liquid[A.size() - 1]
		top.scale = Vector3(1.2, 1.2, 1.2)
		create_tween().tween_property(top, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _full(B):
		var cork: MeshInstance3D = dst.cork
		var cy := cork.position.y
		cork.position.y = cy + 1.2
		create_tween().tween_property(cork, "position:y", cy, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Sfx.play("unlock")
		burst(dst.home + Vector3(0, 2.1, 0), COLS[c], 14, 6.0, 0.14)
		float_text(dst.home + Vector3(0, 2.6, 0), "Sorted", Color.WHITE, 30)
	await back.finished
	busy = false
	if _won():
		busy = true
		await get_tree().create_timer(0.35).timeout
		Sfx.play("win")
		confetti(Vector3(0, 1, 0))
		var done := lvl
		lvl += 1
		save_json(SAVE, {"lvl": lvl})
		sheet("Water Sort", "Level %d solved" % done, "Every colour is in its own tube.", [], "Next level", func() -> void: get_tree().reload_current_scene())

func _undo() -> void:
	if busy or hist.is_empty():
		return
	_deselect()
	var state = JSON.parse_string(hist.pop_back())
	tubes = state[0]
	hidden = state[1]
	for t in tubes.size():
		var arr := []
		for v in tubes[t]:
			arr.append(int(v))
		tubes[t] = arr
		var harr := []
		for v in hidden[t]:
			harr.append(bool(v))
		hidden[t] = harr
	for i in tubes.size():
		_paint(i)
	undo_b.disabled = hist.is_empty()

func _add_tube() -> void:
	if busy or added:
		return
	added = true
	add_b.disabled = true
	_deselect()
	tubes.append([])
	hidden.append([])
	hist.clear()
	undo_b.disabled = true
	for n in nodes:
		n.root.queue_free()
	nodes.clear()
	_build()

func _process(dt: float) -> void:
	_update_shake(dt)
