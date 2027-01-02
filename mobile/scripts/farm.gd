## Farm Rush (mobile). Walk with a floating joystick, goods stack on your back at the fields or
## machines, customers buy at the counter, grab the cash and spend it on pads.
## Every level has three goals (scripts/farm_life.gd). The clock decides the stars, and when it runs out the level starts over.
extends Node3D

const FONT := preload("res://assets/fonts/Rubik-ExtraBold.ttf")
const FONT_REG := preload("res://assets/fonts/Rubik-SemiBold.ttf")
# interface palette
const INK := UI.INK
const TEXT := UI.TEXT
const MUTED := UI.MUTED
const SURFACE := UI.SURFACE
const SURFACE_SOLID := UI.SHEET
const GREEN := UI.GREEN
const GOLD := UI.GOLD
const RED := UI.RED
const W := "res://assets/models/world/"
const TABLE := Vector2(2.2, 4.0)
const TABLE2 := Vector2(5.05, 4.0)
const DROP := Vector2(2.2, 2.3)
const DROP2 := Vector2(5.05, 2.3)
const MONEY := Vector2(-0.6, 2.6)
const CAM_OFF := Vector3(4.55, 14.8, 9.93)
const CAM_VIEW := Vector2(4.2, 4.6) # half of what the view shows of the ground at zoom 1 (x, z)
const CAM_LEAN := Vector2(1.7, 1.9)
const CAM_YAW := 0.4296 # atan2(CAM_OFF.x, CAM_OFF.z)
const FWD := Vector2(-0.416, -0.909) # camera forward on the ground (x, z)
const SAVE_PATH := "user://farm_save.json"
const PROG_PATH := "user://progress.json"
const MAX_ITEMS := 160
const BILL_MAX := 120
const GRACE := 5 # the first customers of a level wait as long as it takes

# ---------------------------------------------------------------- level
var lvl := 1
var theme: Dictionary
var cost_mul := 1.0
var pay_mul := 1.0
var PAR := 300.0  # three stars up to here
var TIME := 450.0 # the level is lost after this
var GOAL := 90
var kinds: Array = []
var tiles: Array = []
var reps: Array = []
var R := {}
var bought := {}
var cash := 0.0
var earned := 0.0
var served := 0
var t_left := 0.0
var state := "loading"
var finished := false
var work: Node # fishing, felling and the machines that need raw goods
var give_raw_t := 0.0
var seen: Array = [] # ids of the businesses already played
var came_from: Array = [] # the same list before the next one was added
var life: Node # goals, orders, workshop, events and lasting upgrades

# ---------------------------------------------------------------- world
var cam: Camera3D
var cam_t := Vector3(0, 0, -1)
var sun: DirectionalLight3D
var player: Dictionary
var helpers: Array = []
var crew: Node # cashiers, the order helper and the workshop helper
var customers: Array = []
var items: Array = []
var table_stack: Array = []
var prods: Array = []
var bills_fly: Array = []
var pile_amount := 0
var table2_node: Node3D = null
var shop_node: Node3D = null
var ads_nodes: Array = []
var decor_crates: Array = []
var chars: Array = []
var shop_props: Array = []
var item_mm: Array = [] # per kind: Array of MultiMeshInstance3D (one per mesh part)
var bill_mm: Array = []
var time := 0.0
var spawn_t := 1.0
var pick_t := 0.0
var drop_t := 0.0
var pay_t := 0.0
var collect_t := 0.0
var save_t := 3.0
var pad_on = null
var pad_dwell := 0.0
var trauma := 0.0
var shake_t := 0.0
var last_buzz := 0
var STEP := 0.32
var heights: Array[float] = [] # of one unit of each kind of goods
# expanding map
var zone_open := {"core": true}
var zone_nodes := {}
var fence_nodes := {}
var fence_joined: Array[MeshInstance3D] = [] # all fences drawn as one, while none of them is moving
var fence_round := 0
var zoom := 1.17
var focus := Vector3.ZERO
var focus_t := 0.0
var arrow: Node3D
var critters: Array = []
var dust: CPUParticles3D

# ---------------------------------------------------------------- ui
var ui: CanvasLayer
var cash_lbl: Label
var clock_lbl: Label
var clock_panel: PanelContainer
var clock_stars: Array = []
var stars_shown := 4
var hint_lbl: Label
var joy_base: Panel
var joy_knob: Panel
var max_lbl: Control
var full_lbl: Control
var card: PanelContainer
var joy_on := false
var joy_id := 0 # any number: Safari on iPhone also hands out negative touch ids
const JOY_R := 64.0
const JOY_DEAD := 0.12
var joy_origin := Vector2.ZERO
var joy := Vector2.ZERO

func _ready() -> void:
	get_tree().quit_on_go_back = false
	randomize()
	var prog := _load_json(PROG_PATH)
	lvl = int(prog.get("lvl", 1))
	var pick := FarmData.pick_theme(prog, _load_json(SAVE_PATH))
	theme = pick[0]
	seen = pick[1]
	cost_mul = FarmData.cost_for(lvl)
	pay_mul = FarmData.pay_for(lvl)
	PAR = FarmData.time_for(lvl) * (1.2 if theme.has("work_goal") else 1.0)     # working and processing take longer
	GOAL = FarmData.goal_for(lvl)
	life = preload("res://scripts/farm_life.gd").new()
	life.g = self
	add_child(life)
	life.load_progress(prog)
	TIME = PAR * (FarmData.LIMIT + FarmData.MERCY * life.tries)
	life.setup()
	_setup_economy()
	work = preload("res://scripts/farm_work.gd").new()
	work.g = self
	add_child(work)
	work.setup()
	crew = preload("res://scripts/farm_crew.gd").new()
	crew.g = self
	add_child(crew)
	if life.rule("staff"):
		R.hire.max = 2
	_restore()
	_build_env()
	_build_ground()
	_build_world()
	life.build()
	work.build()
	_build_ui()
	player = _make_char(theme.player, 1.0, theme.get("player_skin", ""), theme.get("player_hat", ""))
	work.equip_player()
	player.x = 1.6
	player.z = 1.0
	_make_dust()
	for id in bought.keys():
		if FarmData.ZONES.has(id):
			_open_zone(id, false)
		else:
			_apply_unlock(id, false)
	zoom = _zoom_goal()
	_spawn_critters("core", 4)
	for i in R.hire.lv:
		_add_helper(i)
	_rep_visual("shop")
	_rep_visual("ads")
	state = "ready"
	_update_goal()
	_show_card("ready")
	_camera(0.0)
	Look.warm_up(self, cam_t + Vector3(0, -0.6, 0), [Look.confetti_mat()] + life.later_materials())

# ================================================================ economy
func _setup_economy() -> void:
	var pr: Array = theme.products
	for i in pr.size():
		var k: Dictionary = pr[i].duplicate(true)
		k.price = int(round(k.price * pay_mul))
		var pile: Vector2 = FarmData.PILES[i]
		k.x = pile.x
		k.z = pile.y
		k.px = pile.x
		k.pz = pile.y - (2.9 if k.has("crop") or k.has("work") else 1.8)
		k.zone = FarmData.PROD_ZONE[i]
		kinds.append(k)
	for d in FarmData.tree_defs():
		var t: Dictionary = d.duplicate(true)
		t.cost = int(round(d.cost * cost_mul))
		t.slot = -1
		t.rep = false
		t.kind = d.get("kind", "tree")
		t.size = 1.0
		if t.kind == "zone":
			t.label = theme.zones[t.id].name
			t.x = FarmData.PADS[t.id].x
			t.z = FarmData.PADS[t.id].y
			t.size = 1.2
		else:
			t.x = 0.0
			t.z = 0.0
		tiles.append(t)
	var rp: Dictionary = FarmData.PADS
	reps = [
		{"id": "hire", "rep": true, "name": "Helper", "max": 6, "base": 60.0, "x": rp.hire.x, "z": rp.hire.y, "kind": "hire"},
		{"id": "shop", "rep": true, "name": "Shop", "max": 10, "base": 50.0, "x": rp.shop.x, "z": rp.shop.y, "kind": "shop"},
		{"id": "ads", "rep": true, "name": "Customers", "max": 10, "base": 45.0, "x": rp.ads.x, "z": rp.ads.y, "kind": "shop"},
	]
	for ki in kinds.size():
		var k: Dictionary = kinds[ki]
		reps.append({"id": "p%d" % ki, "ki": ki, "rep": true, "name": k.label, "max": 10, "base": 30.0 + ki * 25.0, "x": k.x + 2.0, "z": k.z, "kind": "prod"})
	for r in reps:
		r.lv = 0
		r.size = 1.0
		r.need = FarmData.REP_NEED.get(r.id, 0)
		R[r.id] = r

## Purchases made so far: pads appear one after another as this grows.
func nbuy() -> int:
	var n := bought.size()
	for r in reps:
		n += r.lv
	return n

func has(id: String) -> bool:
	return bought.has(id)

func lv(id: String) -> int:
	return R[id].lv

func rep_cost(r: Dictionary) -> int:
	return int(round(r.base * cost_mul * pow(1.65, r.lv)))

func rep_label(r: Dictionary) -> String:
	if r.id == "hire":
		return "Hire helper"
	return "%s Lv %d" % [r.name, r.lv + (2 if r.has("ki") else 1)]

func cap() -> int:
	return (10 if has("bag") else 5) + life.perk("basket")

func run_speed() -> float:
	return (5.6 if has("boots") else 4.3) * (1.0 + 0.05 * life.perk("shoes"))

func price_of(ki: int) -> int:
	return int(round(kinds[ki].price * (1.0 + 0.25 * lv("shop")) * (1.0 + 0.06 * life.perk("fame")) * (1.0 + FarmData.RANK_PAY * life.rank(theme.id)) * (1.5 if life.rush() else 1.0)
		* (1.2 if life.rule("slow") else (0.85 if life.rule("cheap") else 1.0))))

func lanes() -> int:
	return 2 if has("stall") else 1

func table_cap() -> int:
	return 48 if has("stall") else 24

func prod_on(ki: int) -> bool:
	return zone_open.has(kinds[ki].zone)

func grow_time(ki: int) -> float:
	return kinds[ki].grow * pow(0.8, lv("p%d" % ki)) * pow(0.93, life.perk("water")) * (1.25 if life.rule("slow") else 1.0)

func helper_speed() -> float:
	return 3.4 * (1.0 + 0.1 * life.perk("crew"))

func pile_cap(ki: int) -> int:
	return 10 + lv("p%d" % ki) * 2

# ================================================================ save
func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _save_json(path: String, d) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func _restore() -> void:
	var s := _load_json(SAVE_PATH)
	var ok: bool = s.get("lvl", -1) == lvl and s.get("theme", "") == theme.id and int(s.get("ver", 0)) == 2
	t_left = TIME
	for t in tiles:
		t.left = t.cost
	for r in reps:
		r.cost = rep_cost(r)
		r.left = r.cost
	if not ok:
		cash = round(25.0 * cost_mul * life.perk("savings"))
		return
	life.restore(s.get("life", {}))
	work.restore(s.get("raw", {}))
	cash = float(s.get("cash", 0))
	earned = float(s.get("earned", 0))
	served = int(s.get("served", 0))
	if s.has("t_left"):
		t_left = float(s.t_left)
		if not s.has("limit"):     # saved when the clock showed the three star time and a level could not be lost
			t_left = maxf(t_left + TIME - PAR, 90.0)
	for id in s.get("bought", []):
		bought[id] = true
	var partial: Dictionary = s.get("partial", {})
	for t in tiles:
		if partial.has(t.id):
			t.left = minf(float(partial[t.id]), t.cost)
	var rl: Dictionary = s.get("rep", {})
	var rleft: Dictionary = s.get("rep_left", {})
	for r in reps:
		r.lv = int(rl.get(r.id, 0))
		r.cost = rep_cost(r)
		r.left = minf(float(rleft.get(r.id, r.cost)), r.cost) if float(rleft.get(r.id, 0)) > 0 else float(r.cost)

func _persist() -> void:
	if finished or state == "end":
		return
	var partial := {}
	for t in tiles:
		if not has(t.id) and t.left < t.cost:
			partial[t.id] = t.left
	var rl := {}
	var rleft := {}
	for r in reps:
		rl[r.id] = r.lv
		rleft[r.id] = r.left if r.left < r.cost else 0
	_save_json(SAVE_PATH, {"ver": 2, "lvl": lvl, "theme": theme.id, "cash": cash, "earned": earned, "served": served, "t_left": t_left, "limit": true,
		"bought": bought.keys(), "partial": partial, "rep": rl, "rep_left": rleft, "life": life.save_state(), "raw": work.save_state()})

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and joy_base:
		_release_joy()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_persist()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		UI.leave(self)

func leaving() -> void:
	_persist()

# ================================================================ scene helpers
func _inst(path: String, pos: Vector3, s := 1.0, ry_deg := 0.0) -> Node3D:
	var n: Node3D = Look.real_for(path)
	var swapped := n != null
	if not swapped:
		n = (load(path) as PackedScene).instantiate()
	n.position = pos
	n.scale = Vector3.ONE * s
	n.rotation_degrees.y = ry_deg
	if path.ends_with("windmill.glb") and Look.realistic:
		mill_wheel = (load(W + "windmill_wheel.glb") as PackedScene).instantiate()
		mill_wheel.position = Vector3(0, 5.12, 0.36)
		n.add_child(mill_wheel)
	if path.ends_with("tower_mill.glb"):
		mill_wheel = (load(W + "mill_sails.glb") as PackedScene).instantiate()
		mill_wheel.position = Vector3(0, 5.25, 1.62)
		n.add_child(mill_wheel)
	add_child(n)
	if not swapped:
		Look.stylize(n, {"band_lo": -0.25})
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return n

