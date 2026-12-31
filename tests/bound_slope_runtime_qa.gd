extends SceneTree
## Real original monolithic native collision survey, followed by detached
## bound BakedStreamRuntime and original scatter provider. Source-only.
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const AUTHOR=preload("res://tools/land/bound_slope_inventory.gd")
const RUNTIME=preload("res://scripts/land/bound_baked_runtime.gd")
const SURVEY=preload("res://scripts/land/baked_stream_survey.gd")
const COLLISION=preload("res://scripts/land/collision_faces.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
class FixtureScope extends Node3D:
	var level:Node3D
	var players:Array=[]
var checks:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _ray(space,at:Vector3)->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.8,at-Vector3.UP*.8,1))
func _run():
	if not RUNTIME.allowed():quit(2);return
	load("res://scripts/visual/how_fine.gd").lite=false;load("res://scripts/mats.gd").set_handheld_materials(false)
	var scope:=FixtureScope.new();root.add_child(scope);scope.level=Node3D.new();scope.add_child(scope.level)
	for owner in ["lower","high"]:
		var source:=DATA.LOWER if owner=="lower" else DATA.HIGH
		var stock:Resource=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		# Original full native author scene includes its actual Things and collision overlap.
		var ground_root:Node3D=stock.build();var ground:StaticBody3D=ground_root.get_node("Ground")
		scope.level.add_child(ground_root)
		for i in 3:await physics_frame
		var draft:=SURVEY.survey(stock,ground_root,source,{})
		check(draft.ok and draft.missing_probes.is_empty(),owner+" actual ordinary native cell survey all probes")
		if not draft.ok or not draft.missing_probes.is_empty():
			print("SURVEY MISS ",draft.get("missing_probes",[]));quit(1);return
		var safe:Array=[]
		var space=ground_root.get_world_3d().direct_space_state
		for row in draft.rows:
			for match_ in row.matches:
				var p:Vector3=match_.at
				var hit:=_ray(space,p)
				if hit.get("collider")==ground and hit.normal.y>.82 and hit.position.distance_to(p)<.1:
					safe.append(p);break
		check(safe.size()>2,owner+" original stable upwards floor probes")
		if safe.size()<3:quit(1);return
		var start:Vector3=safe[0];var cold:Vector3=start
		for p in safe:
			if p.distance_to(start)>cold.distance_to(start):cold=p
		ground_root.queue_free();stock=null
		for i in 3:await physics_frame
		var pack:=AUTHOR.collect(owner)
		var data=DATA.open_bound_data(owner,pack.record,pack.artifacts,pack.record.source_sha)
		var path:="user://scope-bound-v2-"+String(owner)+"-scatter.res"
		var active:Dictionary={"seats":[{"slot":1,"at":start,"requires_here":true}],"pins":[],"cameras":[]}
		var land=RUNTIME.create(data,draft.plan,active,path,FileAccess.get_sha256(path))
		check(is_instance_valid(land),owner+" exact data runtime detached and native scatter")
		if not is_instance_valid(land):quit(1);return
		var rt=land.get_meta("cell_stream");var scatter=rt.scatter_stream
		var metrics:Dictionary=data.metrics()
		check(metrics.split.mesh_files==rt.initial_keys().size() and metrics.plain_files==data.cell_count()-rt.initial_keys().size() and rt.initial_keys().size()<data.cell_count(),owner+" only selected near cells plus authentic skyline")
		check(scatter._rows.values().all(func(row):return row.source.is_empty()) and rt._entries.values().all(func(row):return row.pair.is_empty()) and metrics.split.retained_meshes==0 and metrics.split.retained_scatter==0,owner+" original payloads not retained by metadata rows")
		scope.level.add_child(land)
		for i in 600:
			if rt.initial_ready():break
			await physics_frame
		check(rt.initial_ready(),owner+" actual initial cell and scatter shape certification")
		space=land.get_world_3d().direct_space_state
		var hit:=_ray(space,start)
		check(not hit.is_empty() and rt.owns_ready_floor(hit.collider,hit.position),owner+" genuine initial native owner floor")
		var host=load("res://scripts/world/world_stream_host_candidate.gd").new();scope.add_child(host);host.set_physics_process(false);host.runtimes.assign([rt])
		var before:int=data.metrics().split.mesh_files
		check(not rt.can_arrive(cold) and rt.reserve_destination("actual-cold",cold),owner+" cold exact destination blocks")
		rt.request_points([cold],[])
		var cold_box:=AABB(cold+Vector3(-.5,-.4,-.5),Vector3(1.,2.,1.))
		for i in 1200:
			if rt.destination_ready("actual-cold") and host._check_box(cold_box):break
			await physics_frame
		var actual:=_ray(space,cold)
		check(rt.destination_ready("actual-cold") and host._check_box(cold_box) and not actual.is_empty() and rt.owns_ready_floor(actual.collider,actual.position),owner+" real cold destination, exact scatter sweep and own floor")
		check(data.metrics().split.mesh_files>before and data.metrics().split.mesh_files<data.cell_count() and scatter._rows.values().all(func(row):return row.source.is_empty()),owner+" bounded native cold publication without retaining original arrays")
		check(scatter.status().failed==0 and scatter._things._next_shape_index>0,owner+" real original Things collider/role publication")
		if owner=="lower":
			var independent=load("res://scripts/world/falls_land.gd").land().build()
			independent.name="FallsLand";scope.level.add_child(independent)
			for i in 3:await physics_frame
			var point:=Vector3(.540984,13.19996,-191.8361)
			var floor_hit:=_ray(space,point)
			check(not floor_hit.is_empty() and independent.is_ancestor_of(floor_hit.collider) and not rt.owns_ready_floor(floor_hit.collider,floor_hit.position) and host._floor_owner(floor_hit),"actual independent FallsLand native floor remains distinct")
			independent.queue_free()
		host.queue_free();land.queue_free()
		for i in 4:await physics_frame
	print("BOUND ACTUAL RUNTIME ",checks-bad,"/",checks)
	quit(int(bad>0))
