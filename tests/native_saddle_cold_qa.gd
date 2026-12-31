extends SceneTree
var PLACE
var CHECK
var count:=0
var failures:=0
class SeatProbe extends Node3D:
	var roster_dormant:=false
class Host extends Node3D:
	var guest:=false
	var players:Array=[]
	var folk:Node
	var pets:Array=[]
	func is_playing()->bool:return true
	func all_pets()->Array:return pets
class FolkProbe extends Node:
	var installs:=0
	func install_saddle_folk(_f):installs+=1
func check(ok:bool,label:String):
	count+=1
	if not ok:failures+=1
	print("SADDLE CHECK ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func count_shapes(n:Node)->int:
	var total=1 if n is CollisionShape3D and not n.disabled else 0
	for c in n.get_children():total+=count_shapes(c)
	return total
func all_pads(n:Node3D)->Dictionary:
	var out={}
	var space=n.get_world_3d().direct_space_state
	for row in CHECK.SITES:
		if not row[3] in ["lantern_pass","wind_bell","carl_terrace","gomez_stop"]:continue
		var point=CHECK._floor_at(space,row[1],.78)
		var pad_center=row[4] if row.size()>4 else row[1]
		out[row[3]]=[point.get("position",Vector3.INF),CHECK._seat_pads(space,pad_center,CHECK.PAD_NUDGES.get(row[3],{}),CHECK.PAD_LAYOUTS.get(row[3],CHECK.FIVE_FEET))]
	return out
func run():
	await process_frame
	if not OS.get_user_data_dir().ends_with("GA-Dot-20261231-QA"):quit(3);return
	root.mode=Window.MODE_MINIMIZED;root.disable_3d=true
	CHECK=load("res://scripts/upper_route_checkpoints.gd");PLACE=load("res://scripts/world/saddle_place.gd")
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var home=load("res://scripts/world/stump_home.gd").FIRE
	var interest={"fresh_local":true,"points":[home]}
	var host:=Host.new();host.name="Main";root.add_child(host)
	host.folk=FolkProbe.new();host.add_child(host.folk)
	for i in 5:
		var pet:=SeatProbe.new();host.add_child(pet);pet.position=home;host.pets.append(pet)
	check(PLACE.may_defer(interest),"actual Fresh eligible")
	check(not PLACE.may_defer({}),"unknown mode eager")
	check(not PLACE.may_defer({"fresh_local":false,"points":[home]}),"LAN/signed other mode not silently admitted")
	for i in 5:
		var points:Array=[home,home,home,home,home];points[i]=Vector3(-97,96.9,-551.2)
		check(not PLACE.may_defer({"ordinary_continue":true,"points":points}),"nearby saved seat %d forces exact eager"%i)
	var p:Node3D=PLACE.new().prepare(null,null,interest);host.add_child(p)
	check(not p.is_resident() and is_instance_valid(p._vista) and p._vista.get_child_count()==117,"actual native far geometry cold")
	var sky_count:=0
	if is_instance_valid(p._vista):
		for v in p._vista.get_children():
			if v is MultiMeshInstance3D and v.multimesh.instance_count>1 and v.multimesh.get_instance_transform(0)!=v.multimesh.get_instance_transform(1) and v.material_override is ShaderMaterial and "TIME" in v.material_override.shader.code:sky_count+=1
	check(sky_count==4,"four original live GPU shader-time lantern batches with actual distinct native transforms")
	check(p.made.has("Crag") and p.made.has("Ferry") and p.made.has("TeaHouse") and not p.made.has("Fort"),"original dynamic ferry/tea/crag kept while town and fort cold")
	var ferry=p.made.get("Ferry");var tea=p.made.get("TeaHouse");var deck=ferry.deck.get_instance_id() if is_instance_valid(ferry) else 0
	var ferry_way:Array=[]
	if is_instance_valid(ferry):
		for i in ferry._way.point_count:ferry_way.append(ferry._way.get_point_position(i))
	await physics_frame;await physics_frame
	var before:=all_pads(p)
	check(before.size()==4 and before.values().all(func(q):return q[0].is_finite() and q[1].size()==5),"all four original checkpoint floors and twenty pads while cold")
	var cold_shapes:=count_shapes(p)
	load("res://scripts/world_budget.gd").tidy(p,true)
	check(is_instance_valid(p._vista) and p._vista.get_child_count()==117,"startup WorldBudget keeps exact native far scene")
	host.pets[4].position=Vector3(155,90,-550)
	check(p._interest(host,PLACE.PREFETCH_LEAD) and not p._interest(host,PLACE.ADMIT_LEAD),"actual fifth seat triggers prefetch only")
	p._advance(host,false)
	check(is_instance_valid(p._stage) and not p.is_resident() and host.folk.installs==0 and count_shapes(p)==cold_shapes,"fifth seat early work stays detached")
	host.pets[4].position=Vector3(100,90,-550)
	check(p._interest(host,PLACE.ADMIT_LEAD),"actual fifth seat independently triggers admission")
	p._advance(host,true)
	check(p.is_resident() and not is_instance_valid(p._stage) and host.folk.installs==1,"fifth seat admits complete original owner once")
	await physics_frame;await physics_frame
	check(all_pads(p)==before,"all four checkpoint floors and twenty pads remain exactly unchanged")
	check(p.made.has("Fort") and p.made.has("WishDesk") and p.made.has("WishPost0") and p.made.has("Sky"),"original authored stable identities")
	check(p.made.Ferry==ferry and p.made.TeaHouse==tea and ferry.deck.get_instance_id()==deck,"same real moving transport owners and native deck")
	var later:Array=[]
	for i in ferry._way.point_count:later.append(ferry._way.get_point_position(i))
	check(later==ferry_way and later.size()>2,"exact original physical ferry route remains")
	check(count_shapes(p)>cold_shapes,"complete original support, no vista collision")
	var count_full=count_shapes(p);var saved_keys=p.made.keys()
	p.free()
	var ref:Node3D=PLACE.new().build(null,true);host.add_child(ref)
	await physics_frame;await physics_frame
	check(count_shapes(ref)==count_full,"independent original eager exact native collision count")
	check(all_pads(ref)==before,"independent original eager exact checkpoint floors and pads")
	check(ref.made.keys().size()==saved_keys.size() and saved_keys.all(func(k):return ref.made.has(k)),"original complete made registry")
	var folk=load("res://scripts/folk.gd").new();folk.main=host
	var source=load("res://scripts/world/saddle_folk.gd")
	for d in [["Innkeeper Bo","ram",1.1,"ram",.9],["Lantern Seller Mei","rat",.95,"rat",1.1],["Old Wen","gomez",1.15,"gomez",.75],["Ping Ping","ratkid",.58,"rat",1.5],["Peddler Tso","belton",1.3,"belton",.9],["Auntie Lu","ram",1.0,"ram",1.2]]:
		folk._add({"name":d[0],"role":"pass","model":d[1],"height":d[2],"at":source.home(d[0]),"voice":d[3],"pitch":d[4],"roam":5.0,"speed":.9})
	folk.install_saddle_folk(ref)
	var actor_count:int=folk.all.size()
	check(actor_count==6+7+source.COWS.size() and folk.by_name.has("The Wish Clerk") and ref.made.has("Deaf") and folk.by_name["The Tea Keeper"].deck==ref.made.TeaHouse.deck,"real original residents and linked bell/tea deck")
	folk.install_saddle_folk(ref)
	check(folk.all.size()==actor_count,"real original Folk duplicate guard");folk.free()
	print("SADDLE RESULT ",count-failures,"/",count," physical shapes ",cold_shapes," -> ",count_full," actors=",actor_count)
	host.free();quit(0 if failures==0 else 1)