## Mesh parts of a model as [mesh, transform relative to the model root].
func _mesh_parts(path: String) -> Array:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	var out := []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != n and p != null:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		out.append([(m as MeshInstance3D).mesh, t])
	n.free()
	return out

func _parts_aabb(parts: Array) -> AABB:
	var a := AABB()
	var first := true
	for p in parts:
		var b: AABB = p[1] * (p[0] as Mesh).get_aabb()
		if first:
			a = b
			first = false
		else:
			a = a.merge(b)
	return a

func _mm_for(parts: Array, count: int) -> Array:
	var out := []
	for p in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = p[0]
		mm.instance_count = count
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_meta("local", p[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		Look.stylize(mi, {"band_lo": -0.25})
		out.append(mi)
	return out

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _noise_tex(c0: Color, c1: Color, freq := 0.05, size := 256) -> NoiseTexture2D:
	var nt := NoiseTexture2D.new()
	nt.width = size
	nt.height = size
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = freq
	nt.noise = fn
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, c1)
	nt.color_ramp = g
	return nt

func _checker_tex(a: Color, b: Color, n := 4, grout := 0) -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGB8)
	var cell := s / n
	for y in s:
		for x in s:
			var c := a if ((x / cell) + (y / cell)) % 2 == 0 else b
			if grout > 0 and (x % cell < grout or y % cell < grout):
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

# ================================================================ environment
func _build_env() -> void:
	Look.ambient = Color("#c9c2ff")
	Look.shade = Color("#5a5fa8")
	Look.cache.clear()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = theme.sky.darkened(0.25)
	sky_mat.sky_horizon_color = theme.sky.lightened(0.2)
	sky_mat.ground_horizon_color = theme.sky.lightened(0.2)
	sky_mat.ground_bottom_color = theme.grass[0]
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.3
	env.ambient_light_color = Color("#d8c8ff")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.78
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.17
	env.adjustment_contrast = 1.12
	env.adjustment_brightness = 0.9
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 38, 0)
	sun.light_color = Color("#ffe2b8")
	sun.light_energy = 1.25
	sun.shadow_blur = 1.2
	sun.shadow_opacity = 0.85
	if Look.realistic:
		# a real afternoon sky lights the yard; no extra saturation, the photos carry the colour
		Look.hdri(env, "kloofendal_48d_partly_cloudy_puresky", 0.8)
		env.adjustment_saturation = 1.08
		env.adjustment_contrast = 1.06
		env.adjustment_brightness = 1.0
		env.glow_bloom = 0.0
		sun.rotation_degrees = Vector3(-44, 48, 0)
		sun.light_color = Color("#ffe6c0")
		sun.light_energy = 2.9
		sun.shadow_blur = 1.6
		sun.shadow_opacity = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL # one shadow map, not four
	sun.directional_shadow_max_distance = 36.0
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.current = true
	add_child(cam)
	# soft vignette between the 3D view and the HUD
	var vl := CanvasLayer.new()
	vl.layer = 0
	add_child(vl)
	var vr := ColorRect.new()
	vr.set_anchors_preset(Control.PRESET_FULL_RECT)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.75);\n\tCOLOR = vec4(0.06, 0.03, 0.12, smoothstep(0.25, 0.62, length(d)) * 0.3);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vr.material = vm
	vl.add_child(vr)

## World-space material so textures line up across the separate zone floors.
func _world_mat(tex: Texture2D, repeat_m: float, rough := 0.95) -> StandardMaterial3D:
	var m := _mat(Color.WHITE, rough)
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / repeat_m
	return m

func _yard_mat(zone_id := "core") -> Material:
	if Look.realistic:
		match theme.yard:
			"deck":
				return Look.ground("old_planks_02", 2.9, {"tint": Color(1.28, 1.2, 1.1) if zone_id == "core" else Color(1.12, 1.08, 1.04), "macro": 0.3, "normal": 1.6})
			"dirt":
				return Look.ground("brown_mud_dry", 3.0, {"tint": theme.get("yard_tint", Color(1.05, 1.0, 0.95))})
			"tiles":
				return Look.ground("marble_01", 2.9, {"tint": Color(0.86, 0.87, 0.92) if zone_id == "core" else Color(0.74, 0.76, 0.82), "rough": 0.9, "macro": 0.1, "saturation": 0.75, "normal": 1.3})
		return Look.ground("floor_tiles_06", 2.4, {"rough": 0.6}) if zone_id == "core" else Look.ground("asphalt_04", 3.0, {"tint": Color(0.7, 0.7, 0.72)})
	if zone_id != "core":
		if theme.yard == "tiles":
			return _world_mat(_checker_tex(Color("#b4ab9d"), Color("#a0968a"), 4, 3), 2.4, 0.7)
		if theme.yard == "checker":
			return _world_mat(_noise_tex(Color("#47474d"), Color("#55555b"), 0.2, 128), 5.0, 0.85)
	match theme.yard:
		"dirt":
			return _world_mat(_noise_tex(Color("#a06a3c"), Color("#b98047"), 0.09), 3.0)
		"tiles":
			return _world_mat(_checker_tex(Color("#b9784f"), Color("#a5663f"), 4, 3), 2.9, 0.55)
	return _world_mat(_checker_tex(Color("#e2d6c1"), Color("#2f5560"), 8, 0), 4.8, 0.4)

func _build_ground() -> void:
	var outside := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(160, 160)
	outside.mesh = gm
	if Look.realistic:
		match theme.outside:
			"cobble":
				outside.material_override = Look.ground("cobblestone_square", 3.2, {"tint": Color(0.92, 0.92, 0.95), "macro": 0.5, "saturation": 0.8, "normal": 1.3})
			"sea":
				outside.material_override = _build_sea()
			"canyon":
				outside.material_override = Look.ground("brown_mud_dry", 4.5, {"tint": theme.outside_tint, "saturation": 0.95, "macro": 0.55})
			"sand":
				outside.material_override = Look.ground("sand_01", 4.0, {"tint": Color(0.98, 0.84, 0.7), "macro": 0.5, "saturation": 0.9})
			_:
				outside.material_override = _farm_ground()
	elif theme.outside == "cobble":
		outside.material_override = _world_mat(_checker_tex(theme.grass[0], theme.grass[1], 8, 3), 6.0)
	else:
		outside.material_override = _world_mat(_noise_tex(theme.grass[0], theme.grass[1], 0.04), 7.0)
	outside.position.y = farm_work.WATER_Y if theme.outside == "sea" else -0.03
	add_child(outside)
	# a walkway under the queue
	var walk := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(26, 0.04, 2.2)
	walk.mesh = wm
	var wcol := {"farm": Color("#c9a46a"), "deli": Color("#a9a39a"), "diner": Color("#7d7469"), "harbor": Color("#8f8a80"), "sawmill": Color("#c9a46a")}
	var walk_col: Color = theme.get("walk", wcol.get(theme.id, Color.GRAY))
	walk.material_override = Look.ground("concrete_pavement", 2.2, {"tint": Look.tint_for("concrete_pavement", walk_col, 0.7), "macro": 0.3}) if Look.realistic else _world_mat(_noise_tex(walk_col, walk_col.lightened(0.08), 0.12, 128), 3.0)
	walk.position = Vector3(1.0, -0.01, 5.6)
	walk.visible = not _painted()
	add_child(walk)
	if theme.outside == "sand":
		# a desert highway behind the queue
		var road := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(160, 0.04, 4.6)
		road.mesh = rm
		road.material_override = Look.ground("asphalt_02", 3.0) if Look.realistic else _mat(Color("#34343a"), 0.9)
		road.position = Vector3(0, -0.01, 11.5)
		add_child(road)
		for i in 36:
			var d := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(1.6, 0.05, 0.16)
			d.mesh = dm
			d.material_override = _mat(Color("#f3c740"), 0.6)
			d.position = Vector3(-55 + i * 3.2, 0.0, 11.5)
			add_child(d)
	# one floor per area; locked areas stay wild until bought
	var ymat := _yard_mat()
	var zmat := _yard_mat("zone")
	for id in FarmData.ZONES:
		var r: Rect2 = FarmData.ZONES[id]
		var zn := {"name": theme.zones[id].name if id != "core" else "", "decor": [], "clutter": [], "scatter": [], "sign": null}
		var floor := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(r.size.x, 0.06, r.size.y)
		floor.mesh = fm
		floor.material_override = ymat if id == "core" else zmat
		floor.position = Vector3(r.get_center().x, 0, r.get_center().y)
		floor.visible = id == "core"
		add_child(floor)
		if id == "core" and theme.outside == "sea":
			_cut_pen(floor)
		zn.ground = floor
		if _painted():
			floor.visible = false
		if id != "core":
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(theme.id + id)
			var n := int(r.get_area() / float(theme.get("clutter_gap", 7.0)))
			for i in n:
				var path: String = theme.clutter[rng.randi() % theme.clutter.size()]
				var pos := Vector3(rng.randf_range(r.position.x + 0.8, r.end.x - 0.8), 0, rng.randf_range(r.position.y + 0.8, r.end.y - 0.8))
				var c := _inst(path, pos, rng.randf_range(0.75, 1.1), rng.randf() * 360.0)
				c.position.y = _level(pos.x, pos.z, path, true)
				c.set_meta("s0", c.scale)
				_float(c, path)
				zn.clutter.append(c)
			var sign := _inst(W + "sign_board.glb", Vector3(r.get_center().x, 0, r.get_center().y + 1.0), 0.75, 0.0)
			sign.position.y = _level(sign.position.x, sign.position.z, "", true)
			var lt := Label3D.new()
			lt.text = "%s\nBuy to expand" % zn.name
			lt.font = FONT
			lt.font_size = 64
			lt.line_spacing = -8
			lt.outline_size = 0
			lt.modulate = Color("#6b3d1f")
			lt.outline_modulate = Color("#fff4dc")
			lt.pixel_size = 0.0075
			lt.position = Vector3(0, 2.05, 0.12)
			sign.add_child(lt)
			sign.set_meta("s0", sign.scale)
			zn.sign = sign
			for d in theme.zones[id].decor:
				var dn := _inst(d[0], Vector3(d[1], 0, d[2]), d[3], d[4])
				dn.set_meta("s0", dn.scale)
				dn.visible = false
				zn.decor.append(dn)
		zone_nodes[id] = zn
	# soil beds for the veggie farm
	if theme.yard == "dirt":
		for k in kinds:
			if not k.has("crop"):
				continue
			var bed := Node3D.new()
			add_child(bed)
			var soil := _inst(W + "soil_bed.glb", Vector3.ZERO)
			soil.reparent(bed, false)
			bed.position = Vector3(k.px, 0, k.pz)
			bed.visible = zone_open.has(k.zone)
			k.bed = bed
	_build_scatter()
	_rebuild_fences(false)

# ---------------------------------------------------------------- the harbour
const farm_work := preload("res://scripts/farm_work.gd")
## How deep things sit in the water; everything else stands on the bottom or on its own rocks.
const DRAFT := {"rowboat.glb": 0.14, "fishing_boat.glb": 0.36, "buoy.glb": 0.35, "rock.glb": 0.25, "lighthouse.glb": 0.1}

## Height of the ground at a place outside the areas (or in one that is still locked): land, or the sea.
func _level(x: float, z: float, path: String, locked := false) -> float:
	if theme.outside != "sea" or z > 3.9:
		return 0.0
	if not locked:
		for id in FarmData.ZONES:
			if FarmData.ZONES[id].has_point(Vector2(x, z)):
				return 0.0
	return farm_work.WATER_Y - DRAFT.get(path.get_file(), 0.0)

## Boats and buoys rock on the water.
func _float(n: Node3D, path: String) -> void:
	if theme.outside == "sea" and n.position.y < -0.1 and path.get_file() in ["rowboat.glb", "fishing_boat.glb", "buoy.glb"]:
		work.floaters.append({"node": n, "y": n.position.y, "ph": randf() * 6.0})

func _build_sea() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/water.gdshader")
	m.set_shader_parameter("waves", load(Look.TEX_DIR + "water_normal.png"))
	var c: Vector2 = work.center() - Vector2.ONE * farm_work.HALF
	m.set_shader_parameter("hole", Vector4(c.x, c.y, farm_work.HALF * 2.0, farm_work.HALF * 2.0))
	# the beach: flat land that slopes into the sea along a wavy line
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Vector2(90.0, -0.03), Vector2(4.5, -0.03), Vector2(3.9, -0.12), Vector2(3.1, -0.5), Vector2(1.4, -1.4)]
	var n := 81
	for r in rows:
		for i in n:
			var x := -60.0 + i * 1.5
			var bend := (0.35 * sin(x * 0.45) + 0.2 * sin(x * 1.1 + 1.0)) * clampf((4.2 - r.x) * 3.0, 0.0, 1.0)
			st.set_uv(Vector2(x, r.x))
			st.set_tangent(Plane(1, 0, 0, 1))
			st.set_normal(Vector3.UP if r.x > 4.0 else Vector3(0, 0.93, -0.37))
			st.add_vertex(Vector3(x, r.y, r.x + bend))
	for j in rows.size() - 1:
		for i in n - 1:
			var a := j * n + i
			for k in [a, a + n + 1, a + 1, a, a + n, a + n + 1]:
				st.add_index(k)
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	land.material_override = Look.ground("coast_sand_01", 3.2, {"tint": Color(1.25, 1.15, 1.0), "macro": 0.35})
	add_child(land)
	return m

