## Zombie Squad: the "Last War" ad game, for real. Lead a squad up a ruined city street. Soldiers fire
## on their own; shoot gates to make them better, crack weapon crates, blow up barrels in the middle
## of a horde, and stop the boss. Coins buy upgrades between runs.
extends GameBase

const SAVE := "user://squad.json"
const MAXN := 150
const HALF := 3.0
const GAP := 14.0
const BULLET_SPEED := 34.0
const PERSON := 0.8        # how big people are next to the street
const BOSS := 2.9
const ZOMBIES := ["zombie_a", "zombie_b", "zombie_c"]
const CAM := Vector3(0, 6.9, 7.4)
const CAM_AHEAD := 7.6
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
var squad_crowd: Crowd
var zombie_crowds: Array[Crowd] = []
var boss_crowd: Crowd
var blobs: MultiMesh
var dying := []
var flashes := []
var flash_mm: MultiMesh
var bullets := []
var bullet_mm: MultiMeshInstance3D
var bullet_mat: StandardMaterial3D
var gates := []
var walls := []
var barrels := []
var crates := []
var hordes := []
var boss = null
var boss_body: Node3D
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
	setup(Color("#2b3b4f"), CAM, Vector3(0, 0, -CAM_AHEAD), 50.0)
	Look.sky(env, Color("#24324a"), Color("#f2a66b"), Color("#3a4a5e"))
	env.fog_enabled = true
	env.fog_light_color = Color("#c79a86") if Look.realistic else Color("#8fa6b8")
	env.fog_density = 0.011 if Look.realistic else 0.018
	env.fog_sky_affect = 0.0
	sun.light_color = Color("#ffd9b3")
	sun.light_energy = 0.95
	sun.rotation_degrees = Vector3(-48, 28, 0)
	if Look.realistic:
		# blue dusk: the last light comes from the sky, the lamps and windows do the warm part
		Look.hdri(env, "belfast_sunset_puresky", 0.5, true, 165.0)
		env.ambient_light_energy = 1.7
		sun.light_color = Color("#b9cdf2")
		sun.light_energy = 1.95
		sun.rotation_degrees = Vector3(-46, -26, 0)
		sun.shadow_blur = 1.8
		sun.directional_shadow_max_distance = 42.0
		env.fog_light_color = Color("#46587a")
		env.fog_density = 0.012
		env.fog_sky_affect = 0.25
	hud_chip("Level", str(lvl), 110)
	coin_lbl = hud_chip("Coins", str(coins), 130)
	_build_city()
	Look.join(self, find_children("*", "Node3D", false, false))
	_build_course()
	squad_crowd = Crowd.make(self, "soldier", MAXN, Color(1.25, 1.25, 1.2))
	for z in ZOMBIES:
		zombie_crowds.append(Crowd.make(self, z, 60, Color(1.3, 1.3, 1.3)))
	boss_crowd = Crowd.make(self, "zombie_boss", 1, Color(1.08, 1.02, 0.92))
	_build_blobs()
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
	for side in [-1.0, 1.0]:
		var zz := 12.0
		var k := rng.randi() % 3
		while zz > -end_z - 36.0:
			var kind: String = ["house_a", "house_c", "house_b"][k % 3]
			var w: float = (9.0 if kind == "house_b" else 6.0) * HOUSE
			_house(kind, Vector3(side * 7.1, 0.02, zz - w / 2.0), 90.0 if side < 0 else -90.0, rng)
			zz -= w
			k += 1 if rng.randf() < 0.8 else 2
	# the street ends at a crossing with a row of houses, not in the void
	var ex := -20.0
	while ex < 20.0:
		_house(["house_b", "house_a"][int(absf(ex)) % 2], Vector3(ex, 0.02, -end_z - 38.0), 0.0, rng)
		ex += 7.2 if int(absf(ex)) % 2 == 0 else 4.8
	for i in int(end_z / 8.0) + 3:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pz := 3.0 - i * 8.0
		if i % 2 == 0 or i % 3 == 0:
			_lamp(Vector3(side * 4.75, 0.02, pz), side)
		match i % 5:
			1:
				# abandoned cars under tarpaulins
				var cc := Look.real("covered_car", 1.25, rng.randf_range(-10, 10) + (0.0 if side > 0 else 180.0))
				cc.position = Vector3(side * 5.9, 0.05, pz - 3.6)
				add_child(cc)
			2, 4:
				var tc := Look.real("trash_can", 0.85, rng.randf() * 360.0)
				tc.position = Vector3(side * 6.4, 0.02, pz - 2.0 - rng.randf() * 3.0)
				add_child(tc)
			3:
				var hy := Look.real("hydrant", 0.8, 90.0 * side)
				hy.position = Vector3(side * 4.75, 0.02, pz - 4.0)
				add_child(hy)
			0:
				inst(W + "planter_tree.glb", Vector3(side * 6.0, 0, pz - 4.0), 1.0, rng.randf() * 360.0)

