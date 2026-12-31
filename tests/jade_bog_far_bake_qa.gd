extends "res://tests/harbour_far_bake_qa.gd"
## Independent original/cached native town builds (not just sample orders).
func run()->void:
	await process_frame
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA" and OS.get_environment("XDG_DATA_HOME").is_empty():quit(3);return
	MAKER=load("res://scripts/buildings/building_maker.gd")
	BAKE=load("res://scripts/buildings/assembly_bake.gd")
	FINE=load("res://scripts/visual/how_fine.gd")
	FAR=load("res://scripts/world/jade_bog_house_far_bake.gd")
	FINE.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var reference:bool="--qa-jade-bog-far-reference" in OS.get_cmdline_user_args()
	var records:Dictionary={}
	var owners:Array=[]
	for region in ["jade","bog"]:
		var town=load("res://scripts/world/"+region+"_town.gd")
		var land=load("res://scripts/world/"+region+"_land.gd")
		var owner:=Node3D.new();owner.name=region
		var made:Dictionary=town.build(owner,land.ground_y)
		owners.append([owner,made,town.HOUSES])
		for house in town.HOUSES:
			var n:Node3D=made[house[0]]
			records[region+":"+house[0]]=stamp(n)
		var names:=made.keys()
		records[region+":owner"]={"names":hash_data(names),"sockets":hash_data(made.values().map(func(node):return [node.name,node.transform,node.get_meta("sockets",{})]))}
		if region=="jade":
			check(made.has_all(["Walls","GateHouse","Bakery","FixAHoof","Bookstall","BootShop","Streets"]) and made.Streets.has_node("GateStreet"),"real opening preflight owner keys and GateStreet remain installed")
		else:
			check(made.has_all(["HoneyPotExchange","TeaStall","ToadstoolTeahouse","CaveWalk","PagodaDock","RopeBridge"]),"real Bog retail/dock/route owners remain installed")
	if reference:
		var f:=FileAccess.open("user://jade_bog_far_reference.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(records));f.close()
		check(FAR.stats().hits==0,"reference ordinary near and far assembly")
	else:
		var f:=FileAccess.open("user://jade_bog_far_reference.json",FileAccess.READ)
		if not check(f!=null,"separate original native reference exists"):quit(1);return
		var previous=JSON.parse_string(f.get_as_text());f.close()
		for key in records:
			check(previous.has(key) and same_stamp(records[key],previous[key]),"exact original native meshes/physics/doors/sockets/placement "+key)
		check(FAR.stats().hits==25 and FAR.stats().misses==0,"all 25 actual ordinary Jade/Bog far builds reused")
		check(FAR._rows.is_empty(),"consumed compressed mesh rows not retained")
		for group in owners:root.add_child(group[0])
		for i in 3:await physics_frame
		var support:=0
		for group in owners:
			for house in group[2]:
				var n:Node3D=group[1][house[0]]
				var body=n.get_node_or_null("Body") as StaticBody3D
				if not body:continue
				check(PhysicsServer3D.body_get_shape_count(body.get_rid())==int(records[str(group[0].name)+":"+house[0]].shape_count),"registered original shapes "+str(group[0].name)+":"+house[0])
				for child in body.get_children():
					if not child is CollisionShape3D or child.disabled or not child.shape is BoxShape3D:continue
					var box:BoxShape3D=child.shape
					var up:Vector3=child.global_transform.basis.y.normalized()
					if box.size.x<1.3 or box.size.z<1.3 or box.size.y>1.0 or up.y<0.95:continue
					var at:Vector3=child.global_transform*Vector3(0.0,box.size.y*.5,0.0)
					var q:=PhysicsRayQueryParameters3D.create(at+up*.35,at-up*.25,body.collision_layer)
					if body.get_world_3d().direct_space_state.intersect_ray(q).get("collider")!=body:continue
					support+=1;break
		check(support>=5,"five distinct original native body support rays")
		FINE.lite=false
		check(not FAR.for_house("jade","GateHouse").is_valid(),"other profile retains ordinary path")
	for group in owners:group[0].free()
	print("JADE_BOG_FAR_QA ",good,"/",good+bad," ",FAR.stats())
	quit(1 if bad else 0)