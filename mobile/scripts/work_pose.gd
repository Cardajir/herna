## Poses a person at work on top of the running clip: fishing with a rod, felling with an axe,
## digging with a pickaxe or reaping with a scythe. The arms reach for
## the tool with two-bone inverse kinematics, so one script fits every avatar and no new clips have to be baked.
extends SkeletonModifier3D

## Key poses of a tool, in metres in front of a standing person (x: their left, y: up, z: forward):
## time in the stroke, place of the right hand, direction of the shaft, lean of the back.
const AXE := [
	[0.0, Vector3(-0.05, 1.02, 0.42), Vector3(0.25, 0.1, 1.0), 0.2],
	[0.45, Vector3(-0.26, 1.42, 0.12), Vector3(-0.5, 0.75, -0.45), -0.1],
	[0.55, Vector3(-0.26, 1.44, 0.10), Vector3(-0.5, 0.75, -0.5), -0.12],
	[0.72, Vector3(-0.02, 1.0, 0.45), Vector3(0.3, 0.02, 1.0), 0.26],
	[1.0, Vector3(-0.05, 1.02, 0.42), Vector3(0.25, 0.1, 1.0), 0.2],
]
const ROD := [
	[0.0, Vector3(-0.12, 1.0, 0.36), Vector3(0.05, 0.55, 0.85), 0.05],
	[0.62, Vector3(-0.12, 0.98, 0.38), Vector3(0.05, 0.5, 0.88), 0.07],
	[0.8, Vector3(-0.1, 1.16, 0.26), Vector3(0.05, 1.0, 0.25), -0.12],
	[1.0, Vector3(-0.12, 1.0, 0.36), Vector3(0.05, 0.55, 0.85), 0.05],
]
## Over the head and down.
const PICK := [
	[0.0, Vector3(-0.05, 0.82, 0.5), Vector3(0.05, -0.35, 1.0), 0.32],
	[0.42, Vector3(-0.14, 1.52, 0.2), Vector3(0.05, 0.9, -0.35), -0.14],
	[0.52, Vector3(-0.14, 1.55, 0.16), Vector3(0.05, 0.85, -0.5), -0.16],
	[0.7, Vector3(-0.05, 0.82, 0.5), Vector3(0.05, -0.35, 1.0), 0.36],
	[1.0, Vector3(-0.05, 0.82, 0.5), Vector3(0.05, -0.35, 1.0), 0.32],
]
## A flat sweep from right to left, low over the ground.
const SCYTHE := [
	[0.0, Vector3(-0.12, 0.92, 0.34), Vector3(-0.2, -0.75, 0.75), 0.14],
	[0.42, Vector3(-0.3, 0.98, 0.2), Vector3(-1.0, -0.7, 0.35), 0.16],
	[0.5, Vector3(-0.3, 0.98, 0.2), Vector3(-1.0, -0.7, 0.3), 0.16],
	[0.74, Vector3(0.12, 0.92, 0.34), Vector3(0.75, -0.75, 0.75), 0.2],
	[1.0, Vector3(-0.12, 0.92, 0.34), Vector3(-0.2, -0.75, 0.75), 0.14],
]
## Typing at a cash register: both hands over the keys, a tap and a pull at the drawer.
const TILL := [
	[0.0, Vector3(-0.13, 1.12, 0.44), Vector3(-1.0, 0.0, 0.05), 0.12],
	[0.15, Vector3(-0.13, 1.06, 0.47), Vector3(-1.0, 0.16, 0.05), 0.15],
	[0.3, Vector3(-0.1, 1.13, 0.44), Vector3(-1.0, -0.16, 0.05), 0.12],
	[0.45, Vector3(-0.08, 1.06, 0.48), Vector3(-1.0, 0.16, 0.05), 0.15],
	[0.65, Vector3(-0.12, 1.13, 0.44), Vector3(-1.0, -0.14, 0.05), 0.12],
	[1.0, Vector3(-0.13, 1.12, 0.44), Vector3(-1.0, 0.0, 0.05), 0.12],
]
const KEYS := {"till": TILL, "fish": ROD, "chop": AXE, "mine": PICK, "reap": SCYTHE}
## When in the stroke the tool bites.
const BITE := {"till": 0.5, "fish": 0.66, "chop": 0.7, "mine": 0.68, "reap": 0.6}

