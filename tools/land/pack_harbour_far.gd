extends SceneTree
## Author from the exact real Harbour house orders and ordinary builder.
## Near assembly is performed only to record the actual piece decisions;
## save only original far render meshes. No physical descriptors are stored.
func _initialize():call_deferred("_run")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("user://") or not args[0].ends_with(".res") or FileAccess.file_exists(args[0]):quit(2);return
	var maker=load("res://scripts/buildings/building_maker.gd")
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var pieces=load("res://scripts/buildings/pieces.gd")
	var provider=load("res://scripts/world/harbour_house_far_bake.gd")
	var harbour=load("res://scripts/world/harbour_place.gd")
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var source:String=bake.source_context();var registry:String=bake._registry_context(pieces)
	if source.is_empty() or registry.is_empty():print("HARBOUR SOURCE IDENTITY unavailable");quit(1);return
	var rows:Dictionary={}
	var gen_ms:=0.0
	for house in harbour.HOUSES:
		var order:Dictionary=harbour.house_order(house);var plan:Dictionary=maker.roll(order)
		if not bake.pure(plan) or not plan.finishes.is_empty():continue
		var near=maker._put_together(plan,false)
		var near_digest:String=bake._digest(plan);var chosen:String=provider.chosen_signature(near.chosen)
		if chosen.is_empty():print("HARBOUR UNSUPPORTED CHOSEN ",house[0]);continue
		var start:=Time.get_ticks_usec()
		var far=maker._put_together(plan,true,null,near.chosen)
		var mesh:ArrayMesh=far.mesh(maker.finishes(plan),maker.kinds(plan),maker.surface(plan))
		gen_ms+=(Time.get_ticks_usec()-start)/1000.0
		var payload:Dictionary=bake._save_mesh(mesh,maker._bake_materials(plan))
		if payload.is_empty() or not bake.pure(plan):print("HARBOUR UNSUPPORTED FAR ",house[0]);continue
		rows[house[0]]={"near_order":near_digest,"chosen":chosen,"final_order":var_to_bytes(plan),"triangles":far.triangles(),"mesh":payload}
		print("HARBOUR PACK ",house[0]," far triangles=",far.triangles())
	if rows.is_empty():quit(1);return
	var engine:=Engine.get_version_info()
	var pack:=Resource.new()
	pack.set_meta("harbour_far",{"schema":maker.AUTHORED_FAR_SCHEMA,"source":source,"registry":registry,"engine_hash":engine.hash,"engine_string":engine.string,"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld,"rows":rows})
	if ResourceSaver.save(pack,args[0],ResourceSaver.FLAG_COMPRESS)!=OK or not ResourceLoader.get_dependencies(args[0]).is_empty():quit(1);return
	print("HARBOUR FAR PACK ",{"count":rows.size(),"source":source,"sha":FileAccess.get_sha256(args[0]),"far_generation_ms":gen_ms})
	quit(0)
