## The pause button in the top left corner of every game and the sheet it opens.
extends CanvasLayer

var btn: Button
var sheet: Control

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	btn = UI.icon_button("pause")
	btn.position = Vector2(20, UI.top_pad())
	btn.pressed.connect(open)
	add_child(btn)

func open() -> void:
	if sheet or Loader.busy:
		return
	Sfx.play("click")
	get_tree().paused = true
	btn.visible = false
	var g := Games.find(Loader.game)
	sheet = UI.sheet(self, g.name if Loader.game != "" else "", "Paused", "", [], [["Resume", UI.accent(), close]])
	# quiet buttons above Resume
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var sound := _tile("volume-2", "")
	var show_sound := func() -> void:
		(sound.get_meta("icon") as TextureRect).texture = UI.icon("volume-2" if Loader.sound_on() else "volume-x")
		(sound.get_meta("label") as Label).text = "Sound on" if Loader.sound_on() else "Sound off"
	show_sound.call()
	sound.pressed.connect(func() -> void:
		Loader.set_sound(not Loader.sound_on())
		Sfx.play("click")
		show_sound.call())
	row.add_child(sound)
	if g.has("restart"):
		var again := _tile("rotate-ccw", g.restart)
		again.pressed.connect(func() -> void:
			Sfx.play("click")
			Loader.again())
		row.add_child(again)
	var home := _tile("layout-grid", "All games")
	home.pressed.connect(func() -> void:
		Sfx.play("click")
		UI.leave(get_parent()))
	row.add_child(home)
	var col: Node = sheet.find_children("*", "VBoxContainer", true, false)[0]
	col.add_child(row)
	col.move_child(row, col.get_child_count() - 2)

func close() -> void:
	if sheet == null or Loader.busy:
		return
	sheet.queue_free()
	sheet = null
	btn.visible = true
	get_tree().paused = false

func _tile(icon: String, text: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UI.style(UI.TRACK if s == "pressed" else UI.TILE, 26, false))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := TextureRect.new()
	t.texture = UI.icon(icon)
	t.custom_minimum_size = Vector2(44, 44)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var l := UI.label(text, 23, UI.TEXT, false)
	v.add_child(l)
	b.set_meta("icon", t)
	b.set_meta("label", l)
	return b
