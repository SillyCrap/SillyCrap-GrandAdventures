extends SceneTree
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
	else: print("PASS ",label)
func memory()->int:return int(Performance.get_monitor(Performance.MEMORY_STATIC))
func restore_duration(bake)->int:
	var t:=Time.get_ticks_usec();var rows:Dictionary=bake.strewn;return Time.get_ticks_usec()-t
func digest(v:Variant)->String:return var_to_bytes(v).hex_encode().sha256_text()
func mesh_digest(bake)->String:
	var signatures:Array=[]
	for pair in bake.cells:
		for mesh:Mesh in pair:signatures.append(digest(mesh.surface_get_arrays(0)))
	return digest(signatures)
func prior_high_signature(path:String,rock)->Array:
	var original=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	original.ours();original.press(rock.bee_lantis());load("res://scripts/world/bee_bowl.gd").trees(original)
	return [source_digest(original),digest(original.h),mesh_digest(original)]
func source_digest(bake)->String:
	# Compare one kind at a time; don't retain uncompressed dictionaries.
	var m:Dictionary={}
	for kind in bake.strewn:m[kind]=digest(bake.strewn[kind])
	return digest(m)
func scene_digest(scene:Node3D)->Dictionary:
	var thing=scene.get_node("Things");var records: Array=[]
	for t in thing.list:records.append([t[0].name,t[3],t[4],t[5],t[6],t[7],t[8],t[1].instance_count,t[2].instance_count if is_instance_valid(t[2]) else -1])
	var shapes: Array=[]
	for i in PhysicsServer3D.body_get_shape_count(thing.get_rid()):
		var a:=PhysicsServer3D.body_get_shape(thing.get_rid(),i)
		shapes.append([PhysicsServer3D.shape_get_type(a),PhysicsServer3D.body_get_shape_transform(thing.get_rid(),i),thing._by_shape[i]])
	var lods:Array=[]
	for node in scene.get_children():
		if node is GeometryInstance3D:
			var mesh:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D else null
			if mesh!=null:lods.append([node.get_meta("kind",node.get_class()),node.visibility_range_begin,node.visibility_range_end,node.custom_aabb,node.cast_shadow,mesh.get_aabb(),node.multimesh.instance_count if node is MultiMeshInstance3D else -1])
	return {"records":digest(records),"shapes":digest(shapes),"lods":digest(lods),"counts":[records.size(),shapes.size(),lods.size()],"treads":[scene.get_meta("weaver_summit_treads_exact",false),scene.get_meta("dragon_highlake_tread_exact",false)]}
