# Plays Farm Rush through real touch events and saves screenshots.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/playtest.gd -- [lvl] [outdir]
extends SceneTree

var main: Node
var failed := 0
var out_dir := "/tmp/fr"
const FWD := Vector2(-0.416, -0.909)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lvl := int(args[0]) if args.size() > 0 else 1
	if args.size() > 1:
		out_dir = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": lvl}))
	f = null
	root.size = Vector2i(390, 844)
	RenderingServer.render_loop_enabled = false # only the frames of a screenshot are drawn; this needs --fixed-fps
	await process_frame
	main = load("res://farm.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	await shot("0_start")
	main._on_card_button("ready")
	await frames(5)
	# newcomer route: pile -> stall -> money -> first pad
	var k0: Dictionary = main.kinds[0]
	await walk_to(k0.x, k0.z + 0.8, 12.0)
	await secs(4.0)
	check(main.player.stack.size() > 0, "picked goods at the pile")
	await shot("1_carry")
	await walk_to(2.2, 2.3, 16.0)
	await secs(2.0)
	check(main.table_stack.size() > 0 or main.served > 0, "dropped goods on the counter")
	await secs(5.0)
	await shot("2_stall")
	check(main.served > 0, "a customer was served")
	await walk_to(-0.6, 2.4, 6.0)
	await secs(2.5)
	check(main.cash > 0, "collected cash")
	await shot("3_cash")
	# upgrade the first goods, open the west area, walk into it, then hire a helper
	main.cash += 3000
	var p0: Dictionary = main.R.p0
	await walk_to(p0.x, p0.z, 8.0)
	await secs(1.6)
	check(p0.lv > 0, "upgraded the first goods")
	var zw: Dictionary = main.tiles.filter(func(t): return t.id == "zone_w")[0]
	await walk_to(zw.x, zw.z, 8.0)
	await secs(3.0)
	check(main.has("zone_w") and main.prod_on(1), "opened the west area")
	await shot("3b_zone")
	var k1: Dictionary = main.kinds[1]
	await walk_to(k1.x, k1.z + 0.8, 12.0)
	check(Vector2(main.player.x - k1.x, main.player.z - k1.z - 0.8).length() < 1.0, "walked into the new area")
	var h0: int = main.helpers.size()
	await walk_to(main.R.hire.x, main.R.hire.z, 12.0)
	await secs(3.0)
	check(main.helpers.size() > h0, "hired a helper")
	await walk_to(0, 0.5, 10.0)
	await secs(8.0)
	await shot("4_helper")
	print("STATE ", main.debug_state())
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

## Wait in game time (main clamps dt, so wall-clock waits are too short on slow renderers).
func secs(s: float) -> void:
	var end: float = main.time + s
	while main.time < end:
		await process_frame

func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("%s/%s.png" % [out_dir, name])
	RenderingServer.render_loop_enabled = false

func touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)

func drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	Input.parse_input_event(e)

## Steer with the on-screen joystick, re-aiming every few frames like a player would.
func walk_to(x: float, z: float, timeout: float) -> void:
	var o := Vector2(360, 1100)
	touch(o, true)
	# budget in game frames, so slow software rendering does not cut walks short
	var n := 0
	while n < int(timeout * 60.0 / 3.0):
		n += 1
		var d := Vector2(x - main.player.x, z - main.player.z)
		if d.length() < 0.25:
			break
		d = d.normalized()
		var rg := Vector2(-FWD.y, FWD.x)
		var j := Vector2(d.dot(rg), -d.dot(FWD))
		drag(o + j * 80.0)
		await frames(3)
	touch(o, false)
	await frames(2)
	print("  walk_to (%.1f, %.1f) ended at (%.2f, %.2f)" % [x, z, main.player.x, main.player.z])