## The deck of the yard goes round the fish pen in four pieces.
func _cut_pen(floor: MeshInstance3D) -> void:
	var r: Rect2 = FarmData.ZONES.core
	var c: Vector2 = work.center()
	var h: float = farm_work.HALF
	for q in [Rect2(r.position, Vector2(c.x - h - r.position.x, r.size.y)), Rect2(c.x + h, r.position.y, r.end.x - c.x - h, r.size.y),
			Rect2(c.x - h, r.position.y, h * 2.0, c.y - h - r.position.y), Rect2(c.x - h, c.y + h, h * 2.0, r.end.y - c.y - h)]:
		if q.size.x <= 0.0 or q.size.y <= 0.0:
			continue
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(q.size.x, 0.06, q.size.y)
		m.mesh = b
		m.material_override = floor.material_override
		m.position = Vector3(q.get_center().x, 0, q.get_center().y)
		add_child(m)
	floor.mesh = null

# ---------------------------------------------------------------- the painted farm ground
const MAP_RECT := Rect2(-24, -24, 48, 44)
const MAP_RES := 5  # pixels per metre
var ground_mat: ShaderMaterial
var mill_wheel: Node3D

func _painted() -> bool:
	return Look.realistic and theme.outside == "grass"

func _farm_ground() -> ShaderMaterial:
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = preload("res://scripts/farm_ground.gdshader")
	var tex := {"grass_tex": "grass_ground_albedo", "dirt_tex": "dry_mud_field_001_albedo", "dirt_normal": "dry_mud_field_001_normal", "path_tex": "withered_grass_albedo"}
	tex.merge(theme.get("ground_tex", {}), true)
	for t in tex:
		ground_mat.set_shader_parameter(t, load(Look.TEX_DIR + tex[t] + ".jpg"))
	ground_mat.set_shader_parameter("map_rect", Vector4(MAP_RECT.position.x, MAP_RECT.position.y, MAP_RECT.size.x, MAP_RECT.size.y))
	ground_mat.set_shader_parameter("grass_tint", Color(0.72, 0.88, 0.46))
	ground_mat.set_shader_parameter("dirt_tint", Color(1.0, 0.88, 0.74))
	ground_mat.set_shader_parameter("path_tint", Color(0.92, 0.83, 0.7))
	var tint: Dictionary = theme.get("ground_tint", {})
	for t in tint:
		ground_mat.set_shader_parameter(t, tint[t])
	_paint_ground()
	return ground_mat

## Paints the map of the farm_ground shader: bare earth in the open areas, paths where people walk, and
## shade under the big things. Painted small and blurred, the shader adds the ragged detail.
func _paint_ground() -> void:
	var sz := Vector2i(MAP_RECT.size) * MAP_RES
	var bare := Image.create(sz.x, sz.y, false, Image.FORMAT_RGB8)
	bare.fill(Color(0, 1, 0))
	for id in zone_open:
		var r: Rect2 = FarmData.ZONES[id]
		bare.fill_rect(_map_rect(r), Color(0, 0, 0))
	if work.active(): # the grove stands on grass
		bare.fill_rect(_map_rect(Rect2(work.center() - Vector2.ONE * 1.75, Vector2.ONE * 3.5)), Color(0, 1, 0))
	# the queue's walkway outside the counter
	bare.fill_rect(_map_rect(Rect2(-9.0, 4.4, 20.0, 2.3)), Color(0.75, 0, 0))
	var paths := [[Vector2(kinds[0].x, kinds[0].z + 0.6), DROP], [Vector2(-3.0, 0.0), DROP], [Vector2(MONEY.x, MONEY.y), Vector2(-3.4, -3.4)], [Vector2(2.4, 1.4), Vector2(5.4, -3.6)]]
	if zone_open.has("zone_w"):
		paths.append([Vector2(-3.0, 0.4), Vector2(-10.0, 0.6)])
	if zone_open.has("zone_n"):
		paths.append([Vector2(-1.0, -1.6), Vector2(-4.6, -6.6)])
		paths.append([Vector2(-4.6, -6.6), Vector2(-10.6, -8.0)])
	if zone_open.has("zone_e"):
		paths.append([Vector2(5.4, -3.6), Vector2(10.6, -3.2)])
	for pt in paths:
		var a: Vector2 = pt[0]
		var b: Vector2 = pt[1]
		var n := int(a.distance_to(b) / 0.35) + 1
		for i in n + 1:
			var q := a.lerp(b, i / float(n)) + Vector2(sin(i * 0.7), cos(i * 0.9)) * 0.16
			bare.fill_rect(_map_rect(Rect2(q - Vector2(0.55, 0.55), Vector2(1.1, 1.1))), Color(0.8, 0, 0))
	# shade under buildings and trees
	var shade := Image.create(sz.x, sz.y, false, Image.FORMAT_RGB8)
	var under := [Rect2(TABLE.x - 1.6, TABLE.y - 0.6, 3.2, 1.2)]
	for d in theme.decor + (theme.zones.zone_n.decor if zone_open.has("zone_n") else []) + (theme.zones.zone_e.decor if zone_open.has("zone_e") else []) + (theme.zones.zone_w.decor if zone_open.has("zone_w") else []):
		var h: Vector2 = SHADE_SIZE.get(String(d[0]).get_file(), Vector2.ZERO) * float(d[3])
		if h != Vector2.ZERO:
			under.append(Rect2(Vector2(d[1], d[2]) - h, h * 2.0))
	for r in under:
		shade.fill_rect(_map_rect(r), Color(0, 0, 0.75))
	for img in [bare, shade]:
		img.resize(sz.x / 4, sz.y / 4, Image.INTERPOLATE_BILINEAR)
		img.resize(sz.x, sz.y, Image.INTERPOLATE_CUBIC)
	for y in sz.y:
		for x in sz.x:
			var c := bare.get_pixel(x, y)
			c.b = shade.get_pixel(x, y).b
			bare.set_pixel(x, y, c)
	ground_mat.set_shader_parameter("map_tex", ImageTexture.create_from_image(bare))

const SHADE_SIZE := {"log_cabin.glb": Vector2(2.3, 1.8), "log_pile.glb": Vector2(1.3, 1.5), "lumber_stack.glb": Vector2(0.8, 1.3), "spruce.glb": Vector2(1.0, 1.0),
	"barn.glb": Vector2(3.1, 2.3), "silo.glb": Vector2(1.2, 1.2), "windmill.glb": Vector2(1.2, 1.2), "tree_round.glb": Vector2(0.7, 0.7),
	"tree_pine.glb": Vector2(0.7, 0.7), "chicken_coop.glb": Vector2(0.9, 0.7), "well.glb": Vector2(0.75, 0.75), "tractor.glb": Vector2(1.0, 0.7),
	"hay.glb": Vector2(0.6, 0.4), "tower_mill.glb": Vector2(1.9, 1.9), "bakery_house.glb": Vector2(2.3, 1.8), "round_bale.glb": Vector2(0.6, 0.6), "flour_stack.glb": Vector2(0.7, 0.5), "bush.glb": Vector2(0.45, 0.45), "pumpkins.glb": Vector2(0.5, 0.3)}

func _map_rect(r: Rect2) -> Rect2i:
	return Rect2i(Vector2i((r.position - MAP_RECT.position) * MAP_RES), Vector2i(r.size * MAP_RES))

## Grass, flowers or pebbles: one MultiMesh set for the outside and one per locked area.
func _build_scatter() -> void:
	if theme.scatter.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme.id)
	var regions := {"out": Rect2(-22, -22, 44, 36)}
	for id in FarmData.ZONES:
		if id != "core":
			regions[id] = FarmData.ZONES[id]
	for key in regions:
		var r: Rect2 = regions[key]
		var pts := []
		var n := int(r.get_area() * (0.35 if key == "out" else 0.6) * float(theme.get("scatter_more", 1.0)))
		for i in n:
			var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			if key == "out":
				var inside := false
				for id in FarmData.ZONES:
					if FarmData.ZONES[id].grow(0.3).has_point(p):
						inside = true
				if inside or (p.y > 4.2 and p.y < 6.9 and p.x > -12.0 and p.x < 14.0) or (theme.outside == "sand" and p.y > 9.0 and p.y < 14.0):
					continue
			pts.append(p)
		if key == "out" and _painted():
			# grass grows thickest along the fences, where nobody walks or mows
			for id in FarmData.ZONES:
				var q: Rect2 = FarmData.ZONES[id].grow(0.28)
				var len := (q.size.x + q.size.y) * 2.0
				for i in int(len * 2.6):
					var d := rng.randf() * len
					var e := Vector2(d, 0.0)
					if d > q.size.x * 2.0 + q.size.y:
						e = Vector2(0.0, d - q.size.x * 2.0 - q.size.y)
					elif d > q.size.x + q.size.y:
						e = Vector2(d - q.size.x - q.size.y, q.size.y)
					elif d > q.size.x:
						e = Vector2(q.size.x, d - q.size.x)
					var p := q.position + e + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2))
					var inside := p.y > 4.0
					for other in FarmData.ZONES:
						inside = inside or FarmData.ZONES[other].grow(0.08).has_point(p)
					if not inside:
						pts.append(p)
		var nodes := []
		for sc in theme.scatter:
			var list := []
			for p in pts:
				if sc.size() > 2 and p.y > float(sc[2]): # crops stay behind the counter, not on the customers' side
					continue
				if rng.randf() < sc[1]:
					list.append(p)
			if list.is_empty():
				continue
			var holder := Node3D.new()
			add_child(holder)
			var mis := _mm_for(_mesh_parts(sc[0]), list.size())
			for mi in mis:
				remove_child(mi)
				holder.add_child(mi)
				var mm: MultiMesh = mi.multimesh
				var local: Transform3D = mi.get_meta("local")
				for i in list.size():
					var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5))
					mm.set_instance_transform(i, Transform3D(b, Vector3(list[i].x, 0.0, list[i].y)) * local)
				mm.visible_instance_count = list.size()
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(holder)
		if key != "out":
			zone_nodes[key].scatter = nodes

# ================================================================ zones
func _zone_rects_open() -> Array:
	var out := []
	for id in zone_open:
		out.append(FarmData.ZONES[id])
	return out

## True when another open area continues past this side of r.
func _open_beyond(r: Rect2, side: String) -> bool:
	for q in _zone_rects_open():
		if q == r:
			continue
		match side:
			"x0": if is_equal_approx(q.end.x, r.position.x) and q.position.y < r.end.y and q.end.y > r.position.y: return true
			"x1": if is_equal_approx(q.position.x, r.end.x) and q.position.y < r.end.y and q.end.y > r.position.y: return true
			"z0": if is_equal_approx(q.end.y, r.position.y) and q.position.x < r.end.x and q.end.x > r.position.x: return true
			"z1": if is_equal_approx(q.position.y, r.end.y) and q.position.x < r.end.x and q.end.x > r.position.x: return true
	return false

## Keeps a walker inside the open areas, half a metre off every fence.
func _clamp_pos(x: float, z: float) -> Vector2:
	var best := Vector2(x, z)
	var bd := INF
	for id in zone_open:
		var r: Rect2 = FarmData.ZONES[id]
		var x0 := r.position.x + (-0.5 if _open_beyond(r, "x0") else 0.5)
		var x1 := r.end.x + (0.5 if _open_beyond(r, "x1") else -0.5)
		var z0 := r.position.y + (-0.5 if _open_beyond(r, "z0") else 0.5)
		var z1 := r.end.y - 0.5
		if id == "core":
			z1 = DROP.y + (0.0 if crew.any_staffed() else 0.25) # room for the cashier
		var p := Vector2(clampf(x, x0, x1), clampf(z, z0, z1))
		var d := p.distance_squared_to(Vector2(x, z))
		if d < bd:
			bd = d
			best = p
	return work.keep_out(best)

func _cell_open(cx: int, cz: int) -> bool:
	var p := Vector2(cx + 0.5, cz + 0.5)
	for id in zone_open:
		if FarmData.ZONES[id].has_point(p):
			return true
	return false

