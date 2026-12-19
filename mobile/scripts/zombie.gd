## Zombie Road: lead a squad down a desert highway. Soldiers fire on their own; steer through good
## gates, shoot down tyre barricades, grab weapon crates, hold off the hordes and stop the boss.
extends GameBase

const SAVE := "user://zombie.json"
const MAXN := 120
const HALF := 3.0
const GAP := 15.0
const BULLET_SPEED := 32.0

var lvl := 1
var rows := 8
var end_z := 150.0
var n := 3
var cx := 0.0
var cz := 2.0
var speed := 5.0
var rate := 3.0
var dmg := 1.0
var fire_t := 0.0
var pos := []
var squad_mm := []
var bullets := []       # {"p": Vector3}
var bullet_mm: MultiMeshInstance3D
var gates := []
var walls := []
var hordes := []        # zombie dicts: {"node", "x", "z", "hp", "ph"}
var pads := []
var boss = null
var boss_hp := 0.0
var boss_max := 1.0
var state := "ready"
var t := 0.0
var drag_x := -1.0
var count_lbl: Label3D
var boss_ui: Control
var boss_bar: ProgressBar
var hint: Control

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	rows = 6 + mini(lvl, 10)
	end_z = 24.0 + rows * GAP + 10.0
	palette(Color("#ffd9a8"), Color("#8a4f6e"))
	setup(Color("#f0b878"), Vector3(0, 9, 9), Vector3(0, 0, -9), 52.0)
	Look.sky(env, Color("#f39a5b"), Color("#ffe0b0"), Color("#e9b37a"))
	env.fog_enabled = true
	env.fog_light_color = Color("#ffd9a8")
	env.fog_density = 0.015
	env.fog_sky_affect = 0.0
	sun.light_color = Color("#ffe2c2")
	hud_chip("Level", str(lvl), 110)
	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(200, 500)
	ground.mesh = gm
	ground.material_override = Look.floor_mat(Color("#e8bf86"), Color("#c99052"), 40.0, Vector2(0, -60))
	ground.position = Vector3(0, -0.35, -200)
	add_child(ground)
	var z := 8.0
	while z > -end_z - 40.0:
		inst(W + "road_tile.glb", Vector3(0, 0, z))
		z -= 10.0
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		inst(W + ["cactus.glb", "rock.glb", "tree_palm.glb"][i % 3], Vector3(side * randf_range(5.5, 9.0), 0, 6 - i * (end_z / 24.0)), randf_range(0.8, 1.3), randf() * 360.0)
	_build_course()
	squad_mm = _mm(W + "soldier.glb")
	bullet_mm = MultiMeshInstance3D.new()
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	var cap := CapsuleMesh.new()
	cap.radius = 0.06
	cap.height = 0.5
	bm.mesh = cap
	bm.instance_count = 300
	bm.visible_instance_count = 0
	bullet_mm.multimesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color("#ffe066")
	bmat.emission_enabled = true
	bmat.emission = Color("#ffcc33")
	bmat.emission_energy_multiplier = 2.5
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bullet_mm.material_override = bmat
	bullet_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bullet_mm)
	count_lbl = _label3d("3", 100, Color("#2d6b1f"))
	count_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count_lbl.no_depth_test = true
	_set_n(3)
	_boss_ui()
	hint = UI.chip(Color(UI.INK, 0.86))
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 260
	hint.add_child(UI.label("Drag to move, your squad fires by itself", 26, Color.WHITE))
	ui.add_child(hint)

func _mm(path: String) -> Array:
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
		if m.material_override:
			mmi.material_override = m.material_override
		mmi.set_meta("local", m.transform)
		add_child(mmi)
		Look.stylize(mmi, {"rim": 0.3})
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
	l.outline_size = 18
	l.outline_modulate = Color.WHITE
	add_child(l)
	return l