var bite := 0.7
var keys: Array = AXE
var phase := 0.0
var weight := 0.0 # 0: only the clip, 1: at work
var tool: Node3D  # child of the avatar's model node, moved along with the hands

var _ids := {}
var _to_model: Transform3D
var _model: Node3D

func setup(model: Node3D, kind: String, tool_node: Node3D) -> void:
	_model = model
	keys = KEYS[kind]
	bite = BITE[kind]
	tool = tool_node

func pose_at(p: float) -> Array:
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if p <= b[0]:
			var t := smoothstep(0.0, 1.0, (p - a[0]) / (b[0] - a[0]))
			return [a[1].lerp(b[1], t), a[2].normalized().slerp(b[2].normalized(), t), lerpf(a[3], b[3], t)]
	return [keys[0][1], keys[0][2].normalized(), keys[0][3]]

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _model == null or weight <= 0.001:
		return
	if _ids.is_empty():
		for b in ["Spine1", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand"]:
			_ids[b] = sk.find_bone("Bip01 " + b)
			if _ids[b] < 0:
				_ids[b] = sk.find_bone("Bip01_" + b.replace(" ", "_"))
		_to_model = _model.global_transform.affine_inverse() * sk.global_transform
	var inv := _to_model.affine_inverse()
	var ps := pose_at(phase)
	var spine := sk.get_bone_global_pose(_ids["Spine1"])
	var axis := (inv.basis * Vector3.RIGHT).normalized()
	spine.basis = Basis(axis, ps[2] * weight) * spine.basis
	sk.set_bone_global_pose(_ids["Spine1"], spine)
	var grip: Vector3 = ps[0]
	var dir: Vector3 = ps[1]
	_arm(sk, inv, "R", grip, -1.0)
	_arm(sk, inv, "L", grip - dir * 0.27 if keys != ROD else grip + Vector3(0.1, 0.06, 0.0) - dir * 0.05, 1.0)
	if tool:
		var y := dir
		var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP
		var z := x.cross(y).normalized()
		tool.transform = Transform3D(Basis(y.cross(z).normalized(), y, z), grip)

func _arm(sk: Skeleton3D, inv: Transform3D, side: String, target: Vector3, sx: float) -> void:
	var iu: int = _ids[side + " UpperArm"]
	var il: int = _ids[side + " Forearm"]
	var ih: int = _ids[side + " Hand"]
	var up := sk.get_bone_global_pose(iu)
	var lo := sk.get_bone_global_pose(il)
	var ha := sk.get_bone_global_pose(ih)
	var a := up.origin.distance_to(lo.origin)
	var b := lo.origin.distance_to(ha.origin)
	var goal := ha.origin.lerp(inv * target, weight)
	var v := goal - up.origin
	var r := minf(v.length(), (a + b) * 0.985)
	v = v.normalized()
	var pole := (inv.basis * Vector3(sx * 0.6, -1.0, -0.2)).normalized()
	pole = (pole - v * pole.dot(v)).normalized()
	var c := clampf((a * a + r * r - b * b) / (2.0 * a * r), -1.0, 1.0)
	var elbow := up.origin + v * a * c + pole * a * sqrt(maxf(0.0, 1.0 - c * c))
	var hand := up.origin + v * r
	up.basis = Basis(Quaternion((lo.origin - up.origin).normalized(), (elbow - up.origin).normalized())) * up.basis
	sk.set_bone_global_pose(iu, up)
	lo = sk.get_bone_global_pose(il)
	ha = sk.get_bone_global_pose(ih)
	lo.basis = Basis(Quaternion((ha.origin - lo.origin).normalized(), (hand - lo.origin).normalized())) * lo.basis
	sk.set_bone_global_pose(il, lo)