## Fence pieces along the outline of the open areas, with a gap for the counters.
func _fence_pieces() -> Array:
	var runs := []
	for cz in range(-16, 8):
		var start := -999
		for cx in range(-17, 18):
			var edge := _cell_open(cx, cz) != _cell_open(cx, cz - 1) and not (cz == 4 and cx >= 0 and cx <= 6)
			if edge and start == -999:
				start = cx
			elif not edge and start != -999:
				runs.append([Vector2(start, cz), Vector2(cx, cz)])
				start = -999
	for cx in range(-17, 18):
		var start := -999
		for cz in range(-16, 8):
			var edge := _cell_open(cx, cz) != _cell_open(cx - 1, cz)
			if edge and start == -999:
				start = cz
			elif not edge and start != -999:
				runs.append([Vector2(cx, start), Vector2(cx, cz)])
				start = -999
	var out := []
	var fl: float = theme.fence_len
	for ln in runs:
		var a: Vector2 = ln[0]
		var b: Vector2 = ln[1]
		var n := maxi(1, int(round(a.distance_to(b) / fl)))
		var seg := a.distance_to(b) / n
		var ang := rad_to_deg(-atan2(b.y - a.y, b.x - a.x))
		for i in n:
			var c := a.lerp(b, (i + 0.5) / n)
			out.append({"key": "%.2f|%.2f|%.0f|%.2f" % [c.x, c.y, ang, seg], "c": c, "ang": ang, "sx": seg / fl})
	return out

func _rebuild_fences(anim: bool) -> void:
	for m in fence_joined:
		m.queue_free()
	fence_joined.clear()
	for n in fence_nodes.values():
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.visible = true
	var want := {}
	for f in _fence_pieces():
		want[f.key] = f
	for key in fence_nodes.keys():
		if not want.has(key):
			var n: Node3D = fence_nodes[key]
			fence_nodes.erase(key)
			if anim:
				_pop_out(n, randf() * 0.25)
			else:
				n.queue_free()
	var i := 0
	for key in want:
		if fence_nodes.has(key):
			continue
		var f: Dictionary = want[key]
		var n := _inst(theme.fence, Vector3(f.c.x, 0, f.c.y), 1.0, f.ang)
		n.scale = Vector3(f.sx, 1, 1)
		fence_nodes[key] = n
		if anim:
			_pop_in(n, 0.5 + i * 0.015, n.scale)
			i += 1
	fence_round += 1
	if anim:
		create_tween().tween_callback(_join_fences.bind(fence_round)).set_delay(1.2 + i * 0.015)
	else:
		_join_fences(fence_round)

## Houses, stalls and hedges that stand still are drawn together, one call per material. Only for the businesses
## built of models that share their materials ("join" in data.gd); scanned models keep their own levels of detail.
func _join_decor(list: Array) -> void:
	if Look.realistic and theme.get("join", false):
		Look.join(self, list.filter(func(d: Array) -> bool: return not Look.REAL.has(d[1].get_file())).map(func(d: Array) -> Node: return d[0]))

func _join_fences(round: int) -> void:
	if round == fence_round:
		fence_joined = Look.join(self, fence_nodes.values())

