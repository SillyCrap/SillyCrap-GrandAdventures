extends SceneTree
var checks:=0
var failures:=0
func check(b:bool,msg:String):
	checks+=1;failures+=int(not b);print("PASS " if b else "FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var e:Script=load("res://scripts/snow_enemy.gd")
	var director:Script=load("res://scripts/snow_enemy_encounters.gd")
	var opening:Script=load("res://scripts/opening_story_ambush.gd")
	check(e.can_instantiate() and director.can_instantiate() and opening.can_instantiate(),"three authentic enemy runtimes parse")
	check(not ResourceLoader.has_cached(e.EYE_PATH) and not ResourceLoader.has_cached(e.GENERAL_PATH),"boot scripts do not preload either distant enemy")
	var owner:=Node.new();root.add_child(owner)
	e.prefetch_for(owner,true)
	for i in 600:
		OS.delay_msec(5)
		e.prefetch_for(owner,true)
		if e._warm_scenes.size()==2:break
		await process_frame
	check(e._warm_scenes.size()==2,"approach asynchronously requests exact two real model scenes")
	for big in [false,true]:
		var model:Node3D=e._model_scene(big).instantiate()
		root.add_child(model)
		check(not model.find_children("*","Skeleton3D",true,false).is_empty() and not model.find_children("*","AnimationPlayer",true,false).is_empty(),"exact original skeleton and animations "+str(big))
		model.queue_free()
	e.prefetch_for(owner,false)
	check(e._warm_scenes.is_empty() and e._warm_users.is_empty(),"departure releases scene warm holds")
	var slug:Script=load("res://scripts/honey_slug.gd")
	var ring_script:Script=load("res://scripts/ring_island.gd")
	check(not ResourceLoader.has_cached(slug.SMALL_PATH) and not ResourceLoader.has_cached(slug.SUPER_PATH),"neither 4K slug form preloaded by scripts")
	var ring:=Node3D.new();var keeper:Node3D=ring_script.new().build(ring);keeper.add_child(ring);root.add_child(keeper)
	check(not is_instance_valid(keeper.small.actual) and not is_instance_valid(keeper.big.actual),"cold actual encounter has no model payload")
	keeper._model_wanted=true;keeper._ensure_form()
	check(is_instance_valid(keeper.small.actual) and is_instance_valid(keeper.small.rig) and not is_instance_valid(keeper.big.actual),"near cave loads only small original")
	keeper.clock.watched_seconds=keeper.clock.ARRIVAL_SECONDS
	keeper.clock.reveal_seconds=keeper.clock.TRANSFORM_SECONDS
	keeper.clock.unlocked=true
	keeper._ensure_form()
	check(is_instance_valid(keeper.big.actual) and is_instance_valid(keeper.big.rig) and not is_instance_valid(keeper.small.actual),"completed clock reveals only real super slug")
	keeper.big.unload_visual()
	check(keeper.clock.unlocked and not is_instance_valid(keeper.big.actual),"unload leaves gameplay unlock state")
	var frame:Script=load("res://scripts/frame_test.gd")
	var samples:Array[Dictionary]=[{"draws":500,"tris":250000,"shadow_draws":40,"shadow_tris":150000,"render_cpu":3.,"gpu":7.,"vram":134217728.}]
	check(frame.render_summary(samples).contains("500 draws") and frame.render_summary(samples).contains("128 MB"),"real per-view counter summary")
	var empty:Array[Dictionary]=[]
	check(frame.render_summary(empty).contains("unavailable"),"headless or unsupported not reported as measured zero")
	print("LOCAL ASSET QA ",checks-failures,"/",checks)
	keeper.queue_free();owner.queue_free();await process_frame;quit(int(failures>0))
