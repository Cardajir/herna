## The shared art direction. Since 19. 12. 2026 the default is the realistic mode: physically based
## materials with a baked-in grain (surface variation and soft cavity darkening, the Shadowgun trick of
## putting detail into the texture instead of paying for it at runtime), AgX tonemapping, sky-coloured
## ambient light and soft shadows. The older toon look stays available with `realistic = false`.
class_name Look

const TOON := preload("res://scripts/toon.gdshader")
const TOON_ALPHA := preload("res://scripts/toon_alpha.gdshader")
const FLOOR := preload("res://scripts/floor.gdshader")
const SKY := preload("res://scripts/sky.gdshader")
const GROUND := preload("res://scripts/ground.gdshader")
const FOLIAGE := preload("res://scripts/foliage.gdshader")
const TEX_DIR := "res://assets/textures/"
const HDRI_DIR := "res://assets/hdri/"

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

## Average colour (sRGB) of each texture set, so a texture can be tinted to the colour a model asked for.
const TEX_AVG := {
	"asphalt_02": Color(0.353, 0.349, 0.333), "asphalt_04": Color(0.525, 0.506, 0.494),
	"brown_mud_03": Color(0.325, 0.286, 0.231), "brown_mud_dry": Color(0.451, 0.357, 0.243),
	"concrete_floor_02": Color(0.471, 0.431, 0.357), "concrete_pavement": Color(0.502, 0.455, 0.400),
	"floor_tiles_06": Color(0.475, 0.435, 0.420), "leafy_grass": Color(0.592, 0.514, 0.349),
	"oak_veneer_01": Color(0.631, 0.494, 0.345), "painted_plaster_wall": Color(0.671, 0.639, 0.627),
	"red_brick_03": Color(0.416, 0.329, 0.294), "rough_linen": Color(0.573, 0.671, 0.808),
	"weathered_brown_planks": Color(0.376, 0.294, 0.224),
	"rough_wood": Color(0.417, 0.383, 0.341),
	"corrugated_iron_02": Color(0.347, 0.345, 0.318),
	"reed_roof_04": Color(0.616, 0.533, 0.409),
	"farm_soil": Color(0.343, 0.248, 0.156),
	"grass_ground": Color(0.431, 0.378, 0.243),
	"dry_mud_field_001": Color(0.397, 0.346, 0.272),
	"withered_grass": Color(0.676, 0.578, 0.476),
	"coast_sand_01": Color(0.509, 0.449, 0.359),
	"old_planks_02": Color(0.383, 0.332, 0.277),
	"pine_bark": Color(0.402, 0.325, 0.252),
	"wood_chip_path": Color(0.501, 0.357, 0.239),
	"grey_roof_tiles_02": Color(0.471, 0.478, 0.471), "marble_01": Color(0.694, 0.616, 0.478),
	"cobblestone_square": Color(0.510, 0.475, 0.404), "sand_01": Color(0.647, 0.584, 0.435),
}