func _build_course() -> void:
	for i in rows:
		var z := -24.0 - i * GAP
		match i % 4:
			0:
				var flip := 1.0 if randf() < 0.5 else -1.0
				var bad := -(2 + randi() % (3 + lvl * 2))
				var good := 2 if randf() < 0.35 else 3 + randi() % (3 + lvl)
				_gate(flip * 1.6, z, bad, false)
				_gate(-flip * 1.6, z, good, randf() < 0.35 and good == 2)
			1:
				if randf() < 0.5:
					_wall((1.0 if randf() < 0.5 else -1.0) * 1.6, z, 15 + randi() % (20 + lvl * 30))
				else:
					_wall(-1.6, z, 10 + randi() % (15 + lvl * 25))
					_wall(1.6, z, 10 + randi() % (15 + lvl * 25))
			2:
				_horde(z, 3 + mini(30, lvl * 2 + i / 2), 1.0 + lvl / 2 + i / 8)
			3:
				var p := inst(W + "gun_crate.glb", Vector3(randf_range(-2.0, 2.0), 0, z))
				pads.append({"node": p, "x": p.position.x, "z": z, "done": false})
	boss_max = 250.0 + lvl * 220.0
	boss_hp = boss_max

func _gate(x: float, z: float, v: int, mul: bool) -> void:
	var positive := v > 0
	var f := inst(W + "gate_frame.glb", Vector3(x, 0, z))
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(3.0, 2.4, 0.06)
	glass.mesh = gm
	glass.material_override = mat(Color(0.2, 0.5, 1.0, 0.55) if positive else Color(1.0, 0.25, 0.3, 0.55), 0.1)
	glass.position = Vector3(x, 1.25, z)
	add_child(glass)
	var l := _label3d(("x%d" % v) if mul else ("%+d" % v), 200, Color.WHITE)
	l.outline_size = 24
	l.outline_modulate = Color("#164fae") if positive else Color("#b3203a")
	l.position = Vector3(x, 1.35, z + 0.05)
	gates.append({"x": x, "z": z, "v": v, "mul": mul, "nodes": [f, glass, l], "done": false, "lbl": l})

func _wall(x: float, z: float, hp: int) -> void:
	var w := inst(W + "tyre_wall.glb", Vector3(x, 0, z), 1.0)
	var l := _label3d(str(hp), 120, Color("#d7263d"))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(x, 2.0, z)
	walls.append({"x": x, "z": z, "hp": float(hp), "node": w, "lbl": l, "done": false})

func _horde(z: float, count: int, hp: float) -> void:
	for i in count:
		var zx := randf_range(-2.6, 2.6)
		var zz := z + randf_range(-3.0, 3.0)
		var node := inst(W + "zombie.glb", Vector3(zx, 0, zz), 1.0, 0.0)
		hordes.append({"node": node, "x": zx, "z": zz, "hp": hp, "ph": randf() * TAU,
			"legs": [node.find_child("leg_l", true, false), node.find_child("leg_r", true, false)],
			"arms": [node.find_child("arm_l", true, false), node.find_child("arm_r", true, false)]})

func _boss_ui() -> void:
	boss_ui = UI.chip()
	boss_ui.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_ui.offset_left = -220
	boss_ui.offset_right = 220
	boss_ui.offset_top = UI.top_pad() + 100
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	var l := UI.label("Boss", 22, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(l)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 14)
	var bg := UI.style(Color("#e8ebf0"), 7, false)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	boss_bar.add_theme_stylebox_override("background", bg)
	boss_bar.add_theme_stylebox_override("fill", UI.style(UI.RED, 7, false))
	boss_bar.max_value = 1.0
	boss_bar.value = 1.0
	vb.add_child(boss_bar)
	boss_ui.add_child(vb)
	boss_ui.visible = false
	ui.add_child(boss_ui)

func _slot(i: int) -> Vector3:
	if i == 0:
		return Vector3.ZERO
	var r := 0.36 * sqrt(float(i))
	var a := i * 2.39996
	return Vector3(cos(a) * r, 0, sin(a) * r * 0.8)

func _radius() -> float:
	return 0.36 * sqrt(float(maxi(n, 1))) + 0.25

