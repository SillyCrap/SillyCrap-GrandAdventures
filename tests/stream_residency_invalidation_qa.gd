extends SceneTree
## Native actual terrain retirement invalidates genuine host cache
## synchronously; legacy one-way provider and no production permit unchanged.
const CELL=preload("res://scripts/land/cell_stream.gd")
const READER=preload("res://scripts/land/slope_split_reader.gd")
const COLLISION=preload("res://scripts/land/collision_faces.gd")
const SEATS=preload("res://scripts/world/lan_stream_seats.gd")
class Seat extends RefCounted:
	var slot:=0
	var pet:CharacterBody3D
	var cam:Camera3D
	var remote:=false
	var leaving:=false
class Scope extends Node3D:
	var players:Array=[]
	var guest:=false
	var starting:=false
	var in_cutscene:=false
	var playing:=true
	var net
	var _stream_remote_admission:Dictionary={}
	var _stream_remote_reservation
	func is_playing()->bool:return playing
	func player(slot:int):
		for seat in players:
			if seat.slot==slot:return seat
		return null
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok)
	print("BRIDGE ","PASS " if ok else "FAIL ",label)
func _probe(reader,ordinal:int)->Dictionary:
	var row:Dictionary=reader.manifest().mesh_rows[ordinal]
	var pair:Array=reader.load_mesh(ordinal)
	if pair.size()!=2:return {}
	var box:AABB=row.bounds
	var faces:PackedVector3Array=COLLISION.extract(pair[0])
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		if absf((b-a).cross(c-a).normalized().y)<.82:continue
		var p:Vector3=(a+b+c)/3.
		if p.x<box.position.x+1.2 or p.x>box.end.x-1.2 or p.z<box.position.z+1.2 or p.z>box.end.z-1.2:continue
		var owners:PackedInt32Array=reader.nearby(p,0.)
		if owners.size()!=1 or owners[0]!=ordinal:continue
		return {"ordinal":ordinal,"at":p+Vector3.UP*.3,"ray":[p+Vector3.UP*.8,p-Vector3.UP*.8]}
	return {}
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var fields:=arg.split("=",true,1)
		if fields.size()==2:args[fields[0]]=fields[1]
	var source:String=args.get("source","")
	var split:String=args.get("split","")
	var split_sha:String=args.get("split_sha","")
	var plain:String=args.get("plain","")
	var plain_sha:String=args.get("plain_sha","")
	var adapter=load("res://scripts/land/split_terrain_candidate.gd")
	var host_script=load("res://scripts/world/world_stream_host_candidate.gd")
	var legacy_script=load("res://scripts/land/baked_stream_runtime.gd")
	if not adapter.allowed() or not CELL.stream_allowed():quit(2);return
	var ref:=READER.new()
	if not ref.open_index(source,split,split_sha,0):quit(2);return
	var plan:=ref.manifest()
	var probes:Array=[]
	for candidate in [0,plan.mesh_rows.size()-1]:
		for j in plan.mesh_rows.size():
			var n:int=(int(candidate)+j)%plan.mesh_rows.size()
			var p:=_probe(ref,n)
			if p.is_empty():continue
			probes.append(p);break
	check(probes.size()==2,"two actual original native cells")
	if probes.size()!=2:quit(2);return
	var provider=adapter.open_candidate(source,split,split_sha,plain,plain_sha)
	if not is_instance_valid(provider):quit(2);return
	var seats:=[{"slot":1,"at":probes[0].at,"requires_here":true}]
	check(provider.prepare_seats(seats,[{"owner":"destination","at":probes[1].at}],0.),"actual split initial exact seat and cold destination")
	root.add_child(provider)
	for i in 3:await physics_frame
	var keys:Array[String]=[]
	for p in probes:
		var key:String=String(plan.generation)+":"+String(plan.mesh_rows[p.ordinal].key)
		keys.append(key);check(provider.certify(key,[p.ray]),"actual native floor prior to retirement")
	var host=host_script.new()
	root.add_child(host);host.set_physics_process(false)
	check(host._bind_physical_residency(provider) and host._bind_physical_residency(provider),"actual host binding is idempotent")
	host.actor_cover[23]=provider.bounds(keys[1]);host.actor_cold_wait[23]={"old":true}
	var body:StaticBody3D=provider._entries[keys[1]].body
	var body_ref:WeakRef=weakref(body)
	var sync:=[false]
	provider.physical_residency_invalidated.connect(func(epoch:int,key:String):
		sync[0]=epoch==1 and key==keys[1] and provider.state(key)==CELL.CellState.MISSING and is_instance_valid(body_ref.get_ref()) and body_ref.get_ref().is_inside_tree() and host.actor_cover.is_empty() and host.actor_cold_wait.is_empty())
	check(provider.release_terrain("destination"),"release exact transient reservation")
	var keep:float=maxf(provider._side*3.,48.)
	var result:Dictionary=provider.reconcile_residency(seats,[],[],keep,1)
	check(result.ok and result.evicted==1 and provider.physical_residency_epoch()==1,"exact real native retirement increments epoch once")
	check(sync[0] and host.residency_invalidations==1,"host cached admissions synchronously cleared before old body unregisters")
	for i in 3:await physics_frame
	check(not is_instance_valid(body_ref.get_ref()) and not provider.can_arrive(probes[1].at),"old body deleted and old proof cannot admit a return")
	check(provider.reserve_terrain("destination",probes[1].at) and provider.publish_terrain("destination",1) and not provider.terrain_ready("destination"),"fresh real native publication, no stale certification")
	for i in 3:await physics_frame
	check(provider.certify(keys[1],[probes[1].ray]) and provider.terrain_ready("destination") and host.actor_cover.is_empty(),"new own-body ray proof required and positive host cache not resurrected")
	provider.queue_free()
	for i in 3:await physics_frame
	# The old native runtime's explicit teardown hook is tested with one
	# real source pair and immutable plain skyline; no production enable.
	var legacy=legacy_script.new()
	var pair:Array=ref.load_mesh(probes[0].ordinal)
	var material:=StandardMaterial3D.new()
	check(legacy.configure("legacy-native",[pair],material,48.,PackedStringArray(["actual"])),"existing legacy CellStream accepts original source pair only via QA gate")
	var key:="legacy-native:actual"
	check(legacy.prepare_initial(key),"legacy exact detached cell publication")
	root.add_child(legacy)
	for i in 3:await physics_frame
	check(legacy.certify(key,[probes[0].ray]),"legacy exact old own-collider certification")
	check(host._bind_physical_residency(legacy),"host binds conventional runtime invalidation")
	var plain_proxy:=MeshInstance3D.new();plain_proxy.mesh=pair[1];legacy.add_child(plain_proxy)
	legacy._far[key]=plain_proxy
	legacy._probe_retries[key]=2;legacy._probe_retry_at[key]=10.
	legacy._requested.append(key);legacy._exact_requested[key]=true;legacy._prefetch_requested[key]=1.
	legacy._interest_initialized=true
	host.actor_cover[42]=legacy.bounds(key)
	check(legacy._retire_native_cell(key) and legacy.physical_residency_epoch()==1,"explicit original legacy native test retirement")
	check(legacy._probe_retries.is_empty() and legacy._probe_retry_at.is_empty() and legacy._requested.is_empty() and legacy._exact_requested.is_empty() and legacy._prefetch_requested.is_empty() and not legacy._interest_initialized,"retirement drops obsolete proof retries and publication work")
	check(host.actor_cover.is_empty() and host.residency_invalidations==2 and not legacy.can_arrive(probes[0].at),"same host invalidation prevents old positive admission")
	check(legacy.publish(key) and not legacy.can_arrive(probes[0].at),"legacy reentry must re-certify original collider")
	for i in 3:await physics_frame
	check(legacy.certify(key,[probes[0].ray]) and legacy.can_arrive(probes[0].at),"fresh native source proof permits restored terrain")
	legacy.queue_free();host.queue_free()
	for i in 3:await physics_frame
	_seat_snapshot()
	print("RESIDENCY INVALIDATION QA ",checks-failures,"/",checks);quit(1 if failures else 0)

