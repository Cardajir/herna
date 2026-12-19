## Zombie Squad: the "Last War" ad game, for real. Lead a squad up a ruined city street. Soldiers fire
## on their own; shoot gates to make them better, crack weapon crates, blow up barrels in the middle
## of a horde, and stop the boss. Coins buy upgrades between runs.
extends GameBase

const SAVE := "user://squad.json"
const MAXN := 150
const HALF := 3.0
const GAP := 14.0
const BULLET_SPEED := 34.0
const WEAPONS := [
	{"name": "Pistol", "rate": 1.0, "dmg": 1.0, "col": Color("#ffe066")},
	{"name": "Rifle", "rate": 1.45, "dmg": 1.25, "col": Color("#7ff0ff")},
	{"name": "Shotgun", "rate": 1.7, "dmg": 1.6, "col": Color("#ff9d4d")},
	{"name": "Minigun", "rate": 2.6, "dmg": 1.8, "col": Color("#ff5cf0")},
]
const UPGRADES := [
	{"id": "start", "name": "Recruits", "info": "+2 soldiers at the start", "col": Color("#3d8bff")},
	{"id": "power", "name": "Firepower", "info": "+20% damage", "col": Color("#ff6a3d")},
	{"id": "rate", "name": "Fire rate", "info": "+12% shots", "col": Color("#ffc21a")},
]

var save := {}
var lvl := 1
var coins := 0
var earned := 0
var rows := 8
var end_z := 150.0
var n := 3
var cx := 0.0
var cz := 2.0
var speed := 5.2
var weapon := 0
var rate := 3.0
var dmg := 1.0
var fire_t := 0.0
var pos := []
var squad_mm := []
var bullets := []
var bullet_mm: MultiMeshInstance3D
var bullet_mat: StandardMaterial3D
var gates := []
var walls := []
var barrels := []
var crates := []
var hordes := []
var boss = null
var boss_hp := 0.0
var boss_max := 1.0
var state := "ready"
var t := 0.0
var drag_x := -1.0
var count_lbl: Label3D
var boss_ui: Control
var boss_bar: ProgressBar
var coin_lbl: Label
var panel: Control
var weapon_lbl: Label

func _ready() -> void:
	save = load_json(SAVE)
	lvl = int(save.get("lvl", 1))
	coins = int(save.get("coins", 0))
	rows = 7 + mini(lvl, 9)
	end_z = 24.0 + rows * GAP + 10.0
	palette(Color("#b9d8e6"), Color("#3d4f7a"))
	setup(Color("#2b3b4f"), Vector3(0, 9, 9), Vector3(0, 0, -9), 52.0)
	Look.sky(env, Color("#24324a"), Color("#f2a66b"), Color("#3a4a5e"))
	env.fog_enabled = true
	env.fog_light_color = Color("#c79a86") if Look.realistic else Color("#8fa6b8")
	env.fog_density = 0.011 if Look.realistic else 0.018
	env.fog_sky_affect = 0.0
	sun.light_color = Color("#ffd9b3")
	sun.light_energy = 0.95
	sun.rotation_degrees = Vector3(-48, 28, 0)
	if Look.realistic:
		# low evening sun down the street, the sky photo fills the shadows
		Look.hdri(env, "belfast_sunset_puresky", 0.55, true, 165.0)
		env.ambient_light_energy = 1.5
		sun.light_color = Color("#ffc592")
		sun.light_energy = 2.4
		sun.rotation_degrees = Vector3(-34, 24, 0)
		sun.shadow_blur = 1.8
		env.fog_light_color = Color("#b98f7c")
		env.fog_density = 0.006
		env.fog_sky_affect = 0.0
	hud_chip("Level", str(lvl), 110)
	coin_lbl = hud_chip("Coins", str(coins), 130)
	_build_city()
	_build_course()
	squad_mm = _mm(W + "soldier.glb")
	_build_bullets()
	count_lbl = _label3d("3", 110, Color("#1e4fb3"))
	count_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count_lbl.no_depth_test = true
	_apply_stats()
	_set_n(_start_n())
	_boss_ui()
	_weapon_chip()
	_upgrade_panel()