func _set_n(v: int) -> void:
	v = clampi(v, 0, MAXN)
	while pos.size() < v:
		pos.append(Vector3(cx, 0, cz))
	while pos.size() > v:
		var p: Vector3 = pos.pop_back()
		burst(p + Vector3(0, 0.6, 0), Color("#6b7f45"), 4, 3.0, 0.12)
	n = v
	count_lbl.text = str(n)
	if n <= 0:
		_lose("Your squad was wiped out.")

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
	var lim := maxf(0.0, HALF - _radius() * 0.8)
	cx = clampf(cx, -lim, lim)
	if state == "run" or state == "boss":
		if state == "run":
			cz -= speed * dt
			if cz < -end_z + 8.0:
				state = "boss"
				boss = inst(W + "zombie.glb", Vector3(0, 0, -end_z - 6.0), 3.2, 0.0)
				boss_ui.visible = true
				Sfx.play("zone", 0.7)
				shake(0.4)
		_fire(dt)
		_move_bullets(dt)
		_run_into_things()
		_move_zombies(dt)
		_move_boss(dt)
	_draw_squad(dt)
	count_lbl.position = Vector3(cx, 1.9 + _radius() * 0.3, cz)
	cam_look = Vector3(cx * 0.4, 0, cz - 9.0)
	cam_base = Vector3(cx * 0.4, 9.0, cz + 9.0)
	if trauma <= 0.0:
		cam.position = cam.position.lerp(cam_base, minf(1.0, dt * 6.0))
		cam.look_at(cam_look, Vector3.UP)
	else:
		_update_shake(dt)

func _fire(dt: float) -> void:
	fire_t -= dt
	if fire_t > 0.0 or n <= 0:
		return
	fire_t = 1.0 / rate
	var shooters := mini(n, 10)
	for k in shooters:
		var p: Vector3 = pos[randi() % pos.size()]
		bullets.append({"p": p + Vector3(0.13, 0.6, -0.5), "d": dmg * maxf(1.0, n) / shooters})
	Sfx.play("pay", 1.6 + randf() * 0.2)

func _move_bullets(dt: float) -> void:
	var keep := []
	for b in bullets:
		b.p.z -= BULLET_SPEED * dt
		var hit := false
		for zb in hordes:
			if absf(zb.z - b.p.z) < 0.45 and absf(zb.x - b.p.x) < 0.45:
				zb.hp -= b.d
				hit = true
				break
		if not hit:
			for w in walls:
				if not w.done and absf(w.z - b.p.z) < 0.4 and absf(w.x - b.p.x) < 1.6:
					w.hp -= b.d
					w.lbl.text = str(maxi(0, int(ceil(w.hp))))
					if w.hp <= 0.0:
						w.done = true
						Sfx.play("unlock", 1.2)
						burst(Vector3(w.x, 0.6, w.z), Color("#202024"), 14, 6.0, 0.22)
						_pop_away(w.node)
						w.lbl.queue_free()
					hit = true
					break
		if not hit:
			for g in gates:
				if not g.done and not g.mul and absf(g.z - b.p.z) < 0.3 and absf(g.x - b.p.x) < 1.5:
					# shooting a gate improves it
					g.v += 1
					g.lbl.text = "%+d" % g.v
					g.nodes[1].material_override = mat(Color(0.2, 0.5, 1.0, 0.55) if g.v > 0 else Color(1.0, 0.25, 0.3, 0.55), 0.1)
					g.lbl.outline_modulate = Color("#164fae") if g.v > 0 else Color("#b3203a")
					hit = true
					break
		if not hit and boss and absf(boss.position.z - b.p.z) < 0.9 and absf(boss.position.x - b.p.x) < 1.3:
			boss_hp -= b.d
			boss_bar.value = maxf(0.0, boss_hp / boss_max)
			hit = true
			if boss_hp <= 0.0:
				_win()
		if not hit and b.p.z > cz - 40.0:
			keep.append(b)
	bullets = keep
	var mm := bullet_mm.multimesh
	mm.visible_instance_count = mini(bullets.size(), mm.instance_count)
	var rot := Basis(Vector3.RIGHT, PI / 2.0)
	for i in mm.visible_instance_count:
		mm.set_instance_transform(i, Transform3D(rot, bullets[i].p))
	for zb in hordes.duplicate():
		if zb.hp <= 0.0:
			burst(zb.node.position + Vector3(0, 0.7, 0), Color("#6fb04a"), 6, 4.0, 0.13)
			Sfx.play("drop", 1.4)
			zb.node.queue_free()
			hordes.erase(zb)

func _pop_away(node: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)

