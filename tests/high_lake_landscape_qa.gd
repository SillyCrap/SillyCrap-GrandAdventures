extends SceneTree
## Verify the integrated landscape in the real game, not an asset-only scene.
const LAND := preload("res://scripts/high_lake_landform.gd")
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print("PASS " if ok else "FAIL ",label)
	if ok:passed+=1
	else:failed+=1
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 10:await physics_frame
	var high=game.level.high
	var zone=high.get_node("HighLakeAdventure")
	var ridge=zone.get_node("HighLakeLayeredCliffDetails")
	var understory=zone.get_node("HighLakeWinterUnderstory")
	var near:MeshInstance3D=zone.get_node("HighLakePhotographicMassif")
	var far:MeshInstance3D=zone.get_node("HighLakeDistantSnowrange")
	check(near.position.x-far.position.x>160. and near.position.y-near.mesh.size.y*.5<145. and far.position.y-far.mesh.size.y*.5<145. and far.material_override.get_shader_parameter("winter_massif").get_width()>=4096,"two depth-separated high-resolution mountains are behind real terrain")
	check(ridge.get_meta("stratified_patches",0)>=7 and ridge.get_meta("cliff_detail_cells",0)>1000 and ridge.get_meta("seated_detail_assets",0)>=4,"cliff rock faces and anchored stone details installed")
	check(ridge.find_children("*","CollisionObject3D",true,false).is_empty() and understory.find_children("*","CollisionObject3D",true,false).is_empty(),"scenery adds no colliders to playable routes")
	var roots:PackedVector3Array=understory.get_meta("root_contacts",[])
	var sites:PackedVector4Array=understory.get_meta("understory_sites",[])
	var bad:=0
	for contact:Vector3 in roots:
		var g:float=high.land_face_y(contact.x,contact.z)
		if contact.y>g+.002 or contact.y<g-.12 or g<LAND.LAKE_Y+.22 or LAND.footway(Vector2(contact.x,contact.z)).x<3.39:bad+=1
	check(sites.size()>=70 and roots.size()>=300 and bad==0,"winter undergrowth rooted on dry ground and outside footways")
	var rail:Node3D=game.level.get_node("JadeMine/JadeiteExchange/HighLakeUndercrossingRail")
	check(rail.get_meta("open_trestle_braced_bays",0)>=4,"lower wooden rail trestle has cross-braced structural bays")
	var mist=zone.get_node("GrandMeltwaterFace/BridgewardMist")
	check(absf(mist.position.y-LAND.TOE_Y)<1.0,"bridgeward mist originates above the raised water feeder")
	var bridge=zone.get_node("LakeInletBridge")
	var gates=bridge.get_node("HighLakeGateWoodStoneAndRoofDetail")
	check(gates.get_meta("gate_towers_detailed",0)==2 and gates.get_meta("roof_tiers_detailed",0)==3 and gates.get_meta("roof_eave_bells",0)==12 and gates.find_children("*","CollisionObject3D",true,false).is_empty(),"both gates receive roof and stone detailing without narrowing walkway")
	var z:float=(LAND.BRIDGE_SOUTH.z+LAND.BRIDGE_NORTH.z)*.5
	var deck:float=LAND.BRIDGE_SOUTH.y
	var edge:=Vector3(LAND.bridge_center_x(z)+3.03,deck,z)
	var clean:=Vector3(LAND.bridge_center_x(z),deck,z)
	bridge.stamp_if_snow(edge,.18,.89,.43)
	bridge.stamp_if_snow(clean,.18,.89,.43)
	check(bridge._deck_tracks.packed_at(edge)>.12 and bridge._deck_tracks.packed_at(clean)<.04,"sculpted parapet snow retains footprints without muddying clear stone lane")
	var shops=zone.get_node("HighLakeSnowJungleShops")
	var craft=shops.get_node("HighLakeMarketCarpentryAndCraft")
	check(craft.get_meta("permanent_facades_detailed",0)==8 and craft.get_meta("booths_detailed",0)==4 and craft.get_meta("seated_market_bearings",0)>=28 and craft.find_children("*","CollisionObject3D",true,false).is_empty() and shops.get_meta("priced_counter_count",0)==12,"all twelve shop faces keep their counters and use grounded decorative architecture")
	var retired:=true
	for point:Vector2 in [Vector2(-58.,-784.),Vector2(-52.,-778.),Vector2(-59.2,-851.),Vector2(-53.,-861.)]:
		retired=retired and LAND.retired_road_mask(point)>.90 and LAND.trail_ink(point)<.06 and high._trail_wear(point.x,point.y)<.12
	var active:=true
	for point:Vector2 in [Vector2(-36.5,-754.),Vector2(-23.5,-777.8),Vector2(-43.,-765.),Vector2(-40.6,-876.)]:
		active=active and LAND.retired_road_mask(point)<.02 and LAND.trail_ink(point)>.45
	check(retired and active,"retired routes lose misleading terrain paint while new market road and Bear road remain marked")
	print("LANDSCAPE ",passed," passed / ",failed," failed; rooted sites ",sites.size()," roots ",roots.size(),"; cliff cells ",ridge.get_meta("cliff_detail_cells",0),"; trestle bays ",rail.get_meta("open_trestle_braced_bays",0))
	quit(1 if failed else 0)