## Which real surface a Sculta material name stands for: [texture set, metres per tile, colour mode].
## Colour mode "keep" uses the photo as it is, "tint" recolours it to the model's colour.
const SURFACES := {
	"brick": ["red_brick_03", 1.4, "keep"], "oven_brick": ["red_brick_03", 0.8, "keep"],
	"asphalt": ["asphalt_02", 3.0, "keep"], "sand": ["brown_mud_dry", 2.5, "tint"], "soil": ["brown_mud_03", 1.5, "keep"],
	"stone": ["painted_plaster_wall", 1.5, "tint"], "stone_light": ["painted_plaster_wall", 1.5, "tint"],
	"well_stone": ["concrete_floor_02", 0.8, "tint"], "concrete": ["concrete_floor_02", 1.5, "tint"],
	"whitewall": ["painted_plaster_wall", 2.0, "tint"], "mill_white": ["painted_plaster_wall", 2.0, "tint"],
	"deli_panel": ["painted_plaster_wall", 2.0, "tint"], "slate": ["asphalt_02", 1.2, "tint"],
	"barn_red": ["weathered_brown_planks", 1.6, "tint"], "barn_door": ["weathered_brown_planks", 1.2, "tint"],
	"barn_trim": ["weathered_brown_planks", 1.6, "tint"], "barn_loft": ["weathered_brown_planks", 1.6, "tint"],
	"coop_wood": ["weathered_brown_planks", 1.2, "tint"], "stall_wood": ["weathered_brown_planks", 1.2, "tint"],
	"stall_plank": ["weathered_brown_planks", 1.2, "tint"], "stall_post": ["weathered_brown_planks", 1.2, "tint"],
	"fence_rail": ["weathered_brown_planks", 1.0, "tint"], "fence_post": ["weathered_brown_planks", 1.0, "tint"],
	"rack_wood": ["weathered_brown_planks", 1.0, "tint"], "bench_wood": ["weathered_brown_planks", 1.0, "tint"],
	"gate_post": ["weathered_brown_planks", 1.0, "tint"], "sign_post": ["weathered_brown_planks", 1.0, "tint"],
	"sign_board": ["weathered_brown_planks", 1.0, "tint"], "mill_frame": ["weathered_brown_planks", 1.2, "tint"],
	"mill_door": ["weathered_brown_planks", 1.0, "tint"], "crate_olive": ["weathered_brown_planks", 0.8, "tint"],
	"tray": ["oak_veneer_01", 0.8, "tint"], "bark": ["weathered_brown_planks", 0.6, "tint"],
	"sack": ["rough_linen", 0.6, "tint"], "tent_white": ["rough_linen", 1.0, "tint"], "tent_blue": ["rough_linen", 1.0, "tint"],
	"awning_white": ["rough_linen", 1.0, "tint"], "awning_red": ["rough_linen", 1.0, "tint"],
	"awning_yellow": ["rough_linen", 1.0, "tint"], "awning_green": ["rough_linen", 1.0, "tint"],
	"awning_stripe": ["rough_linen", 1.0, "tint"], "parasol_white": ["rough_linen", 1.0, "tint"],
	"parasol_red": ["rough_linen", 1.0, "tint"], "terracotta": ["concrete_floor_02", 0.8, "tint"],
	# models of assets/tools/farm_models.py: every board and sheet has its own UVs, in metres
	"barn_board": ["rough_wood", 1.3, "tint", true], "trim_board": ["rough_wood", 1.3, "tint", true],
	"old_board": ["rough_wood", 1.1, "tint", true], "new_board": ["rough_wood", 1.1, "tint", true],
	"grey_board": ["rough_wood", 1.1, "tint", true], "tin_roof": ["corrugated_iron_02", 1.6, "tint", true],
	"tin_red": ["corrugated_iron_02", 1.2, "tint", true], "tin_silo": ["corrugated_iron_02", 1.6, "tint", true],
	"soil_bed": ["farm_soil", 1.5, "tint", true], "straw": ["reed_roof_04", 0.7, "tint", true], "field_stone": ["concrete_floor_02", 0.7, "tint", true],
	"paint_green": ["painted_plaster_wall", 1.2, "tint", true], "paint_yellow": ["painted_plaster_wall", 1.2, "tint", true], "plaid": ["rough_linen", 0.3, "tint", true],
	"tree_bark": ["weathered_brown_planks", 0.5, "tint", true], "canvas_red": ["rough_linen", 0.7, "tint", true],
	"canvas_white": ["rough_linen", 0.7, "tint", true], "rope": ["rough_linen", 0.1, "tint", true],
	# models of assets/tools/work_models.py
	"canvas_blue": ["rough_linen", 0.7, "tint", true], "canvas_green": ["rough_linen", 0.7, "tint", true], "canvas_sail": ["rough_linen", 0.7, "tint", true],
	"hull_white": ["rough_wood", 1.1, "tint", true], "hull_blue": ["rough_wood", 1.1, "tint", true], "hull_red": ["rough_wood", 1.1, "tint", true],
	"pier_pole": ["rough_wood", 0.7, "tint", true], "plank_new": ["rough_wood", 0.9, "tint", true], "log_bark": ["pine_bark", 0.7, "tint", true],
	"sawdust": ["wood_chip_path", 0.8, "tint", true], "machine_green": ["painted_plaster_wall", 1.2, "tint", true],
	# models of assets/tools/mine_mill_models.py
	"rock_red": ["concrete_floor_02", 1.1, "tint", true], "rock_ore": ["concrete_floor_02", 0.8, "tint", true], "brick_red": ["red_brick_03", 1.1, "tint", true],
	"canvas_ochre": ["rough_linen", 0.7, "tint", true], "canvas_brown": ["rough_linen", 0.7, "tint", true], "sack_cloth": ["rough_linen", 0.25, "tint", true],
	"plaster": ["painted_plaster_wall", 1.6, "tint", true], "roof_tile": ["corrugated_iron_02", 0.7, "tint", true], "millstone": ["concrete_floor_02", 0.6, "tint", true],
	# models of assets/tools/town_models.py; v_*: several colours of one kind, kept in the vertex colours
	"v_paint": ["painted_plaster_wall", 1.2, "tint", true], "v_canvas": ["rough_linen", 0.7, "tint", true], "v_brick": ["red_brick_03", 1.5, "tint", true],
	"v_plaster": ["painted_plaster_wall", 2.2, "tint", true], "v_stone": ["concrete_floor_02", 1.0, "tint", true], "v_board": ["rough_wood", 1.1, "tint", true],
	"oven_wall": ["red_brick_03", 0.9, "tint", true], "slate_roof": ["grey_roof_tiles_02", 2.3, "tint", true], "oak_top": ["oak_veneer_01", 0.8, "tint", true],
	"marble_top": ["marble_01", 2.6, "tint", true], "palm_trunk": ["pine_bark", 0.5, "tint", true], "log_wood": ["pine_bark", 0.6, "tint", true],
}

