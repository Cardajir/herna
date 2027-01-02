## Zombie Squad: break through the horde. Lead a squad up a street full of zombies; everybody fires on their own, the
## thumb only steers. Gates and crates ask for a choice, every level-up brings a new power, kills charge an air strike,
## and a boss waits at the end whose blows can be dodged. Coins buy lasting upgrades between runs.
## Numbers and words: squad_data.gd, scenery: squad_street.gd, what is on the screen: squad_hud.gd, people: horde.gd.
extends GameBase

const SAVE := "user://squad.json"
const HALF := 3.3          # how far from the middle of the road the squad can stand
const SHOWN := 60          # soldiers drawn; a bigger squad hits harder instead
const MOST := 520          # zombies on the street at once
const PERSON := 0.92
const CAM := Vector3(0, 6.1, 5.6)
const CAM_AHEAD := 6.6
const PICKS := [0.035, 0.11, 0.21, 0.33, 0.47, 0.62, 0.79] # share of all experience on the street for each power
const STREAKS := {30: "On a roll", 80: "Rampage", 160: "Unstoppable", 300: "Massacre"}

class Man:
	var p := Vector3.ZERO
	var ph := 0.0

class Zed:
	var kind := "walker"
	var model := 0
	var x := 0.0
	var z := 0.0
	var hp := 1.0
	var full := 1.0
	var ph := 0.0
	var flash := 0.0
	var size := 1.0
	var r := 0.42
	var speed := 1.0
	var side := 1.0
	var push := 0.0
	var act := 0.0     # time left in a blow or a spit
	var wait := 0.0
	var burn := 0.0

class Shot:
	var x := 0.0
	var y := 1.05
	var z := 0.0
	var vx := 0.0
	var vz := 0.0
	var dmg := 1.0
	var left := 30.0   # metres it still flies
	var pierce := 0
	var last: Zed

class Body: # somebody who is down
	var model := 0
	var clip := "die_back"
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var t := 0.0
	var turn := 0.0
	var roll := 0.0
	var spin := 0.0
	var size := 1.0
	var burnt := 0.0

class Shell: # things thrown in an arc or flying at a target
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var t := 0.0
	var time := 1.0
	var high := 2.0
	var what := ""
	var r := 1.5
	var dmg := 1.0

class Zone: # a mark on the road where a blow is about to land, or a pool of acid
	var node: MeshInstance3D
	var x := 0.0
	var z := 0.0
	var w := 2.0       # width, or radius of a circle
	var d := 0.0       # depth of a box; 0 is a circle
	var t := 0.0
	var warn := 1.0
	var acid := 0.0    # seconds the pool stays afterwards
	var share := 0.6   # of the soldiers inside that fall
	var bite := 0.0

var save := {}
var lvl := 1
var coins := 0
var earned := 0
var state := "ready"     # ready, run, pick, boss, won, lost
var rng := RandomNumberGenerator.new()
var t := 0.0
var stop := 0.0          # a moment of stillness after a hard blow
var slow := 0.0          # seconds of slow motion left
# squad
var n := 5
var cx := 0.0
var cz := 0.0
var want_x := 0.0
var speed := 0.0
var men: Array[Man] = []
var weapon := "rifle"
var weapon_lvl := 0
var run_rate := 1.0      # bonuses of this run
var run_dmg := 1.0
var powers := {}
var fire_acc := 0.0
var shots: Array[Shot] = []
var timers := {}
# zombies
var zeds: Array[Zed] = []
var rows := {}           # row of one metre -> zombies in it
var bodies: Array[Body] = []
var tough := 1.0
var course := []
var next := 0
var end_at := 300.0
var xp := 0.0
var xp_all := 1.0
var picks := 0
var kills := 0
var streak := 0
var streak_t := 0.0
var charge := 0.0
# things on the road
var gates := []
var crates := []
var rescues := []
var barrels := []
var shells: Array[Shell] = []
var zones: Array[Zone] = []
var spare_zones: Array[MeshInstance3D] = []
var raid := -1.0
var raid_bombs := []
# boss
var boss := {}
var boss_info := {}
# things that are drawn
var street: SquadStreet
var fx: Fx
var hud: SquadHud
var people: Array[Horde] = []
var soldiers: Horde
var boss_look: Horde
var kinds := {}
var shot_mm: MultiMesh
var shot_mat: StandardMaterial3D
var blobs: MultiMesh
var count_lbl: Label3D
var drones: Array[Node3D] = []
var jet: Node3D
var coin_lbl: Label
var panel: Control
var touch = null         # the finger that steers; null when none does
var touch_x := 0.0
var fear := 0.0

func _ready() -> void:
	save = load_json(SAVE)
	lvl = maxi(1, int(save.get("lvl", 1)))
	coins = int(save.get("coins", 0))
	rng.seed = lvl * 51 + 5
	tough = SquadData.tough(lvl)
	boss_info = SquadData.boss(lvl)
	palette(Color("#b9d8e6"), Color("#3d4f7a"))
	setup(Color("#2b3b4f"), CAM, Vector3(0, 0, -CAM_AHEAD), 52.0)
	cam.far = 170.0
	coin_lbl = hud_chip("Coins", str(coins), 130)
	hud = SquadHud.new()
	ui.add_child(hud)
	ui.move_child(hud, 0)
	hud.strike.connect(strike)
	hud.picked.connect(_picked)
	hud.boss_name = boss_info.name
	street = SquadStreet.make(self, SquadData.place(lvl).id, lvl)
	course = SquadData.course(lvl)
	end_at = course[-1].at
	xp_all = 0.0
	for c in course:
		if c.type == "wave":
			for k in c.who:
				xp_all += SquadData.KINDS[k].xp * int(c.who[k])
	_people()
	_shots_and_shadows()
	fx = Fx.make(self, cam)
	count_lbl = Label3D.new()
	count_lbl.font = UI.FONT
	count_lbl.font_size = 96
	count_lbl.pixel_size = 0.0085
	count_lbl.outline_size = 26
	count_lbl.outline_modulate = Color("#0b2c63")
	count_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count_lbl.no_depth_test = true
	count_lbl.render_priority = 4
	count_lbl.outline_render_priority = 3
	add_child(count_lbl)
	for i in 3:
		var d: Node3D = (load(W + "gun_drone.glb") as PackedScene).instantiate()
		d.visible = false
		add_child(d)
		drones.append(d)
	jet = (load(W + "jet.glb") as PackedScene).instantiate()
	jet.visible = false
	jet.scale = Vector3.ONE * 1.5
	add_child(jet)
	if _up("strike") > 0:
		charge = minf(0.6, 0.12 * _up("strike"))
	_set_n(_start_n())
	_start_panel()
	_later()
	_course() # the first gates and zombies already stand in the distance
	_draw_all(0.0)
	hud.refresh()

## Models that only come during the march are loaded with the rest, so nothing stops for them later.
func _later() -> void:
	var store := Node3D.new()
	store.visible = false
	add_child(store)
	for m in ["mil_crate", "barrier", "Barrel_01"]:
		store.add_child(Look.real(m, 1.0))
	_zone(0, 0, 1.0, 0.0, 1.0)
	spare_zones.append(zones[0].node)
	zones[0].node.visible = false
	zones.clear()

func _people() -> void:
	soldiers = Horde.make(self, "soldier", SHOWN + 14, 20, Color(1.12, 1.05, 1.02))
	for k in SquadData.WALKERS:
		kinds[k] = people.size()
		people.append(Horde.make(self, k, 22, 110, Color(1.18, 1.18, 1.15)))
	for k in ["runner", "brute", "bomber", "spitter"]:
		kinds[k] = people.size()
		people.append(Horde.make(self, k, 26 if k == "runner" else 10, 50 if k == "runner" else 22, Color(1.15, 1.15, 1.15)))
	boss_look = Horde.make(self, boss_info.id, 2, 0, boss_info.tint)

func _shots_and_shadows() -> void:
	shot_mm = MultiMesh.new()
	shot_mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	shot_mm.mesh = box
	shot_mm.instance_count = 420
	shot_mm.visible_instance_count = 0
	shot_mat = StandardMaterial3D.new()
	shot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shot_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shot_mat.disable_fog = true
	shot_mat.albedo_color = SquadData.WEAPONS[weapon].col
	_many(shot_mm, shot_mat)
	var q := Look.contact_shadow(self, Vector2(1.0, 1.0), 0.62, 0.0)
	blobs = MultiMesh.new()
	blobs.transform_format = MultiMesh.TRANSFORM_3D
	blobs.mesh = q.mesh
	blobs.instance_count = 420
	blobs.visible_instance_count = 0
	_many(blobs, q.material_override)
	q.queue_free()

func _many(mm: MultiMesh, m: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40, -2, -700), Vector3(80, 14, 760))
	add_child(node)

# ------------------------------------------------------------------ between runs
func _up(id: String) -> int:
	return int(save.get("up_" + id, 0))

func _start_n() -> int:
	return 6 + _up("start") * 2

func _persist() -> void:
	save["lvl"] = lvl
	save["coins"] = coins
	save_json(SAVE, save)

func _add_coins(v: int) -> void:
	coins += v
	earned += v
	coin_lbl.text = str(coins)

