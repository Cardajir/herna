## Mahjong: tap free tiles (nothing on top) to move them into a tray of four. Two equal tiles in the tray
## clear. Fill the tray with no pair and the level is lost. Clear the whole pile to win.
extends GameBase

const SAVE := "user://mahjong.json"
const SLOTS := 4
const TX := 1.04
const TZ := 1.34
const TY := 0.72
const TRAY_POS := Vector3(0, 0, 8.4)
const DOT_COLS := [Color("#e2483d"), Color("#2f7bff"), Color("#1a9a5a")]
const PATS := {1: [[0.5, 0.5]], 2: [[0.5, 0.28], [0.5, 0.72]], 3: [[0.25, 0.22], [0.5, 0.5], [0.75, 0.78]],
	4: [[0.3, 0.28], [0.7, 0.28], [0.3, 0.72], [0.7, 0.72]], 5: [[0.3, 0.25], [0.7, 0.25], [0.5, 0.5], [0.3, 0.75], [0.7, 0.75]],
	6: [[0.3, 0.22], [0.7, 0.22], [0.3, 0.5], [0.7, 0.5], [0.3, 0.78], [0.7, 0.78]],
	7: [[0.25, 0.18], [0.5, 0.26], [0.75, 0.34], [0.3, 0.6], [0.7, 0.6], [0.3, 0.84], [0.7, 0.84]],
	8: [[0.3, 0.15], [0.7, 0.15], [0.3, 0.38], [0.7, 0.38], [0.3, 0.62], [0.7, 0.62], [0.3, 0.85], [0.7, 0.85]],
	9: [[0.22, 0.2], [0.5, 0.2], [0.78, 0.2], [0.22, 0.5], [0.5, 0.5], [0.78, 0.5], [0.22, 0.8], [0.5, 0.8], [0.78, 0.8]]}

var lvl := 1
var pos := []          # [layer, row, col]
var face := []
var alive := []
var tiles := []        # Node3D per tile
var held := []
var busy := false
var over := false
var faces := {}        # kind -> ImageTexture
var face_mats := {}
var dark_mats := {}
var combo := 0
var last_pair := 0
var lvl_lbl: Label

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	palette(Color("#a8f0d0"), Color("#1f5a6a"))
	setup(Color("#0b3326"), Vector3(0, 12.5, 8.6), Vector3(0, 0, 2.9), 40.0)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor.mesh = pm
	floor.material_override = Look.floor_mat(Color("#2aa077"), Color("#0b3326"), 14.0, Vector2(0, 1.0))
	add_child(floor)
	lvl_lbl = hud_chip("Level", str(lvl), 110)
	tool_row([tool_button("Undo", _undo), tool_button("Shuffle", _shuffle)])
	inst(W + "mahjong_tray.glb", TRAY_POS)
	_layout_positions()
	_deal()

func _layout_positions() -> void:
	pos.clear()
	for r in 8:
		for c in 7:
			if not ((r == 0 or r == 7) and (c == 0 or c == 6)):
				pos.append([0, r, c])
	for r in 5:
		for c in range(1, 6):
			pos.append([1, r + 1.5, c])
	for r in range(3, 5):
		for c in range(2, 5):
			pos.append([2, r, c])
	pos.append([3, 3.5, 3])

func _world(i: int) -> Vector3:
	var p: Array = pos[i]
	return Vector3((p[2] - 3) * TX, p[0] * TY, (p[1] - 3.5) * TZ - 1.6)

func _free(i: int, set: Array) -> bool:
	var p: Array = pos[i]
	for j in set:
		if j == i:
			continue
		var q: Array = pos[j]
		if q[0] > p[0] and absf(q[1] - p[1]) < 0.99 and absf(q[2] - p[2]) < 0.99:
			return false
	return true