func _pop_in(n: Node3D, delay: float, target := Vector3.ZERO) -> void:
	if target == Vector3.ZERO:
		target = n.get_meta("s0", n.scale)
	n.scale = target * 0.01
	n.visible = true
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(n, "scale", target, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _pop_out(n: Node3D, delay: float) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(n, "scale", n.scale * 1.15, 0.08)
	tw.tween_property(n, "scale", n.scale * 0.01, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)

func _zoom_goal() -> float:
	return 1.0 + 0.05 * (zone_open.size() - 1)

func _open_zone(id: String, anim: bool) -> void:
	zone_open[id] = true
	var zn: Dictionary = zone_nodes[id]
	var r: Rect2 = FarmData.ZONES[id]
	var c3 := Vector3(r.get_center().x, 0, r.get_center().y)
	for i in zn.clutter.size():
		if anim:
			_pop_out(zn.clutter[i], 0.05 + i * 0.025)
		else:
			zn.clutter[i].queue_free()
	zn.clutter.clear()
	if zn.sign:
		if anim:
			_pop_out(zn.sign, 0.0)
		else:
			zn.sign.queue_free()
		zn.sign = null
	for h in zn.scatter:
		if anim:
			var tw := create_tween()
			tw.tween_property(h, "scale:y", 0.01, 0.4)
			tw.tween_callback(h.queue_free)
		else:
			h.queue_free()
	zn.scatter.clear()
	zn.ground.visible = not _painted()
	if _painted():
		_paint_ground()
	if anim:
		zn.ground.scale = Vector3(0.02, 1, 0.02)
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(zn.ground, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var placed := []
	for i in zn.decor.size():
		placed.append([zn.decor[i], theme.zones[id].decor[i][0]])
		if anim:
			_pop_in(zn.decor[i], 0.9 + i * 0.14)
		else:
			zn.decor[i].visible = true
	if anim:
		create_tween().tween_callback(_join_decor.bind(placed)).set_delay(1.8 + zn.decor.size() * 0.14)
	else:
		_join_decor(placed)
	for ki in kinds.size():
		var k: Dictionary = kinds[ki]
		if k.zone != id:
			continue
		if k.has("bed"):
			if anim:
				_pop_in(k.bed, 0.7, Vector3.ONE)
			else:
				k.bed.visible = true
		if ki < prods.size():
			var p: Dictionary = prods[ki]
			if p.has("cells"):
				for c in p.cells:
					c.s = -0.6 - randf() * 0.6 if anim else 1.0
			if p.has("machine"):
				p.machine.visible = true
				p.ms = -0.8 if anim else 1.0
	life.zone_opened(anim)
	_rebuild_fences(anim)
	_spawn_critters(id, 5 if theme.critter_kind == "walk" else 6)
	if anim:
		focus = c3
		focus_t = 2.4
		_banner("New area unlocked", zn.name)
		_confetti(c3 + Vector3(0, 1.0, 0), 120)
		Sfx.play("zone")
		_feel(0.6, 40)
		var tz := create_tween()
		tz.tween_property(self, "zoom", _zoom_goal(), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _build_world() -> void:
	# counters: the Sculta market stall, turned to face the yard
	_inst(theme.stall, Vector3(TABLE.x, 0, TABLE.y), 0.95, 180.0)
	var first_item: String = kinds[0].item
	decor_crates = [_inst(first_item, Vector3(4.4, 0, 4.0), 0.9, 18), _inst(first_item, Vector3(5.4, 0, 4.1), 0.9, -10),
		_inst(first_item, Vector3(4.9, 0.32, 4.0), 0.9, 5)]
	_inst(W + "money_tray.glb", Vector3(MONEY.x, 0.03, MONEY.y), 1.0, 0.0)
	var sign := _inst(W + "sign_board.glb", Vector3(-7.0, 0, 8.6), 0.8, 0.0)
	var title := Label3D.new()
	title.text = theme.name
	title.font = FONT
	title.font_size = 96
	title.outline_size = 0
	title.modulate = Color("#d9483b")
	title.outline_modulate = Color("#fff4dc")
	title.pixel_size = 0.006
	title.position = Vector3(0, 2.05, 0.12)
	sign.add_child(title)
	var around := []
	for d in theme.decor:
		var dn := _inst(d[0], Vector3(d[1], _level(d[1], d[2], d[0]), d[2]), d[3], d[4])
		_float(dn, d[0])
		around.append([dn, d[0]])
	_join_decor(around)
	# goods: one MultiMesh per mesh part, normalised to a common footprint
	heights.clear()
	for k in kinds:
		var parts := []
		for p in _mesh_parts(k.item):
			parts.append(p)
		var bb := _parts_aabb(parts)
		var foot := maxf(bb.size.x, bb.size.z)
		var s := 0.66 / foot
		if bb.size.y * s > 0.42:
			s = 0.42 / bb.size.y
		var fix := Transform3D(Basis().scaled(Vector3.ONE * s), Vector3.ZERO) * Transform3D(Basis(), -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z))
		for p in parts:
			p[1] = fix * p[1]
		heights.append(bb.size.y * s)
		item_mm.append(_mm_for(parts, MAX_ITEMS))
	STEP = heights.max() + 0.02
	bill_mm = _mm_for(_mesh_parts(W + "bill.glb"), BILL_MAX + 60)
	# producers
	for ki in kinds.size():
		var k: Dictionary = kinds[ki]
		var p := {"grow": 0.0, "pile": [], "bump": 0.0, "ms": 1.0 if prod_on(ki) else 0.0}
		if k.has("crop"):
			var cp := _mesh_parts(k.crop)
			var mis := _mm_for(cp, 36)
			p.crops = mis
			p.cells = []
			for r in 6:
				for c in 6:
					p.cells.append({"x": k.px - 1.4 + c * 0.56 + randf_range(-0.05, 0.05), "z": k.pz - 1.4 + r * 0.56 + randf_range(-0.05, 0.05), "ry": randf() * TAU,
						"s": 1.0 if prod_on(ki) else 0.0, "ph": randf() * 6.0})
		elif k.has("machine"):
			var m := _inst(k.machine, Vector3(k.px, 0, k.pz), 0.9, 0.0)
			m.set_meta("path", k.machine)
			m.visible = prod_on(ki)
			p.machine = m
		# production bar
		var bar := MeshInstance3D.new()
		var bq := PlaneMesh.new()
		bq.size = Vector2(1.4, 0.26)
		bar.mesh = bq
		p.bar = ShaderMaterial.new()
		p.bar.shader = preload("res://scripts/bar.gdshader")
		p.bar.render_priority = -1
		bar.material_override = p.bar
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = Vector3(k.x, 0.06, k.z + 1.05)
		bar.rotation.y = CAM_YAW
		add_child(bar)
		p.track = bar
		prods.append(p)
	# pads
	for t in tiles:
		_make_pad(t)
	for r in reps:
		_make_pad(r)
	arrow = _inst(W + "guide_arrow.glb", Vector3.ZERO, 0.9, rad_to_deg(atan2(CAM_OFF.x, CAM_OFF.z)))
	arrow.visible = false
	for m in arrow.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const PAD_COLORS := {"prod": Color("#5fbf4a"), "tree": Color("#8f6bd8"), "shop": Color("#f08a2a"), "hire": Color("#3d8bea"), "zone": Color("#f2b02a")}

func _make_pad(t: Dictionary) -> void:
	var root := Node3D.new()
	add_child(root)
	root.rotation.y = CAM_YAW  # square to the screen, so the labels read straight
	var col: Color = PAD_COLORS[t.kind]
	var quad := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(2.0, 2.0)
	quad.mesh = qm
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://scripts/pad.gdshader")
	pm.set_shader_parameter("tint", col)
	pm.render_priority = -1  # under its own labels
	quad.material_override = pm
	quad.position.y = 0.07
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quad)
	var title := _flat_label(36, Color("#fffaf0"), col.darkened(0.6))
	title.position = Vector3(0, 0.1, -0.68)
	root.add_child(title)
	var price := _flat_label(52, Color("#fffbe8"), Color("#1d6b2a"))
	price.position = Vector3(0, 0.1, 0.3)
	root.add_child(price)
	root.scale = Vector3.ONE * t.size
	t.node = root
	t.title = title
	t.price = price
	t.pmat = pm
	t.col = col
	t.aff = true
	root.visible = false
	_draw_pad(t)

func _flat_label(size: int, c: Color, outline: Color) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.font_size = size * 4
	l.outline_size = 0
	l.modulate = c
	l.outline_modulate = outline
	l.pixel_size = 0.0022
	l.width = 2000.0
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.rotation_degrees.x = -90
	l.double_sided = false
	return l

func _draw_pad(t: Dictionary) -> void:
	var f := clampf(1.0 - t.left / float(t.cost), 0.0, 1.0)
	t.pmat.set_shader_parameter("fill", f)
	t.title.text = rep_label(t) if t.rep else t.label
	# long names shrink to stay on the pad
	var tw: float = FONT.get_string_size(t.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.title.font_size).x
	t.title.pixel_size = minf(0.0022, 1.7 / maxf(tw, 1.0))
	t.price.text = "$%d" % ceili(t.left)

# ================================================================ characters
## People are Microsoft Rocketbox avatars (MIT) cut down for phones, with their own skeleton and the
## clips idle, walk and run, each also as "_carry" (arms in front, holding the stack), and cheer.
func _make_char(path: String, s := 1.0, skin := "", hat := "") -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var model: Node3D = (load(path) as PackedScene).instantiate()
	model.scale = Vector3.ONE * 0.92 * s
	root.add_child(model)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mat := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if mat and skin != "":
			mat = mat.duplicate()
			mat.albedo_texture = load(Look.TEX_DIR + skin + ".jpg")
			mi.set_surface_override_material(0, mat)
		if mat:
			mat.metallic_specular = 0.3
			mat.albedo_color = Color(1.03, 1.03, 1.03)
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				# hair cards: cut out instead of blended, so they sort and cast shadows
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.4
	Look.contact_shadow(root, Vector2(1.1, 1.1), 0.5, 0.01)
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ap.get_animation_list():
		ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var ch := {"root": root, "model": model, "ap": ap, "anim": "idle", "aspeed": 1.0, "t0": randf() * 10.0,
		"x": 0.0, "z": 0.0, "yaw": 0.0, "stack": [], "lx": 0.0, "lz": 0.0, "vx": 0.0, "vz": 0.0, "tk": -1}
	if hat != "":
		_put_hat(model, hat)
	ap.play("idle")
	ap.seek(ch.t0, true)
	chars.append(ch)
	return ch

## A hat follows the head bone; it is placed on the crown of the head as the person stands in the rest pose.
func _put_hat(model: Node3D, hat: String) -> void:
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bone := sk.find_bone("Bip01 Head")
	if bone < 0:
		bone = sk.find_bone("Bip01_Head")
	var at := BoneAttachment3D.new()
	at.bone_idx = bone
	sk.add_child(at)
	var rest := sk.global_transform * sk.get_bone_global_rest(bone)
	var spec: Array = FarmData.HATS[hat]
	var h: Node3D = (load(W + hat + ".glb") as PackedScene).instantiate()
	var on_head := model.global_transform * Transform3D(Basis().scaled(Vector3.ONE * float(spec[1])), model.global_transform.affine_inverse() * rest.origin + (spec[0] as Vector3))
	at.add_child(h)
	h.transform = rest.affine_inverse() * on_head
	for m in h.find_children("*", "MeshInstance3D", true, false) + ([h] if h is MeshInstance3D else []):
		(m as MeshInstance3D).material_override = Look.pbr(spec[2], {"grain": false, "spec": 0.35})

func _free_char(ch: Dictionary) -> void:
	chars.erase(ch)
	ch.root.queue_free()

func _set_anim(ch: Dictionary, name: String, speed := 1.0) -> void:
	ch.anim = name
	ch.aspeed = speed

## Playback speed that keeps the feet close to the ground speed.
const CLIP_SPEED := {"idle": 1.0, "walk": 1.7, "run": 1.35, "cheer": 1.3}

func _animate(ch: Dictionary, _dt: float) -> void:
	var clip: String = ch.anim
	var ap: AnimationPlayer = ch.ap
	var carrying: bool = not ch.stack.is_empty() or (ch.has("held") and not ch.held.is_empty())
	ap.speed_scale = CLIP_SPEED.get(clip, 1.0) * (ch.aspeed if clip != "idle" else 1.0)
	if carrying and clip != "cheer":
		clip += "_carry"
	if ap.current_animation != clip:
		ap.play(clip, 0.18)

func _add_helper(i: int) -> void:
	var h := _make_char(theme.helper, 1.0, theme.get("helper_skin", ""), theme.get("helper_hat", ""))
	h.x = R.hire.x
	h.z = R.hire.z
	h.mode = "collect"
	h.pt = 0.0
	h.off = ((i % 3) - 1) * 0.8
	helpers.append(h)

func _move_char(ch: Dictionary, mx: float, mz: float, sp: float, dt: float) -> void:
	var l := Vector2(mx, mz).length()
	if l > 0.05:
		var np := _clamp_pos(ch.x + mx * sp * dt, ch.z + mz * sp * dt)
		ch.x = np.x
		ch.z = np.y
		var target := atan2(mx, mz)
		ch.yaw = lerp_angle(ch.yaw, target, minf(1.0, dt * 14.0))
		_set_anim(ch, "run", clampf(l * sp / 4.3, 0.6, 1.4))
	else:
		_set_anim(ch, "idle")
	ch.vx += (mx * sp - ch.vx) * minf(1.0, dt * 6.0)
	ch.vz += (mz * sp - ch.vz) * minf(1.0, dt * 6.0)
	ch.lx += (-ch.vx * 0.5 - ch.lx) * minf(1.0, dt * 5.0)
	ch.lz += (-ch.vz * 0.5 - ch.lz) * minf(1.0, dt * 5.0)
	ch.root.position = Vector3(ch.x, 0.03, ch.z)
	ch.root.rotation.y = ch.yaw

func _near(ch: Dictionary, x: float, z: float, r: float) -> bool:
	return Vector2(ch.x - x, ch.z - z).length() < r

# ================================================================ goods
func _pile_slot(ki: int, i: int) -> Vector3:
	var k: Dictionary = kinds[ki]
	var c := i % 4
	var l := i / 4
	return Vector3(k.x - 0.38 + (c % 2) * 0.76, 0.03 + l * STEP, k.z + 0.38 - (c / 2) * 0.76)

const HOLD := Vector2(0.46, 0.88) # the carried stack: metres in front of the body, height of its underside
const HOLD_SIZE := 0.8 # goods in the hands are a little smaller, so they do not hide the person
const HOLD_ROWS := 5 # a full pair of hands; what the bigger bag adds goes in a second column in front

## Place of the i-th unit of a carried stack; each one rests on those below it.
func _hold_pos(ch: Dictionary, stack: Array, i: int) -> Vector3:
	var col := i / HOLD_ROWS
	var y := HOLD.y
	for n in range(col * HOLD_ROWS, mini(i, stack.size())):
		y += heights[stack[n].k] * HOLD_SIZE + 0.005
	var d := HOLD.x + col * 0.45
	return Vector3(ch.x + sin(ch.yaw) * d, y, ch.z + cos(ch.yaw) * d)

func _hold_slot(ch: Dictionary, i: int) -> Vector3:
	var row := i % HOLD_ROWS
	var f := row * row * 0.004 # the top of the stack sways back a little
	return _hold_pos(ch, ch.stack, i) + Vector3(ch.lx, 0.0, ch.lz) * f

func _table_slot(i: int) -> Vector3:
	var tb := TABLE if i < 24 else TABLE2
	i %= 24
	var c := i % 8
	var l := i / 8
	return Vector3(tb.x - 1.05 + (c % 4) * 0.7, 1.12 + l * STEP, tb.y - 0.35 + (c / 4) * 0.7)

func _item_target(it: Dictionary) -> Vector3:
	var w: Dictionary = it.where
	match w.type:
		"pile": return _pile_slot(w.ki, w.i)
		"hands": return _hold_slot(w.ch, w.i)
		"table": return _table_slot(w.i)
		"cust": return _hold_pos(w.c, w.c.held, w.i)
		"car": return life.car_slot(w.i)
		"raw": return work.raw_slot(w.ki, w.i)
		"machine": return work.machine_pos(w.ki)
		"trough": return Vector3(FarmData.TROUGH.x, 0.7, FarmData.TROUGH.y)
	return it.pos

func _item_yaw(it: Dictionary) -> float:
	match it.where.type:
		"hands": return it.where.ch.yaw
		"cust": return it.where.c.yaw
		"car": return life.car.rotation.y
	return 0.0

func _move_item(it: Dictionary, where: Dictionary) -> void:
	it.from = it.pos
	it.t = 0.0
	it.where = where

func _pick(ch: Dictionary, mx: int) -> bool:
	for ki in kinds.size():
		var p: Dictionary = prods[ki]
		if not prod_on(ki) or p.pile.is_empty() or ch.stack.size() >= mx:
			continue
		if ch.has("mode") and p.pile.size() <= life.reserve(ki):
			continue
		if not _near(ch, kinds[ki].x, kinds[ki].z, 1.45):
			continue
		var it: Dictionary = p.pile.pop_back()
		_move_item(it, {"type": "hands", "ch": ch, "i": ch.stack.size()})
		ch.stack.append(it)
		return true
	return false

func _drop(ch: Dictionary) -> bool:
	if ch.stack.is_empty() or table_stack.size() >= table_cap():
		return false
	if not (_near(ch, DROP.x, DROP.y, 1.5) or (has("stall") and _near(ch, DROP2.x, DROP2.y, 1.5))):
		return false
	var it: Dictionary = ch.stack.pop_back()
	_move_item(it, {"type": "table", "i": table_stack.size()})
	table_stack.append(it)
	return true

# ================================================================ pads
func _visible_tiles() -> Array:
	var used := {}
	for t in tiles:
		if t.slot >= 0 and not has(t.id):
			used[t.slot] = true
	var nb := nbuy()
	var out := []
	for t in tiles:
		if has(t.id) or nb < t.need:
			continue
		var ok := true
		for q in t.req:
			if not has(q):
				ok = false
		if not ok:
			continue
		if t.kind != "zone" and t.slot < 0:
			var f := -1
			for i in FarmData.SPOTS.size():
				if not used.has(i):
					f = i
					break
			if f < 0:
				continue
			t.slot = f
			used[f] = true
			t.x = FarmData.SPOTS[f].x
			t.z = FarmData.SPOTS[f].y
		out.append(t)
	return out

func _active_pads() -> Array:
	var out := _visible_tiles()
	var nb := nbuy()
	for r in reps:
		if r.lv < r.max and nb >= r.need and (not r.has("ki") or prod_on(r.ki)):
			out.append(r)
	return out

func _unlock(t: Dictionary) -> void:
	if t.rep:
		t.lv += 1
		if t.id == "hire":
			_add_helper(t.lv - 1)
		_rep_visual(t.id)
		var msg := "Helper %d hired" % t.lv if t.id == "hire" else ("Prices +%d%%" % (t.lv * 25) if t.id == "shop" else ("%s level %d" % [t.name, t.lv + 1] if t.has("ki") else "More customers"))
		_float_text(Vector3(t.x, 1.0, t.z), msg, Color("#ffd23f"), 32)
		Sfx.play("unlock", 1.0 + mini(t.lv, 8) * 0.03)
		t.cost = rep_cost(t)
		t.left = float(t.cost)
		_draw_pad(t)
		_feel(0.4, 25)
		_update_goal()
		_persist()
		return
	bought[t.id] = true
	t.node.visible = false
	if t.kind == "zone":
		_open_zone(t.id, true)
	else:
		_float_text(Vector3(t.x, 1.0, t.z), t.label, Color("#ffd23f"), 32)
		_confetti(Vector3(t.x, 0.5, t.z), 40)
		Sfx.play("unlock")
		_apply_unlock(t.id, true)
	_feel(0.45, 30)
	_update_goal()
	_persist()

func _rep_visual(id: String) -> void:
	if id == "shop" and lv("shop") >= 1:
		if shop_props.is_empty():
			for d in theme.shop_props:
				shop_props.append(_inst(d[0], Vector3(d[1], 0, d[2]), d[3], d[4]))
	if id == "ads" and lv("ads") >= 1 and ads_nodes.is_empty():
		for d in theme.ads_props:
			ads_nodes.append(_inst(d[0], Vector3(d[1], 0, d[2]), d[3], d[4]))

func _apply_unlock(id: String, anim: bool) -> void:
	if id == "stall" and table2_node == null:
		for d in decor_crates:
			d.queue_free()
		decor_crates.clear()
		table2_node = _inst(theme.stall, Vector3(TABLE2.x, 0, TABLE2.y), 0.95, 180.0)
	if id in ["cashier", "cashier2", "courier", "crafter"]:
		var at := Vector2(R.hire.x, R.hire.z)
		for t in tiles:
			if t.id == id and t.slot >= 0:
				at = Vector2(t.x, t.z)
		crew.hire(id, at, anim)

# ================================================================ customers
func _qpos(i: int) -> Vector2:
	var L := lanes()
	if i < L:
		return Vector2(TABLE.x if i == 0 else TABLE2.x, 5.4)
	var x := (TABLE.x if L == 1 else TABLE2.x) + (i - L + 1) * 0.85
	return Vector2(x, 5.4) if x <= 8.6 else Vector2(8.6, 5.4 + (x - 8.6))

func _spawn_customer() -> void:
	var vip := randf() < lv("ads") * 0.06 + (0.12 if has("zone_e") else 0.0)
	var want := 1 + int(randf() * (1.6 + (1.0 if has("stall") else 0.0) + lv("ads") * 0.35 + FarmData.extra_want(lvl) + (1.0 if life.rule("market") else 0.0))) + (2 if vip else 0)
	var c := _make_char(theme.customers[randi() % theme.customers.size()], 1.12 if vip else 1.0)
	c.vip = vip
	c.want = want
	c.got = 0
	c.held = []
	c.bought = 0
	c.x = 9.0 + randf()
	c.z = 9.0
	c.yaw = PI
	c.st = "queue"
	c.wait = 0.0
	c.moving = true
	customers.append(c)

func _walk_to(c: Dictionary, tx: float, tz: float, dt: float, sp := 3.4) -> bool:
	var d := Vector2(tx - c.x, tz - c.z)
	var l := d.length()
	if l < 0.05:
		c.moving = false
		_set_anim(c, "idle")
		return true
	var s := minf(l, sp * dt)
	c.x += d.x / l * s
	c.z += d.y / l * s
	c.yaw = lerp_angle(c.yaw, atan2(d.x, d.y), minf(1.0, dt * 12.0))
	c.moving = true
	_set_anim(c, "walk", 1.5)
	return false

# ================================================================ loop
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	time += dt
	_step(dt)
	_draw(dt)
	_camera(dt)

func _step(dt: float) -> void:
	if state != "play":
		Sfx.run(0.0)
		return
	t_left -= dt
	_show_clock()
	if t_left > 0.0 and t_left < 60.0:
		clock_lbl.add_theme_color_override("font_color", RED if fmod(time, 1.0) < 0.6 else TEXT)
	elif t_left <= 0.0:
		_level_lost()
		return
	if stars_now() < stars_shown:
		_star_gone()
	# produce
	for ki in kinds.size():
		var k: Dictionary = kinds[ki]
		var p: Dictionary = prods[ki]
		if not prod_on(ki):
			continue
		var full: bool = p.pile.size() >= pile_cap(ki)
		p.bar.set_shader_parameter("tint", Color("#e2483c") if full else Color("#6cc644"))
		if full:
			p.bar.set_shader_parameter("fill", 1.0)
			continue
		if life.blocked(ki) or (k.has("feed") and not life.can_make()) or (k.has("from") and not work.take_raw(ki)):
			continue
		p.grow += dt
		p.bar.set_shader_parameter("fill", clampf(p.grow / grow_time(ki), 0.0, 1.0))
		if p.grow >= grow_time(ki):
			p.grow = 0.0
			var from := Vector3(k.px + randf_range(-0.3, 0.3), 0.3 if k.has("crop") else 1.2, k.pz + (1.6 if k.has("crop") else 0.0))
			if k.has("feed"):
				from = Vector3(FarmData.TROUGH.x - 0.6, 1.2, FarmData.TROUGH.y - 0.4)
			elif k.has("work"):
				from = work.harvest(work.worker)
			make_unit(ki, from)
			if k.has("feed"):
				life.made()
			elif k.has("from"):
				work.processed(ki)
	# player
	var rg := Vector2(-FWD.y, FWD.x)
	var mv := rg * joy.x - FWD * joy.y
	var kv := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kv.length() > 0.1:
		mv = rg * kv.x - FWD * kv.y
	_move_char(player, mv.x, mv.y, run_speed(), dt)
	Sfx.run(Vector2(player.vx, player.vz).length())
	pick_t -= dt
	if pick_t <= 0 and _pick(player, cap()):
		pick_t = 0.09
		_buzz(8)
		Sfx.play("pick", 0.95 + player.stack.size() * 0.035)
	drop_t -= dt
	if drop_t <= 0 and _drop(player):
		drop_t = 0.08
		Sfx.play("drop", 0.9 + (table_stack.size() % 24) * 0.03)
	# money
	collect_t -= dt
	if pile_amount > 0 and (_near(player, MONEY.x, MONEY.y, 1.5) or crew.all_staffed()) and collect_t <= 0:
		collect_t = 0.05
		var take := mini(pile_amount, maxi(1, ceili(pile_amount / 8.0)))
		pile_amount -= take
		_fly_bill(Vector3(MONEY.x, 0.4, MONEY.y), "player", take)
	# pads
	pay_t -= dt
	var on_pad = null
	for t in _active_pads():
		if _near(player, t.x, t.z, 0.95 * t.size):
			on_pad = t
	# paying starts only after standing on a pad for a moment, so walking across pads is free
	if on_pad != pad_on:
		pad_on = on_pad
		pad_dwell = 0.0
	pad_dwell += dt
	for t in _active_pads():
		if t != pad_on or pad_dwell < 0.3 or Vector2(player.vx, player.vz).length() > 1.2 or cash < 1.0:
			continue
		var stp := minf(cash, minf(t.left, maxf(1.0, ceilf(t.cost * dt / 1.3))))
		cash -= stp
		t.left -= stp
		_show_cash()
		if pay_t <= 0:
			pay_t = 0.06
			_fly_bill(Vector3(player.x, 1.2, player.z), Vector3(t.x, 0.1, t.z), 0)
			Sfx.play("pay", 0.8 + (1.0 - t.left / t.cost) * 0.6)
		_draw_pad(t)
		if t.left <= 0.0:
			_unlock(t)
	life.step(dt)
	work.step(dt)
	if state != "play":
		return
	crew.step(dt)
	# helpers
	for h in helpers:
		_helper_ai(h, dt)
	# customers
	spawn_t -= dt
	var queued := customers.filter(func(c): return c.st == "queue")
	var qmax := mini(14, 5 + lv("ads") * 2)
	if spawn_t <= 0 and queued.size() < qmax:
		_spawn_customer()
		spawn_t = (1.0 + randf() * 0.6) * pow(0.86, lv("ads")) * (0.75 if has("zone_e") else 1.0) * (0.5 if life.rush() else 1.0) * (0.7 if life.rule("market") else 1.0)
	for i in queued.size():
		var c: Dictionary = queued[i]
		var q := _qpos(i)
		if _walk_to(c, q.x, q.y, dt):
			c.yaw = PI if (i < lanes() or q.y > 5.5) else -PI / 2.0
	for li in lanes():
		if li >= queued.size():
			continue
		var c: Dictionary = queued[li]
		var q := _qpos(li)
		if c.moving or Vector2(c.x - q.x, c.z - q.y).length() > 0.1:
			continue
		c.wait += dt
		if not table_stack.is_empty() and c.wait > 0.12:
			c.wait = 0.0
			var it: Dictionary = table_stack.pop_back()
			_move_item(it, {"type": "cust", "c": c, "i": c.held.size()})
			c.held.append(it)
			c.got += 1
			var v := price_of(it.k)
			c.bought += v
			crew.pay(li, c, v)
			life.sold(it.k)
			Sfx.play("coin", 0.9 + c.got * 0.1)
		if c.got >= c.want or (c.got > 0 and c.wait > 2.5):
			c.st = "leave"
			c.leg = 0
			served += 1
			life.served_one()
			Sfx.play("register", 1.0 + (0.12 if c.vip else 0.0))
			_float_text(Vector3(c.x, 2.4 + c.got * 0.3, c.z), ("VIP +$%d" if c.vip else "+$%d") % c.bought, Color("#ffd23f") if c.vip else Color("#8cff7a"), 28 + mini(10, c.got * 3))
			_update_goal()
		elif c.got == 0 and served >= GRACE and c.wait > life.patience(li):
			c.st = "leave"
			c.leg = 0
			Sfx.play("pay", 0.5)
			_float_text(Vector3(c.x, 2.4, c.z), "Too slow!", RED, 30)
			life.lost_one()
	for i in range(customers.size() - 1, -1, -1):
		var c: Dictionary = customers[i]
		if c.st != "leave":
			continue
		if c.leg == 0 and _walk_to(c, 0.7, 6.8, dt, 3.2):
			c.leg = 1
		elif c.leg == 1 and _walk_to(c, 0.2, 13.0, dt, 3.2):
			for h in c.held:
				items.erase(h)
			_free_char(c)
			customers.remove_at(i)
	# tweens
	for it in items:
		if it.t < 1.0:
			it.t = minf(1.0, it.t + dt * 5.5)
		if it.s < 1.0:
			it.s = minf(1.0, it.s + dt * 4.0)
	for i in range(bills_fly.size() - 1, -1, -1):
		var b: Dictionary = bills_fly[i]
		b.t += dt * 3.2
		if b.t >= 1.0:
			if b.value > 0:
				_add_cash(b.value)
			bills_fly.remove_at(i)
	for ki in prods.size():
		var p: Dictionary = prods[ki]
		if not prod_on(ki):
			continue
		if p.has("cells"):
			for c in p.cells:
				c.s = minf(1.0, c.s + dt * 1.6)
		if p.has("machine"):
			p.ms = minf(1.0, p.ms + dt * 3.0)
			p.bump = maxf(0.0, p.bump - dt * 5.0)
			p.machine.visible = p.ms > 0.0
			var s: float = 0.9 * (0.4 + 0.6 * clampf(p.ms, 0.0, 1.0)) * (1.0 + p.bump * 0.06)
			p.machine.scale = Vector3(s, s * (1.0 - p.bump * 0.05), s)
	save_t -= dt
	if save_t <= 0:
		save_t = 3.0
		_persist()

## Puts one more unit of a kind on its pile.
func make_unit(ki: int, from: Vector3) -> void:
	var p: Dictionary = prods[ki]
	var it := {"k": ki, "pos": from, "from": from, "t": 0.0, "s": 0.0, "where": {"type": "pile", "ki": ki, "i": p.pile.size()}}
	p.pile.append(it)
	items.append(it)
	p.bump = 1.0

func _helper_ai(h: Dictionary, dt: float) -> void:
	if h.mode == "collect":
		var ok := func(ki: int) -> bool: return ki >= 0 and prod_on(ki) and prods[ki].pile.size() > life.reserve(ki)
		if not ok.call(h.tk):
			h.tk = -1
			var best := -1e9
			for ki in kinds.size():
				if not ok.call(ki):
					continue
				var sc: float = prods[ki].pile.size() * 10.0 - Vector2(kinds[ki].x - h.x, kinds[ki].z - h.z).length()
				if sc > best:
					best = sc
					h.tk = ki
		if h.stack.size() >= 4 or (h.tk < 0 and not h.stack.is_empty()):
			h.mode = "deliver"
			h.tk = -1
		elif h.tk >= 0:
			var k: Dictionary = kinds[h.tk]
			var tx: float = k.x + h.off * 0.5
			var tz: float = k.z + 0.8
			var d := Vector2(tx - h.x, tz - h.z)
			var l := d.length()
			_move_char(h, d.x / l if l > 0.2 else 0.0, d.y / l if l > 0.2 else 0.0, helper_speed(), dt)
			h.pt -= dt
			if h.pt <= 0 and _pick(h, 4):
				h.pt = 0.15
		else:
			_move_char(h, 0, 0, 0, dt)
	elif work.wants(h, 7) >= 0:
		# a machine runs low on what the helper carries: it goes there before the counter
		var ip: Vector2 = work.input_pos(work.wants(h, 7))
		var d := Vector2(ip.x + h.off * 0.4 - h.x, ip.y - h.z)
		var l := d.length()
		_move_char(h, d.x / l if l > 0.4 else 0.0, d.y / l if l > 0.4 else 0.0, helper_speed(), dt)
		h.pt -= dt
		if h.pt <= 0 and work.put(h):
			h.pt = 0.12
		if h.stack.is_empty():
			h.mode = "collect"
	else:
		var dp := DROP2 if (has("stall") and table_stack.size() >= 24) else DROP
		var d := Vector2(dp.x + h.off * 0.6 - h.x, dp.y - 0.2 - h.z)
		var l := d.length()
		_move_char(h, d.x / l if l > 0.5 else 0.0, d.y / l if l > 0.5 else 0.0, helper_speed(), dt)
		h.pt -= dt
		if h.pt <= 0 and _drop(h):
			h.pt = 0.12
		if h.stack.is_empty() or (l < 0.6 and table_stack.size() >= table_cap()):
			h.mode = "collect"

# ================================================================ drawing
func _draw(dt: float) -> void:
	# crops sway
	for ki in prods.size():
		var p: Dictionary = prods[ki]
		if not p.has("cells"):
			continue
		var on := prod_on(ki)
		for mi in p.crops:
			var mm: MultiMesh = mi.multimesh
			var local: Transform3D = mi.get_meta("local")
			mm.visible_instance_count = 36
			for i in p.cells.size():
				var c: Dictionary = p.cells[i]
				var s: float = (c.s * (1.0 + sin(time * 2.0 + c.ph) * 0.03)) if on else 0.0
				var b := Basis(Vector3.UP, c.ry).rotated(Vector3.FORWARD, sin(time * 1.5 + c.ph) * 0.06).scaled(Vector3.ONE * maxf(s, 0.0001))
				mm.set_instance_transform(i, Transform3D(b, Vector3(c.x, 0.2, c.z)) * local)
	# goods
	var counts := []
	counts.resize(kinds.size())
	counts.fill(0)
	for it in items:
		var to := _item_target(it)
		var e := 1.0 - pow(1.0 - it.t, 3.0) if it.t < 1.0 else 1.0
		it.pos = it.from.lerp(to, e)
		if it.t < 1.0:
			it.pos.y += sin(it.t * PI) * 1.2
		var n: int = counts[it.k]
		if n >= MAX_ITEMS:
			continue
		counts[it.k] = n + 1
		var sc: float = 0.3 + it.s * 0.7 if it.s < 1.0 else 1.0
		if it.where.type in ["hands", "cust", "car", "trough", "machine"]:
			sc *= lerpf(1.0, HOLD_SIZE, clampf(it.t, 0.0, 1.0))
		var tr := Transform3D(Basis(Vector3.UP, _item_yaw(it)).scaled(Vector3.ONE * sc), it.pos)
		for mi in item_mm[it.k]:
			(mi.multimesh as MultiMesh).set_instance_transform(n, tr * (mi.get_meta("local") as Transform3D))
	for ki in kinds.size():
		for mi in item_mm[ki]:
			(mi.multimesh as MultiMesh).visible_instance_count = counts[ki]
	# bills: pile + flying
	var b := 0
	var pile_n := mini(40, ceili(pile_amount / 3.0))
	var mats := []
	for i in pile_n:
		var l := i / 4
		var c := i % 4
		mats.append(Transform3D(Basis(Vector3.UP, fmod(c * 0.37, 0.3) - 0.15), Vector3(MONEY.x - 0.34 + (c % 2) * 0.68, 0.14 + l * 0.065, MONEY.y - 0.2 + (c / 2) * 0.4)))
	for bl in bills_fly:
		var to: Vector3 = Vector3(player.x, 1.2, player.z) if bl.to is String else bl.to
		var p: Vector3 = bl.from.lerp(to, bl.t)
		p.y += sin(bl.t * PI) * 1.3
		mats.append(Transform3D(Basis.from_euler(Vector3(bl.r + bl.t * 6.0, bl.r, 0)).scaled(Vector3.ONE * 0.8), p))
	mats.append_array(life.note_transforms())
	for mi in bill_mm:
		var mm: MultiMesh = mi.multimesh
		var local: Transform3D = mi.get_meta("local")
		b = mini(mats.size(), mm.instance_count)
		for i in b:
			mm.set_instance_transform(i, mats[i] * local)
		mm.visible_instance_count = b
	# characters
	for ch in chars:
		_animate(ch, dt)
	for c in customers:
		c.root.position = Vector3(c.x, 0.03, c.z)
		c.root.rotation.y = c.yaw
	# pads
	for t in tiles:
		t.node.visible = false
	for r in reps:
		r.node.visible = false
	if state == "play" or state == "ready":
		for t in _active_pads():
			if not t.get("shown", false):
				t.shown = true
				t.pop = 0.0 if state == "play" else 1.0
				if state == "play":
					Sfx.play("newpad")
					_float_text(Vector3(t.x, 0.6, t.z), "New", Color("#8cff7a"), 28)
			t.pop = minf(1.0, t.get("pop", 1.0) + dt * 2.2)
			var aff: bool = cash >= t.left or is_same(t, pad_on)
			if aff != t.aff:
				t.aff = aff
				t.pmat.set_shader_parameter("lit", 1.0 if aff else 0.55)
				t.title.modulate = Color("#fffaf0") if aff else Color("#fffaf0", 0.9)
				t.price.modulate = Color("#fffbe8") if aff else Color("#f0e8da")
				t.price.outline_modulate = Color("#1d6b2a") if aff else Color("#5a1d2a")
			var pe := _ease_back(t.pop)
			t.node.visible = true
			t.node.position = Vector3(t.x, 0.0, t.z)
			var on := _near(player, t.x, t.z, 0.95 * t.size)
			var s: float = (1.06 + sin(time * 12.0) * 0.02 if on else (1.0 + sin(time * 3.0) * 0.025 if t.aff else 0.9)) * t.size * pe
			t.node.scale = Vector3(s, maxf(pe, 0.01), s)
	life.draw(dt)
	work.draw(dt)
	_draw_arrow()
	_draw_critters(dt)
	if mill_wheel:
		mill_wheel.rotation.z += dt * (0.9 if theme.id == "farm" else 0.45)
	if dust:
		dust.emitting = state == "play" and Vector2(player.vx, player.vz).length() > 2.0

	# production bars visibility
	for ki in prods.size():
		prods[ki].track.visible = prod_on(ki)
	# MAX over the stack and STALL FULL over the counter
	var full: bool = player.stack.size() >= cap()
	max_lbl.visible = full and state == "play"
	if full:
		var top := _hold_slot(player, HOLD_ROWS - 1) + Vector3(0, 0.25, 0)
		max_lbl.position = cam.unproject_position(top + Vector3(0, 0.35, 0)) - max_lbl.size / 2.0
	var tf := table_stack.size() >= table_cap() and state == "play"
	full_lbl.visible = tf
	if tf:
		full_lbl.position = cam.unproject_position(Vector3(TABLE.x, 2.4 + 2.0 * STEP, TABLE.y)) - full_lbl.size / 2.0

func _camera(dt: float) -> void:
	if player.is_empty():
		return
	# follow the player and look a little ahead; near the fences the view leans back into the yard,
	# but never by more than CAM_LEAN, so the player always stays well inside the screen
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r in _zone_rects_open():
		lo = Vector2(minf(lo.x, r.position.x), minf(lo.y, r.position.y))
		hi = Vector2(maxf(hi.x, r.end.x), maxf(hi.y, r.end.y))
	var mid := (lo + hi) / 2.0
	var room := ((hi - lo) / 2.0 - CAM_VIEW * zoom).max(Vector2.ZERO)
	var me := Vector2(player.x, player.z)
	var look := (me + Vector2(player.vx, player.vz) * 0.22).clamp(mid - room, mid + room)
	look = look.clamp(me - CAM_LEAN, me + CAM_LEAN)
	if life.loading():
		look = FarmData.LOAD + Vector2(-0.3, 1.5)  # show the vehicle outside the fence, too
	var target := Vector3(look.x, 0, look.y)
	var rate := 5.0
	if focus_t > 0.0:
		focus_t -= dt
		# show the new area, but hand the camera back as soon as the player walks off
		if joy.length() > 0.2 and focus_t < 1.5:
			focus_t = 0.0
		target = focus
		rate = 2.5
	cam_t = cam_t.lerp(target, 1.0 - exp(-rate * dt))
	var off := Vector3.ZERO
	var roll := 0.0
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - 1.3 * dt)
		shake_t += dt * 30.0
		var s := trauma * trauma
		off = Vector3(0.22 * s * sin(shake_t * 1.7), 0.15 * s * sin(shake_t * 2.3), 0)
		roll = 0.008 * s * sin(shake_t * 1.1)
	cam.position = cam_t + CAM_OFF * zoom + off
	cam.look_at(cam_t, Vector3.UP)
	cam.rotation.z += roll