func _start_panel() -> void:
	panel = PanelContainer.new()
	var st := UI.style(UI.SHEET, 36)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 22
	st.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 20
	panel.offset_right = -20
	panel.offset_bottom = -UI.bottom_pad()
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var cap := UI.label("Street %d  ·  %s" % [lvl, SquadData.place(lvl).name], 24, UI.MUTED, false)
	col.add_child(cap)
	col.add_child(UI.title("Slide to lead the squad", 58))
	var fresh := SquadData.new_power(lvl)
	if fresh != "" and not save.get("seen_" + fresh, false):
		var d: Dictionary = SquadData.POWERS[fresh]
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		row.add_child(hud._icon(d.icon, 34, d.col))
		row.add_child(UI.label("New power: " + d.name, 26, d.col))
		col.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	for u in SquadData.UPGRADES:
		grid.add_child(_upgrade(u))
	ui.add_child(panel)

func _upgrade(u: Dictionary) -> Control:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 142)
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "focus", "disabled", "pressed"]:
		b.add_theme_stylebox_override(s, UI.style(UI.TILE if s != "pressed" else UI.TRACK, 24, false))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(hud._icon(u.icon, 48, u.col))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var name_l := UI.label("", 25)
	var info := UI.label(u.info, 18, UI.MUTED, false)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	var price := UI.label("", 23)
	for l in [name_l, info, price]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	var show := func() -> void:
		var c := SquadData.cost(_up(u.id))
		name_l.text = "%s %d" % [u.name, _up(u.id) + 1]
		price.text = "%d coins" % c
		price.add_theme_color_override("font_color", UI.GREEN if coins >= c else UI.MUTED)
		b.disabled = coins < c
	show.call()
	b.set_meta("refresh", show)
	b.pressed.connect(func() -> void:
		var c := SquadData.cost(_up(u.id))
		if coins < c or state != "ready":
			return
		coins -= c
		coin_lbl.text = str(coins)
		save["up_" + u.id] = _up(u.id) + 1
		_persist()
		if u.id == "start":
			_set_n(_start_n())
			fx.flash(Vector3(cx, 1, cz), 5.0, Color(0.3, 0.6, 1.0, 0.7), 0.25)
		Sfx.play("unlock", 1.1)
		for o in b.get_parent().get_children():
			(o.get_meta("refresh") as Callable).call())
	return b

