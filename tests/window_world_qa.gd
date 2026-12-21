extends SceneTree
## Resolve panes from the actual live map at split-screen startup, rather
## than counting calls to a template that might never be instantiated.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	game.start(1)
	for i in 10:
		await physics_frame
	var mat:Material=load("res://scripts/visual/window_rooms.gd").material()
	var buildings:=0
	var panes:=0
	var families:Dictionary={}
	for n in game.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=n
		if not mesh.mesh:
			continue
		for surface in mesh.mesh.get_surface_count():
			if mesh.get_active_material(surface)!=mat and mesh.name not in [&"RecessedClosedGlass",&"RecessedGalleryGlass"]:
				continue
			buildings+=1
			var arrays:=mesh.mesh.surface_get_arrays(surface)
			panes+=arrays[Mesh.ARRAY_VERTEX].size()/6
			var label:=String(mesh.get_parent().name)
			if mesh.name=="RecessedGalleryGlass":
				label="Pagoda galleries"
			elif mesh.name.begins_with("BatchedStoneAndOak"):
				label="Wind-Bell"
			elif label.begins_with("Market_"):
				label="Lantern market"
			elif label.begins_with("Jade"):
				label="Jade River"
			elif label.begins_with("@"):
				label="Shared home / shelter"
			families[label]=int(families.get(label,0))+1
	var dressing:Node=game.get("dressing")
	for tag in ["Kit_house_sunny","Kit_house_sunny_tall"]:
		var kit:=dressing.find_child(tag,false,false) as Node3D
		assert(kit and kit.get_child(0).has_node("SharedClosedInterior"),"Missed live Jade outskirts house: "+tag)
	var day=game.day
	day.set_process(false)
	day.t=0.
	day._apply()
	var baseline:float=day._last_glass
	day.t=.50
	day._apply()
	var dusk:float=day._last_glass
	day.t=.75
	day._apply()
	print("WINDOW WORLD ",buildings," batches / ",panes," panes; ",JSON.stringify(families),
		" sun ",baseline," → ",dusk," → ",day._last_glass)
	if buildings<20 or panes<40 or game.player(1)==null or game.player(2)==null or baseline>=.20 or dusk<.99 or absf(day._last_glass-baseline)>.02:
		quit(1)
		return
	game.queue_free()
	await process_frame
	quit()