const HOUSE := 0.8
var _house_mats := {}

## A real facade (Poly Haven modular buildings), painted in one of a few town colours, some windows lit.
func _house(kind: String, at: Vector3, ry: float, rng: RandomNumberGenerator) -> void:
	var h: Node3D = (load("res://assets/models/real/%s.glb" % kind) as PackedScene).instantiate()
	h.position = at
	h.rotation_degrees.y = ry
	h.scale = Vector3.ONE * HOUSE
	add_child(h)
	var paint := rng.randi() % 4
	var lit := rng.randf() < 0.45
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			var key := "%s|%s|%d|%s" % [kind, src.resource_name, paint, lit]
			if not _house_mats.has(key):
				var c := src.duplicate() as BaseMaterial3D
				if src.resource_name.contains("glass"):
					c.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					c.albedo_color = Color(0.05, 0.06, 0.08)
					c.albedo_texture = null
					c.roughness = 0.08
					c.metallic = 0.0
					if lit:
						c.emission_enabled = true
						c.emission = Color("#ffb765")
						c.emission_energy_multiplier = 0.85
				elif src.resource_name.contains("plaster"):
					c.albedo_color = [Color(1.0, 0.98, 0.95), Color(0.72, 0.95, 1.2), Color(0.95, 1.25, 1.25), Color(0.8, 1.05, 0.95)][paint]
				elif src.resource_name.contains("brick"):
					c.albedo_color = [Color(1, 1, 1), Color(0.75, 0.72, 0.75), Color(1.1, 0.95, 0.85), Color(0.85, 0.85, 0.9)][paint]
				_house_mats[key] = c
			m.set_surface_override_material(i, _house_mats[key])

static var _glow: Texture2D

static func _glow_tex() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1), Color(0.36, 0.36, 0.36), Color(0, 0, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_glow = t
	return _glow

## Street lamp with a warm pool of light on the ground. The pool is a glowing decal, not a real light:
## it costs one quad instead of another pass over the whole street.
func _lamp(at: Vector3, side: float) -> void:
	inst(W + "lamp.glb", at, 1.15, 0.0)
	for spec in [[Vector3(at.x - side * 1.0, 0.045, at.z), Vector2(6.5, 6.5), Color(0.62, 0.36, 0.13), false], [at + Vector3(0, 3.75, 0), Vector2(2.6, 2.6), Color(1.0, 0.62, 0.28), true]]:
		var q := MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = _glow_tex()
		m.albedo_color = spec[2]
		m.disable_fog = true
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		if spec[3]:
			var qm := QuadMesh.new()
			qm.size = spec[1]
			q.mesh = qm
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		else:
			var pm := PlaneMesh.new()
			pm.size = spec[1]
			q.mesh = pm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = spec[0]
		add_child(q)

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

## Soft contact shadows for everybody in one draw call.
func _build_blobs() -> void:
	var q := Look.contact_shadow(self, Vector2(1.0, 1.0), 0.6, 0.0)
	blobs = MultiMesh.new()
	blobs.transform_format = MultiMesh.TRANSFORM_3D
	blobs.mesh = q.mesh
	blobs.instance_count = 360
	blobs.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = blobs
	n.material_override = q.material_override
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-20, -2, -600), Vector3(40, 12, 640))
	add_child(n)
	q.queue_free()
	# muzzle flashes, also one draw call
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	flash_mm = MultiMesh.new()
	flash_mm.transform_format = MultiMesh.TRANSFORM_3D
	flash_mm.mesh = qm
	flash_mm.instance_count = 40
	flash_mm.visible_instance_count = 0
	var f := MultiMeshInstance3D.new()
	f.multimesh = flash_mm
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_texture = _glow_tex()
	fm.albedo_color = Color(1.0, 0.8, 0.4)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	f.material_override = fm
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.custom_aabb = n.custom_aabb
	add_child(f)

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
	var w := Node3D.new()
	w.position = Vector3(x, 0, z)
	add_child(w)
	for i in 2:
		var b := Look.real("barrier", 1.05, 0.0)
		b.position = Vector3(-0.78 + i * 1.56, 0, 0)
		w.add_child(b)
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
	var c := Look.real("mil_crate", 0.75)
	c.position = Vector3(x, 0, z)
	add_child(c)
	Look.contact_shadow(c, Vector2(2.6, 1.6), 0.6)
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
		var node := Node3D.new()
		node.position = Vector3(zx, 0, zz)
		add_child(node)
		hordes.append({"node": node, "x": zx, "z": zz, "hp": hp, "ph": rng.randf(), "flash": 0.0,
			"kind": rng.randi() % ZOMBIES.size(), "size": rng.randf_range(0.92, 1.1)})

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
	var r := 0.40 * sqrt(float(i))
	var a := i * 2.39996
	return Vector3(cos(a) * r, 0, sin(a) * r * 0.8)