func _seat_snapshot()->void:
	var board:=Scope.new()
	root.add_child(board)
	board._stream_remote_reservation=load("res://scripts/world/lan_stream_checkpoint_reservation.gd").new()
	for i in 5:
		var seat:=Seat.new();seat.slot=i+1
		seat.pet=CharacterBody3D.new();board.add_child(seat.pet);seat.pet.global_position=Vector3(i*10.,0.,0.);seat.pet.velocity=Vector3(2,0,0)
		seat.cam=Camera3D.new();board.add_child(seat.cam);seat.cam.global_position=Vector3(i*10.,5,3.)
		board.players.append(seat)
	var snapshot:=SEATS.retirement_snapshot(board)
	check(not snapshot.is_empty() and snapshot.slots.size()==5 and snapshot.cameras.size()==5 and snapshot.points.has(Vector3(48,0,0)),"five real local native seats, velocity forecast and exact camera union")
	board.starting=true;check(SEATS.retirement_snapshot(board).is_empty(),"startup transition refuses");board.starting=false
	board.in_cutscene=true;check(SEATS.retirement_snapshot(board).is_empty(),"cinematic transition refuses");board.in_cutscene=false
	board._stream_remote_admission={"pending":true};check(SEATS.retirement_snapshot(board).is_empty(),"pending actual host transfer refuses");board._stream_remote_admission.clear()
	board._stream_remote_reservation._pending[20]={"slot":5};check(SEATS.retirement_snapshot(board).is_empty(),"pending remote checkpoint reservation refuses");board._stream_remote_reservation._pending.clear()
	board.players[4].leaving=true;check(SEATS.retirement_snapshot(board).is_empty(),"leaving numbered seat refuses");board.players[4].leaving=false
	board.players[4].remote=true;check(SEATS.retirement_snapshot(board).is_empty(),"unverified remote flag cannot grant complete interest");board.players[4].remote=false
	var saved_camera:Camera3D=board.players[4].cam
	board.players[4].cam=null
	check(SEATS.retirement_snapshot(board).is_empty(),"unresolved active local camera refuses")
	board.players[4].cam=saved_camera
	board.players[4].slot=6;check(SEATS.retirement_snapshot(board).is_empty(),"invalid active seat refuses");board.players[4].slot=5
	board.playing=false;check(SEATS.retirement_snapshot(board).is_empty(),"nonplaying mode refuses");board.playing=true
	check(not SEATS.retirement_snapshot(board).is_empty(),"complete local snapshot restored")
	var host=load("res://scripts/world/world_stream_host_candidate.gd").new()
	board.add_child(host);host.set_physics_process(false)
	check(host.retirement_interest().is_empty(),"unadmitted actual host cannot supply retirement interest")
	# The isolated source fixture marks host active only to exercise its
	# accessor; no signed host or campaign authority is fabricated.
	host.admitted=true
	var complete:Dictionary=host.retirement_interest()
	check(not complete.is_empty() and complete.slots.size()==5,"actual host accessor reuses complete five-seat native snapshot")
	board.starting=true
	check(host.retirement_interest().is_empty(),"actual host accessor retains all during transition")
	host.admitted=false
	board.queue_free()