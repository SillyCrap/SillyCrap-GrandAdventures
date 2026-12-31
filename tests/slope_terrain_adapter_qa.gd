extends SceneTree
## Native source-only split-terrain provider proof. Never starts Main or
## accesses a real save. Actual original Skin.show, PhysicsServer registration
## and CellStream own-body terrain certification, independent of combined host.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PLAIN=preload("res://scripts/land/slope_plain_reader.gd")
const NATIVE=preload("res://tools/land/baked_cell_pack.gd")
const COLLISION=preload("res://scripts/land/collision_faces.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
	else:print("PASS ",label)
func _probe(reader,ordinal:int)->Dictionary:
	var row:Dictionary=reader.manifest().mesh_rows[ordinal]
	var pair:Array=reader.load_mesh(ordinal)
	if pair.size()!=2:return {}
	var box:AABB=row.bounds
	var faces:PackedVector3Array=COLLISION.extract(pair[0])
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		var normal:Vector3=(b-a).cross(c-a).normalized()
		if absf(normal.y)<0.82:continue
		var p:Vector3=(a+b+c)/3.0
		if p.x<box.position.x+1.2 or p.x>box.end.x-1.2 or p.z<box.position.z+1.2 or p.z>box.end.z-1.2:continue
		var owner:PackedInt32Array=reader.nearby(p,0.0)
		if owner.size()!=1 or owner[0]!=ordinal:continue
		# Authentic native triangle probe, no handed synthetic floor.
		return {"ordinal":ordinal,"at":p+Vector3.UP*0.3,"ray":[p+Vector3.UP*0.8,p-Vector3.UP*0.8]}
	return {}
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var a:=arg.split("=",true,1)
		if a.size()==2:args[a[0]]=a[1]
	var source:String=args.get("source","");var folder:String=args.get("split","");var split_sha:String=args.get("split_sha","");var plains:String=args.get("plain","");var plain_sha:String=args.get("plain_sha","")
	var adapter=load("res://scripts/land/split_terrain_candidate.gd")
	if args.get("mode","")=="disabled":
		check(adapter.open_candidate(source,folder,split_sha,plains,plain_sha)==null,"no QA flag means no split terrain provider")
		print("SPLIT TERRAIN DISABLED QA ",checks-fails,"/",checks);quit(0 if fails==0 else 1);return
	if not folder.begins_with("user://land_cell_packs/") or not plains.begins_with("user://land_cell_packs/") or not adapter.allowed():quit(2);return
	var reference:=SPLIT.new()
	if not reference.open_index(source,folder,split_sha,0):quit(1);return
	var plan:=reference.manifest()
	var probes:Array=[]
	var used:Dictionary={}
	# Spread real native sample cells over both actual slope extents.
	for target in 7:
		var start:=int(float(target)*float(plan.mesh_rows.size()-1)/6.0)
		for step in plan.mesh_rows.size():
			var ordinal:int=(start+step)%plan.mesh_rows.size()
			if used.has(ordinal):continue
			var p:=_probe(reference,ordinal)
			if p.is_empty():continue
			used[ordinal]=true;probes.append(p);break
	check(probes.size()==7,"seven distinct actual native ground-cell ray probes")
	if probes.size()!=7:quit(1);return
	var seats:Array=[]
	for i in 5:seats.append({"slot":i+1,"at":probes[i].at,"requires_here":true})
	var pins:=[{"owner":"initial:destination","at":probes[5].at}]
	check(adapter.open_candidate(source,folder,"0".repeat(64),plains,plain_sha)==null,"wrong independent split certificate rejects before construction")
	check(adapter.open_candidate(source,folder,split_sha,plains,"0".repeat(64))==null,"wrong plain skyline certificate rejects before construction")
	var called:=[0]
	var fallback:Callable=func():called[0]+=1;return Node3D.new()
	var refusal=adapter.detached_or_original(source,folder,split_sha,plains,plain_sha,[{"slot":6,"at":probes[0].at,"requires_here":true}],pins,0.0,fallback)
	check(called[0]==1 and refusal!=null and not refusal.has_meta("candidate_only") and not refusal.is_inside_tree(),"invalid seat scope chooses original fallback once, no partial publication")
	refusal.free()
	var provider=adapter.open_candidate(source,folder,split_sha,plains,plain_sha)
	if provider==null:quit(1);return
	check(provider.prepare_seats(seats,pins,0.0),"actual detached source-only provider prepares seat union and distant skyline")
	var stats:Dictionary=provider.decode_stats()
	print("SPLIT TERRAIN_INITIAL ",stats)
	check(stats.split.mesh_files==6 and stats.split.retained_meshes==0 and stats.split.scatter_files==0 and stats.plain_files==plan.mesh_rows.size()-6 and stats.plain_proxies==plan.mesh_rows.size()-6,"only six near pairs decoded; every original distant plain proxy, no eager scatter read")
	for key in provider.ids():check(provider._entries[key].pair.is_empty(),"unowned metadata retains no near pair "+key)
	check(provider.has_meta("candidate_only") and not provider.get_meta("authoritative_combined_arrival"),"test-only provider never grants combined arrival")
	for i in 5:check(not provider.terrain_ready("seat:%d"%[i+1]),"detached seat %d cannot claim terrain support"%[i+1])
	root.add_child(provider)
	for i in 3:await physics_frame
	var cmp:=NATIVE.new()
	for i in 6:
		var p:Dictionary=probes[i];var key:String=provider.ids()[0]
		var meshrow:Dictionary=plan.mesh_rows[p.ordinal]
		key=String(plan.generation)+":"+String(meshrow.key)
		var row:Dictionary=provider._entries[key]
		var pair:Array=reference.load_mesh(p.ordinal)
		check(row.node.get_node("Near").mesh is ArrayMesh and cmp.exact_mesh(row.node.get_node("Near").mesh,pair[0]) and cmp.exact_mesh(row.node.get_node("Plain").mesh,pair[1]),"actual native published near/plain pair "+str(i))
		check(row.body.get_child(0).shape.get_faces()==COLLISION.extract(pair[0]),"actual native standing collision faces "+str(i))
		check(provider.certify(key,[p.ray]),"own native collider and two-frame physical probe "+str(i))
	for i in 5:check(provider.terrain_ready("seat:%d"%[i+1]),"five exact seat terrain pins independently ready "+str(i+1))
	check(provider.terrain_ready("initial:destination"),"initial exact destination terrain pin ready")
	var target:Dictionary=probes[6];var target_key:String=String(plan.generation)+":"+String(plan.mesh_rows[target.ordinal].key)
	check(provider.reserve_terrain("remote:arrival",target.at) and not provider.terrain_ready("remote:arrival"),"remote destination can reserve but cannot arrive on plain-only visual")
	check(provider.publish_terrain("remote:arrival",1) and not provider.terrain_ready("remote:arrival"),"one-budget near cell publication still waits for actual native physics proof")
	for i in 3:await physics_frame
	check(provider.certify(target_key,[target.ray]) and provider.terrain_ready("remote:arrival"),"remote terrain pin certifies only after real shape")
	stats=provider.decode_stats()
	print("SPLIT TERRAIN_AFTER_ARRIVAL ",stats)
	check(stats.split.mesh_files==7 and stats.plain_proxies==plan.mesh_rows.size()-7,"one additional exact near decode and corresponding original proxy retired")
	var original_header:=reference.load_header()
	check(provider.header_land().g.h==original_header.h,"actual original Works height array without master decode")
	provider.free()
	# Fail closed if a required derived mesh vanishes after index open.
	var path:=folder.path_join(plan.mesh_rows[probes[0].ordinal].path);var absolute:=ProjectSettings.globalize_path(path);var backup:=absolute+".qa_saved"
	if FileAccess.file_exists(backup) or DirAccess.rename_absolute(absolute,backup)!=OK:quit(2);return
	var missing=adapter.detached_or_original(source,folder,split_sha,plains,plain_sha,seats,pins,0.0,fallback)
	var restored:=DirAccess.rename_absolute(backup,absolute)==OK
	check(restored and called[0]==2 and missing!=null and not missing.has_meta("candidate_only") and not missing.is_inside_tree(),"missing requested mesh discards the entire detached candidate and chooses untouched original provider callback")
	if is_instance_valid(missing):missing.free()
	print("SPLIT TERRAIN ADAPTER QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)
