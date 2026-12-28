extends SceneTree
const TRAVEL=preload("res://scripts/narrator_daughter_travel.gd")
func _initialize():run.call_deferred()
func run():
	var towns=load("res://scripts/narrator_daughter_towns.gd")
	var map=load("res://scripts/exploration_map.gd").new()
	for y in [159.,167.,175.,183.,191.]:
		assert(towns.town_at(map,Vector3(-24,y,-704))=="haunted_mansion")
	assert(towns.town_at(map,Vector3(-24,100,-704)).is_empty())
	var d=load("res://scripts/narrator_daughter.gd").new()
	root.add_child(d);d.set_physics_process(false)
	assert(d.available)
	d.body.position=Vector3(-24,159,-704);d.body.show()
	d.travel.town="haunted_mansion";d.seen_town="haunted_mansion";d.travel.phase=TRAVEL.Phase.PRESENT
	var body_id:int=d.body.get_instance_id()
	var start:Vector3=d.body.global_position
	var count:=6
	for form in ["son","daughter","son","daughter"]:
		d.mansion_wait=.01
		assert(d._tick_mansion_glitch(.04))
		assert(d.mansion_glitch>=0. and d.glitch_active and not d.shadow_active and not d.ink_fx.visible and d.current_form!=form)
		assert(not d.story_claim("story",start))
		for i in 40:
			d._tick_mansion_glitch(.02)
			if d.mansion_glitch<0.:break
		assert(d.current_form==form and d.model.scene_file_path.contains("narrator_"+form))
		assert(d.mansion_wait>=7. and d.mansion_wait<=13.)
		assert(d.body.get_instance_id()==body_id and d.body.global_position==start and d.body.visible)
		assert(d.travel.phase==TRAVEL.Phase.PRESENT and d.travel.departures==0 and not d.shadow_active and not d.glitch_active and d.pending_model.is_empty())
		assert(d.anim.has_animation("salute") and d.anim.has_animation("walk"))
		count+=8
		await process_frame
	assert(d.mansion_scene_cache.size()==2)
	count+=1
	d.mansion_wait=.01;assert(d._tick_mansion_glitch(.05) and d.glitch_active)
	d.story_owner="test_story";assert(not d._tick_mansion_glitch(.05))
	assert(d.mansion_glitch<0. and not d.glitch_active and not d.shadow_active and d.current_form=="daughter")
	count+=2
	d.story_owner="";d.seen_town="lantern_town";assert(not d._tick_mansion_glitch(.05))
	assert(d.mansion_scene_cache.is_empty());count+=1
	count+=2
	print("NARRATOR MANSION GLITCH PASS ",count,"/",count)
	d.queue_free();await process_frame;quit()
