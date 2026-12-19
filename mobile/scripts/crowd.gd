## Crowd Run: steer your crowd through gates that add or multiply runners, beat the red crowds
## by numbers, and climb the bonus stairs at the end.
extends GameBase

const SAVE := "user://crowd.json"
const MAXN := 360
const BLUE := Color("#2f8cff")
const RED := Color("#ff4d5e")
const HALF := 3.0
const STEP_D := 1.25

var lvl := 1
var length := 140.0
var n := 1
var n_at_finish := 0
var cx := 0.0
var cz := 2.0
var speed := 7.5
var pos := []            # Vector3 per runner
var blue_mm := []
var red_mm := []
var gates := []          # {"z", "ops": [[text, kind, value], ...], "nodes": [], "done"}
var groups := []         # {"z", "x", "n", "pos": []}
var state := "ready"     # ready, run, fight, stairs, won, lost
var fight_g = null
var fight_t := 0.0
var step := 0
var step_t := 0.0
var t := 0.0
var drag_x := -1.0
var count_lbl: Label3D
var lvl_lbl: Label
var hint: Control

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	length = 120.0 + lvl * 20.0
	palette(Color("#d6ecff"), Color("#5a6fc2"))
	setup(Color("#6cb8e6"), Vector3(0, 7.5, 10), Vector3(0, 0, -8), 50.0)
	Look.sky(env, Color("#5aa8f0"), Color("#e3f4ff"), Color("#3c8fd0"))
	env.fog_enabled = true
	env.fog_light_color = Color("#9fd0f5")
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	sun.light_energy = 0.88
	lvl_lbl = hud_chip("Level", str(lvl), 110)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(200, 400)
	water.mesh = wm
	water.material_override = Look.floor_mat(Color("#2fa3e6"), Color("#1a6fc0"), 60.0, Vector2(0, -60))
	water.position = Vector3(0, -1.6, -150)
	add_child(water)
	var z := 8.0
	while z > -length - 30.0:
		var tt := inst(W + "track_tile.glb", Vector3(0, 0, z))
		tint(tt, Color("#a9b3d2"), "deck")
		tint(tt, Color("#97a2c4"), "stripes")
		z -= 10.0
	_build_course()
	blue_mm = _mm(W + "runner.glb", BLUE)
	red_mm = _mm(W + "runner.glb", RED)
	count_lbl = Label3D.new()
	count_lbl.font = UI.FONT
	count_lbl.font_size = 96
	count_lbl.outline_size = 18
	count_lbl.outline_modulate = Color.WHITE
	count_lbl.pixel_size = 0.006
	count_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count_lbl.modulate = Color("#1f5fd6")
	count_lbl.no_depth_test = true
	add_child(count_lbl)
	_set_n(1)
	hint = UI.chip(Color(UI.INK, 0.86))
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 260
	hint.add_child(UI.label("Drag to steer", 30, Color.WHITE))
	ui.add_child(hint)

func _mm(path: String, c: Color) -> Array:
	var out := []
	var scn: Node3D = load(path).instantiate()
	add_child(scn)
	for mi in scn.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m.mesh
		mm.instance_count = MAXN
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat(c, 0.3)
		mmi.set_meta("local", m.transform)
		add_child(mmi)
		out.append(mmi)
	scn.queue_free()
	return out

