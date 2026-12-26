extends SceneTree
## Build actual Lower-aware Cloud Dock, then exercise land/wharf seam with real Chef.
var count:=0
var fail:=0
func _initialize():
	create_timer(240).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool, msg:String)->void:
	count+=1
	if not ok:fail+=1
	print("DOCK SHORE ","PASS " if ok else "FAIL ",msg)
func walk(p, a:Vector3,b:Vector3)->bool:
	p.global_position=a+Vector3.UP*.25
	p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	for k in 24:await physics_frame
	var low:float=p.global_position.y
	for i in 300:
		var to:Vector3=b-p.global_position
		var d:=Vector2(to.x,to.z).length()
		low=minf(low,p.global_position.y)
		if d<.16:
			p.forced={"move":Vector3.ZERO}
			for k in 8:await physics_frame
			print("CROSSED ",a," -> ",p.global_position," low=",low)
			return low>31.65 and p.is_on_floor() and absf(p.global_position.y-32.0)<.35
		if low<31.4:
			print("DROPPED ",p.global_position," from ",a," toward ",b)
			return false
		p.forced={"move":Vector3(to.x,0,to.z).normalized()*.5}
		await physics_frame
	print("STUCK ",p.global_position," from ",a," toward ",b)
	return false
func run():
	var lower:=FileAccess.get_sha256("res://assets/land/lower_slopes.res")
	var land=load("res://tools/land/region_bake_cache.gd").new().fresh_live_plan("dock",lower)
	if land==null:
		check(false,"exact Lower-aware Dock plan");quit(1);return
	# Compare the actual same-source original plan with the old meets callback.
	# Its features, art, water and preceding Lower/Farm seam are unchanged.
	var terrain=load("res://scripts/world/dock_land.gd")
	var before_order:Dictionary=terrain.order()
	before_order.meets=func(p:Vector2)->Vector2:
		var to:Vector2=terrain._edge(p)
		var up_:Vector3=terrain.UP[1]-terrain.UP[0]
		var flat:=Vector2(up_.x,up_.z)
		var t:float=(p-Vector2(terrain.UP[0].x,terrain.UP[0].z)).dot(flat)/flat.length_squared()
		if t>.5 and t<1.04:
			var off:=absf((p-Vector2(terrain.UP[0].x,terrain.UP[0].z)).dot(flat.orthogonal().normalized()))
			if off<2.2:return Vector2(lerpf(terrain.UP[0].y,terrain.UP[1].y,minf(t,1.0))-.14,1.-smoothstep(1.4,2.2,off))
		if p.x<25.0 and p.y>-78.0 and p.y<-62.0:
			var up:float=terrain.wall(p)
			if up>.6:return Vector2(lerpf(35.4+up,to.x,to.y),1.0)
		return to
	var old=load("res://scripts/land/land_maker.gd").plan(before_order)
	var changed:=0
	var elsewhere:=0
	for i in land.g.h.size():
		if absf(land.g.h[i]-old.g.h[i])<.00001:continue
		changed+=1
		var spot:Vector2=land.g.spot(i)
		if spot.x<46.0 or spot.x>74.0 or spot.y<-73.35 or spot.y>-71.6:elsewhere+=1
	check(changed>0 and elsewhere==0,"only %d authored shoreline grid points changed, no changes elsewhere"%changed)
	check(old.height(59.4,-72.7)<31.4 and land.height(59.4,-72.7)>31.8,"original reproduced fall gap now supported at Whiskers route")
	var layout=load("res://scripts/world/dock_place.gd")
	var world:=Node3D.new();root.add_child(world)
	var dock=layout.new().build(world)
	world.add_child(dock)
	await physics_frame
	await physics_frame
	var space=world.get_world_3d().direct_space_state
	var total:=0
	var holes:=0
	var lowest:=INF
	for x_i in range(1,130):
		var x:float=47.0+x_i*.2
		for z_i in 18:
			var z:float=-73.25+z_i*.1
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,maxf(32.6,land.height(x,z)+.75),z),Vector3(x,31.65,z),1))
			total+=1
			if hit.is_empty():
				holes+=1
				if holes<=5:print("MISSING ",Vector2(x,z)," ground y=",land.height(x,z))
			else:lowest=minf(lowest,float(hit.position.y))
	check(holes==0,"actual collision support over the open shore seam %d/%d, lowest %.3f" %[total-holes,total,lowest])
	var p=load("res://scripts/pet.gd").new()
	var defs=load("res://scripts/characters.gd").STARTERS
	p.setup(defs.filter(func(d):return d.name=="Chef Whiskers")[0],"p1_")
	world.add_child(p);p.controlled=true
	# The broad wharf has cargo behind its edge; cross close to the known
	# gangway axis and adjacent open shore, not through a crate or a rail.
	for x in [57.8,58.2,59.4]:
		var shore:=Vector3(x,32.0,-71.65)
		var deck:=Vector3(x,32.0,-73.6)
		check(await walk(p,shore,deck),"Chef walks from shore onto dock at x %.1f"%x)
		check(await walk(p,deck,shore),"Chef walks from dock back onto shore at x %.1f"%x)
	print("CLOUD DOCK SHORE FINAL ",count-fail,"/",count)
	world.queue_free()
	await process_frame
	quit(0 if fail==0 else 1)
