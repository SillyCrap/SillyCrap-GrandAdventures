extends SceneTree
## Run with Godot headless on the full project. Uses real Main geometry,
## collision space, rail path and world-water contacts, not test doubles.
func _initialize():call_deferred("_go")
func _go():
	var l=load("res://scripts/high_lake_landform.gd")
	var m=load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget=true
	root.add_child(m);current_scene=m
	while m.pause==null or not m.is_processing():await process_frame
	m.start(1)
	for i in 15:await physics_frame
	var high=m.level.high
	var h=high.get_node("HighLakeAdventure")
	var w=get_nodes_in_group("world_water_contact")[0]
	var sw=h.get_node("TrestleLowerSpill")
	var r=m.level.get_node("JadeMine/JadeiteExchange/HighLakeUndercrossingRail")
	var ws:PhysicsDirectSpaceState3D=high.get_world_3d().direct_space_state
	var max_raise:float=-INF
	var misses:=[]
	var max_discontinuity:=0.
	for i in range(5,l.FLOW.size()-1):
		for j in 8:
			var p:Vector3=l.FLOW[i].lerp(l.FLOW[i+1],float(j)/8.)
			var floor:float=high.land_face_y(p.x,p.z)
			max_raise=maxf(max_raise,floor-p.y)
			if floor>p.y+.06:misses.append(p)
			if i==5 or i==8 or i==12 or i==17 or i==19:
				var hit:Dictionary=w._water(p,p.y-.25,p.y+.25)
				if not hit.is_empty():max_discontinuity=maxf(max_discontinuity,absf(hit.point.y-p.y))
	var contacts:=0
	for p in [Vector3(-110,163.27,-821.4),Vector3(-97,163.01,-816.9),Vector3(-76,162.46,-815),Vector3(-64,162.12,-815),Vector3(-54,152.24,-814.86),Vector3(-36,152.21,-814.8)]:
		var hit:Dictionary=w._water(p,p.y-.12,p.y+.14)
		var ok:bool=not hit.is_empty() and w.crossing(p+Vector3.UP*.20,p-Vector3.UP*.08,Vector3.DOWN*5.,RID())
		print("WET_SITE ",p," ",ok," ",hit.get("point"))
		if ok:contacts+=1
	var rail_clear:=INF
	var rail_sample:=0
	for p:Vector3 in r.path:
		if p.x<-68. or p.x>-53. or p.z<-824. or p.z>-806.:continue
		var dry:float=p.y-high.land_face_y(p.x,p.z)
		rail_clear=minf(rail_clear,dry)
		rail_sample+=1
	var deck_hits:=0
	var wrong_water:=0
	for z in range(-832,-800,2):
		var p:=Vector3(l.bridge_center_x(float(z)),l.BRIDGE_NORTH.y,float(z))
		var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.8,p-Vector3.UP*2.,1)
		if not ws.intersect_ray(q).is_empty():deck_hits+=1
		if not w._water(p,p.y-.2,p.y+.6).is_empty():wrong_water+=1
	print("LOWER_DROP ",sw.get_meta("crest").y-sw.get_meta("lake_level")," CENTER_BED intrusion ",max_raise," CENTER MISS ",misses," WET_CROSSINGS ",contacts," RAIL_CLEAR ",rail_clear," samples ",rail_sample," STONE_DECK_HITS ",deck_hits," WRONG_DECK_WATER ",wrong_water," contact_delta ",max_discontinuity)
	var ok:bool=contacts>=5 and h.get_meta("upper_cascade_crest").y-h.get_meta("upper_cascade_receiver").y>32.5 and sw.get_meta("crest").y-l.LAKE_Y>9.5 and deck_hits>=15 and wrong_water==0 and rail_clear>.48 and misses.size()<=3
	m.queue_free()
	await process_frame
	quit(0 if ok else 1)