func _label3d(text: String, size: int, c := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.FONT
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = c
	l.outline_size = 0
	add_child(l)
	return l

func _build_course() -> void:
	# alternate gates and red crowds; red crowds are sized from the best possible crowd so far
	var z := -22.0
	var k := 0
	var est := 1
	while z > -length + 12.0:
		if k < 2 or k % 2 == 0:
			est = _gate(z, est, k < 2)
		else:
			var size := maxi(3, int(est * (0.35 + 0.04 * mini(lvl, 8))))
			_group(z, size)
			est -= size
		z -= 22.0
		k += 1
	var cols := [Color("#ff5a6e"), Color("#ffa024"), Color("#ffd23b"), Color("#9be15d"), Color("#3ecf6e"), Color("#2ec4e6"), Color("#4a7dff"), Color("#a66bff"), Color("#ff6fc8"), Color("#ff5a6e")]
	for i in 10:
		var s := inst(W + "stair_step.glb", Vector3(0, i * 0.5, -length - 2.0 - i * STEP_D))
		tint(s, cols[i])
		var l := _label3d("x%d" % (i + 1), 120)
		l.position = s.position + Vector3(0, 0.52, 0.1)
		l.rotation_degrees.x = -90
	var finish := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(6.4, 0.02, 0.8)
	finish.mesh = fm
	finish.material_override = mat(Color("#1c2230"))
	finish.position = Vector3(0, 0.01, -length)
	add_child(finish)

func _gate(z: float, est: int, easy: bool) -> int:
	var good := [["+%d" % (6 + lvl * 2 + randi() % 10), "add"], ["x2", "mul"], ["x3", "mul"], ["+%d" % (12 + lvl * 3), "add"]]
	if easy or est < 4:
		good = [["+%d" % (8 + lvl * 2 + randi() % 8), "add"], ["+%d" % (12 + lvl * 3), "add"]]
	var bad := [["-%d" % (5 + randi() % (6 + lvl * 2)), "sub"], ["÷2", "div"]]
	var a: Array = good[randi() % good.size()]
	var b: Array = bad[randi() % bad.size()] if randf() < 0.75 else good[randi() % good.size()]
	var ops := [a, b]
	if randf() < 0.5:
		ops.reverse()
	var nodes := []
	for side in 2:
		var x := -1.6 if side == 0 else 1.6
		var op: Array = ops[side]
		var positive: bool = op[1] == "add" or op[1] == "mul"
		var f := inst(W + "gate_frame.glb", Vector3(x, 0, z))
		var glass := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(3.0, 2.4, 0.06)
		glass.mesh = gm
		glass.material_override = mat(Color(0.2, 0.5, 1.0, 0.55) if positive else Color(1.0, 0.25, 0.3, 0.55), 0.1)
		glass.position = Vector3(x, 1.25, z)
		add_child(glass)
		var l := _label3d(op[0], 200)
		l.outline_size = 24
		l.outline_modulate = Color("#164fae") if positive else Color("#b3203a")
		l.position = Vector3(x, 1.35, z + 0.05)
		nodes.append_array([f, glass, l])
	var v := []
	for op in ops:
		var s: String = op[0]
		v.append([op[1], int(s.substr(1)) if op[1] != "div" else 2])
	gates.append({"z": z, "ops": v, "nodes": nodes, "done": false})
	var best := est
	for o in v:
		var r: int = est + o[1] if o[0] == "add" else (est * o[1] if o[0] == "mul" else (est - o[1] if o[0] == "sub" else est / 2))
		best = maxi(best, r)
	return mini(best, MAXN)

func _group(z: float, count: int) -> void:
	var g := {"z": z, "x": randf_range(-1.5, 1.5), "n": count, "pos": []}
	for i in count:
		g.pos.append(Vector3(g.x, 0, z) + _slot(i, count))
	var l := _label3d(str(count), 110, Color("#d7263d"))
	l.outline_size = 18
	l.outline_modulate = Color.WHITE
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(g.x, 2.4, z)
	g.lbl = l
	groups.append(g)

## Sunflower spiral: dense, round crowd for any size.
func _slot(i: int, total: int) -> Vector3:
	if i == 0:
		return Vector3.ZERO
	var r := 0.3 * sqrt(float(i))
	var a := i * 2.39996
	return Vector3(cos(a) * r, 0, sin(a) * r)

func _radius(count: int) -> float:
	return 0.3 * sqrt(float(maxi(count, 1))) + 0.2

func _set_n(v: int) -> void:
	v = clampi(v, 0, MAXN)
	while pos.size() < v:
		pos.append(Vector3(cx, 0, cz) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)))
	while pos.size() > v:
		var p: Vector3 = pos.pop_back()
		if pos.size() % 3 == 0:
			burst(p + Vector3(0, 0.6, 0), BLUE, 3, 3.0, 0.12)
	n = v
	count_lbl.text = str(n)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			drag_x = event.position.x
			if state == "ready":
				state = "run"
				create_tween().tween_property(hint, "modulate:a", 0.0, 0.25)
		else:
			drag_x = -1.0
	elif event is InputEventScreenDrag and drag_x >= 0.0:
		cx += (event.position.x - drag_x) * 0.022
		drag_x = event.position.x

func _process(dt: float) -> void:
	t += dt
	var lim := maxf(0.0, HALF - _radius(n) * 0.8)
	cx = clampf(cx, -lim, lim)
	match state:
		"run":
			cz -= speed * dt
			_check_gates()
			_check_groups()
			if cz < -length:
				state = "stairs"
				n_at_finish = n
				Sfx.play("newpad")
		"fight":
			fight_t += dt
			while fight_t > 0.05 and state == "fight":
				fight_t -= 0.05
				var g: Dictionary = fight_g
				if g.n > 0 and n > 0:
					g.n -= 1
					var p: Vector3 = g.pos.pop_back()
					burst(p + Vector3(0, 0.6, 0), RED, 3, 3.0, 0.12)
					_set_n(n - 1)
					Sfx.play("drop", 1.3 + randf() * 0.2)
					g.lbl.text = str(g.n)
				if n <= 0:
					_lose("Your crowd was outnumbered.")
				elif g.n <= 0:
					g.lbl.queue_free()
					groups.erase(g)
					state = "run"
					Sfx.play("unlock")
		"stairs":
			step_t += dt
			var target_z := -length - 2.0 - step * STEP_D
			cz = move_toward(cz, target_z, speed * dt)
			if absf(cz - target_z) < 0.05 and step_t > 0.18:
				step_t = 0.0
				var cost := maxi(1, int(ceil(n_at_finish / 10.0)))
				_set_n(n - cost)
				Sfx.play("coin", 1.0 + step * 0.06)
				if n <= 0 or step >= 9:
					_win(step + 1)
				else:
					step += 1
	_draw_crowd(dt)
	_draw_groups(dt)
	var y := (step * 0.5 if state in ["stairs", "won"] else 0.0)
	count_lbl.position = Vector3(cx, y + 1.6 + _radius(n) * 0.4, cz)
	cam_look = Vector3(cx * 0.4, y, cz - 8.0)
	cam_base = Vector3(cx * 0.4, y + 7.5, cz + 10.0)
	if trauma <= 0.0:
		cam.position = cam.position.lerp(cam_base, minf(1.0, dt * 6.0))
		cam.look_at(cam_look, Vector3.UP)
	else:
		_update_shake(dt)