func _ease_back(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)

## The bouncing arrow: first a tutorial (pile, counter, cash), later the cheapest pad you can pay for.
func _draw_arrow() -> void:
	var tgt = null
	var h := 2.1
	if state == "play":
		if nbuy() == 0 and served < 3:
			if player.stack.is_empty() and table_stack.size() < 3:
				tgt = Vector2(kinds[0].x, kinds[0].z)
				h = 1.8
			elif not player.stack.is_empty():
				tgt = DROP
				h = 2.6
			elif pile_amount > 0:
				tgt = MONEY
		else:
			var a = life.arrow_target()
			if a == null:
				a = work.arrow_target()
			if a != null:
				tgt = a[0]
				h = a[1]
		if tgt == null:
			var best = null
			for t in _active_pads():
				if t.left <= cash and (best == null or t.left < best.left):
					best = t
			if best != null:
				tgt = Vector2(best.x, best.z)
			elif pile_amount >= 25:
				tgt = MONEY
	if tgt == null or _near(player, tgt.x, tgt.y, 1.4):
		arrow.visible = false
		return
	arrow.visible = true
	arrow.position = Vector3(tgt.x, h + absf(sin(time * 4.0)) * 0.35, tgt.y)

# ================================================================ life and effects
func _spawn_critters(zone_id: String, n: int) -> void:
	var r: Rect2 = FarmData.ZONES[zone_id]
	if zone_id == "core":
		r = Rect2(-7, 4.8, 16, 3.2)
	for i in n:
		var node := _inst(theme.critter, Vector3.ZERO, 1.0, 0.0)
		var c := {"node": node, "home": r, "x": randf_range(r.position.x + 0.5, r.end.x - 0.5), "z": randf_range(r.position.y + 0.5, r.end.y - 0.5),
			"y": 0.0, "st": "idle", "t": randf() * 3.0, "tx": 0.0, "tz": 0.0, "yaw": randf() * TAU, "ph": randf() * 10.0, "d0": 1.0}
		if theme.critter_kind == "fly":
			# small birds of many parts: a soft spot on the ground instead of a real shadow
			for m in node.find_children("*", "GeometryInstance3D", true, false):
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.spot = Look.contact_shadow(self, Vector2(0.42, 0.42), 0.5)
		critters.append(c)