func _run()->void:
	var args:=OS.get_cmdline_user_args();var high:= "high" in args
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var path:="res://assets/land/high_mountain.res" if high else "res://assets/land/lower_slopes.res"
	var rock=load("res://scripts/world/mountain_rock.gd")
	var prior:Array=prior_high_signature(path,rock) if high else []
	var bake=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if high:rock.prepare_ordinary(bake)
	else:bake.ours()
	var original:=source_digest(bake);if high:check([original,digest(bake.h),mesh_digest(bake)]==prior,"first high prep exact prior scatter, heights and every actual near/plain mesh array")
	var file_sha:=FileAccess.get_sha256(path)
	var start:=Time.get_ticks_msec();var scene:Node3D=bake.build();print("built ",Time.get_ticks_msec()-start," ms; genuine build static=",memory()," peak=",int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)))
	var body=scene.get_node("Ground");var things=scene.get_node("Things");var count:int=things.list.size()
	if "immediate" in args:
		# No scene digest or extra QA allocations before the production-style
		# compaction guard. This is the exact first post-build decision.
		var before_build:=memory();var peak_build:=int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))
		check(bake.compact_published_scatter(scene,true),"immediate true post-build headroom adopts")
		var after_build:=memory();var stats_build:Dictionary=bake.compact_scatter_stats();var new_peak:=int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))
		check(after_build<before_build and new_peak<=peak_build,"immediate retained reduction without a new prior traced peak")
		print("IMMEDIATE high=",high," before=",before_build," after=",after_build," delta=",before_build-after_build," prior_peak=",peak_build," after_peak=",new_peak," ",stats_build)
		print("IMMEDIATE RESTORE us=",restore_duration(bake));check(source_digest(bake)==original,"immediate pack restores exact original source")
		scene.free();print("IMMEDIATE RETENTION ",checks-fails,"/",checks);quit(fails);return
	check(not bake.compact_scatter_stats().compacted,"ordinary source inspection remains on")
	if high:print("BASE TREADS ",scene.get_meta("weaver_summit_treads_exact",false)," / ",scene.get_meta("dragon_highlake_tread_exact",false))
	var scene_before:=scene_digest(scene);var before:=memory();var peak_before:=int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX));check(bake.compact_published_scatter(scene,true),"ordinary fully published scene compacts explicitly")
	var after:=memory();var stats:Dictionary=bake.compact_scatter_stats();print("RETENTION high=",high," before=",before," after=",after," bytes_saved=",before-after," instances=",count," shapes=",things._next_shape_index," stats=",stats," prior_process_peak=",peak_before," after_process_peak=",int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)))
	check(stats.compacted and stats.packed_bytes<stats.raw_bytes and after<before,"retained CPU payload and static memory lower")
	check(scene_digest(scene)==scene_before and bake.compact_scatter_stats().compacted,"live scene/LOD/physics unchanged without source decode")
	print("RESTORE us=",restore_duration(bake));check(source_digest(bake)==original,"transparent exact restoration of source rows")
	check(not bake.compact_scatter_stats().compacted,"source access transparently restores")
	check(bake.compact_published_scatter(scene,true),"recompact after source inspection")
	# Attach all ground and original Things; sample five real far apart cells.
	root.add_child(scene)
	await physics_frame;await physics_frame
	var rays:=0
	for i in 5:
		var mesh:Mesh=bake.cells[i*(bake.cells.size()-1)/4][0]
		var arr:Array=mesh.surface_get_arrays(0);var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var p:Vector3=(v[idx[0]]+v[idx[1]]+v[idx[2]])/3.0
		var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.0,p-Vector3.UP*2.0);query.exclude=[things.get_rid()]
		var hit:=scene.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider==body:rays+=1
	check(rays==5,"five separate actual native ground support probes")
	root.remove_child(scene);scene.free();await process_frame
	if high:rock.prepare_ordinary(bake)
	else:bake.ours()
	check(source_digest(bake)==original,"repeat world uses exact original scatter (including one Bowl append)")
	check(FileAccess.get_sha256(path)==file_sha,"authored source file unchanged")
	var next:Node3D=bake.build();var repeat:=scene_digest(next);print("BEFORE ",scene_before," AFTER ",repeat);check(repeat==scene_before,"repeat world exact scene/LOD/physics records")
	next.free()
	if high:
		var base:Dictionary={};var lengths:Dictionary=bake.get_meta("ordinary_bowl_base_rows")
		for kind in lengths:base[kind]=bake.strewn[kind].slice(0,lengths[kind])
		var prep=load("res://scripts/land/high_prepared_generation.gd");var candidate=load("res://scripts/world/high_stream_candidate.gd")
		var lite_append:Dictionary=prep.appended(base,bake.strewn)
		check(lite_append.ok and lite_append.digest==candidate.expected_bowl_digest(true),"one exact original lite Bowl append")
		fine.lite=false;rock.prepare_ordinary(bake)
		var full_append:Dictionary=prep.appended(base,bake.strewn)
		check(full_append.ok and full_append.digest==candidate.expected_bowl_digest(false),"quality-change repeat replaces rather than duplicates original 818 full Bowl append")
	print("SLOPE RETENTION ",checks-fails,"/",checks);quit(fails)
