## Hundreds of people of one kind for a draw call or two. Their animation is baked into a texture (assets/tools/horde.py)
## and played by scripts/horde.gdshader, so every one of them can be at another moment of it. People close to the camera
## use the fine mesh and cast shadows, the rest a coarse one.
class_name Horde
extends Node3D

const DIR := "res://assets/models/horde/"
const STRIDE := 16 # floats per copy in the buffer: 12 for the place, 4 for the shader

var clips := {}
var most := 0
var mat: ShaderMaterial
var far_mat: ShaderMaterial
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _n := PackedInt32Array([0, 0])

static func make(parent: Node, name: String, near: int, far: int, tint := Color.WHITE) -> Horde:
	var h := Horde.new()
	parent.add_child(h)
	var tex: Texture2D = load(DIR + name + ".webp")
	for lod in (2 if far > 0 else 1):
		var mesh: ArrayMesh = load(DIR + name + ("_far" if lod else "") + ".res")
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/horde.gdshader")
		m.set_shader_parameter("vat", mesh.get_meta("vat"))
		m.set_shader_parameter("frames", float(mesh.get_meta("frames")))
		m.set_shader_parameter("albedo_tex", tex)
		m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = far if lod else near
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.custom_aabb = AABB(Vector3(-40, -2, -600), Vector3(80, 14, 640))
		if lod:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.far_mat = m
		else:
			h.mat = m
			h.clips = mesh.get_meta("clips")
		h.add_child(n)
		h._mm.append(mm)
		var b := PackedFloat32Array()
		b.resize(mm.instance_count * STRIDE)
		h._buf.append(b)
	h.most = near
	return h

func look(key: String, v: Variant) -> void:
	mat.set_shader_parameter(key, v)
	if far_mat:
		far_mat.set_shader_parameter(key, v)

func begin() -> void:
	_n[0] = 0
	_n[1] = 0

## Adds one person. phase: 0..1 through the clip; flash: see the shader.
func put(t: Transform3D, clip: String, phase: float, flash := 0.0, far := false) -> void:
	var lod := 1 if far and _mm.size() > 1 else 0
	var i := _n[lod]
	if i >= _mm[lod].instance_count:
		if lod == 1 or _mm.size() < 2:
			return
		lod = 1 # no room among the fine ones
		i = _n[1]
		if i >= _mm[1].instance_count:
			return
	_n[lod] = i + 1
	var c: Array = clips[clip]
	var first := float(c[0])
	var count := float(c[1])
	var f: float
	var g: float
	var k: float
	if c[2]:
		f = fposmod(phase, 1.0) * count
		k = f - floorf(f)
		f = fmod(floorf(f), count)
		g = fmod(f + 1.0, count)
	else:
		f = clampf(phase, 0.0, 1.0) * (count - 1.0)
		k = f - floorf(f)
		f = floorf(f)
		g = minf(f + 1.0, count - 1.0)
	var o := i * STRIDE
	var b := _buf[lod]
	var x := t.basis.x
	var y := t.basis.y
	var z := t.basis.z
	var p := t.origin
	b[o] = x.x; b[o + 1] = y.x; b[o + 2] = z.x; b[o + 3] = p.x
	b[o + 4] = x.y; b[o + 5] = y.y; b[o + 6] = z.y; b[o + 7] = p.y
	b[o + 8] = x.z; b[o + 9] = y.z; b[o + 10] = z.z; b[o + 11] = p.z
	b[o + 12] = first + f; b[o + 13] = first + g; b[o + 14] = k; b[o + 15] = flash

func end() -> void:
	for lod in _mm.size():
		if _n[lod] > 0:
			_mm[lod].buffer = _buf[lod]
		_mm[lod].visible_instance_count = _n[lod]