func _begin() -> void:
	state = "run"
	var tw := create_tween()
	tw.tween_property(panel, "position:y", panel.position.y + 900.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(panel.hide)
	var fresh := SquadData.new_power(lvl)
	if fresh != "":
		save["seen_" + fresh] = true
	hud.begin()
	Sfx.play("reload")
	if lvl == 1:
		hud.hint("Shoot a gate to make it better", 3.5)

# ------------------------------------------------------------------ steering
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		if touch == null:
			touch = e.index
			touch_x = e.position.x
		if state == "ready":
			_begin()

## Letting go and moving is heard even over a button, so a thumb can never get stuck.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not e.pressed:
		if touch == e.index:
			touch = null
	elif e is InputEventScreenDrag:
		if touch == null and state in ["run", "boss"]:
			touch = e.index
			touch_x = e.position.x
		if touch == e.index:
			if state in ["run", "boss"]:
				want_x = clampf(want_x + (e.position.x - touch_x) * 0.0165, -HALF, HALF)
			touch_x = e.position.x

# ------------------------------------------------------------------ strength
func _dps() -> float:
	var w: Dictionary = SquadData.WEAPONS[weapon]
	return n * _rate() * _hit() * float(w.pellets) * (1.0 + 0.35 * w.pierce if w.pierce < 5 else 1.6)

func _rate() -> float:
	return SquadData.WEAPONS[weapon].rate * pow(1.08, _up("rate")) * run_rate * pow(1.22, powers.get("rate", 0))

func _mult() -> float:
	return pow(1.12, _up("power")) * run_dmg * pow(1.25, powers.get("dmg", 0))

func _hit() -> float:
	return SquadData.WEAPONS[weapon].dmg * pow(SquadData.WEAPON_STEP, weapon_lvl) * _mult()

## What grenades, rockets, fire and lightning are measured by.
func _might() -> float:
	return _mult() * pow(SquadData.WEAPON_STEP, weapon_lvl) * (5.0 + 0.42 * n)

# ------------------------------------------------------------------ the loop
func _process(real: float) -> void:
	real = minf(real, 0.05)
	var dt := real
	if state == "pick":
		dt = 0.0
	elif stop > 0.0:
		stop -= real
		dt = real * 0.06
	elif slow > 0.0:
		slow -= real
		dt = real * 0.28
	t += dt
	if dt > 0.0:
		if state in ["run", "boss"]:
			_march(dt)
			_course()
			_sort_rows()
			_shoot(dt)
			_powers(dt)
			_raid(dt)
		else:
			_sort_rows()
		_fly(dt)
		_zombies(dt)
		_shells(dt)
		_zones(dt)
		if state in ["run", "boss"]:
			_boss(dt)
			_things()
		_bodies(dt)
		streak_t -= dt
		if streak_t <= 0.0:
			streak = 0
	_draw_all(dt)
	_camera(real)
	fear = move_toward(fear, 0.0, real * 1.6)
	hud.hurt = fear
	hud.way = clampf(-cz / end_at, 0.0, 1.0)
	hud.charge = charge
	hud.refresh()

func _camera(dt: float) -> void:
	var deep := minf(ceilf(men.size() / 6.0) * 0.16, 1.5)
	var far := 1.0 if state == "boss" else 0.0
	var base := Vector3(cx * 0.55, CAM.y + deep * 0.8 + far * 1.0, cz + CAM.z + deep + far * 0.9)
	var look := Vector3(cx * 0.5, 0.3, cz - CAM_AHEAD - far * 1.6)
	var k := minf(1.0, dt * 7.0)
	if state == "ready": # the squad stands above the sheet with the upgrades
		base = Vector3(0, 4.6, cz + 7.4)
		look = Vector3(0, -2.1, cz - 2.0)
		k = 1.0
	cam_base = cam_base.lerp(base, k)
	cam_look = cam_look.lerp(look, k)
	if trauma > 0.0 and not UI.calm():
		_update_shake(dt)
	else:
		trauma = maxf(0.0, trauma - dt)
		cam.position = cam_base
		cam.look_at(cam_look, Vector3.UP)

func _march(dt: float) -> void:
	var before := cx
	var half := _half()
	want_x = clampf(want_x, -HALF + half * 0.55, HALF - half * 0.55)
	cx = lerpf(cx, want_x, minf(1.0, dt * 16.0))
	if state == "boss":
		speed = move_toward(speed, 0.0, dt * 9.0)
	else:
		# the thicker the horde right in front, the slower the squad gets through
		var press := 0.0
		var r0 := int(floorf(cz))
		for r in range(r0 - 9, r0 + 1):
			if rows.has(r):
				press += rows[r].size() * (1.0 if r > r0 - 6 else 0.5)
		speed = move_toward(speed, lerpf(6.3, 1.5, clampf(press / 16.0, 0.0, 1.0)), dt * 9.0)
	cz -= speed * dt
	street.follow(cz)
	var lean := clampf((cx - before) / maxf(dt, 0.001) * 0.05, -0.35, 0.35)
	for i in men.size():
		var m := men[i]
		var to := _slot(i)
		m.p = m.p.lerp(to, minf(1.0, dt * (13.0 - minf(6.0, i * 0.12))))
		m.p.y = lean # the lean travels along, the squad stands on flat ground
		m.ph += dt * (0.5 + speed * 0.19)
	if int(t * 2.2) != int((t - dt) * 2.2) and speed > 2.0:
		Sfx.play("dig", 1.5, -14.0)

func _cols() -> int:
	return clampi(int(ceilf(sqrt(men.size() * 0.75))), 1, 6)

func _half() -> float:
	return (_cols() - 1) * 0.27 + 0.2

func _slot(i: int) -> Vector3:
	var c := _cols()
	var r := i / c
	var in_row := mini(c, men.size() - r * c)
	var k := i % c
	return Vector3(cx + (k - (in_row - 1) / 2.0) * 0.54 + (0.13 if r % 2 else -0.13) * (1.0 if c > 1 else 0.0), 0, cz + r * 0.56 + absf(k - (in_row - 1) / 2.0) * 0.1)

func _set_n(v: int) -> void:
	n = clampi(v, 0, 999)
	while men.size() < mini(n, SHOWN):
		var m := Man.new()
		m.p = Vector3(cx + randf_range(-0.6, 0.6), 0, cz + 2.5 + randf())
		m.ph = randf()
		men.append(m)
	while men.size() > mini(n, SHOWN):
		men.pop_back()
	count_lbl.text = str(n)

func _gain(v: int) -> void:
	_set_n(n + v)
	float_text(Vector3(cx, 2.7, cz), "+%d" % v, Color("#7fd0ff"), 54)
	fx.flash(Vector3(cx, 0.8, cz + 0.5), 4.5, Color(0.25, 0.55, 1.0, 0.75), 0.22)
	Sfx.play("unlock", 1.15)

## Soldiers fall. list: the ones hit. Armour saves some of them.
func _hurt(list: Array, push := Vector3.ZERO) -> void:
	if list.is_empty() or state not in ["run", "boss"]:
		return
	var save_k: float = [0.0, 0.25, 0.4, 0.55][powers.get("armor", 0)]
	var each := n / float(maxi(1, men.size()))
	var lost := 0.0
	for m: Man in list:
		if randf() < save_k:
			fx.sparks(m.p + Vector3(0, 1.1, 0), 3, Color(0.7, 1.0, 0.85), 4.0)
			continue
		lost += each
		men.erase(m)
		var b := Body.new()
		b.model = -1
		b.p = Vector3(m.p.x, 0, m.p.z)
		b.v = push * randf_range(0.7, 1.1)
		b.turn = PI + randf_range(-0.5, 0.5)
		b.spin = push.y * randf_range(-0.5, 0.5)
		b.size = PERSON
		bodies.append(b)
		fx.blood(m.p + Vector3(0, 1, 0), 4)
	if lost <= 0.0:
		Sfx.play("click", 0.7)
		return
	fear = minf(1.0, fear + 0.25 + lost / n)
	shake(0.12 + minf(0.35, lost * 0.03))
	Sfx.play("splat", 0.8, 3.0)
	_set_n(n - maxi(1, int(round(lost))))
	if n <= 0:
		_lose()

# ------------------------------------------------------------------ what waits along the street
func _course() -> void:
	while next < course.size() and -cz + (64.0 if course[next].type == "wave" else 58.0) > course[next].at:
		var c: Dictionary = course[next]
		if c.type in ["alarm", "boss"] and -cz < c.at - (26.0 if c.type == "alarm" else 0.0):
			break
		next += 1
		match c.type:
			"gates": _gate_pair(c)
			"wave": _wave(c)
			"barrel": _barrel(c.x, -c.at)
			"crates": _crate_pair(c)
			"rescue": _rescue(c)
			"alarm":
				hud.shout("Horde incoming", Color("#ff6a52"), 1.1)
				Sfx.play("siren")
				Sfx.play("roar", 1.2, -6.0)
			"boss": _boss_in()

func _wave(c: Dictionary) -> void:
	var list := []
	for k in c.who:
		for i in int(c.who[k]):
			list.append(k)
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var s = list[i]
		list[i] = list[j]
		list[j] = s
	var per: float = 6.0 * c.tight
	for i in list.size():
		_zed(list[i], rng.randf_range(-3.3, 3.3), -c.at - (i / per) * 1.0 - rng.randf() * 1.2)

func _zed(kind: String, x: float, z: float) -> Zed:
	if zeds.size() >= MOST:
		return null
	var d: Dictionary = SquadData.KINDS[kind]
	var q := Zed.new()
	q.kind = kind
	q.model = kinds[SquadData.WALKERS[rng.randi() % 5]] if kind == "walker" else kinds[kind]
	q.x = x
	q.z = z
	q.hp = d.hp * tough * (0.72 + 0.02 * minf(lvl, 10) + 2.5 * clampf(-z / end_at, 0.0, 1.0))
	q.full = q.hp
	q.ph = rng.randf()
	q.size = d.scale * rng.randf_range(0.94, 1.08)
	q.r = d.r
	q.speed = d.speed * rng.randf_range(0.85, 1.2)
	q.side = d.side * rng.randf_range(0.7, 1.2)
	q.wait = rng.randf_range(0.5, 2.0)
	zeds.append(q)
	return q

func _sort_rows() -> void:
	rows.clear()
	for q in zeds:
		var r := int(floorf(q.z))
		if rows.has(r):
			rows[r].append(q)
		else:
			rows[r] = [q]

func _zombies(dt: float) -> void:
	var half := _half()
	var deep := ceilf(men.size() / float(_cols())) * 0.56
	var i := 0
	var groan := false
	while i < zeds.size():
		var q := zeds[i]
		if q.hp <= 0.0:
			zeds[i] = zeds[-1]
			zeds.pop_back()
			continue
		i += 1
		var gap := cz - q.z # metres in front of the squad
		q.flash = maxf(0.0, q.flash - dt * 9.0)
		if gap < -9.0:
			q.hp = 0.0
			continue
		var awake := gap < 34.0
		var v := q.speed if awake else q.speed * 0.3
		if state in ["won", "lost"]:
			v *= 0.5
		elif state == "ready":
			v = 0.0
		if q.burn > 0.0:
			q.burn -= dt
			v *= 0.75
		if q.act > 0.0:
			q.act -= dt
			v = 0.0
			if q.kind == "brute" and q.act <= 0.55 and q.wait <= 0.0:
				q.wait = 1.1
				_blow(q)
		elif q.kind == "spitter" and gap < 15.0 and gap > 2.0:
			v = 0.0 if gap < 12.5 else v
			q.wait -= dt
			if q.wait <= 0.0 and state in ["run", "boss"]:
				q.wait = rng.randf_range(2.8, 4.2)
				q.act = 0.7
				_spit(q)
		elif q.kind == "brute" and gap < 1.9 and gap > -deep and absf(q.x - cx) < half + 1.3:
			v = 0.0
			q.wait -= dt
			if q.act <= 0.0 and q.wait <= 0.4:
				q.act = 1.0
				q.wait = 0.0
		q.ph += dt * (0.25 + v * (0.34 if q.kind != "runner" else 0.24)) * (1.0 if q.kind != "brute" else 0.8)
		if q.push > 0.0:
			q.z -= q.push * dt * 9.0
			q.push = maxf(0.0, q.push - dt * 3.5)
		else:
			q.z += v * dt
		if gap < 15.0 and v > 0.0:
			var aim := clampf(q.x, cx - half * 0.8, cx + half * 0.8)
			q.x = move_toward(q.x, aim, q.side * dt)
		# neighbours keep each other at arm's length
		var r := int(floorf(q.z))
		if gap < 26.0 and rows.has(r):
			for o: Zed in rows[r]:
				if o != q:
					var dx := q.x - o.x
					var near := (q.r + o.r) * 0.72
					if absf(dx) < near and absf(q.z - o.z) < near:
						var s := (near - absf(dx)) * minf(1.0, dt * 7.0)
						q.x += s if dx > 0.0 or (dx == 0.0 and q.ph > o.ph) else -s
		q.x = clampf(q.x, -3.55, 3.55)
		if gap < 14.0 and gap > 0.0:
			groan = true
		# at the squad
		if gap < 0.55 and gap > -deep and absf(q.x - cx) < half + 0.35 and state in ["run", "boss"] and q.kind != "brute":
			if q.kind == "bomber":
				_kill(q)
				continue
			var victim: Man = null
			var best := 1.1
			for m in men:
				var d := Vector2(m.p.x - q.x, m.p.z - q.z).length()
				if d < best:
					best = d
					victim = m
			if victim:
				q.hp = 0.0
				_fall(q, Vector3(0, 1.5, -2.5))
				_hurt([victim])
				if state == "lost":
					return
	if groan and randf() < dt * 1.3:
		Sfx.play("groan", 1.0)

func _blow(q: Zed) -> void:
	var at := Vector3(q.x, 0, q.z + 1.0)
	shake(0.35)
	Sfx.play("boom", 1.3, -4.0)
	fx.sparks(at + Vector3(0, 0.2, 0), 8, Color(1, 0.8, 0.5), 6.0)
	for i in 5:
		fx.bit(Fx.SMOKE, at + Vector3(randf_range(-1, 1), 0.1, randf_range(-0.6, 0.6)), Vector3(randf_range(-2, 2), 0.8, randf_range(-1, 1)), 0.6, 0.5, 1.7, Color(0.3, 0.28, 0.26, 0.5), Color(0.3, 0.28, 0.26, 0))
	var near := men.filter(func(m: Man) -> bool: return Vector2(m.p.x - at.x, m.p.z - at.z).length() < 1.45)
	near.shuffle()
	_hurt(near.slice(0, 5), Vector3(0, 5, 5))

func _spit(q: Zed) -> void:
	var s := Shell.new()
	s.what = "acid"
	s.a = Vector3(q.x, 1.5, q.z + 0.4)
	s.b = Vector3(clampf(cx + randf_range(-0.7, 0.7), -3.2, 3.2), 0, cz - speed * 1.0 + randf_range(-0.2, 1.0))
	s.time = 1.05
	s.high = 3.2
	s.r = 1.15
	shells.append(s)
	_zone(s.b.x, s.b.z, s.r, 0.0, 1.05, 2.6, 0.5)
	Sfx.play("splash", 1.4)

# ------------------------------------------------------------------ hits and deaths
func _damage(q: Zed, d: float, push := 0.0) -> void:
	if q.hp <= 0.0:
		return
	q.hp -= d
	q.flash = 1.0
	if push > 0.0 and q.kind != "brute":
		q.push = minf(0.6, q.push + push)
	if q.hp <= 0.0:
		_kill(q, Vector3(0, 1.0, -2.0 - push * 6.0))

func _kill(q: Zed, push := Vector3(0, 1, -2), burnt := 0.0) -> void:
	q.hp = 0.0
	kills += 1
	streak += 1
	streak_t = 2.2
	if STREAKS.has(streak):
		hud.shout(STREAKS[streak], Color("#ffd23f"), 0.6)
		_add_coins(streak / 10)
	var gain: float = SquadData.KINDS[q.kind].xp
	xp += gain
	charge = minf(1.0, charge + gain / (xp_all * 0.27) * (1.0 + 0.5 * powers.get("radio", 0)) * (1.0 + 0.06 * _up("strike")))
	if kills % 4 == 0:
		_add_coins(1)
	if q.kind == "brute":
		_add_coins(3)
	_fall(q, push, burnt)
	if q.kind == "bomber":
		_blast(Vector3(q.x, 0, q.z), 2.3, 34.0 * tough * (1.0 + -q.z / end_at), Color(0.55, 1.0, 0.15), true)

func _fall(q: Zed, push: Vector3, burnt := 0.0) -> void:
	var b := Body.new()
	b.model = q.model
	b.p = Vector3(q.x, 0, q.z)
	b.v = push + Vector3(randf_range(-0.8, 0.8), 0, 0)
	b.clip = "die_front" if push.length() < 3.2 and randf() < 0.35 else "die_back"
	b.turn = randf_range(-0.6, 0.6)
	b.size = q.size
	b.burnt = burnt
	if push.y > 3.0:
		b.spin = randf_range(-7.0, 7.0)
	bodies.append(b)
	if bodies.size() > 130:
		bodies.pop_front()
	if cz - q.z < 24.0:
		fx.blood(Vector3(q.x, 1.1, q.z), 2 if zeds.size() > 90 else 4, push * 0.3)
		if randf() < 0.6:
			fx.mark(Vector3(q.x + randf_range(-0.3, 0.3), 0, q.z - 0.5), randf_range(0.9, 1.7) * q.size)
		Sfx.play("splat")

## An explosion: throws zombies about and, when it is theirs, hurts soldiers too.
func _blast(at: Vector3, r: float, d: float, tone := Color(1.0, 0.62, 0.22), foe := false) -> void:
	fx.boom(at, r, tone)
	var near := clampf(1.0 - (cz - at.z) / 30.0, 0.2, 1.0)
	shake(0.16 * r * near)
	Sfx.play("boom", clampf(1.5 - r * 0.16, 0.8, 1.4), -3.0 * (1.0 - near) * 3.0)
	for k in range(int(floorf(at.z - r)), int(floorf(at.z + r)) + 1):
		if not rows.has(k):
			continue
		for q: Zed in rows[k]:
			if q.hp <= 0.0:
				continue
			var off := Vector2(q.x - at.x, q.z - at.z)
			var l := off.length()
			if l < r + q.r * 0.5:
				q.hp -= d * (1.0 - 0.4 * l / r)
				q.flash = 1.0
				if q.hp <= 0.0:
					var dir := off / maxf(l, 0.2)
					var f := randf_range(3.5, 6.0) * (1.15 - 0.5 * l / r)
					_kill(q, Vector3(dir.x * f, randf_range(4.5, 8.0), dir.y * f - 1.0), 0.75 if tone.g < 0.9 else 0.0)
	if not boss.is_empty() and boss.hp > 0.0 and Vector2(boss.x - at.x, boss.z - at.z).length() < r + 1.3:
		_hit_boss(d)
	for br in barrels:
		if not br.done and Vector2(br.x - at.x, br.z - at.z).length() < r + 0.3:
			br.hp = 0.0
	if foe:
		_hurt(men.filter(func(m: Man) -> bool: return Vector2(m.p.x - at.x, m.p.z - at.z).length() < r * 0.75 and randf() < 0.65), Vector3(0, 6, 4))

# ------------------------------------------------------------------ guns
func _shoot(dt: float) -> void:
	var w: Dictionary = SquadData.WEAPONS[weapon]
	var guns := men.size()
	if guns == 0:
		return
	# nobody fires down an empty street
	var ahead: bool = not boss.is_empty() and boss.hp > 0.0
	if not ahead:
		var r0 := int(floorf(cz))
		for r in range(r0 - int(w.range) + 2, r0 + 1):
			if rows.has(r):
				ahead = true
				break
		for l in [gates, crates, rescues, barrels]:
			for g in l:
				if not g.done and cz - g.z < w.range and cz > g.z:
					ahead = true
	if not ahead:
		return
	var side: int = powers.get("split", 0)
	var pellets: int = w.pellets
	# a big squad would fill the air: fewer, stronger shots instead
	var rate := guns * _rate()
	var most := 46.0 / (pellets + side * 2 * 0.35)
	var real := minf(rate, most)
	fire_acc += real * dt
	var d := _hit() * (n / float(guns)) * rate / real
	var c: Color = w.col
	var fired := false
	while fire_acc >= 1.0:
		fire_acc -= 1.0
		fired = true
		var m := men[randi() % mini(guns, 24)]
		for i in pellets:
			var a: float = (i - (pellets - 1) / 2.0) * w.spread if pellets > 1 else randf_range(-w.spread, w.spread)
			_shot(m.p.x + 0.08, m.p.z - 0.8, a, d, w)
		if side > 0 and randf() < 0.35:
			for a in ([-0.2, 0.2] if side == 1 else [-0.34, -0.17, 0.17, 0.34]):
				_shot(m.p.x, m.p.z - 0.8, a, d * 1.3, w)
		if randf() < 0.8:
			fx.flash(Vector3(m.p.x + 0.08, 1.22, m.p.z - 0.95), randf_range(0.5, 0.8), Color(c, 0.9), 0.05)
	if fired:
		Sfx.play(w.sound, 1.0, -2.0 if w.sound == "shot" and weapon == "minigun" else 0.0)

func _shot(x: float, z: float, a: float, d: float, w: Dictionary) -> void:
	var s := Shot.new()
	s.x = x
	s.z = z
	s.vx = sin(a) * w.speed
	s.vz = -cos(a) * w.speed
	s.dmg = d
	s.left = w.range
	s.pierce = int(w.pierce) + powers.get("pierce", 0)
	shots.append(s)

func _fly(dt: float) -> void:
	var w: Dictionary = SquadData.WEAPONS[weapon]
	var i := 0
	while i < shots.size():
		var s := shots[i]
		var z0 := s.z
		s.x += s.vx * dt
		s.z += s.vz * dt
		s.left += s.vz * dt
		if s.left <= 0.0 or absf(s.x) > 6.0 or _struck(s, z0, w):
			shots[i] = shots[-1]
			shots.pop_back()
			continue
		i += 1

## Whether a shot that flew from z0 to where it is now is used up.
func _struck(s: Shot, z0: float, w: Dictionary) -> bool:
	for r in range(int(floorf(z0 + 0.5)), int(floorf(s.z - 0.5)) - 1, -1):
		if not rows.has(r):
			continue
		for q: Zed in rows[r]:
			if q.hp > 0.0 and q != s.last and absf(q.x - s.x) < q.r + 0.06 and q.z < z0 + 0.5 and q.z > s.z - 0.45:
				if w.splash > 0.0:
					_blast(Vector3(s.x, 0, q.z), w.splash * (1.0 + 0.1 * weapon_lvl), s.dmg)
					return true
				_damage(q, s.dmg, w.push)
				if randf() < 0.3:
					fx.sparks(Vector3(s.x, 1.15, q.z + 0.3), 1, Color(1, 0.5, 0.3), 4.0)
				s.last = q
				if s.pierce <= 0:
					return true
				s.pierce -= 1
	if not boss.is_empty() and boss.hp > 0.0 and absf(boss.x - s.x) < 1.35 and boss.z > s.z - 0.6 and boss.z < z0 + 0.6:
		if w.splash > 0.0:
			fx.boom(Vector3(s.x, 1.4, boss.z + 1), 1.0)
			_hit_boss(s.dmg * 2.0)
		else:
			_hit_boss(s.dmg * (1.6 if int(w.pierce) > 0 else 1.0 + 0.15 * s.pierce))
		if randf() < 0.35:
			fx.sparks(Vector3(s.x, randf_range(1.4, 3.2), boss.z + 0.9), 2, Color(1, 0.6, 0.35), 5.0)
		return true
	for b in barrels:
		if not b.done and absf(b.x - s.x) < 0.5 and b.z > s.z - 0.4 and b.z < z0 + 0.4:
			b.hp -= s.dmg
			fx.sparks(Vector3(s.x, 0.8, b.z + 0.4), 1, Color(1, 0.8, 0.5))
			return true
	for c in crates:
		if not c.done and c.full > 1.0 and absf(c.x - s.x) < 1.0 and c.z > s.z - 0.4 and c.z < z0 + 0.4:
			c.hp -= s.dmg
			c.hurt = 1.0
			if randf() < 0.4:
				fx.sparks(Vector3(s.x, 0.9, c.z + 0.5), 1, Color(1, 0.85, 0.6))
			return true
	for c in rescues:
		if not c.done and c.full > 1.0 and absf(c.x - s.x) < 1.6 and c.z > s.z - 0.4 and c.z < z0 + 0.4:
			c.hp -= s.dmg
			if randf() < 0.4:
				fx.sparks(Vector3(s.x, 0.7, c.z + 0.4), 1, Color(0.9, 0.9, 1.0))
			return true
	for g in gates:
		if not g.done and g.grow > 0 and absf(g.x - s.x) < 1.75 and g.z > s.z - 0.3 and g.z < z0 + 0.3:
			g.acc += 1.0
			if g.acc >= g.need:
				g.acc = 0.0
				g.v += 1
				g.grow -= 1
				_gate_look(g)
			return true
	return false

# ------------------------------------------------------------------ powers
func _every(id: String, secs: float, dt: float) -> bool:
	timers[id] = float(timers.get(id, secs * 0.4)) - dt
	if timers[id] > 0.0:
		return false
	timers[id] = secs
	return true

## A zombie in the thick of the horde between near and far metres ahead, or null.
func _thick(near: float, far: float) -> Zed:
	var best: Zed = null
	var score := 0.0
	for i in 8:
		if zeds.is_empty():
			break
		var q := zeds[randi() % zeds.size()]
		var gap := cz - q.z
		if q.hp <= 0.0 or gap < near or gap > far:
			continue
		var s: float = rows.get(int(floorf(q.z)), []).size() + rows.get(int(floorf(q.z)) - 1, []).size() + (6.0 if q.kind in ["brute", "spitter"] else 0.0)
		if s > score:
			score = s
			best = q
	return best

func _powers(dt: float) -> void:
	var might := _might()
	var k: int = powers.get("nades", 0)
	if k > 0 and _every("nades", 2.7, dt):
		for i in k:
			var q := _thick(4.0, 19.0)
			var at := Vector3(q.x, 0, q.z + q.speed * 0.6) if q else Vector3.INF
			if q == null and not boss.is_empty() and boss.hp > 0.0:
				at = Vector3(boss.x + randf_range(-0.5, 0.5), 0, boss.z)
			if at != Vector3.INF:
				_throw("nade", Vector3(cx + randf_range(-0.5, 0.5), 1.5, cz), at, 0.75 + i * 0.12, 3.0, 1.9 + (0.45 if k == 3 else 0.0), might * 1.5)
	k = powers.get("medic", 0)
	if k > 0 and n < 200 and _every("medic", [6.0, 4.0, 2.5][k - 1], dt):
		_set_n(n + 1)
		float_text(Vector3(cx + 1.25, 2.3, cz), "+1", Color("#ff9db5"), 36)
	k = powers.get("drone", 0)
	for i in drones.size():
		var d := drones[i]
		d.visible = i < k
		if i >= k:
			continue
		var to := Vector3(cx + [-1.9, 1.9, 0.0][i], 2.9 + sin(t * 2.0 + i * 2.1) * 0.15, cz + [0.3, 0.3, 1.7][i])
		d.position = d.position.lerp(to, minf(1.0, dt * 5.0)) if d.position.distance_to(to) < 8.0 else to
		d.rotation = Vector3(0.12, PI, clampf((d.position.x - to.x) * 0.5, -0.4, 0.4))
		if _every("drone%d" % i, 1.5 if k < 3 else 1.05, dt):
			var q := _thick(3.0, 24.0)
			if q:
				_throw("rocket", d.position + Vector3(0, -0.15, -0.3), Vector3(q.x, 0.4, q.z), 0.42, 0.25, 1.35, might * 0.95)
			elif not boss.is_empty() and boss.hp > 0.0:
				_throw("rocket", d.position, Vector3(boss.x, 1.8, boss.z), 0.42, 0.25, 1.35, might * 0.95)
	k = powers.get("flame", 0)
	if k > 0:
		var reach: float = [4.6, 5.6, 6.8][k - 1]
		var wide: float = _half() + [0.7, 0.95, 1.3][k - 1]
		var hot: bool = boss.get("hp", 0.0) > 0.0 and cz - float(boss.z) < reach + 1.5 and absf(boss.x - cx) < wide + 1.0
		for r in range(int(floorf(cz - reach)), int(floorf(cz)) + 1):
			if rows.has(r):
				hot = true
		if hot:
			for i in 2 + k:
				if randf() < dt * 34.0:
					var x := cx + randf_range(-_half(), _half())
					var b := fx.bit(Fx.FIRE, Vector3(x, 1.05, cz - 0.9), Vector3((x - cx) * 1.1 + randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), -reach * 2.3), 0.46, 0.35, 1.7 + k * 0.25, Color(1.5, 0.75, 0.25, 0.95), Color(0.8, 0.15, 0.03, 0.0), true)
					b.drag = 1.2
			Sfx.play("flame")
			if _every("flame", 0.2, dt):
				for r in range(int(floorf(cz - reach)), int(floorf(cz)) + 1):
					for q: Zed in rows.get(r, []):
						if q.hp > 0.0 and absf(q.x - cx) < wide and q.z < cz + 0.3:
							q.burn = 1.0
							q.hp -= might * 0.2 * (0.8 + k * 0.3)
							q.flash = 0.4
							if q.hp <= 0.0:
								_kill(q, Vector3(0, 1, -2), 0.9)
				if boss.get("hp", 0.0) > 0.0 and cz - float(boss.z) < reach + 1.5:
					_hit_boss(might * 0.2)
	k = powers.get("tesla", 0)
	if k > 0 and _every("tesla", [2.0, 1.45, 0.9][k - 1], dt):
		var q := _thick(1.0, 13.0)
		var from := Vector3(cx, 2.0, cz)
		if q:
			Sfx.play("zap")
			var struck := {}
			for i in [4, 7, 10][k - 1]:
				if q == null:
					break
				var to := Vector3(q.x, 1.2, q.z)
				fx.bolt(from, to)
				struck[q] = true
				_damage(q, might * 0.95, 0.2)
				from = to
				var nxt: Zed = null
				var best := 3.4
				for r in range(int(floorf(from.z)) - 3, int(floorf(from.z)) + 4):
					for o: Zed in rows.get(r, []):
						if o.hp > 0.0 and not struck.has(o):
							var l := Vector2(o.x - from.x, o.z - from.z).length()
							if l < best:
								best = l
								nxt = o
				q = nxt
		elif boss.get("hp", 0.0) > 0.0:
			Sfx.play("zap")
			fx.bolt(from, Vector3(boss.x, 2.6, boss.z + 0.5))
			_hit_boss(might * 2.0)

