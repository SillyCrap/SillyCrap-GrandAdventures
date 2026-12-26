extends SceneTree
## Real authored FarmTerraces. Exact river render geometry and native Pet walking.
## Use isolated user data to avoid affecting an adventure.
var checked:=0
var failed:=0
func _initialize()->void:
	create_timer(300).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:failed+=1
	print("BRIDGE ", "PASS " if ok else "FAIL ",label)
func triangles(mesh:Mesh)->Array:
	var out:=[]
	var arr:Array=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	for i in range(0,idx.size(),3):
		out.append(PackedVector3Array([v[idx[i]],v[idx[i+1]],v[idx[i+2]]]))
	return out
func height_at(tris:Array,p:Vector2)->float:
	var h:float=-INF
	for tri:PackedVector3Array in tris:
		var a:=Vector2(tri[0].x,tri[0].z)
		var b:=Vector2(tri[1].x,tri[1].z)
		var c:=Vector2(tri[2].x,tri[2].z)
		var den:float=(b-a).cross(c-a)
		if absf(den)<1e-7:continue
		var u:float=(p-a).cross(c-a)/den
		var v:float=(b-a).cross(p-a)/den
		if u>=-.0001 and v>=-.0001 and u+v<=1.0001:
			h=maxf(h,tri[0].y+(tri[1].y-tri[0].y)*u+(tri[2].y-tri[0].y)*v)
	return h
func sha(mesh:Mesh)->String:
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(mesh.surface_get_arrays(0)))
	return h.finish().hex_encode()
func walk(p,way:Array)->bool:
	p.global_position=way[0]+Vector3.UP*.35
	p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	for i in 18:await physics_frame
	var stuck:=0
	var best:=INF
	var index:=1
	for frame in 3600:
		if index>=way.size():p.forced={"move":Vector3.ZERO};return true
		var goal:Vector3=way[index]
		var to:Vector3=goal-p.global_position
		var d:=Vector2(to.x,to.z).length()
		if d<.5:
			if absf(to.y)>1.25:
				print("WRONG HEIGHT ",p.global_position," target ",goal);return false
			index+=1;stuck=0;best=INF;continue
		if d<best-.03:best=d;stuck=0
		else:stuck+=1
		if stuck>=120:
			print("STUCK ",p.global_position," target ",goal)
			for i in p.get_slide_collision_count():
				var hit=p.get_slide_collision(i)
				print("COLLIDER ",hit.get_collider().name," normal ",hit.get_normal())
			return false
		p.forced={"move":Vector3(to.x,0,to.z).normalized()*.8}
		await physics_frame
	return false
