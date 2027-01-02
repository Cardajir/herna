## Every way in and out of a game goes through here. The game's poster covers the screen, the files of
## the game are loaded a few at a time so the bar moves with what is really done (a web page without
## threads cannot load in the background), the scene is built and drawn a few times behind the poster,
## and only then does the poster open.
extends CanvasLayer

const LISTS := "res://assets/load_lists.json"
const PREFS := "user://app.json"
const SLICE := 14 # ms of loading between two drawn frames
const FILES := 0.82 # share of the bar for the files; the rest is building the scene

var game := "" # the one being played, "" in the menu
var prefs := {}
var busy := false
var booted := false # the menu has been shown once
var _held := [] # keeps the files of the current game, so its next level starts at once
var _lists := {}
var _tip := randi() % 7

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	prefs = Games.read(PREFS)
	_apply_sound()
	_lists = Games.read(LISTS)

# ---------------------------------------------------------------- settings
func sound_on() -> bool:
	return prefs.get("sound", true)

func set_sound(on: bool) -> void:
	prefs["sound"] = on
	Games.write(PREFS, prefs)
	_apply_sound()

func _apply_sound() -> void:
	AudioServer.set_bus_mute(0, not sound_on())

func last_game() -> String:
	return prefs.get("last", "farm")

# ---------------------------------------------------------------- ways in and out
## From the menu. The page looks exactly like the one below it, so the menu seems to turn into the loading.
func play(id: String) -> void:
	if busy:
		return
	game = id
	prefs["last"] = id
	Games.write(PREFS, prefs)
	if OS.has_feature("web"): # the web page shows the same poster while the app itself is loading
		JavaScriptBridge.eval("try{localStorage.setItem('arcade-last','%s')}catch(e){}" % id)
	await _enter(Games.find(id).scene, false)

## The next level, or the same one again.
func again() -> void:
	if busy:
		return
	var scene := get_tree().current_scene
	if game == "": # a game scene started on its own, e.g. from the editor or a test
		get_tree().reload_current_scene()
		return
	await _enter(scene.scene_file_path, true)

func home() -> void:
	if busy:
		return
	if game == "":
		get_tree().change_scene_to_file(UI.HUB)
		return
	busy = true
	var page := _cover()
	page.modulate.a = 0.0
	await _fade(page, 1.0, 0.22)
	get_tree().change_scene_to_file(UI.HUB)
	game = ""
	_held.clear()
	await _frames(3)
	get_tree().paused = false
	page.queue_free() # the menu below shows the very same picture
	busy = false

func _cover() -> GamePage:
	var page := GamePage.make(game)
	add_child(page)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.show_art()
	return page

func _enter(path: String, from_game: bool) -> void:
	busy = true
	var g := Games.find(game)
	var page := _cover()
	page.set_tip(g.tips[_tip % g.tips.size()])
	_tip += 1
	if from_game:
		page.busy = 1.0
		page.modulate.a = 0.0
		get_tree().paused = true
		await _fade(page, 1.0, 0.18)
	else:
		page.create_tween().tween_property(page, "busy", 1.0, 0.1 if UI.calm() else 0.38)
		await _frames(2)
	var begun := Time.get_ticks_msec()
	# the files
	var list: Array = [path] + _lists.get(Games.load_key(g), [])
	var held := []
	var t := Time.get_ticks_msec()
	for i in list.size():
		if ResourceLoader.exists(list[i]):
			held.append(load(list[i]))
		if Time.get_ticks_msec() - t >= SLICE:
			page.progress = FILES * (i + 1) / list.size()
			await get_tree().process_frame
			t = Time.get_ticks_msec()
	_held = held
	page.progress = FILES
	while page.busy < 1.0 or Time.get_ticks_msec() - begun < 420: # let the button finish turning into the bar
		await get_tree().process_frame
	# the scene: built in one go, then drawn behind the poster while it stands still
	page.progress = 0.9
	await _frames(3)
	get_tree().paused = true
	if from_game:
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	page.progress = 0.96
	await _calm_down()
	page.progress = 1.0
	while not page.settled():
		await get_tree().process_frame
	# open
	get_tree().paused = false
	busy = false
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := page.create_tween().set_parallel()
	tw.tween_property(page, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if not UI.calm():
		tw.tween_property(page, "zoom", 1.12, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(page.queue_free)

## The first frames of a scene are slow (shaders, textures). Waits until they are over: until frames are
## quick, or at least as quick as this phone gets, and never longer than a moment.
func _calm_down() -> void:
	await _frames(3) # Look.warm_up needs three
	var before := 0
	var begun := Time.get_ticks_msec()
	while Time.get_ticks_msec() - begun < 700:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		var took := Time.get_ticks_usec() - t
		if before > 0 and (took < 34000 or took > before * 0.75):
			return
		before = took

func _fade(c: CanvasItem, to: float, time: float) -> void:
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", to, time)
	await tw.finished

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
