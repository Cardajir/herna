## The shared art direction. Since 19. 12. 2026 the default is the realistic mode: physically based
## materials with a baked-in grain (surface variation and soft cavity darkening, the Shadowgun trick of
## putting detail into the texture instead of paying for it at runtime), AgX tonemapping, sky-coloured
## ambient light and soft shadows. The older toon look stays available with `realistic = false`.
class_name Look

const TOON := preload("res://scripts/toon.gdshader")
const TOON_ALPHA := preload("res://scripts/toon_alpha.gdshader")
const FLOOR := preload("res://scripts/floor.gdshader")
const SKY := preload("res://scripts/sky.gdshader")

static var cache := {}
static var realistic := true
static var _grain: Texture2D
static var _blob: Texture2D
## Ambient (also the shadow tint) used by materials made from now on; set by each scene.
static var ambient := Color(0.55, 0.58, 0.8)
static var shade := Color(0.42, 0.45, 0.72)

## A tileable grey texture (0.78 to 1.0) that gives plain surfaces believable variation.
static func grain() -> Texture2D:
	if _grain:
		return _grain
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.045
	n.fractal_octaves = 4
	n.seed = 7
	var img := n.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var v := img.get_pixel(x, y).r
			v = 0.86 + 0.14 * smoothstep(0.15, 0.85, v)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	_grain = ImageTexture.create_from_image(img)
	return _grain

## Physically based material for the realistic mode. opts: spec/gloss (shinier), metal, emission,
## emission_energy, tex, alpha, fresnel_alpha (glass), grain (false to skip the surface variation).
static func pbr(c: Color, opts := {}) -> StandardMaterial3D:
	var key := "pbr|%s|%s" % [c.to_html(), str(opts)]
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	if c.r > 0.93 and c.g > 0.93 and c.b > 0.93:
		c = Color(0.92, 0.92, 0.93, c.a)
	m.albedo_color = c
	var spec: float = opts.get("spec", 0.2)
	m.roughness = 0.82 if spec < 0.2 else (0.55 if spec < 0.5 else 0.3)
	m.metallic = 0.85 if opts.get("metal", false) else 0.0
	m.metallic_specular = 0.5
	if opts.has("tex"):
		m.albedo_texture = opts.tex
	elif opts.get("grain", true):
		m.albedo_texture = grain()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.9
	if opts.get("paint", false):
		# car paint: smooth clear coat that picks up the sky
		m.roughness = 0.16
		m.metallic = 0.35
		m.metallic_specular = 0.8
		m.albedo_texture = null
		m.uv1_triplanar = false
	if opts.has("emission"):
		m.emission_enabled = true
		m.emission = opts.emission
		m.emission_energy_multiplier = opts.get("emission_energy", 1.0)
	if c.a < 0.999 or opts.get("alpha", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.6
		m.rim_tint = 0.2
		m.albedo_texture = null
		m.uv1_triplanar = false
	cache[key] = m
	return m

static func toon(c: Color, opts := {}) -> Material:
	if realistic:
		return pbr(c, opts)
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
	if realistic:
		var key := "conv|%d" % s.get_instance_id()
		if cache.has(key):
			return cache[key]
		var m := s.duplicate() as StandardMaterial3D
		var a := m.albedo_color
		if a.r > 0.93 and a.g > 0.93 and a.b > 0.93:
			m.albedo_color = Color(0.92, 0.92, 0.93, a.a)
		m.roughness = clampf(m.roughness, 0.25, 0.92)
		if m.albedo_texture == null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.albedo_texture = grain()
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.9
		cache[key] = m
		return m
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
	if realistic:
		m.set_shader_parameter("realistic", true)
		m.set_shader_parameter("tex", grain())
		m.set_shader_parameter("tex_scale", 1.3)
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

## Soft contact shadow (fake ambient occlusion) under an object: a blurred dark quad on the ground,
## the mobile-friendly way to make things sit on the floor instead of floating. Parent it to the object
## so it follows it; size is in the object's local units.
static func contact_shadow(parent: Node3D, size: Vector2, strength := 0.55, y := 0.02) -> MeshInstance3D:
	if _blob == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for py in 64:
			for px in 64:
				var d := Vector2((px - 31.5) / 31.5, (py - 31.5) / 31.5).length()
				var a := clampf(1.0 - smoothstep(0.35, 1.0, d), 0.0, 1.0)
				img.set_pixel(px, py, Color(0, 0, 0, a * a))
		img.generate_mipmaps()
		_blob = ImageTexture.create_from_image(img)
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _blob
	m.albedo_color = Color(0.03, 0.03, 0.05, strength)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position.y = y
	parent.add_child(q)
	return q

## Soft dark corners between the 3D view and the HUD.
static func vignette(parent: Node, strength := 0.45) -> void:
	var vl := CanvasLayer.new()
	vl.layer = 0
	parent.add_child(vl)
	var vr := ColorRect.new()
	vr.set_anchors_preset(Control.PRESET_FULL_RECT)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	var tint := "0.02, 0.02, 0.03" if realistic else "0.05, 0.03, 0.14"
	vs.code = "shader_type canvas_item;\nuniform float s = 0.45;\nvoid fragment() {\n\tvec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.8);\n\tCOLOR = vec4(" + tint + ", smoothstep(0.22, 0.66, length(d)) * s);\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vm.set_shader_parameter("s", strength * (0.6 if realistic else 1.0))
	vr.material = vm
	vl.add_child(vr)

## Key light from the upper left-front, soft shadows; tinted ambient comes from the materials.
static func light_rig(parent: Node, energy := 1.0, color := Color("#fff1dc"), rot := Vector3(-52, -32, 0)) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = rot
	sun.light_color = color
	sun.light_energy = energy * (1.0 if realistic else 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4 if realistic else 1.6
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
	if realistic:
		# sky-tinted fill light plus a filmic curve: highlights roll off instead of clipping
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = ambient
		env.ambient_light_energy = 0.3
		# a sky the player never sees, only for reflections on glossy paint, glass and liquid
		var sm := ShaderMaterial.new()
		sm.shader = SKY
		sm.set_shader_parameter("top", Color("#4f6f98"))
		sm.set_shader_parameter("horizon", Color("#9fb0c2"))
		sm.set_shader_parameter("bottom", Color("#3a3f48"))
		env.sky = Sky.new()
		env.sky.sky_material = sm
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = 0.9
		env.tonemap_white = 4.0
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.95
	env.glow_strength = 0.9
	if realistic:
		env.adjustment_saturation = 1.0
		env.adjustment_contrast = 1.1
		env.glow_intensity = 0.25
		env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	return env
