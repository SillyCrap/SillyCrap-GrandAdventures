extends SceneTree
## Compare exact baseline fixtures plus the new three independently animated
## banks. Baseline script supplied from named main SHA in docs, never staged.
var count:=0
var failed:=false
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	count+=1
	if not ok:failed=true
	print("BANK ","PASS " if ok else "FAIL ",label)
func art_rows(node:Node3D)->Array:
	var result:Array=[]
	for mi:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for surf in mi.mesh.get_surface_count():
			var a=mi.mesh.surface_get_arrays(surf)
			var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var uvs:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
			var mat=mi.mesh.surface_get_material(surf)
			var identity:String=mat.get_class()
			if mat is StandardMaterial3D:identity+=":%s:%s:%s"%[mat.albedo_color,mat.roughness,mat.metallic]
			var rows:=[]
			for v in range(indices.size() if not indices.is_empty() else vertices.size()):
				var i:int=indices[v] if not indices.is_empty() else v
				rows.append([node.to_local(mi.to_global(vertices[i])),mi.global_transform.basis*normals[i],uvs[i]])
				if rows.size()==3:
					result.append({"material":identity,"vertices":rows.duplicate(true)});rows.clear()
	return result

func compare(a:Array,b:Array)->bool:
	if a.size()!=b.size():return false
	var used:Dictionary={}
	var max_pos:=0.0;var max_normal:=0.0;var max_uv:=0.0
	for t in a:
		var found:=-1
		for k in b.size():
			if used.has(k) or t.material!=b[k].material:continue
			var pos:=0.0;var normal:=0.0;var uv:=0.0
			for i in 3:
				pos=maxf(pos,t.vertices[i][0].distance_to(b[k].vertices[i][0]))
				normal=maxf(normal,t.vertices[i][1].distance_to(b[k].vertices[i][1]))
				uv=maxf(uv,t.vertices[i][2].distance_to(b[k].vertices[i][2]))
			if pos<=.00001 and normal<=.00001 and uv<=.00001:
				found=k;max_pos=maxf(max_pos,pos);max_normal=maxf(max_normal,normal);max_uv=maxf(max_uv,uv);break
		if found<0:
			print("FIRST UNMATCHED ",t);return false
		used[found]=true
	print("BANK MATCH max position=",max_pos," normal=",max_normal," UV=",max_uv)
	return true
func run()->void:
	var old=load("res://tests/granny_chime_baseline_fixture.gd").new()
	var new=load("res://scripts/trail_markets.gd").new()
	for lane in [old,new]:
		root.add_child(lane)
		lane._porch("Fixture",Vector3(-4.85,2.4,-34.4),PI*.5,"red")
		lane._wool_shop()
	var a:=art_rows(old.chimes)
	var b:=art_rows(new.chimes)
	print("BANK TRIANGLES old=",a.size()," new=",b.size())
	check(compare(a,b),"original triangle location, normals, UV and material signatures within 10 microns")
	check(new.find_children("*","CollisionShape3D",true,false).size()==old.find_children("*","CollisionShape3D",true,false).size(),"unchanged porch collision node count and original sensor")
	check(new.chime_banks.size()==3 and new.ring_job_bank(2),"native north bank tween")
	for i in 8:await process_frame
	check(new.chime_banks[2].rotation.x>.01 and absf(new.chime_banks[1].rotation.x)<.0001 and absf(new.chime_banks[0].rotation.x)<.0001,"north bank moves independently")
	for i in 80:await process_frame
	check(absf(new.chime_banks[2].rotation.x)<.0001 and new.bank_rings==[0,0,1],"north bank returns to original pose")
	print("BANK RESULT ",count," failures=",failed)
	quit(1 if failed else 0)
