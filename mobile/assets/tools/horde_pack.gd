# Packs what horde.py wrote (/tmp/out/horde) into assets/models/horde: one mesh per kind and distance, with its
# animation in a half-float texture (a row per frame: positions above, normals below).
# godot --headless --path . --script res://assets/tools/horde_pack.gd
extends SceneTree

const SRC := "/tmp/out/horde/"
const OUT := "res://assets/models/horde/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at(SRC):
		if f.ends_with(".json"):
			_pack(f.get_basename())
		elif f.ends_with(".webp"):
			DirAccess.copy_absolute(SRC + f, ProjectSettings.globalize_path(OUT) + f)
	quit()

func _pack(name: String) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + name + ".json"))
	var v := int(info.verts)
	var n := int(info.frames)
	var b := FileAccess.get_file_as_bytes(SRC + name + ".bin")
	var size := v * n * 12
	var pos := b.slice(0, size).to_float32_array()
	var nor := b.slice(size, size * 2).to_float32_array()
	var uv := b.slice(size * 2, size * 2 + v * 8).to_float32_array()
	var idx := b.slice(size * 2 + v * 8).to_int32_array()
	var px := PackedFloat32Array()
	px.resize(v * n * 2 * 4)
	for i in v * n:
		for c in 3:
			px[i * 4 + c] = pos[i * 3 + c]
			px[(v * n + i) * 4 + c] = nor[i * 3 + c]
	var img := Image.create_from_data(v, n * 2, false, Image.FORMAT_RGBAF, px.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in v:
		pts.append(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]))
		nrm.append(Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2]))
		uvs.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
		uv2.append(Vector2(i, 0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.set_meta("vat", ImageTexture.create_from_image(img))
	m.set_meta("frames", n)
	m.set_meta("clips", info.clips)
	m.set_meta("height", info.height)
	ResourceSaver.save(m, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %d frames, %d KB" % [name, int(info.tris), n, FileAccess.get_file_as_bytes(OUT + name + ".res").size() / 1024])
