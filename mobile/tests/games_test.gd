# Plays each rebuilt game a little through real touch events and saves screenshots.
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/games_test.gd -- <outdir> [game ...]
extends SceneTree

var fails := 0
var out := "/tmp/games"

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	var only := args.slice(1)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	for name in ["water", "memory", "mahjong", "cars", "birdie", "crowd", "zombie"]:
		if only.is_empty() or only.has(name):
			print("== " + name)
			await call("t_" + name)
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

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

func t_memory() -> void:
	var g: Node = await open("res://memory.tscn", "user://memory.json")
	await frames(40)
	await shot("memory_start")
	var a := 0
	var b := -1
	var miss := -1
	for i in range(1, g.cards.size()):
		if g.cards[i].icon == g.cards[0].icon:
			b = i
		elif miss < 0:
			miss = i
	await tap(g, card_pos(g, 0))
	await tap(g, card_pos(g, miss))
	await frames(10)
	await shot("memory_two")
	await frames(120)
	check(not g.cards[0].open and not g.cards[miss].open, "a wrong pair turns back over")
	await tap(g, card_pos(g, a))
	await tap(g, card_pos(g, b))
	await frames(60)
	check(g.cards[a].done and g.cards[b].done and g.moves == 2, "a matching pair stays open")
	# open everything else pair by pair
	for i in g.cards.size():
		if g.cards[i].done:
			continue
		for j in range(i + 1, g.cards.size()):
			if not g.cards[j].done and g.cards[j].icon == g.cards[i].icon:
				await tap(g, card_pos(g, i))
				await tap(g, card_pos(g, j))
				await frames(45)
				break
	await frames(90)
	check(g.lvl == 2, "clearing the board completes the level")
	await shot("memory_win")
	g.queue_free()
	await frames(2)

func tile_pos(g: Node, i: int) -> Vector2:
	return g.cam.unproject_position(g._world(i) + Vector3(0, 0.7, 0))

func free_pair(g: Node) -> Array:
	var fr: Array = g.alive.filter(func(i): return g._free(i, g.alive))
	for a in fr:
		for b in fr:
			if a != b and g.face[a] == g.face[b]:
				return [a, b]
	return []

func t_mahjong() -> void:
	var g: Node = await open("res://mahjong.tscn", "user://mahjong.json")
	await frames(80)
	await shot("mahjong_start")
	var p := free_pair(g)
	check(p.size() == 2, "the deal has a free pair")
	await tap(g, tile_pos(g, p[0]))
	await frames(30)
	check(g.held.size() == 1, "a free tile moves to the tray")
	await shot("mahjong_tray")
	await tap(g, tile_pos(g, p[1]))
	await frames(60)
	check(g.held.is_empty() and not g.alive.has(p[0]), "two equal tiles in the tray clear")
	# leave a single free pair on the board and finish it
	var q := free_pair(g)
	for i in g.alive.duplicate():
		if not q.has(i):
			g.alive.erase(i)
			g.tiles[i].hide()
	g._refresh()
	await tap(g, tile_pos(g, q[0]))
	await frames(30)
	await tap(g, tile_pos(g, q[1]))
	await frames(120)
	check(g.lvl == 2, "clearing every tile wins the level")
	await shot("mahjong_win")
	g.queue_free()
	await frames(2)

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

func t_birdie() -> void:
	var g: Node = await open("res://birdie.tscn", "user://birdie.json")
	await shot("birdie_start")
	await tap(g, Vector2(195, 500))
	check(g.state == "play", "a tap starts the flight")
	# autopilot: flap when below the next gap
	var n := 0
	while g.state == "play" and n < 1400 and g.score < 4:
		n += 1
		var target := 7.0
		for p in g.pipes:
			if p.x > g.BIRD_X - 0.9:
				target = p.gap - 0.75
				break
		if g.y < target and g.vy < 2.0:
			await tap(g, Vector2(195, 500))
		else:
			await frames(1)
		if n == 200:
			await shot("birdie_fly")
	check(g.score >= 3, "flying through gaps scores (score %d)" % g.score)
	var guard := 0
	while g.state == "play" and guard < 600:
		guard += 1
		await frames(1)
	await frames(90)
	check(g.state == "dead", "hitting the ground or a pipe ends the run")
	await shot("birdie_over")
	g.queue_free()
	await frames(2)

func gate_value(n: int, op: Array) -> int:
	match op[0]:
		"add": return n + op[1]
		"mul": return n * op[1]
		"sub": return n - op[1]
	return n / 2

func t_crowd() -> void:
	var g: Node = await open("res://crowd.tscn", "user://crowd.json")
	await shot("crowd_start")
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = Vector2(195, 600)
	g._unhandled_input(t)
	check(g.state == "run", "touching starts the run")
	var max_n := 1
	var k := 0
	while g.state in ["run", "fight", "stairs"] and k < 4000:
		k += 1
		for gate in g.gates:
			if not gate.done:
				var a := gate_value(g.n, gate.ops[0])
				var b := gate_value(g.n, gate.ops[1])
				g.cx = move_toward(g.cx, -1.6 if a >= b else 1.6, 0.25)
				break
		max_n = maxi(max_n, g.n)
		await frames(1)
		if k == 150:
			await shot("crowd_run")
		if g.state == "fight" and not FileAccess.file_exists(out + "/crowd_fight.png"):
			await shot("crowd_fight")
		if g.state == "stairs" and not FileAccess.file_exists(out + "/crowd_stairs.png"):
			await shot("crowd_stairs")
	check(max_n > 1, "gates grow the crowd (peak %d)" % max_n)
	check(g.state in ["won", "lost"], "the run ends (%s)" % g.state)
	await frames(60)
	await shot("crowd_end")
	g.queue_free()
	await frames(2)

func t_zombie() -> void:
	for f in ["zombie_run", "zombie_boss"]:
		DirAccess.remove_absolute("%s/%s.png" % [out, f])
	var g: Node = await open("res://zombie.tscn", "user://zombie.json")
	await shot("zombie_start")
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = Vector2(195, 600)
	g._unhandled_input(t)
	check(g.state == "run", "touching starts the march")
	var peak := 0
	var k := 0
	var saw_boss := false
	while g.state in ["run", "boss"] and k < 6000:
		k += 1
		var tx := 0.0
		for gate in g.gates:
			if not gate.done and gate.v > 0 and gate.z < g.cz:
				tx = gate.x
				break
		g.cx = move_toward(g.cx, tx, 0.15)
		peak = maxi(peak, g.n)
		saw_boss = saw_boss or g.state == "boss"
		await frames(1)
		if k == 200:
			await shot("zombie_run")
		if g.state == "boss" and not FileAccess.file_exists(out + "/zombie_boss.png"):
			await frames(20)
			await shot("zombie_boss")
	check(peak > 3, "good gates grow the squad (peak %d)" % peak)
	check(saw_boss, "the march reaches the boss")
	check(g.state in ["won", "lost"], "the level ends (%s)" % g.state)
	await frames(60)
	await shot("zombie_end")
	g.queue_free()
	await frames(2)
