## The street of Zombie Squad. Two different stretches of 40 m are built and joined into few meshes, then used in turns
## ahead of the squad, so a street of any length costs the same.
class_name SquadStreet
extends Node3D

const LEN := 40.0
const LIVE := 4
const HOUSE := 0.8
const W := "res://assets/models/world/"

var place := ""
var chunks: Array[Node3D] = []
var _coarse := {} # mesh -> the same with few triangles
var fires: Array[Vector3] = [] # burning barrels, in the space of their stretch
var fire_chunks: Array[int] = []
var rain: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _quads: SurfaceTool

static func make(g: GameBase, id: String, lvl: int) -> SquadStreet:
	var s := SquadStreet.new()
	s.place = id
	s._rng.seed = lvl * 31 + 7
	g.add_child(s)
	s._light(g)
	s._base()
	# each stretch is built twice from the same dice: as it is, and with coarse houses for when it is far away
	for v in 2:
		var c := Node3D.new()
		s.add_child(c)
		for far in [false, true]:
			s._rng.seed = lvl * 31 + 7 + v
			var part := Node3D.new()
			c.add_child(part)
			s._quads = null
			s._stretch(part, v, far)
			var old := part.get_children()
			Look.join(part, old)
			for n in old:
				if n is Node3D and not s._shows(n):
					n.free()
			if s._quads:
				s._glow_mesh(part)
		s.chunks.append(c)
	for v in LIVE - 2:
		var c: Node3D = s.chunks[v].duplicate()
		s.add_child(c)
		s.chunks.append(c)
	s.follow(0.0)
	return s

func _shows(n: Node) -> bool:
	if n is MeshInstance3D and n.visible:
		return true
	return n.get_children().any(func(k: Node) -> bool: return _shows(k))

## Puts the stretches where the camera looks. z: the squad.
func follow(z: float) -> void:
	var first := int(floorf((-z - 14.0) / LEN))
	for i in LIVE:
		var k := first + posmod(i - first, LIVE)
		chunks[i].position.z = -k * LEN
		var far := k * LEN + z > 14.0 # metres from the squad to where the stretch begins
		chunks[i].get_child(0).visible = not far
		chunks[i].get_child(1).visible = far
	if rain:
		rain.position.z = z + 9.0

## Places of the burning barrels that are near.
func burning(z: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for c in LIVE:
		for i in fires.size():
			if fire_chunks[i] == c % 2:
				var p := fires[i] + chunks[c].position
				if p.z < z + 8.0 and p.z > z - 45.0:
					out.append(p)
	return out

func _light(g: GameBase) -> void:
	var env := g.env
	var sun := g.sun
	env.fog_enabled = true
	env.fog_sky_affect = 0.25
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 30.0
	match place:
		"street": # blue dusk, warm lamps
			Look.hdri(env, "belfast_sunset_puresky", 0.55, true, 165.0)
			env.ambient_light_energy = 1.9
			sun.light_color = Color("#c3d2f5")
			sun.light_energy = 2.1
			sun.rotation_degrees = Vector3(-46, -26, 0)
			env.fog_light_color = Color("#4d5f82")
			env.fog_density = 0.013
		"bridge": # clear cold morning over the water
			Look.hdri(env, "kloofendal_48d_partly_cloudy_puresky", 0.95, true, 200.0)
			env.ambient_light_energy = 0.95
			sun.light_color = Color("#ffe2b8")
			sun.light_energy = 1.9
			sun.rotation_degrees = Vector3(-38, 38, 0)
			env.fog_light_color = Color("#a9c0d2")
			env.fog_density = 0.008
			env.fog_sky_affect = 0.1
		"works": # moonlight, and the fires are warm in it
			Look.hdri(env, "belfast_sunset_puresky", 0.42, true, 20.0)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("#7f86a0")
			env.ambient_light_energy = 0.62
			sun.light_color = Color("#d3cfe0")
			sun.light_energy = 1.45
			sun.rotation_degrees = Vector3(-40, 30, 0)
			env.fog_light_color = Color("#5a3327")
			env.fog_density = 0.016
			env.fog_sky_affect = 0.45
		"rain":
			Look.hdri(env, "belfast_sunset_puresky", 0.34, true, 80.0)
			env.ambient_light_energy = 2.5
			sun.light_color = Color("#a8c4e6")
			sun.light_energy = 1.5
			sun.rotation_degrees = Vector3(-60, -20, 0)
			env.fog_light_color = Color("#38475a")
			env.fog_density = 0.02
			env.fog_sky_affect = 0.7
			_rain()

func _rain() -> void:
	rain = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.62)
	mm.mesh = q
	mm.instance_count = 420
	for i in 420:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	rain.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/rain.gdshader")
	rain.material_override = m
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.custom_aabb = AABB(Vector3(-10, -1, -30), Vector3(20, 14, 34))
	add_child(rain)

