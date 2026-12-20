extends SceneTree
## Run in an isolated imported Godot project containing both exact GLBs.
## The guitar-free mesh retains its positions, normals, UVs and triangles.

func _initialize() -> void:
	call_deferred(&"run")

func key(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x * 100000),roundi(v.y * 100000),roundi(v.z * 100000))

func run() -> void:
	var base: Node3D = (load("res://assets/models/folk/alf_base.glb") as PackedScene).instantiate()
	var fix: Node3D = (load("res://assets/models/folk/alf.glb") as PackedScene).instantiate()
	var old := (base.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
	var changed := (fix.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
	var skin := (fix.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).skin
	var clean := load("res://animations/alf_noguitar_base.res") as ArrayMesh
	var data := clean.surface_get_arrays(0)
	var lut := {}
	for i in changed[Mesh.ARRAY_VERTEX].size():
		var v: Vector3=changed[Mesh.ARRAY_VERTEX][i]
		if v.y>.423: continue
		var j: int = i*4
		var bones: Array = []
		var w: Array = []
		var delta := 0.0
		for k in 4:
			bones.append(changed[Mesh.ARRAY_BONES][j+k])
			w.append(changed[Mesh.ARRAY_WEIGHTS][j+k])
			delta += absf(w[k] - old[Mesh.ARRAY_WEIGHTS][j+k])
			if bones[k]!=old[Mesh.ARRAY_BONES][j+k]:
				delta += maxf(w[k],old[Mesh.ARRAY_WEIGHTS][j+k])
		if delta<.0001: continue
		lut[key(v)] = [bones,w]
	var edits := 0
	var contacts := {"backlower.L":0,"backlower.R":0}
	for i in data[Mesh.ARRAY_VERTEX].size():
		var v: Vector3 = data[Mesh.ARRAY_VERTEX][i]
		var k := key(v)
		if not lut.has(k):
			continue
		var entry: Array = lut[k]
		var j: int = i*4
		for z in 4:
			data[Mesh.ARRAY_BONES][j+z] = entry[0][z]
			data[Mesh.ARRAY_WEIGHTS][j+z] = entry[1][z]
		var bone := String(skin.get_bind_name(entry[0][0]))
		if v.y<.10 and entry[1][0]>.99 and contacts.has(bone):
			contacts[bone] += 1
		edits += 1
	if edits<500 or contacts["backlower.L"]<30 or contacts["backlower.R"]<30:
		printerr("ALF BODY WEIGHT BAKE FAILED ",edits, " ",contacts)
		quit(1)
		return
	var temp := ArrayMesh.new()
	temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var base_surfaces: Array = clean.get("_surfaces")
	var skin_surface: Dictionary = temp.get("_surfaces")[0]
	# Skin is a separate buffer. Do not run the other channels back through
	# ArrayMesh packing; that would round the original octahedral normals.
	base_surfaces[0]["skin_data"] = skin_surface["skin_data"]
	base_surfaces[0]["bone_aabbs"] = skin_surface["bone_aabbs"]
	var result := ArrayMesh.new()
	result.set("_surfaces",base_surfaces)
	result.surface_set_material(0,clean.surface_get_material(0))
	var dir := OS.get_environment("ALF_BAKE_DIR")
	var path := dir.path_join("alf_noguitar.res")
	var error := ResourceSaver.save(result,path, ResourceSaver.FLAG_COMPRESS)
	print("ALF GUITAR BODY BAKE: ",edits," copied weights, core hind contacts ",contacts," material retained; ",path)
	base.free()
	fix.free()
	quit(error)
