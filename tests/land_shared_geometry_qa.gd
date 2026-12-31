extends SceneTree
## Native exact geometry/source factory parity across actual rebuilt lands.
const DRESS:=preload("res://scripts/land/dress.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
var good:=0
var bad:=0
class DisposableLand extends RefCounted:
	var seed_:=0
	var order:Dictionary={}
	var place:Dictionary={}
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func mesh_stamp(mesh:Mesh)->String:
	var rows:Array=[]
	for i in mesh.get_surface_count():
		var mat:Material=mesh.surface_get_material(i)
		rows.append([mesh.surface_get_arrays(i),mesh.surface_get_primitive_type(i),mesh.surface_get_format(i),mesh.surface_get_name(i),mat.resource_path if mat else ""])
	var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(var_to_bytes(rows));return ctx.finish().hex_encode()
func source_kind(land,name:String)->Dictionary:
	for k in DRESS.chosen(land):
		if k.name==name:return k
	return {}
func _run()->void:
	await process_frame
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA" and OS.get_environment("XDG_DATA_HOME").is_empty():quit(3);return
	root.mode=Window.MODE_MINIMIZED
	root.disable_3d=true
	FINE.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var share_count:=0
	var avoided_vertex_bytes:=0
	var prior_hits:=DRESS._shared_geometry_hits
	var tests:Array=[["jade","canyon"],["bog","monk"],["city","dock"]]
	for pair in tests:
		var first=load("res://scripts/world/"+pair[0]+"_land.gd").land()
		var second=load("res://scripts/world/"+pair[1]+"_land.gd").land()
		check(first.seed_%5==second.seed_%5,"actual authored seed class "+str(pair))
		var both:=0
		for k in DRESS.chosen(first):
			var q:=source_kind(second,k.name)
			if q.is_empty() or k.name=="grass":continue
			for mode in ["make","plain","speck"]:
				if not k.has(mode) or not q.has(mode) or DRESS._geometry_key(first,k,mode)!=DRESS._geometry_key(second,q,mode) or DRESS._geometry_key(first,k,mode).is_empty():continue
				# Preserve the original source factory and all original arrays;
				# don't compare a digest generated from the shared cache itself.
				var a:=DRESS.meshes(first,k,mode!="make",mode if mode=="speck" else "")
				var b:=DRESS.meshes(second,q,mode!="make",mode if mode=="speck" else "")
				var same:=a.size()==b.size()
				for i in a.size():
					var original:Mesh=q[mode].call(i+(second.seed_%5)*10,second)
					same=same and a[i]==b[i] and mesh_stamp(original)==mesh_stamp(b[i])
					if a[i]==b[i]:
						share_count+=1
						for s in original.get_surface_count():avoided_vertex_bytes+=original.surface_get_array_len(s)*12
				check(same,"exact independent native source "+str(pair)+" "+k.name+" "+mode)
				both+=a.size()
		check(both>0,"actual authored region has reused original native catalogue "+str(pair))
	check(share_count>50 and DRESS._shared_geometry_hits>prior_hits,"native actual shared mesh resources: "+str(share_count)+" avoided vertex-only minimum bytes: "+str(avoided_vertex_bytes))
	# Actual original terrain instance publication; separate material and
	# state, even where render meshes are shared. Use the actual authored sow.
	var roots:Array=[]
	for region in ["jade","canyon"]:
		var land=load("res://scripts/world/"+region+"_land.gd").land()
		var sown:=DRESS.sow(land)
		var owner:=Node3D.new();owner.name=region;root.add_child(owner)
		var things:=DRESS.make_things(land,owner)
		var chosen_batch:Array=[]
		for k in DRESS.chosen(land):
			if not k.get("rock",false) or k.get("solid","")!="rock":continue
			for q in sown.get(k.name,[]):
				if q[2].is_empty():continue
				DRESS.put_batch(land,owner,things,k,q,DRESS.material(land,k))
				chosen_batch=q
				break
			if not chosen_batch.is_empty():break
		check(not chosen_batch.is_empty() and things.list.size()==chosen_batch[2].size(),"actual exact original source publication "+region)
		if not chosen_batch.is_empty():
			check(things.list[0][4]==chosen_batch[2][0][0] and things.list[0][5]==chosen_batch[2][0][1],"original instance transform and snow "+region)
			roots.append([owner,things])
	for i in 3:await physics_frame
	for row in roots:
		var body:StaticBody3D=row[1]
		check(PhysicsServer3D.body_get_shape_count(body.get_rid())==body.list.size() and body.list.size()>0,"actual registered original rock bodies "+str(row[0].name))
	if roots.size()==2:
		var one:MultiMesh=roots[0][1].list[0][1]
		var two:MultiMesh=roots[1][1].list[0][1]
		var untouched:=two.get_instance_transform(0)
		var own:=one.get_instance_transform(0);one.set_instance_transform(0,own.translated(Vector3.UP))
		check(one!=two and two.get_instance_transform(0)==untouched,"independent instance state between resident owners")
		one.set_instance_transform(0,own)
	var a:=DisposableLand.new();a.seed_=-4
	var b:=DisposableLand.new();b.seed_=-4
	var custom:Dictionary=DRESS.kinds["stones"].duplicate();custom.name="stones";custom.make=func(_seed,_land):return BoxMesh.new()
	check(DRESS._geometry_key(a,custom,"make").is_empty() and DRESS.meshes(a,custom)[0]!=DRESS.meshes(b,custom)[0],"custom land factory never shares")
	var grass:Dictionary=DRESS.kinds.grass.duplicate();grass.name="grass";a.place={"green":.3};b.place={"green":1.2}
	check(DRESS._geometry_key(a,grass,"make").is_empty() and DRESS.meshes(a,grass)[0]!=DRESS.meshes(b,grass)[0],"land-coloured grass retains independent original resources")
	var stone:Dictionary=DRESS.kinds["pebbles"].duplicate();stone.name="pebbles"
	var key:=DRESS._geometry_key(a,stone,"make")
	var temporary:=DRESS.meshes(a,stone)
	check(not key.is_empty() and DRESS._shared_geometry[key][0].get_ref()==temporary[0],"weak cache observes currently owned resource")
	temporary.clear();a.remove_meta("meshes")
	await process_frame
	check(DRESS._shared_geometry[key][0].get_ref()==null,"weak catalogue releases resource when last real owner leaves")
	var current_profile:=DRESS._geometry_key(b,stone,"make");FINE.lite=false
	check(current_profile!=DRESS._geometry_key(b,stone,"make"),"different graphics profiles never share")
	for q in roots:q[0].free()
	print("DRESS_SHARED_QA ",good,"/",good+bad," shared=",share_count," vertex_minimum_bytes=",avoided_vertex_bytes)
	quit(1 if bad else 0)