## Deal so the board is always solvable: pair tiles in the order they could be removed.
func _deal() -> void:
	var order := []
	for attempt in 80:
		var set := range(pos.size())
		order = []
		while not set.is_empty():
			var fr := set.filter(func(i): return _free(i, set))
			if fr.size() < 2:
				break
			fr.shuffle()
			order.append([fr[0], fr[1]])
			set = set.filter(func(i): return i != fr[0] and i != fr[1])
		if set.is_empty():
			break
	var kinds := range(27)
	kinds.shuffle()
	kinds = kinds.slice(0, mini(27, 9 + lvl * 3))
	var pool := []
	while pool.size() < order.size():
		var k := kinds.duplicate()
		k.shuffle()
		pool.append_array(k)
	face.resize(pos.size())
	for k in order.size():
		face[order[k][0]] = pool[k]
		face[order[k][1]] = pool[k]
	alive = range(pos.size())
	for i in pos.size():
		var t := _tile(face[i])
		var w := _world(i)
		t.position = w + Vector3(0, 8, 0)
		tiles.append(t)
		var tw := create_tween()
		tw.tween_interval(pos[i][0] * 0.25 + randf() * 0.3)
		tw.tween_property(t, "position", w, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh()

func _tile(kind: int) -> Node3D:
	var t := inst(W + "mahjong_tile.glb")
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.84, 1.14)
	q.mesh = pm
	q.position.y = 0.706
	q.name = "face"
	t.add_child(q)
	t.set_meta("kind", kind)
	return t

func _face_tex(kind: int) -> ImageTexture:
	if faces.has(kind):
		return faces[kind]
	var w := 96
	var h := 128
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.99, 0.97, 0.9))
	var suit := kind / 9
	var n := kind % 9 + 1
	for k in PATS[n].size():
		var p: Array = PATS[n][k]
		var cx := int(p[0] * w)
		var cy := int(p[1] * h)
		match suit:
			0:
				var r := 17 if n == 1 else (12 if n <= 4 else 9)
				_disc(img, cx, cy, r, DOT_COLS[k % 3] if n > 1 else DOT_COLS[0])
				_disc(img, cx, cy, int(r * 0.45), Color(1, 1, 1, 1))
			1:
				var bh := 34 if n <= 4 else (24 if n <= 6 else 20)
				img.fill_rect(Rect2i(cx - 5, cy - bh / 2, 10, bh), Color("#1a9a5a") if not (k % 3 == 2 and n > 4) else Color("#e2483d"))
				img.fill_rect(Rect2i(cx - 5, cy - 1, 10, 3), Color("#0d4a3a"))
			_:
				var r2 := 15 if n <= 3 else 11
				_diamond(img, cx, cy, r2, Color("#8a46d8") if k % 2 == 0 else Color("#ff8a1a"))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	faces[kind] = tex
	return tex

func _disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(-r, r + 1):
		var half := int(sqrt(float(r * r - y * y)))
		img.fill_rect(Rect2i(cx - half, cy + y, half * 2 + 1, 1), c)

