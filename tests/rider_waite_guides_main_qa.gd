extends "res://tests/scary_mansion_scope_qa.gd"
## Pending assembled-world test: actual FolK/Npc/Pet and registered actors.
const GUIDE_PLAN=preload("res://scripts/rider_waite_guide_plan.gd")
const ACTORS=preload("res://scripts/rider_waite_guides_actor.gd")
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 12:await physics_frame
	var manor:Node3D=game.level.get_node("ScaryMansion")
	var folk:Node=game.get_node_or_null("Folk")
	if folk==null:print("GUIDE MAIN FAIL Folk missing");quit(2);return
	var count:int=folk.all.size()
	var guides:Array=[]
	for row:Dictionary in GUIDE_PLAN.SPECS:
		var g:Npc=folk.by_name.get(row.name)
		if g==null or g.role!=GUIDE_PLAN.ROLE or g.model.scene_file_path!=GUIDE_PLAN.exact_model_path(row) or g.collision_layer!=0 or g.get_meta("stable_character_id")!=row.id:
			print("GUIDE MAIN FAIL identity ",row.id);quit(2);return
		guides.append(g)
		g.anim.animation_started.connect(func(anim_name): 
			if anim_name=="mouth_gesture":g.set_meta("qa_mouth_seen",true))
	if ACTORS.install(folk).size()!=0 or folk.all.size()!=count:
		print("GUIDE MAIN FAIL duplicate");quit(2);return
	var mountain:Node3D=game.level.high
	var junction:Array=[]
	for pt:Vector2 in [Vector2(46,-737.1),Vector2(39,-737.7),Vector2(32,-738.325)]:
		junction.append(manor.to_local(Vector3(pt.x,mountain.land_face_y(pt.x,pt.y),pt.y)))
	var entry:Array=[]
	for node:Vector3 in manor.nav:
		entry.append(node)
		if node==Vector3(0,0,15):break
	var center:=Vector3(0,0,-6)
	var pets:Array=[game.player(1).pet,game.player(2).pet]
	for i in 2:
		var pet=pets[i];var other=pets[1-i]
		other.global_position=Vector3(6,1,2);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
		pet.global_position=manor.to_global(junction[0])+Vector3.UP*.15;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
		for f in 12:await physics_frame
		if not await walk(pet,manor,junction,"GUIDE public road"):quit(3);return
		if not await walk(pet,manor,entry,"GUIDE grand entrance"):quit(3);return
		if not await walk(pet,manor,[center],"GUIDE courtyard"):quit(3);return
		for j in 2:
			var g:Npc=guides[j]
			for tick in 480:
				if not g.speech.speaking():break
				await physics_frame
			var before:int=g.speech.revision
			g.set_meta("qa_mouth_seen",false)
			var goal:Vector3=GUIDE_PLAN.SPECS[j].local+Vector3(2. if j==0 else -2.,0.,0.)
			if not await walk(pet,manor,[center,goal],"GUIDE approach"):quit(4);return
			for tick in 35:await physics_frame
			if g.speech.revision<=before or not g.get_meta("qa_mouth_seen",false):
				print("GUIDE MAIN FAIL speech ",i+1," ",g.char_name);quit(4);return
			if not await walk(pet,manor,[goal,center],"GUIDE return"):quit(5);return
		if not await walk(pet,manor,[Vector3(0,0,-10),center,Vector3(0,0,15)],"GUIDE card court"):quit(5);return
		var rev:=entry.duplicate();rev.reverse()
		if not await walk(pet,manor,rev,"GUIDE grand entrance reverse"):quit(5);return
	print("GUIDE MAIN COMPLETE both real heroes, road, guides, card court, return")
	game.queue_free();await process_frame;quit()
