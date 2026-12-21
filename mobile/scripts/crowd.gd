## Many copies of one walking person for the price of a few draw calls. The walk cycle is baked into
## separate meshes (assets/models/crowd, one node per frame: f00, f01 ...), every copy just picks the
## frame it is in, and all copies in the same frame are drawn together.
class_name Crowd
extends Node3D

const DIR := "res://assets/models/crowd/"

var frames: Array[MultiMesh] = []
var nodes: Array[MultiMeshInstance3D] = []
var mat: StandardMaterial3D

static func make(parent: Node, name: String, most: int, tint := Color.WHITE) -> Crowd:
	var c := Crowd.new()
	parent.add_child(c)
	var scn: Node3D = (load(DIR + name + ".glb") as PackedScene).instantiate()
	var parts := scn.find_children("f*", "MeshInstance3D", true, false)
	parts.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	for p in parts:
		var mesh: Mesh = (p as MeshInstance3D).mesh
		if c.mat == null:
			c.mat = mesh.surface_get_material(0).duplicate()
			c.mat.albedo_color = tint
			c.mat.roughness = 0.85
			c.mat.metallic = 0.0
			c.mat.metallic_specular = 0.25
			# a thin rim of sky light keeps dark clothes readable against dark asphalt
			c.mat.rim_enabled = true
			c.mat.rim = 0.45
			c.mat.rim_tint = 0.35
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = most
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = c.mat
		n.custom_aabb = AABB(Vector3(-20, -2, -600), Vector3(40, 12, 640))
		n.visible = false
		c.add_child(n)
		c.frames.append(mm)
		c.nodes.append(n)
	scn.free()
	return c

## list: [[Transform3D, phase 0..1], ...]
func draw(list: Array) -> void:
	var count := PackedInt32Array()
	count.resize(frames.size())
	for e in list:
		var f := int(fposmod(e[1], 1.0) * frames.size()) % frames.size()
		if count[f] < frames[f].instance_count:
			frames[f].set_instance_transform(count[f], e[0])
			count[f] += 1
	for f in frames.size():
		frames[f].visible_instance_count = count[f]
		nodes[f].visible = count[f] > 0
