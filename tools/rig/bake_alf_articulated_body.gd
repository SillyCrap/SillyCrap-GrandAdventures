extends SceneTree
## Rebind the existing guitar-free body to the exact newly articulated source.
## All geometry/UV/index/material and packed normals are untouched.
## Run with both the original and repaired GLBs imported in an isolated project.
func _initialize()->void: run.call_deferred()
func key(v:Vector3)->Vector3i:return Vector3i(roundi(v.x*100000.),roundi(v.y*100000.),roundi(v.z*100000.))
func body(p:Node3D)->MeshInstance3D:return p.find_children("*","MeshInstance3D",true,false)[0]
func run()->void:
	var old_path:=OS.get_environment("ALF_ORIGINAL")
	if old_path.is_empty():old_path="res://original/alf.glb"
	var a:Node3D=(load(old_path) as PackedScene).instantiate()
	var b:Node3D=(load("res://assets/models/folk/alf.glb") as PackedScene).instantiate()
	var old:=body(a);var fixed:=body(b)
	for k in old.skin.get_bind_count():
		if old.skin.get_bind_name(k)!=fixed.skin.get_bind_name(k):printerr("ALF CLEAN: bind order mismatch ",k);quit(1);return
	var src:=fixed.mesh.surface_get_arrays(0);var original:=old.mesh.surface_get_arrays(0);var clean:=load("res://animations/alf_noguitar.res") as ArrayMesh
	var data:=clean.surface_get_arrays(0)
	var old_by_pos:Dictionary={}
	for i in original[Mesh.ARRAY_VERTEX].size():
		var tag:=key(original[Mesh.ARRAY_VERTEX][i]);var row:Array=old_by_pos.get(tag,[])
		row.append(i);old_by_pos[tag]=row
	var changes:Dictionary={}
	for i in src[Mesh.ARRAY_VERTEX].size():
		var new_child:=false
		for k in 4:
			if src[Mesh.ARRAY_BONES][i*4+k]>=old.skin.get_bind_count() and src[Mesh.ARRAY_WEIGHTS][i*4+k]>.0001:new_child=true
		if not new_child:continue
		var tag:=key(src[Mesh.ARRAY_VERTEX][i])
		if not old_by_pos.has(tag):continue
		var bones:PackedInt32Array=PackedInt32Array();var weights:PackedFloat32Array=PackedFloat32Array()
		for k in 4:
			bones.append(src[Mesh.ARRAY_BONES][i*4+k]);weights.append(src[Mesh.ARRAY_WEIGHTS][i*4+k])
		changes[tag]=[bones,weights]
	var edits:=0;var counts:Dictionary={}
	for i in data[Mesh.ARRAY_VERTEX].size():
		var tag:=key(data[Mesh.ARRAY_VERTEX][i])
		if not changes.has(tag):continue
		var row:Array=changes[tag]
		for k in 4:
			data[Mesh.ARRAY_BONES][i*4+k]=row[0][k]
			data[Mesh.ARRAY_WEIGHTS][i*4+k]=row[1][k]
			if row[0][k]>=old.skin.get_bind_count() and row[1][k]>.04:
				var id:=String(fixed.skin.get_bind_name(row[0][k]));counts[id]=int(counts.get(id,0))+1
		edits+=1
	for name_ in ["frontfetlock.L","frontfetlock.R","backfetlock.L","backfetlock.R","alf_ear.L","alf_ear.R","alf_jaw","alf_tail_tuft"]:
		if int(counts.get(name_,0))<20:printerr("ALF CLEAN: missing ",name_," ",counts);quit(1);return
	if edits<650:printerr("ALF CLEAN: insufficient matching edits ",edits);quit(1);return
	var tmp:=ArrayMesh.new();tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var packed:Array=clean.get("_surfaces");var next:Dictionary=tmp.get("_surfaces")[0]
	packed[0]["skin_data"]=next["skin_data"];packed[0]["bone_aabbs"]=next["bone_aabbs"]
	var repaired:=ArrayMesh.new();repaired.set("_surfaces",packed);repaired.surface_set_material(0,clean.surface_get_material(0))
	var path:=OS.get_environment("ALF_ARTICULATED_OUT")
	if path.is_empty():printerr("ALF_ARTICULATED_OUT required");quit(1);return
	var result:=ResourceSaver.save(repaired,path,ResourceSaver.FLAG_COMPRESS)
	print("ALF GUITAR CLEAN: ",edits," matched source weights; old bind names unchanged; ",counts,"; save=",result)
	a.free();b.free();quit(result)
