## Explosions, fire, smoke, sparks, blood and the marks they leave. Everything sits in three draw calls, however
## much is going on; the oldest pieces make room for new ones.
class_name Fx
extends Node3D

enum { GLOW, FIRE, SMOKE, SPARK }
const MOST := 260
const MARKS := 110

class Bit:
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var life := 1.0
	var s0 := 1.0
	var s1 := 1.0
	var c0: Color
	var c1: Color
	var cell := 0
	var rot := 0.0
	var spin := 0.0
	var fall := 0.0
	var drag := 0.0
	var long := 0.0 # sparks: length along the way they fly

var cam: Camera3D
var add: Array[Bit] = []
var mix: Array[Bit] = []
var _add_mm: MultiMesh
var _mix_mm: MultiMesh
var _marks: MultiMesh
var _mark_i := 0
var mats: Array[Material] = []
var _spare: Array[Bit] = []

static func make(parent: Node, c: Camera3D) -> Fx:
	var f := Fx.new()
	f.cam = c
	parent.add_child(f)
	f._mix_mm = f._layer(preload("res://scripts/fx.gdshader"), 0)
	f._add_mm = f._layer(preload("res://scripts/fx_add.gdshader"), 1)
	var q := PlaneMesh.new()
	f._marks = MultiMesh.new()
	f._marks.transform_format = MultiMesh.TRANSFORM_3D
	f._marks.use_custom_data = true
	f._marks.mesh = q
	f._marks.instance_count = MARKS
	f._marks.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = f._marks
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/splat.gdshader")
	m.set_shader_parameter("atlas", preload("res://assets/textures/fx_splat.png"))
	m.render_priority = -2
	n.material_override = m
	f._place(n)
	return f

func _layer(s: Shader, prio: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	mm.mesh = q
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("atlas", preload("res://assets/textures/fx_atlas.png"))
	m.render_priority = prio
	n.material_override = m
	_place(n)
	return mm

func _place(n: MultiMeshInstance3D) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-40, -2, -700), Vector3(80, 30, 760))
	add_child(n)
	mats.append(n.material_override)

func bit(cell: int, p: Vector3, v: Vector3, life: float, s0: float, s1: float, c0: Color, c1: Color, glow := false) -> Bit:
	var b: Bit = _spare.pop_back() if not _spare.is_empty() else Bit.new()
	b.cell = cell
	b.p = p
	b.v = v
	b.t = 0.0
	b.life = life
	b.s0 = s0
	b.s1 = s1
	b.c0 = c0
	b.c1 = c1
	b.rot = randf() * TAU
	b.spin = randf_range(-1.5, 1.5)
	b.fall = 0.0
	b.drag = 0.0
	b.long = 0.0
	var l := add if glow else mix
	if l.size() >= MOST:
		_spare.append(l.pop_front())
	l.append(b)
	return b

func mark(at: Vector3, size: float, scorch := false, strength := 1.0) -> void:
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size * 0.5, 1, size * 0.5))
	_marks.set_instance_transform(_mark_i, Transform3D(b, Vector3(at.x, 0.022 + 0.0002 * _mark_i, at.z)))
	_marks.set_instance_custom_data(_mark_i, Color(3.0 if scorch else float(randi() % 3), strength, 0, 0))
	_marks.visible_instance_count = maxi(_marks.visible_instance_count, _mark_i + 1)
	_mark_i = (_mark_i + 1) % MARKS

func flash(at: Vector3, size: float, c: Color, life := 0.07) -> void:
	bit(GLOW, at, Vector3.ZERO, life, size, size * 0.6, c, Color(c, 0.0), true)

func sparks(at: Vector3, n: int, c: Color, speed := 7.0, size := 0.09) -> void:
	for i in n:
		var v := Vector3(randf_range(-1, 1), randf_range(0.1, 1.1), randf_range(-0.6, 1)).normalized() * speed * randf_range(0.5, 1.0)
		var b := bit(SPARK, at, v, randf_range(0.18, 0.4), size, size * 0.4, c, Color(c, 0.0), true)
		b.fall = 16.0
		b.long = 0.06