func _road_mat() -> Material:
	match place:
		"rain": return Look.ground("asphalt_02", 3.0, {"tint": Color(0.52, 0.54, 0.58), "rough": 0.3})
		"works": return Look.ground("asphalt_04", 3.0, {"tint": Color(0.9, 0.86, 0.82)})
	return Look.ground("asphalt_02", 3.0)

## What lies under everything and runs along with no end.
func _base() -> void:
	if place == "bridge":
		var sea := _plane(Vector2(500, 900), Vector3(0, -11, -200), null)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#1d4a5c")
		m.roughness = 0.16
		m.metallic_specular = 0.6
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/water_normal.png")
		m.normal_scale = 0.7
		m.uv1_scale = Vector3(50, 90, 1)
		sea.material_override = m
		_plane(Vector2(10.4, 900), Vector3(0, 0, -400), _road_mat())
	else:
		_plane(Vector2(200, 900), Vector3(0, -0.3, -400), Look.ground("concrete_floor_02", 4.0, {"tint": Color(0.6, 0.6, 0.62)}))
		_plane(Vector2(8.4, 900), Vector3(0, 0, -400), _road_mat())

func _plane(size: Vector2, at: Vector3, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	n.mesh = p
	n.material_override = m
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _box(c: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> void:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	n.mesh = b
	n.material_override = m
	n.position = at
	n.rotation_degrees = rot
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(n)

func _put(c: Node3D, model: String, height: float, at: Vector3, turn := 0.0, far := false) -> void:
	var n := Look.real(model, height, turn)
	if far:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var own: Array = range(mi.mesh.get_surface_count()).map(func(i: int) -> Material: return mi.get_active_material(i))
			mi.mesh = _few(mi.mesh)
			for i in own.size():
				mi.set_surface_override_material(i, own[i])
	n.position = at
	c.add_child(n)

func _stretch(c: Node3D, v: int, far: bool) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#c9c6ba") if place != "works" else Color("#b8993f")
	paint.roughness = 0.8
	for side in [-1.0, 1.0]:
		_box(c, Vector3(0.13, 0.02, LEN), Vector3(side * 3.72, 0.004, -LEN / 2), paint, Vector3.ZERO, false)
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("#b9992f")
	yellow.roughness = 0.8
	for i in 8:
		_box(c, Vector3(0.14, 0.02, 2.0), Vector3(0, 0.003, -1.5 - i * 5.0), yellow, Vector3.ZERO, false)
	if place == "bridge":
		_bridge(c, v, far)
	else:
		_town(c, v, far)

func _town(c: Node3D, v: int, far: bool) -> void:
	var walk := Look.ground("concrete_pavement", 2.0, {"macro": 0.3, "rough": 0.45 if place == "rain" else 1.0, "tint": Color(0.7, 0.72, 0.76) if place == "rain" else Color.WHITE})
	var curb := Look.surface("concrete_floor_02", 1.5, {"tint": Color(1.1, 1.1, 1.1)})
	for side in [-1.0, 1.0]:
		_box(c, Vector3(3.0, 0.25, LEN), Vector3(side * 5.72, -0.1, -LEN / 2), walk, Vector3.ZERO, false)
		_box(c, Vector3(0.22, 0.3, LEN), Vector3(side * 4.25, -0.05, -LEN / 2), curb, Vector3.ZERO, false)
		# houses fill the 40 metres exactly: 7.2 + 4.8 * 2 + ... = 40.8 with a little overlap
		var kinds: Array = [["house_b", "house_a", "house_c", "house_b", "house_a", "house_c"], ["house_a", "house_b", "house_c", "house_a", "house_b", "house_a"]][v]
		if place == "works":
			kinds = ["house_c", "house_c", "house_c", "house_c", "house_c", "house_c", "house_c"]
		var total := 0.0
		for k in kinds:
			total += 7.2 if k == "house_b" else 4.8
		var z := 0.0
		for k in kinds:
			var w: float = (7.2 if k == "house_b" else 4.8) * LEN / total
			if place == "works" and _rng.randf() < 0.3:
				_yard(c, side, z - w / 2, w)
			else:
				_house(c, k, Vector3(side * 7.1, 0.02, z - w / 2), 90.0 if side < 0 else -90.0, LEN / total, far)
			z -= w
		for i in 3:
			var at := Vector3(side * 4.75, 0.02, -4.0 - i * 13.33 - (6.5 if side > 0 else 0.0))
			if place == "works" and i % 2 == 0:
				_fire_barrel(c, at + Vector3(side * 0.9, 0, 0), v, far)
			else:
				_lamp(c, at, side, far)
		for i in 4:
			var z2 := -2.0 - i * 10.0 - _rng.randf() * 4.0
			match _rng.randi() % 5:
				0:
					_put(c, "covered_car", 1.25, Vector3(side * 5.95, 0.05, z2 - 1.0), _rng.randf_range(-10, 10) + (0.0 if side > 0 else 180.0), far)
				1, 2:
					_put(c, "trash_can", 0.85, Vector3(side * 6.4, 0.02, z2), _rng.randf() * 360.0, far)
				3:
					_put(c, "hydrant", 0.8, Vector3(side * 4.75, 0.02, z2), 90.0 * side, far)
				4:
					if place == "works":
						_put(c, "Barrel_01", 1.0, Vector3(side * 6.2, 0.02, z2), _rng.randf() * 360.0, far)
					else:
						var t := (load(W + "planter_tree.glb") as PackedScene).instantiate() as Node3D
						Look.stylize(t)
						t.position = Vector3(side * 6.0, 0.02, z2)
						t.rotation_degrees.y = _rng.randf() * 360.0
						c.add_child(t)

## A gap between the halls of the steelworks: a wall of sheet iron, a silo and a chimney behind it.
func _yard(c: Node3D, side: float, z: float, w: float) -> void:
	var iron := Look.surface("corrugated_iron_02", 1.6, {"tint": Color(0.75, 0.6, 0.5)})
	_box(c, Vector3(0.12, 2.3, w), Vector3(side * 7.3, 1.15, z), iron)
	for s in [[1.7, 7.5, 10.4], [0.65, 17.0, 13.5]]:
		var n := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = s[0] * 0.9
		m.bottom_radius = s[0]
		m.height = s[1]
		m.radial_segments = 20
		n.mesh = m
		n.material_override = iron
		n.position = Vector3(side * s[2], s[1] / 2, z + (0.6 if s[1] < 10 else -1.0))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(n)

func _fire_barrel(c: Node3D, at: Vector3, v: int, far: bool) -> void:
	_put(c, "trash_can", 0.95, at, _rng.randf() * 360.0, far)
	if not far:
		fires.append(at + Vector3(0, 0.95, 0))
		fire_chunks.append(v)
	_glow_quad(Vector3(at.x, 0.06, at.z), Vector2(7.5, 7.5), Color(0.8, 0.3, 0.06), false)
	_glow_quad(at + Vector3(0, 1.3, 0), Vector2(3.4, 3.4), Color(0.9, 0.38, 0.1), true)

func _lamp(c: Node3D, at: Vector3, side: float, far: bool) -> void:
	_put(c, "street_lamp_01", 4.1, at, 0.0, far)
	_glow_quad(Vector3(at.x - side * 1.0, 0.045, at.z), Vector2(6.5, 6.5), Color(0.62, 0.36, 0.13), false)
	_glow_quad(at + Vector3(0, 3.75, 0), Vector2(2.6, 2.6), Color(1.0, 0.62, 0.28), true)

## Pools of light and halos of lamps: glowing quads, all of a stretch in one mesh.
func _glow_quad(at: Vector3, size: Vector2, col: Color, upright: bool) -> void:
	if _quads == null:
		_quads = SurfaceTool.new()
		_quads.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := Vector3(size.x / 2, 0, 0)
	var y := Vector3(0, size.y / 2, 0) if upright else Vector3(0, 0, -size.y / 2)
	for k in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
		_quads.set_color(col)
		_quads.set_uv(Vector2(0.5 + k[0] * 0.5, 0.5 - k[1] * 0.5))
		_quads.add_vertex(at + x * k[0] + y * k[1])

func _glow_mesh(c: Node3D) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _quads.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = glow_tex()
	m.disable_fog = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(n)

static var _glow: Texture2D

static func glow_tex() -> Texture2D:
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

func _bridge(c: Node3D, v: int, far: bool) -> void:
	var stone := Look.surface("concrete_floor_02", 1.8, {"tint": Color(1.05, 1.03, 1.0)})
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#8c3a24")
	steel.roughness = 0.6
	steel.metallic = 0.2
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color("#7e8a91")
	rail.roughness = 0.45
	rail.metallic = 0.5
	for side in [-1.0, 1.0]:
		_box(c, Vector3(0.45, 0.85, LEN), Vector3(side * 4.55, 0.3, -LEN / 2), stone)
		_box(c, Vector3(0.1, 0.1, LEN), Vector3(side * 4.55, 1.2, -LEN / 2), rail)
		for i in 20:
			_box(c, Vector3(0.08, 0.5, 0.08), Vector3(side * 4.55, 0.95, -1.0 - i * 2.0), rail, Vector3.ZERO, false)
		# the truss beside the road
		_box(c, Vector3(0.4, 0.5, LEN), Vector3(side * 6.2, 5.6, -LEN / 2), steel, Vector3.ZERO, false)
		_box(c, Vector3(0.4, 0.5, LEN), Vector3(side * 6.2, -0.4, -LEN / 2), steel, Vector3.ZERO, false)
		_box(c, Vector3(1.6, 0.14, LEN), Vector3(side * 5.5, -0.1, -LEN / 2), stone, Vector3.ZERO, false)
		for i in 5:
			var z := -i * 8.0 - 4.0
			_box(c, Vector3(0.34, 6.0, 0.34), Vector3(side * 6.2, 2.6, z - 4.0), steel)
			_box(c, Vector3(0.2, 9.8, 0.2), Vector3(side * 6.2, 2.6, z), steel, Vector3(53.0 if (i + v) % 2 == 0 else -53.0, 0, 0))
		for i in 2:
			_put(c, ["covered_car", "Barrel_01"][(i + v) % 2], [1.25, 1.0][(i + v) % 2], Vector3(side * 4.0, 0.02, -9.0 - i * 21.0 - (7.0 if side > 0 else 0.0)) if (i + v) % 2 else Vector3(side * 5.75, 0.0, -12.0 - i * 19.0), _rng.randf() * 360.0 if (i + v) % 2 else 0.0, far)
	# a tower on each stretch; whatever crosses the road has to be higher than the camera, or it hides the squad
	for y in [12.5, 16.5]:
		_box(c, Vector3(14.0, 0.9, 0.8), Vector3(0, y, -20.0), steel, Vector3.ZERO, false)
	for side in [-1.0, 1.0]:
		_box(c, Vector3(0.9, 30.0, 0.9), Vector3(side * 6.9, 3.0, -20.0), steel)
		_box(c, Vector3(0.22, 0.22, 24.6), Vector3(side * 6.9, 11.8, -10.0), steel, Vector3(-35.5, 0, 0), false)
		_box(c, Vector3(0.22, 0.22, 24.6), Vector3(side * 6.9, 11.8, -30.0), steel, Vector3(35.5, 0, 0), false)

## A real facade (Poly Haven modular buildings), painted in one of a few town colours, some windows lit.
func _house(c: Node3D, kind: String, at: Vector3, ry: float, wide: float, far: bool) -> void:
	var h: Node3D = (load("res://assets/models/real/%s.glb" % kind) as PackedScene).instantiate()
	h.position = at
	h.rotation_degrees.y = ry
	h.scale = Vector3(HOUSE * wide, HOUSE, HOUSE)
	c.add_child(h)
	var paint := _rng.randi() % 4
	var lit := _rng.randf() < (0.45 if place != "works" else 0.3)
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			var key := "%s|%s|%s" % [kind, src.resource_name, lit if src.resource_name.contains("glass") else paint]
			if not _mats.has(key):
				var k := src.duplicate() as BaseMaterial3D
				if src.resource_name.contains("glass"):
					k.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					k.albedo_color = Color(0.05, 0.06, 0.08)
					k.albedo_texture = null
					k.roughness = 0.08
					k.metallic = 0.0
					if lit:
						k.emission_enabled = true
						k.emission = Color("#ffb765")
						k.emission_energy_multiplier = 0.85
				elif src.resource_name.contains("plaster"):
					k.albedo_color = [Color(1.0, 0.98, 0.95), Color(0.72, 0.95, 1.2), Color(0.95, 1.25, 1.25), Color(0.8, 1.05, 0.95)][paint]
				elif src.resource_name.contains("brick"):
					k.albedo_color = [Color(1, 1, 1), Color(0.75, 0.72, 0.75), Color(1.1, 0.95, 0.85), Color(0.85, 0.85, 0.9)][paint]
				_mats[key] = k
			m.set_surface_override_material(i, _mats[key])
		if far:
			var mats := range(m.mesh.get_surface_count()).map(func(i: int) -> Material: return m.get_surface_override_material(i))
			m.mesh = _few(m.mesh)
			for i in mats.size():
				m.set_surface_override_material(i, mats[i])

## The coarsest of the levels of detail that Godot made when it imported the model, as a mesh of its own.
func _few(mesh: Mesh) -> Mesh:
	if _coarse.has(mesh):
		return _coarse[mesh]
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var lods: Array = RenderingServer.mesh_get_surface(mesh.get_rid(), i).get("lods", [])
		if not lods.is_empty():
			var raw: PackedByteArray = lods[mini(1, lods.size() - 1)].index_data
			var idx := PackedInt32Array()
			if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 65536:
				idx.resize(raw.size() / 2)
				for k in idx.size():
					idx[k] = raw.decode_u16(k * 2)
			else:
				idx = raw.to_int32_array()
			a[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_coarse[mesh] = out
	return out
