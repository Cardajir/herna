# Plays Zombie Squad with a steering bot: godot --headless --fixed-fps 30 --path . --script res://tests/squad_balance.gd -- <lvl> <upgrade level for each upgrade>
extends SceneTree

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var lvl := int(a[0]) if a.size() > 0 else 1
	var up := int(a[1]) if a.size() > 1 else 0
	var f := FileAccess.open("user://squad.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": lvl, "coins": 0, "up_start": up, "up_power": up, "up_rate": up}))
	f.close()
	var g: Node = load("res://squad.tscn").instantiate()
	root.add_child(g)
	for i in 5:
		await process_frame
	var t := InputEventScreenTouch.new()
	t.pressed = true
	g._unhandled_input(t)
	var peak := 0
	var k := 0
	while g.state in ["run", "boss"] and k < 9000:
		k += 1
		var tx := 0.0
		var best := -INF
		for cand in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			var score := -absf(cand - g.cx) * 0.1
			for gate in g.gates:
				if not gate.done and gate.z < g.cz and gate.z > g.cz - 14.0 and absf(gate.x - cand) < 1.5:
					score += gate.v * (g.n if gate.mul else 1)
			for w in g.walls:
				if not w.done and w.z < g.cz and w.z > g.cz - 10.0 and absf(w.x - cand) < 2.0:
					score -= 20.0
			for br in g.barrels:
				if not br.done and br.z < g.cz and br.z > g.cz - 6.0 and absf(br.x - cand) < 1.2:
					score -= 5.0
			if score > best:
				best = score
				tx = cand
		g.cx = move_toward(g.cx, tx, 0.15)
		peak = maxi(peak, g.n)
		await process_frame
	print("RESULT lvl=%d up=%d state=%s peak=%d left=%d coins=%d boss=%.0f/%.0f weapon=%d" % [lvl, up, g.state, peak, g.n, g.earned, g.boss_hp, g.boss_max, g.weapon])
	quit()
