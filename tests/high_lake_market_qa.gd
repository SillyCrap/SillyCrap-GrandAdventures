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
	var displays:PackedStringArray=shop.get_meta("distinct_counter_displays",PackedStringArray())
	var unique:={}
	for display:String in displays:unique[display]=true
	check(unique.size()==12,"twelve recognizable counter displays are installed")
	check(shop.get_meta("priced_counter_count",0)==12,"all twelve working counters display prices")
	check(int(layout.get_meta("market_tree_count",0))>24,"mature evergreen clusters shelter the market rows")
	var grove_seats:Array=layout.get_meta("market_tree_seats",[])
	var grounded:=0
	var safe:=true
	var tree_world:=layout.get_world_3d().direct_space_state
	for xf:Transform3D in grove_seats:
		for foot:Vector3 in load("res://scripts/terrain.gd").BEE_PINE_FEET:
			var base:Vector3=xf*foot
			var hit:=tree_world.intersect_ray(PhysicsRayQueryParameters3D.create(base+Vector3.UP*2.0,base-Vector3.UP*.04,1))
			if not hit.is_empty() and hit.position.y>=base.y+.05 and hit.position.y<=base.y+1.72:
				grounded+=1
		safe=safe and not layout._market_canopy_clear(Vector2(xf.origin.x,xf.origin.z),.1)
	print("MARKET GROVE ",grove_seats.size()," extended ",layout.get_meta("market_tree_extension_count",0)," feet ",grounded)
	check(int(layout.get_meta("market_tree_extension_count",0))>=24 and safe and grounded==grove_seats.size()*4,
		"new forest clusters are grounded on real rock and avoid stores, portals and paths")
	var feet:=0
	var supported:=0
	var collision:=layout.get_world_3d().direct_space_state
	var land=layout.get_parent()
	for row:Array in MARKET.MARKET_ROWS:
		var at:Vector3=row[0]
		var hit:=collision.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(at.x,MARKET.DECK_Y+.20,at.z),
			Vector3(at.x,MARKET.DECK_Y-.40,at.z),1))
		if not hit.is_empty() and absf(hit.position.y-MARKET.DECK_Y)<.025:feet+=1
		var ground:float=land.land_face_y(at.x,at.z)
		if ground>MARKET.DECK_Y-.65:
			supported+=1
		else:
			# A steep edge may use a solid masonry bearing, but it must touch
			# both the actual hillside and the porch at multiple interior points.
			var footings:=0
			for x:float in [-1.45,0.,1.45]:
				for z:float in [-1.,.25,1.5]:
					var foot:Vector3=at+Basis(Vector3.UP,float(row[1]))*Vector3(x,0.,z)
					var base:float=land.land_face_y(foot.x,foot.z)
					var touches:=0
					for h:float in [base+.07,lerpf(base,MARKET.DECK_Y-.40,.5),MARKET.DECK_Y-.40]:
						var point:=PhysicsPointQueryParameters3D.new()
						point.position=Vector3(foot.x,h,foot.z)
						point.collision_mask=1
						for support:Dictionary in collision.intersect_point(point):
							if String(support.collider.name)=="FrostFrondMasonryBearing":
								touches+=1
								break
					if base>=MARKET.DECK_Y-.40 or touches==3:footings+=1
			if footings==9:supported+=1
	check(feet==8,"all eight walkable porch floors follow the actual bridge-deck elevation")
	check(supported==8,"actual terrain or solid masonry supports all eight shops without floating platforms")
	var booths:=0
	for idx in range(8,12):
		var pad:Vector3=MARKET.counter(idx)[0]
		var hit:=collision.intersect_ray(PhysicsRayQueryParameters3D.create(pad+Vector3.UP*.3,pad-Vector3.UP*.35,1))
		if not hit.is_empty() and String(hit.collider.name).begins_with("HillsideBoothFloor") and absf(hit.position.y-MARKET.DECK_Y)<.026 and land.land_face_y(pad.x,pad.z)>MARKET.DECK_Y-1.0:
			booths+=1
	check(booths==4,"all four new booths are supported by the cliff shelf at bridge level")
	var handoff:int=0
	var world:=layout.get_world_3d().direct_space_state
	for row:Array in [MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1],MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1]]:
		var worst:=0.
		var previous:=Vector3.INF
		var worst_path:=""
		for j in range(row.size()-1):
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
	var ledge:=shop.get_node_or_null("CliffsideMarketTerrace")
	check(is_instance_valid(ledge) and ledge.get_meta("market_footbridges",0)==2 and
		ledge.get_meta("spring_watercourses",0)==2,"two timber crossings span two visible snowmelt runs")
	var channels:=0
	if is_instance_valid(ledge):
		for i in 2:
			var run:=ledge.get_node_or_null("SnowmeltRun%d"%i)
			if run!=null and run.get_meta("rill_visible_length",0.)>7.5 and run.get_meta("rill_estimated_fall",0.)>.17:channels+=1
	check(channels==2,"two extended spring channels flow from stone heads to lower collectors")
	var booth_lamps:=shop.find_children("WorkingBoothPaperLantern*","Node3D",true,false)
	check(booth_lamps.size()==4,"all four booths have grounded swinging lanterns")
	if is_instance_valid(ledge):
		var sculpted:=ledge.get_node("MarketCliffTexturedOutcrops")
		var contact:=0
		for outcrop:Node3D in sculpted.get_children():
			if outcrop.get_meta("embedded_market_outcrop",false) and int(outcrop.get_meta("surface_contact_samples",0))>0:
				contact+=1
		check(contact==4,"four textured cliff outcrops are sampled and seated against the mountain")
		var lane:Array[Vector3]=MARKET.sidewalk(4)
		var crossings:=0
		for k in [18,30]:
			var center:=lane[k]
			var direction:=(lane[k+1]-lane[k-1]).slide(Vector3.UP).normalized()
			var ok:=true
			var last:=Vector3.INF
			for j in range(-6,7):
				var p:=center+direction*(float(j)*.23)
				var y:float=layout.get_parent().land_face_y(p.x,p.z)
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+1.4,p.z),Vector3(p.x,y-1.1,p.z),1))
				if hit.is_empty():ok=false;continue
				var at:Vector3=hit.position
				if last.is_finite() and absf(at.y-last.y)>.252:ok=false
				last=at
			if ok:crossings+=1
		check(crossings==2,"both wooden crossings meet the sidewalk without a jump")
	var traffic:=layout.get_node_or_null("HighLakeMarketAndShoreResidents")
	var adults:=0
	if is_instance_valid(traffic):
		var starts:={}
		for walker:Node3D in traffic.get_children():
			if walker.get_meta("resident_role","")!="market_walker":continue
			starts[walker]=walker.position
		# Scenic movement uses game proximity; observe the same steering
		# logic without keeping the test player on both ends simultaneously.
		traffic._game=null
		traffic._poll=0.
		traffic._process(.50)
		for walker:Node3D in starts:
			if walker.position.distance_to(starts[walker])>.28:adults+=1
	check(adults==12 and traffic.get_meta("market_runners",0)==4,"both sidewalks have walking shoppers and running couriers")
	var snow:Node=layout.get_node_or_null("RockyLakeshoreDescent")
	var responsive:=0
	if is_instance_valid(snow):
		for first:int in [0,4]:
			var walkway:Array[Vector3]=MARKET.sidewalk(first)
			var at:Vector3=walkway[9]
			var forward:Vector3=(walkway[10]-walkway[8]).slide(Vector3.UP).normalized()
			var to_side:=Vector3(-forward.z,0.,forward.x)
			var terrain=layout.get_parent()
			var edge:=at+to_side*1.56
			edge.y=terrain.land_face_y(edge.x,edge.z)
			var tread:=at
			tread.y=terrain.land_face_y(tread.x,tread.z)
			game.level.snow_ground.stamp(edge,.23,.84,.31)
			game.level.snow_ground.stamp(tread,.23,.84,.31)
			if snow.powder.packed_at(edge)>.15 and snow.powder.packed_at(tread)<.06:responsive+=1
	check(responsive==2,"both market sidewalks have trackable snow and a clean stone lane")
	var lanterns:=shop.find_children("SwingingMarketPaperLantern*","Node3D",true,false)
	check(lanterns.size()==16,"sixteen hanging lanterns frame the open market counters")
	var folk=game.folk
	var player=game.player(1).pet
	var other=game.player(2).pet
	quiet(game)
	var g=get_root().get_node("Game")
	if g.gold<30:g.add_gold(30-g.gold)
	var names:Array=[]
	var costs:Array=[]
	for i in MARKET.VENDORS.size():
		names.append(MARKET.VENDORS[i][0])
		costs.append(MARKET.PRICE[MARKET.MARKET_SELLERS[i]])
	for i in names.size():
		var physical:String=load("res://scripts/shop_site_registry.gd").active_seller(names[i])
		var seller:Node3D=folk.by_name.get(physical)
		if not is_instance_valid(seller):check(false,"vendor "+names[i]+" installed");continue
		var active_index:int=-1
		for j in MARKET.VENDORS.size():
			if MARKET.VENDORS[j][0]==physical:active_index=j;break
		if active_index<0:check(false,"active vendor has an authored counter");continue
		var at:Vector3=MARKET.vendor_site(active_index).customer+Vector3.UP*.06
		var touch:=world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.5,at-Vector3.UP*1.8,1))
		if not touch.is_empty():at.y=touch.position.y+.06
		var sales:int=folk.sales
		var product:Dictionary=folk.SHOP.get(MARKET.VENDORS[i][3],{})
		check(not product.is_empty() and product.get("price")==costs[i] and
			(i!=2 or product.get("item")=="Honey hot cocoa"),"counter menus match "+str(names[i])+"'s stock")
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
		var purchased:bool=folk.buy_counter_item(1,names[i],MARKET.VENDORS[i][3])
		for k in 5:await physics_frame
		seller.set_physics_process(false)
		print("ORDER ",names[i]," at ",player.global_position,", vendor ",seller.global_position,", sales ",folk.sales-sales," gold ",before-g.gold)
		check(purchased and folk.sales==sales+1 and g.gold==before-costs[i],"Actual SKU buys at consolidated counter "+physical+" from "+names[i]+" for "+str(costs[i])+" gold")
	print("LAKE MARKET ",passes," passed / ",fails," failed")
	game.queue_free()
	await process_frame
	quit(1 if fails else 0)