func _diamond(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(-r, r + 1):
		var half := r - absi(y)
		img.fill_rect(Rect2i(cx - half, cy + y, half * 2 + 1, 1), c)

func _face_mat(kind: int, dark: bool) -> Material:
	var dict := dark_mats if dark else face_mats
	if not dict.has(kind):
		dict[kind] = Look.toon(Color(0.6, 0.6, 0.66) if dark else Color(0.97, 0.96, 0.92), {"tex": _face_tex(kind), "spec": 0.4})
	return dict[kind]

func _refresh() -> void:
	for i in alive:
		var t: Node3D = tiles[i]
		var dark := not _free(i, alive)
		(t.get_node("face") as MeshInstance3D).material_override = _face_mat(face[i], dark)
		var body_c := Color(0.78, 0.77, 0.72) if dark else Color(0.99, 0.97, 0.9)
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "body":
				(mi as MeshInstance3D).material_override = mat(body_c, 0.35)

func _slot(k: int) -> Vector3:
	return TRAY_POS + Vector3(-2.07 + k * 1.38, 0.25, 0)

func _unhandled_input(event: InputEvent) -> void:
	if busy or over or not (event is InputEventScreenTouch and event.pressed):
		return
	# topmost tile under the finger
	var best := -1
	var best_layer := -1
	for i in alive:
		var w := _world(i)
		var p := ground(event.position, w.y + 0.7)
		if absf(p.x - w.x) < TX * 0.5 and absf(p.z - w.z) < TZ * 0.5 and pos[i][0] > best_layer:
			best = i
			best_layer = pos[i][0]
	if best < 0:
		return
	if not _free(best, alive):
		Sfx.play("pay", 0.7)
		var t: Node3D = tiles[best]
		var tw := create_tween()
		var x0 := t.position.x
		tw.tween_property(t, "position:x", x0 + 0.1, 0.05)
		tw.tween_property(t, "position:x", x0 - 0.1, 0.08)
		tw.tween_property(t, "position:x", x0, 0.05)
		return
	if held.size() >= SLOTS:
		return
	_take(best)

func _take(i: int) -> void:
	busy = true
	Sfx.play("pick", 1.1)
	var same := -1
	for k in held.size():
		if face[held[k]] == face[i]:
			same = k
	var k := same + 1 if same >= 0 else held.size()
	held.insert(k, i)
	alive.erase(i)
	_refresh()
	var t: Node3D = tiles[i]
	_arrange(i)
	var tw := create_tween()
	tw.set_parallel(true)
	var mid := (t.position + _slot(k)) / 2.0 + Vector3(0, 2.5, 0)
	tw.tween_property(t, "position", mid, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(t, "position", _slot(k), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Sfx.play("drop", 1.1)
	_land(i)

func _arrange(skip := -1) -> void:
	for k in held.size():
		if held[k] != skip:
			create_tween().tween_property(tiles[held[k]], "position", _slot(k), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _land(i: int) -> void:
	var pair := held.filter(func(x): return face[x] == face[i])
	if pair.size() >= 2:
		var now := Time.get_ticks_msec()
		combo = combo + 1 if now - last_pair < 3000 else 1
		last_pair = now
		var a: int = pair[0]
		var b: int = pair[1]
		var mid: Vector3 = (tiles[a].position + tiles[b].position) / 2.0
		Sfx.play("unlock", 1.0 + mini(combo, 6) * 0.04)
		float_text(mid + Vector3(0, 1.2, 0), "Combo x%d" % combo if combo > 1 else "Match", Color.WHITE if combo < 2 else Color("#ffd23f"), 32)
		for x in [a, b]:
			var t: Node3D = tiles[x]
			var tw := create_tween()
			tw.tween_property(t, "scale", Vector3.ONE * 1.2, 0.08)
			tw.tween_property(t, "scale", Vector3.ONE * 0.01, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(t.hide)
		burst(mid + Vector3(0, 0.6, 0), Color("#ffd23f"), 12, 5.0, 0.13)
		if combo >= 3:
			shake(0.3)
		await get_tree().create_timer(0.28).timeout
		held.erase(a)
		held.erase(b)
		_arrange()
		busy = false
		if alive.is_empty() and held.is_empty():
			_win()
		return
	if held.size() >= SLOTS:
		over = true
		busy = false
		shake(0.5)
		Sfx.play("lose")
		for x in held:
			for mi in tiles[x].find_children("*", "MeshInstance3D", true, false):
				if mi.name != "face":
					(mi as MeshInstance3D).material_override = mat(Color("#8a8a90"), 0.5)
		await get_tree().create_timer(0.9).timeout
		sheet("Mahjong", "Tray full", "There was no pair to clear. Keep a free slot for the next match.", [["Level", str(lvl)], ["Tiles left", str(alive.size() + held.size())]], "Try again", func() -> void: get_tree().reload_current_scene())
		return
	busy = false

func _win() -> void:
	over = true
	await get_tree().create_timer(0.35).timeout
	Sfx.play("win")
	confetti(Vector3(0, 1, 0))
	var done := lvl
	lvl += 1
	save_json(SAVE, {"lvl": lvl})
	sheet("Mahjong", "Level %d cleared" % done, "Every tile is gone.", [], "Next level", func() -> void: get_tree().reload_current_scene())

func _undo() -> void:
	if busy or over or held.is_empty():
		return
	var i: int = held.pop_back()
	alive.append(i)
	var t: Node3D = tiles[i]
	create_tween().tween_property(t, "position", _world(i), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh()

func _shuffle() -> void:
	if busy or over:
		return
	var fs := alive.map(func(i): return face[i])
	fs.shuffle()
	for k in alive.size():
		var i: int = alive[k]
		face[i] = fs[k]
		var t: Node3D = tiles[i]
		var tw := create_tween()
		tw.tween_interval(k * 0.006)
		tw.tween_property(t, "rotation:z", PI, 0.15)
		tw.tween_callback(func() -> void:
			t.rotation.z = 0.0)
	Sfx.play("newpad")
	await get_tree().create_timer(0.4).timeout
	_refresh()

func _process(dt: float) -> void:
	_update_shake(dt)
