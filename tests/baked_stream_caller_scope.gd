extends SceneTree
## Native build entry test using synthetic bake cells, not authored LowerSlopes.
## A small provider supplies skin; separate scope fixture's dress hook records its
## input (does not prove actual decorations). The BakedLand entry and SKIN.show
## and physical stream runtime are production source.
const BAKED := preload("res://scripts/land/baked_land.gd")
class Look extends RefCounted:
	var material:=StandardMaterial3D.new()
	func skin():return material
class FixtureBake extends "res://scripts/land/baked_land.gd":
	var look:=Look.new()
	func land():return look
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func spin(n:int):
	for i in n:await physics_frame
func mesh(x:float, refined:bool)->ArrayMesh:
	var v:=PackedVector3Array()
	var ids:=PackedInt32Array()
	var n:=4 if refined else 1
	for i in range(n+1):
		var t:=float(i)/n
		v.append(Vector3(x+10*t,0,0));v.append(Vector3(x+10*t,0,10))
		if i==n:break
		var k:=i*2;ids.append_array([k,k+2,k+1,k+2,k+3,k+1])
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX);ar[Mesh.ARRAY_VERTEX]=v;ar[Mesh.ARRAY_INDEX]=ids
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	return m
func point(x:float)->Vector3:return Vector3(x+5,0,5)
func hit(node:Node3D,x:float)->bool:
	var p:=point(x)
	return not node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*4,p-Vector3.UP*4)).is_empty()
