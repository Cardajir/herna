## Shared look for every screen of the app: palette, fonts, chips, buttons, bottom sheets.
class_name UI

const FONT := preload("res://assets/fonts/Rubik-ExtraBold.ttf")
const FONT_REG := preload("res://assets/fonts/Rubik-SemiBold.ttf")
const FONT_TITLE := preload("res://assets/fonts/BigShoulders-Black.ttf")
const INK := Color("#0b1018") # the darkest tone: text on bright buttons, the ground behind everything
const TEXT := Color("#f5f7fb")
const MUTED := Color("#a3adbf")
const SURFACE := Color(0.05, 0.066, 0.098, 0.86) # chips over the 3D world
const SHEET := Color("#131a26")
const TILE := Color("#212b3b") # blocks and quiet buttons on a sheet
const TRACK := Color("#3a465b") # the empty part of a bar
const GREEN := Color("#6fdc7c")
const GOLD := Color("#f5b82e")
const RED := Color("#ff6b61")
const HUB := "res://hub.tscn"

static func style(bg: Color, radius := 24, shadow := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing_size = 1.2
	if shadow:
		s.shadow_color = Color(0.05, 0.08, 0.12, 0.16)
		s.shadow_size = 14
		s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	return s

static func label(text: String, size: int, c := TEXT, bold := true, shadow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT if bold else FONT_REG)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.1, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func chip(bg := SURFACE) -> PanelContainer:
	var p := PanelContainer.new()
	var st := style(bg, 26)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 8
	st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## A chip with a small caption over a big value, e.g. "Score" / "120".
static func stat_chip(caption: String, value: String, min_w := 110.0) -> Array:
	var p := chip()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -6)
	box.add_child(label(caption, 18, MUTED, false))
	var v := label(value, 34)
	box.add_child(v)
	p.add_child(box)
	p.custom_minimum_size = Vector2(min_w, 0)
	return [p, v]

static func dot(c: Color, size: float, text := "") -> Control:
	var p := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = c
	st.set_corner_radius_all(int(size / 2.0))
	st.corner_detail = 12
	st.anti_aliasing_size = 1.2
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text != "":
		var l := label(text, int(size * 0.62), INK)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.add_child(l)
	return p

## Headlines: the tall letters of the posters.
static func title(text: String, size: int, c := TEXT) -> Label:
	var l := label(text, size, c)
	l.add_theme_font_override("font", FONT_TITLE)
	l.add_theme_constant_override("line_spacing", int(size * -0.27))
	return l

static func icon(name: String) -> Texture2D:
	return load("res://assets/ui/%s.svg" % name)

## Round button with a white icon (assets/ui).
static func icon_button(name: String, size := 72.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, style(SURFACE if s != "pressed" else Color(TILE, 0.95), int(size / 2.0), false))
	var t := TextureRect.new()
	t.texture = icon(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(size * 0.26))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	b.set_meta("icon", t)
	return b

static func set_icon(b: Button, name: String) -> void:
	(b.get_meta("icon") as TextureRect).texture = icon(name)

## The colour of the game being played, for its main buttons.
static func accent() -> Color:
	return Games.find(Loader.game).accent if Loader.game != "" else GREEN

## Opens the pause sheet. The button itself floats above every sheet, so there is always a way out;
## what this returns only keeps its place in the top row.
static func pause_button(scene: Node) -> Control:
	var pause := preload("res://scripts/pause.gd").new()
	scene.add_child(pause)
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(72, 72)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hold

static func button(text: String, bg := GREEN, fg := INK, h := 100) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 34)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	for s in ["normal", "hover", "pressed", "focus"]:
		var bs := style(bg.darkened(0.12) if s == "pressed" else bg, 26, false)
		bs.content_margin_top = 20
		bs.content_margin_bottom = 22
		b.add_theme_stylebox_override(s, bs)
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

static func stat_tile(name: String, value: String) -> Control:
	var p := PanelContainer.new()
	var st := style(TILE, 20, false)
	st.content_margin_top = 12
	st.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var a := label(name, 20, MUTED, false)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(a)
	var b := label(value, 32)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(b)
	p.add_child(v)
	return p

## Bottom sheet over a dimmed screen. buttons = [[text, color, callable], ...].
static func sheet(parent: Node, caption: String, title_text: String, body: String, stats: Array, buttons: Array) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.045, 0.07, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	var st := style(SHEET, 36)
	st.content_margin_left = 32
	st.content_margin_right = 32
	st.content_margin_top = 30
	st.content_margin_bottom = 34
	st.shadow_size = 30
	st.shadow_color = Color(0, 0, 0, 0.45)
	card.add_theme_stylebox_override("panel", st)
	card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 20
	card.offset_right = -20
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -bottom_pad()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	var cl := label(caption, 22, MUTED, false)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(cl)
	var tl := title(title_text, 84)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(tl)
	if body != "":
		var bl := label(body, 24, MUTED, false)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.custom_minimum_size = Vector2(600, 0)
		vb.add_child(bl)
	if not stats.is_empty():
		var sr := HBoxContainer.new()
		sr.add_theme_constant_override("separation", 12)
		for s in stats:
			sr.add_child(stat_tile(s[0], s[1]))
		vb.add_child(sr)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 12)
	for b in buttons:
		var btn := button(b[0], b[1], TEXT if b[1] == TILE else INK)
		btn.pressed.connect(func() -> void:
			Sfx.play("click")
			b[2].call())
		br.add_child(btn)
	vb.add_child(br)
	dim.add_child(card)
	parent.add_child(dim)
	dim.modulate.a = 0.0
	var tw := dim.create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.25)
	rise(card)
	return dim

## A sheet comes up from the bottom edge.
static func rise(card: Control) -> void:
	if calm():
		return
	card.offset_transform_enabled = true
	card.offset_transform_position = Vector2(0, 90)
	card.create_tween().tween_property(card, "offset_transform_position", Vector2.ZERO, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static var _web := {}

## What only the web page knows: the strips the phone keeps for itself (top and bottom, in page pixels),
## the size of the page and whether the player asked for less motion.
static func _page() -> Dictionary:
	var key := DisplayServer.window_get_size()
	if _web.get("key") != key:
		_web = {"key": key, "top": 0.0, "bottom": 0.0, "w": 1.0, "h": 1.0, "calm": false}
		if OS.has_feature("web"):
			var d = JSON.parse_string(str(JavaScriptBridge.eval("window.arcadePage ? window.arcadePage() : '{}'", true)))
			if d is Dictionary:
				_web.merge(d, true)
	return _web

static func calm() -> bool:
	return _page().calm

## Units of the interface per pixel of the web page.
static func _unit() -> float:
	return 1.0 / maxf(0.01, minf(_page().w / 720.0, _page().h / 1560.0))

static func top_pad() -> float:
	if OS.has_feature("web"):
		return 24.0 + _page().top * _unit()
	var safe := DisplayServer.get_display_safe_area()
	return 24.0 + (safe.position.y * 720.0 / maxf(1.0, DisplayServer.screen_get_size().x) if OS.has_feature("mobile") else 0.0)

static func bottom_pad() -> float:
	if OS.has_feature("web"):
		return 28.0 + _page().bottom * _unit() * 0.7
	var full := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	return 28.0 + (maxf(0.0, full.y - safe.end.y) * 720.0 / maxf(1.0, full.x) if OS.has_feature("mobile") else 0.0)

## Back to the menu. A game with something to save on the way out has a method leaving().
static func leave(scene: Node) -> void:
	if scene.has_method("leaving"):
		scene.call("leaving")
	Loader.home()
