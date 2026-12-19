## Block Puzzle: drag pieces from the tray onto an 8x8 board; full rows and columns clear.
## Sculta models (block_cube, block_board), tinted per colour.
extends Node3D

const W := "res://assets/models/world/"
const SAVE := "user://blocks.json"
const SHAPES := [[[0, 0]], [[0, 0], [0, 1]], [[0, 0], [1, 0]], [[0, 0], [0, 1], [0, 2]], [[0, 0], [1, 0], [2, 0]],
	[[0, 0], [0, 1], [0, 2], [0, 3]], [[0, 0], [1, 0], [2, 0], [3, 0]], [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]],
	[[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]], [[0, 0], [0, 1], [1, 0], [1, 1]],
	[[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [2, 0], [2, 1], [2, 2]], [[0, 0], [1, 0], [1, 1]], [[0, 1], [1, 0], [1, 1]],
	[[0, 0], [0, 1], [1, 0]], [[0, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [2, 0], [2, 1]], [[0, 1], [1, 1], [2, 1], [2, 0]],
	[[0, 0], [0, 1], [0, 2], [1, 0]], [[0, 0], [0, 1], [0, 2], [1, 2]], [[0, 0], [0, 1], [0, 2], [1, 1]],
	[[0, 1], [1, 0], [1, 1], [1, 2]], [[0, 1], [0, 2], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1], [1, 2]],
	[[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]], [[0, 2], [1, 2], [2, 2], [2, 1], [2, 0]]]
const PAL := [Color("#ff5a6e"), Color("#ffa024"), Color("#ffd23b"), Color("#3ecf6e"), Color("#2ec4e6"), Color("#4a7dff"), Color("#a66bff"), Color("#ff6fc8")]
const SLOTS := [Vector3(-3.0, 0, 6.6), Vector3(0, 0, 6.6), Vector3(3.0, 0, 6.6)]
const TRAY_SCALE := 0.62
const LIFT := Vector3(0, 0.6, -2.4)
## Board themes, unlocked by best score: name, score needed, page colour, floor centre/edge, ambient, shade, board base/rim/cell.
const THEMES := [
	{"name": "Midnight", "need": 0, "bg": "#2a3590", "c": "#4b63e0", "e": "#222a7a", "amb": "#7f8fff", "sh": "#3b3f9e", "b": ["#21294f", "#3d4a8c", "#303a70"],
		"wood": ["#6a4a36", "#20140d", "#8a5c3e", "#a87452", "#4a3022"]},
	{"name": "Sunset", "need": 800, "bg": "#7a2d55", "c": "#e86a6a", "e": "#4a1d4f", "amb": "#ffb0a0", "sh": "#6a2a6e", "b": ["#3d1838", "#8a3a62", "#5c2550"],
		"wood": ["#7a3e2c", "#241009", "#b0603e", "#c87a56", "#4a2016"]},
	{"name": "Mint", "need": 2000, "bg": "#0f5a57", "c": "#2fbf9a", "e": "#0b3b3f", "amb": "#a8f0d8", "sh": "#1f5a6a", "b": ["#0f3338", "#2a7a70", "#1a4c4f"],
		"wood": ["#56665e", "#151c19", "#c9bfa4", "#ddd3b8", "#5e5844"]},
	{"name": "Candy", "need": 4000, "bg": "#8a3a9e", "c": "#ff8ad0", "e": "#5a2a8a", "amb": "#ffc8f0", "sh": "#7a3a9e", "b": ["#3f1f5c", "#a04fb0", "#6a3488"],
		"wood": ["#6e4a5e", "#1e1219", "#e0c0b8", "#eed4cc", "#7a5258"]},
	{"name": "Gold", "need": 7000, "bg": "#5c3d12", "c": "#f0b43c", "e": "#3a2208", "amb": "#ffe0a0", "sh": "#7a4a2a", "b": ["#33220c", "#a87a2a", "#5c4218"],
		"wood": ["#5a3c1e", "#1c1108", "#d49a4e", "#e6b266", "#5e3c1a"]},
]