func _radius() -> float:
	return 0.38 * sqrt(float(maxi(n, 1))) + 0.25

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
				boss = Node3D.new()
				boss.position = Vector3(0, 0, -end_z - 6.0)
				boss.scale = Vector3.ONE * BOSS
				add_child(boss)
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
	count_lbl.position = Vector3(cx, 2.05 + _radius() * 0.3, cz)
	cam_look = Vector3(cx * 0.4, 0, cz - CAM_AHEAD)
	cam_base = Vector3(cx * 0.4, CAM.y, cz + CAM.z)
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
		bullets.append({"p": p + Vector3(0.05, 1.08, -0.75), "vx": randf_range(-spread, spread) * BULLET_SPEED, "d": dmg * maxf(1.0, n) / shooters})
		if k < 6:
			flashes.append([p + Vector3(0.05, 1.1, -0.95), 0.055])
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
			boss.scale = Vector3.ONE * BOSS * 1.03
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
	dying.append(zb)
	var node: Node3D = zb.node
	burst(node.position + Vector3(0, 0.7, 0), Color("#6b1a14"), 7, 4.0, 0.1)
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
		zb.ph += dt * (0.62 if d < 20.0 else 0.25)
		var node: Node3D = zb.node
		node.position = Vector3(zb.x, 0, zb.z)
		zb.flash = maxf(0.0, zb.flash - dt)
		node.scale = Vector3.ONE * (1.1 if zb.flash > 0.0 else 1.0)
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
	boss.scale = boss.scale.lerp(Vector3.ONE * BOSS, minf(1.0, dt * 12.0))
	if boss.position.z > cz - _radius() - 0.6:
		_lose("The boss broke through.")

func _draw_squad(dt: float) -> void:
	for i in pos.size():
		pos[i] = pos[i].lerp(Vector3(cx, 0, cz) + _slot(i), minf(1.0, dt * 8.0))
	var moving := state == "run"
	var list := []
	var feet := []
	for i in pos.size():
		# everyone runs in their own step; standing soldiers keep the frame with both feet down
		var ph := t * 1.5 + i * 0.37 if moving else 0.02
		list.append([Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * PERSON), pos[i]), ph])
		feet.append([pos[i], 0.8])
	squad_crowd.draw(list)
	var by_kind := []
	for k in ZOMBIES.size():
		by_kind.append([])
	for zb in hordes:
		var d: float = cz - zb.z
		if d > 60.0:
			continue
		by_kind[zb.kind].append([zb.node.transform.scaled_local(Vector3.ONE * PERSON * zb.size), zb.ph])
		feet.append([zb.node.position, 0.95])
	var still := []
	for zb in dying:
		if is_instance_valid(zb.node):
			by_kind[zb.kind].append([zb.node.transform.scaled_local(Vector3.ONE * PERSON * zb.size), zb.ph])
			still.append(zb)
	dying = still
	for k in ZOMBIES.size():
		zombie_crowds[k].draw(by_kind[k])
	var body: Node3D = boss if boss else boss_body
	boss_crowd.draw([[body.transform, t * 0.42 if boss else 0.3]] if body else [])
	if body:
		feet.append([body.position, 3.0])
	var lit := []
	for f in flashes:
		f[1] -= dt
		if f[1] > 0.0:
			lit.append(f)
	flashes = lit
	flash_mm.visible_instance_count = mini(lit.size(), flash_mm.instance_count)
	for i in flash_mm.visible_instance_count:
		flash_mm.set_instance_transform(i, Transform3D(Basis(), lit[i][0]))
	blobs.visible_instance_count = mini(feet.size(), blobs.instance_count)
	for i in blobs.visible_instance_count:
		blobs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(feet[i][1], 1, feet[i][1])), Vector3(feet[i][0].x, 0.05, feet[i][0].z)))

func _win() -> void:
	if state == "won":
		return
	state = "won"
	Sfx.play("win")
	burst(boss.position + Vector3(0, 2, 0), Color("#6b1a14"), 30, 8.0, 0.26)
	boss_body = boss
	boss = null
	var fall := create_tween()
	fall.tween_property(boss_body, "rotation:x", -PI / 2.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(shake.bind(0.6))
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