## Tint that turns a texture set's average colour into c, toned down from the old candy palette.
static func tint_for(name: String, c: Color, sat := 0.8) -> Color:
	var avg: Color = TEX_AVG.get(name, Color(0.5, 0.5, 0.5))
	var l := c.get_luminance()
	var d := Color(lerpf(l, c.r, sat), lerpf(l, c.g, sat), lerpf(l, c.b, sat))
	return Color(minf(d.r / avg.r, 2.2), minf(d.g / avg.g, 2.2), minf(d.b / avg.b, 2.2))

## Round 3: real surfaces. Photo-scanned CC0 texture sets from Poly Haven (assets/textures, 512 px,
## albedo + normal + roughness, stored as lossy WebP so the web download stays small).
static func _tex(name: String, kind: String) -> Texture2D:
	var p := "%s%s_%s.jpg" % [TEX_DIR, name, kind]
	return load(p) as Texture2D if ResourceLoader.exists(p) else null

## A textured physically based material for walls, props and anything that is not flat ground.
## size_m: metres one tile covers. opts: tint (Color), rough (multiplier-ish target), normal (depth),
## metal, uv (true to use the mesh UVs instead of world projection), uv_scale (Vector3).
static func surface(name: String, size_m := 2.0, opts := {}) -> StandardMaterial3D:
	var key := "surf|%s|%s|%s" % [name, size_m, str(opts)]
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(name, "albedo")
	m.albedo_color = opts.get("tint", Color.WHITE)
	# World projection samples every texture three times, so it only gets what shows: "lite" is the
	# photo alone (3 samples), the default adds the normal map (6), "full" adds roughness too (9).
	var planar: bool = opts.get("uv", false)
	var lite: bool = opts.get("lite", false)
	var nt := _tex(name, "normal")
	if nt and not lite:
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = opts.get("normal", 1.0)
	var rt := _tex(name, "rough")
	m.roughness = opts.get("rough", 1.0)
	if rt and (planar or opts.get("full", false)):
		m.roughness_texture = rt
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	elif not opts.has("rough"):
		m.roughness = 0.85
	m.metallic = opts.get("metal", 0.0)
	m.metallic_specular = 0.45
	m.vertex_color_use_as_albedo = opts.get("baked", false)  # ambient occlusion baked into the model
	m.vertex_color_is_srgb = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if opts.get("uv", false):
		m.uv1_scale = opts.get("uv_scale", Vector3.ONE)
	else:
		# world projection for fixed scenery; "local" keeps the texture stuck to moving or scaled models
		m.uv1_triplanar = true
		m.uv1_world_triplanar = not opts.get("local", false)
		m.uv1_scale = Vector3.ONE / size_m
		m.uv1_triplanar_sharpness = 4.0
	cache[key] = m
	return m

