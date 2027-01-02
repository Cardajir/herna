## What Zombie Squad shows over the street: the way to the boss, powers, the air strike button, big calls and
## the cards to pick from.
class_name SquadHud
extends Control

signal strike
signal picked(i: int)

var ACC := Color("#ff7d5c")
var way := 0.0
var xp := 0.0
var charge := 0.0
var boss := -1.0
var boss_name := ""
var hurt := 0.0
var cards: Control
var chips: HBoxContainer
var _btn: Control
var _skull: Texture2D
var _plane: Texture2D
var _call: Label
var _call_tw: Tween
var _hint: Label
var _top := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skull = UI.icon("skull")
	_plane = UI.icon("plane")
	_top = UI.top_pad()
	chips = HBoxContainer.new()
	chips.position = Vector2(22, _top + 122)
	chips.add_theme_constant_override("separation", 8)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chips)
	_btn = Control.new()
	_btn.size = Vector2(156, 156)
	_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	_btn.offset_left -= 26
	_btn.offset_right -= 26
	_btn.offset_top -= UI.bottom_pad() + 40
	_btn.offset_bottom -= UI.bottom_pad() + 40
	_btn.visible = false
	_btn.draw.connect(_draw_strike)
	_btn.gui_input.connect(func(e: InputEvent) -> void:
		# touches, not the mouse made from them: the other thumb is usually steering
		if e is InputEventScreenTouch and e.pressed:
			strike.emit())
	add_child(_btn)
	_call = UI.title("", 110)
	_call.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_call.offset_top = 330
	_call.offset_bottom = 460
	_call.add_theme_constant_override("outline_size", 22)
	_call.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.75))
	_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call.modulate.a = 0.0
	add_child(_call)
	_hint = UI.label("", 30, UI.TEXT, true, true)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -330 - UI.bottom_pad()
	_hint.offset_bottom = -280 - UI.bottom_pad()
	_hint.modulate.a = 0.0
	add_child(_hint)

func begin() -> void:
	_btn.visible = true

func refresh() -> void:
	queue_redraw()
	_btn.queue_redraw()

func _draw() -> void:
	# the way to the boss: the bar sits between the pause button and the coins
	var x0 := 112.0
	var x1 := size.x - 190.0
	var y := _top + 36.0
	if boss >= 0.0:
		draw_string(UI.FONT, Vector2(x0, y - 6), boss_name, HORIZONTAL_ALIGNMENT_LEFT, x1 - x0, 28, UI.TEXT)
		_bar(Rect2(x0, y + 8, x1 - x0, 20), boss, Color("#ff4b3e"))
	else:
		_bar(Rect2(x0, y - 9, x1 - x0, 18), way, ACC)
		var p := Vector2(x1, y)
		draw_circle(p, 27, UI.INK)
		draw_circle(p, 23, Color("#ff4b3e") if way > 0.98 else UI.TILE)
		draw_texture_rect(_skull, Rect2(p - Vector2(15, 15), Vector2(30, 30)), false)
	# experience for the next power
	_bar(Rect2(22, _top + 94, size.x - 44, 10), xp, Color("#ffd23f"))
	if hurt > 0.0:
		var c := Color(0.85, 0.05, 0.03, hurt * 0.4)
		var no := Color(c, 0.0)
		var w := 150.0
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]), PackedColorArray([c, no, no, c]))
		draw_polygon(PackedVector2Array([Vector2(size.x - w, 0), Vector2(size.x, 0), size, Vector2(size.x - w, size.y)]), PackedColorArray([no, c, c, no]))

func _bar(r: Rect2, k: float, c: Color) -> void:
	var h := r.size.y
	_pill(r, Color(0.04, 0.05, 0.08, 0.72))
	var w := maxf(h, (r.size.x - 4) * clampf(k, 0, 1))
	if k > 0.004:
		_pill(Rect2(r.position + Vector2(2, 2), Vector2(w, h - 4)), c)

func _pill(r: Rect2, c: Color) -> void:
	var q := r.size.y / 2.0
	draw_rect(Rect2(r.position.x + q, r.position.y, maxf(0.0, r.size.x - 2 * q), r.size.y), c)
	draw_circle(r.position + Vector2(q, q), q, c)
	draw_circle(r.position + Vector2(r.size.x - q, q), q, c)

func _draw_strike() -> void:
	var c := _btn.size / 2.0
	var full := charge >= 1.0
	var beat := 1.0 + (0.05 * sin(Time.get_ticks_msec() * 0.008) if full else 0.0)
	_btn.draw_circle(c, 66 * beat, Color(0.05, 0.066, 0.098, 0.86))
	_btn.draw_circle(c, 56 * beat, Color("#ff5a36") if full else UI.TILE)
	_btn.draw_arc(c, 66, 0, TAU, 48, Color(UI.TRACK, 0.9), 9, true)
	if charge > 0.01:
		_btn.draw_arc(c, 66, -PI / 2, -PI / 2 + TAU * minf(1.0, charge), 48, Color("#ffd23f"), 9, true)
	_btn.draw_set_transform(c, -PI / 4, Vector2.ONE)
	_btn.draw_texture_rect(_plane, Rect2(-34, -34, 68, 68), false, Color(1, 1, 1, 1.0 if full else 0.45))

