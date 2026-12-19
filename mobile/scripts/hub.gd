## The game menu: a scrolling grid of cards, one per game. Games not yet rebuilt for the app show "Soon".
extends Control

const GAMES := [
	{"id": "farm", "name": "Farm Rush", "tag": "Grow a business", "color": Color("#4f9e34"), "scene": "res://farm.tscn"},
	{"id": "blocks", "name": "Block Puzzle", "tag": "Fill rows and columns", "color": Color("#4a63e8"), "scene": "res://blocks.tscn"},
	{"id": "water", "name": "Water Sort", "tag": "Sort the colours", "color": Color("#1fa3b0"), "scene": "res://water.tscn"},
	{"id": "parking", "name": "Car Out", "tag": "Clear the parking lot", "color": Color("#5d6a85"), "scene": "res://cars.tscn"},
	{"id": "mahjong", "name": "Mahjong", "tag": "Match the tiles", "color": Color("#21a77c"), "scene": "res://mahjong.tscn"},
	{"id": "crowd", "name": "Crowd Run", "tag": "Grow your crowd", "color": Color("#3c9ce8"), "scene": "res://crowd.tscn"},
	{"id": "zombie", "name": "Zombie Road", "tag": "Hold the road", "color": Color("#c0673a"), "scene": "res://zombie.tscn"},
	{"id": "birdie", "name": "Birdie", "tag": "Fly through the gaps", "color": Color("#2f8fe0"), "scene": "res://birdie.tscn"},
	{"id": "memory", "name": "Memory", "tag": "Find the pairs", "color": Color("#e0558f"), "scene": "res://memory.tscn"},
]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.PAGE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	pad.add_theme_constant_override("margin_top", int(UI.top_pad()) + 30)
	pad.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	var title := UI.label("Arcade", 64, UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(title)
	var sub := UI.label("%d games, no ads, play offline" % GAMES.size(), 24, UI.MUTED, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	col.add_child(grid)
	for g in GAMES:
		grid.add_child(_card(g))

func _card(g: Dictionary) -> Control:
	var ready: bool = g.scene != ""
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 360)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var c: Color = g.color if ready else g.color.lerp(Color("#a9afbd"), 0.75)
	for s in ["normal", "hover", "pressed", "focus"]:
		var st := UI.style(c.darkened(0.1) if s == "pressed" else c, 32)
		b.add_theme_stylebox_override(s, st)
	var thumb_path := "res://assets/thumbs/%s.png" % g.id
	if ResourceLoader.exists(thumb_path):
		var tr := TextureRect.new()
		tr.texture = load(thumb_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 10
		tr.offset_right = -10
		tr.offset_top = 10
		tr.offset_bottom = -110
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not ready:
			tr.modulate = Color(1, 1, 1, 0.45)
		b.add_child(tr)
	var info := VBoxContainer.new()
	info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info.offset_left = 22
	info.offset_right = -18
	info.offset_top = -104
	info.offset_bottom = -18
	info.add_theme_constant_override("separation", -2)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UI.label(g.name, 32, Color.WHITE)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(n)
	var t := UI.label(_progress(g.id) if ready else g.tag, 21, Color(1, 1, 1, 0.82), false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(t)
	b.add_child(info)
	if not ready:
		var soon := UI.chip(Color(1, 1, 1, 0.9))
		var st: StyleBoxFlat = soon.get_theme_stylebox("panel")
		st.content_margin_top = 4
		st.content_margin_bottom = 6
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.shadow_size = 0
		soon.add_child(UI.label("Soon", 20, UI.MUTED))
		soon.position = Vector2(18, 18)
		b.add_child(soon)
	b.pressed.connect(func() -> void:
		if ready:
			Sfx.play("click")
			get_tree().change_scene_to_file(g.scene)
		else:
			Sfx.play("pay", 0.8)
			var tw := b.create_tween()
			b.pivot_offset = b.size / 2.0
			tw.tween_property(b, "scale", Vector2(0.96, 0.96), 0.06)
			tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b

func _progress(id: String) -> String:
	match id:
		"farm":
			var lvl := 1
			var f := FileAccess.open("user://progress.json", FileAccess.READ)
			if f:
				var d = JSON.parse_string(f.get_as_text())
				if d is Dictionary:
					lvl = int(d.get("lvl", 1))
			return "Level %d" % lvl
		"blocks":
			var best := 0
			var f := FileAccess.open("user://blocks.json", FileAccess.READ)
			if f:
				var d = JSON.parse_string(f.get_as_text())
				if d is Dictionary:
					best = int(d.get("best", 0))
			return "Best %d" % best if best > 0 else "New"
		_:
			var d := _json("user://%s.json" % id)
			if d.has("lvl"):
				return "Level %d" % int(d.lvl)
			if d.has("best"):
				return "Best %d" % int(d.best)
			return "New"
	return ""

func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			return d
	return {}
