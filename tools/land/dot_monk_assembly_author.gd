extends SceneTree
var rows:Dictionary={}
func _initialize()->void:run.call_deferred()
func capture(order:Dictionary,id:String)->Node3D:
	var maker=load("res://scripts/buildings/building_maker.gd");var bake=load("res://scripts/buildings/assembly_bake.gd")
	var plan:Dictionary=maker.roll(order);var key:=var_to_str(plan);var node:Node3D=maker.make(order)
	var built:Dictionary=maker._kept.get(key,{}).duplicate(false);built.erase("cast");built.erase("hides")
	var final:Dictionary=node.get_meta("order")
	var payload:Dictionary=bake._pack(built,final,maker._bake_materials(final));print("MONK ASSEMBLY AUTHOR ",id," ok=",not payload.is_empty())
	if not payload.is_empty():rows[id]={"plan":bake._digest(plan),"payload":payload}
	return node
func run()->void:
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA":quit(3);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var halls=load("res://scripts/world/monk_halls.gd");var helper=load("res://scripts/world/monk_house_assembly.gd")
	var bake=load("res://scripts/buildings/assembly_bake.gd");var source:String=bake.source_context();var registry:String=bake._registry_context(load("res://scripts/buildings/pieces.gd"))
	if source.is_empty() or registry.is_empty():quit(4);return
	for house in halls.HOUSES:
		if house[0] in helper.IDS:
			var node=halls.house(house,halls.LAND.ground_y,capture);node.free()
	if not rows.has_all(helper.IDS):quit(2);return
	var pack:=Resource.new();pack.set_meta("monk_assembly",{"schema":bake.VERSION,"source":source,"engine":Engine.get_version_info().hash,"profile":[true,true,1],"registry":registry,"rows":rows})
	var err:=ResourceSaver.save(pack,helper.PATH,ResourceSaver.FLAG_COMPRESS);print("MONK ASSEMBLY SOURCE ",source," SAVE ",err);quit(0 if err==OK else 2)