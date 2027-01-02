# Writes assets/load_lists.json: which files each game needs, so the loading screen can load them one by
# one and show true progress. Run it after adding models or textures:
# godot --headless --path . --script res://tests/load_lists.gd           (or `-- check`: fails when a list is out of date)
extends SceneTree

const OUT := "res://assets/load_lists.json"
const DIRS := ["models", "textures", "hdri", "icons", "places"]

func _initialize() -> void:
	var files := []
	for d in DIRS:
		_walk("res://assets/" + d, files)
	var lists := {}
	var ids := []
	for t in FarmData.THEMES:
		ids.append("farm:" + t.id)
	ids.append_array(["squad", "parking", "water", "blocks"])
	for id in ids:
		var saves := ["user://farm_save.json", "user://progress.json"]
		for p in saves:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		if id.begins_with("farm:"):
			var f := FileAccess.open("user://progress.json", FileAccess.WRITE)
			f.store_string(JSON.stringify({"lvl": 4, "theme": id.trim_prefix("farm:")}))
			f.close()
		var g: Node = load({"parking": "res://cars.tscn"}.get(id, "res://%s.tscn" % id.get_slice(":", 0))).instantiate()
		root.add_child(g)
		await process_frame
		await process_frame
		var list := files.filter(func(p: String) -> bool: return ResourceLoader.has_cached(p))
		lists[id] = list
		print("%s: %d files" % [id, list.size()])
		g.queue_free()
		for i in 6:
			await process_frame
	var text := JSON.stringify(lists, "\t", false)
	if "check" in OS.get_cmdline_user_args():
		var same := FileAccess.get_file_as_string(OUT) == text
		print("PASS the lists are up to date" if same else "FAIL assets/load_lists.json is out of date, run tests/load_lists.gd")
		quit(0 if same else 1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	quit()

func _walk(dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		_walk(dir + "/" + d, out)
	for f in ResourceLoader.list_directory(dir):
		if not f.ends_with("/"):
			out.append(dir + "/" + f)