func run():
	var bake:=FixtureBake.new()
	bake.step=2.0
	var keys:=PackedStringArray()
	var probes:={}
	for x in [0.,10.,100.,200.,400.]:
		bake.cells.append([mesh(x,true),mesh(x,false)])
		var key:="grid_"+str(int(x))
		keys.append(key);probes[key]=[[point(x)+Vector3.UP*2,point(x)-Vector3.UP*2]]
	var plan:Dictionary={"schema":1,"generation":"native-fixture","grid_keys":keys,"native_route_certificate":true,
		"admission_owner_verified":true,"lead_radius":48.,"auto_interest":true,"probes":probes,
		"required":{"spawn":[point(0)],"continue":[point(100)],"transport":[point(100)],
			"route":[point(10)],"camera":[point(0)]}}
	# Exercise exact source-sidecar preflight and actual production caller.
	# Temp fixture files are in user://, never project assets.
	var source:="user://native_baked_stream_scope_%d.res"%Time.get_ticks_usec()
	var sidecar:=source+".stream.res"
	var resource:=Resource.new()
	# Save the actual fixture resource, not an unrelated placeholder file.
	check(ResourceSaver.save(bake,source)==OK,"native fixture bake saved")
	bake.take_over_path(source)
	plan.source_sha=FileAccess.get_sha256(source)
	resource.set_meta("plan",plan)
	var full:=bake.build_streamed_or_full(source,true)
	check(full.get_node_or_null("Ground")!=null and full.get_node_or_null("BakedCellStream")==null,"actual source without sidecar takes full build")
	full.free()
	ResourceSaver.save(resource,sidecar)
	full=bake.build_streamed_or_full("user://no_authored_stream_sidecar.res",true)
	check(full.get_node_or_null("Ground")!=null and full.get_node_or_null("BakedCellStream")==null,"missing manifest falls back to ordinary build")
	full.free()
	if not "--experimental-baked-cell-stream" in OS.get_cmdline_user_args():
		full=bake.build_streamed_or_full(source,true)
		check(full.get_node_or_null("Ground").get_child_count()==5 and not full.has_meta("cell_stream"),"default OFF even with sidecar")
		full.free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sidecar))
		quit(1 if failed else 0);return
	var stale := plan.duplicate(true)
	stale.source_sha="obsolete-source"
	resource.set_meta("plan",stale);ResourceSaver.save(resource,sidecar)
	full=bake.build_streamed_or_full(source,true)
	check(full.get_node_or_null("Ground")!=null and not full.has_meta("cell_stream"),"stale source SHA fails closed")
	full.free()
	resource.set_meta("plan",plan);ResourceSaver.save(resource,sidecar)
	var invalid:=plan.duplicate(true);invalid.required.spawn=[Vector3(700,0,0)]
	check(bake.build_stream_candidate(invalid)==null,"out-of-bake spawn rejects before publishing")
	invalid=plan.duplicate(true);invalid.probes.erase("grid_400")
	check(bake.build_stream_candidate(invalid)==null,"missing future readiness probe rejects before publishing")
	invalid=plan.duplicate(true);invalid.admission_owner_verified=false
	check(bake.build_stream_candidate(invalid)==null,"missing native admission proof rejects")
	full=bake.build_streamed_or_full(source)
	check(full.get_node_or_null("Ground")!=null and not full.has_meta("cell_stream"),"no movement admission authority falls back despite opt-in and valid sidecar")
	full.free()
	var streamed:=bake.build_streamed_or_full(source,true)
	var rt=streamed.get_node_or_null("BakedCellStream")
	check(rt!=null,"real BakedLand caller constructs opted-in stream")
	if rt==null:
		streamed.free();quit(2);return
	check(rt.initial_keys().size()==3,"spawn, continue, transport, route, camera union prepares three cells")
	check(rt._far.size()==2,"only original plain silhouettes for distant cells")
	for key in rt.initial_keys():check(rt.state(key)==rt.CellState.PREPARED,"detached one-time physical cell prepared")
	check(not rt.initial_ready(),"detached candidates not admitted")
	root.add_child(streamed)
	await spin(6)
	check(rt.initial_ready(),"actual attached physics certifies initial seats and route")
	check(hit(streamed,0) and hit(streamed,10) and hit(streamed,100),"all initial physical floor present")
	check(not hit(streamed,200) and not hit(streamed,400),"distant collision genuinely absent")
	# Actual engine group interest: two separate character bodies represent
	# authoritative local and remote seats (not a real network session).
	var seats: Array[Node3D] = []
	for i in 2:
		var seat := CharacterBody3D.new()
		seat.position = point(200 if i==0 else 400)
		seat.set_meta("remote",i==1)
		seat.add_to_group("pet")
		root.add_child(seat)
		seats.append(seat)
	await spin(20)
	check(rt.can_arrive(point(200)) and rt.can_arrive(point(400)),"both distant seat interests independently become ready")
	check(hit(streamed,200) and hit(streamed,400),"both future regions acquire real collision")
	check(rt._far.is_empty(),"far proxies replaced instead of duplicate visuals")
	for key in rt.ids():check(rt.state(key)==rt.CellState.READY,"one publication per exact cell")
	check(rt.initial_ready(),"first seats retained during other seat requests")
	for seat in seats:seat.queue_free()
	streamed.queue_free();await spin(2)
	var wrong:=plan.duplicate(true)
	wrong.auto_interest=false
	wrong.probes["grid_400"]=[[Vector3(700,2,5),Vector3(700,-2,5)]]
	var failed_stream:=bake.build_stream_candidate(wrong)
	root.add_child(failed_stream)
	var failing=failed_stream.get_node("BakedCellStream")
	await spin(5)
	failing.request_points([point(400)])
	await spin(45)
	check(failing.state("native-fixture:grid_400")==failing.CellState.FAILED and not failing.can_arrive(point(400)),"wrong future physical probe bounded retries deny admission")
	failed_stream.queue_free();await spin(2)
	# Version 2 keeps broad survey coverage but only selected active seats,
	# routes and cameras request bootstrap residency.
	var catalogue:=plan.duplicate(true)
	catalogue.schema=2
	catalogue.required.route=[point(0),point(10),point(100),point(200),point(400)]
	check(bake.build_stream_candidate(catalogue)==null,"schema2 requires separate selected host admission")
	var active:Dictionary={"schema":1,"host_verified":true,
		"seats":[{"slot":1,"at":point(0),"requires_here":true},{"slot":5,"at":point(400),"requires_here":true}],
		"pins":[],"cameras":[Vector3(205,500,5)]}
	var active_world:=bake.build_stream_candidate(catalogue,active)
	var active_rt=active_world.get_node("BakedCellStream")
	check(active_rt.initial_keys().size()==3 and not active_rt.initial_keys().has("native-fixture:grid_200"),
		"selected separate seats pin only active cells, not broad survey/camera above")
	root.add_child(active_world);await spin(6)
	check(active_rt.can_arrive(point(0)) and active_rt.can_arrive(point(400)) and not hit(active_world,200),
		"both selected seats physically ready while inactive surveyed route absent")
	active_rt.request_points([Vector3(205,500,5)])
	await spin(5)
	check(not hit(active_world,200),"opportunistic high-altitude camera doesn't force low collision")
	check(active_rt.reserve_destination("ferry",point(200)) and not active_rt.destination_ready("ferry"),"exact transport destination explicitly reserved")
	await spin(8)
	check(active_rt.destination_ready("ferry") and hit(active_world,200),"exact destination physically certifies independent of camera height")
	active_rt.release_destination("ferry")
	active_world.queue_free();await spin(2)
	var empty:=active.duplicate(true)
	empty.seats=[{"slot":1,"at":Vector3(1000,0,0),"requires_here":false}]
	empty.cameras=[]
	var distant:=bake.build_stream_candidate(catalogue,empty)
	var distant_rt=distant.get_node("BakedCellStream")
	check(distant_rt.initial_keys().is_empty() and distant_rt._far.size()==5,"distant unneeded bake starts zero physical cells with skyline preserved")
	root.add_child(distant);await spin(4)
	check(distant_rt.initial_ready() and not hit(distant,0),"external selected seat doesn't require unrelated collision")
	distant.queue_free();await spin(2)
	empty.seats[0].requires_here=true
	check(bake.build_stream_candidate(catalogue,empty)==null,"host claiming out-of-bake physical owner fails closed")
	# Registration-only pins keep exact native pad footprints, not a broad
	# active-seat lead or a camera/far-decor focus.
	var reg:=active.duplicate(true)
	reg.seats=[{"slot":1,"at":Vector3(1000,0,0),"requires_here":false}]
	reg.cameras=[]
	reg.pins=[{"reason":"native checkpoint registration","at":point(0),"requires_here":true,"registration_only":true}]
	var reg_world:=bake.build_stream_candidate(catalogue,reg)
	var reg_rt=reg_world.get_node("BakedCellStream")
	check(reg_rt.initial_keys().size()==1 and reg_rt.initial_keys().has("native-fixture:grid_0") and not reg_rt.initial_focus.has(point(0)),"registration-only pin exact cell, no neighboring lead or visual focus")
	root.add_child(reg_world);await spin(6)
	check(reg_rt.initial_ready() and hit(reg_world,0) and not hit(reg_world,10),"registration physical readiness without nearby unrequested collision")
	reg_world.queue_free();await spin(2)
	reg.pins[0].requires_here=false
	check(bake.build_stream_candidate(catalogue,reg)==null,"registration must name actual owned provider")
	reg.pins=[]
	reg.seats[0].registration_only=true
	check(bake.build_stream_candidate(catalogue,reg)==null,"active seat cannot forego lead by registration-only flag")
	bake._stream_geometry_changed=true
	full=bake.build_streamed_or_full(source,true)
	check(full.get_node_or_null("Ground")!=null and not full.has_meta("cell_stream"),"runtime-cut geometry invalidates source certificate and falls back")
	full.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sidecar))
	print("BAKED STREAM CALLER SCOPE ",checks-failed,"/",checks)
	quit(1 if failed else 0)