func _run_into_things() -> void:
	var r := _radius()
	for g in gates:
		if g.done or cz > g.z or absf(cx - g.x) > 1.6:
			continue
		g.done = true
		for other in gates:
			if other.z == g.z:
				other.done = true
				for node in other.nodes:
					_pop_away(node)
		var before := n
		_set_n(n * g.v if g.mul else n + g.v)
		var gain := n - before
		Sfx.play("unlock" if gain >= 0 else "lose", 1.0)
		float_text(Vector3(cx, 2.4, cz), ("+%d" % gain) if gain >= 0 else str(gain), Color("#8cff7a") if gain >= 0 else Color("#ff8a80"), 40)
	for w in walls:
		if w.done or absf(cz - w.z) > 0.6 or absf(cx - w.x) > 1.5 + r * 0.6:
			continue
		w.done = true
		var loss := int(ceil(w.hp / 8.0))
		shake(0.5)
		Sfx.play("lose", 1.2)
		float_text(Vector3(cx, 2.4, cz), "-%d" % loss, Color("#ff8a80"), 40)
		_pop_away(w.node)
		w.lbl.queue_free()
		_set_n(n - loss)
	for p in pads:
		if p.done or absf(cz - p.z) > 1.0 or absf(cx - p.x) > 1.2 + r * 0.6:
			continue
		p.done = true
		rate *= 1.3
		dmg *= 1.15
		Sfx.play("zone", 1.3)
		float_text(Vector3(cx, 2.4, cz), "Firepower up", Color("#ffd23f"), 34)
		_pop_away(p.node)

func _move_zombies(dt: float) -> void:
	for zb in hordes.duplicate():
		var d: float = cz - zb.z
		if d < 20.0 and d > -2.0:
			zb.z += 1.4 * dt
			zb.x = move_toward(zb.x, cx, 0.8 * dt)
		zb.ph += dt * 8.0
		var node: Node3D = zb.node
		node.position = Vector3(zb.x, 0, zb.z)
		if zb.legs[0]:
			zb.legs[0].rotation.x = sin(zb.ph) * 0.5
			zb.legs[1].rotation.x = -sin(zb.ph) * 0.5
		if zb.arms[0]:
			zb.arms[0].rotation.z = sin(zb.ph * 0.5) * 0.15
			zb.arms[1].rotation.z = -sin(zb.ph * 0.5) * 0.15
		if absf(zb.z - cz) < _radius() * 0.8 and absf(zb.x - cx) < _radius():
			zb.node.queue_free()
			hordes.erase(zb)
			shake(0.15)
			Sfx.play("lose", 1.5)
			_set_n(n - 1)
			if n <= 0:
				return

func _move_boss(dt: float) -> void:
	if not boss or state != "boss":
		return
	boss.position.z += 0.9 * dt
	var ph := t * 4.0
	var legs := [boss.find_child("leg_l", true, false), boss.find_child("leg_r", true, false)]
	if legs[0]:
		legs[0].rotation.x = sin(ph) * 0.4
		legs[1].rotation.x = -sin(ph) * 0.4
	if boss.position.z > cz - _radius() - 0.6:
		_lose("The boss broke through.")

func _draw_squad(dt: float) -> void:
	for i in pos.size():
		pos[i] = pos[i].lerp(Vector3(cx, 0, cz) + _slot(i), minf(1.0, dt * 8.0))
	var moving := state == "run"
	for mmi in squad_mm:
		var mm: MultiMesh = mmi.multimesh
		var local: Transform3D = mmi.get_meta("local")
		mm.visible_instance_count = pos.size()
		for i in pos.size():
			var bob := absf(sin(t * 12.0 + i * 1.7)) * 0.08 if moving else 0.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI), pos[i] + Vector3(0, bob, 0)) * local)

func _win() -> void:
	if state == "won":
		return
	state = "won"
	Sfx.play("win")
	burst(boss.position + Vector3(0, 2, 0), Color("#6fb04a"), 30, 8.0, 0.3)
	_pop_away(boss)
	boss = null
	confetti(Vector3(cx, 1, cz))
	var done := lvl
	lvl += 1
	save_json(SAVE, {"lvl": lvl})
	await get_tree().create_timer(1.0).timeout
	sheet("Zombie Road", "Level %d cleared" % done, "The boss is down.", [["Squad left", str(n)]], "Next level", func() -> void: get_tree().reload_current_scene())

func _lose(why: String) -> void:
	if state in ["lost", "won"]:
		return
	state = "lost"
	Sfx.play("lose")
	shake(0.7)
	await get_tree().create_timer(0.9).timeout
	sheet("Zombie Road", "Squad lost", why, [["Level", str(lvl)]], "Try again", func() -> void: get_tree().reload_current_scene())
