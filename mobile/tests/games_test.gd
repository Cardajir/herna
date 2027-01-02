# Plays each rebuilt game a little through real touch events and saves screenshots.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --script res://tests/games_test.gd -- <outdir> [game ...]
extends SceneTree

var fails := 0
var out := "/tmp/games"

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false # only the frames of a shot are drawn; this needs --fixed-fps
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	var only := args.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	for name in ["water", "cars", "squad"]:
		if only.is_empty() or only.has(name):
			print("== " + name)
			await call("t_" + name)
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false

func tap(g: Node, pos: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = pos
	g._unhandled_input(t)
	await frames(2)
	t.pressed = false
	g._unhandled_input(t)
	await frames(2)

func open(scene: String, save: String) -> Node:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	var g: Node = load(scene).instantiate()
	root.add_child(g)
	await frames(30)
	return g

func t_water() -> void:
	var g: Node = await open("res://water.tscn", "user://water.json")
	await shot("water_start")
	var k: int = g.tubes.size() - 1
	var top0: int = g.tubes[0][-1]
	await tap(g, g.cam.unproject_position(g.nodes[0].root.position + Vector3(0, 1.1, 0)))
	check(g.sel == 0, "tapping a tube lifts it")
	await tap(g, g.cam.unproject_position(g.nodes[k].root.position + Vector3(0, 1.1, 0)))
	await frames(10)
	await shot("water_pour")
	await frames(90)
	check(g.tubes[k].size() >= 1 and g.tubes[k][0] == top0, "pouring moves the top colour into the empty tube")
	g._undo()
	check(g.tubes[k].is_empty(), "undo puts it back")
	# nearly solved board: one move left
	g.tubes = [[0, 0, 0], [0], [1, 1, 1, 1], []]
	for n in g.nodes:
		n.root.queue_free()
	g.nodes.clear()
	g._build()
	await frames(30)
	await tap(g, g.cam.unproject_position(g.nodes[1].root.position + Vector3(0, 1.1, 0)))
	await tap(g, g.cam.unproject_position(g.nodes[0].root.position + Vector3(0, 1.1, 0)))
	await frames(150)
	check(g.lvl == 2, "finishing the sort completes the level")
	await shot("water_win")
	g.queue_free()
	await frames(2)

func card_pos(g: Node, i: int) -> Vector2:
	return g.cam.unproject_position(g.cards[i].pos)

func tile_pos(g: Node, i: int) -> Vector2:
	return g.cam.unproject_position(g._world(i) + Vector3(0, 0.7, 0))

func free_pair(g: Node) -> Array:
	var fr: Array = g.alive.filter(func(i): return g._free(i, g.alive))
	for a in fr:
		for b in fr:
			if a != b and g.face[a] == g.face[b]:
				return [a, b]
	return []

func car_free(g: Node, car: Dictionary) -> bool:
	var o: Dictionary = g._occ(g.cars)
	return g._path(car).all(func(p): return not o.has(p))

func t_cars() -> void:
	var g: Node = await open("res://cars.tscn", "user://parking.json")
	await frames(40)
	await shot("cars_start")
	var blocked = null
	for c in g.cars:
		if not car_free(g, c):
			blocked = c
			break
	if blocked:
		await tap(g, g.cam.unproject_position(blocked.home))
		await frames(60)
		check(g.bumps == 1 and not blocked.gone, "a blocked car bumps and comes back")
	var guard := 0
	while g.cars.any(func(c): return not c.gone) and guard < 60:
		guard += 1
		for c in g.cars:
			if not c.gone and car_free(g, c):
				await tap(g, g.cam.unproject_position(c.home))
				await frames(8)
				break
		if guard == 2:
			await shot("cars_drive")
	await frames(120)
	check(g.lvl == 2, "clearing the lot wins the level")
	await shot("cars_win")
	g.queue_free()
	await frames(2)

func gate_value(n: int, op: Array) -> int:
	match op[0]:
		"add": return n + op[1]
		"mul": return n * op[1]
		"sub": return n - op[1]
	return n / 2

## A finger on the glass, in the units of the game. on: true down, false up, null moves there.
func finger(i: int, at: Vector2, on = null) -> void:
	var k := root.size.x / 720.0
	var e: InputEvent
	if on == null:
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = on
	e.index = i
	e.position = at * k
	Input.parse_input_event(e)
	await frames(2)

func t_squad() -> void:
	var g: Node = await open("res://squad.tscn", "user://squad.json")
	seed(11)
	await shot("squad_start")
	await finger(-7, Vector2(360, 600), true) # browsers may number fingers below zero
	check(g.state == "run", "touching starts the march")
	await finger(-7, Vector2(480, 600))
	await frames(12)
	check(g.cx > 1.0, "sliding right leads the squad right (%.1f)" % g.cx)
	g.charge = 1.0
	for i in 4: # until somebody is close enough to bomb
		await frames(20)
	var b: Control = g.hud._btn
	await finger(3, b.global_position + b.size / 2.0, true)
	await finger(3, b.global_position + b.size / 2.0, false)
	check(g.raid >= 0.0 and g.charge < 0.5, "a second finger calls the air strike")
	await finger(-7, Vector2(300, 600))
	await frames(12)
	check(g.cx < 0.5, "the first finger still steers (%.1f)" % g.cx)
	g.xp = g.xp_all * 0.05
	var k := 0
	while g.state != "pick" and k < 200:
		k += 1
		await frames(1)
	check(g.state == "pick", "experience brings a choice of powers")
	OS.delay_msec(300)
	await frames(20)
	await shot("squad_pick")
	var card: Control = g.hud.cards.find_children("*", "Button", true, false)[1]
	var at := card.get_global_rect().get_center()
	await finger(4, at, true)
	await finger(4, at, false)
	check(g.powers.size() == 1, "a card is picked by a tap while the thumb stays down")
	await finger(-7, Vector2(300, 600), false)
	check(g.touch == null, "letting go is noticed")
	# the rest is played by the bot
	var bot = load("res://tests/squad_bot.gd").new()
	var peak := 0
	var saw_boss := false
	var gun := false
	k = 0
	while g.state in ["run", "boss", "pick"] and k < 9000:
		k += 1
		bot.play(g)
		peak = maxi(peak, g.n)
		saw_boss = saw_boss or g.state == "boss"
		gun = gun or g.weapon_lvl > 0
		await frames(1)
		if k == 300:
			await shot("squad_run")
	check(peak > 15, "gates and rescues grow the squad (peak %d)" % peak)
	check(gun, "a crate gives a weapon")
	check(saw_boss, "the march reaches the boss")
	check(g.state in ["won", "lost"], "the street ends (%s)" % g.state)
	await frames(120)
	await shot("squad_end")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://squad.json"))
	check(int(saved.coins) > 0 and int(saved.lvl) == (2 if g.state == "won" else 1), "coins and the street are saved")
	g.queue_free()
	await frames(2)