func _throw(what: String, a: Vector3, b: Vector3, time: float, high: float, r: float, d: float) -> void:
	var s := Shell.new()
	s.what = what
	s.a = a
	s.b = b
	s.time = time
	s.high = high
	s.r = r
	s.dmg = d
	shells.append(s)
	if what == "rocket":
		Sfx.play("shotgun", 1.5, -8.0)

func _shells(dt: float) -> void:
	var i := 0
	while i < shells.size():
		var s := shells[i]
		s.t += dt
		var k := minf(1.0, s.t / s.time)
		var p := s.a.lerp(s.b, k) + Vector3(0, sin(k * PI) * s.high, 0)
		match s.what:
			"nade":
				fx.bit(Fx.SMOKE, p, Vector3.ZERO, 0.05, 0.3, 0.3, Color(0.05, 0.07, 0.03, 1), Color(0.05, 0.07, 0.03, 0.6))
				fx.bit(Fx.SMOKE, p, Vector3.ZERO, 0.3, 0.14, 0.3, Color(0.6, 0.6, 0.6, 0.3), Color(0.6, 0.6, 0.6, 0))
			"rocket":
				fx.flash(p, 0.8, Color(1.0, 0.7, 0.3, 0.9), 0.05)
				fx.bit(Fx.SMOKE, p, Vector3.ZERO, 0.35, 0.2, 0.6, Color(0.7, 0.7, 0.7, 0.45), Color(0.6, 0.6, 0.6, 0))
			"acid":
				fx.bit(Fx.SMOKE, p, Vector3.ZERO, 0.09, 0.45, 0.35, Color(0.45, 0.85, 0.08, 1), Color(0.4, 0.8, 0.05, 0.4))
				fx.flash(p, 0.9, Color(0.4, 0.9, 0.1, 0.5), 0.05)
			"bomb":
				fx.bit(Fx.SMOKE, p, Vector3.ZERO, 0.05, 0.5, 0.5, Color(0.05, 0.05, 0.05, 1), Color(0.05, 0.05, 0.05, 1))
		if k < 1.0:
			i += 1
			continue
		shells.remove_at(i)
		if s.what == "acid":
			for j in 6:
				fx.bit(Fx.SMOKE, s.b + Vector3(0, 0.2, 0), Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2)), 0.4, 0.3, 0.6, Color(0.45, 0.85, 0.08, 0.9), Color(0.4, 0.8, 0.05, 0)).fall = 9.0
			Sfx.play("splash", 0.9, 3.0)
		else:
			_blast(s.b, s.r, s.dmg)

