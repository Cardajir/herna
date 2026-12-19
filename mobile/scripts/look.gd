## The shared art direction: stylised toon materials, gradient skies, studio floors, light rig and vignette.
class_name Look

const TOON := preload("res://scripts/toon.gdshader")
const TOON_ALPHA := preload("res://scripts/toon_alpha.gdshader")
const FLOOR := preload("res://scripts/floor.gdshader")
const SKY := preload("res://scripts/sky.gdshader")

static var cache := {}
## Ambient (also the shadow tint) used by materials made from now on; set by each scene.
static var ambient := Color(0.55, 0.58, 0.8)
static var shade := Color(0.42, 0.45, 0.72)

static func toon(c: Color, opts := {}) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [c.to_html(), str(opts), ambient.to_html(), shade.to_html()]
	if cache.has(key):
		return cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_ALPHA if c.a < 0.999 or opts.get("alpha", false) else TOON
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("ambient", ambient)
	m.set_shader_parameter("shade", shade)
	for k in opts:
		if k != "alpha":
			m.set_shader_parameter(k, opts[k])
	if opts.has("tex"):
		m.set_shader_parameter("use_tex", true)
	cache[key] = m
	return m

## Converts every StandardMaterial3D under root into the toon look, keeping colour, texture and glow.
static func stylize(root: Node, opts := {}) -> void:
	var nodes := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		nodes.append(root)
	for n in nodes:
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override:
				mi.material_override = _convert(mi.material_override, opts)
			elif mi.mesh:
				for s in mi.mesh.get_surface_count():
					var src := mi.get_surface_override_material(s)
					if src == null:
						src = mi.mesh.surface_get_material(s)
					if src:
						mi.set_surface_override_material(s, _convert(src, opts))
		elif n is MultiMeshInstance3D:
			var mm := n as MultiMeshInstance3D
			if mm.material_override:
				mm.material_override = _convert(mm.material_override, opts)
			elif mm.multimesh and mm.multimesh.mesh:
				var mesh := mm.multimesh.mesh
				if mesh.get_surface_count() > 0 and mesh.surface_get_material(0):
					mm.material_override = _convert(mesh.surface_get_material(0), opts)

static func _convert(src: Material, opts: Dictionary) -> Material:
	if not (src is StandardMaterial3D):
		return src
	var s := src as StandardMaterial3D
	var o := opts.duplicate()
	var c := s.albedo_color
	if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and c.a < 0.999:
		o["alpha"] = true
	if s.albedo_texture:
		o["tex"] = s.albedo_texture
	if s.emission_enabled:
		o["emission"] = s.emission
		o["emission_energy"] = s.emission_energy_multiplier
	if s.metallic > 0.5:
		o["spec"] = 0.7
		o["gloss"] = 30.0
	elif s.roughness < 0.3:
		o["spec"] = 0.55
	elif s.roughness > 0.8:
		o["spec"] = 0.05
	# pure white blows out on phones; keep albedos a hair under it
	if c.r > 0.93 and c.g > 0.93 and c.b > 0.93:
		c = Color(0.93, 0.93, 0.94, c.a)
	return toon(c, o)

static func floor_mat(center: Color, edge: Color, radius := 18.0, origin := Vector2.ZERO) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLOOR
	m.set_shader_parameter("center_color", center)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("shadow_color", shade)
	return m

static func sky(env: Environment, top: Color, horizon: Color, bottom: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("horizon", horizon)
	m.set_shader_parameter("bottom", bottom)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = m

## Soft dark corners between the 3D view and the HUD.
static func vignette(parent: Node, strength := 0.45) -> void:
	var vl := CanvasLayer.new()
	vl.layer = 0
	parent.add_child(vl)
	var vr := ColorRect.new()
	vr.set_anchors_preset(Control.PRESET_FULL_RECT)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = "shader_type canvas_item;\nuniform float s = 0.45;\nvoid fragment() {\n\tvec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.8);\n\tCOLOR = vec4(0.05, 0.03, 0.14, smoothstep(0.22, 0.66, length(d)) * s);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vm.set_shader_parameter("s", strength)
	vr.material = vm
	vl.add_child(vr)

## Key light from the upper left-front, soft shadows; tinted ambient comes from the materials.
static func light_rig(parent: Node, energy := 1.0, color := Color("#fff1dc"), rot := Vector3(-52, -32, 0)) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = rot
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 1.0
	sun.directional_shadow_max_distance = 60.0
	parent.add_child(sun)
	return sun

static func environment(parent: Node, bg: Color) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.95
	env.glow_strength = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	return env
