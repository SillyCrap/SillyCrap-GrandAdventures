extends SceneTree
var game
var chasm
func _initialize()->void:
	run.call_deferred()
func walk(p:CharacterBody3D,to:Vector3,label_:String,enter:="")->bool:
	var last:=INF
	var idle:=0
	var longest:=0
	var gap:=0
	var before:int=chasm.events.size()
	for f in 520:
		await physics_frame
		if enter!="" and chasm.events.size()>before:
			var e:Array=chasm.events[-1]
			if e[0]!=enter or e[1]!=p.get("char_name"):
				print("WRONG DOOR ",e," want ",enter)
				return false
			await wait_transfer(p)
			var arr:Vector3=chasm.stops[enter].arrival
			var okay:=p.global_position.distance_to(arr)<1.7 and p.is_on_floor()
			print("PORTAL ",enter," ",p.get("char_name")," landed ",p.global_position," expected ",arr," floor ",p.is_on_floor())
			return okay
		var here:=p.global_position
		var d:=Vector3(to.x-here.x,0,to.z-here.z)
		var remain:=d.length()
		if absf(here.y-to.y)>3.6:
			print("BAD HEIGHT ",label_," here=",here," target ",to," floor ",p.is_on_floor())
			return false
		if remain < .18 and enter=="":
			p.set("forced",{"move":Vector3.ZERO})
			return true
		if remain<last-.02:
			last=remain
			idle=0
		else: idle+=1
		gap=0 if p.is_on_floor() else gap+1
		longest=maxi(longest,gap)
		if idle>75 or longest>33:
			var cs:=[]
			for i in p.get_slide_collision_count():
				cs.append(str(p.get_slide_collision(i).get_collider().get_path()))
			print("WALK STALL ",label_," current ",here," target ",to," gaps=",longest," contacts ",cs)
			return false
		var drive:=d.normalized()*clampf(remain*.62,.22,.94)
		p.set("forced",{"move":drive})
	print("WALK TIMEOUT ",label_)
	return false
func wait_transfer(p:CharacterBody3D)->void:
	for i in 73:
		await physics_frame
		if not p.has_meta("passing"):
			p.set("forced",{"move":Vector3.ZERO})
			for j in 12:await physics_frame
			return
func point_set()->Array[Vector3]:
	var pts:Array[Vector3]=[]
	var offset:Vector3=chasm.global_position
	var inner:Node3D=chasm.cavern
	var survey:Node3D=chasm.survey
	var low:PackedVector4Array=survey.points
	for i in range(0,low.size(),4):
		var v:=low[i]
		if v.z<-2.1:pts.append(offset+Vector3(v.x,v.y,v.z))
	var j:=0
	for path:PackedVector3Array in [inner.main_strip,inner.bridge_strip,inner.far_strip]:
		for i in path.size():
			if i%4==0 or i==path.size()-1:
				if j==2 and i>path.size()-6:continue
				pts.append(inner.to_global(path[i]))
		j+=1
	return pts
func traverse(p:CharacterBody3D)->bool:
	var portal:Vector3=chasm.stops["FromCliffworks"].trigger
	var facing:Vector3=-(portal-chasm.stops["ToCliffworks"].arrival).normalized()
	var outer_source:Vector3=portal+facing*5.5
	p.global_position=outer_source+Vector3.UP*.20
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
	for j in 5:await physics_frame
	if not await walk(p,portal+facing*.08,"Cliffworks approach","FromCliffworks"):return false
	var pts:=point_set()
	for q in pts:
		if not await walk(p,q,"survey to Gloom"):return false
	if not await walk(p,chasm.stops["ToMountGloom"].trigger,"chasm exit","ToMountGloom"):return false
	if not await walk(p,chasm.stops["FromMountGloom"].trigger,"Gloom return door","FromMountGloom"):return false
	pts.reverse()
	for q in pts.slice(4):
		if not await walk(p,q,"Gloom to survey"):return false
	if not await walk(p,chasm.stops["ToCliffworks"].trigger,"survey exit","ToCliffworks"):return false
	print("PASS ROUNDTRIP ",p.get("char_name")," four real gates, no jump or cart")
	return true
func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	for i in 10:await physics_frame
	game.start(0)
	game.join(2,0)
	for i in 12:await physics_frame
	chasm=game.get("level").get_node_or_null("GoldenHoneyRoute")
	if chasm==null or chasm.stops.size()!=4 or game.player(2)==null:
		push_error("Golden route or local split screen was not installed")
		quit(4)
		return
	var goat:CharacterBody3D=game.player(1).pet
	var llama:CharacterBody3D=game.player(2).pet
	if not await traverse(goat) or not await traverse(llama):
		quit(5)
		return
	game.queue_free()
	await process_frame
	quit()
