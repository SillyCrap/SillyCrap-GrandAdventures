extends SceneTree
## Derive the original far rendering assets from actual Jade/Bog placement
## orders, using the original builder, never physical streaming authority.
func _initialize():call_deferred("_run")
func _run()->void:
	await process_frame
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("user://") or not args[0].ends_with(".res") or FileAccess.file_exists(args[0]):quit(2);return
	var maker=load("res://scripts/buildings/building_maker.gd")
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var pieces=load("res://scripts/buildings/pieces.gd")
	var shared=load("res://scripts/world/harbour_house_far_bake.gd")
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var source:String=bake.source_context();var registry:String=bake._registry_context(pieces)
	if source.is_empty() or registry.is_empty():quit(1);return
	var rows:Dictionary={}
	for region in ["jade","bog"]:
		var town=load("res://scripts/world/"+region+"_town.gd")
		var land=load("res://scripts/world/"+region+"_land.gd")
		for house in town.HOUSES:
			var order:Dictionary=town.house_order(house,land.ground_y).order
			var plan:Dictionary=maker.roll(order)
			if not bake.pure(plan) or not plan.finishes.is_empty():continue
			var near=maker._put_together(plan,false)
			var near_digest:String=bake._digest(plan);var chosen:String=shared.chosen_signature(near.chosen)
			if chosen.is_empty():print("UNSUPPORTED CHOSEN ",house[0]);continue
			var far=maker._put_together(plan,true,null,near.chosen)
			var mesh:ArrayMesh=far.mesh(maker.finishes(plan),maker.kinds(plan),maker.surface(plan))
			var payload:Dictionary=bake._save_mesh(mesh,maker._bake_materials(plan))
			if payload.is_empty() or not bake.pure(plan):print("UNSUPPORTED FAR ",house[0]);continue
			rows[region+":"+house[0]]={"near_order":near_digest,"chosen":chosen,"final_order":var_to_bytes(plan),"triangles":far.triangles(),"mesh":payload}
			print("JADE_BOG_PACK ",region,":",house[0]," far triangles=",far.triangles())
	if rows.is_empty():quit(1);return
	var engine:=Engine.get_version_info()
	var pack:=Resource.new()
	pack.set_meta("jade_bog_far",{"schema":maker.AUTHORED_FAR_SCHEMA,"source":source,"registry":registry,"engine_hash":engine.hash,"engine_string":engine.string,"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld,"rows":rows})
	if ResourceSaver.save(pack,args[0],ResourceSaver.FLAG_COMPRESS)!=OK or not ResourceLoader.get_dependencies(args[0]).is_empty():quit(1);return
	print("JADE_BOG_FAR_PACK ",{"count":rows.size(),"source":source,"sha":FileAccess.get_sha256(args[0])})
	quit(0)