func _draw_critters(dt: float) -> void:
	var fly: bool = theme.critter_kind == "fly"
	for c in critters:
		var near := not player.is_empty() and _near(player, c.x, c.z, 1.7)
		if near and c.st != "fly" and c.st != "flee":
			var away := Vector2(c.x - player.x, c.z - player.z).normalized()
			var r: Rect2 = c.home
			var dest := Vector2(c.x, c.z) + away * (6.0 if fly else 2.5)
			c.tx = clampf(dest.x, r.position.x + 0.4, r.end.x - 0.4)
			c.tz = clampf(dest.y, r.position.y + 0.4, r.end.y - 0.4)
			c.st = "fly" if fly else "flee"
			c.d0 = maxf(0.5, Vector2(c.tx - c.x, c.tz - c.z).length())
		if c.st == "idle":
			c.t -= dt
			c.node.rotation.x = maxf(0.0, sin(time * 7.0 + c.ph)) * 0.5
			if c.t <= 0.0:
				var r: Rect2 = c.home
				c.tx = clampf(c.x + randf_range(-2.5, 2.5), r.position.x + 0.4, r.end.x - 0.4)
				c.tz = clampf(c.z + randf_range(-2.5, 2.5), r.position.y + 0.4, r.end.y - 0.4)
				c.st = "walk"
		else:
			var sp: float = 0.7 if c.st == "walk" else (3.2 if c.st == "flee" else 5.0)
			var d := Vector2(c.tx - c.x, c.tz - c.z)
			var l := d.length()
			c.node.rotation.x = 0.0
			if l < 0.08:
				c.st = "idle"
				c.t = randf_range(1.0, 4.0)
				c.y = 0.0
			else:
				var stp := minf(l, sp * dt)
				c.x += d.x / l * stp
				c.z += d.y / l * stp
				c.yaw = lerp_angle(c.yaw, atan2(-d.x, -d.y), minf(1.0, dt * 10.0))
				c.ph += dt * 14.0
				if c.st == "fly":
					var f: float = 1.0 - l / c.d0
					c.y = sin(clampf(f, 0.0, 1.0) * PI) * 2.4
				else:
					c.y = absf(sin(c.ph)) * 0.06
		c.node.position = Vector3(c.x, c.y, c.z)
		if c.has("spot"):
			c.spot.position = Vector3(c.x, 0.04, c.z)
		c.node.rotation.y = c.yaw

func _make_dust() -> void:
	dust = CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	m.material = mat
	dust.mesh = m
	dust.amount = 18
	dust.lifetime = 0.55
	dust.local_coords = false
	dust.emitting = false
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 40.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 0.9
	dust.gravity = Vector3(0, 0.6, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	dust.scale_amount_curve = curve
	var g := Gradient.new()
	var dc: Color = {"farm": Color("#d9b68a"), "deli": Color("#e0d8cc"), "diner": Color("#efe2c4"), "harbor": Color("#d8d2c4"), "sawmill": Color("#d2ab78")}.get(theme.id, theme.get("dust", Color("#d9b68a")))
	g.set_color(0, Color(dc, 0.75))
	g.set_color(1, Color(dc, 0.0))
	dust.color_ramp = g
	dust.position.y = 0.1
	player.root.add_child(dust)

func _confetti(at: Vector3, n: int) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.12, 0.02, 0.18)
	m.material = Look.confetti_mat()
	p.mesh = m
	p.amount = n
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 55.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.particle_flag_rotate_y = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color("#ff5a6e"), Color("#ffd23f"), Color("#5fd35a"), Color("#3d8bea"), Color("#c46bff")])
	p.color_initial_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)

# ================================================================ feel
func _buzz(ms: int) -> void:
	var now := Time.get_ticks_msec()
	if now - last_buzz < 45:
		return
	last_buzz = now
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func _feel(t: float, ms: int) -> void:
	trauma = minf(1.0, trauma + t)
	_buzz(ms)

func _add_cash(v: int) -> void:
	cash += v
	earned += v
	_show_cash()
	_buzz(6)
	Sfx.play("cash", 1.0 + randf() * 0.2)
	var tw := create_tween()
	cash_lbl.pivot_offset = cash_lbl.size / 2.0
	tw.tween_property(cash_lbl, "scale", Vector2(1.18, 1.18), 0.07)
	tw.tween_property(cash_lbl, "scale", Vector2.ONE, 0.12)

func _fly_bill(from: Vector3, to, value: int) -> void:
	if bills_fly.size() >= BILL_MAX:
		if value > 0:
			_add_cash(value)
		return
	bills_fly.append({"from": from, "to": to, "t": 0.0, "value": value, "r": randf() * TAU})

# ================================================================ ui
func _style(bg: Color, radius := 24, shadow := true) -> StyleBoxFlat:
	return UI.style(bg, radius, shadow)

func _label(text: String, size: int, c := TEXT, bold := true, shadow := false) -> Label:
	return UI.label(text, size, c, bold, shadow)

func _chip(bg := SURFACE) -> PanelContainer:
	return UI.chip(bg)

func _dot(c: Color, size: float, text := "") -> Control:
	return UI.dot(c, size, text)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var top_pad := UI.top_pad()
	# top row: level, cash, time
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = top_pad
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)
	row.add_child(UI.pause_button(self))
	var lv_p := _chip()
	var lv_box := VBoxContainer.new()
	lv_box.add_theme_constant_override("separation", -6)
	lv_box.add_child(_label("Level", 18, MUTED, false))
	lv_box.add_child(_label(str(lvl), 34))
	lv_p.add_child(lv_box)
	lv_p.custom_minimum_size = Vector2(104, 0)
	row.add_child(lv_p)
	var cash_p := _chip()
	cash_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cash_row := HBoxContainer.new()
	cash_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cash_row.add_theme_constant_override("separation", 12)
	cash_row.add_child(_dot(GOLD, 40, "$"))
	cash_lbl = _label("0", 44)
	cash_row.add_child(cash_lbl)
	cash_p.add_child(cash_row)
	row.add_child(cash_p)
	clock_panel = _chip()
	var clock_box := VBoxContainer.new()
	clock_box.add_theme_constant_override("separation", -6)
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 3)
	star_row.custom_minimum_size = Vector2(0, 25)
	for i in 3:
		var s: Control = life._star(20)
		clock_stars.append(s)
		star_row.add_child(s)
	clock_box.add_child(star_row)
	clock_lbl = _label("0:00", 34)
	clock_box.add_child(clock_lbl)
	clock_panel.add_child(clock_box)
	clock_panel.custom_minimum_size = Vector2(120, 0)
	row.add_child(clock_panel)
	life.build_ui(root, top_pad + 104)
	# hint toast at the bottom
	var hp := _chip(Color(INK, 0.86))
	hp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hp.offset_top = -150
	hp.offset_bottom = -90
	hint_lbl = _label("", 24, Color.WHITE, false)
	hp.add_child(hint_lbl)
	hp.modulate.a = 0.0
	root.add_child(hp)
	hint_lbl.set_meta("panel", hp)
	# floating joystick: a thin ring and a see-through knob
	joy_base = Panel.new()
	var jb := StyleBoxFlat.new()
	jb.bg_color = Color(1, 1, 1, 0.0)
	jb.set_corner_radius_all(80)
	jb.corner_detail = 16
	jb.border_color = Color(1, 1, 1, 0.38)
	jb.set_border_width_all(4)
	jb.anti_aliasing_size = 1.2
	joy_base.add_theme_stylebox_override("panel", jb)
	joy_base.size = Vector2(150, 150)
	joy_base.visible = false
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joy_base)
	joy_knob = Panel.new()
	var jk := StyleBoxFlat.new()
	jk.bg_color = Color(1, 1, 1, 0.55)
	jk.set_corner_radius_all(40)
	jk.corner_detail = 12
	jk.anti_aliasing_size = 1.2
	joy_knob.add_theme_stylebox_override("panel", jk)
	joy_knob.size = Vector2(60, 60)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.add_child(joy_knob)
	max_lbl = _tag("Full", RED)
	root.add_child(max_lbl)
	full_lbl = _tag("Counter full", RED)
	root.add_child(full_lbl)
	_show_cash()
	_star_gone()