# ------------------------------------------------------------------ meta progression
func _up(id: String) -> int:
	return int(save.get("up_" + id, 0))

func _cost(id: String) -> int:
	return int(round(25.0 * pow(1.55, _up(id))))

func _start_n() -> int:
	return 3 + _up("start") * 2

func _apply_stats() -> void:
	var w: Dictionary = WEAPONS[weapon]
	rate = 3.0 * pow(1.12, _up("rate")) * float(w.rate)
	dmg = pow(1.2, _up("power")) * float(w.dmg)
	if bullet_mat:
		bullet_mat.albedo_color = w.col
		bullet_mat.emission = w.col

func _persist() -> void:
	save["lvl"] = lvl
	save["coins"] = coins
	save_json(SAVE, save)

func _add_coins(v: int) -> void:
	coins += v
	earned += v
	coin_lbl.text = str(coins)
	bump(coin_lbl)

func _upgrade_panel() -> void:
	panel = PanelContainer.new()
	var st := UI.style(Color(1, 1, 1, 0.96), 36)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 24
	st.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 20
	panel.offset_right = -20
	panel.offset_bottom = -30
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	var title := UI.label("Tap the road to start", 30, UI.INK)
	col.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	for u in UPGRADES:
		row.add_child(_upgrade_card(u))
	ui.add_child(panel)

func _upgrade_card(u: Dictionary) -> Control:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 210)
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(s, UI.style(Color("#f2f4f8"), 26, false))
	b.add_theme_stylebox_override("pressed", UI.style(Color("#e3e7ee"), 26, false))
	b.add_theme_stylebox_override("disabled", UI.style(Color("#f2f4f8"), 26, false))
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var icon := UI.dot(u.col, 54, str(_up(u.id) + 1))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(icon)
	vb.add_child(ic)
	var name_l := UI.label(u.name, 24, UI.INK)
	vb.add_child(name_l)
	var info := UI.label(u.info, 17, UI.MUTED, false)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(info)
	var price := UI.label("%d coins" % _cost(u.id), 22, UI.GREEN)
	vb.add_child(price)
	for l in [name_l, info, price]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var refresh := func() -> void:
		var c := _cost(u.id)
		price.text = "%d coins" % c
		price.add_theme_color_override("font_color", UI.GREEN if coins >= c else UI.MUTED)
		b.disabled = coins < c
		(icon.get_child(0) as Label).text = str(_up(u.id) + 1) if icon.get_child_count() > 0 else ""
	refresh.call()
	b.set_meta("refresh", refresh)
	b.pressed.connect(func() -> void:
		var c := _cost(u.id)
		if coins < c or state != "ready":
			return
		coins -= c
		coin_lbl.text = str(coins)
		save["up_" + u.id] = _up(u.id) + 1
		_persist()
		_apply_stats()
		if u.id == "start":
			_set_n(_start_n())
		Sfx.play("unlock", 1.1)
		b.pivot_offset = b.size / 2.0
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.07)
		tw.tween_property(b, "scale", Vector2.ONE, 0.14)
		for other in b.get_parent().get_children():
			(other.get_meta("refresh") as Callable).call())
	return b

func _weapon_chip() -> void:
	var c := UI.chip(Color(UI.INK, 0.82))
	c.set_anchors_preset(Control.PRESET_CENTER_TOP)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_top = UI.top_pad() + 96
	weapon_lbl = UI.label(WEAPONS[0].name, 24, Color.WHITE)
	c.add_child(weapon_lbl)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(c)

