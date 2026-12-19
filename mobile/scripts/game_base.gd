## Common parts of the smaller games: lighting, camera, HUD row, saves, floating text, bursts, end sheets.
class_name GameBase
extends Node3D

const W := "res://assets/models/world/"
const P := "res://assets/models/people/"

var cam: Camera3D
var ui: CanvasLayer
var hud_row: HBoxContainer
var cam_base := Vector3.ZERO
var cam_look := Vector3.ZERO
var trauma := 0.0
var mats := {}
var env: Environment
var sun: DirectionalLight3D

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(UI.HUB)

func setup(bg: Color, cam_pos: Vector3, look: Vector3, fov := 45.0, keep_width := true) -> void:
	get_tree().quit_on_go_back = false
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = bg.lightened(0.6)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.55
	add_child(sun)
	cam = Camera3D.new()
	if keep_width:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = fov
	cam_base = cam_pos
	cam_look = look
	cam.position = cam_pos
	add_child(cam)
	cam.look_at(look, Vector3.UP)
	cam.current = true
	ui = CanvasLayer.new()
	add_child(ui)
	hud_row = HBoxContainer.new()
	hud_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_row.offset_left = 20
	hud_row.offset_right = -20
	hud_row.offset_top = UI.top_pad()
	hud_row.add_theme_constant_override("separation", 12)
	hud_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_row)
	hud_row.add_child(UI.back_button())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_row.add_child(sp)

## Adds a "caption / value" chip to the right of the HUD row and returns its value label.
func hud_chip(caption: String, value: String, w := 130.0) -> Label:
	var c := UI.stat_chip(caption, value, w)
	hud_row.add_child(c[0])
	return c[1]

func bump(l: Label) -> void:
	l.pivot_offset = l.size / 2.0
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.07)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)

func inst(path: String, pos := Vector3.ZERO, s := 1.0, ry := 0.0) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = pos
	n.scale = Vector3.ONE * s
	n.rotation_degrees.y = ry
	add_child(n)
	return n

func mat(c: Color, rough := 0.4, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), rough, metal]
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mats[key] = m
	return mats[key]

func tint(n: Node, c: Color, only := "") -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if only == "" or mi.name == only:
			(mi as MeshInstance3D).material_override = mat(c)

func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			return d
	return {}

func save_json(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

## Point on the horizontal plane at height y under a screen position.
func ground(screen: Vector2, y := 0.0) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := (y - o.y) / d.y if absf(d.y) > 0.0001 else 0.0
	return o + d * t

func float_text(world: Vector3, text: String, c := Color.WHITE, size := 34) -> void:
	var l := UI.label(text, size, c, true, true)
	ui.add_child(l)
	l.reset_size()
	l.position = cam.unproject_position(world) - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 70, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)

func burst(at: Vector3, c: Color, n := 8, speed := 5.0, size := 0.16) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	m.material = mat(c)
	p.mesh = m
	p.amount = n
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)

func confetti(at: Vector3, n := 90) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.12, 0.02, 0.18)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	m.material = mt
	p.mesh = m
	p.amount = n
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 55.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color("#ff5a6e"), Color("#ffd23f"), Color("#5fd35a"), Color("#3d8bea"), Color("#c46bff")])
	p.color_initial_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)

func shake(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)

func _update_shake(dt: float) -> void:
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - dt * 1.6)
		var s := trauma * trauma
		var t := Time.get_ticks_msec()
		cam.position = cam_base + Vector3(sin(t * 0.05) * 0.25 * s, sin(t * 0.061) * 0.1 * s, cos(t * 0.043) * 0.2 * s)
		cam.look_at(cam_look, Vector3.UP)
	elif cam.position != cam_base:
		cam.position = cam_base
		cam.look_at(cam_look, Vector3.UP)

func sheet(caption: String, title: String, body: String, stats: Array, next_text: String, next: Callable) -> void:
	UI.sheet(ui, caption, title, body, stats,
		[["Menu", Color("#f1f3f6"), func() -> void: get_tree().change_scene_to_file(UI.HUB)],
		[next_text, UI.GREEN, next]])

## Pill button for the bottom tool row (Undo, +Tube ...).
func tool_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UI.FONT)
	b.add_theme_font_size_override("font_size", 28)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, UI.INK)
	b.add_theme_color_override("font_disabled_color", Color(UI.INK, 0.35))
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := UI.style(UI.SURFACE if s != "pressed" else Color("#e6e9ef"), 30)
		st.content_margin_left = 30
		st.content_margin_right = 30
		st.content_margin_top = 16
		st.content_margin_bottom = 18
		if s == "disabled":
			st.bg_color = Color(1, 1, 1, 0.5)
		b.add_theme_stylebox_override(s, st)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func tool_row(buttons: Array) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	r.grow_horizontal = Control.GROW_DIRECTION_BOTH
	r.offset_top = -150
	r.offset_bottom = -50
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 16)
	for b in buttons:
		r.add_child(b)
	ui.add_child(r)
	return r
