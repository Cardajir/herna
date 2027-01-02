# Lets the bot play Zombie Squad and takes pictures on the way:
# xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 720x1560 --script res://tests/squad_shots.gd -- <outdir> <street> <upgrades> <seconds,seconds,...|boss> [power=level ...] [gun=minigun]
extends SceneTree

const Bot := preload("res://tests/squad_bot.gd")

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false # only the frames of a picture are drawn; this needs --fixed-fps
	await process_frame
	var a := OS.get_cmdline_user_args()
	var up := int(a[2])
	seed(5)
	root.size = Vector2i(720, 1560)
	DirAccess.make_dir_recursive_absolute(a[0])
	var f := FileAccess.open("user://squad.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"lvl": int(a[1]), "coins": 90, "up_start": up, "up_power": up, "up_rate": up, "up_strike": up}))
	f.close()
	var g: Node = load("res://squad.tscn").instantiate()
	root.add_child(g)
	for i in 30:
		await process_frame
	if not g.has_method("_begin"):
		quit(1)
		return
	var tag := "%s/s%s_" % [a[0], a[1]]
	var times: Array = Array(a[3].split(","))
	if "start" in times:
		await shot(tag + "start")
	for p in a.slice(4):
		var kv := p.split("=")
		if kv[0] == "gun":
			g.weapon = kv[1]
			g.weapon_lvl = 2
			g.shot_mat.albedo_color = SquadData.WEAPONS[kv[1]].col
		else:
			g.powers[kv[0]] = int(kv[1])
	g.hud.set_powers(g.powers)
	g._begin()
	var bot := Bot.new()
	bot.skill = 1.0
	var k := 0
	var boss := 0
	var did := {}
	while g.state in ["run", "boss", "pick"] and k < 9000:
		k += 1
		if g.state == "pick" and "pick" in times and not did.has("pick") and g.picks > 1:
			did["pick"] = true
			for i in 20:
				await process_frame
			await shot(tag + "pick")
		if g.raid > 1.0 and "raid" in times and not did.has("raid"):
			did["raid"] = true
			await shot(tag + "raid")
		bot.play(g)
		if str(k / 30.0) in times or (k % 30 == 0 and str(k / 30) in times):
			await shot(tag + "%03d" % (k / 30))
		if g.state == "boss" and "boss" in times:
			boss += 1
			if boss in [45, 130, 175, 230, 300]:
				await shot(tag + "boss%d" % boss)
		if "end" in times or "boss" in times or k < 30 * times.map(func(x: String) -> int: return int(x)).max() + 5:
			await process_frame
		else:
			break
	if "end" in times:
		for i in 120:
			await process_frame
		await shot(tag + "end")
	quit()

func shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path + ".png")
	print("%s draws=%d prims=%d tex=%.0fMB" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	RenderingServer.render_loop_enabled = false
