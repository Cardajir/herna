## The menu: one game fills the screen, swipe or tap a small picture below for the others.
## Touches are read here in one place, because the same finger may press Play or swipe the page away.
extends Control

const THUMB := "res://assets/posters/%s_s.jpg"
const ROUND := preload("res://scripts/round.gdshader")
const TAP := 16.0 # a finger that moved less than this tapped

var pages: Array[GamePage] = []
var thumbs: Array[Control] = []
var pos := 0.0 # which page is in the middle, 1.5 = halfway between the second and the third
var at := 0 # the page it settles on
var dock: Control
var head: Control
var sound_btn: Button
var chrome := 0.0: set = _set_chrome # 0 = dock and header away, 1 = in place
var down := false
var moved := false
var from := Vector2.ZERO
var pos0 := 0.0
var vel := 0.0
var last_x := 0.0
var last_ms := 0
var _hint: Tween

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = true
	at = Games.index(Loader.last_game())
	pos = at
	var bg := ColorRect.new()
	bg.color = UI.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for g in Games.LIST:
		var p := GamePage.make(g.id)
		pages.append(p)
		add_child(p)
	pages[at].show_art()
	_build_head()
	_build_dock()
	resized.connect(_place)
	_place()
	if Loader.booted:
		chrome = 0.0
		create_tween().tween_property(self, "chrome", 1.0, 0.45)
	else:
		_boot()
	_load_rest.call_deferred()

