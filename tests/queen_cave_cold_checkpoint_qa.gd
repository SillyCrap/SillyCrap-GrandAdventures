extends SceneTree
## Original authored BeeCaveDryFloorFire exact native pad survey, no inferred
## coordinates, no full world, no fake collision or checkpoint movement.
var SITES
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func wait_frames(n:int):
	for i in n:await physics_frame
func survey(cave:Node3D,row:Array)->Dictionary:
	var space=cave.get_world_3d().direct_space_state
	var center:Vector3=row[1]
	var fire=SITES._floor_at(space,center,.78)
	var pads=SITES._seat_pads(space,center,SITES.PAD_NUDGES.get(row[3],{}),SITES.PAD_LAYOUTS.get(row[3],SITES.FIVE_FEET))
	var body_records=[]
	for p in pads:
		var hit=SITES._floor_at(space,p-Vector3.UP,1.)
		var edges=[]
		for edge in SITES.EDGE_SAMPLES:
			var foot=SITES._floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25)
			if foot.is_empty():return {}
			edges.append([foot.position,foot.normal,str(foot.collider.name)])
		body_records.append({"at":p,"hit":hit.position,"normal":hit.normal,"body":str(hit.collider.name),"clear":SITES._standing_clear(space,hit.position),"drop":SITES._full_body_lands(space,p),"edges":edges})
	return {"fire":fire.get("position",Vector3.INF),"fire_normal":fire.get("normal",Vector3.ZERO),"fire_body":str(fire.collider.name) if not fire.is_empty() else "","fire_clear":not fire.is_empty() and SITES._standing_clear(space,fire.position),"pads":pads,"body_records":body_records}
func same(a:Dictionary,b:Dictionary)->bool:
	if a.is_empty() or b.is_empty() or a.pads.size()!=5 or b.pads.size()!=5 or a.fire_body!=b.fire_body or a.fire_clear!=b.fire_clear or not a.fire.is_equal_approx(b.fire) or not a.fire_normal.is_equal_approx(b.fire_normal):return false
	for i in 5:
		var x=a.body_records[i];var y=b.body_records[i]
		if not a.pads[i].is_equal_approx(b.pads[i]) or x.body!=y.body or not x.hit.is_equal_approx(y.hit) or not x.normal.is_equal_approx(y.normal) or x.clear!=y.clear or x.drop!=y.drop or x.edges.size()!=y.edges.size():return false
		for j in x.edges.size():
			if x.edges[j][2]!=y.edges[j][2] or not x.edges[j][0].is_equal_approx(y.edges[j][0]) or not x.edges[j][1].is_equal_approx(y.edges[j][1]):return false
	return true
func run():
	SITES=load("res://scripts/upper_route_checkpoints.gd")
	var row:Array=[]
	for candidate in SITES.SITES:
		if candidate[0]=="BeeCaveDryFloorFire":row=candidate;break
	check(not row.is_empty(),"exact original authored BeeCaveDryFloorFire row")
	var artifact=load("user://queen_cave_stream_exact.res")
	var valley=load("res://scripts/valley.gd").new();valley._cavern(artifact,true);root.add_child(valley);await wait_frames(4)
	var cave=valley.cave_chamber;var owner=cave.rock_stream
	check(is_instance_valid(owner) and owner.state==owner.State.COLD and owner._near_loads==0,"actual original cold cave with no high hall decode")
	var cold=survey(cave,row)
	print("CAVE_FIRE_COLD ",cold)
	if cold.is_empty():check(false,"cold native survey unavailable");quit(1);return
	check(cold.pads.size()==5 and cold.fire_clear and cold.fire_normal.y>=.8,"native actual cold checkpoint fire and all five original safe pads")
	for p in cold.body_records:check(p.clear and p.drop and p.normal.y>=.81,"actual native capsule/headroom/full-width drop, four-foot support "+str(p.at))
	check(owner.state==owner.State.COLD and owner._near_loads==0 and owner.status().physical_shape_count==1,"survey did not allocate deep hall")
	owner.request_point(load("res://scripts/bee_cave_passage.gd").CHAMBER+Vector3(0.,3.,-12.),true)
	for i in 30:
		if owner.state==owner.State.READY:break
		await physics_frame
	check(owner.state==owner.State.READY and owner._near_loads==1,"actual exact high room published on independent deep destination")
	var warm=survey(cave,row)
	print("CAVE_FIRE_WARM ",warm)
	check(same(cold,warm),"cold and actual admitted deep hall fire/pads/native body/normal/clearance/drop parity")
	valley.queue_free();await wait_frames(4)
	load("res://scripts/world/queen_cave.gd")._stone=null
	var normal=load("res://scripts/valley.gd").new();normal._cavern();root.add_child(normal);await wait_frames(4)
	var ordinary=survey(normal.cave_chamber,row)
	print("CAVE_FIRE_ORDINARY ",ordinary)
	check(not is_instance_valid(normal.cave_chamber.rock_stream) and same(cold,ordinary),"actual original monolithic cave native fire/five exact pad survey parity")
	normal.queue_free();await wait_frames(4)
	check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"native cave owner teardown no leaked node")
	print("CAVE_COLD_CHECKPOINT_QA ",good,"/",good+bad)
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.25).timeout
	quit(int(bad>0))