var cube_scene: PackedScene
var mats := {}
var cam: Camera3D
var grid := []          # 64 entries: null or {"c": Color, "n": Node3D}
var hand := []          # 3 entries: null or {"s": shape, "c": Color, "n": Node3D}
var drag = null
var ghosts: Array = []
var score := 0
var best := 0
var streak := 0
var busy := false
var over := false
var score_lbl: Label
var best_lbl: Label
var ui: CanvasLayer
var trauma := 0.0
var cam_base: Vector3
var theme := 0
var unlocked_now := false

func _ready() -> void:
	get_tree().quit_on_go_back = false
	cube_scene = load(W + "block_cube.glb")
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			best = int(d.get("best", 0))
	for i in THEMES.size():
		if best >= int(THEMES[i].need):
			theme = i
	grid.resize(64)
	hand.resize(3)
	_build_env()
	var board: Node3D = load(W + "block_board.glb").instantiate()
	Look.stylize(board, {"spec": 0.15})
	var parts := {"base": 0, "rim": 1, "cells": 2}
	for mi in board.find_children("*", "MeshInstance3D", true, false):
		if parts.has(String(mi.name)):
			var k: int = parts[String(mi.name)]
			if Look.realistic:
				# a hardwood tray: oiled base and rim, darker worn hollows for the cells
				(mi as MeshInstance3D).material_override = Look.wood(Color(THEMES[theme].wood[2 + k]), {"scale": 0.2, "rough": 0.7 if k == 2 else 0.5, "lacquer": 0.0 if k == 2 else 0.35})
			else:
				(mi as MeshInstance3D).material_override = Look.toon(Color(THEMES[theme].b[k]), {"spec": 0.15})
	add_child(board)
	_build_ui()
	_deal()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(UI.HUB)

func _build_env() -> void:
	Look.cache.clear()
	var th: Dictionary = THEMES[theme]
	Look.ambient = Color(th.amb)
	Look.shade = Color(th.sh)
	if Look.realistic:
		# a wooden board game on a wooden table under a warm lamp; the theme only tints the fill light
		Look.ambient = Color("#c9b49a").lerp(Color(th.amb), 0.25)
		Look.environment(self, Color(th.wood[1]))
		var sun := Look.light_rig(self, 1.15, Color("#ffe9cf"), Vector3(-62, -30, 0))
		# the whole table fits in 30 m, so the shadow map spends its pixels on the pieces
		sun.directional_shadow_max_distance = 30.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.shadow_blur = 3.0
		# lamp light bounces off the pale table and walls, so shadows are deep brown, never black
		sun.shadow_opacity = 0.62
	else:
		Look.environment(self, Color(th.bg))
		Look.light_rig(self, 1.05, Color("#fff4e8"), Vector3(-66, -28, 0))
	Look.vignette(self, 0.55)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor.mesh = pm
	if Look.realistic:
		# tabletop planks, brightest under the lamp and falling off to the edges
		var fm := Look.floor_mat(Color(th.wood[0]), Color(th.wood[1]), 21.0, Vector2(-1.0, 2.5))
		fm.set_shader_parameter("tex", load("res://assets/textures/wood_planks.png"))
		fm.set_shader_parameter("tex_scale", 0.085)
		fm.set_shader_parameter("tex_mix", 0.8)
		floor.material_override = fm
	else:
		floor.material_override = Look.floor_mat(Color(th.c), Color(th.e), 16.0, Vector2(0, 1.5))
	floor.position.y = -0.45
	add_child(floor)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 33.0
	cam_base = Vector3(0, 17.5, 5.4)
	cam.position = cam_base
	add_child(cam)
	cam.look_at(Vector3(0, 0, 2.5), Vector3.UP)
	cam.current = true

