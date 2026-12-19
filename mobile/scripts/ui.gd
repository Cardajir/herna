## Shared look for every screen of the app: palette, fonts, chips, buttons, bottom sheets.
class_name UI

const FONT := preload("res://assets/fonts/Rubik-ExtraBold.ttf")
const FONT_REG := preload("res://assets/fonts/Rubik-SemiBold.ttf")
const INK := Color("#1c2230")
const MUTED := Color("#6b7385")
const SURFACE := Color(1, 1, 1, 0.94)
const PAGE := Color("#eef1f6")
const GREEN := Color("#22b35e")
const GOLD := Color("#f5b82e")
const RED := Color("#ef5350")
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

static func label(text: String, size: int, c := INK, bold := true, shadow := false) -> Label:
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
	var v := label(value, 34, INK)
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
		var l := label(text, int(size * 0.62), Color.WHITE)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.add_child(l)
	return p

## Round white button with a drawn chevron; goes back to the game menu.
static func back_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(68, 68)
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "focus"]:
		var st := style(SURFACE if s != "pressed" else Color("#e6e9ef"), 34)
		b.add_theme_stylebox_override(s, st)
	var icon := Control.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func() -> void:
		var c := icon.size / 2.0 + Vector2(-3, 0)
		icon.draw_polyline(PackedVector2Array([c + Vector2(8, -13), c + Vector2(-6, 0), c + Vector2(8, 13)]), INK, 5.0, true))
	b.add_child(icon)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		b.get_tree().change_scene_to_file(HUB))
	return b

static func button(text: String, bg := GREEN, fg := Color.WHITE, h := 100) -> Button:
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
	var st := style(Color("#f1f3f6"), 20, false)
	st.content_margin_top = 12
	st.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var a := label(name, 20, MUTED, false)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(a)
	var b := label(value, 32, INK)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(b)
	p.add_child(v)
	return p

## Bottom sheet over a dimmed screen. buttons = [[text, color, callable], ...].
static func sheet(parent: Node, caption: String, title: String, body: String, stats: Array, buttons: Array) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.1, 0.32)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	var st := style(Color.WHITE, 36)
	st.content_margin_left = 32
	st.content_margin_right = 32
	st.content_margin_top = 30
	st.content_margin_bottom = 34
	st.shadow_size = 30
	st.shadow_color = Color(0.05, 0.08, 0.12, 0.25)
	card.add_theme_stylebox_override("panel", st)
	card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 20
	card.offset_right = -20
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -28
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	var cl := label(caption, 22, MUTED, false)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(cl)
	var tl := label(title, 52, INK)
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
		var btn := button(b[0], b[1], Color.WHITE if b[1] != Color("#f1f3f6") else INK)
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
	return dim

static func top_pad() -> float:
	var safe := DisplayServer.get_display_safe_area()
	return 20.0 + (safe.position.y * 720.0 / maxf(1.0, DisplayServer.screen_get_size().x) if OS.has_feature("mobile") else 0.0)
