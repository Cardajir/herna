# Farm Rush steering and camera, through real touch events:
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --script res://tests/farm_controls.gd
extends SceneTree

var g: Node
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func touch(down: bool, pos: Vector2, i := 0) -> void:
	var t := InputEventScreenTouch.new()
	t.index = i
	t.pressed = down
	t.position = pos
	root.push_input(t, true)

func drag(pos: Vector2, i := 0) -> void:
	var t := InputEventScreenDrag.new()
	t.index = i
	t.position = pos
	root.push_input(t, true)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": 1}))
	f = null
	RenderingServer.render_loop_enabled = false # nothing here looks at pixels; this needs --fixed-fps
	root.size = Vector2i(390, 844)
	g = load("res://farm.tscn").instantiate()
	root.add_child(g)
	await frames(10)
	g._on_card_button("ready")
	await frames(10)
	# a thumb that has wandered far up must still be able to turn sideways
	touch(true, Vector2(360, 1100))
	drag(Vector2(360, 700))
	drag(Vector2(270, 700))
	await frames(2)
	check(g.joy.x < -0.6, "sideways after a long drag %s" % g.joy)
	touch(false, Vector2(270, 700))
	await frames(2)
	check(g.joy == Vector2.ZERO, "stops on release")
	# iOS takes touches away without a release (calls, control centre)
	touch(true, Vector2(360, 1100), 5)
	drag(Vector2(360, 1000), 5)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(2)
	check(g.joy == Vector2.ZERO, "stops when the app loses focus")
	touch(true, Vector2(360, 1100), 6)
	drag(Vector2(460, 1100), 6)
	await frames(2)
	check(g.joy.x > 0.6, "a new finger steers after a lost release %s" % g.joy)
	touch(false, Vector2(460, 1100), 6)
	# Safari on iPhone numbers touches with any 32-bit value, negative ones too
	for id in [-1, -1234567, 2147483647]:
		touch(true, Vector2(360, 1100), id)
		drag(Vector2(460, 1100), id)
		await frames(2)
		var moved: bool = g.joy.x > 0.6
		touch(false, Vector2(460, 1100), id)
		await frames(2)
		check(moved and g.joy == Vector2.ZERO, "touch id %d steers and stops" % id)
	# walking left and right on the screen moves the farmer left and right on the screen
	for side in [-1.0, 1.0]:
		g.player.x = 0.0
		g.player.z = 0.0
		await frames(40)
		var right: Vector3 = g.cam.global_basis.x
		touch(true, Vector2(360, 1100))
		drag(Vector2(360 + 100 * side, 1100))
		await frames(12)
		touch(false, Vector2(360 + 100 * side, 1100))
		var went: float = Vector3(g.player.x, 0, g.player.z).dot(right) * side
		check(went > 0.5, "walks to the %s: %.2f m" % ["left" if side < 0 else "right", went])
	# the farmer stays on the screen in every corner of every layout
	var view := root.get_visible_rect().size
	for ids in [["core"], ["zone_w"], ["zone_n", "zone_e"]]:
		for id in ids:
			if not g.zone_open.has(id):
				g.bought[id] = true
				g._open_zone(id, false)
		g.focus_t = 0.0
		for c in [Vector2(-20, -20), Vector2(20, -20), Vector2(20, 20), Vector2(-20, 20)]:
			var p: Vector2 = g._clamp_pos(c.x, c.y)
			g.player.x = p.x
			g.player.z = p.y
			await frames(60)
			var s: Vector2 = g.cam.unproject_position(Vector3(p.x, 0.8, p.y)) / view
			check(s.x > 0.12 and s.x < 0.88 and s.y > 0.25 and s.y < 0.75, "%d areas, corner %s: on screen at %s" % [g.zone_open.size(), p, s.snappedf(0.01)])
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)