func _mat(c: Color, gem := false) -> Material:
	var key := c.to_html() + ("g" if gem else "")
	if not mats.has(key):
		if Look.realistic:
			# stained, lacquered wooden blocks: the grain shows through the colour, the varnish
			# catches the lamp; the inset on top is sanded a shade lighter
			var stain := Color.from_hsv(c.h, minf(1.0, c.s * 1.05), c.v * 0.9, c.a)
			mats[key] = Look.wood(stain.lightened(0.14) if gem else stain, {"scale": 0.45, "rough": 0.45, "lacquer": 0.8})
		else:
			mats[key] = Look.toon(c.lightened(0.28) if gem else c, {"spec": 0.7, "gloss": 45.0, "rim": 0.35, "band_lo": -0.3, "band_hi": 0.5})
	return mats[key]

func _block(c: Color) -> Node3D:
	var n: Node3D = cube_scene.instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _mat(c, mi.name == "gem")
	return n

func _cell_pos(i: int) -> Vector3:
	return Vector3(i % 8 - 3.5, 0, i / 8 - 3.5)

# ---------------------------------------------------------------- pieces
func _deal() -> void:
	for i in 3:
		var s: Array = SHAPES[randi() % SHAPES.size()]
		var c: Color = PAL[randi() % PAL.size()]
		var root := Node3D.new()
		add_child(root)
		var w := 0
		var h := 0
		for cell in s:
			h = maxi(h, cell[0] + 1)
			w = maxi(w, cell[1] + 1)
		for cell in s:
			var b := _block(c)
			b.position = Vector3(cell[1] - (w - 1) / 2.0, 0, cell[0] - (h - 1) / 2.0)
			root.add_child(b)
		root.position = SLOTS[i]
		root.scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_interval(i * 0.08)
		tw.tween_property(root, "scale", Vector3.ONE * TRAY_SCALE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hand[i] = {"s": s, "c": c, "n": root, "w": w, "h": h}
	_dim_hand()

func _fits(s: Array, r: int, c: int) -> bool:
	for cell in s:
		var rr: int = r + cell[0]
		var cc: int = c + cell[1]
		if rr < 0 or rr > 7 or cc < 0 or cc > 7 or grid[rr * 8 + cc] != null:
			return false
	return true

func _any_fit(s: Array) -> bool:
	for r in 8:
		for c in 8:
			if _fits(s, r, c):
				return true
	return false

func _dim_hand() -> void:
	for p in hand:
		if p:
			var c: Color = p.c if _any_fit(p.s) else p.c.lerp(Color("#8a90a8"), 0.7)
			for b in p.n.get_children():
				for mi in b.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = _mat(c, mi.name == "gem")

func _lines(g: Array) -> Array:
	var cells := {}
	var n := 0
	for k in 8:
		var row := true
		var col := true
		for j in 8:
			if g[k * 8 + j] == null:
				row = false
			if g[j * 8 + k] == null:
				col = false
		if row:
			n += 1
			for j in 8:
				cells[k * 8 + j] = true
		if col:
			n += 1
			for j in 8:
				cells[j * 8 + k] = true
	return [n, cells.keys()]

# ---------------------------------------------------------------- input
func _ground(screen: Vector2) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := -o.y / d.y if absf(d.y) > 0.0001 else 0.0
	return o + d * t

func _unhandled_input(event: InputEvent) -> void:
	if busy or over:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed and drag == null:
			var p := _ground(e.position)
			var bi := -1
			var bd := 2.2
			for i in 3:
				if hand[i] and Vector2(p.x - SLOTS[i].x, p.z - SLOTS[i].z).length() < bd:
					bd = Vector2(p.x - SLOTS[i].x, p.z - SLOTS[i].z).length()
					bi = i
			if bi >= 0:
				drag = {"i": bi, "r": -9, "c": -9}
				Sfx.play("pick", 1.1)
				var n: Node3D = hand[bi].n
				var tw := create_tween()
				tw.tween_property(n, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_move_drag(e.position)
		elif not e.pressed and drag != null:
			_drop()
	elif event is InputEventScreenDrag and drag != null:
		_move_drag((event as InputEventScreenDrag).position)

func _move_drag(screen: Vector2) -> void:
	var p: Dictionary = hand[drag.i]
	var pos := _ground(screen) + LIFT
	p.n.position = pos
	var c := int(round(pos.x - (p.w - 1) / 2.0 + 3.5))
	var r := int(round(pos.z - (p.h - 1) / 2.0 + 3.5))
	if r != drag.r or c != drag.c:
		drag.r = r
		drag.c = c
		_preview()

func _clear_ghosts() -> void:
	for g in ghosts:
		g.queue_free()
	ghosts.clear()
	for i in 64:
		if grid[i]:
			grid[i].n.position.y = 0.0
			grid[i].n.scale = Vector3.ONE

func _preview() -> void:
	_clear_ghosts()
	var p: Dictionary = hand[drag.i]
	if not _fits(p.s, drag.r, drag.c):
		return
	var t := grid.duplicate()
	for cell in p.s:
		var k: int = (drag.r + cell[0]) * 8 + drag.c + cell[1]
		var g := _block(Color(p.c, 0.45))
		g.position = _cell_pos(k)
		add_child(g)
		ghosts.append(g)
		t[k] = {}
	var res := _lines(t)
	for k in res[1]:
		if grid[k]:
			grid[k].n.position.y = 0.18
			grid[k].n.scale = Vector3.ONE * 1.04

func _drop() -> void:
	var d = drag
	drag = null
	_clear_ghosts()
	var p: Dictionary = hand[d.i]
	if _fits(p.s, d.r, d.c):
		_place(d.i, d.r, d.c)
	else:
		Sfx.play("pay", 0.7)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p.n, "position", SLOTS[d.i], 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p.n, "scale", Vector3.ONE * TRAY_SCALE, 0.22)

func _place(i: int, r: int, c: int) -> void:
	var p: Dictionary = hand[i]
	hand[i] = null
	p.n.queue_free()
	var placed := []
	for j in p.s.size():
		var cell: Array = p.s[j]
		var k: int = (r + cell[0]) * 8 + c + cell[1]
		var b := _block(p.c)
		b.position = _cell_pos(k) + Vector3(0, 0.6, 0)
		add_child(b)
		grid[k] = {"c": p.c, "n": b}
		placed.append(k)
		var tw := create_tween()
		tw.tween_interval(j * 0.02)
		tw.tween_property(b, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play("drop", 1.0)
	var res := _lines(grid)
	var n: int = res[0]
	streak = streak + 1 if n > 0 else 0
	var pts: int = p.s.size() + n * n * 10 * maxi(1, streak)
	_add_score(pts)
	_float(_cell_pos(r * 8 + c) + Vector3(0.5, 1.0, 0), "+%d" % pts, Color.WHITE, 30 if n == 0 else 40)
	if n > 0:
		busy = true
		await get_tree().create_timer(0.18).timeout
		_clear(res[1], Vector2(c + 0.5, r + 0.5), n)
		var words := {2: "Great!", 3: "Amazing!"}
		if n >= 4:
			_float(Vector3(0, 1.5, 0), "Unstoppable!", PAL[(n + streak) % PAL.size()], 56)
		elif words.has(n) or streak >= 2:
			_float(Vector3(0, 1.5, 0), words.get(n, "Combo x%d" % streak), PAL[(n + streak) % PAL.size()], 52)
		await get_tree().create_timer(0.55).timeout
		if grid.all(func(e): return e == null):
			_add_score(300)
			_float(Vector3(0, 1.5, 0.5), "Perfect clear! +300", Color("#ffd23b"), 54)
			Sfx.play("win", 1.2)
			trauma = 0.8
			await get_tree().create_timer(0.6).timeout
		busy = false
	if hand.all(func(h): return h == null):
		_deal()
	_dim_hand()
	_check_over()

func _clear(cells: Array, center: Vector2, n: int) -> void:
	Sfx.play("zone" if n >= 2 else "unlock", 1.0 + mini(streak, 5) * 0.05)
	trauma = minf(1.0, 0.25 + n * 0.15)
	for k in cells:
		var e: Dictionary = grid[k]
		grid[k] = null
		var dist := Vector2(k % 8, k / 8).distance_to(center)
		var b: Node3D = e.n
		var tw := create_tween()
		tw.tween_interval(dist * 0.035)
		tw.tween_property(b, "scale", Vector3.ONE * 1.25, 0.08)
		tw.tween_callback(_burst.bind(b.position + Vector3(0, 0.4, 0), e.c))
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)

func _burst(at: Vector3, c: Color) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.16, 0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.4
	m.material = mat
	p.mesh = m
	p.amount = 6
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -14, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func _check_over() -> void:
	var left := hand.filter(func(h): return h != null)
	if left.is_empty() or left.any(func(h): return _any_fit(h.s)):
		return
	over = true
	await get_tree().create_timer(0.4).timeout
	var grey := _mat(Color("#7a8094"))
	var order := []
	for i in 64:
		if grid[i]:
			order.append(i)
	for i in order:
		var tw := create_tween()
		tw.tween_interval(((i % 8) + i / 8) * 0.03)
		tw.tween_callback(func() -> void:
			for mi in grid[i].n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = grey)
	Sfx.play("lose")
	await get_tree().create_timer(1.0).timeout
	var record := score > best
	if record:
		best = score
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(JSON.stringify({"best": best}))
	var nxt := theme + 1
	while nxt < THEMES.size() and best >= int(THEMES[nxt].need):
		nxt += 1
	var body := "There is no space left for any of your pieces."
	if unlocked_now:
		body += " New board unlocked for your next game!"
	elif nxt < THEMES.size():
		body += " Score %d to unlock the %s board." % [int(THEMES[nxt].need), THEMES[nxt].name]
	UI.sheet(ui, "Block Puzzle", "New best!" if record else "No more room",
		body, [["Score", str(score)], ["Best", str(best)]],
		[["Menu", Color("#f1f3f6"), func() -> void: get_tree().change_scene_to_file(UI.HUB)],
		["Play again", UI.GREEN, func() -> void: get_tree().reload_current_scene()]])

# ---------------------------------------------------------------- HUD
func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = UI.top_pad()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(row)
	row.add_child(UI.back_button())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)
	score_lbl = UI.label("0", 92, Color.WHITE, true, true)
	score_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	score_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	score_lbl.offset_top = UI.top_pad() + 70
	ui.add_child(score_lbl)
	var b := UI.stat_chip("Best", str(best), 130)
	row.add_child(b[0])
	best_lbl = b[1]

