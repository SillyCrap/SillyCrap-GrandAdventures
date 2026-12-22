extends SceneTree
const LAND := preload("res://scripts/high_lake_landform.gd")
var game: Node
var checks:=0
var misses:=0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if ok: checks+=1
	else: misses+=1

func floor_at(level: Node3D, p: Vector2, ceiling:float=246.) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,ceiling,p.y),Vector3(p.x,90.0,p.y),1)
	return level.get_world_3d().direct_space_state.intersect_ray(ray)

func walking(level: Node3D, pet, line: Array, drift: float = .72) -> bool:
	for point in line:
		var at: Vector3=point
		# Trace below the lintels when walking through the gate towers.
		var cap:=minf(246.0,at.y+1.65)
		if at.z<LAND.BRIDGE_SOUTH.z+1.5 and at.z>LAND.BRIDGE_NORTH.z-1.5 and absf(at.x-LAND.bridge_center_x(at.z))<3.3:
			cap=LAND.BRIDGE_SOUTH.y+1.65
		var upper_market_portal:Vector3=preload("res://scripts/high_lake_market_plan.gd").PASSAGE[-1]
		if at.slide(Vector3.UP).distance_to(upper_market_portal.slide(Vector3.UP))<1.15:
			cap=minf(cap,upper_market_portal.y+1.35)
		var floor:=floor_at(level,Vector2(at.x,at.z),cap)
		if floor.is_empty():
			print("NO GROUND AT ",at)
			return false
		at.y=floor.position.y
		var reached:=false
		for frame in 365:
			var diff: Vector3=(at-pet.global_position).slide(Vector3.UP)
			if diff.length()<drift and absf(at.y-pet.global_position.y)<1.2:
				reached=true
				break
			pet.forced={"move":diff.normalized()}
			await physics_frame
		if not reached:
			print("ROUTE STALL target ",at," from ",pet.global_position," on floor ",pet.is_on_floor())
			for i in pet.get_slide_collision_count():
				print("BLOCK ",pet.get_slide_collision(i).get_collider().get_path()," normal ",pet.get_slide_collision(i).get_normal())
			pet.forced={"move":Vector3.ZERO}
			return false
	pet.forced={"move":Vector3.ZERO}
	return true

