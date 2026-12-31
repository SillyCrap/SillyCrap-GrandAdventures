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
	func install_monk_folk(_f):installs+=1
func check(ok:bool,label:String):
	count+=1
	if not ok:failures+=1
	print("MONK CHECK ", "PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func count_shapes(n:Node)->int:
	var total=1 if n is CollisionShape3D and not n.disabled else 0
	for c in n.get_children():total+=count_shapes(c)
	return total
func pads(n:Node3D)->PackedVector3Array:return CHECK._seat_pads(n.get_world_3d().direct_space_state,Vector3(-78.4,70.27,-429.2),{})
func house_signature(h:Node3D)->Array:
	var data:Array=[h.transform,h.get_meta("order"),h.get_meta("size"),h.get_meta("sockets"),h.get_meta("triangles")]
	for m in h.find_children("*","MeshInstance3D",true,false):
		if not m.mesh is ArrayMesh:continue
		var arrays:Array=[];var mats:Array=[]
		for i in m.mesh.get_surface_count():
			arrays.append(m.mesh.surface_get_arrays(i));var mat:Material=m.get_active_material(i)
			mats.append([mat.get_class(),mat.resource_path,mat.shader.resource_path if mat is ShaderMaterial and mat.shader else ""] if mat else [])
		data.append([("" if str(m.name).begins_with("@") else str(m.name)),m.transform,m.visible,m.cast_shadow,m.visibility_range_begin,m.visibility_range_end,m.custom_aabb,arrays,mats])
	for c in h.find_children("*","CollisionShape3D",true,false):
		var q:Shape3D=c.shape
		var a=q.size if q is BoxShape3D else q.points if q is ConvexPolygonShape3D else q.get_faces() if q is ConcavePolygonShape3D else q.get_class()
		data.append([("" if str(c.name).begins_with("@") else str(c.name)),c.transform,c.disabled,a])
	return data
func run():
	await process_frame
	print("MONK QA user data: ",OS.get_user_data_dir())
	if not OS.get_user_data_dir().ends_with("GA-Dot-20261231-QA"):quit(3);return
	CHECK=load("res://scripts/upper_route_checkpoints.gd");PLACE=load("res://scripts/world/monk_place.gd")
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var home=load("res://scripts/world/stump_home.gd").FIRE
	var interest={"fresh_local":true,"points":[home]}
	var host:=Host.new();host.name="Main";root.add_child(host)
	host.folk=FolkProbe.new();host.add_child(host.folk)
	for i in 5:
		var pet:=SeatProbe.new();host.add_child(pet);pet.position=home;host.pets.append(pet)
	check("--qa-monk-assembly" in OS.get_cmdline_user_args(),"explicit assembly QA activation")
	check(PLACE.may_defer(interest),"actual Fresh eligible")
	check(not PLACE.may_defer({}),"unknown mode eager")
	check(not PLACE.may_defer({"fresh_local":false,"points":[home]}),"LAN/signed other mode not silently admitted")
	for i in 5:
		var points:Array=[home,home,home,home,home];points[i]=Vector3(-78.4,70.27,-429.2)
		check(not PLACE.may_defer({"ordinary_continue":true,"points":points}),"nearby saved seat %d forces exact eager"%i)
	var p:Node3D=PLACE.new().prepare(null,null,interest);host.add_child(p)
	check(not p.is_resident() and is_instance_valid(p._vista) and p._vista.get_child_count()>0,"actual native far geometry cold")
	check(p.made.keys().size()==2 and is_instance_valid(p.meditation_guru),"original big trees/Guru eager, halls and grove absent")
	await physics_frame;await physics_frame
	var before:=pads(p);check(before.size()==5,"original five physical seat pads available while cold")
	var cold_shapes:=count_shapes(p)
	var expected_vista=p._vista.get_child_count() if is_instance_valid(p._vista) else 0
	var budget=load("res://scripts/world_budget.gd").tidy(p,true)
	check(is_instance_valid(p._vista) and p._vista.get_child_count()==expected_vista,"actual startup WorldBudget keeps exact vista")
	host.pets[4].position=Vector3(289,90,-429)
	check(p._interest(host,PLACE.ASSEMBLY_LEAD) and not p._interest(host,PLACE.PREFETCH_LEAD),"assembly request precedes scene prefetch for seat 5")
	var cache=p._assembly;p._process(.25)
	var deadline:=Time.get_ticks_msec()+5000
	while not cache.poll() and Time.get_ticks_msec()<deadline:await process_frame
	check(cache._rows.size()==5 and not is_instance_valid(p._stage),"five actual original assembly rows asynchronously ready without partial scene")
	host.pets[4].position=Vector3(225,90,-429)
	check(p._interest(host,PLACE.PREFETCH_LEAD) and not p._interest(host,PLACE.ADMIT_LEAD),"actual fifth seat triggers prefetch not admission")
	p._advance(host,false)
	check(is_instance_valid(p._stage) and not p.is_resident() and host.folk.installs==0 and count_shapes(p)==cold_shapes,"fifth seat prefetch builds behind tree, no partial collision")
	host.pets[4].position=Vector3(170,90,-429)
	check(p._interest(host,PLACE.ADMIT_LEAD),"actual fifth seat independently triggers admission")
	p._advance(host,true)
	check(p.is_resident() and not is_instance_valid(p._stage) and host.folk.installs==1,"fifth seat wake publishes complete original owner")
	await physics_frame;await physics_frame
	check(pads(p)==before,"all checkpoint pads exactly unchanged after original owner returns")
	check(p.made.has("MoonBridge") and p.made.has("QuietGong") and p.made.has("Giggles") and p.made.has("Flags") and p.made.has("Hive0"),"original authored stable made references")
	check(count_shapes(p)>cold_shapes,"more actual support, no proxies masquerade as bodies")
	check(cache.hits==5 and cache.misses==0,"five authorized exact original assemblies used")
	var signatures:Dictionary={}
	for id in cache.IDS:
		check(p.made[id].has_meta("monk_native_assembly"),"native assembly identity "+id);signatures[id]=house_signature(p.made[id])
	var count_full=count_shapes(p)
	var saved_keys=p.made.keys()
	p.free()
	var ref:Node3D=PLACE.new().build(null,true);host.add_child(ref)
	await physics_frame;await physics_frame
	load("res://scripts/world_budget.gd").tidy(ref,true)
	for id in signatures:
		var a:Array=house_signature(ref.made[id]);var b:Array=signatures[id]
		if a!=b:
			print("MONK DIFF ",id," size ",a.size(),"/",b.size())
			for i in mini(a.size(),b.size()):
				if a[i]!=b[i]:
					print("MONK DIFF ENTRY ",i," kind ",type_string(typeof(a[i])))
					if i>=5 and a[i] is Array and b[i] is Array and a[i].size()==b[i].size():
						for j in a[i].size():
							if a[i][j]!=b[i][j]:print("MONK DIFF FIELD ",j," kind ",type_string(typeof(a[i][j]))," values ",str(a[i][j]).left(100)," / ",str(b[i][j]).left(100))
					else:print(str(a[i]).left(300)," / ",str(b[i]).left(300))
					break
		check(a==b,"exact original near/far mesh arrays, material identity, transforms, sockets and collision descriptors "+id)
	check(count_shapes(ref)==count_full,"exact original native collision shape count")
	check(pads(ref)==before,"separate exact original source identical five pads")
	check(ref.made.keys().size()==saved_keys.size() and saved_keys.all(func(k):return ref.made.has(k)),"source made registry exact")
	load("res://scripts/buildings/building_maker.gd")._kept.clear();var fallback=load("res://scripts/world/monk_house_assembly.gd").new();var hall=load("res://scripts/world/monk_halls.gd");var original=hall.house(hall.HOUSES[0],hall.LAND.ground_y,fallback.build);load("res://scripts/world_budget.gd").tidy(original,true);check(not original.has_meta("monk_native_assembly") and house_signature(original)==signatures.Hall,"missing request falls back to exact original Hall");original.free()
	var folk=load("res://scripts/folk.gd").new();folk.main=host
	folk.install_monk_folk(ref)
	check(folk.all.size()==17 and folk.by_name.size()==17 and folk.by_name.has("The Statue Champion") and ref.made.has("Shush") and ref.made.has("Leaves"),"real original Folk installer creates all 17 named originals and linked mechanisms")
	folk.install_monk_folk(ref)
	check(folk.all.size()==17,"real original Folk duplicate guard");folk.free()
	print("MONK RESULT ",count-failures,"/",count," physical shapes ",cold_shapes," -> ",count_full)
	host.queue_free();await process_frame;await process_frame;quit(0 if failures==0 else 1)