## The web page showed this same poster with a full bar: the bar grows into the Play button.
func _boot() -> void:
	Loader.booted = true
	var p := pages[at]
	p.progress = 1.0
	p._shown = 1.0
	p.busy = 1.0
	chrome = 0.0
	if OS.has_feature("web"):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.arcadeIsReady=true;window.arcadeReady&&window.arcadeReady()")
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(p, "busy", 0.0, 0.45)
	tw.parallel().tween_property(self, "chrome", 1.0, 0.6).set_delay(0.1)
	if not Loader.prefs.get("swiped", false):
		# the first time, the page leans aside once to show there is more
		_hint = create_tween()
		_hint.tween_interval(1.9)
		_hint.tween_property(self, "pos", at + 0.14, 0.35).set_trans(Tween.TRANS_SINE)
		_hint.tween_property(self, "pos", float(at), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The other posters, one per frame, nearest first.
func _load_rest() -> void:
	for d in range(1, pages.size()):
		for i in [at + d, at - d]:
			if i >= 0 and i < pages.size():
				await get_tree().process_frame
				await get_tree().process_frame
				if not is_inside_tree():
					return
				pages[i].show_art()

func _build_head() -> void:
	head = Control.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var t := UI.title("Arcade", 58, Color.WHITE)
	t.position = Vector2(0, -2)
	head.add_child(t)
	sound_btn = UI.icon_button("volume-2")
	sound_btn.pressed.connect(func() -> void:
		Loader.set_sound(not Loader.sound_on())
		Sfx.play("click")
		_show_sound())
	head.add_child(sound_btn)
	_show_sound()

func _show_sound() -> void:
	UI.set_icon(sound_btn, "volume-2" if Loader.sound_on() else "volume-x")

func _build_dock() -> void:
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)
	for g in Games.LIST:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring := Panel.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color.TRANSPARENT
		st.draw_center = false
		st.border_color = g.accent
		st.set_border_width_all(5)
		st.set_corner_radius_all(37)
		st.corner_detail = 12
		ring.add_theme_stylebox_override("panel", st)
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.grow_horizontal = Control.GROW_DIRECTION_BOTH
		for side in [SIDE_LEFT, SIDE_TOP]:
			ring.set_offset(side, -9)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]:
			ring.set_offset(side, 9)
		c.add_child(ring)
		var pic := TextureRect.new()
		pic.texture = load(THUMB % g.id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = ROUND
		pic.material = m
		c.add_child(pic)
		c.resized.connect(func() -> void: m.set_shader_parameter("size", c.size))
		c.set_meta("ring", ring)
		c.set_meta("pic", pic)
		dock.add_child(c)
		thumbs.append(c)

func _place() -> void:
	var col := GamePage.column(size)
	head.position = Vector2(col.position.x, UI.top_pad())
	head.size = Vector2(col.size.x, 72)
	sound_btn.position = Vector2(col.size.x - 72, 0)
	dock.size = Vector2(col.size.x, GamePage.DOCK_H)
	var s := minf(GamePage.DOCK_H - 12.0, (col.size.x - 4 * 18.0) / 5.0)
	var gap := (col.size.x - s * 5.0) / 4.0
	for i in thumbs.size():
		thumbs[i].position = Vector2(i * (s + gap), (GamePage.DOCK_H - s) / 2.0)
		thumbs[i].size = Vector2(s, s)
		thumbs[i].pivot_offset = Vector2(s, s) / 2.0
	_set_chrome(chrome)
	_arrange()

func _set_chrome(v: float) -> void:
	chrome = v
	if dock == null:
		return
	var e := ease(v, 0.3)
	var col := GamePage.column(size)
	dock.position = Vector2(col.position.x, GamePage.dock_top(size) + (1.0 - e) * 90.0)
	dock.modulate.a = v
	head.position.y = UI.top_pad() - (1.0 - e) * 60.0
	head.modulate.a = v

func _arrange() -> void:
	for i in pages.size():
		var d := i - pos
		var p := pages[i]
		p.visible = absf(d) < 0.999
		p.position.x = d * size.x
		p.shift = d
		p.info.modulate.a = clampf(1.0 - absf(d) * 1.6, 0.0, 1.0)
	for i in thumbs.size():
		var on := clampf(1.0 - absf(i - pos), 0.0, 1.0)
		thumbs[i].scale = Vector2.ONE * lerpf(0.9, 1.0, on)
		thumbs[i].get_meta("ring").modulate.a = on
		thumbs[i].get_meta("pic").modulate = Color(1, 1, 1).lerp(Color(0.62, 0.64, 0.7), 1.0 - on)

func _process(dt: float) -> void:
	if not down and not (_hint and _hint.is_running()):
		pos = lerpf(pos, at, 1.0 - exp(-minf(dt, 0.05) * 13.0))
		if absf(pos - at) < 0.0005:
			pos = at
	_arrange()

func go_to(i: int) -> void:
	i = clampi(i, 0, pages.size() - 1)
	if i != at:
		Sfx.play("pick", 1.0, -6.0)
	at = i
	if not Loader.prefs.get("swiped", false):
		Loader.prefs["swiped"] = true
		Games.write(Loader.PREFS, Loader.prefs)

func start() -> void:
	if Loader.busy:
		return
	pos = at
	_arrange()
	Sfx.play("click")
	create_tween().tween_property(self, "chrome", 0.0, 0.22)
	Loader.play(Games.LIST[at].id)

func _gui_input(e: InputEvent) -> void:
	if Loader.busy or chrome < 0.5:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if _hint:
				_hint.kill()
			down = true
			moved = false
			from = e.position
			pos0 = pos
			vel = 0.0
			last_x = e.position.x
			last_ms = Time.get_ticks_msec()
			pages[at].pressed = absf(pos - at) < 0.1 and pages[at].hits(e.position)
		elif down:
			_release(e.position)
	elif e is InputEventMouseMotion and down:
		var d: float = e.position.x - from.x
		if not moved and absf(d) > TAP:
			moved = true
			pages[at].pressed = false
		if moved:
			var to := pos0 - d / size.x
			if to < 0.0 or to > pages.size() - 1.0: # the ends give way, but not for long
				to = clampf(to, 0.0, pages.size() - 1.0) + (to - clampf(to, 0.0, pages.size() - 1.0)) * 0.3
			pos = to
			var now := Time.get_ticks_msec()
			if now > last_ms:
				vel = lerpf(vel, (e.position.x - last_x) / (now - last_ms), 0.5)
				last_x = e.position.x
				last_ms = now

func _release(p: Vector2) -> void:
	down = false
	var was := pages[at].pressed
	pages[at].pressed = false
	if moved:
		if Time.get_ticks_msec() - last_ms > 90:
			vel = 0.0
		var step := 0
		if absf(vel) > 0.45: # screen units per ms: a flick
			step = -1 if vel > 0.0 else 1
			go_to(clampi(roundi(pos0) + step, 0, pages.size() - 1))
		else:
			go_to(roundi(pos))
		return
	if was and pages[at].hits(p):
		start()
		return
	for i in thumbs.size():
		if Rect2(dock.position + thumbs[i].position, thumbs[i].size).grow(8.0).has_point(p):
			go_to(i)

func _unhandled_key_input(e: InputEvent) -> void:
	if Loader.busy or not e.is_pressed():
		return
	if e.is_action("ui_left"):
		go_to(at - 1)
	elif e.is_action("ui_right"):
		go_to(at + 1)
	elif e.is_action("ui_accept"):
		start()
