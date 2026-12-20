extends SceneTree
## Actual Main roster/menu, owned local Action and the ordinary join/leave cleanup.
func _initialize() -> void:
	call_deferred(&"run")

func ticks(n: int) -> void:
	for i in n: await physics_frame

func ensure(ok: bool, why: String) -> bool:
	if not ok:
		printerr("MIRROR CHEF FAIL: ",why)
		quit(1)
	return ok

func place(pet, where: Vector3) -> void:
	pet.global_position = where
	pet.velocity = Vector3.ZERO
	pet.forced = {}

func tap(action: StringName) -> void:
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(2)

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 360:
		if game.is_processing() and game.pause!=null: break
		await process_frame
	if not ensure(game.pause!=null and game.is_processing(),"Main did not load"): return
	game.start(0,0)
	var p1 = game.player(1)
	if not ensure(game.play_as(p1,"Larry"),"solo Larry select"): return
	var p2 = game.join(2,1)
	if not ensure(p1.pet==game.larry and p2.pet!=game.larry,"auto-join stole solo Larry"): return
	var larry_index := Characters.ALL.find(Characters.named("Larry"))
	game.open_menu(2)
	var menu = game.menu_for(2)
	menu._char(larry_index,1)
	if not ensure(not menu.pick_button.disabled and menu.char_taken.text.contains("P1"),"mirror menu blocked"): return
	menu._pick()
	if not ensure(p1.pet==game.larry and p2.pet.char_name=="Larry" and p1.pet!=p2.pet and p2.pet.prefix=="p2_","mirror selection shared an actor or input"): return
	if not ensure(p1.cam!=p2.cam and p1.vp!=p2.vp and p1.cam.target==p1.pet and p2.cam.target==p2.pet and game.all_pets().count(p2.pet)==1 and game.stiffles.roster_dormant,
		"split-view or canonical suppression invalid"): return
	if not ensure(not game.net.host() and not game.net.join("127.0.0.1") and game.net.status.contains("different characters"),"LAN opened with conflicting character IDs"): return
	if not ensure(game.play_as(p1,"Stiffles") and game.play_as(p2,"Stiffles") and p1.pet!=p2.pet,"goat mirrors failed"): return
	if not ensure(game.play_as(p1,"Chef Whiskers") and game.play_as(p2,"Chef Whiskers"),"Chef Cat could not be played twice"): return
	var chef1 = p1.pet
	var chef2 = p2.pet
	var npc = game.folk.by_name["Chef Whiskers"]
	var purrcy = game.folk.by_name["Chef Purrcy"]
	if not ensure(chef1!=chef2 and chef1.anim.has_animation("act") and npc.hidden_for_player and not purrcy.hidden_for_player,
		"wrong cat rig or the wrong chef stood aside"): return
	var slab := StaticBody3D.new()
	var floor_ := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=Vector3(64,1,64)
	floor_.shape=shape
	slab.add_child(floor_)
	slab.position=Vector3(75,260,65)
	game.add_child(slab)
	var mid := slab.position+Vector3.UP*1.05
	place(chef1,mid+Vector3(-3,0,0))
	place(chef2,mid+Vector3(3,0,0))
	await ticks(15)
	var spot1: Vector3 = chef1.global_position
	var spot2: Vector3 = chef2.global_position
	Input.action_press(&"p2_up")
	await ticks(15)
	Input.action_release(&"p2_up")
	if not ensure(chef2.global_position.distance_to(spot2)>.25 and chef1.global_position.distance_to(spot1)<.12,
		"mirror controls moved the wrong actor"): return
	place(chef1,mid)
	place(chef2,mid+Vector3(1.58,0,0))
	await ticks(14)
	chef1.facing=Vector3.RIGHT
	chef2.facing=Vector3.LEFT
	var settings = root.get_node("Game")
	var honey: int=settings.honey
	await tap(&"p1_action")
	if not ensure(chef1.cur_anim=="act" and chef2.squish_t>.25 and chef2.velocity.z!=0 and settings.honey==honey,
		"chef prank lacks the paw move, target effect or preserves the wrong inventory"): return
	var stamp: float=chef1._chef_slap_ready
	await tap(&"p1_action")
	if not ensure(chef1._chef_slap_ready==stamp and chef1.charging<=0.0,"chef prank retriggered through cooldown"): return
	if not ensure(game.play_as(p1,"Larry") and npc.hidden_for_player,"switching one twin released NPC too early"): return
	if not ensure(game.play_as(p2,"Larry") and not npc.hidden_for_player,"switching both twins did not release NPC"): return
	game._gone(p1)
	await ticks(4)
	if not ensure(p2.pet!=game.larry and p2.pet.char_name=="Larry" and game.larry.roster_dormant and game.stiffles.visible,
		"solo mirror left an extra hero"): return
	await tap(&"p2_swap")
	if not ensure(p2.pet==game.stiffles and game.larry.visible,"normal solo swap was lost on mirror"): return
	for id in [1,3,4,5]:
		if not ensure(game.join(id,100+id)!=null,"could not fill split screen"): return
	var seen := {}
	for pl in game.players:
		if not ensure(game.play_as(pl,"Chef Whiskers"),"could not select a five-seat chef mirror"): return
		seen[pl.pet.get_instance_id()] = true
		if not ensure(pl.cam.target==pl.pet and pl.pet.prefix=="p%d_" % pl.slot,"five-seat camera or input misassigned"): return
	if not ensure(seen.size()==5 and npc.hidden_for_player and not purrcy.hidden_for_player,"five-seat mirror shared a body or hid the wrong NPC"): return
	print("MIRROR CHEF FIVE: five distinct rigs, cameras and input prefixes")
	print("MIRROR CHEF PASS: auto-join, menu pick, both heroes, independent movement, local Chef prank and cooldown, NPC lifetime, solo swap, LAN guard")
	game.queue_free()
	await process_frame
	quit(0)
