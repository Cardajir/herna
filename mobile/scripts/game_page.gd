## One game over the whole screen: its poster, name and the Play button. The menu and the loading screen
## are both this page. When a game starts, the button narrows into the progress bar (busy 0 -> 1) and
## the picture stays where it is, so there is no cut between the menu, the loading and the game.
class_name GamePage
extends Control

const ART := "res://assets/posters/%s.jpg"
const SHADER := preload("res://scripts/poster.gdshader")
const MARGIN := 40.0
const BAR_H := 12.0
const BTN_H := 108.0
const DOCK_H := 128.0

var game: Dictionary
var busy := 0.0: set = _set_busy
var progress := 0.0
var shift := 0.0 # how far the page is swiped aside, in screen widths
var pressed := false
var zoom := 1.0
var pic: TextureRect
var art: ShaderMaterial
var info: VBoxContainer
var level_lbl: Label
var action: Control
var go_lbl: Label
var tip_lbl: Label
var _shown := 0.0
var _press := 0.0
var _fill := StyleBoxFlat.new()

static func make(id: String) -> GamePage:
	var p := GamePage.new()
	p.game = Games.find(id)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	return p

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	pic = TextureRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art = ShaderMaterial.new()
	art.shader = SHADER
	pic.material = art
	add_child(pic)
	info = VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_END
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info)
	var chip := UI.chip()
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	level_lbl = UI.label("", 25, game.accent)
	chip.add_child(level_lbl)
	info.add_child(chip)
	var name_lbl := _left(UI.title(String(game.name).replace(" ", "\n"), 168, Color.WHITE))
	info.add_child(name_lbl)
	info.add_child(_left(UI.label(game.tag, 30, Color(1, 1, 1, 0.78), false)))
	action = Control.new()
	action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action.draw.connect(_draw_action)
	add_child(action)
	go_lbl = UI.label("Play", 40, UI.INK)
	go_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	action.add_child(go_lbl)
	tip_lbl = _left(UI.label("", 26, Color(1, 1, 1, 0.78), false))
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tip_lbl.modulate.a = 0.0
	add_child(tip_lbl)
	refresh()
	resized.connect(_layout)
	_layout()
	_set_busy(busy)

func _left(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l

## Reads the save again.
func refresh() -> void:
	var p := Games.progress(game)
	level_lbl.text = p
	level_lbl.get_parent().visible = p != ""
	go_lbl.text = "Play" if p == "" else "Continue"

## The picture is only loaded when the page is about to be seen.
func show_art() -> void:
	if pic.texture == null:
		pic.texture = load(ART % game.id)
		art.set_shader_parameter("art", pic.texture.get_size())

func set_tip(text: String) -> void:
	tip_lbl.text = text

## The text stands in a column that never gets wider than a phone.
static func column(view: Vector2) -> Rect2:
	var w := minf(view.x - MARGIN * 2.0, 820.0)
	return Rect2((view.x - w) / 2.0, 0.0, w, view.y)

static func dock_top(view: Vector2) -> float:
	return view.y - UI.bottom_pad() - DOCK_H

func _layout() -> void:
	art.set_shader_parameter("size", size)
	var c := column(size)
	var top := dock_top(size) - 32.0 - BTN_H
	action.position = Vector2(c.position.x, top)
	action.size = Vector2(c.size.x, BTN_H)
	info.position = Vector2(c.position.x, top - 620.0)
	info.size = Vector2(c.size.x, 590.0)
	tip_lbl.position = Vector2(c.position.x, top + BTN_H * 0.5 + 34.0)
	tip_lbl.size = Vector2(c.size.x, 120.0)

func _set_busy(v: float) -> void:
	busy = v
	if go_lbl:
		go_lbl.modulate.a = clampf(1.0 - v * 3.0, 0.0, 1.0)
		tip_lbl.modulate.a = clampf(v * 2.0 - 1.0, 0.0, 1.0)
		action.queue_redraw()

## Is the Play button under this point of the page?
func hits(at: Vector2) -> bool:
	return Rect2(action.position, action.size).grow(8.0).has_point(at)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	# a very slow drift keeps the picture alive
	var t := 0.0 if UI.calm() else Time.get_ticks_msec() / 1000.0
	art.set_shader_parameter("shift", Vector2(-shift * 0.1 + sin(t * 0.23) * 0.012, cos(t * 0.17) * 0.008))
	# aside, the picture lags behind its page; it grows a little so its edge never shows
	art.set_shader_parameter("zoom", zoom * (1.02 - cos(t * 0.13) * 0.02) * (1.0 + absf(shift) * 0.2))
	var step := clampf(dt, 0.0, 0.05)
	_press = move_toward(_press, 1.0 if pressed else 0.0, step * 9.0)
	action.pivot_offset = action.size / 2.0
	action.scale = Vector2.ONE * (1.0 - _press * 0.035)
	if busy > 0.0:
		_shown = maxf(_shown, lerpf(_shown, progress, 1.0 - exp(-minf(dt, 0.4) * 12.0)))
		if progress - _shown < 0.012:
			_shown = progress
		action.queue_redraw()

## Full bar, all the way to the end.
func settled() -> bool:
	return progress >= 1.0 and _shown >= 0.999

func _draw_action() -> void:
	var e := ease(busy, -2.2)
	var h := lerpf(BTN_H, BAR_H, e)
	var r := Rect2(0.0, (BTN_H - h) / 2.0, action.size.x, h)
	_fill.corner_detail = 12
	_fill.anti_aliasing_size = 1.0
	_fill.set_corner_radius_all(int(minf(h / 2.0, 34.0)))
	_fill.bg_color = (game.accent as Color).darkened(_press * 0.12).lerp(Color(1, 1, 1, 0.24), e)
	action.draw_style_box(_fill, r)
	if e > 0.0 and _shown > 0.0:
		_fill.bg_color = Color(game.accent, e)
		action.draw_style_box(_fill, Rect2(r.position, Vector2(maxf(h, r.size.x * _shown), h)))