## A small coloured pill that floats over the world (Full, Counter full).
func _tag(text: String, c: Color) -> Control:
	var p := _chip(c)
	var st: StyleBoxFlat = p.get_theme_stylebox("panel")
	st.content_margin_top = 4
	st.content_margin_bottom = 6
	st.content_margin_left = 14
	st.content_margin_right = 14
	p.add_child(_label(text, 22, INK))
	p.visible = false
	return p

func _hint(text: String, hold := 5.0) -> void:
	var hp: Control = hint_lbl.get_meta("panel")
	hint_lbl.text = text
	hp.reset_size()
	hp.offset_left = -hp.size.x / 2.0
	hp.offset_right = hp.size.x / 2.0
	var tw := create_tween()
	tw.tween_property(hp, "modulate:a", 1.0, 0.25)
	tw.tween_interval(hold)
	tw.tween_property(hp, "modulate:a", 0.0, 0.4)

func _show_cash() -> void:
	cash_lbl.text = _money(int(cash))

func _money(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

func _update_goal() -> void:
	_show_clock()
	life.refresh()

func _show_clock() -> void:
	var t := ceili(maxf(0.0, t_left))
	clock_lbl.text = "%d:%02d" % [t / 60, t % 60]

## The stars over the clock show what the level is worth if it ends now.
func _star_gone() -> void:
	stars_shown = stars_now()
	for i in 3:
		clock_stars[i].modulate = Color.WHITE if i < stars_shown else Color(0.3, 0.32, 0.42)
	if state == "play":
		Sfx.play("pay", 0.6)
		_hint("%d star%s left. Hurry up!" % [stars_shown, "" if stars_shown == 1 else "s"], 3.0)

func stars_now() -> int:
	var used := TIME - t_left
	return 3 if used <= PAR else (2 if used <= PAR * FarmData.TWO_STARS else 1)

func _float_text(world: Vector3, text: String, c: Color, size := 30) -> void:
	var l := _label(text, size, c, true, true)
	ui.add_child(l)
	l.reset_size()
	l.position = cam.unproject_position(world) - l.size / 2.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 90, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)

## A toast under the goal card, e.g. when a new area opens.
func _banner(title: String, sub: String) -> void:
	var p := _chip()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_dot(GREEN, 44, "+"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	var t := _label(title, 20, MUTED, false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(t)
	var s := _label(sub, 32)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(s)
	row.add_child(col)
	p.add_child(row)
	ui.add_child(p)
	p.reset_size()
	var vw := get_viewport().get_visible_rect().size.x
	var y := 372.0
	p.position = Vector2((vw - p.size.x) / 2.0, y - 30)
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position:y", y, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(2.0)
	tw.chain().tween_property(p, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(p.queue_free)

func _stat(name: String, value: String) -> Control:
	return UI.stat_tile(name, value)

func _stars(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 64)
	c.draw.connect(func() -> void:
		for i in 3:
			var ctr := Vector2(c.size.x / 2.0 + (i - 1) * 76.0, 32.0 + (6.0 if i != 1 else 0.0))
			var pts := PackedVector2Array()
			for k in 10:
				var r := 28.0 if k % 2 == 0 else 12.5
				var a := -PI / 2.0 + k * PI / 5.0
				pts.append(ctr + Vector2(cos(a), sin(a)) * r)
			c.draw_colored_polygon(pts, GOLD if i < n else UI.TRACK))
	return c

## The special rule of a level, on the start card.
func _rule_row(t: Dictionary) -> Control:
	var p := PanelContainer.new()
	var st := _style(UI.TILE, 20, false)
	st.border_color = GOLD
	st.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	for d in [["Today: " + t.name, 28, GOLD, true], [t.text, 22, TEXT, false]]:
		var l := _label(d[0], d[1], d[2], d[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	return p

## Bottom sheet for the start, win and lose screens.
func _show_card(kind: String, info := {}) -> void:
	if card:
		card.queue_free()
	card = PanelContainer.new()
	var st := _style(SURFACE_SOLID, 36)
	st.content_margin_left = 32
	st.content_margin_right = 32
	st.content_margin_top = 30
	st.content_margin_bottom = 34
	st.shadow_size = 30
	st.shadow_color = Color(0, 0, 0, 0.45)
	card.add_theme_stylebox_override("panel", st)
	card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 20
	card.offset_right = -20
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -UI.bottom_pad()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	var cap := ""
	var title := ""
	var body := ""
	var btn := ""
	var btn_col := UI.accent()
	var stats := []
	match kind:
		"ready":
			cap = "Level %d" % lvl
			title = theme.name
			body = "Meet all the goals before the clock runs out. The faster you are, the more stars you get."
			for q in life.goals:
				stats.append([life.goal_text(q), life.goal_num(q).replace("/", " / ")])
			if life.tries > 0 and served == 0:
				body = "Another try, this time with %d seconds more." % int(PAR * FarmData.MERCY * life.tries)
			btn = "Play" if served == 0 else "Continue"
		"lose":
			cap = "Level %d" % lvl
			title = "Out of time"
			body = "The level starts again. Your upgrades and stars stay with you, and you get a little more time."
			for q in life.goals:
				stats.append([life.goal_text(q), life.goal_num(q).replace("/", " / ")])
			btn = "Try again"
		"win":
			cap = "Level %d complete" % lvl
			title = "Well done!"
			stats = [["Time used", info.get("used", "")], ["Stars earned", "+%d" % life.stars_won], ["Next", info.get("next", "")]]
			btn = "Choose where to go" if lvl + 1 >= FarmData.MAP_FROM else "Next level"
	var cl := _label(cap, 22, MUTED, false)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(cl)
	var tl := UI.title(title, 84)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(tl)
	if kind == "win":
		vb.add_child(_stars(int(info.get("stars", 1))))
	if body != "":
		var bl := _label(body, 24, MUTED, false)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.custom_minimum_size = Vector2(600, 0)
		vb.add_child(bl)
	if kind == "ready" and not life.twist.is_empty():
		vb.add_child(_rule_row(life.twist))
	var sr := GridContainer.new()
	sr.columns = 2 if stats.size() == 4 else 3
	sr.add_theme_constant_override("h_separation", 12)
	sr.add_theme_constant_override("v_separation", 12)
	for s in stats:
		sr.add_child(_stat(s[0], s[1]))
	vb.add_child(sr)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	vb.add_child(gap)
	var b := Button.new()
	b.text = btn
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 36)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, INK)
	for s in ["normal", "hover", "pressed", "focus"]:
		var bs := _style(btn_col.darkened(0.12) if s == "pressed" else btn_col, 26, false)
		bs.content_margin_top = 22
		bs.content_margin_bottom = 24
		b.add_theme_stylebox_override(s, bs)
	b.custom_minimum_size = Vector2(0, 100)
	b.pressed.connect(_on_card_button.bind(kind))
	var grow := UI.button("Grow your farm   %d" % life.stars, GOLD, INK, 88)
	grow.icon = life.star_icon()
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		grow.add_theme_color_override(c, INK)
	grow.pressed.connect(func() -> void:
		Sfx.play("click")
		life.show_perks(func() -> void: grow.text = "Grow your farm   %d" % life.stars))
	vb.add_child(grow)
	if lvl >= FarmData.MAP_FROM and (kind == "lose" or (kind == "ready" and served == 0 and nbuy() == 0)):
		var other := UI.button("Choose another business", UI.TILE, TEXT, 88)
		other.pressed.connect(func() -> void:
			Sfx.play("click")
			life.show_map(theme.id, _go_to))
		vb.add_child(other)
	vb.add_child(b)
	# dim the game behind the sheet
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.045, 0.07, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.add_child(card)
	ui.add_child(dim)
	card.set_meta("dim", dim)
	b.grab_focus.call_deferred()
	card.modulate.a = 0.0
	var this_card := card
	await get_tree().process_frame
	if this_card != card:
		return
	var y0 := card.position.y
	card.position.y = y0 + 60
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "position:y", y0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	if kind != "ready":
		dim.modulate.a = 0.0
		tw.tween_property(dim, "modulate:a", 1.0, 0.3)

func _close_card() -> void:
	if card:
		var dim: Node = card.get_meta("dim")
		dim.queue_free()
		card = null

func _on_card_button(kind: String) -> void:
	Sfx.play("click")
	match kind:
		"win" when lvl + 1 >= FarmData.MAP_FROM:
			life.show_map(seen.back(), _go_to)
		"ready":
			_close_card()
			state = "play"
			_hint("Drag anywhere to walk, follow the arrow", 5.0)
			life.refresh()
		_:
			Loader.again()

## The player picked a business on the map: it becomes the next level (or this one, when nothing is sold yet).
func _go_to(id: String) -> void:
	if not finished:
		came_from = seen.filter(func(s): return s != theme.id or life.rank(s) > 0)
		if id == theme.id: # stay here
			Loader.again()
			return
	seen = came_from
	seen.erase(id)
	seen.append(id)
	life.save_progress(lvl + 1 if finished else lvl)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	finished = true # nothing of this level is saved any more
	Loader.again()

## The clock ran out: this level starts from the beginning, upgrades and stars stay.
func _level_lost() -> void:
	t_left = 0.0
	_show_clock()
	state = "end"
	_release_joy()
	life.level_over()
	_set_anim(player, "idle")
	Sfx.run(0.0)
	Sfx.play("lose")
	_buzz(60)
	life.tries = mini(life.tries + 1, FarmData.MERCY_MAX)
	life.save_progress(lvl)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_show_card("lose")

func _level_done() -> void:
	finished = true
	life.tries = 0
	state = "end"
	_release_joy()
	life.level_over()
	_set_anim(player, "cheer")
	_feel(0.8, 60)
	Sfx.play("win")
	_confetti(Vector3(player.x, 1.5, player.z), 120)
	var used := TIME - t_left
	var stars := stars_now()
	life.add_stars(stars)
	life.rank_up(theme.id)
	came_from = seen.duplicate()
	var next: Dictionary = FarmData.next_theme(theme.id, seen)
	seen.append(next.id)
	life.save_progress(lvl + 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_show_card("win", {"stars": stars, "used": "%d:%02d" % [int(used) / 60, int(used) % 60], "next": next.name})

# ================================================================ input: floating joystick
## A new touch always takes the joystick over. If the browser swallowed the end of the last touch
## (a system gesture, a notification), the old finger must not keep steering for ever.
func _unhandled_input(event: InputEvent) -> void:
	if state != "play" or not event is InputEventScreenTouch or not event.pressed:
		return
	joy_on = true
	joy_id = event.index
	joy_origin = event.position
	joy = Vector2.ZERO
	joy_base.visible = true
	_place_joy(Vector2.ZERO)

## Moves and releases are read before the interface sees them: a finger lifted over a button or a card
## would otherwise never reach the joystick.
func _input(event: InputEvent) -> void:
	if not joy_on:
		return
	if event is InputEventScreenTouch and not event.pressed and event.index == joy_id:
		_release_joy()
	elif event is InputEventScreenDrag and event.index == joy_id:
		var d: Vector2 = event.position - joy_origin
		if d.length() > JOY_R:
			# the ring trails the finger, so a turn answers at once however far the finger has travelled
			joy_origin = event.position - d.normalized() * JOY_R
			d = d.normalized() * JOY_R
		var l := d.length() / JOY_R
		joy = Vector2.ZERO if l < JOY_DEAD else d.normalized() * (l - JOY_DEAD) / (1.0 - JOY_DEAD)
		_place_joy(d)

func _place_joy(d: Vector2) -> void:
	joy_base.position = joy_origin - joy_base.size / 2.0
	joy_knob.position = (joy_base.size - joy_knob.size) / 2.0 + d

func _release_joy() -> void:
	joy_on = false
	joy = Vector2.ZERO
	joy_base.visible = false

# ================================================================ test hooks
func debug_state() -> Dictionary:
	return {"state": state, "cash": cash, "served": served, "stack": player.stack.size(), "table": table_stack.size(), "helpers": helpers.size(), "items": items.size(), "customers": customers.size(), "t_left": t_left}