# ------------------------------------------------------------------ world
func _build_city() -> void:
	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(200, 500)
	ground.mesh = gm
	ground.material_override = Look.ground("concrete_floor_02", 4.0, {"tint": Color(0.7, 0.7, 0.72)}) if Look.realistic else Look.floor_mat(Color("#55606e"), Color("#3a4250"), 60.0, Vector2(0, -60))
	ground.position = Vector3(0, -0.3, -200)
	add_child(ground)
	var z := 8.0
	while z > -end_z - 40.0:
		var rt := inst(W + "road_tile.glb", Vector3(0, 0, z))
		if Look.realistic:
			# flat pieces take the cheap projection from above
			for mi in rt.find_children("road", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = Look.ground("asphalt_02", 3.0)
			for mi in rt.find_children("sand", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = Look.ground("concrete_floor_02", 4.0, {"tint": Color(0.7, 0.7, 0.72)})
		z -= 10.0
	var walk: Material = Look.ground("concrete_pavement", 2.0, {"macro": 0.3}) if Look.realistic else mat(Color("#9aa3b1"), 0.9)
	var curb: Material = Look.surface("concrete_floor_02", 1.5, {"tint": Color(1.2, 1.2, 1.2)}) if Look.realistic else mat(Color("#c9ced6"), 0.9)
	for side in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.25, end_z + 60.0)
		sw.mesh = bm
		sw.material_override = walk
		sw.position = Vector3(side * 5.6, -0.1, -end_z / 2.0 - 10.0)
		add_child(sw)
		var cb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.25, 0.3, end_z + 60.0)
		cb.mesh = cm
		cb.material_override = curb
		cb.position = Vector3(side * 4.15, -0.05, -end_z / 2.0 - 10.0)
		add_child(cb)
	var rng := RandomNumberGenerator.new()
	rng.seed = lvl * 31 + 7
	var house_cols := [Color("#c98a6b"), Color("#8fa3b8"), Color("#b8a27a"), Color("#9c7f9e"), Color("#7f9c8a")]
	var zz := 6.0
	var k := 0
	while zz > -end_z - 30.0:
		for side in [-1.0, 1.0]:
			var h := inst(W + "townhouse.glb", Vector3(side * 9.6, 0, zz), rng.randf_range(1.5, 1.9), 90.0 if side < 0 else -90.0)
			if Look.realistic:
				# every other house is bare brick, the rest painted render in muted town colours
				var wall: Material = Look.surface("red_brick_03", 1.3, {"tint": [Color(1.0, 1.0, 1.0), Color(1.25, 1.1, 0.95), Color(0.8, 0.78, 0.8)][k % 3]})
				if k % 2 == 1:
					wall = Look.surface("painted_plaster_wall", 2.2, {"tint": Look.tint_for("painted_plaster_wall", [Color("#c9b79a"), Color("#a9b3ba"), Color("#b99a86"), Color("#d6d0c2")][(k / 2) % 4], 0.9), "lite": true})
				for mi in h.find_children("house", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = wall
			else:
				tint(h, house_cols[(k + int(side)) % house_cols.size()], "house")
			k += 1
		zz -= 7.5
	for i in int(end_z / 9.0):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pz := 2.0 - i * 9.0 - rng.randf() * 3.0
		match i % 4:
			0:
				inst(W + "lamp.glb", Vector3(side * 4.7, 0, pz), 1.1, 0.0)
			1:
				if Look.realistic:
					# abandoned cars under tarpaulins
					var cc := Look.real("covered_car", 0.95, rng.randf_range(-12, 12) + (0.0 if side > 0 else 180.0))
					cc.position = Vector3(side * 5.9, 0.12, pz)
					add_child(cc)
				else:
					var c := inst(W + "car.glb", Vector3(side * 5.7, 0, pz), 0.62, rng.randf_range(-30, 30) + (0.0 if side > 0 else 180.0))
					tint(c, [Color("#8a5a44"), Color("#5f6b78"), Color("#7a7350")][i % 3], "body")
			2:
				inst(W + "road_sign.glb", Vector3(side * 4.6, 0, pz), 0.9, 90.0 * side)
			3:
				inst(W + "planter_tree.glb", Vector3(side * 5.8, 0, pz), 0.9, rng.randf() * 360.0)

func _build_bullets() -> void:
	bullet_mm = MultiMeshInstance3D.new()
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	var cap := CapsuleMesh.new()
	cap.radius = 0.07
	cap.height = 0.75
	bm.mesh = cap
	bm.instance_count = 360
	bm.visible_instance_count = 0
	bullet_mm.multimesh = bm
	bullet_mat = StandardMaterial3D.new()
	bullet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bullet_mat.albedo_color = Color("#ffe066")
	bullet_mat.emission_enabled = true
	bullet_mat.emission = Color("#ffe066")
	bullet_mat.emission_energy_multiplier = 2.2
	bullet_mm.material_override = bullet_mat
	bullet_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bullet_mm)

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
		mmi.set_meta("local", m.global_transform)
		add_child(mmi)
		var team := {"body": Color("#3d7bff"), "vest": Color("#24418f"), "helmet": Color("#24418f"), "legs": Color("#2b3550")}
		if team.has(String(m.name)):
			mmi.material_override = Look.toon(team[String(m.name)], {"rim": 0.4, "spec": 0.3})
		else:
			if m.material_override:
				mmi.material_override = m.material_override
			Look.stylize(mmi, {"rim": 0.35})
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
	l.outline_size = 20
	l.outline_modulate = Color.WHITE
	add_child(l)
	return l