## Leaves, grass and flowers from the farm atlas: cut out, lit through, moving in the wind.
static func leaves(sway := 0.02) -> ShaderMaterial:
	var key := "leaves|%s" % sway
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = FOLIAGE
		m.set_shader_parameter("atlas", load(TEX_DIR + "farm_leaves.png"))
		m.set_shader_parameter("sway", sway)
		cache[key] = m
	return cache[key]

## Flat ground from a texture set: one projection from above (cheaper than triplanar) plus anti-tiling.
## opts: tint, normal, rough, macro, saturation.
static func ground(name: String, size_m := 2.0, opts := {}) -> ShaderMaterial:
	var key := "ground|%s|%s|%s" % [name, size_m, str(opts)]
	if cache.has(key):
		return cache[key]
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("albedo_tex", _tex(name, "albedo"))
	m.set_shader_parameter("normal_tex", _tex(name, "normal"))
	m.set_shader_parameter("rough_tex", _tex(name, "rough"))
	m.set_shader_parameter("size_m", size_m)
	m.set_shader_parameter("tint", opts.get("tint", Color.WHITE))
	m.set_shader_parameter("normal_depth", opts.get("normal", 1.0))
	m.set_shader_parameter("rough_mul", opts.get("rough", 1.0))
	m.set_shader_parameter("macro", opts.get("macro", 0.45))
	m.set_shader_parameter("saturation", opts.get("saturation", 1.0))
	cache[key] = m
	return m

## Image-based lighting from a real sky (assets/hdri, 512x256 Poly Haven HDRIs, CC0): ambient light and
## reflections come from the photo, which is what makes paint, glass and wet surfaces read as real.
## show: also draw it as the background (else the background colour stays and the HDRI only lights).
static func hdri(env: Environment, name: String, energy := 1.0, show := false, rot_deg := 0.0) -> void:
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load(HDRI_DIR + name + ".hdr")
	pm.energy_multiplier = energy
	pm.filter = true
	env.sky = Sky.new()
	env.sky.sky_material = pm
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky_rotation = Vector3(0, deg_to_rad(rot_deg), 0)
	if show:
		env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.adjustment_saturation = 1.0

## Round 3: photo-scanned models (Poly Haven, CC0, decimated for phones) that stand in for the blocky
## Sculta scenery: Sculta file -> [real model, height in metres at scale 1, extra turn in degrees].
const REAL_DIR := "res://assets/models/real/"
const REAL := {
	"rock.glb": ["boulder_01", 0.75, 0.0], "lamp.glb": ["street_lamp_01", 3.6, 0.0],
	"bench.glb": ["painted_wooden_bench", 0.9, 0.0], "chicken.glb": ["chicken", 0.52, 180.0],
	"car.glb": ["coupe", 1.2, 90.0], "van.glb": ["van", 2.05, 0.0],
	"buoy.glb": ["ocean_buoy", 1.7, 0.0], "barrel.glb": ["wine_barrel_01", 0.85, 0.0],
	"canyon_cliff.glb": ["canyon_cliff", 4.6, 0.0], "canyon_boulder.glb": ["canyon_boulder", 1.0, 0.0], "quiver_tree.glb": ["quiver_tree", 3.0, 0.0],
	"big_stump.glb": ["tree_stump_01", 0.36, 0.0], "box.glb": ["wooden_crate_02", 0.42, 0.0],
}
static var _real_h := {}

