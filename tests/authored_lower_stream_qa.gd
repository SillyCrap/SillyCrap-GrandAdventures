extends SceneTree
## Exact original baked lower resource, actual native body and scatter. This
## does not activate production nor use a generated sidecar.
const SURVEY=preload("res://scripts/land/baked_stream_survey.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
var bad:=0
var checks:=0
var host:=Node3D.new()
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:bad+=1
	print("LOWER REAL ", "PASS " if ok else "FAIL ",why)
func frame(n:int=3)->void:
	for i in n:await physics_frame
func ray(p:Vector3)->Dictionary:
	return host.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.5,p-Vector3.UP*2.5,1))
func run()->void:
	root.add_child(host)
	var bake:Resource=LOWER.baked()
	var cells:int=bake.cells.size()
	# Use the actual surveyed original native full-Main ground; do not
	# rebuild the ordinary map just to compare. Exact source SHA and every
	# original native face/shape-index probe came from that one world.
	var draft:Resource=ResourceLoader.load("user://lower-actual-authoring.draft.res")
	check(is_instance_valid(draft),"actual native full-world draft present")
	if not is_instance_valid(draft):quit(1);return
	var source_plan:Dictionary=draft.get_meta("plan")
	var native:Dictionary=draft.get_meta("survey")
	check(source_plan.source_sha==FileAccess.get_sha256(LOWER.FILE) and source_plan.grid_keys.size()==cells,"actual unchanged authored lower source SHA and grid keys")
	check(not source_plan.native_route_certificate and not source_plan.admission_owner_verified,"draft cannot activate production")
	check(native.missing_probes.is_empty() and native.rows.size()==cells,"all 129 original physical cells have native cert probes")
	if bad:quit(1);return
	var points:Array=source_plan.required.route.duplicate()
	var checkpoint_points:Array=source_plan.required.continue.duplicate()
	check(points.size()>=16 and checkpoint_points.size()>=5,"actual authored route and save pad points")
	var start:Vector3=checkpoint_points[0]
	var distant:=Vector3.INF
	var maxdistance:=0.
	for cell in native.rows:
		for match_ in cell.matches:
			var p:Vector3=match_.at
			if p.distance_to(start)>maxdistance:
				maxdistance=p.distance_to(start);distant=p
	check(distant.is_finite() and maxdistance>96.,"actual distant source cell")
	var reference:={}
	for p in points+checkpoint_points:reference[p]=p
	var before:=Time.get_ticks_msec()
	# Scoped test-only authority, never writes sidecar or calls production.
	var plan:Dictionary=source_plan.duplicate(true)
	plan.schema=2
	plan.native_route_certificate=true
	plan.admission_owner_verified=true
	plan.lead_radius=48.0
	plan.vertical_lead=40.0
	plan.auto_interest=false
	var active:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":start,"requires_here":true}],"pins":[],"cameras":[]}
	before=Time.get_ticks_msec()
	var selected:Node3D=bake.build_stream_candidate(plan,active)
	var selected_build_ms:=Time.get_ticks_msec()-before
	check(is_instance_valid(selected),"actual selected bake/scatter constructor")
	if not is_instance_valid(selected):quit(1);return
	var runtime=selected.get_meta("cell_stream")
	print("LOWER REAL selected initial ",runtime.initial_keys().size(),"/",cells," detached build ms ",selected_build_ms," far proxy count ",runtime._far.size())
	host.add_child(selected)
	for i in 120:
		if runtime.initial_ready():break
		await physics_frame
	check(runtime.initial_ready(),"actual selected cells and admission scatter certify")
	check(runtime.initial_keys().size()<cells,"far physical cell not initially built")
	var far_keys:PackedStringArray=runtime.interested(distant,0.)
	var far_before:=false
	for key in far_keys:far_before=far_before or runtime.state(key)==CELL.CellState.MISSING
	check(far_before,"actual distant cell deliberately not resident")
	# Actual authored physical route measurements. Request every original
	# route point, wait for all required cells + exact scatter; no fake LOD.
	runtime.request_points(points+checkpoint_points)
	for i in 600:
		var ready:=true
		for p in points+checkpoint_points:ready=ready and runtime.can_arrive(p)
		if ready:break
		await physics_frame
	var parity:=0;var missed:=0;var worst:=0.
	for p in reference:
		var hit:=ray(p)
		if hit.is_empty():missed+=1;continue
		worst=maxf(worst,hit.position.distance_to(reference[p]))
		if hit.position.distance_to(reference[p])<=.025:parity+=1
	check(parity==reference.size() and missed==0,"actual full-world route/pad native ray parity %d/%d worst %.4f"%( [parity,reference.size(),worst]))
	check(runtime.reserve_destination("actual_distant_probe",distant),"explicit real distant cell reserve")
	for i in 300:
		if runtime.destination_ready("actual_distant_probe"):break
		await physics_frame
	check(runtime.destination_ready("actual_distant_probe"),"actual distant collision/decor ready")
	print("LOWER REAL complete ",checks-bad,"/",checks," actual physics-backed isolated lower resource, not full world")
	runtime.release_destination("actual_distant_probe")
	selected.queue_free()
	await frame(4)
	host.queue_free()
	await process_frame
	bake=null
	draft=null
	LOWER._it=null
	quit(1 if bad else 0)