func _build_course() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = lvl * 977 + 13
	var crate_i := 0
	for i in rows:
		var z := -24.0 - i * GAP
		match i % 5:
			0:
				var flip := 1.0 if rng.randf() < 0.5 else -1.0
				var bad := -(2 + rng.randi() % (3 + lvl * 2))
				var mul := lvl > 1 and i > 0 and rng.randf() < 0.3
				var good := 2 if mul else 2 + rng.randi() % (2 + lvl)
				_gate(flip * 1.6, z, bad, false)
				_gate(-flip * 1.6, z, good, mul)
			1:
				_horde(z, 4 + mini(28, lvl * 2 + i / 2), 1.0 + lvl * 0.5 + i / 8.0, rng)
				_barrel(rng.randf_range(-2.0, 2.0), z + 2.5, 6 + lvl * 3)
			2:
				if crate_i < WEAPONS.size() - 1:
					crate_i += 1
					_crate(rng.randf_range(-1.8, 1.8), z, crate_i, 25 + lvl * 20 + crate_i * 30)
				else:
					_wall(-1.6, z, 10 + rng.randi() % (15 + lvl * 25))
					_wall(1.6, z, 10 + rng.randi() % (15 + lvl * 25))
			3:
				_horde(z, 6 + mini(36, lvl * 3 + i / 2), 1.2 + lvl * 0.6 + i / 7.0, rng)
			4:
				_wall((1.0 if rng.randf() < 0.5 else -1.0) * 1.6, z, 15 + rng.randi() % (20 + lvl * 30))
				_barrel(rng.randf_range(-2.0, 2.0), z - 5.0, 6 + lvl * 3)
	boss_max = 380.0 + lvl * 420.0
	boss_hp = boss_max

func _gate_mat(v: int, mul: bool) -> Material:
	var good := v > 0
	return Look.toon(Color(0.2, 0.55, 1.0, 0.55) if good else Color(1.0, 0.25, 0.3, 0.55), {"alpha": true, "spec": 0.6, "rim": 0.6, "fresnel_alpha": 0.4})

func _gate(x: float, z: float, v: int, mul: bool) -> void:
	var f := inst(W + "gate_frame.glb", Vector3(x, 0, z))
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(3.0, 2.4, 0.06)
	glass.mesh = gm
	glass.material_override = _gate_mat(v, mul)
	glass.position = Vector3(x, 1.25, z)
	add_child(glass)
	var l := _label3d(("x%d" % v) if mul else ("%+d" % v), 210, Color.WHITE)
	l.outline_size = 28
	l.outline_modulate = Color("#164fae") if v > 0 else Color("#b3203a")
	l.position = Vector3(x, 1.35, z + 0.05)
	gates.append({"x": x, "z": z, "v": v, "mul": mul, "nodes": [f, glass, l], "done": false, "lbl": l, "glass": glass, "acc": 0.0})

func _wall(x: float, z: float, hp: int) -> void:
	var w := inst(W + "tyre_wall.glb", Vector3(x, 0, z), 1.0)
	var l := _label3d(str(hp), 130, Color("#d7263d"))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(x, 2.0, z)
	walls.append({"x": x, "z": z, "hp": float(hp), "node": w, "lbl": l, "done": false})

