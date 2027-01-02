# The whole way through the app by real touches: menu, swipe, start, pause, sound, next level, home.
# xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 --script res://tests/app_test.gd -- <outdir> [game to start]
extends SceneTree

var fails := 0
var out := "/tmp/app"
var loader: Node

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _initialize() -> void:
	create_timer(55.0, true, false, true).timeout.connect(quit.bind(2)) # never hang
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var id: String = args[1] if args.size() > 1 else "parking"
	DirAccess.make_dir_recursive_absolute(out)
	for f in DirAccess.get_files_at("user://"):
		if f.ends_with(".json"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	var s := FileAccess.open("user://squad.json", FileAccess.WRITE)
	s.store_string('{"lvl": 4, "coins": 120}')
	s.close()
	loader = root.get_node("Loader")
	loader.prefs = {}
	change_scene_to_file("res://hub.tscn")
	await scene_changed
	await shot("0_boot")
	await wait(1.3)
	await shot("1_menu")
	var hub: Node = current_scene
	check(hub.at == 0, "the menu opens on the first game")
	await swipe(-0.5)
	await wait(0.7)
	check(hub.at == 1, "a swipe brings the next game")
	check(hub.pages[1].level_lbl.text == "Level 4", "the page shows the saved level")
	await shot("2_swiped")
	await swipe(0.5, 0.25, true)
	await wait(0.6)
	check(hub.at == 0, "a swipe back")
	await swipe(0.4)
	await wait(0.6)
	check(hub.at == 0 and absf(hub.pos) < 0.01, "the first page holds at the edge")
	var i := Games.index(id)
	await tap(hub.thumbs[i].get_global_rect().get_center())
	await wait(0.9)
	check(hub.at == i, "a tap on a small picture opens its page")
	await shot("3_chosen")
	var was: bool = loader.sound_on()
	await tap(hub.sound_btn.get_global_rect().get_center())
	check(loader.sound_on() != was and AudioServer.is_bus_mute(0) == was, "the sound button turns the sound off")
	await tap(hub.sound_btn.get_global_rect().get_center())
	var t0 := Time.get_ticks_msec()
	await tap(hub.pages[i].action.get_global_rect().get_center())
	await wait(0.16)
	await shot("4_morph")
	var last := 0.0
	var back := false
	var steps := 0
	var worst := 0
	var t := Time.get_ticks_msec()
	while loader.busy:
		await process_frame
		worst = maxi(worst, Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec()
		for p in loader.get_children():
			if "_shown" in p:
				back = back or p._shown < last
				steps += int(p._shown > last + 0.001)
				if last < 0.5 and p._shown >= 0.5 and p.busy >= 1.0:
					last = p._shown
					await shot("5_loading")
				last = p._shown
	print("loading took %d ms, longest stop %d ms, the bar moved %d times" % [Time.get_ticks_msec() - t0, worst, steps])
	check(not back and steps >= 4, "the bar only goes forward, in several steps")
	await wait(0.16)
	await shot("6_opening")
	await wait(1.2)
	for k in 200:
		if loader.get_child_count() > 0:
			await process_frame
	check(current_scene.scene_file_path == Games.find(id).scene and loader.get_child_count() == 0 and not paused, "the game runs and nothing covers it")
	await shot("7_game")
	var pause: Node = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n.has_method("close"))[0]
	await tap(pause.btn.get_global_rect().get_center())
	await wait(0.5)
	check(paused and pause.sheet != null, "pause stops the game")
	await shot("8_pause")
	await tap(button(pause, "Resume"))
	await wait(0.2)
	check(not paused and pause.sheet == null, "resume")
	loader.again()
	await wait(0.1)
	while loader.busy:
		await process_frame
	for k in 200: # the poster opens in 0.4 s of game time, which is longer on a slow machine
		if loader.get_child_count() > 0:
			await process_frame
	check(not paused and loader.get_child_count() == 0, "the next level starts")
	pause = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n.has_method("close"))[0]
	await tap(pause.btn.get_global_rect().get_center())
	await wait(0.4)
	await tap(button(pause, "All games"))
	await wait(0.1)
	while loader.busy:
		await process_frame
	await shot("9_home")
	await wait(0.7)
	check(current_scene.name == "Hub" and current_scene.at == i and not paused, "home opens the menu on the game just played")
	await swipe(-0.5 if i == 0 else 0.5)
	await wait(0.5)
	check(current_scene.at != i, "the menu takes touches again")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)

func button(pause: Node, text: String) -> Vector2:
	for b in pause.find_children("*", "Button", true, false):
		if b.text == text or (b.has_meta("label") and b.get_meta("label").text == text):
			return b.get_global_rect().get_center()
	return Vector2.ZERO

func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

func tap(at: Vector2) -> void:
	await touch(at, true)
	await process_frame
	await touch(at, false)
	await process_frame

## by: share of the screen width. slow: no flick, the finger stops before it lifts.
func swipe(by: float, y := 0.35, slow := false) -> void:
	var view := root.get_visible_rect().size
	var a := Vector2(view.x * (0.5 - by / 2.0), view.y * y)
	var b := a + Vector2(view.x * by * (1.15 if slow else 1.0), 0)
	await touch(a, true)
	for k in 6:
		var e := InputEventScreenDrag.new()
		e.position = root.get_final_transform() * a.lerp(b, (k + 1) / 6.0)
		e.relative = root.get_final_transform().basis_xform((b - a) / 6.0)
		Input.parse_input_event(e)
		await process_frame
	if slow:
		await wait(0.15)
	await touch(b, false)
