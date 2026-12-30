extends SceneTree
## Cloud Dock to West Switchback ferry and Summit Camp pedestrian regression, using the real ferry and both pets.
## Use a disposable XDG_DATA_HOME. Run: godot --headless --fixed-fps 60 --script tests/summit_ferry_qa.gd
var game:Node
const CAMP := [Vector2(7.6,-181.4),Vector2(9.2,-190.6),Vector2(12.6,-199.6)]      # along Two Falls Camp's own road (scripts/world/falls_land.gd MAIN)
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
func run()->void:
	var packed:=load("res://scenes/main.tscn") as PackedScene
	assert(packed!=null)
	game=packed.instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.call("start",1,0)
	for id in game.story.checkpoint_bear.required_ids(): game.story.checkpoint_bear.receipts[id] = true      # (or the Bear drops in at the camp's fire, and stands in the way)
	for slot in [1,2]:root.get_node("Game").add_gold(12,slot)
	for i in 8:await physics_frame
	var goat:CharacterBody3D=game.get("stiffles")
	var llama:CharacterBody3D=game.get("larry")
	var level:Node=game.get("level")
	print("LIVE boot and Play; goat=",goat.position," llama=",llama.position)
	var ferry:Node3D=level.get("ridge").get("ferry")
	var start:Vector3=ferry.dock_saddle(0)
	place(goat,start+Vector3(-.66,.38,0))
	place(llama,start+Vector3(.66,.38,0))
	for i in 4200:
		await physics_frame
		for rider in [goat,llama]:
			if not ferry.fare_offer_id(rider).is_empty():ferry.accept_fare(rider)
		if ferry.get("at_stop")==1 and not goat.has_meta("dolphin_ride"):break
	if ferry.get("rides") < 1 or ferry.get("at_stop") != 1 or goat.has_meta("dolphin_ride") or llama.has_meta("dolphin_ride"):
		push_error("Cloud Dock ferry did not deliver both riders")
		quit(1)
		return
	if goat.position.distance_to(llama.position) < 0.6 or llama.position.distance_to(ferry.lands[1]) > 4.0:
		push_error("West Switchback riders did not land in distinct positions")
		quit(1)
		return
	print("LIVE actual ferry ride completed; goat=",goat.position," llama=",llama.position)
	# Independently keep checking the old Summit Camp pedestrian path.
	var starts:=[Vector3(4-.76,13.2,-171),Vector3(4+.76,13.2,-171)]
	var lanes:Array=[goat,llama]
	for k in 2:
		var rider:CharacterBody3D=lanes[k]
		var parked:CharacterBody3D=lanes[1-k]
		place(parked,Vector3(-3,13.3,-178))      # (well off the road: whoever's left standing breathes on whoever comes by)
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
		print("PASS live rider ",k," both ways on Summit Camp pedestrian path")
	game.queue_free()
	await process_frame
	quit()