# ------------------------------------------------------------------ air strike
func strike() -> void:
	if charge < 1.0 or state not in ["run", "boss"] or raid >= 0.0:
		return
	charge = 0.0
	raid = 0.0
	raid_bombs.clear()
	var z0 := cz - 5.0
	for i in 12:
		raid_bombs.append([0.72 + i * 0.075, Vector3([-1.9, 1.9, 0.0][i % 3] + randf_range(-0.4, 0.4), 0, z0 - i * 1.75)])
	Sfx.play("jet")
	hud.shout("Air strike", Color("#ffd23f"), 0.5)
	jet.visible = true

func _raid(dt: float) -> void:
	if raid < 0.0:
		return
	raid += dt
	jet.position = Vector3(0.3, 8.5, cz + 26.0 - raid * 62.0)
	jet.rotation = Vector3(0, 0, sin(raid * 3.0) * 0.12)
	for b in raid_bombs.duplicate():
		if raid >= b[0]:
			raid_bombs.erase(b)
			var power := _might() * 5.0 * pow(1.2, _up("strike"))
			_blast(b[1], 2.6, maxf(power, 14.0 * tough))
			if raid_bombs.size() % 4 == 0:
				stop = 0.035
	if raid > 2.0:
		raid = -1.0
		jet.visible = false