func run()->void:
	var farm=load("res://scripts/world/farm_land.gd")
	var water=load("res://scripts/land/features/water.gd")
	var lower=FileAccess.get_sha256("res://assets/land/lower_slopes.res")
	var land=load("res://tools/land/region_bake_cache.gd").new().fresh_live_plan("farm",lower)
	if land==null:
		check(false,"exact Lower callback plan")
		quit(1)
		return
	# Original hydrology: build the prior road plan with otherwise same seed and exact features.
	var old_order=farm.order()
	for feature in old_order.with:
		if feature.get("through")==farm.LANE_UP:feature.through=[Vector2(80.6,41.6),Vector2(85.4,37.6),Vector2(88.6,31.6),Vector2(87.8,25.4),Vector2(85.6,19.8),Vector2(82.8,13.0)]
	var original=load("res://scripts/land/land_maker.gd").plan(old_order)
	var edge_delta:=0.
	var edge_samples:=0
	var nearest:=INF
	for i in land.g.h.size():
		var p:Vector2=land.g.spot(i)
		var rim:float=farm.rim(p)
		var delta:float=absf(land.g.h[i]-original.g.h[i])
		if delta>1e-5:nearest=minf(nearest,rim)
		if rim<6.4:edge_samples+=1;edge_delta=maxf(edge_delta,delta)
	check(edge_samples>4000 and edge_delta==0. and nearest>10.,"all %d Lower/Dock boundary samples unchanged; nearest change %.2fm inward"%[edge_samples,nearest])
	var sheets:Array=[]
	for i in land.rivers.size():
		var mesh=water._ribbon(land.rivers[i])
		check(sha(mesh)==sha(water._ribbon(original.rivers[i])),"whole river ribbon %d unchanged"%i)
		sheets.append_array(triangles(mesh))
	check(land.bridges.size()==2 and original.bridges.size()==2,"both existing timber bridges preserved")
	var b:Dictionary=land.bridges[1]
	var r=b.road
	check(r.line.at[0]==original.bridges[1].road.line.at[0] and absf(r.line.y[0]-original.bridges[1].road.line.y[0])<.001 and r.line.at[-1]==original.bridges[1].road.line.at[-1] and absf(r.line.y[-1]-original.bridges[1].road.line.y[-1])<.001,"barn and upper-yard road endpoints unchanged")
	for bridge in land.bridges:
		var line=bridge.road.line
		var min_gap:=INF
		var samples:=0
		var bad:=0
		for i in range(int(bridge.from),int(bridge.to)):
			for k in 11:
				var t:=float(k)/10.
				var mid:Vector2=line.at[i].lerp(line.at[i+1],t)
				var side:Vector2=(line.at[i+1]-line.at[i]).normalized().orthogonal()
				var y:=lerpf(line.y[i],line.y[i+1],t)-.07
				for x in range(-10,11):
					var pos:Vector2=mid+side*(bridge.wide+.5)*.5*float(x)/10.
					var wet=height_at(sheets,pos)
					if is_finite(wet):
						samples+=1;min_gap=minf(min_gap,y-wet)
						if y-wet<.20:bad+=1
		check(samples>300 and bad==0,"dry deck across %d actual surface overlaps, minimum clearance %.3fm"%[samples,min_gap])
		if bridge==b:check(min_gap>1.2,"upper bridge water safely below deck by >1.2m")
	var world:=Node3D.new()
	root.add_child(world)
	var place=load("res://scripts/world/farm_place.gd").new().build(world)
	world.add_child(place)
	var water_contact=load("res://scripts/world_water_contact.gd").new()
	water_contact.install(world)
	await physics_frame
	await physics_frame
	var space=world.get_world_3d().direct_space_state
	var route:Array=[]
	var grade:=0.
	for i in r.line.at.size():
		var a:Vector2=r.line.at[i]
		route.append(Vector3(a.x,r.line.y[i],a.y))
		if i>0:
			grade=maxf(grade,absf(r.line.y[i]-r.line.y[i-1])/a.distance_to(r.line.at[i-1]))
	check(grade<.43,"upper lane actual max grade %.3f"%grade)
	var supports:=0
	var railhits:=0
	var support_bad:=0
	var rail_bad:=0
	for i in range(int(b.from),int(b.to)):
		var a:Vector2=r.line.at[i];var e:Vector2=r.line.at[i+1]
		var mid:=a.lerp(e,.5)
		var y:=lerpf(r.line.y[i],r.line.y[i+1],.5)
		for k in [-.55,0.,.55]:
			var across=(e-a).normalized().orthogonal()*float(k)
			var pos=Vector3(mid.x+across.x,y,mid.y+across.y)
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.9,pos-Vector3.UP*.6,1))
			supports+=1
			if hit.is_empty() or absf(hit.position.y-y)>.24:support_bad+=1
		var side=(e-a).normalized().orthogonal()
		for q in [-1.,1.]:
			var from=Vector3(mid.x,y+.90,mid.y)
			var to=from+Vector3(side.x,0.,side.y)*q*(b.wide*.5+.4)
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))
			railhits+=1
			if hit.is_empty():rail_bad+=1
	check(support_bad==0,"exact native bridge supports %d/%d"%[supports-support_bad,supports])
	check(rail_bad==0,"exact native side rail rays %d/%d"%[railhits-rail_bad,railhits])
	for name_ in ["Stiffles","Chef Whiskers"]:
		var p=load("res://scripts/pet.gd").new()
		var defs=load("res://scripts/characters.gd").STARTERS
		p.setup(defs.filter(func(d):return d.name==name_)[0],"p1_")
		world.add_child(p);p.controlled=true
		# Full authored lane, neither endpoint changed and no jumps.
		check(await walk(p,route),name_+" actual native barn-to-upper-yard walk")
		var reverse=route.duplicate();reverse.reverse()
		check(await walk(p,reverse),name_+" actual native upper-yard-to-barn walk")
		p.queue_free()
		await process_frame
	print("EAST TERRACE BRIDGE QA ",checked-failed,"/",checked)
	world.queue_free()
	await process_frame
	quit(0 if failed==0 else 1)
