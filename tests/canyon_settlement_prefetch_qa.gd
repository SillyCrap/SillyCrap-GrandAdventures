extends SceneTree
## Native ordinary mobile start: exact source vista, all original support
## kept eager except the single coupled settlement, fifth-seat wakeup,
## original pad registration and idempotent resident publication.
class Seat extends Node3D:
	var roster_dormant:=false
class FolkProbe extends Node:
	var installs:=0
	func install_canyon_folk(_site):installs+=1
class Host extends Node3D:
	var level:Node3D
	var folk:Node
	var seats:Array=[]
	func all_pets()->Array:return seats
	func is_playing()->bool:return true
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
	else:print("PASS ",label)
func _count(node:Node,klass:String)->int:
	var n:=int(node.is_class(klass))
	for c in node.get_children():n+=_count(c,klass)
	return n
func _run()->void:
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var place_script=load("res://scripts/world/canyon_place.gd")
	var interest_script=load("res://scripts/world/spawn_region_interest.gd")
	var fresh:Dictionary=interest_script.select({},{"kind":"adventure","data":{"fresh":true,"host":false}},true)
	check(fresh.get("fresh_local",false) and place_script.may_defer(fresh),"actual fresh local home can defer")
	check(not place_script.may_defer({}) and not place_script.may_defer({"fresh_local":true,"points":[]}),"unknown or absent interest stays eager")
	check(not place_script.may_defer({"fresh_local":true,"points":[Vector3.INF]}),"nonfinite centre stays eager")
	var five:=PackedVector3Array()
	for i in 5:five.append(fresh.points[0]+Vector3(i,0,0))
	check(place_script.may_defer({"ordinary_continue":true,"points":five}),"verified five far save centres may defer")
	for i in 5:
		var nearby:=five.duplicate();nearby[i]=Vector3(-5,900,-123)
		check(not place_script.may_defer({"ordinary_continue":true,"points":nearby}),"save seat %d alone in horizontal interest forces eager"%[i+1])
	check(not place_script.may_defer({"schema":1,"points":fresh.points,"stream":true}),"certified/unknown stream interest never gets this ordinary deferral")
	var lower=load("res://scripts/world/lower_slopes.gd")
	var cache=load("res://tools/land/region_bake_cache.gd").new()
	check(cache.fresh_live_plan("canyon",FileAccess.get_sha256(lower.FILE))!=null,"real current seam plan")
	var host:=Host.new();host.name="Main";root.add_child(host)
	var level=load("res://scripts/level.gd").new();host.level=level;host.add_child(level)
	host.folk=FolkProbe.new();host.add_child(host.folk)
	for point in five:
		var seat:=Seat.new();host.add_child(seat);seat.global_position=point;host.seats.append(seat)
	level.snow_mat=load("res://scripts/mats.gd").world_powder_shell()
	var start:=Time.get_ticks_usec()
	level._build_canyon(fresh)
	var cold=level.canyon
	print("COLD_BUILD_US ",Time.get_ticks_usec()-start)
	check(is_instance_valid(cold) and not cold.is_resident() and cold.cold_checkpoint_sites().size()==3,"actual MountainLevel cold construction path")
	check(is_instance_valid(cold._vista) and cold._vista.get_child_count()>0,"authentic compatible baked far vista")
	check(_count(cold._vista,"CollisionObject3D")==0,"vista grants no physical authority")
	check(cold._vista.get_meta("identity",{})==cold.vista_identity(),"exact authored view identity")
	fine.lite=false
	check(cold._load_vista()==null,"wrong quality refuses the optional vista")
	fine.lite=true
	check(not cold.made.has("Bridges") and not cold.made.has("Balcony") and not cold.made.has("Foundry"),"entire coupled cluster cold")
	var solids:Dictionary={}
	for key in ["ice","falls","jam","cave_a","cave_b","needle","pillar"]:
		var n:Node3D=cold.made.get(key)
		check(is_instance_valid(n) and n.get_child(0) is CollisionShape3D and n.get_child(0).shape!=null,"eager exact original solid "+key)
		if is_instance_valid(n):solids[key]=n.get_instance_id()
	var ice_id:int=level.ice.get_instance_id()
	var boulder_id:int=level.boulder.get_instance_id()
	var nugget_id:int=level.pillar_treat.get_instance_id()
	var pot_count:=0
	for n in cold.get_children():if n.get_script()!=null and n.get_script().resource_path=="res://scripts/props/honey.gd":pot_count+=1
	check(pot_count==place_script.POTS.size(),"every original honey pot constructed before any save restore")
	var host_folk=host.folk
	var original_count:=_count(cold,"CollisionShape3D")
	print("COLD_COUNTS ",_count(cold,"Node")," nodes / ",original_count," collision shapes")
	for i in 3:await physics_frame
	check(not cold._building and not cold.is_resident(),"all five far seats leave cluster cold")
	check(not cold._ladder_attempted and not ResourceLoader.has_cached(place_script.LADDER_PATH),"real cold fresh home does not request ladders")
	host.seats[4].global_position=Vector3(-250,20,-123)
	for i in 120:
		await process_frame
		if cold._ladder_scene!=null:break
	check(cold._ladder_scene!=null and not cold._building and not cold.is_resident(),"fifth seat in prefetch-only buffer loads asset but no physical publication")
	host.seats[4].global_position=Vector3(0,20,-123)
	var wake_tick:=Time.get_ticks_usec()
	for i in 600:
		await process_frame
		if cold.is_resident() and not cold._building:break
	print("WAKE_US ",Time.get_ticks_usec()-wake_tick)
	check(cold.is_resident() and not cold._building,"fifth seat wakes one complete cluster")
	check(cold.cold_checkpoint_sites().is_empty() and not is_instance_valid(cold._vista),"complete cluster replaces far vista")
	check(host_folk.installs==1,"folk installed exactly once after actual pads")
	for key in ["Bridges","YurtBridge","FoundryBridge","Balcony","Landing","Halfway","Round","OnUp","Foundry","Lodge","Stage"]:
		check(is_instance_valid(cold.made.get(key)),"original coupled live support "+key)
	check(cold.made.RopeLadder.get_node("Near").mesh.resource_path.begins_with(place_script.LADDER_PATH) and cold._ladder_scene==null,"native prefetch consumed in actual original settlement path")
	check(level.bridge==cold.made.YurtBridge,"original gameplay bridge reference restored")
	check(level.ice.get_instance_id()==ice_id and level.boulder.get_instance_id()==boulder_id and level.pillar_treat.get_instance_id()==nugget_id,"saved gameplay objects not recreated")
	for key in solids:check(cold.made[key].get_instance_id()==solids[key],"sculpted original never detached "+key)
	check(_count(cold,"CollisionShape3D")>original_count,"actual settlement collision publication")
	print("WARM_COUNTS ",_count(cold,"Node")," nodes / ",_count(cold,"CollisionShape3D")," collision shapes")
	for name_ in ["SouthBankSurveyFire","NorthBankSurveyFire","ChasmBellTowerFire"]:
		var fire=level.get_node_or_null(name_)
		check(is_instance_valid(fire) and fire.seat_pads.size()==5,"actual five-pad survey "+name_)
	for i in 8:await process_frame
	check(host_folk.installs==1,"normal repeated processing does not duplicate group")
	print("CANYON DEFER QA ",checks-fails,"/",checks)
	host.free();quit(0 if fails==0 else 1)
