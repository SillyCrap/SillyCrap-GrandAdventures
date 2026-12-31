extends "res://tests/harbour_far_bake_qa.gd"
## Actual original Jade market, native contacts on every authored ordinary
## named route plus opening escort and square pads, and exact late assemblies.
func _routes()->Array:
	var walk=load("res://scripts/walking_routes.gd");var story=load("res://scripts/opening_chapter_route.gd")
	var lanes:Array=[walk.GATE,walk.GARDEN,walk.MARKET,walk.ROUND,walk.SLIDE]
	lanes.append(story.ESCORT_TO_MAYOR.map(func(v):return Vector2(v.x,v.z)))
	return lanes
func _contact(jade:Node3D)->Dictionary:
	var out:Dictionary={};var land=jade.LAND;var space:=root.world_3d.direct_space_state
	var capsule:=CapsuleShape3D.new();capsule.radius=.43;capsule.height=1.25
	var r:=0
	for lane in _routes():
		var index:=0
		for i in lane.size()-1:
			var a:Vector2=lane[i];var b:Vector2=lane[i+1]
			for j in maxi(1,ceili(a.distance_to(b)/.35))+1:
				var p:Vector2=a.lerp(b,float(j)/maxi(1,ceili(a.distance_to(b)/.35)))
				var y:float=land.ground_y(p.x,p.y);var at:=Vector3(p.x,y,p.y)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.,at-Vector3.UP*3.,1))
				var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.transform.origin=at+Vector3.UP*.80;q.collision_mask=1
				var ids:Array=[]
				for col in space.intersect_shape(q,32):
					var n:Node=col.collider
					ids.append(str(jade.get_path_to(n)))
				ids.sort()
				out["%d:%d"%[r,index]]=[hit.get("position",Vector3.INF),hit.get("normal",Vector3.ZERO),ids];index+=1
		r+=1
	return out
func _strings(jade:Node3D)->Array:
	var out:Array=[]
	for n in jade.made.Yards.get_children():
		if not String(n.name).begins_with("Strung") and not (n.has_node("Near") and n.has_node("Far") and n.get_index()>jade.made.TeaLanding.get_index()-40):continue
		if not n.has_node("Near") or not n.has_node("Far"):continue
		var rows:Array=[]
		for part in ["Near","Far"]:
			var m=n.get_node(part);var arr:Array=[]
			for i in m.mesh.get_surface_count():arr.append(m.mesh.surface_get_arrays(i))
			rows.append([hash_data(arr),m.transform,m.visibility_range_begin,m.visibility_range_end])
		out.append([n.get_class(),n.transform,rows])
	return out
func run()->void:
	await process_frame
	if OS.get_environment("XDG_DATA_HOME").is_empty() or not OS.get_user_data_dir().begins_with(OS.get_environment("XDG_DATA_HOME")):quit(3);return
	MAKER=load("res://scripts/buildings/building_maker.gd");FINE=load("res://scripts/visual/how_fine.gd");FINE.lite=true;FINE.handheld=1
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var cold:bool="--jade-market-cold" in OS.get_cmdline_user_args()
	var before:=OS.get_static_memory_usage()
	var jade=load("res://scripts/world/jade_valley.gd").new().build(null,{},cold);root.add_child(jade)
	await physics_frame;await physics_frame
	var initial:=OS.get_static_memory_usage();var records:Dictionary={};var contacts:=_contact(jade)
	var pads=load("res://scripts/upper_route_checkpoints.gd")._seat_pads(root.world_3d.direct_space_state,load("res://scripts/world/jade_yard.gd").FIRE_AT,{})
	check(pads.size()==5 and jade.made.has_all(["GoldenHall","Walls","GateHouse","Bakery","FixAHoof","Bookstall","BootShop","NoodleShop","Streets"]),"actual preflight houses and all five native square pads")
	if cold:
		check(jade._home_pending.size()==jade.TOWN.HOME_DEFER_HOUSES.size() and not jade.made.has("TravellersGuild") and not jade.made.has("TownHall") and not jade.made.has("HoneyShop"),"actual additional market owners absent")
		var f:=FileAccess.open("user://jade_market_reference.var",FileAccess.READ);var ref:Dictionary=f.get_var();f.close()
		var diff:Array=[]
		for key in contacts:
			if contacts[key]!=ref.contacts[key]:diff.append([key,contacts[key],ref.contacts[key]])
		print("JADE_ROUTE_DIFFERENCES ",diff)
		check(diff.is_empty() and pads==ref.pads,"cold existing named NPC/escort physical contact and native square pads identical")
		var street_id:int=jade.made.Streets.get_instance_id();var yard_id:int=jade.made.Yards.get_instance_id()
		while jade.home_detail_pending():jade.home_detail_step()
		await physics_frame;await physics_frame
		check(jade.made.Streets.get_instance_id()==street_id and jade.made.Yards.get_instance_id()==yard_id,"original street/yard identity kept")
		for h in jade.TOWN.HOUSES:records[h[0]]=stamp(jade.made[h[0]])
		for k in records:check(same_stamp(records[k],ref.records[k]),"authentic exact native building "+k)
		check(_strings(jade)==ref.strings,"exact original complete market string and adjacent yard mesh sequence")
		check(_contact(jade)==ref.contacts,"exact original native contacts restored on approach")
	else:
		for h in jade.TOWN.HOUSES:records[h[0]]=stamp(jade.made[h[0]])
		var f:=FileAccess.open("user://jade_market_reference.var",FileAccess.WRITE);f.store_var({"contacts":contacts,"pads":pads,"records":records,"strings":_strings(jade)});f.close()
	print("JADE_MARKET_METRICS ",JSON.stringify({"cold":cold,"before":before,"initial":initial,"full":OS.get_static_memory_usage(),"samples":contacts.size()}))
	jade.queue_free();await process_frame;await process_frame
	print("JADE_MARKET_RESULT ",good,"/",good+bad);quit(1 if bad else 0)