# ------------------------------------------------------------------ gates, crates, people to save
func _text(words: String, size: int, c: Color, edge: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = UI.FONT
	l.font_size = size
	l.pixel_size = 0.008
	l.modulate = c
	l.outline_size = 26
	l.outline_modulate = edge
	l.position = at
	l.render_priority = 2
	l.outline_render_priority = 1
	add_child(l)
	return l

func _gate_pair(c: Dictionary) -> void:
	for side in [-1, 1]:
		var d: Dictionary = c.left if side < 0 else c.right
		var z: float = -c.at
		var x: float = side * 1.85
		var root := Node3D.new()
		root.position = Vector3(x, 0, z)
		add_child(root)
		var steel := Look.pbr(Color("#2b3038"), {"metal": true})
		for p: Array in [[Vector3(0.14, 2.7, 0.14), Vector3(-1.76, 1.35, 0)], [Vector3(0.14, 2.7, 0.14), Vector3(1.76, 1.35, 0)], [Vector3(3.66, 0.16, 0.16), Vector3(0, 2.7, 0)]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = p[0]
			b.mesh = bm
			b.position = p[1]
			b.material_override = steel
			root.add_child(b)
		var glass := MeshInstance3D.new()
		var gm := QuadMesh.new()
		gm.size = Vector2(3.4, 2.5)
		glass.mesh = gm
		glass.position = Vector3(0, 1.32, 0)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.material_override = m
		root.add_child(glass)
		var g := {"x": x, "z": z, "kind": d.kind, "v": int(d.v), "mul": d.get("mul", false), "root": root, "mat": m, "done": false, "acc": 0.0, "grow": 0, "need": 4.0}
		if not g.mul:
			g.grow = int(8 + lvl * 1.2) + (maxi(0, -g.v) if g.v < 0 else 0)
			g.need = 3.0 if g.v < 0 else 5.0
		g.big = _text("", 190, Color.WHITE, Color.BLACK, Vector3(x, 1.55, z + 0.06))
		g.small = _text({"men": "soldiers", "rate": "fire rate", "dmg": "damage"}[g.kind], 62, Color.WHITE, Color.BLACK, Vector3(x, 0.62, z + 0.06))
		_gate_look(g)
		gates.append(g)

func _gate_look(g: Dictionary) -> void:
	var good: bool = g.v > 0
	var c := Color(0.12, 0.45, 1.0, 0.5) if g.kind == "men" else Color(0.95, 0.62, 0.05, 0.5)
	if not good:
		c = Color(0.95, 0.1, 0.1, 0.52)
	g.mat.albedo_color = c
	g.big.text = ("x%d" % g.v) if g.mul else ("%+d" % g.v) + ("" if g.kind == "men" else "%")
	for l in [g.big, g.small]:
		l.outline_modulate = Color(c.r * 0.35, c.g * 0.35, c.b * 0.4)

func _crate_pair(c: Dictionary) -> void:
	for i in 2:
		var gun: String = c.guns[i]
		var w: Dictionary = SquadData.WEAPONS[gun]
		var x: float = -1.75 + i * 3.5
		var z: float = -c.at
		var node := Look.real("mil_crate", 0.95)
		node.position = Vector3(x, 0, z)
		add_child(node)
		Look.contact_shadow(node, Vector2(2.8, 1.8), 0.6)
		var mark: String = w.name + ("  +" if gun == weapon else "")
		crates.append({"x": x, "z": z, "gun": gun, "node": node, "hp": -1.0, "full": 1.0, "done": false, "hurt": 0.0,
			"name": _text(mark, 84, w.col, Color(0.03, 0.03, 0.05), Vector3(x, 2.35, z)),
			"info": _text(w.info, 36, Color.WHITE, Color(0.03, 0.03, 0.05), Vector3(x, 1.9, z)),
			"num": _text("", 104, Color.WHITE, Color(0.03, 0.03, 0.05), Vector3(x, 1.38, z + 0.3))})

func _rescue(c: Dictionary) -> void:
	var node := Node3D.new()
	node.position = Vector3(c.x, 0, -c.at)
	add_child(node)
	for i in 2:
		var b := Look.real("barrier", 1.05, 0.0)
		b.position = Vector3(-0.78 + i * 1.56, 0, 0)
		node.add_child(b)
	rescues.append({"x": c.x, "z": -c.at, "v": c.v, "node": node, "hp": -1.0, "full": 1.0, "done": false,
		"name": _text("+%d soldiers" % c.v, 84, Color("#8fd0ff"), Color("#0b2c63"), Vector3(c.x, 2.75, -c.at)),
		"num": _text("", 96, Color.WHITE, Color(0.03, 0.03, 0.05), Vector3(c.x, 2.15, -c.at + 0.3))})

func _barrel(x: float, z: float) -> void:
	var node := Look.real("Barrel_01", 1.1)
	node.position = Vector3(x, 0, z)
	add_child(node)
	barrels.append({"x": x, "z": z, "hp": 2.0 * tough * (1.0 + 2.0 * -z / end_at), "node": node, "done": false})

func _pop(node: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)

func _things() -> void:
	for g in gates:
		if g.done or cz > g.z + 0.2:
			continue
		for o in gates:
			if o.z == g.z:
				o.done = true
				_pop(o.root)
				o.big.queue_free()
				o.small.queue_free()
				if (o.x > 0) == (cx > 0):
					_through(o)
	for c in crates:
		if c.done:
			continue
		if c.full <= 1.0 and cz - c.z < 30.0:
			c.full = maxf(10.0 * tough, _dps() * 0.95)
			c.hp = c.full
		c.num.text = str(maxi(0, int(ceilf(c.hp / c.full * 100.0)))) if c.full > 1.0 else ""
		c.hurt = maxf(0.0, c.hurt - 0.12)
		c.node.scale = Vector3.ONE * (1.0 + c.hurt * 0.05)
		if c.hp <= 0.0 and c.full > 1.0:
			_open(c)
		elif cz < c.z + 0.3:
			_gone(c)
	for c in rescues:
		if c.done:
			continue
		if c.full <= 1.0 and cz - c.z < 30.0:
			c.full = maxf(10.0 * tough, _dps() * 0.85)
			c.hp = c.full
		c.num.text = str(maxi(0, int(ceilf(c.hp / c.full * 100.0)))) if c.full > 1.0 else ""
		if c.hp <= 0.0 and c.full > 1.0:
			_gone(c)
			for i in 4:
				fx.bit(Fx.SMOKE, Vector3(c.x + randf_range(-1.2, 1.2), 0.5, c.z), Vector3(randf_range(-1, 1), 1, 1), 0.7, 0.6, 1.8, Color(0.5, 0.5, 0.5, 0.5), Color(0.5, 0.5, 0.5, 0))
			_gain(c.v)
			Sfx.play("boom", 1.5, -6.0)
		elif cz < c.z + 0.5:
			_gone(c)
			if absf(cx - c.x) < 1.5 + _half():
				_hurt(men.filter(func(m: Man) -> bool: return absf(m.p.x - c.x) < 1.5 and randf() < 0.4))
	for b in barrels:
		if b.done:
			continue
		if b.hp <= 0.0 or (cz < b.z + 0.6 and absf(cx - b.x) < 0.5 + _half()):
			b.done = true
			b.node.queue_free()
			_blast(Vector3(b.x, 0, b.z), 3.3, 26.0 * tough * (1.0 + -b.z / end_at), Color(1.0, 0.62, 0.22), true)
			stop = 0.045
		elif b.z > cz + 9.0:
			b.done = true
			b.node.queue_free()
	for l in [gates, crates, rescues, barrels]:
		if l.size() > 0 and l[0].done:
			l.pop_front()

func _gone(c: Dictionary) -> void:
	c.done = true
	_pop(c.node)
	for k in ["name", "info", "num"]:
		if c.has(k):
			c[k].queue_free()

func _through(g: Dictionary) -> void:
	if g.kind == "men":
		if g.mul:
			_gain(mini(n * (g.v - 1), 40 + lvl * 4))
		elif g.v > 0:
			_gain(g.v)
		elif g.v < 0:
			var lost := mini(n - 1, -g.v)
			_set_n(n - lost)
			float_text(Vector3(cx, 2.7, cz), "-%d" % lost, Color("#ff8a80"), 54)
			fear = 0.7
			shake(0.3)
			Sfx.play("lose", 1.2)
		return
	if g.kind == "rate":
		run_rate *= 1.0 + g.v / 100.0
	else:
		run_dmg *= 1.0 + g.v / 100.0
	float_text(Vector3(cx, 2.7, cz), "+%d%% %s" % [g.v, "fire rate" if g.kind == "rate" else "damage"], Color("#ffd23f"), 44)
	fx.flash(Vector3(cx, 0.8, cz), 4.5, Color(1.0, 0.7, 0.15, 0.7), 0.22)
	Sfx.play("unlock", 1.3)

func _open(c: Dictionary) -> void:
	_gone(c)
	for o in crates: # the other crate of the pair stays shut
		if not o.done and o.z == c.z:
			_gone(o)
	weapon = c.gun
	weapon_lvl += 1
	var w: Dictionary = SquadData.WEAPONS[weapon]
	shot_mat.albedo_color = w.col
	hud.shout(w.name + (" +%d" % weapon_lvl if weapon_lvl > 1 else ""), w.col, 0.7)
	fx.sparks(Vector3(c.x, 1, c.z), 14, w.col, 9.0, 0.12)
	fx.flash(Vector3(c.x, 1, c.z), 5.0, Color(w.col, 0.8), 0.2)
	Sfx.play("reload")
	Sfx.play("zone", 1.3)
	shake(0.2)

# ------------------------------------------------------------------ level up
func _offer() -> void:
	var open := SquadData.powers_open(lvl)
	var pool := open.filter(func(k: String) -> bool: return int(powers.get(k, 0)) < int(SquadData.POWERS[k].most))
	pool.shuffle()
	# what this street brought is shown first, and powers already taken come back a bit more often
	var fresh := SquadData.new_power(lvl)
	if picks == 1 and fresh in pool:
		pool.erase(fresh)
		pool.push_front(fresh)
	elif picks > 2:
		var mine := pool.filter(func(k: String) -> bool: return powers.has(k))
		if not mine.is_empty() and not powers.has(pool[0]):
			pool.erase(mine[0])
			pool.push_front(mine[0])
	var options := []
	for id in pool.slice(0, 3):
		var lv := int(powers.get(id, 0)) + 1
		var d: Dictionary = SquadData.POWERS[id]
		var info: String = d.info[mini(lv, d.info.size()) - 1]
		if id == "squad":
			info = info % _reinforce()
		options.append({"id": id, "level": lv, "info": info, "fresh": lv == 1 and id != "squad"})
	set_meta("options", options)
	state = "pick"
	touch = null
	Sfx.play("zone", 1.5)
	hud.offer(options)

func _reinforce() -> int:
	return int(6 + lvl * 0.6 + n * 0.18)

func _picked(i: int) -> void:
	var id: String = get_meta("options")[i].id
	powers[id] = int(powers.get(id, 0)) + 1
	if id == "squad":
		_gain(_reinforce())
	elif id == "radio":
		charge = 1.0
	hud.set_powers(powers)
	state = "boss" if not boss.is_empty() else "run"
	Sfx.play("unlock", 1.25)
	# a shock wave gives a moment to breathe
	var c: Color = SquadData.POWERS[id].col
	fx.flash(Vector3(cx, 0.6, cz), 12.0, Color(c, 0.55), 0.3)
	for q in zeds:
		if cz - q.z < 7.0 and cz - q.z > -2.0 and q.kind != "brute":
			q.push = 0.55
	slow = 0.25

# ------------------------------------------------------------------ marks on the road
func _zone(x: float, z: float, w: float, d: float, warn: float, acid := 0.0, share := 0.6) -> Zone:
	var o := Zone.new()
	o.x = x
	o.z = z
	o.w = w
	o.d = d
	o.warn = warn
	o.acid = acid
	o.share = share
	var node: MeshInstance3D
	if spare_zones.is_empty():
		node = MeshInstance3D.new()
		node.mesh = PlaneMesh.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/danger.gdshader")
		m.render_priority = -1
		node.material_override = m
		add_child(node)
	else:
		node = spare_zones.pop_back()
		node.visible = true
	var size := Vector2(w, d) if d > 0.0 else Vector2(w * 2, w * 2)
	node.scale = Vector3(size.x / 2.0, 1, size.y / 2.0)
	node.position = Vector3(x, 0.05 + zones.size() * 0.002, z)
	var m: ShaderMaterial = node.material_override
	m.set_shader_parameter("box", 1.0 if d > 0.0 else 0.0)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("acid", 0.0)
	m.set_shader_parameter("fill", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("color", Color(1.0, 0.16, 0.08) if acid == 0.0 else Color(0.45, 1.0, 0.1))
	o.node = node
	zones.append(o)
	return o

func _inside(o: Zone) -> Array:
	return men.filter(func(m: Man) -> bool:
		if o.d > 0.0:
			return absf(m.p.x - o.x) < o.w / 2.0 and absf(m.p.z - o.z) < o.d / 2.0
		return Vector2(m.p.x - o.x, m.p.z - o.z).length() < o.w)

func _zones(dt: float) -> void:
	var i := 0
	while i < zones.size():
		var o := zones[i]
		o.t += dt
		var m: ShaderMaterial = o.node.material_override
		var gone := false
		if o.t < o.warn:
			m.set_shader_parameter("fill", o.t / o.warn)
		elif o.acid > 0.0:
			if o.t - dt < o.warn:
				m.set_shader_parameter("acid", 1.0)
			o.acid -= dt
			m.set_shader_parameter("fade", clampf(o.acid * 2.0, 0.0, 1.0))
			o.bite -= dt
			if o.bite <= 0.0:
				o.bite = 0.45
				var near := _inside(o)
				near.shuffle()
				_hurt(near.slice(0, int(ceilf(near.size() * 0.3))))
			gone = o.acid <= 0.0
		else:
			gone = true
			if o.share > 0.0:
				var share := o.share * (0.55 + 0.09 * minf(lvl, 5))
				_hurt(_inside(o).filter(func(_m: Man) -> bool: return randf() < share), Vector3(0, 6.5, 5))
				shake(0.4)
				Sfx.play("boom", 0.95)
				var c := Vector3(o.x, 0.1, o.z)
				for k in 9:
					var at := c + Vector3(randf_range(-o.w, o.w) * 0.5, 0, randf_range(-0.5, 0.5) * (o.d if o.d > 0.0 else o.w * 1.6))
					fx.bit(Fx.SMOKE, at, Vector3(randf_range(-1, 1), randf_range(0.8, 2.2), randf_range(-1, 1)), 0.8, 0.7, 2.2, Color(0.34, 0.31, 0.28, 0.65), Color(0.34, 0.31, 0.28, 0))
				fx.mark(c, o.w * 1.8, true, 0.7)
		if gone or state in ["won", "lost"]:
			o.node.visible = false
			spare_zones.append(o.node)
			zones.remove_at(i)
		else:
			i += 1

# ------------------------------------------------------------------ boss
func _boss_in() -> void:
	state = "boss"
	boss = {"x": 0.0, "z": cz - 24.0, "hp": 1.0, "full": 1.0, "ph": 0.0, "clip": "walk", "act": "come", "t": 0.0, "flash": 0.0, "move": 0, "turn": 0.0, "rage": false, "sink": 0.0}
	boss.full = ((170.0 + 130.0 * minf(lvl, 4) + 50.0 * lvl) * tough + _dps() * 10.0) * (0.62 if weapon == "shotgun" else 1.0)
	boss.hp = boss.full
	hud.boss = 1.0
	hud.shout(boss_info.name, Color("#ff4b3e"), 1.3)
	Sfx.play("roar", 0.85)
	Sfx.play("siren", 1.0, -3.0)
	shake(0.5)

func _hit_boss(d: float) -> void:
	if boss.is_empty() or boss.hp <= 0.0 or boss.act == "come":
		return
	boss.hp -= d
	boss.flash = minf(1.0, boss.flash + 0.25)
	hud.boss = maxf(0.0, boss.hp / boss.full)
	if not boss.rage and boss.hp < boss.full * 0.45:
		boss.rage = true
		boss.act = "roar"
		boss.t = 0.0
		boss_look.look("rim_color", Color(1.0, 0.15, 0.08))
		boss_look.look("rim", 1.3)
		Sfx.play("roar", 1.05)
		shake(0.6)
		hud.shout("Enraged", Color("#ff4b3e"), 0.6)
	if boss.hp <= 0.0:
		_win()

func _boss(dt: float) -> void:
	if boss.is_empty() or boss.hp <= 0.0:
		return
	boss.t += dt
	boss.flash = maxf(0.0, boss.flash - dt * 5.0)
	var fast := 0.72 if boss.rage else 1.0
	match boss.act:
		"come":
			boss.clip = "walk"
			boss.ph += dt * 0.75
			boss.z += 5.2 * dt
			if boss.z > cz - 11.5:
				boss.act = "roar"
				boss.t = 0.0
				Sfx.play("roar")
				shake(0.6)
		"roar":
			boss.clip = "roar"
			boss.ph = boss.t / 1.3
			if boss.t > 1.3:
				_next(0.3)
		"rest":
			boss.clip = "walk"
			boss.ph += dt * 0.5
			boss.x = move_toward(boss.x, clampf(cx, -2.2, 2.2), dt * 1.7)
			boss.z = move_toward(boss.z, cz - 10.5, dt * 5.0)
			if boss.t > boss.wait:
				_boss_move(fast)
		"slam", "summon", "acid", "half":
			boss.clip = "slam" if boss.act != "summon" else "roar"
			boss.ph = boss.t / (boss.warn + 0.45) if boss.act != "summon" else boss.t / 1.2
			if boss.act == "summon" and boss.t > 1.2 or boss.t > boss.warn + 0.55:
				_next(1.0 * fast)
		"aim":
			boss.clip = "roar"
			boss.ph = 0.2 + boss.t * 0.3
			if boss.t > boss.warn:
				boss.act = "charge"
				boss.t = 0.0
				Sfx.play("roar", 1.25)
		"charge":
			boss.clip = "walk"
			boss.ph += dt * 2.6
			boss.z += 27.0 * dt
			if randf() < 0.7:
				fx.bit(Fx.SMOKE, Vector3(boss.x + randf_range(-0.8, 0.8), 0.2, boss.z - 0.5), Vector3(0, 1, -1), 0.7, 0.7, 2.0, Color(0.34, 0.31, 0.28, 0.6), Color(0.34, 0.31, 0.28, 0))
			trauma = maxf(trauma, 0.35)
			if boss.z > cz + 9.0:
				boss.act = "back"
				boss.t = 0.0
		"back": # out of sight behind the camera, in again at the far end
			if boss.t > 0.7:
				boss.z = cz - 19.0
				boss.act = "rest"
				boss.t = 0.0
				boss.wait = 1.6 * fast

func _next(wait: float) -> void:
	boss.act = "rest"
	boss.t = 0.0
	boss.wait = wait

func _boss_move(fast: float) -> void:
	var moves: Array = boss_info.moves
	var what: String = moves[boss.move % moves.size()]
	boss.move += 1
	boss.t = 0.0
	boss.warn = 1.15 * fast
	boss.act = what
	match what:
		"charge":
			boss.act = "aim"
			boss.x = clampf(cx, -2.0, 2.0)
			_zone(boss.x, (boss.z + cz + 4.0) / 2.0, 2.5, cz + 4.0 - boss.z, boss.warn + 0.34, 0.0, 0.7)
		"slam":
			_zone(clampf(cx, -2.4, 2.4), cz + 0.7, 1.75, 0.0, boss.warn, 0.0, 0.75)
			if boss.rage or lvl > 3:
				_zone(clampf(cx, -2.4, 2.4) + (2.9 if cx < 0 else -2.9), cz + 0.7, 1.3, 0.0, boss.warn + 0.45, 0.0, 0.75)
		"half":
			var side := 1.0 if cx > 0 else -1.0
			_zone(side * 1.9, cz - 1.5, 3.8, 11.0, boss.warn + 0.15, 0.0, 0.7)
			if boss.rage:
				_zone(side * -1.9, cz - 1.5, 3.8, 11.0, boss.warn + 1.25, 0.0, 0.7)
		"acid":
			var gap := randi() % 3
			for i in 3:
				if i == gap and absf(cx - (i - 1) * 2.3) > 0.9:
					continue
				var at := Vector3((i - 1) * 2.3, 0, cz + randf_range(-0.2, 1.4))
				if i == gap:
					continue
				_zone(at.x, at.z, 1.25, 0.0, boss.warn + 0.1, 2.4, 0.0)
				var s := Shell.new()
				s.what = "acid"
				s.a = Vector3(boss.x, 4.0, boss.z + 1.0)
				s.b = at
				s.time = boss.warn + 0.1
				s.high = 3.5
				shells.append(s)
		"summon":
			var who := "bomber" if boss_info.id == "boss_toxic" else "runner"
			for i in (4 + lvl / 4 if who == "bomber" else 12 + lvl):
				_zed(who, randf_range(-3.2, 3.2), cz - 20.0 - randf() * 6.0)
			for i in 14 + lvl:
				_zed("walker", randf_range(-3.2, 3.2), cz - 15.0 - randf() * 8.0)
			Sfx.play("roar", 1.1)

# ------------------------------------------------------------------ those who are down
func _bodies(dt: float) -> void:
	var i := 0
	while i < bodies.size():
		var b := bodies[i]
		b.t += dt
		if b.p.y > 0.0 or b.v.y > 0.0:
			b.v.y -= 19.0 * dt
			b.p += b.v * dt
			b.roll += b.spin * dt
			if b.p.y <= 0.0:
				b.p.y = 0.0
				b.v = Vector3(b.v.x * 0.35, -b.v.y * 0.22 if b.v.y < -5.0 else 0.0, b.v.z * 0.35)
				b.spin *= 0.3
				b.roll = lerpf(b.roll, 0.0, 0.6)
				if cz - b.p.z < 18.0 and b.v.y > 0.0:
					fx.mark(b.p, 1.5)
		else:
			b.p += Vector3(b.v.x, 0, b.v.z) * dt
			b.v *= maxf(0.0, 1.0 - dt * 7.0)
			b.roll = lerpf(b.roll, 0.0, minf(1.0, dt * 10.0))
		if b.t > 6.0 or b.p.z > cz + 9.0:
			bodies.remove_at(i)
		else:
			i += 1

# ------------------------------------------------------------------ drawing
func _draw_all(dt: float) -> void:
	for h in people:
		h.begin()
	soldiers.begin()
	boss_look.begin()
	var dark := 0
	var walk := state == "run" or state == "pick" and boss.is_empty()
	for m in men:
		var clip := "walk" if walk else "hold"
		soldiers.put(Transform3D(Basis(Vector3.UP, PI - m.p.y).scaled(Vector3.ONE * PERSON), Vector3(m.p.x, 0, m.p.z)), clip, m.ph)
		dark = _blob(dark, m.p.x, m.p.z, 0.85)
	for q in zeds:
		var gap := cz - q.z
		if gap > 66.0 or q.hp <= 0.0:
			continue
		var clip := "walk"
		var ph := q.ph
		if q.act > 0.0:
			clip = "slam" if q.kind == "brute" else "spit"
			ph = 1.0 - q.act / (1.0 if q.kind == "brute" else 0.7)
		var turn := clampf((cx - q.x) * 0.12, -0.5, 0.5) if gap < 15.0 else 0.0
		var s := q.size * (1.0 + q.flash * 0.05)
		people[q.model].put(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, s, s)), Vector3(q.x, 0, q.z)), clip, ph, q.flash if q.burn <= 0.0 else -0.35, gap > 11.0 and q.kind != "brute")
		if gap < 40.0:
			dark = _blob(dark, q.x, q.z, 1.0 * q.size * (1.0 if q.kind != "brute" else 1.6))
	for b in bodies:
		var h := soldiers if b.model < 0 else people[b.model]
		var basis := Basis(Vector3.UP, b.turn) * Basis(Vector3.RIGHT, b.roll)
		var y := b.p.y + (0.5 * absf(sin(b.roll * 0.5)) if b.roll != 0.0 else 0.0)
		h.put(Transform3D(basis.scaled(Vector3.ONE * b.size), Vector3(b.p.x, y - maxf(0.0, b.t - 5.2) * 0.5, b.p.z)), b.clip, b.t / (0.55 if b.v.y <= 0.0 else 0.4), -b.burnt, cz - b.p.z > 8.0)
	if not boss.is_empty():
		var s: float = boss_info.scale
		var clip: String = boss.clip
		boss_look.put(Transform3D(Basis(Vector3.UP, boss.turn).scaled(Vector3.ONE * s), Vector3(boss.x, 0, boss.z)), clip, boss.ph, boss.flash * 0.6)
		dark = _blob(dark, boss.x, boss.z, 3.4)
	for h in people:
		h.end()
	soldiers.end()
	boss_look.end()
	blobs.visible_instance_count = dark
	# shots
	var w: Dictionary = SquadData.WEAPONS[weapon]
	var most := mini(shots.size(), shot_mm.instance_count)
	shot_mm.visible_instance_count = most
	for i in most:
		var s := shots[i]
		shot_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(s.vx, s.vz)).scaled_local(Vector3(w.size.x, w.size.x, w.size.y)), Vector3(s.x, 1.2, s.z)))
	count_lbl.position = Vector3(cx, 2.25, cz - 0.5)
	count_lbl.visible = n > 0
	if dt > 0.0:
		for p in street.burning(cz):
			if randf() < dt * 15.0:
				fx.bit(Fx.FIRE, p + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15)), Vector3(0, 1.5, 0), 0.55, 0.65, 0.25, Color(1.3, 0.6, 0.2, 0.9), Color(0.7, 0.1, 0.02, 0), true)
	fx.step(dt)
	if state in ["run", "boss"] and picks < PICKS.size() and xp >= PICKS[picks] * xp_all and raid < 0.0:
		picks += 1
		_offer()
	var last: float = PICKS[picks - 1] if picks > 0 else 0.0
	hud.xp = (xp / xp_all - last) / (PICKS[picks] - last) if picks < PICKS.size() else 0.0

