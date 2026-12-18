extends SceneTree
func aabb_of(n: Node) -> AABB:
	var out := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		if first: out = a; first = false
		else: out = out.merge(a)
	return out
func _initialize() -> void:
	await process_frame
	for p in ["res://assets/sculta/barn.glb","res://assets/sculta/stall.glb","res://assets/sculta/fence.glb","res://assets/sculta/bill.glb","res://assets/sculta/pad.glb","res://assets/sculta/sign.glb","res://assets/kaykit/restaurant/crate_tomatoes.gltf","res://assets/kaykit/restaurant/food_burger.gltf","res://assets/kaykit/restaurant/fridge_A.gltf","res://assets/kaykit/characters/Rogue_Hooded.glb","res://assets/kaykit/hexagon/building_windmill_red.gltf"]:
		var s: PackedScene = load(p)
		if s == null: print("FAIL ", p); continue
		var n := s.instantiate(); root.add_child(n)
		print(p.get_file(), " ", aabb_of(n))
		if p.ends_with("Rogue_Hooded.glb"):
			var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
			print(" anims: ", ap.get_animation_list().slice(0, 80))
			var names := []
			for c in n.find_children("*", "MeshInstance3D", true, false): names.append(c.name)
			print(" meshes: ", names)
		n.queue_free()
	quit(0)