## Materials of the coupe model by part name; the panels take the given paint.
static func car_mat(part: String, paint: Color) -> Material:
	# the coupe's body panels keep the names of the original paint variants
	if part.begins_with("Paint"):
		part = "body"
	match part:
		"body": return pbr(paint, {"paint": true})
		"roof": return pbr(Color("#15171b"), {"paint": true})
		"glass": return pbr(Color("#0d1116"), {"paint": true})
		"rim": return pbr(Color("#a9adb3"), {"metal": true, "grain": false})
		"head": return pbr(Color("#f2f5ff"), {"grain": false, "emission": Color("#e8f0ff"), "emission_energy": 0.8})
		"tail": return pbr(Color("#8a0d0d"), {"grain": false, "emission": Color("#ff1a10"), "emission_energy": 0.7})
	return pbr(Color("#17181b"), {"grain": false})

## Dresses the delivery van (assets/tools/van.py): paint, the colour of its stripe and the lettering.
static func paint_van(root: Node, paint: Color, stripe: Color, lettering: String) -> void:
	var sign := StandardMaterial3D.new()
	sign.albedo_texture = load(TEX_DIR + lettering + ".png")
	sign.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sign.alpha_scissor_threshold = 0.5
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign.roughness = 0.4
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var part: String = m.mesh.surface_get_material(i).resource_name
			var mat: Material
			match part:
				"decal": mat = sign
				"livery": mat = car_mat("body", stripe)
				"amber": mat = pbr(Color("#d9780f"), {"grain": false, "spec": 0.5})
				"plate": mat = pbr(Color("#dcdcd4"), {"grain": false})
				_: mat = car_mat(part, paint)
			m.set_surface_override_material(i, mat)

## The photo-scanned stand-in for a Sculta model path, or null when there is none (or in toon mode).
static func real_for(path: String) -> Node3D:
	if not realistic or not REAL.has(path.get_file()):
		return null
	var spec: Array = REAL[path.get_file()]
	return real(spec[0], spec[1], spec[2])

## A photo-scanned model standing on the ground, scaled to the given height, wrapped in a plain node
## so callers can move, turn and scale it like any other model.
static func real(name: String, height: float, turn := 0.0) -> Node3D:
	var g: Node3D = (load(REAL_DIR + name + ".glb") as PackedScene).instantiate()
	var meshes := g.find_children("*", "MeshInstance3D", true, false)
	if not _real_h.has(name):
		var bb := AABB()
		var first := true
		for mi in meshes:
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != g and n != null:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var b: AABB = t * (mi as MeshInstance3D).get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		_real_h[name] = [bb.size.y, bb.position.y]
	for mi in meshes:
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			if name == "coupe":
				m.set_surface_override_material(i, car_mat(mat.resource_name, Color("#a3182a")))
				continue
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				# leaves: cut-out instead of blending, so they sort, cast shadows and stay cheap
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.4
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.backlight_enabled = true
				mat.backlight = Color(0.25, 0.3, 0.1)
				mat.normal_enabled = false
				# scanned leaves are dark; lift them to what foliage looks like in sunlight from far away
				mat.albedo_color = Color(2.0, 2.1, 1.7)
			elif name in ["canyon_cliff", "canyon_boulder"]:
				mat.albedo_color = Color(1.35, 0.78, 0.52) # grey scans, red like the ground of the mine
			elif name == "covered_car":
				mat.albedo_color = Color(1.6, 1.6, 1.6)
	var k: float = height / _real_h[name][0]
	g.scale = Vector3.ONE * k
	g.position.y = -_real_h[name][1] * k
	g.rotation_degrees.y = turn
	var wrap := Node3D.new()
	wrap.add_child(g)
	return wrap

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
				if mesh.get_surface_count() == 1 and mesh.surface_get_material(0):
					mm.material_override = _convert(mesh.surface_get_material(0), opts)
				elif mesh.get_surface_count() > 1:
					# an override would paint every part the same: give a copy of the mesh its own materials
					mesh = mesh.duplicate()
					for i in mesh.get_surface_count():
						if mesh.surface_get_material(i):
							mesh.surface_set_material(i, _convert(mesh.surface_get_material(i), opts))
					mm.multimesh.mesh = mesh

