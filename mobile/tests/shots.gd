# Quick look at a level: the start, then every area opened. Saves screenshots only.
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/shots.gd -- <lvl> <outdir>
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lvl := int(args[0]) if args.size() > 0 else 1
	var out := args[1] if args.size() > 1 else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(out)
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": lvl}))
	f = null
	root.size = Vector2i(390, 844)
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	await _shot(main, out + "/0_card.png")
	main._on_card_button("ready")
	main.hint_lbl.text = ""
	for i in 40:
		await process_frame
	await _shot(main, out + "/a_start.png")
	# hold a finger down and drag, to see the joystick
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = Vector2(360, 1150)
	main._unhandled_input(t)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = Vector2(400, 1100)
	main._unhandled_input(d)
	for i in 20:
		await process_frame
	await _shot(main, out + "/a2_joystick.png")
	t.pressed = false
	main._unhandled_input(t)
	for id in ["zone_w", "zone_n", "zone_e"]:
		main.bought[id] = true
		main._open_zone(id, false)
	main.zoom = main._zoom_goal()
	main.R.hire.lv = 2
	main._add_helper(0)
	main._add_helper(1)
	for p in [[-8.0, -2.0, "b_west"], [-3.0, -8.0, "c_north"], [9.0, -6.0, "d_east"]]:
		main.player.x = p[0]
		main.player.z = p[1]
		main.cam_t = Vector3(p[0], 0, p[1])
		for i in 30:
			await process_frame
		await _shot(main, out + "/" + p[2] + ".png")
	main.cash = 1234
	main._show_cash()
	main._banner("New area unlocked", "Carrot field")
	for i in 20:
		await process_frame
	await _shot(main, out + "/e_banner.png")
	main._level_done()
	for i in 40:
		await process_frame
	await _shot(main, out + "/f_win.png")
	quit(0)

func _shot(main: Node, path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
