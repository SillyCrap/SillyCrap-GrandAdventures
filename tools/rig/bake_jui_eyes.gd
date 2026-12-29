extends SceneTree
## godot --headless -s tools/rig/bake_jui_eyes.gd -- --write
## Cut a translucent blush from the actual curved eye surfaces. Preserve
## each vertex's weights so the red follows gaze and bending stalks.
const Acting := preload("res://scripts/visual/jui_acting.gd")
const OUT := "res://assets/models/folk/coat/jui_eyes.res"

func _initialize():
	run.call_deferred()

func patch(mi: MeshInstance3D, at: Vector3, radius: float) -> ArrayMesh:
	var a := mi.mesh.surface_get_arrays(0)
	var points: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array=a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var stride := bones.size()/points.size()
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	var skin := PackedInt32Array()
	var influence := PackedFloat32Array()
	var mask := PackedFloat32Array()
	var remap := {}
	# Keep the pupil and center bright. Fade both the inner and outer edge.
	for v in points:
		var r := v.distance_to(at)/radius
		mask.append((.16+.76*smoothstep(.16,.61,r))*(1.-smoothstep(.80,1.23,r)))
	for j in range(0,indices.size(),3):
		if maxf(mask[indices[j]],maxf(mask[indices[j+1]],mask[indices[j+2]]))<.015:continue
		for c in 3:
			var i := indices[j+c]
			if not remap.has(i):
				remap[i]=verts.size()
				verts.append(points[i]+normals[i]*.0018)
				colors.append(Color(1.,.085,.142,mask[i]))
				for k in stride:
					skin.append(bones[i*stride+k])
					influence.append(weights[i*stride+k])
			ids.append(remap[i])
	if ids.is_empty():return null
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=verts
	out[Mesh.ARRAY_COLOR]=colors
	out[Mesh.ARRAY_BONES]=skin
	out[Mesh.ARRAY_WEIGHTS]=influence
	out[Mesh.ARRAY_INDEX]=ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
	mesh.set_meta("source_indices",indices.size())
	mesh.set_meta("body_name",str(mi.name))
	return mesh

func run():
	if "--write" not in OS.get_cmdline_user_args():quit(2);return
	var library := Resource.new()
	for spec in Characters.STARTERS+[Characters.SLUG]:
		var actor=load("res://scripts/pet.gd").new()
		actor.setup(spec,"p1_")
		actor.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(actor)
		var sk: Skeleton3D=actor.face_pose.get_skeleton()
		var key: String=actor.who
		var profile: Array=Acting.PROFILES[key]
		for side in 2:
			var mi: MeshInstance3D=sk.get_node("Runtime") if key=="super_slug" else sk.find_child("Meshy_AI_*",false,false)
			if key=="stiffles":mi=sk.get_node("StifflesEyeR" if side==0 else "StifflesEyeL")
			var mesh := patch(mi,profile[side+1],profile[5])
			if not mesh:
				printerr("No eye surface on ",key," ",side)
				quit(1)
				return
			print(key," ",side," vertices ",mesh.surface_get_array_len(0)," ",mesh.get_aabb())
			library.set_meta(key+str(side),mesh)
		actor.queue_free()
		await process_frame
	quit(0 if ResourceSaver.save(library,OUT,ResourceSaver.FLAG_COMPRESS)==OK else 1)