func _barrel(x: float, z: float, hp: int) -> void:
	var b := Node3D.new()
	b.position = Vector3(x, 0, z)
	add_child(b)
	if Look.realistic:
		b.add_child(Look.real("Barrel_01", 1.1))
		Look.contact_shadow(b, Vector2(1.3, 1.3), 0.5)
	else:
		var body := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.42
		cm.height = 1.05
		body.mesh = cm
		body.position.y = 0.53
		body.material_override = Look.toon(Color("#e5392f"), {"spec": 0.6, "rim": 0.3})
		b.add_child(body)
		for y in [0.2, 0.86]:
			var ring := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.45
			rm.bottom_radius = 0.45
			rm.height = 0.08
			ring.mesh = rm
			ring.position.y = y
			ring.material_override = Look.toon(Color("#2b2b33"), {"spec": 0.5})
			b.add_child(ring)
	var mark := _label3d("!", 70, Color("#ffd23b"))
	mark.outline_modulate = Color("#2b2b33")
	mark.position = Vector3(x, 0.6, z + 0.43)
	barrels.append({"x": x, "z": z, "hp": float(hp), "node": b, "lbl": mark, "done": false})

func _crate(x: float, z: float, tier: int, hp: int) -> void:
	var c := inst(W + "gun_crate.glb", Vector3(x, 0, z), 1.15)
	var name_l := _label3d(WEAPONS[tier].name, 80, Color.WHITE)
	name_l.outline_modulate = WEAPONS[tier].col.darkened(0.45)
	name_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_l.position = Vector3(x, 2.5, z)
	var hp_l := _label3d(str(hp), 110, Color("#1c2230"))
	hp_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_l.position = Vector3(x, 1.75, z)
	crates.append({"x": x, "z": z, "hp": float(hp), "tier": tier, "node": c, "lbls": [name_l, hp_l], "hp_l": hp_l, "done": false})

func _horde(z: float, count: int, hp: float, rng: RandomNumberGenerator) -> void:
	for i in count:
		var zx := rng.randf_range(-2.7, 2.7)
		var zz := z + rng.randf_range(-3.0, 3.0)
		var node := inst(W + "zombie.glb", Vector3(zx, 0, zz), rng.randf_range(0.95, 1.1), 0.0)
		Look.contact_shadow(node, Vector2(1.1, 1.1), 0.5)
		hordes.append({"node": node, "x": zx, "z": zz, "hp": hp, "ph": rng.randf() * TAU, "flash": 0.0,
			"legs": [node.find_child("leg_l", true, false), node.find_child("leg_r", true, false)],
			"arms": [node.find_child("arm_l", true, false), node.find_child("arm_r", true, false)]})

func _boss_ui() -> void:
	boss_ui = UI.chip()
	boss_ui.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_ui.offset_left = -230
	boss_ui.offset_right = 230
	boss_ui.offset_top = UI.top_pad() + 160
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	var l := UI.label("Boss", 22, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(l)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 16)
	var bg := UI.style(Color("#e8ebf0"), 8, false)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	boss_bar.add_theme_stylebox_override("background", bg)
	boss_bar.add_theme_stylebox_override("fill", UI.style(UI.RED, 8, false))
	boss_bar.max_value = 1.0
	boss_bar.value = 1.0
	vb.add_child(boss_bar)
	boss_ui.add_child(vb)
	boss_ui.visible = false
	ui.add_child(boss_ui)

# ------------------------------------------------------------------ squad
func _slot(i: int) -> Vector3:
	if i == 0:
		return Vector3.ZERO
	var r := 0.34 * sqrt(float(i))
	var a := i * 2.39996
	return Vector3(cos(a) * r, 0, sin(a) * r * 0.8)

func _radius() -> float:
	return 0.34 * sqrt(float(maxi(n, 1))) + 0.25

