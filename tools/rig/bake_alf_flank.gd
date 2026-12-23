extends SceneTree
## Exact matching by quantized original position and original dense weights.
## In isolated imported project, put prior alf.glb at res://original/alf.glb,
## updated alf.glb at assets/models/folk/alf.glb, prior alf_noguitar.res in animations.
## Produces animations/alf_noguitar_candidate.res; verify source/model hashes first.
func _initialize()->void:run.call_deferred()
func body(p:Node3D)->MeshInstance3D:return p.find_children("*","MeshInstance3D",true,false)[0]
func key(v:Vector3)->Vector3i:return Vector3i(roundi(v.x*100000.),roundi(v.y*100000.),roundi(v.z*100000.))
func dense(a:Array,i:int)->PackedFloat32Array:
	var r:=PackedFloat32Array();r.resize(22)
	for k in 4:r[a[Mesh.ARRAY_BONES][i*4+k]]+=a[Mesh.ARRAY_WEIGHTS][i*4+k]
	return r
func err(a:PackedFloat32Array,b:PackedFloat32Array)->float:
	var d:=0.
	for k in a.size():d=maxf(d,absf(a[k]-b[k]))
	return d
func run()->void:
	var a:Node3D=(load("res://original/alf.glb") as PackedScene).instantiate()
	var b:Node3D=(load("res://assets/models/folk/alf.glb") as PackedScene).instantiate()
	var old:=body(a);var fixed:=body(b)
	if old.skin.get_bind_count()!=22 or fixed.skin.get_bind_count()!=22:quit(1);return
	var src:=fixed.mesh.surface_get_arrays(0);var original:=old.mesh.surface_get_arrays(0);var clean:=load("res://animations/alf_noguitar.res") as ArrayMesh
	var data:=clean.surface_get_arrays(0);var by_pos:Dictionary={};var changed:=0
	for i in original[Mesh.ARRAY_VERTEX].size():
		var tag:=key(original[Mesh.ARRAY_VERTEX][i]);var row:Array=by_pos.get(tag,[]);row.append(i);by_pos[tag]=row
	var next_by_pos:Dictionary={}
	for i in src[Mesh.ARRAY_VERTEX].size():
		var tag:=key(src[Mesh.ARRAY_VERTEX][i]);var row:Array=next_by_pos.get(tag,[]);row.append(i);next_by_pos[tag]=row
	var edits:=0;var amb:=0;var unmatched:=0
	for i in data[Mesh.ARRAY_VERTEX].size():
		var tag:=key(data[Mesh.ARRAY_VERTEX][i])
		if not by_pos.has(tag):continue
		var d:=dense(data,i);var oi:=-1;var e:=1.
		for j:int in by_pos[tag]:
			var k:=err(d,dense(original,j))
			if k<e:e=k;oi=j
		if oi<0 or e>.0002:unmatched+=1;continue
		# Import retains ordering for identical source mesh and indices; check exact pos.
		if key(src[Mesh.ARRAY_VERTEX][oi])!=tag:amb+=1;continue
		if err(dense(src,oi),dense(original,oi))<.00001:continue
		for k in 4:
			data[Mesh.ARRAY_BONES][i*4+k]=src[Mesh.ARRAY_BONES][oi*4+k]
			data[Mesh.ARRAY_WEIGHTS][i*4+k]=src[Mesh.ARRAY_WEIGHTS][oi*4+k]
		edits+=1
	for i in src[Mesh.ARRAY_VERTEX].size():
		if key(src[Mesh.ARRAY_VERTEX][i])!=key(original[Mesh.ARRAY_VERTEX][i]):amb+=1;continue
		if err(dense(src,i),dense(original,i))>.00001:changed+=1
	print("ALF MATCH source ",changed," body ",edits," ambiguous ",amb," unmatched ",unmatched)
	if amb>0 or edits<400:quit(1);return
	var tmp:=ArrayMesh.new();tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var packed:Array=clean.get("_surfaces");var next:Dictionary=tmp.get("_surfaces")[0]
	packed[0]["skin_data"]=next["skin_data"];packed[0]["bone_aabbs"]=next["bone_aabbs"]
	var repaired:=ArrayMesh.new();repaired.set("_surfaces",packed);repaired.surface_set_material(0,clean.surface_get_material(0))
	var result:=ResourceSaver.save(repaired,"res://animations/alf_noguitar_candidate.res",ResourceSaver.FLAG_COMPRESS)
	print("ALF CLEAN bake ",result);a.free();b.free();quit(result)
