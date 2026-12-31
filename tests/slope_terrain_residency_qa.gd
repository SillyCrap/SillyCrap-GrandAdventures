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
	await _eviction_proof(provider,reference,plan,probes,cmp)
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

func _seat_cluster(reader,ordinal:int)->Array:
	var points:Array=[]
	var pair:Array=reader.load_mesh(ordinal)
	var faces:PackedVector3Array=COLLISION.extract(pair[0])
	var box:AABB=reader.manifest().mesh_rows[ordinal].bounds
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		if absf((b-a).cross(c-a).normalized().y)<.85:continue
		var p:Vector3=(a+b+c)/3.
		if p.x<box.position.x+1.2 or p.x>box.end.x-1.2 or p.z<box.position.z+1.2 or p.z>box.end.z-1.2:continue
		var owners:PackedInt32Array=reader.nearby(p,0.)
		if owners.size()!=1 or owners[0]!=ordinal:continue
		if points.any(func(at):return at.distance_to(p)<1.6):continue
		points.append(p+Vector3.UP*.3)
		if points.size()==5:break
	return points

func _walker(at:Vector3)->CharacterBody3D:
	var body:=CharacterBody3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.24;capsule.height=.9
	var shape:=CollisionShape3D.new()
	shape.shape=capsule;shape.position.y=.45
	body.add_child(shape);root.add_child(body)
	body.global_position=at+Vector3.UP*.3
	return body

func _eviction_proof(provider,reference,plan:Dictionary,probes:Array,cmp)->void:
	var target:Dictionary=probes[6]
	var target_key:String=String(plan.generation)+":"+String(plan.mesh_rows[target.ordinal].key)
	var cluster:=_seat_cluster(reference,probes[0].ordinal)
	check(cluster.size()==5,"five independent real nearby ground positions for return")
	if cluster.size()!=5:return
	var seats:Array=[]
	for i in 5:seats.append({"slot":i+1,"at":cluster[i],"requires_here":true})
	var keep:float=maxf(provider._side*3.,48.)
	check(not provider.interested(cluster[0],keep+5.).has(target_key),"target genuinely outside retention radius")
	if provider.interested(cluster[0],keep+5.).has(target_key):return
	var old_row:Dictionary=provider._entries[target_key]
	var old_body:WeakRef=weakref(old_row.body)
	var old_near:WeakRef=weakref(old_row.node.get_node("Near").mesh)
	var original_rid:RID=old_row.body.get_rid()
	var invalid:Array=seats.duplicate()
	invalid.pop_back()
	check(not provider.reconcile_residency(invalid,[],[],keep,1).ok and provider.terrain_ready("seat:5"),"missing seat snapshot cannot retire any original lease")
	check(not provider.reconcile_residency(seats,[Vector3.INF],[],keep,1).ok,"bad support point fails closed")
	var unproved_departure:Array=seats.duplicate(true)
	unproved_departure[4].requires_here=false
	check(not provider.reconcile_residency(unproved_departure,[],[],keep,1).ok,"terrain-only adapter refuses unproved inter-owner seat departure")
	check(not provider.release_terrain("seat:5") and not provider.reserve_terrain("seat:5",target.at),"destination API cannot erase or replace numbered seat pin")
	check(provider.release_terrain("remote:arrival"),"explicit remote reservation release")
	var before:int=provider.decode_stats().evictions
	var result:Dictionary=provider.reconcile_residency(seats,[],[target.at],keep,1)
	check(result.ok and result.evicted<=1 and provider.state(target_key)==CELL.CellState.READY,"camera interest retains original near collision/visual")
	for i in 5:check(provider.terrain_ready("seat:%d"%(i+1)),"updated real numbered seat retains actual support "+str(i+1))
	result=provider.reconcile_residency(seats,[target.at],[],keep,2)
	check(result.ok and result.evicted<=2 and provider.state(target_key)==CELL.CellState.READY,"support/transport pin radius retains exact cold candidate")
	var actor:=_walker(target.at)
	for i in 90:
		await physics_frame
		actor.velocity=Vector3(0,-3.,0);actor.move_and_slide()
	check(actor.is_on_floor(),"actual character body is physically standing on target cell")
	for i in 8:
		result=provider.reconcile_residency(seats,[],[],keep,2)
		check(result.ok and result.evicted<=2,"bounded retire budget with occupied terrain "+str(i))
	check(provider.state(target_key)==CELL.CellState.READY and is_instance_valid(old_body.get_ref()),"unlisted live character overlap independently prevents terrain eviction")
	actor.queue_free()
	for i in 3:await physics_frame
	for i in 8:
		result=provider.reconcile_residency(seats,[],[],keep,2)
		if provider.state(target_key)==CELL.CellState.MISSING:break
		await physics_frame
	for i in 3:await physics_frame
	check(provider.state(target_key)==CELL.CellState.MISSING and provider._far.has(target_key) and provider._entries[target_key].pair.is_empty(), "distant released terrain becomes metadata plus exact plain proxy")
	check(not is_instance_valid(old_body.get_ref()) and not is_instance_valid(old_near.get_ref()), "old near mesh and collider actually released")
	check(not provider.can_arrive(target.at), "evicted physical owner no longer permits arrival")
	var pair:Array=reference.load_mesh(target.ordinal)
	check(cmp.exact_mesh(provider._far[target_key].mesh,pair[1]), "eviction preserves original plain skyline exactly")
	var before_return:Dictionary=provider.decode_stats()
	check(provider.reserve_terrain("continue:seat3",target.at) and not provider.terrain_ready("continue:seat3"), "cold saved/teleport destination must reserve before return")
	check(provider.publish_terrain("continue:seat3",1) and not provider.terrain_ready("continue:seat3"), "rehydration awaits actual two-frame floor registration")
	var changed:Array=seats.duplicate(true)
	changed[2].at=target.at
	check(not provider.reconcile_residency(changed,[],[],keep,1).ok, "seat cannot switch onto uncertified rehydrating cell")
	for i in 3:await physics_frame
	check(provider.certify(target_key,[target.ray]) and provider.terrain_ready("continue:seat3"), "rehydrated original native collider passes real ray certification")
	var restored:Dictionary=provider._entries[target_key]
	check(restored.body.get_rid()!=original_rid and cmp.exact_mesh(restored.node.get_node("Near").mesh,pair[0]) and restored.body.get_child(0).shape.get_faces()==COLLISION.extract(pair[0]), "new physical body owns exact original near mesh and collision faces")
	var after:Dictionary=provider.decode_stats()
	check(after.split.mesh_files==before_return.split.mesh_files+1 and after.rehydrations==before_return.rehydrations+1 and not provider._far.has(target_key), "one exact near decode and original skyline proxy retired on return")
	result=provider.reconcile_residency(changed,[],[],keep,2)
	check(result.ok and provider.terrain_ready("seat:3") and provider.release_terrain("continue:seat3"), "actual numbered seat may adopt re-certified return and release transient reservation")
	print("SLOPE RESIDENCY stats ",after," retired since test ",after.evictions-before)
	await _route_seam(provider,reference,plan)