func _check_gates() -> void:
	for g in gates:
		if g.done or cz > g.z:
			continue
		g.done = true
		var op: Array = g.ops[0 if cx < 0.0 else 1]
		var before := n
		match op[0]:
			"add": _set_n(n + op[1])
			"mul": _set_n(n * op[1])
			"sub": _set_n(n - op[1])
			"div": _set_n(n / 2)
		var gain := n - before
		Sfx.play("unlock" if gain > 0 else "pay", 1.0 if gain > 0 else 0.7)
		float_text(Vector3(cx, 2.5, cz), ("+%d" % gain) if gain >= 0 else str(gain), Color("#8cff7a") if gain >= 0 else Color("#ff8a80"), 40)
		for node in g.nodes:
			create_tween().tween_property(node, "scale", Vector3.ONE * 0.01, 0.25)
		if n <= 0:
			_lose("A bad gate took your whole crowd.")

func _check_groups() -> void:
	for g in groups:
		if absf(cz - g.z) < _radius(n) + _radius(g.n) * 0.6 and absf(cx - g.x) < 4.0:
			state = "fight"
			fight_g = g
			fight_t = 0.0
			shake(0.3)
			return

func _draw_crowd(dt: float) -> void:
	var y0 := step * 0.5 if state in ["stairs", "won"] else 0.0
	for i in pos.size():
		var target := Vector3(cx, y0, cz) + _slot(i, n)
		if state == "fight":
			target = target.lerp(Vector3(fight_g.x, 0, fight_g.z), 0.25)
		pos[i] = pos[i].lerp(target, minf(1.0, dt * 8.0))
	_fill(blue_mm, pos, PI)

func _draw_groups(dt: float) -> void:
	var all := []
	for g in groups:
		for i in g.pos.size():
			var target: Vector3 = Vector3(g.x, 0, g.z) + _slot(i, g.n)
			if state == "fight" and is_same(g, fight_g):
				target = target.lerp(Vector3(cx, 0, cz), 0.3)
			g.pos[i] = g.pos[i].lerp(target, minf(1.0, dt * 6.0))
			all.append(g.pos[i])
	_fill(red_mm, all, 0.0)

func _fill(mms: Array, list: Array, yaw: float) -> void:
	var running := state in ["run", "stairs", "fight"]
	for mmi in mms:
		var mm: MultiMesh = mmi.multimesh
		var local: Transform3D = mmi.get_meta("local")
		var count := mini(list.size(), MAXN)
		mm.visible_instance_count = count
		for i in count:
			var b := Basis(Vector3.UP, yaw + (sin(t * 9.0 + i) * 0.12 if running else 0.0))
			var bob := absf(sin(t * 12.0 + i * 1.7)) * 0.1 if running else 0.0
			mm.set_instance_transform(i, Transform3D(b, list[i] + Vector3(0, bob, 0)) * local)

func _win(mult: int) -> void:
	state = "won"
	Sfx.play("win")
	confetti(Vector3(cx, step * 0.5 + 1.0, cz))
	var done := lvl
	lvl += 1
	var d := load_json(SAVE)
	var score := n_at_finish * mult
	d["lvl"] = lvl
	d["best"] = maxi(int(d.get("best", 0)), score)
	save_json(SAVE, d)
	await get_tree().create_timer(0.9).timeout
	sheet("Crowd Run", "Level %d cleared" % done, "", [["Crowd", str(n_at_finish)], ["Bonus", "x%d" % mult]], "Next level", func() -> void: get_tree().reload_current_scene())

func _lose(why: String) -> void:
	if state == "lost":
		return
	state = "lost"
	Sfx.play("lose")
	shake(0.6)
	await get_tree().create_timer(0.8).timeout
	sheet("Crowd Run", "Out of runners", why, [["Level", str(lvl)]], "Try again", func() -> void: get_tree().reload_current_scene())