func clear_view(level: Node3D, eye: Vector3, target: Vector3) -> bool:
	var q:=PhysicsRayQueryParameters3D.create(eye,target,1)
	return level.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func canopy_screens(eye: Vector3, target: Vector3, trees: Array) -> bool:
	var a:=Vector2(eye.x,eye.z)
	var delta:=Vector2(target.x,target.z)-a
	for pine: Vector4 in trees:
		var p:=Vector2(pine.x,pine.z)
		var t:=clampf((p-a).dot(delta)/delta.length_squared(),0.,1.)
		if t<.03 or t>.99:continue
		var y:=lerpf(eye.y,target.y,t)-pine.y
		if y>pine.w*.16 and y<pine.w*.79:
			var canopy:=lerpf(pine.w*.30,pine.w*.086,smoothstep(pine.w*.26,pine.w*.79,y))
			if p.distance_to(a+delta*t)<canopy:return true
	return false

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(1)
	for i in 8: await physics_frame
	var level: Node3D=game.level
	var zone:=level.get_node_or_null("HighMountain/HighLakeAdventure")
	check(is_instance_valid(zone),"upper lake and waterfall assemble in the live game")
	if not is_instance_valid(zone):
		quit(1)
		return
	var house:=zone.get_node_or_null("StifflesAndLarryHiddenHome") as Node3D
	check(is_instance_valid(house),"stump home is at the end of the real path")
	if not is_instance_valid(house):
		quit(1)
		return
	var inlet: Vector3=zone.get_meta("upper_cascade_crest")
	var outlet: Vector3=zone.get_meta("upper_cascade_receiver")
	check(inlet.x < -100. and LAND.BRIDGE_SOUTH.x-outlet.x<52. and inlet.y-outlet.y>32.5 and inlet.y-LAND.LAKE_Y>35. and absf(outlet.y-LAND.TOE_Y)<.01,
		"upper snowmelt drop exceeds 32.5 meters, and the connected falls descend over 35 meters")
	var paths=load("res://scripts/paths.gd")
	var mountain=load("res://scripts/high_mountain.gd")
	check(paths.weight(-149.,-841.)<.11 and paths.weight(-140.,-855.)<.11 and
		mountain._trail_wear(-150.,-836.)<.15 and mountain._trail_wear(-105.,-769.)<.14 and LAND.FLOW[3].x < LAND.BRIDGE_SOUTH.x - 27.,
		"the old west road stays removed while the falls move toward the crossing")
	check(paths.weight(-68.,-815.)>.7 and paths.weight(-50.,-776.)>.7,
		"the bridge and its south approach are on the replacement main trail")

	var map_ids: Array=[]
	for row: Dictionary in game.exploration_map._sites():
		map_ids.append(row.id)
		check_map_private(row)
	check(not map_ids.has("stump_lake") and not map_ids.has("stiffles_larry_home") and not map_ids.has("stump_home"),
		"lake discovery doesn't add a home or lake map pin")
	var contact:=get_first_node_in_group("world_water_contact")
	var lake_sample:Dictionary=contact._water(Vector3(LAND.CENTER.x,LAND.LAKE_Y,LAND.CENTER.y),LAND.LAKE_Y-.02,LAND.LAKE_Y+.02)
	check(not lake_sample.is_empty() and lake_sample.mesh.name=="HighMountainLake","lake is reactive open water on its real basin")
	var lake_surface:=zone.get_node("HighMountainLake") as MeshInstance3D
	var stream_surface:=zone.get_node("HighMountainCascade") as MeshInstance3D
	var lake_finish:=lake_surface.material_override as ShaderMaterial
	var stream_finish:=stream_surface.material_override as ShaderMaterial
	check(lake_finish.render_priority<stream_finish.render_priority and
		stream_finish.shader.code.contains("depth_draw_never"),
		"the translucent feeder blends over the lake without cutting its depth")
	var crossing:=zone.get_node_or_null("LakeInletBridge") as Node3D
	check(is_instance_valid(crossing) and crossing.get_meta("open_water_arches",0)==3 and crossing.get_meta("solid_masonry_barrels",0)==3 and crossing.get_meta("walkway_width",0.)>4.5 and crossing.get_meta("stone_span_m",0.)>=39.,"three open stone arches and a broad walk deck carry the main trail")
	var center:=LAND.BRIDGE_SOUTH.lerp(LAND.BRIDGE_NORTH,.5)
	var under:Dictionary=contact._water(center,LAND.LAKE_Y-.05,LAND.LOWER_CREST.y+1.15)
	var east_of_bridge:Dictionary=contact._water(center+Vector3.RIGHT*17.,LAND.LAKE_Y-.05,LAND.LAKE_Y+.35)
	print("CHANNEL ",under," east ",east_of_bridge)
	check(not under.is_empty() and not east_of_bridge.is_empty() and center.y-LAND.LAKE_Y>1.4,
		"feeder water passes under the crossing and opens east into the lake")
	check(inlet.x<center.x and center.x<LAND.CENTER.x and LAND.HOME.x>LAND.CENTER.x and LAND.HOME.z<LAND.CENTER.y,
		"ordering matches the sketch: west waterfall, crossing, east lake, northeast home")
	print("PINES shore ",zone.get_meta("shore_pines_added",0),", woods ",zone.get_meta("forest_pines_added",0))
	check(int(zone.get_meta("shore_pines_added",0))>=23 and int(zone.get_meta("forest_pines_added",0))>=48,
		"shore trees and a separate eastern forest screen the home")
	var falls:=zone.get_node_or_null("GrandMeltwaterFace")
	check(is_instance_valid(falls) and falls.get_meta("wetted_rows",0)>=64,"upper face has one broad visible water curtain")
	var photo:=zone.get_node_or_null("HighLakePhotographicMassif") as MeshInstance3D
	check(is_instance_valid(photo) and photo.position.x<-285. and photo.get_child_count()==0,"tall photographic massif sits behind playable terrain without collision")
	check(is_instance_valid(falls) and falls.has_node("BridgewardMist/Mist") and
		falls.get_meta("front_toward_bridge",Vector3.ZERO).dot((LAND.BRIDGE_SOUTH.lerp(LAND.BRIDGE_NORTH,.5)-inlet).slide(Vector3.UP).normalized())>.8,
		"the curtain faces the bridge and the spray drifts into the crossing")
	var escarpment:=falls.get_node_or_null("HighLakeFracturedEscarpment") if is_instance_valid(falls) else null
	check(is_instance_valid(escarpment) and escarpment.get_meta("rock_buttresses",0)>=8 and
		escarpment.get_meta("grounded_roots",0)>=104 and escarpment.get_meta("kit_talus_groups",0)>=4 and
		escarpment.find_children("*","CollisionObject3D",true,false).is_empty(),
		"fractured foreground cliffs are rooted with reused talus and do not alter the playable route")
	var shore_art:=zone.get_node_or_null("HighLakeLowerShore")
	check(is_instance_valid(shore_art) and shore_art.get_meta("ice_shelves",0)==5 and
		shore_art.get_meta("lower_shore_pines",0)>=10 and
		shore_art.find_children("*","CollisionObject3D",true,false).is_empty(),
		"the lake keeps real water contact under the nonblocking shore ice and understory")
	var thaw:=shore_art.get_node_or_null("HighLakeShoreThawGround") if is_instance_valid(shore_art) else null
	check(is_instance_valid(thaw) and thaw.get_meta("thawed_mud_patches",0)>=4 and
		thaw.get_meta("sedge_clumps",0)>=18 and thaw.is_in_group("regional_powder_patches"),
		"the lower shore has thawed mud, winter grass, and its own reactive snow")
	var play:=zone.get_node_or_null("LakeshoreSnowPlay")
	check(is_instance_valid(play) and play.get_meta("snowmen_count",0)>=11 and
		play.get_meta("fort_bricks",0)>=50 and play.get_meta("gate_clearance",0.)>1.8 and
		play.has_node("Mittens") and play.has_node("Pebble"),
		"snow fort, two children, and snowmen are assembled in the cleared yard")
	var forms:Dictionary={}
	var tiers:Dictionary={}
	if is_instance_valid(play):
		for model:Node in play.get_children():
			if not model.has_meta("snow_form"):continue
			forms[model.get_meta("snow_form")]=true
			tiers[model.get_meta("snow_lobes")]=true
	check(is_instance_valid(play) and forms.size()==play.get_meta("snowmen_count",0) and
		tiers.has(2) and tiers.has(3) and tiers.has(4),
		"every lakeshore snowman has its own form and the crowd mixes two to four lobes")
	check(is_instance_valid(play) and play.get_meta("fort_has_thief",false) and
		play.has_node("MallowTheSnowThief") and play.has_node("SnowBlockFort/LooseTopSnowBlock") and
		play.has_node("CarriedSnowBlock"),
		"Mallow has one removable top block and the original fort remains solid")
	var fort_thaw:=shore_art.get_node_or_null("HighLakeShoreThawGround") if is_instance_valid(shore_art) else null
	var gate_snow:=floor_at(level,Vector2(104.9,-793.9))
	if is_instance_valid(fort_thaw) and not gate_snow.is_empty():
		var foot:Vector3=gate_snow.position
		fort_thaw.stamp_if_snow(foot,.22,.7,.24)
		check(fort_thaw.powder.packed_at(foot)>.15,"fort entry snow responds to an ordinary footprint")
	else:
		check(false,"fort entry snow responds to an ordinary footprint")
	var residents:=zone.get_node_or_null("HighLakeMarketAndShoreResidents")
	var rats:=0
	if is_instance_valid(residents):
		for kid_name: String in ["Bramble","Pip","Button"]:
			var kid:=residents.get_node_or_null(kid_name) as Node3D
			if kid and kid.get_meta("resident_role", "")=="woods_tag" and kid.position.distance_to(LAND.HOME)>150.:
				rats+=1
	check(rats==3,"the three rat kids play by the shops, not by the hidden home")
	var hats:=0
	if is_instance_valid(play):
		hats=play.find_children("HandmadeHat_*","Node3D",true,false).size()
	check(hats>=6,"the snow play area has distinctive modeled hats")
	var lanterns:=zone.get_node_or_null("SnowyBridgePathLanterns")
	check(is_instance_valid(lanterns) and lanterns.get_meta("path_lantern_count",0)>=12 and
		lanterns.has_node("DriftedSnowAtThePathEdges"),"path lanterns and drift banks line both approaches")

	var arches:=0
	var throat:=center.y-4.4
	for dz:float in [-12.55,0.,12.55]:
		var z:=center.z+dz
		var a:=Vector3(LAND.bridge_center_x(z)-4.25,throat,z)
		var b:=a+Vector3.RIGHT*8.5
		if clear_view(level,a,b):arches+=1
	check(arches==3,"all three stone arches have clear openings instead of painted holes")

	for i in LAND.THAW_POOLS.size():
		var puddle:=zone.get_node_or_null("SnowSwampPuddle%d"%i) as MeshInstance3D
		var pos:Vector2=LAND.THAW_POOLS[i][0]
		var hit:Dictionary=contact._water(Vector3(pos.x,LAND.THAW_Y,pos.y),LAND.THAW_Y-.025,LAND.THAW_Y+.025)
		check(is_instance_valid(puddle) and not hit.is_empty() and hit.mesh==puddle,
			"snow swamp thaw pool %d follows real terrain and registers as water"%i)


	var screened:=0
	var pines:Array=zone.get_meta("cottage_screen_pines",[])
	for pos: Vector2 in [Vector2(93.,-808.),Vector2(98.,-824.),Vector2(92.,-834.),Vector2(38.,-853.),Vector2(90.,-768.)]:
		var ground:=floor_at(level,pos)
		if ground.is_empty():continue
		var eye:Vector3=ground.position+Vector3.UP*1.7
		var crown:=LAND.HOME+Vector3(0.,6.5,-1.9)
		var front:=LAND.HOME+Vector3(0.,1.35,1.0)
		var hide_crown:=not clear_view(level,eye,crown) or canopy_screens(eye,crown,pines)
		var hide_front:=not clear_view(level,eye,front) or canopy_screens(eye,front,pines)
		print("SCREEN ",pos," roof ",hide_crown,", front ",hide_front)
		if hide_crown and hide_front:screened+=1
	check(screened==5,"the front and stump crown are screened from five lakeshore viewpoints")

	var visible_places:=0
	for row: Array in [
			["Road ridge",Vector2(-56.,-761.)],["First lake glimpse",Vector2(-59.,-789.)],
			["West lookout",Vector2(-81.,-791.)],["North approach",Vector2(-54.,-852.)],["North trail crest",Vector2(-35.,-880.)],["Bridge west shoulder",Vector2(-75.,-804.)],["Bridge shoulder",Vector2(-65.,-804.)],["West facing shelf",Vector2(-92.,-794.)],
			["East shore lookout",Vector2(90.,-768.)]]:
		var floor:=floor_at(level,row[1])
		if floor.is_empty(): continue
		var eye: Vector3=floor.position+Vector3.UP*2.0
		var see_lake:=false
		var see_falls:=false
		for spot: Vector2 in [Vector2(-40.,-815.),Vector2(-28.,-811.),Vector2(-16.,-805.),Vector2(18.,-820.),Vector2(53.,-801.)]:
			see_lake=see_lake or (eye.y>LAND.LAKE_Y+.44 and clear_view(level,eye,Vector3(spot.x,LAND.LAKE_Y+.12,spot.y)))
		for i in range(2,5):
			see_falls=see_falls or clear_view(level,eye,LAND.FLOW[i]+Vector3.UP*.37)
		print("VISTA ",row[0],", eye ",eye,", lake ",see_lake,", cascade ",see_falls)
		if see_lake and see_falls: visible_places+=1
	check(visible_places>0,"a real approach lookout can see both the west falls and the lake")
	var c=game.player(1).pet
	var south:Vector3=LAND.BRIDGE_SOUTH+Vector3.BACK*1.05
	var deck_start:=floor_at(level,Vector2(south.x,south.z),LAND.BRIDGE_SOUTH.y+1.65)
	c.global_position=(deck_start.get("position",south) as Vector3)+Vector3.UP*.14
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for i in 10: await physics_frame
	var deck: Array=[LAND.BRIDGE_SOUTH]
	for i in range(1,11):
		var z:float=lerpf(LAND.BRIDGE_SOUTH.z,LAND.BRIDGE_NORTH.z,float(i)/10.)
		deck.append(Vector3(LAND.bridge_center_x(z),center.y,z))
	deck.append(LAND.BRIDGE_NORTH+Vector3.FORWARD*1.13)
	var before:=int(contact.contact_count)
	check(await walking(level,c,deck,.66),"Stiffles crosses the bridge south to north")
	var back:=deck.duplicate()
	back.reverse()
	back.append(south)
	check(await walking(level,c,back,.66),"Stiffles crosses the bridge north to south")
	check(contact.contact_count==before,"walking on the stone deck does not create water splashes")

	var trail_start:Vector3=LAND.SOUTH_PATH[0]
	var trail_floor:=floor_at(level,Vector2(trail_start.x,trail_start.z))
	c.global_position=(trail_floor.get("position",trail_start) as Vector3)+Vector3.UP*.12
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for i in 8: await physics_frame
	# Follow the center of the graded landing, not the junction where
	# the steep side road branches out to the market.
	var raised_road: Array=LAND.NORTH_PATH.slice(0,3)
	for p:Vector3 in load("res://scripts/jade_bores.gd").line(LAND.NORTH_PATH.slice(3,8)):
		raised_road.append(p)
	var full_crossing:Array=LAND.SOUTH_PATH.slice(1)+deck.slice(1,deck.size()-2)+raised_road
	check(await walking(level,c,full_crossing,.90),"new trail links both ends of the switchback by the bridge")

	var spur:=zone.get_node_or_null("RockyLakeshoreDescent")
	check(is_instance_valid(spur) and spur.get_meta("tread_count",0)>20,
		"north landing has a rocky lake trail built in the world")
	var all_roots:=true
	var trunk_count:=0
	for pose:Transform3D in zone.get_meta("shore_pine_seats",[]):
		for foot:Vector3 in load("res://scripts/terrain.gd").BEE_PINE_FEET:
			var base:=pose*foot
			var ground:float=zone.get_parent().land_face_y(base.x,base.z)
			all_roots=all_roots and base.y<ground-.08 and base.y>ground-1.92 and ground>LAND.LAKE_Y
			trunk_count+=1
	check(all_roots and trunk_count>=92,"shoreline pine groups have four grounded trunks each")
	if is_instance_valid(spur):
		check(is_instance_valid(spur.snow_material),"powder replaces the terrain surface instead of adding a layer")
		var tread_center:Vector3=LAND.LAKE_DESCENT[3].lerp(LAND.LAKE_DESCENT[4],.5)
		var axis:Vector3=(LAND.LAKE_DESCENT[4]-LAND.LAKE_DESCENT[3]).slide(Vector3.UP).normalized()
		var normal:=Vector2(axis.z,-axis.x)
		var center2:=Vector2(tread_center.x,tread_center.z)
		var powder_spot:=center2+normal*3.
		var powder_mask:=0.
		var tread_spot:=center2
		for trial:Vector2 in [center2+normal*3.,center2-normal*3.,center2+normal*4.2,center2-normal*4.2]:
			var m:float=spur._snow_cover(trial,zone.get_parent().land_face_y(trial.x,trial.y))
			if m>powder_mask:
				powder_mask=m
				powder_spot=trial
		var boot:=Vector3(powder_spot.x,zone.get_parent().land_face_y(powder_spot.x,powder_spot.y),powder_spot.y)
		var tread:=Vector3(tread_spot.x,zone.get_parent().land_face_y(tread_spot.x,tread_spot.y),tread_spot.y)
		level.snow_ground.stamp(boot,.23,.8,.26)
		level.snow_ground.stamp(tread,.23,.8,.26)
		check(powder_mask>.30 and spur.powder.packed_at(boot)>.15 and spur.powder.packed_at(tread)<.025,
			"normal footprints register in powder but not on the rocky tread")
	check(spur.get_meta("length_m",0.)>1.35*LAND.LAKE_DESCENT[0].slide(Vector3.UP).distance_to(LAND.LAKE_DESCENT[-1].slide(Vector3.UP)) and spur.get_meta("switchback_count",0)==2,
		"two direction reversals form a real switchback route")
	var lake_way: Array=[Vector3(-67.5,LAND.BRIDGE_NORTH.y+.52,-840.2)]+LAND.LAKE_DESCENT
	var shore_end:Vector3=lake_way.back()
	var lake_floor:=floor_at(level,Vector2(shore_end.x,shore_end.z))
	check(not lake_floor.is_empty() and lake_floor.position.y>LAND.LAKE_Y+.45 and
		lake_floor.position.y<LAND.LAKE_Y+1.65,"rocky descent ends on a dry shelf by the water")
	var hidden_from_descent:=true
	for point: Vector3 in [LAND.LAKE_DESCENT[1],LAND.LAKE_DESCENT[4],shore_end]:
		var floor:=floor_at(level,Vector2(point.x,point.z))
		if floor.is_empty():
			hidden_from_descent=false
			continue
		var eye:Vector3=floor.position+Vector3.UP*1.7
		for spot:Vector3 in [LAND.HOME+Vector3(0.,6.5,-1.9),LAND.HOME+Vector3(0.,1.35,1.0)]:
			hidden_from_descent=hidden_from_descent and (not clear_view(level,eye,spot) or canopy_screens(eye,spot,pines))
	check(hidden_from_descent,"the new path does not expose the hidden home")
	var mouth_route: Array=[Vector3(LAND.bridge_center_x(-832.),LAND.BRIDGE_NORTH.y,-832.),LAND.BRIDGE_NORTH]
	var start_gate:Vector3=mouth_route.front()
	c.global_position=floor_at(level,Vector2(start_gate.x,start_gate.z),LAND.BRIDGE_NORTH.y+1.54).position+Vector3.UP*.10
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	for f in 8:await physics_frame
	check(await walking(level,c,mouth_route.slice(1)+lake_way,.55),
		"walk from the bridge down the rocky descent without jumping")
	lake_way.reverse()
	check(await walking(level,c,lake_way.slice(1)+mouth_route.slice(1)+[start_gate],.73),
		"walk from the lakeshore all the way back onto the bridge")
	if is_instance_valid(game.folk):
		game.folk.set_process(false)
		for n in game.folk.all:n.set_physics_process(false)

	var outward:Array=LAND.PATH.slice(1)
	var inbound:Array=LAND.PATH.duplicate()
	inbound.reverse()
	var shore:Array=LAND.SHORE.slice(1)
	var route_delta:=0.0
	for knot: Vector3 in LAND.PATH:
		var hit:=floor_at(level,Vector2(knot.x,knot.z))
		if not hit.is_empty():
			route_delta=maxf(route_delta,absf(knot.y-hit.position.y))
			print("TREAD ",knot," => y",hit.position.y,", ",hit.collider.get_path())
	check(route_delta<3.0,"sculpted hike follows physical floor")
	for i in [1,2]:
		var pet=game.player(i).pet
		var other=game.player(2 if i==1 else 1).pet
		other.set_physics_process(false)
		pet.set_physics_process(true)
		var start:Vector3=LAND.PATH.front()
		var approach_floor:=floor_at(level,Vector2(start.x,start.z))
		pet.global_position=(approach_floor.get("position",start) as Vector3)+Vector3.UP*.12
		pet.velocity=Vector3.ZERO
		pet._unassisted_drop_start=INF
		pet.forced={"move":Vector3.ZERO}
		for f in 14: await physics_frame
		check(await walking(level,pet,outward),"player %d walks the full hidden trail to the front step"%i)
		check(await walking(level,pet,inbound),"player %d walks back to the public ridge"%i)
		# Park at the same altitude on the old road. A large test relocation
		# down to Lantern Town would deliberately trip normal fall recovery
		# and could return a hero to spawn during the next assertion.
		var park:=Vector2(36.0-7.0*float(i),-742.6)
		var floor:=floor_at(level,park)
		if not floor.is_empty():
			pet.global_position=floor.position+Vector3.UP*.20
			pet.velocity=Vector3.ZERO
			pet._unassisted_drop_start=INF
	c.set_physics_process(true)
	game.player(2).pet.set_physics_process(false)
	var shore_start:Vector3=LAND.SHORE[0]
	var shore_floor:=floor_at(level,Vector2(shore_start.x,shore_start.z))
	c.global_position=(shore_floor.get("position",shore_start) as Vector3)+Vector3.UP*.19
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for f in 8: await physics_frame
	check(await walking(level,c,shore,.65),"the shore spur can be walked and explored")
	var dry:=floor_at(level,Vector2(93.0,-808.0))
	before=int(contact.impact_count)
	if not dry.is_empty():
		c.global_position=(dry.position as Vector3)+Vector3.UP*.72
		c.velocity=Vector3.ZERO
		c._unassisted_drop_start=INF
		for i in 22: await physics_frame
	check(not dry.is_empty() and contact.impact_count==before,"dry snowy shore landing does not splash")
	c.global_position=Vector3(LAND.CENTER.x,LAND.LAKE_Y+.98,LAND.CENTER.y)
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for i in 32: await physics_frame
	check(contact.impact_count==before+1 and contact.last_surface==&"HighMountainLake",
		"a real player landing in the enlarged lake splashes once")
	print("HIGH LAKE ", "PASS" if misses==0 else "FAIL"," · ",checks," passed, ",misses," failed")
	game.queue_free()
	await process_frame
	quit(0 if misses==0 else 1)

func check_map_private(row: Dictionary) -> void:
	var at:Vector3=row.at
	if at.distance_to(LAND.HOME)<9.0:
		check(false,"no public map row located at hidden house")
