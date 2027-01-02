## The games of the app: what the menu, the loading screen and the pause sheet need to know about each.
class_name Games

const LIST := [
	{"id": "farm", "name": "Farm Rush", "tag": "Carry, sell and grow your farm", "accent": Color("#8fdc5a"), "scene": "res://farm.tscn", "save": "user://progress.json",
		"tips": ["Meet the goals before the clock runs out to earn all three stars.", "Spend your stars on upgrades. They stay with you in every level.", "Finish a business again and its goods sell for more.", "Fill a delivery order and you get paid extra."]},
	{"id": "squad", "name": "Zombie Squad", "tag": "Break through the horde", "accent": Color("#ff7d5c"), "scene": "res://squad.tscn", "save": "user://squad.json", "restart": "Restart",
		"tips": ["Shoot at a gate to make it better before you walk through.", "Barrels blow up. Save them for the middle of the horde.", "You keep your coins even when the squad is lost.", "Crack a crate for a new weapon. Every crate makes it stronger.", "A red mark on the road means a blow is coming. Get out of it.", "Kills charge the air strike. Keep one for the boss."]},
	{"id": "parking", "name": "Car Out", "tag": "Clear the jammed parking lot", "accent": Color("#ffc738"), "scene": "res://cars.tscn", "save": "user://parking.json", "restart": "Restart",
		"tips": ["Look for a car with a clear way out first.", "Every bump costs you stars.", "The arrow on the roof shows where the car will go."]},
	{"id": "water", "name": "Water Sort", "tag": "One colour per tube", "accent": Color("#4fd8cf"), "scene": "res://water.tscn", "save": "user://water.json", "restart": "Restart",
		"tips": ["Keep one tube empty for as long as you can.", "Stuck? Take a pour back, or add one more tube.", "Every third level hides the colours until you pour them free."]},
	{"id": "blocks", "name": "Block Puzzle", "tag": "Fill rows and columns", "accent": Color("#b9a4ff"), "scene": "res://blocks.tscn", "save": "user://blocks.json",
		"tips": ["Clear several lines at once for a combo.", "Look at all three pieces before you place the first one.", "A higher best score unlocks new boards."]},
]

static func find(id: String) -> Dictionary:
	return LIST[index(id)]

static func index(id: String) -> int:
	for i in LIST.size():
		if LIST[i].id == id:
			return i
	return 0

static func read(path: String) -> Dictionary:
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			return d
	return {}

static func write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

## How far the player got, e.g. "Level 4"; empty in a game not played yet.
static func progress(g: Dictionary) -> String:
	var d := read(g.save)
	if g.id == "blocks":
		return "Best %d" % int(d.best) if int(d.get("best", 0)) > 0 else ""
	if not d.has("lvl"):
		return ""
	if g.id == "farm":
		return "Level %d  ·  %s" % [int(d.lvl), FarmData.pick_theme(d, read("user://farm_save.json"))[0].name]
	return "Level %d" % int(d.lvl)

## The entry of assets/load_lists.json for the next start of the game.
static func load_key(g: Dictionary) -> String:
	if g.id == "farm":
		return "farm:" + FarmData.pick_theme(read(g.save), read("user://farm_save.json"))[0].id
	return g.id
