extends SceneTree
## Real local players and solid approach from the west of the abandoned shrine.
var game
const START := Vector3(66.5,33.6,-50.45)
const STEPS := [Vector3(71.,32.6,-50.6),Vector3(76.,33.5,-53.30),
	Vector3(81.,34.2,-57.),Vector3(87.,35.1,-57.50),
	Vector3(92.1,35.8,-55.32),Vector3(94.80,37.23,-54.20),
	Vector3(97.5,37.36,-54.0),Vector3(100.,36.22,-54.),Vector3(102.,36.2,-54.)]

func _initialize()->void:run.call_deferred()

func move(pet,at:Vector3)->bool:
	for i in 250:
		await physics_frame
		var diff:=Vector3(at.x-pet.position.x,0,at.z-pet.position.z)
		if diff.length()<.48 and pet.is_on_floor():
			pet.forced={}
			print("HIDDEN SHRINE ARRIVED ",pet.global_position)
			return true
		pet.forced={"move":diff.normalized()*.65}
		if pet.global_position.y<at.y-5.:break
	pet.forced={}
	printerr("HIDDEN SHRINE WALK STOPPED at ",pet.global_position," toward ",at)
	return false

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 420:
		if game.pause!=null and game.is_processing():break
		await process_frame
	game.start(0,0)
	game.join(2,1)
	var dressing:=game.level.get_node_or_null("HiddenShrineApproach") as Node3D
	if dressing==null or not dressing.find_children("*","CollisionObject3D",true,false).is_empty():
		printerr("HIDDEN SHRINE: missing shoulder art or unexpected route collision")
		quit(1)
		return
	var terrain=game.level.terrain
	var vertices:PackedVector3Array=terrain.visual_surface_vertices()
	var sites:PackedVector3Array=dressing.get("safe_sites")
	if sites.size()<18:
		printerr("HIDDEN SHRINE: only ",sites.size()," valid shoulder sites")
		quit(1)
		return
	for at in sites:
		var surface:float=terrain.visual_surface_y(at.x,at.z,vertices)
		if absf(surface-(at.y+.20))>.015:
			printerr("HIDDEN SHRINE: floating base at ",at)
			quit(1)
			return
	print("HIDDEN SHRINE SEATED ART: ",sites.size()," visual contacts checked")
	var first=game.player(1).pet
	var second=game.player(2).pet
	for player in [first,second]:
		player.global_position=START
		player.velocity=Vector3.ZERO
		for i in 60:await physics_frame
		for at:Vector3 in STEPS:
			if not await move(player,at):quit(1);return
		for i in range(STEPS.size()-2,-1,-1):
			if not await move(player,STEPS[i]):quit(1);return
		player.global_position=Vector3(55,32.8,-52)
		player.velocity=Vector3.ZERO
	print("HIDDEN SHRINE PLAYABLE APPROACH PASS: both local seats, no jump required, both ways")
	quit()