func _blob(i: int, x: float, z: float, s: float) -> int:
	if i >= blobs.instance_count:
		return i
	blobs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, 1, s)), Vector3(x, 0.035, z)))
	return i + 1

# ------------------------------------------------------------------ the end
func _win() -> void:
	if state in ["won", "lost"]:
		return
	state = "won"
	boss.clip = "die_back"
	boss.ph = 0.0
	slow = 1.3
	Sfx.play("roar", 0.7)
	shake(0.8)
	for q in zeds: # the horde falls with its master
		if q.hp > 0.0:
			_fall(q, Vector3(randf_range(-2, 2), randf_range(2, 5), -4))
			q.hp = 0.0
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: boss.ph = v, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		shake(0.9)
		Sfx.play("boom", 0.7)
		for i in 12:
			fx.bit(Fx.SMOKE, Vector3(boss.x + randf_range(-1.5, 1.5), 0.2, boss.z - randf() * 4.0), Vector3(randf_range(-2, 2), 1, randf_range(-1, 1)), 1.0, 0.8, 2.6, Color(0.34, 0.31, 0.28, 0.7), Color(0.34, 0.31, 0.28, 0))
		Sfx.play("win")
		confetti(Vector3(cx, 1, cz - 2)))
	var bonus := 40 + lvl * 12 + n
	_add_coins(bonus)
	var done := lvl
	lvl += 1
	_persist()
	await get_tree().create_timer(2.7).timeout
	var fresh := SquadData.new_power(lvl)
	var place: String = SquadData.place(lvl).name
	var body := "Next: %s." % place
	if fresh != "":
		body = "New power unlocked: %s. Next: %s." % [SquadData.POWERS[fresh].name, place]
	sheet("Zombie Squad", "Street %d is clear" % done, body, [["Zombies", str(kills)], ["Squad left", str(n)], ["Coins", "+%d" % earned]], "Next street", func() -> void: Loader.again())

func _lose() -> void:
	if state in ["lost", "won"]:
		return
	state = "lost"
	slow = 1.0
	var way := int(clampf(-cz / end_at, 0.0, 1.0) * 100.0)
	var why := "You made it %d %% of the way." % way
	if not boss.is_empty():
		why = "%s had %d %% of its strength left." % [boss_info.name, int(ceilf(maxf(0.0, boss.hp / boss.full) * 100.0))]
	_add_coins(int(10 + way * 0.25))
	_persist()
	Sfx.play("lose")
	shake(0.6)
	await get_tree().create_timer(1.6).timeout
	sheet("Zombie Squad", "Squad lost", why + " Your coins are kept, so get stronger and try again.", [["Zombies", str(kills)], ["Coins", "+%d" % earned]], "Try again", func() -> void: Loader.again())

func leaving() -> void:
	_persist()