func blood(at: Vector3, n: int, push := Vector3.ZERO) -> void:
	var c := Color(0.34, 0.02, 0.015, 0.95)
	for i in n:
		var v := Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 3.4), randf_range(-2.4, 0.6)) + push
		var b := bit(SMOKE, at, v, randf_range(0.25, 0.5), 0.16, randf_range(0.28, 0.5), c, Color(c, 0.0))
		b.fall = 11.0

func boom(at: Vector3, r: float, tone := Color(1.0, 0.62, 0.22)) -> void:
	var k := r / 2.6
	flash(at + Vector3(0, 0.8, 0), 7.5 * k, Color(tone.r, tone.g, tone.b, 0.9), 0.14)
	for i in int(5 + 4 * k):
		var d := Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1))
		var b := bit(FIRE, at + d * 0.35 * k + Vector3(0, 0.4, 0), d * 3.4 * k, randf_range(0.32, 0.55), 0.9 * k, randf_range(2.0, 2.9) * k, Color(tone.r * 1.5, tone.g * 1.35, tone.b * 1.2, 1.0), Color(tone.r * 0.8, tone.g * 0.25, tone.b * 0.1, 0.0), true)
		b.drag = 3.0
	for i in int(4 + 3 * k):
		var d := Vector3(randf_range(-1, 1), randf_range(0.5, 1.4), randf_range(-1, 1))
		var b := bit(SMOKE, at + d * 0.5 * k, d * 1.7 * k, randf_range(0.8, 1.3), 1.1 * k, randf_range(2.6, 3.8) * k, Color(0.09, 0.08, 0.08, 0.62), Color(0.16, 0.15, 0.15, 0.0))
		b.drag = 1.6
	sparks(at + Vector3(0, 0.5, 0), int(8 * k) + 3, Color(1.0, 0.75, 0.35), 11.0 * k, 0.11)
	mark(at, r * 1.7, true, 0.9)

## A jagged bolt between two points.
func bolt(a: Vector3, b: Vector3, c := Color(0.55, 0.8, 1.0)) -> void:
	var last := a
	var n := 4
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if i < n:
			p += Vector3(randf_range(-0.28, 0.28), randf_range(-0.25, 0.25), randf_range(-0.28, 0.28))
		var s := bit(SPARK, (last + p) * 0.5, (p - last) * 0.01, 0.13, 0.3, 0.1, Color(c * 1.6, 1.0), Color(c, 0.0), true)
		s.long = -(p - last).length() * 1.25
		last = p
	flash(b, 1.1, Color(c, 0.9), 0.12)

func step(dt: float) -> void:
	_run(add, _add_mm, dt)
	_run(mix, _mix_mm, dt)

func _run(l: Array[Bit], mm: MultiMesh, dt: float) -> void:
	if l.is_empty():
		mm.visible_instance_count = 0
		return
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	var back := cam.global_basis.z
	var n := 0
	var i := 0
	while i < l.size():
		var b := l[i]
		b.t += dt
		if b.t >= b.life:
			_spare.append(b)
			l[i] = l[-1]
			l.pop_back()
			continue
		var k := b.t / b.life
		b.v.y -= b.fall * dt
		if b.drag > 0.0:
			b.v *= maxf(0.0, 1.0 - b.drag * dt)
		b.p += b.v * dt
		var s := lerpf(b.s0, b.s1, 1.0 - (1.0 - k) * (1.0 - k))
		var bx: Vector3
		var by: Vector3
		if b.long != 0.0:
			by = b.v.normalized()
			bx = by.cross(back).normalized() * s
			by *= -b.long if b.long < 0.0 else maxf(s, b.v.length() * b.long)
		else:
			var a := b.rot + b.spin * b.t
			bx = (right * cos(a) + up * sin(a)) * s
			by = (up * cos(a) - right * sin(a)) * s
		mm.set_instance_transform(n, Transform3D(Basis(bx, by, back), b.p))
		mm.set_instance_color(n, b.c0.lerp(b.c1, k))
		mm.set_instance_custom_data(n, Color(b.cell, 0, 0, 0))
		n += 1
		i += 1
	mm.visible_instance_count = n
