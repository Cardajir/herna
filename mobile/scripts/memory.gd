## Memory: turn two cards; matching pictures stay open. Clear the board in as few moves as you can.
extends GameBase

const SAVE := "user://memory.json"
const ICONS := ["chicken", "pigeon", "gull", "tree_round", "cactus", "car", "tractor", "pumpkins", "plate_burger",
	"bowl_stew", "crate_tomato", "crate_carrot", "windmill", "food_truck", "well", "fountain", "van", "tree_palm"]
const SIZES := [[4, 3], [4, 4], [5, 4], [6, 4], [6, 5]]
const CW := 1.45
const CH := 1.85

var lvl := 1
var cards := []      # {"n": Node3D, "icon": int, "open": bool, "done": bool, "pos": Vector3}
var first := -1
var busy := false
var moves := 0
var found := 0
var moves_lbl: Label

func _ready() -> void:
	lvl = int(load_json(SAVE).get("lvl", 1))
	palette(Color("#ffb3d1"), Color("#6a2a7a"))
	setup(Color("#3d1435"), Vector3(0, 14, 4), Vector3(0, 0, 0.2), 46.0)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor.mesh = pm
	floor.material_override = Look.floor_mat(Color("#d2578f"), Color("#3a0f30"), 13.0, Vector2(0, 0.5))
	floor.position.y = -0.1
	add_child(floor)
	hud_chip("Level", str(lvl), 110)
	moves_lbl = hud_chip("Moves", "0", 120)
	_deal()

func _deal() -> void:
	var sz: Array = SIZES[mini(lvl - 1, SIZES.size() - 1)]
	var cols: int = sz[0]
	var rows: int = sz[1]
	var pairs := cols * rows / 2
	var pool := ICONS.duplicate()
	pool.shuffle()
	var deck := []
	for i in pairs:
		deck.append(i)
		deck.append(i)
	deck.shuffle()
	var gw := cols * CW
	var gh := rows * CH
	var dist := maxf((gw / 2.0 + 0.6) / tan(deg_to_rad(cam.fov / 2.0)), gh * 1.05)
	cam_look = Vector3(0, 0, 0.5)
	cam_base = cam_look + Vector3(0, 1, 0.22).normalized() * dist
	cam.position = cam_base
	cam.look_at(cam_look, Vector3.UP)
	for i in deck.size():
		var c := i % cols
		var r := i / cols
		var pos := Vector3((c - (cols - 1) / 2.0) * CW, 0, (r - (rows - 1) / 2.0) * CH)
		var root := Node3D.new()
		add_child(root)
		var card: Node3D = load(W + "memory_card.glb").instantiate()
		Look.stylize(card, {"rim": 0.15})
		root.add_child(card)
		var icon := _icon(pool[deck[i]])
		icon.position.y = 0.06
		root.add_child(icon)
		root.position = pos + Vector3(0, 6, 0)
		root.rotation.z = PI
		cards.append({"n": root, "icon": deck[i], "open": false, "done": false, "pos": pos})
		var tw := create_tween()
		tw.tween_interval(i * 0.03)
		tw.tween_property(root, "position", pos, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## A model shrunk to fit on a card face.
func _icon(name: String) -> Node3D:
	var holder := Node3D.new()
	var n: Node3D = load(W + name + ".glb").instantiate()
	Look.stylize(n)
	holder.add_child(n)
	var box := AABB()
	var first_box := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.transform * m.get_aabb()
		box = b if first_box else box.merge(b)
		first_box = false
	var s := 0.95 / maxf(box.size.x, maxf(box.size.z, box.size.y * 0.8))
	n.scale = Vector3.ONE * s
	n.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
	n.rotation_degrees.y = 20
	return holder

func _unhandled_input(event: InputEvent) -> void:
	if busy or not (event is InputEventScreenTouch and event.pressed):
		return
	var p := ground(event.position)
	for i in cards.size():
		var c: Dictionary = cards[i]
		if c.open or c.done:
			continue
		if absf(p.x - c.pos.x) < CW * 0.48 and absf(p.z - c.pos.z) < CH * 0.48:
			_flip(i)
			return

func _turn(i: int, up: bool) -> void:
	var c: Dictionary = cards[i]
	c.open = up
	var n: Node3D = c.n
	var tw := create_tween()
	tw.tween_property(n, "position:y", 0.7, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation:z", 0.0 if up else PI, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(n, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _flip(i: int) -> void:
	Sfx.play("pick", 1.15)
	_turn(i, true)
	if first < 0:
		first = i
		return
	var a := first
	first = -1
	moves += 1
	moves_lbl.text = str(moves)
	bump(moves_lbl)
	busy = true
	await get_tree().create_timer(0.45).timeout
	if cards[a].icon == cards[i].icon:
		cards[a].done = true
		cards[i].done = true
		found += 1
		Sfx.play("unlock", 1.0 + found * 0.02)
		for k in [a, i]:
			var n: Node3D = cards[k].n
			burst(cards[k].pos + Vector3(0, 0.4, 0), Color("#ffd23f"), 8, 4.5, 0.12)
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 1.12, 0.1)
			tw.tween_property(n, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		busy = false
		if found * 2 == cards.size():
			_win()
	else:
		Sfx.play("pay", 0.7)
		await get_tree().create_timer(0.35).timeout
		_turn(a, false)
		_turn(i, false)
		await get_tree().create_timer(0.5).timeout
		busy = false

func _win() -> void:
	busy = true
	await get_tree().create_timer(0.5).timeout
	Sfx.play("win")
	confetti(Vector3(0, 1, 0))
	var done := lvl
	lvl += 1
	var d := load_json(SAVE)
	var key := "best%d" % done
	var best := mini(int(d.get(key, 9999)), moves)
	d[key] = best
	d["lvl"] = lvl
	save_json(SAVE, d)
	sheet("Memory", "Level %d cleared" % done, "", [["Moves", str(moves)], ["Best", str(best)]], "Next level", func() -> void: get_tree().reload_current_scene())

func _process(dt: float) -> void:
	_update_shake(dt)
