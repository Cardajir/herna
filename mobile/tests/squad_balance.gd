# Plays Zombie Squad with a steering bot, without drawing:
# godot --headless --fixed-fps 30 --path . --script res://tests/squad_balance.gd -- <street> <upgrade level of each upgrade> [skill 0..1] [runs]
# skill: how often the bot dodges blows and takes the better gate. Prints one RESULT line for each run.
extends SceneTree

const Bot := preload("res://tests/squad_bot.gd")

func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var lvl := int(a[0]) if a.size() > 0 else 1
	var up := int(a[1]) if a.size() > 1 else 0
	var skill := float(a[2]) if a.size() > 2 else 0.8
	for run in (int(a[3]) if a.size() > 3 else 1):
		seed(run * 77 + 3)
		var f := FileAccess.open("user://squad.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"lvl": lvl, "coins": 0, "up_start": up, "up_power": up, "up_rate": up, "up_strike": up}))
		f.close()
		var g: Node = load("res://squad.tscn").instantiate()
		root.add_child(g)
		for i in 5:
			await process_frame
		if not g.has_method("_begin"):
			quit(1)
			return
		g._begin()
		var bot := Bot.new()
		bot.skill = skill
		var k := 0
		var peak := 0
		var boss_from := 0
		var crowd := 0
		while g.state in ["run", "boss", "pick"] and k < 12000:
			k += 1
			bot.play(g)
			peak = maxi(peak, g.n)
			crowd = maxi(crowd, g.zeds.size())
			if not g.boss.is_empty() and boss_from == 0:
				boss_from = k
			await process_frame
		print("RESULT street=%d up=%d skill=%.1f %s way=%d%% secs=%d boss_secs=%d kills=%d peak=%d left=%d most_zeds=%d coins=%d gun=%s+%d powers=%s boss=%d%%" % [lvl, up, skill, g.state, int(-g.cz / g.end_at * 100), k / 30, (k - boss_from) / 30 if boss_from else 0, g.kills, peak, g.n, crowd, g.earned, g.weapon, g.weapon_lvl, g.powers, int(g.boss.hp / g.boss.full * 100) if not g.boss.is_empty() else -1])
		g.queue_free()
		await process_frame
	quit()