## A short message across the middle of the screen.
func shout(text: String, c := UI.TEXT, hold := 0.9) -> void:
	_call.text = text
	_call.add_theme_color_override("font_color", c)
	_call.add_theme_font_size_override("font_size", 110 if text.length() < 15 else 84)
	_call.pivot_offset = Vector2(size.x / 2.0, 65)
	if _call_tw:
		_call_tw.kill()
	_call.scale = Vector2(1.5, 1.5)
	_call.modulate.a = 0.0
	_call_tw = create_tween()
	_call_tw.tween_property(_call, "modulate:a", 1.0, 0.1)
	_call_tw.parallel().tween_property(_call, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_call_tw.tween_interval(hold)
	_call_tw.tween_property(_call, "modulate:a", 0.0, 0.25)

func hint(text: String, hold := 3.0) -> void:
	_hint.text = text
	var tw := create_tween()
	tw.tween_property(_hint, "modulate:a", 1.0, 0.2)
	tw.tween_interval(hold)
	tw.tween_property(_hint, "modulate:a", 0.0, 0.4)

func set_powers(have: Dictionary) -> void:
	for k in chips.get_children():
		k.queue_free()
	for id in have:
		if id == "squad":
			continue
		var d: Dictionary = SquadData.POWERS[id]
		var p := PanelContainer.new()
		var st := UI.style(UI.SURFACE, 18, false)
		st.content_margin_left = 10
		st.content_margin_right = 12
		st.content_margin_top = 7
		st.content_margin_bottom = 7
		p.add_theme_stylebox_override("panel", st)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var r := HBoxContainer.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(_icon(d.icon, 28, d.col))
		r.add_child(UI.label(str(have[id]), 22))
		p.add_child(r)
		chips.add_child(p)

func _icon(name: String, s: float, c := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UI.icon(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(s, s)
	t.modulate = c
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Three powers to choose from. options: [{"id", "level", "info", "fresh"}]
func offer(options: Array) -> void:
	cards = ColorRect.new()
	cards.color = Color(0.02, 0.03, 0.05, 0.55)
	cards.set_anchors_preset(Control.PRESET_FULL_RECT)
	cards.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cards)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 20
	box.offset_right = -20
	box.offset_bottom = -UI.bottom_pad() - 130
	box.add_theme_constant_override("separation", 26)
	box.add_child(UI.title("Pick a power", 84))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	cards.add_child(box)
	for i in options.size():
		row.add_child(_card(options[i], i))
	cards.modulate.a = 0.0
	cards.create_tween().tween_property(cards, "modulate:a", 1.0, 0.14)

func _card(o: Dictionary, i: int) -> Control:
	var d: Dictionary = SquadData.POWERS[o.id]
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 372)
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "focus", "pressed", "disabled"]:
		var st := UI.style(UI.SHEET if s != "pressed" else UI.TILE, 30)
		st.border_width_top = 8
		st.border_color = d.col
		b.add_theme_stylebox_override(s, st)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ring := CenterContainer.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := PanelContainer.new()
	var ds := UI.style(Color(d.col, 0.2), 52, false)
	ds.set_content_margin_all(22)
	disc.add_theme_stylebox_override("panel", ds)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.add_child(_icon(d.icon, 60, d.col))
	ring.add_child(disc)
	v.add_child(ring)
	var n := UI.label(d.name, 27)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(n)
	var info := UI.label(o.info, 21, UI.MUTED, false)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.custom_minimum_size = Vector2(0, 84)
	info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	v.add_child(info)
	var tag := ""
	if o.fresh:
		tag = "New"
	elif o.id != "squad":
		tag = "Level %d" % o.level
	v.add_child(UI.label(tag, 21, d.col))
	var made := Time.get_ticks_msec()
	var mine := cards # the next offer can follow at once; this card must not answer it
	b.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - made > 260 and cards == mine: # a thumb that was steering must not pick by accident
			take(i))
	b.gui_input.connect(func(e: InputEvent) -> void: # any finger may pick, the thumb can stay on the glass
		if e is InputEventScreenTouch and not e.pressed and Time.get_ticks_msec() - made > 260 and cards == mine and Rect2(Vector2.ZERO, b.size).has_point(e.position):
			take(i))
	b.offset_transform_enabled = true
	b.offset_transform_position = Vector2(0, 220)
	b.create_tween().tween_property(b, "offset_transform_position", Vector2.ZERO, 0.26 + i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return b

func take(i: int) -> void:
	if cards == null:
		return
	cards.queue_free()
	cards = null
	picked.emit(i)
