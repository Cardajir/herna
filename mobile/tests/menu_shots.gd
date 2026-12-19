# Screenshots of the menu and Block Puzzle, plus a scripted Block Puzzle game that must clear lines and end.
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/menu_shots.gd -- <outdir>
extends SceneTree

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "/tmp/menu"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390, 844)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://blocks.json"))
	var hub: Node = load("res://hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	await _shot(out + "/hub.png")
	var sc: ScrollContainer = hub.find_children("*", "ScrollContainer", true, false)[0]
	sc.scroll_vertical = 2000
	await frames(5)
	await _shot(out + "/hub2.png")
	hub.queue_free()
	var g: Node = load("res://blocks.tscn").instantiate()
	root.add_child(g)
	for i in 30:
		await process_frame
	await _shot(out + "/blocks_start.png")
	# fill row 0 except one cell with a known colour, then place a single block there
	for c in 7:
		var b: Node3D = g._block(g.PAL[c])
		b.position = g._cell_pos(c)
		g.add_child(b)
		g.grid[c] = {"c": g.PAL[c], "n": b}
	g.hand[0].n.queue_free()
	var one := Node3D.new()
	g.add_child(one)
	g.hand[0] = {"s": [[0, 0]], "c": g.PAL[3], "n": one, "w": 1, "h": 1}
	# drag it with touch events onto cell (0, 7)
	var target: Vector2 = g.cam.unproject_position(g._cell_pos(7) - g.LIFT)
	var start: Vector2 = g.cam.unproject_position(g.SLOTS[0])
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = start
	g._unhandled_input(t)
	for k in 6:
		var d := InputEventScreenDrag.new()
		d.position = start.lerp(target, (k + 1) / 6.0)
		g._unhandled_input(d)
		await process_frame
	await _shot(out + "/blocks_drag.png")
	t.pressed = false
	t.position = target
	g._unhandled_input(t)
	for i in 70:
		await process_frame
	check(g.score >= 11, "placing a block that completes a row scores the clear (score %d)" % g.score)
	var row_empty := true
	for c in 8:
		if g.grid[c] != null:
			row_empty = false
	check(row_empty, "the full row was cleared")
	# fill the board in a checker so nothing fits, then trigger the end
	for i in 64:
		if g.grid[i] == null and (i % 8 + i / 8) % 2 == 0:
			var b: Node3D = g._block(g.PAL[i % 8])
			b.position = g._cell_pos(i)
			g.add_child(b)
			g.grid[i] = {"c": g.PAL[i % 8], "n": b}
	for i in 3:
		if g.hand[i]:
			g.hand[i].n.queue_free()
		var n := Node3D.new()
		g.add_child(n)
		g.hand[i] = {"s": [[0, 0], [0, 1]], "c": g.PAL[0], "n": n, "w": 2, "h": 1}
	g._check_over()
	for i in 120:
		await process_frame
	check(g.over, "the game ends when no piece fits")
	await _shot(out + "/blocks_over.png")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