func _add_score(pts: int) -> void:
	score += pts
	score_lbl.text = str(score)
	if score > best:
		best_lbl.text = str(score)
	if not unlocked_now and theme + 1 < THEMES.size() and score >= int(THEMES[theme + 1].need) and best < int(THEMES[theme + 1].need):
		unlocked_now = true
		_float(Vector3(0, 1.5, -1.5), "%s board unlocked!" % THEMES[theme + 1].name, Color(THEMES[theme + 1].c), 44)
		Sfx.play("unlock", 1.3)
	score_lbl.pivot_offset = score_lbl.size / 2.0
	var tw := create_tween()
	tw.tween_property(score_lbl, "scale", Vector2(1.15, 1.15), 0.07)
	tw.tween_property(score_lbl, "scale", Vector2.ONE, 0.12)

func _float(world: Vector3, text: String, c: Color, size: int) -> void:
	var l := UI.label(text, size, c, true, true)
	ui.add_child(l)
	l.reset_size()
	l.position = cam.unproject_position(world) - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 70, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)

func _process(dt: float) -> void:
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - dt * 1.6)
		var s := trauma * trauma
		cam.position = cam_base + Vector3(sin(Time.get_ticks_msec() * 0.05) * 0.25 * s, 0, cos(Time.get_ticks_msec() * 0.043) * 0.2 * s)
	else:
		cam.position = cam_base