func _route_seam(provider,reference,plan:Dictionary)->void:
	# Original authored road scalar is used only to identify a real route
	# crossing an original grid seam. Walkable ground is certified by actual
	# native collider rays; no estimated/synthetic collision is substituted.
	var land=provider.header_land()
	var g=land.g
	var picked:Array=[]
	var keys:Dictionary={}
	var rejected:Dictionary={}
	# Lower bare slopes keep no road lines in their header; real roads
	# are authored in external gameplay sources. Use those exact arrays
	# and their original x/z/y versus x/y/z conventions.
	var paths:Array=[]
	for record in land.roads:
		var line=record.get("line")
		if line==null:continue
		var points:Array=[]
		for i in line.at.size():points.append(Vector3(line.at[i].x,line.y[i],line.at[i].y))
		paths.append(points)
	var high=load("res://scripts/high_mountain.gd")
	var valley=load("res://scripts/valley.gd")
	var hollow=load("res://scripts/world/old_hollow.gd")
	for external in [high.TRAIL,valley.public_trail()]:
		var points:Array=[]
		for at in external:points.append(Vector3(at.x,at.z,at.y))
		paths.append(points)
	paths.append(hollow.PATH)
	print("ROAD SOURCE actual external/retained paths ",paths.size()," step ",g.step)
	for path in paths:
		if not picked.is_empty():break
		var samples:Array[Vector3]=[]
		for i in range(path.size()-1):
			var a:Vector3=path[i];var b:Vector3=path[i+1]
			var steps:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()))
			for j in steps:samples.append(a.lerp(b,float(j)/float(steps)))
		if not path.is_empty():samples.append(path[-1])
		for i in range(3,samples.size()-3):
			var candidate:Array=[]
			var candidate_keys:Dictionary={}
			var good:=true
			for offset in range(-2,3):
				var p:Vector3=samples[i+offset]
				if not g.box().has_point(Vector2(p.x,p.z)):good=false;break
				var at:=Vector3(p.x,g.height(p.x,p.z),p.z)
				if absf(at.y-p.y)>2.0:good=false;break
				if not candidate.is_empty() and absf(at.y-candidate[-1].y)>at.distance_to(candidate[-1])*.5:good=false;break
				var ids:PackedStringArray=provider.interested(at,0.)
				if ids.is_empty():good=false;break
				for key in ids:candidate_keys[key]=true
				candidate.append(at)
			if not good or candidate_keys.size()<2:continue
			var certified:Dictionary={}
			for key in candidate_keys:
				var probe:=_probe(reference,provider._entries[key].ordinal)
				if probe.is_empty():good=false;break
				certified[key]=probe
			if good:
				# The external authored trail may cross an independent bridge,
				# hole, town owner or steep cut. Require original native
				# collision triangles under every point, not just an AABB.
				var faces:Dictionary={}
				for key in certified:
					var pair:Array=reference.load_mesh(provider._entries[key].ordinal)
					if pair.size()!=2:good=false;break
					faces[key]=COLLISION.extract(pair[0])
				if good:
					for at in candidate:
						var supported:=false
						for key in provider.interested(at,0.):
							if faces.has(key) and _mesh_floor(at,faces[key]):supported=true;break
						if not supported:
							if rejected.is_empty():rejected={"at":at,"candidate_keys":provider.interested(at,0.)}
							good=false;break
				if good:picked=candidate;keys=certified;break
	if picked.size()!=5 and String(plan.generation).begins_with("lower_slopes:"):
		# Known honest lower-provider boundary: external authored route
		# projects across this AABB but no original native lower triangle
		# supports the necessary point. A combined independent owner must
		# supply it; no route or combined arrival is certified here.
		check(not rejected.is_empty() and not provider.get_meta("authoritative_combined_arrival"),"lower authored seam refuses missing actual terrain support")
		print("LOWER ROUTE REFUSAL ",rejected)
		return
	check(picked.size()==5,"actual authored-road points cross native cell seam")
	if picked.size()!=5:return
	for i in picked.size():
		check(provider.reserve_terrain("route:%d"%i,picked[i]),"reserve actual route point "+str(i))
		check(provider.publish_terrain("route:%d"%i,2) and provider.publish_terrain("route:%d"%i,2),"publish bounded route cells "+str(i))
	for i in 3:await physics_frame
	for key in keys:
		if provider.state(key)==CELL.CellState.READY:continue
		check(provider.certify(key,[keys[key].ray]),"actual terrain cell certified for route "+key)
	var ground_points:Array[Vector3]=[]
	for at in picked:
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.,at-Vector3.UP*3.)
		var hit:Dictionary=provider.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty() and provider.is_ancestor_of(hit.get("collider")) and provider.can_arrive(at),"actual road seam owns ready native floor")
		if hit.is_empty():return
		ground_points.append(hit.position)
	var walker:=_walker(ground_points[0]+Vector3.UP*.1)
	for i in 90:
		await physics_frame
		walker.velocity=Vector3(0,-3.,0);walker.move_and_slide()
	var start:Vector3=walker.global_position
	var waypoint:=1
	var dest:Vector3=ground_points[waypoint]
	var grounded:=0
	for i in 300:
		await physics_frame
		var delta:=Vector3(dest.x-walker.global_position.x,0.,dest.z-walker.global_position.z)
		if delta.length()<.35:
			waypoint+=1
			if waypoint>=ground_points.size():break
			dest=ground_points[waypoint];continue
		walker.velocity=delta.normalized()*2.+Vector3.DOWN*2.
		walker.move_and_slide()
		if walker.is_on_floor():grounded+=1
	dest=ground_points[-1]
	var distance:=Vector2(walker.global_position.x-dest.x,walker.global_position.z-dest.z).length()
	print("ROUTE WALK distance remaining ",distance," grounded frames ",grounded," traveled ",walker.global_position.distance_to(start))
	check(grounded>10 and distance<.6 and walker.global_position.is_finite(),"native character traverses authored-road seam without falling")
	walker.queue_free()
	for i in 3:await physics_frame
func _mesh_floor(at:Vector3,faces:PackedVector3Array)->bool:
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		if at.x<minf(a.x,minf(b.x,c.x)) or at.x>maxf(a.x,maxf(b.x,c.x)) or at.z<minf(a.z,minf(b.z,c.z)) or at.z>maxf(a.z,maxf(b.z,c.z)):continue
		if absf((b-a).cross(c-a).normalized().y)<.65:continue
		var hit=Geometry3D.segment_intersects_triangle(at+Vector3.UP*2.8,at-Vector3.UP*2.8,a,b,c)
		if hit is Vector3:return true
	return false