static func _convert(src: Material, opts: Dictionary) -> Material:
	if not (src is StandardMaterial3D):
		return src
	var s := src as StandardMaterial3D
	if realistic:
		var key := "conv|%d" % s.get_instance_id()
		if cache.has(key):
			return cache[key]
		var sname := s.resource_name.to_lower()
		if sname == "leaf":
			var lm := leaves()
			cache[key] = lm
			return lm
		if sname.begins_with("decal_") or sname in ["case_glass", "pool_water", "v_matte", "v_gloss", "v_metal"]:
			var xm := _special(sname)
			cache[key] = xm
			return xm
		if SURFACES.has(sname) and s.albedo_texture == null:
			var sp: Array = SURFACES[sname]
			var o := {"local": true, "lite": not sname.contains("brick")}
			if sp[2] == "tint":
				o["tint"] = tint_for(sp[0], s.albedo_color, 1.0 if sp.size() > 3 else 0.8)
			if sp.size() > 3:
				o = {"uv": true, "uv_scale": Vector3.ONE / sp[1], "tint": o.get("tint", Color.WHITE), "baked": true}
			var sm := surface(sp[0], sp[1], o)
			cache[key] = sm
			return sm
		var m := s.duplicate() as StandardMaterial3D
		var a := m.albedo_color
		if a.r > 0.93 and a.g > 0.93 and a.b > 0.93:
			m.albedo_color = Color(0.92, 0.92, 0.93, a.a)
		m.roughness = clampf(m.roughness, 0.25, 0.92)
		# metal is metal or it is not (in-between values read as plastic)
		m.metallic = 1.0 if m.metallic > 0.5 else 0.0
		if m.metallic > 0.5:
			m.roughness = clampf(m.roughness, 0.28, 0.6)
		# believable base colours stay between about 0.2 and 0.8; pull candy colours toward grey a little
		if not m.emission_enabled and m.metallic < 0.5:
			var l := a.get_luminance()
			var k := 0.82
			m.albedo_color = Color(clampf(lerpf(l, a.r, k), 0.04, 0.8), clampf(lerpf(l, a.g, k), 0.04, 0.8), clampf(lerpf(l, a.b, k), 0.04, 0.8), a.a)
		if sname.contains("glass") or sname.contains("window"):
			# panes: dark, smooth, they show the sky instead of a flat blue
			m.albedo_color = Color(0.07, 0.09, 0.11, 1.0) if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else Color(0.6, 0.7, 0.75, minf(a.a, 0.35))
			m.roughness = 0.06
			m.metallic_specular = 1.0
			m.albedo_texture = null
			cache[key] = m
			return m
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

