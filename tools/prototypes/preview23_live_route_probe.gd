extends SceneTree
## Full-world navigation QA with actual players and ferry. Run from an
## assembled project using an isolated Godot user-data directory:
## godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script tools/prototypes/preview23_live_route_probe.gd
## Append -- --bog to test the authored dry Bog/boardwalk route instead.
## This starts Main plus Play and places players at the ferry deck (or the
## westward Bog entrance), then drives normal physics. It does not prove
## Android graphics, memory use, or the ability to walk to the deck.
var game:Node
const CAMP := [Vector2(1,-184),Vector2(.14,-190.4),Vector2(1.7,-196)]
const BOG := [Vector2(-139,-34),Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154,-47),Vector2(-159,-50),Vector2(-164,-56.8),Vector2(-169,-63),Vector2(-168,-70),Vector2(-169,-75),Vector2(-166,-78.6),Vector2(-166,-88),Vector2(-167,-97.5),Vector2(-164,-102.5),Vector2(-171,-108),Vector2(-171,-114),Vector2(-172,-121),Vector2(-176,-127),Vector2(-178.7,-131),Vector2(-181,-134.8)]
func _initialize()->void:
	call_deferred("run")
func walk(p:CharacterBody3D,dest:Vector2,label_:String)->bool:
	var best:=INF
	var when:=0
	for i in 1900:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<.17:
			p.set("forced",{"move":Vector3.ZERO})
			print(label_, " reached ", dest, " y=",p.position.y)
			return true
		var stride:=clampf(d.length()*.52,.22,.92)
		var aim:=d.normalized()*stride
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-.02:
			best=d.length()
			when=i
		if i-when>65:
			var cs:Array[String]=[]
			for j in p.get_slide_collision_count():
				var obj:=p.get_slide_collision(j).get_collider() as Node
				if obj:cs.append(str(obj.get_path()))
			print(label_," STALL target=",dest," at=",p.position," floor=",p.is_on_floor()," contacts=",cs)
			return false
	return false
func place(p:CharacterBody3D,at:Vector3)->void:
	p.position=at
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
func ground(xz:Vector2,height:float,mask:int=1)->Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,height+3.2,xz.y),Vector3(xz.x,height-4.0,xz.y),mask)
	return game.get_world_3d().direct_space_state.intersect_ray(ray)
func run()->void:
	var packed:=load("res://scenes/main.tscn") as PackedScene
	assert(packed!=null)
	game=packed.instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	for i in 8:await physics_frame
	game.call("start",1)
	for i in 8:await physics_frame
	var goat:CharacterBody3D=game.get("stiffles")
	var llama:CharacterBody3D=game.get("larry")
	var level:Node=game.get("level")
	print("LIVE boot and Play; goat=",goat.position," llama=",llama.position)
	var mode:=OS.get_cmdline_user_args()
	if mode.has("--bog"):
		var bog:Node=level.get("valley").get("bog")
		var terrain:Node=level.get("terrain")
		var chunks:Node=terrain.get_node_or_null("TerrainSurfaceCells")
		print("BOG built ",bog.get_child_count()," children. terrain cells=",chunks.get_child_count() if chunks else -1)
		var misses:=0
		var below:=0
		for i in BOG.size()-1:
			for j in range(6):
				var p:Vector2=BOG[i].lerp(BOG[i+1],float(j)/5.)
				var h:Dictionary=ground(p,-30.7)
				if h.is_empty():
					print("NO FLOOR ",p)
					misses+=1
				elif h.position.y<-35.0:
					print("LOW FLOOR ",p," ",h.position.y)
					below+=1
		print("BOG floor main route samples=",(BOG.size()-1)*6," misses=",misses," below basin=",below)
		place(llama,Vector3(-115,-30,-91))
		var p:=ground(BOG[0],-31.)
		assert(not p.is_empty())
		place(goat,p.position+Vector3.UP*.08)
		await physics_frame
		for target:Vector2 in BOG.slice(1):
			if not await walk(goat,target,"Bog"):
				quit(3)
				return
		print("PASS Bog live goat walk to Bee Cave approach, no jumps")
		quit()
		return
	var ferry:Node3D=level.get("ridge").get("ferry")
	var start:Vector3=ferry.get("stops")[0]
	place(goat,start+Vector3(-.66,.38,0))
	place(llama,start+Vector3(.66,.38,0))
	for i in 2200:
		await physics_frame
		if ferry.get("at_stop")==1 and not goat.has_meta("dolphin_ride"):break
	assert(ferry.get("rides")>=1 and ferry.get("at_stop")==1)
	print("LIVE actual ferry ride completed; goat=",goat.position," llama=",llama.position)
	var starts:=[goat.position,llama.position]
	var lanes:Array=[goat,llama]
	for k in 2:
		var rider:CharacterBody3D=lanes[k]
		var parked:CharacterBody3D=lanes[1-k]
		place(parked,Vector3(7.5,13.16,-174.5))
		place(rider,starts[k])
		for run in [false,true]:
			var arr:=CAMP.duplicate()
			if run:
				arr.reverse()
				arr.append(Vector2(4,-171))
			for target:Vector2 in arr:
				target.x+=-.53 if k==0 else .53
				if not await walk(rider,target,"Camp %s reverse=%s"%[k,run]):
					quit(2)
					return
		print("PASS live rider ",k," both ways from Cloud Dock ferry")
	quit()
