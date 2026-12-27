# Balance probe: a greedy bot plays a whole level at fixed 20 fps, headless.
# godot --headless --fixed-fps 20 --path . --script res://tests/balance.gd -- <lvl> [walking speed of the bot, 1 = perfect player]
extends SceneTree

var main: Node
var pace := 1.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lvl := int(args[0]) if args.size() > 0 else 1
	pace = float(args[1]) if args.size() > 1 else 1.0
	if FileAccess.file_exists("user://farm_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://farm_save.json"))
	var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": lvl}))
	f = null
	await process_frame
	main = load("res://farm.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._on_card_button("ready")
	var log_t := 0.0
	var bought_log := []
	while main.state == "play":
		_think()
		await process_frame
		log_t += 0.05
		if log_t >= 20.0:
			log_t = 0.0
			print("  t=%3d served=%d cash=%d pile=%d stack=%d table=%d pos=(%.1f,%.1f) mode=%s joy=%s" % [int(main.TIME - main.t_left), main.served, int(main.cash), main.pile_amount, main.player.stack.size(), main.table_stack.size(), main.player.x, main.player.z, mode, main.joy])
	print("RESULT lvl=%d state=%s served=%d/%d time_left=%.0f bought=%s reps=%s" % [lvl, main.state, main.served, main.GOAL, main.t_left, main.bought.keys(), main.reps.map(func(r): return "%s:%d" % [r.id, r.lv])])
	quit(0)

func _go(x: float, z: float) -> void:
	var d := Vector2(x - main.player.x, z - main.player.z)
	if d.length() < 0.3:
		main.joy = Vector2.ZERO
		return
	d = d.normalized()
	var fwd: Vector2 = main.FWD
	var rg := Vector2(-fwd.y, fwd.x)
	main.joy = Vector2(d.dot(rg), -d.dot(fwd)) * pace

var mode := "load"

func _think() -> void:
	var p: Dictionary = main.player
	var has_cashier: bool = main.has("cashier")
	if mode == "load":
		var bk := -1
		var bn := 0
		for ki in main.kinds.size():
			if main.prod_on(ki) and main.prods[ki].pile.size() > bn:
				bn = main.prods[ki].pile.size()
				bk = ki
		if p.stack.size() >= main.cap() or (bk < 0 and not p.stack.is_empty()):
			mode = "unload"
		elif bk >= 0:
			_go(main.kinds[bk].x, main.kinds[bk].z + 0.7)
		else:
			main.joy = Vector2.ZERO
	elif mode == "unload":
		_go(main.DROP.x, main.DROP.y)
		if p.stack.is_empty() or main.table_stack.size() >= main.table_cap():
			mode = "cash" if not has_cashier else "shop"
	elif mode == "cash":
		_go(main.MONEY.x, main.MONEY.y - 0.2)
		if main.pile_amount <= 0 and main.bills_fly.is_empty():
			mode = "shop"
	elif mode == "shop":
		var best = null
		for t in main._active_pads():
			if t.left <= main.cash and (best == null or t.left < best.left):
				best = t
		if best == null:
			mode = "load"
		else:
			_go(best.x, best.z)