func _set_n(v: int) -> void:
	v = clampi(v, 0, MAXN)
	while pos.size() < v:
		pos.append(Vector3(cx, 0, cz))
	while pos.size() > v:
		var p: Vector3 = pos.pop_back()
		if state != "ready":
			burst(p + Vector3(0, 0.6, 0), Color("#3d8bff"), 4, 3.0, 0.12)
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
				var tw := create_tween()
				tw.tween_property(panel, "position:y", panel.position.y + 600.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(panel.hide)
				Sfx.play("click")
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
				boss = inst(W + "zombie.glb", Vector3(0, 0, -end_z - 6.0), 3.4, 0.0)
				tint(boss, Color("#7a4fb0"), "body")
				boss_ui.visible = true
				Sfx.play("zone", 0.7)
				shake(0.45)
		_fire(dt)
		_move_bullets(dt)
		_run_into_things()
		_move_zombies(dt)
		_move_boss(dt)
	_draw_squad(dt)
	for c in crates:
		if not c.done:
			c.node.rotation.y += dt * 1.2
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
	var shooters := mini(n, 12)
	var spread := 0.06 if weapon == 2 else 0.0
	for k in shooters:
		var p: Vector3 = pos[(k * 7 + int(t * 60.0)) % pos.size()]
		bullets.append({"p": p + Vector3(0.13, 0.62, -0.5), "vx": randf_range(-spread, spread) * BULLET_SPEED, "d": dmg * maxf(1.0, n) / shooters})
	Sfx.play("pay", 1.5 + randf() * 0.25 + weapon * 0.08)

func _hit_text(at: Vector3, v: float) -> void:
	if randf() < 0.25:
		float_text(at, str(int(ceil(v))), Color("#ffe066"), 24)

func _move_bullets(dt: float) -> void:
	var keep := []
	for b in bullets:
		b.p.z -= BULLET_SPEED * dt
		b.p.x += b.vx * dt
		var hit := false
		for zb in hordes:
			if absf(zb.z - b.p.z) < 0.45 and absf(zb.x - b.p.x) < 0.45:
				zb.hp -= b.d
				zb.flash = 0.08
				hit = true
				break
		if not hit:
			for br in barrels:
				if not br.done and absf(br.z - b.p.z) < 0.45 and absf(br.x - b.p.x) < 0.5:
					br.hp -= b.d
					hit = true
					if br.hp <= 0.0:
						_explode(br)
					break
		if not hit:
			for c in crates:
				if not c.done and absf(c.z - b.p.z) < 0.5 and absf(c.x - b.p.x) < 0.8:
					c.hp -= b.d
					c.hp_l.text = str(maxi(0, int(ceil(c.hp))))
					hit = true
					if c.hp <= 0.0:
						_open_crate(c)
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
						_add_coins(3)
					hit = true
					break
		if not hit:
			for g in gates:
				if not g.done and not g.mul and absf(g.z - b.p.z) < 0.3 and absf(g.x - b.p.x) < 1.5:
					# shooting a gate makes it better
					g.acc += 0.12
					if g.acc >= 1.0:
						g.acc -= 1.0
						g.v += 1
					g.lbl.text = "%+d" % g.v
					g.glass.material_override = _gate_mat(g.v, false)
					g.lbl.outline_modulate = Color("#164fae") if g.v > 0 else Color("#b3203a")
					hit = true
					break
		if not hit and boss and absf(boss.position.z - b.p.z) < 1.0 and absf(boss.position.x - b.p.x) < 1.4:
			boss_hp -= b.d
			boss_bar.value = maxf(0.0, boss_hp / boss_max)
			boss.scale = Vector3.ONE * 3.5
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
			_kill(zb)

func _kill(zb: Dictionary) -> void:
	hordes.erase(zb)
	var node: Node3D = zb.node
	burst(node.position + Vector3(0, 0.7, 0), Color("#7cc24f"), 6, 4.0, 0.13)
	Sfx.play("drop", 1.3 + randf() * 0.3)
	_add_coins(1)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(node, "rotation:x", -PI / 2.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "position:z", node.position.z - 0.8, 0.25)
	tw.chain().tween_property(node, "position:y", -1.2, 0.5).set_delay(0.3)
	tw.chain().tween_callback(node.queue_free)

func _explode(br: Dictionary) -> void:
	br.done = true
	br.lbl.queue_free()
	_pop_away(br.node)
	Sfx.play("lose", 0.6)
	shake(0.45)
	burst(Vector3(br.x, 0.8, br.z), Color("#ff8a2a"), 26, 8.0, 0.26)
	burst(Vector3(br.x, 0.8, br.z), Color("#ffe066"), 14, 5.0, 0.2)
	float_text(Vector3(br.x, 2.0, br.z), "Boom!", Color("#ffb03b"), 44)
	for zb in hordes.duplicate():
		if Vector2(zb.x - br.x, zb.z - br.z).length() < 3.4:
			_kill(zb)
	_add_coins(2)

func _open_crate(c: Dictionary) -> void:
	c.done = true
	for l in c.lbls:
		l.queue_free()
	_pop_away(c.node)
	if c.tier > weapon:
		weapon = c.tier
		_apply_stats()
		weapon_lbl.text = WEAPONS[weapon].name
		bump(weapon_lbl)
	Sfx.play("zone", 1.3)
	burst(Vector3(c.x, 1.0, c.z), WEAPONS[c.tier].col, 18, 6.0, 0.2)
	float_text(Vector3(c.x, 2.4, c.z), WEAPONS[c.tier].name + "!", WEAPONS[c.tier].col, 40)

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
		float_text(Vector3(cx, 2.4, cz), ("+%d" % gain) if gain >= 0 else str(gain), Color("#8cff7a") if gain >= 0 else Color("#ff8a80"), 44)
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
	for c in crates:
		if c.done or absf(cz - c.z) > 0.7 or absf(cx - c.x) > 0.9 + r * 0.6:
			continue
		# walking into an unopened crate still opens it
		_open_crate(c)
	for br in barrels:
		if br.done or absf(cz - br.z) > 0.6 or absf(cx - br.x) > 0.5 + r * 0.6:
			continue
		_explode(br)
		_set_n(n - 2)

func _move_zombies(dt: float) -> void:
	for zb in hordes.duplicate():
		var d: float = cz - zb.z
		if d < 20.0 and d > -2.0:
			zb.z += 1.5 * dt
			zb.x = move_toward(zb.x, cx, 0.8 * dt)
		zb.ph += dt * 8.0
		var node: Node3D = zb.node
		node.position = Vector3(zb.x, 0, zb.z)
		zb.flash = maxf(0.0, zb.flash - dt)
		node.scale = Vector3.ONE * (1.15 if zb.flash > 0.0 else 1.0)
		if zb.legs[0]:
			zb.legs[0].rotation.x = sin(zb.ph) * 0.5
			zb.legs[1].rotation.x = -sin(zb.ph) * 0.5
		if zb.arms[0]:
			zb.arms[0].rotation.z = sin(zb.ph * 0.5) * 0.15
			zb.arms[1].rotation.z = -sin(zb.ph * 0.5) * 0.15
		if absf(zb.z - cz) < _radius() * 0.8 and absf(zb.x - cx) < _radius():
			hordes.erase(zb)
			zb.node.queue_free()
			shake(0.15)
			Sfx.play("lose", 1.5)
			_set_n(n - 1)
			if n <= 0:
				return

func _move_boss(dt: float) -> void:
	if not boss or state != "boss":
		return
	boss.position.z += 0.9 * dt
	boss.scale = boss.scale.lerp(Vector3.ONE * 3.4, minf(1.0, dt * 12.0))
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
	burst(boss.position + Vector3(0, 2, 0), Color("#7cc24f"), 30, 8.0, 0.3)
	_pop_away(boss)
	boss = null
	confetti(Vector3(cx, 1, cz))
	var bonus := 20 + lvl * 6 + n
	_add_coins(bonus)
	var done := lvl
	lvl += 1
	_persist()
	await get_tree().create_timer(1.0).timeout
	sheet("Zombie Squad", "Level %d cleared" % done, "The boss is down. Spend your coins on upgrades before the next street.",
		[["Coins earned", str(earned)], ["Squad left", str(n)]], "Next level", func() -> void: get_tree().reload_current_scene())

func _lose(why: String) -> void:
	if state in ["lost", "won"]:
		return
	state = "lost"
	_persist()
	Sfx.play("lose")
	shake(0.7)
	await get_tree().create_timer(0.9).timeout
	sheet("Zombie Squad", "Squad lost", why + " Your coins are kept, so upgrade and try again.",
		[["Coins earned", str(earned)], ["Level", str(lvl)]], "Try again", func() -> void: get_tree().reload_current_scene())
