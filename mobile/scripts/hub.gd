## The game menu. Arcade is the games people saw in ads and never got: one full-width card per game,
## with a real frame from the game, its progress and a Play button.
extends Control

const GAMES := [
	{"id": "farm", "name": "Farm Rush", "tag": "Carry, sell, expand your farm", "accent": Color("#58c23a"), "scene": "res://farm.tscn", "h": 520},
	{"id": "squad", "name": "Zombie Squad", "tag": "Grow your squad, stop the horde", "accent": Color("#3d7bff"), "scene": "res://squad.tscn", "h": 400},
	{"id": "parking", "name": "Car Out", "tag": "Clear the jammed parking lot", "accent": Color("#ffb21a"), "scene": "res://cars.tscn", "h": 400},
	{"id": "water", "name": "Water Sort", "tag": "One colour per tube", "accent": Color("#1fc7d4"), "scene": "res://water.tscn", "h": 400},
	{"id": "blocks", "name": "Block Puzzle", "tag": "Fill rows and columns", "accent": Color("#8a6bff"), "scene": "res://blocks.tscn", "h": 400},
]
const BG_TOP := Color("#18213a")
const BG_BOTTOM := Color("#0b0f1c")
const CARD_SHADER := preload("res://scripts/card.gdshader")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, BG_TOP)
	grad.set_color(1, BG_BOTTOM)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_theme_constant_override("margin_top", int(UI.top_pad()) + 36)
	pad.add_theme_constant_override("margin_bottom", 60)
	scroll.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 26)
	pad.add_child(col)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	col.add_child(head)
	var title := UI.label("Arcade", 72, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	var sub := UI.label("The games from the ads, for real. No ads, works offline.", 24, Color(1, 1, 1, 0.62), false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_child(sub)
	var i := 0
	for g in GAMES:
		var c := _card(g)
		col.add_child(c)
		# cards rise in one after another
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_interval(0.05 + i * 0.06)
		tw.tween_property(c, "modulate:a", 1.0, 0.25)
		i += 1

func _card(g: Dictionary) -> Control:
	var h: float = g.h
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, empty)
	var shadow := Panel.new()
	var sst := UI.style(Color(0, 0, 0, 0.0), 36)
	sst.shadow_color = Color(0, 0, 0, 0.45)
	sst.shadow_size = 22
	sst.shadow_offset = Vector2(0, 10)
	shadow.add_theme_stylebox_override("panel", sst)
	shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shadow)
	var pic := TextureRect.new()
	var path := "res://assets/cards/%s.png" % g.id
	if ResourceLoader.exists(path):
		pic.texture = load(path)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = CARD_SHADER
	sm.set_shader_parameter("size", Vector2(664, h))
	pic.material = sm
	b.add_child(pic)
	b.resized.connect(func() -> void: sm.set_shader_parameter("size", b.size))
	# progress pill, top left
	var pill := UI.chip(Color(0.04, 0.06, 0.12, 0.72))
	var pst: StyleBoxFlat = pill.get_theme_stylebox("panel").duplicate()
	pst.shadow_size = 0
	pst.content_margin_top = 6
	pst.content_margin_bottom = 8
	pst.content_margin_left = 16
	pst.content_margin_right = 16
	pill.add_theme_stylebox_override("panel", pst)
	pill.add_child(UI.label(_progress(g.id), 22, Color.WHITE))
	pill.position = Vector2(20, 20)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pill)
	# title, tagline and play button along the bottom
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 26
	row.offset_right = -22
	row.offset_top = -112
	row.offset_bottom = -22
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_END
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UI.label(g.name, 40 if h > 450 else 36, Color.WHITE, true, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(n)
	var t := UI.label(g.tag, 22, Color(1, 1, 1, 0.78), false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(t)
	row.add_child(info)
	var play := PanelContainer.new()
	var pls := UI.style(g.accent, 34, false)
	pls.content_margin_left = 30
	pls.content_margin_right = 30
	pls.content_margin_top = 12
	pls.content_margin_bottom = 14
	play.add_theme_stylebox_override("panel", pls)
	play.size_flags_vertical = Control.SIZE_SHRINK_END
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(UI.label("Play", 28, Color.WHITE))
	row.add_child(play)
	for l in n.get_parent().get_children() + play.get_children() + pill.get_children():
		(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(0.97, 0.97), 0.08))
	b.button_up.connect(func() -> void:
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		get_tree().change_scene_to_file(g.scene))
	return b

func _progress(id: String) -> String:
	match id:
		"farm":
			return "Level %d" % int(_json("user://progress.json").get("lvl", 1))
		"blocks":
			var best := int(_json("user://blocks.json").get("best", 0))
			return "Best %d" % best if best > 0 else "New"
		_:
			var d := _json("user://%s.json" % id)
			if d.has("lvl"):
				return "Level %d" % int(d.lvl)
			return "New"

func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			return d
	return {}
