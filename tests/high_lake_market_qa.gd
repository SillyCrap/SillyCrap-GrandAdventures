extends SceneTree
## Exercise actual shops and four distinct gold transactions through B.
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
var passes:=0
var fails:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,m:String)->void:
	print("PASS " if ok else "FAIL ",m)
	if ok:passes+=1
	else:fails+=1
func quiet(n:Node)->void:
	n.set_process(false)
	n.set_physics_process(false)
	for c in n.get_children():quiet(c)
func run()->void:
	seed(82)
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 14:await physics_frame
	var layout:Node3D=game.level.get_node("HighMountain/HighLakeAdventure")
	var shop:=layout.get_node_or_null("HighLakeSnowJungleShops")
	check(is_instance_valid(shop) and shop.find_children("ShopPorch*","StaticBody3D",true,false).size()==8 and
		shop.has_node("SouthMarketWalk") and shop.has_node("NorthMarketWalk"),
		"eight storefronts line two winding stone sidewalks")
	check(int(layout.get_meta("market_tree_count",0))>24,"mature evergreen clusters shelter the market rows")
	var handoff:int=0
	var world:=layout.get_world_3d().direct_space_state
	for row:Array in [MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1],MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1]]:
		var worst:=0.
		var previous:=Vector3.INF
		var worst_path:=""
		for j in 2:
			var a:Vector3=row[j];var b:Vector3=row[j+1]
			for k in 8:
				var at:=a.lerp(b,float(k)/8.)
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.9,at-Vector3.UP*2.,1))
				if hit.is_empty():worst=99.;continue
				var p:Vector3=hit.position
				if previous.is_finite():
					var grade:=absf(p.y-previous.y)/maxf(.01,(p-previous).slide(Vector3.UP).length())
					if grade>worst:
						worst=grade
						worst_path=str(previous)+" to "+str(p)+" / "+str(hit.collider.get_path())
				previous=p
		if worst<.85:handoff+=1
		print("Market curb route ",row[0],", peak grade ",worst," ",worst_path)
	check(handoff==4,"each sidewalk joins both ends of the winding approach")
	var folk=game.folk
	var player=game.player(1).pet
	var other=game.player(2).pet
	quiet(game)
	var g=get_root().get_node("Game")
	if g.gold<8:g.add_gold(8-g.gold)
	var names:=["Tilly Fir","Juniper","Mugsy","Pipkin"]
	var costs:=[1,1,1,2]
	for i in names.size():
		var seller:Node3D=folk.by_name.get(names[i])
		if not is_instance_valid(seller):check(false,"vendor "+names[i]+" installed");continue
		var row:Array=MARKET.MARKET_ROWS[MARKET.MARKET_SELLERS[i]]
		var front:=Basis(Vector3.UP,float(row[1])).z
		var at:=seller.global_position+front*2.34
		var touch:=world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.5,at-Vector3.UP*1.8,1))
		if not touch.is_empty():at.y=touch.position.y+.06
		var sales:int=folk.sales
		var before:int=g.gold
		player.revive(at)
		player.global_position=at
		player.velocity=Vector3.ZERO
		player._unassisted_drop_start=INF
		player.last_interact_t=-100.
		player.forced={"move":Vector3.ZERO}
		player.set_physics_process(true)
		other.set_physics_process(false)
		seller.set_physics_process(true)
		for k in 12:await physics_frame
		player.forced={"move":Vector3.ZERO,"interact":true}
		await physics_frame
		player.forced={"move":Vector3.ZERO}
		for k in 5:await physics_frame
		seller.set_physics_process(false)
		print("ORDER ",names[i]," at ",player.global_position,", vendor ",seller.global_position,", sales ",folk.sales-sales," gold ",before-g.gold)
		check(folk.sales==sales+1 and g.gold==before-costs[i],"B buys from "+names[i]+" for "+str(costs[i])+" gold")
	print("LAKE MARKET ",passes," passed / ",fails," failed")
	game.queue_free()
	await process_frame
	quit(1 if fails else 0)
