# The rules that keep the web build smooth: resolution steps, joined fences and no left-over warm-up boxes.
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --script res://tests/perf_check.gd
extends SceneTree

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func shown(list: Array) -> int:
	return list.filter(func(n: Node) -> bool: return n.find_children("*", "MeshInstance3D", true, false).any(func(m: Node) -> bool: return m.visible)).size()

func _initialize() -> void:
	await process_frame
	var P: GDScript = load("res://scripts/perf.gd")
	check(is_equal_approx(P.scale_for(3.0, 0), 2.0 / 3.0), "an iPhone draws 3D at two pixels per point")
	check(is_equal_approx(P.scale_for(1.0, 0), 1.0), "a computer screen keeps full resolution")
	var p: Node = P.new()
	root.add_child(p)
	p.set_process(false)
	p.judge(0.0167)
	check(p.step == 0, "smooth: nothing changes")
	p.judge(0.030)
	p.judge(0.024)
	check(p.step == 1, "slow: one step down, kept because it helped")
	p.judge(0.033)
	p.judge(0.033)
	check(p.step == 1, "a step that does not help is taken back")
	p.judge(0.033)
	check(p.step == 1, "and is not tried again right away")
	p.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://progress.json"))
	var g: Node = load("res://farm.tscn").instantiate()
	root.add_child(g)
	var nodes := g.get_child_count()
	for i in 10:
		await process_frame
	check(g.get_child_count() < nodes, "the warm-up boxes are gone")
	check(g.fence_joined.size() > 0 and shown(g.fence_nodes.values()) == 0, "resting fences are one mesh")
	g._on_card_button("ready")
	g.bought["zone_w"] = true
	g._open_zone("zone_w", true)
	check(g.fence_joined.is_empty() and shown(g.fence_nodes.values()) == g.fence_nodes.size(), "fences move one by one when an area opens")
	g.bought["zone_n"] = true
	for i in 20:
		await process_frame
	g._open_zone("zone_n", true)
	for i in 240:
		await process_frame
	check(g.fence_joined.size() > 0 and shown(g.fence_nodes.values()) == 0, "and are one mesh again afterwards")
	print("Results: %d failed" % fails)
	quit(1 if fails else 0)
