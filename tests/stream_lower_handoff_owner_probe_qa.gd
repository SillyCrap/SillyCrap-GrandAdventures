extends SceneTree
## Full ordinary Main evidence only. Actual route first-hit native owner at
## the lower split candidate's rejected point. No candidate/registry authority.
var main
var lower:Node3D
var high:Node3D
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok)
	print("OWNER ", "PASS " if ok else "FAIL ",label)
func floor_owner(p:Vector3)->Dictionary:
	var space:PhysicsDirectSpaceState3D=main.level.get_world_3d().direct_space_state
	var excluded:Array[RID]=[]
	for i in 12:
		var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.,p-Vector3.UP*6.,1,excluded)
		var hit:=space.intersect_ray(query)
		if hit.is_empty():return {}
		var body=hit.get("collider")
		if not is_instance_valid(body) or not body is PhysicsBody3D:return {}
		if not body is StaticBody3D:excluded.append(body.get_rid());continue
		var owner:="lower" if lower.is_ancestor_of(body) else ("high" if high.is_ancestor_of(body) else "independent")
		var path:String=String(main.level.get_path_to(body)) if main.level.is_ancestor_of(body) else ""
		return {"at":hit.position,"normal":hit.normal,"owner":owner,"path":path,"shape":hit.shape}
	return {}
func _run()->void:
	var packed=load("res://scenes/main.tscn")
	main=packed.instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing() or main.startup_world_pending():await process_frame
	for i in 30:await physics_frame
	lower=main.level.terrain.get_node_or_null("LowerSlopes")
	high=main.level.high.get_node_or_null("Land")
	check(is_instance_valid(lower) and is_instance_valid(high) and not is_instance_valid(main.world_stream_host),"actual ordinary full native world and original terrain owners")
	if lower==null or high==null:quit(2);return
	var point:=Vector3(.540984,13.19996,-191.8361)
	var rejected_hit:=floor_owner(point)
	print("LOWER_REFUSAL_FULL_WORLD ",rejected_hit)
	check(not rejected_hit.is_empty() and rejected_hit.owner!="lower" and not rejected_hit.path.is_empty(),"actual full world supplies distinct native physical provider at refused lower point")
	if rejected_hit.is_empty():quit(1);return
	var authored=load("res://scripts/high_mountain.gd")
	var points:Array=authored.TRAIL
	var samples:Array=[]
	# Exact first two authored trail segments, x/z/y convention.
	for i in range(2):
		var a:Vector3=points[i];var b:Vector3=points[i+1]
		var steps:=maxi(1,ceili(Vector2(a.x-b.x,a.y-b.y).length()))
		for k in range(steps+1):
			var q:=a.lerp(b,float(k)/steps)
			var at:=Vector3(q.x,q.z,q.y)
			var hit:=floor_owner(at)
			samples.append({"source":at,"floor":hit})
	var tally:Dictionary={}
	var transitions:Array=[]
	for i in samples.size():
		var hit:Dictionary=samples[i].floor
		var owner:String=hit.get("owner","missing")
		tally[owner]=int(tally.get(owner,0))+1
		if i==0:continue
		var prev:Dictionary=samples[i-1].floor
		if owner!=prev.get("owner","missing"):
			var row={"from":prev,"to":hit,"source_from":samples[i-1].source,"source_to":samples[i].source}
			transitions.append(row);print("ACTUAL_ROUTE_OWNER_TRANSITION ",row)
	print("ACTUAL_ROUTE_OWNER_COUNTS ",tally," transitions ",transitions.size())
	check(not samples.is_empty() and tally.has(rejected_hit.owner),"actual authored trail has the observed native physical owner")
	# This is raw source evidence, not the typed combined registry or a
	# signed host permit. If a path is anonymous, report it but do not bless it.
	check(not rejected_hit.path.contains("@"),"refused point owner has stable native authored path")
	print("LOWER OWNER PROBE ",checks-failures,"/",checks)
	main.queue_free();await process_frame;quit(1 if failures else 0)