## Signs (a picture of the same name in assets/textures), display-case glass, still water and the plain paints that
## keep their colour in the vertices. One of each for all models, so that they can be joined.
static func _special(sname: String) -> StandardMaterial3D:
	if cache.has("special|" + sname):
		return cache["special|" + sname]
	var m := StandardMaterial3D.new()
	if sname.begins_with("decal_"):
		m.albedo_texture = load(TEX_DIR + sname + ".png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.5
		if sname == "decal_town":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
	elif sname.begins_with("v_"):
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic_specular = 0.5
		m.roughness = {"v_matte": 0.82, "v_gloss": 0.34, "v_metal": 0.3}[sname]
		# seen from above, pure metal only mirrors the dark half of the sky
		m.metallic = 0.35 if sname == "v_metal" else 0.0
		if sname == "v_matte":
			m.albedo_texture = grain()
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.9
	elif sname == "case_glass":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.75, 0.85, 0.87, 0.14)
		m.roughness = 0.04
		m.metallic_specular = 0.9
	else:
		m.albedo_color = Color(0.035, 0.12, 0.13)
		m.roughness = 0.05
		m.metallic_specular = 0.9
		m.normal_enabled = true
		m.normal_texture = load(TEX_DIR + "water_normal.png")
		m.normal_scale = 0.35
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.9
	cache["special|" + sname] = m
	return m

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

## Joins scenery that never moves: all pieces with the same material become one mesh, so a street of houses
## costs a few draw calls instead of hundreds. It looks the same. Pieces that cannot be joined stay as they are.
## The originals are only hidden, so they can be shown again when the scenery changes. Returns the joined meshes.
static func join(parent: Node3D, roots: Array) -> Array[MeshInstance3D]:
	var groups := {}
	var made: Array[MeshInstance3D] = []
	var inv := parent.global_transform.affine_inverse()
	for r in roots:
		var list: Array = (r as Node).find_children("*", "MeshInstance3D", true, false)
		if r is MeshInstance3D:
			list.append(r)
		for n in list:
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree() or not _joinable(mi):
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				var fmt: int = mi.mesh.surface_get_format(i) if mi.mesh is ArrayMesh else 0
				var key := "%d|%d|%d" % [m.get_instance_id(), mi.cast_shadow, fmt]
				if not groups.has(key):
					groups[key] = {"mat": m, "shadow": mi.cast_shadow, "parts": []}
				groups[key].parts.append([mi, i])
			mi.visible = false
	for g in groups.values():
		var st := SurfaceTool.new()
		for p in g.parts:
			st.append_from(p[0].mesh, p[1], inv * p[0].global_transform)
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = g.mat
		out.cast_shadow = g.shadow
		parent.add_child(out)
		made.append(out)
	return made

static func _joinable(mi: MeshInstance3D) -> bool:
	if mi.skin != null:
		return false
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i)
		if m == null:
			return false
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			# see-through parts need sorting, and a texture projected in the model's own space would shift
			if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (b.uv1_triplanar and not b.uv1_world_triplanar):
				return false
	return true

## Unlit paper bits; one shared material for every shower of confetti.
static func confetti_mat() -> StandardMaterial3D:
	if not cache.has("confetti"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		cache["confetti"] = m
	return cache["confetti"]

## Draws every material of the scene once, also of things that are still hidden, on tiny boxes under the
## ground at `at` (a place the camera sees). The browser then builds its shaders while the scene opens and
## not in the middle of play, where each one is a visible hitch. extra: materials of things made later.
static func warm_up(scene: Node3D, at: Vector3, extra: Array = []) -> void:
	var mats := {}
	for m in extra:
		mats[m] = true
	for n in scene.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.material_override:
			mats[g.material_override] = true
			continue
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			mesh = g.multimesh.mesh
		elif g is CPUParticles3D:
			mesh = g.mesh
		if mesh:
			for i in mesh.get_surface_count():
				var own: Material = (g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
				if own:
					mats[own] = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.02
	var root := Node3D.new()
	root.position = at
	scene.add_child(root)
	var many := MultiMesh.new() # particles and stacked goods use another version of each shader
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	for m in mats:
		var one := MeshInstance3D.new()
		one.mesh = box
		one.material_override = m
		root.add_child(one)
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = many
		mm.material_override = m
		root.add_child(mm)
	for i in 3:
		await scene.get_tree().process_frame
		if not is_instance_valid(root):
			return
	root.queue_free()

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
	sun.shadow_opacity = 0.88 if realistic else 1.0
	# one shadow map for the whole view: the default four draw most objects several times
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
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
