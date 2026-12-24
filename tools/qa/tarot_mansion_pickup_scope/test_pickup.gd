extends SceneTree
const PICKUP := preload("res://scripts/tarot_mansion_pickup.gd")
const SAVE_GAME := preload("res://scripts/save_game.gd")
class PlayerMock:
	var slot: int
	var pet: Pet
	var remote := false
	var leaving := false
	var map_notice
class LevelMock extends Node3D:
	var ice
class MainMock extends Node3D:
	var guest := false
	var playing := true
	var players: Array = []
	var level := LevelMock.new()
	var quests
	var weather
	var quest_compass
	var story
	var narrator
	var exploration_map
	var last_flash := ""
	func _ready()->void:add_child(level)
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func is_playing()->bool:return playing
	func _flash(message: String)->void:last_flash=message
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)
func _initialize()->void:call_deferred("_run")
func frames(n:=4)->void:
	for i in range(n):await physics_frame
	await process_frame
func spawn_pet(parent: Node3D,slot: int,at:Vector3,width:=.9)->Pet:
	var p:=Pet.new();p.prefix="p%d_"%slot;p.position=at
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(width,1.05*.9,width);c.shape=box;c.position.y=1.05*.45;p.add_child(c)
	p.collision_layer=1;p.collision_mask=1;parent.add_child(p);return p
func add_player(main:MainMock,slot:int,at:Vector3,width:=.9):
	var owner:=PlayerMock.new();owner.slot=slot;owner.pet=spawn_pet(main,slot,at,width);main.players.append(owner);return owner
func _run()->void:
	var main:=MainMock.new();root.add_child(main)
	var bad_place:=Node3D.new();bad_place.name="NotMansion";main.level.add_child(bad_place)
	check(PICKUP.install(bad_place)==null,"cannot install outside named estate")
	bad_place.name="ScaryMansion"
	check(PICKUP.install(bad_place)==null,"name impersonation without authored estate script refused")
	bad_place.name="NotMansion"
	var manor:=preload("res://scripts/scary_mansion.gd").new();manor.name="ScaryMansion";main.level.add_child(manor)
	var pickup:=PICKUP.install(manor)
	check(pickup!=null and PICKUP.install(manor)==pickup,"single unique physical object")
	check(pickup.position==PICKUP.HOME+Vector3.UP*PICKUP.HOVER,"local actual intended coordinate")
	var art:=pickup.get_node("FloatingTarotArt")
	var front: MeshInstance3D=art.get_node("TarotFront")
	var back: MeshInstance3D=art.get_node("TarotBack")
	check(front.mesh.material.albedo_texture.get_width()==1536 and front.mesh.material.albedo_texture.get_height()==2048,"exact face art")
	check(back.mesh.material.albedo_texture.get_width()==864 and back.mesh.material.albedo_texture.get_height()==1152,"exact reverse art")
	check(is_equal_approx(front.mesh.size.x/front.mesh.size.y,.75),"3:4 visual")
	check(pickup.collision_layer==0 and pickup.collision_mask==1,"nonblocking proximity")
	var game=root.get_node("Game");game.reset()
	var p1=add_player(main,1,Vector3(0,0,0))
	var p2=add_player(main,2,Vector3(0,0,4),1.1)
	var npc:=spawn_pet(main,1,Vector3(0,0,-10));npc.controlled=false
	await frames()
	check(game.tarot_for(1).is_empty(),"NPC overlap gives no card")
	var impostor:=spawn_pet(main,1,Vector3(0,0,-10))
	await frames()
	check(game.tarot_for(1).is_empty(),"controlled impostor not actual wrapper rejected")
	check(not pickup._accept(main,p1.pet),"no award outside physics overlap")
	npc.queue_free();impostor.queue_free()
	p1.pet.position=Vector3(0,0,-10)
	main.playing=false
	await frames()
	check(game.tarot_for(1).is_empty(),"loading/title cannot collect")
	main.playing=true;main.guest=true
	await frames()
	check(game.tarot_for(1).is_empty(),"guest overlap denied")
	main.guest=false
	p1.pet.puppet=true
	await frames()
	check(game.tarot_for(1).is_empty(),"puppet overlap denied")
	p1.pet.puppet=false
	p1.pet.fainted=true
	await frames()
	check(game.tarot_for(1).is_empty(),"fainted overlap denied")
	p1.pet.fainted=false
	p1.pet.bubble_visit=Node.new()
	await frames()
	check(game.tarot_for(1).is_empty(),"bubble overlap denied")
	p1.pet.bubble_visit.free();p1.pet.bubble_visit=null
	p1.leaving=true
	await frames()
	check(game.tarot_for(1).is_empty(),"leaving overlap denied")
	p1.leaving=false
	await frames()
	check(game.tarot_for(1)==[1] and game.tarot_progression.state(1).card==1,"P1 real overlap awards #1")
	check(game.tarot_progression.state(1).phase=="found","find only, no activation")
	check(game.tarot_for(2).is_empty(),"P2 inventory remains independent")
	check(art.visible,"shared card remains available to uncollected P2")
	check(game.honey==0 and game.tarot_progression.required_pot_entitlements(1).is_empty(),"no honey reward")
	await frames()
	check(game.tarot_for(1)==[1],"repeated overlap no duplicate")
	p1.pet.position=Vector3(0,0,0);await frames()
	p1.pet.position=Vector3(0,0,-10);await frames()
	check(game.tarot_for(1)==[1],"reentrant overlap no duplicate")
	p1.pet.position=Vector3(0,0,0)
	p2.pet.position=Vector3(0,0,-10);p2.remote=true
	await frames()
	check(game.tarot_for(2).is_empty(),"remote wrapper denied")
	p2.remote=false
	await frames()
	check(game.tarot_for(2)==[1] and game.tarot_progression.state(2).phase=="found","P2 independently collects same card")
	check(not art.visible,"visual hides only when all eligible local seats acquired")
	check(game.tarot_for(1)==[1],"P2 cannot change P1")
	check(SAVE_GAME.save(main,"user://tarot-pickup-qa.json"),"actual native SaveGame save")
	p2.pet.position=Vector3(0,0,4)
	game.reset();await frames()
	check(art.visible and game.tarot_for(1).is_empty(),"new game resets card")
	check(SAVE_GAME.load_into(main,"user://tarot-pickup-qa.json"),"actual native SaveGame load")
	await frames()
	check(game.tarot_for(1)==[1] and game.tarot_for(2)==[1],"two per-seat wallet IDs restored")
	check(game.tarot_progression.state(1).phase=="found" and game.tarot_progression.state(2).phase=="found","two independent acquired states restored")
	check(not art.visible,"restored card doesn't respawn for acquired seats")
	var p3=add_player(main,3,Vector3(2,0,0));await frames()
	check(art.visible,"new local seat can see uncollected card")
	p3.pet.position=Vector3(0,0,-10);await frames()
	check(game.tarot_for(3)==[1],"third seat collects its own card")
	check(game.tarot_for(1)==[1] and game.tarot_for(2)==[1],"earlier seats unchanged")
	check(game.honey==0 and game.tarot_progression.required_pot_entitlements(3).is_empty(),"no actual pot award")
	check(not art.visible,"all collected")
	p1.pet.position=Vector3(-.40,0,-10);p2.pet.position=Vector3(.40,0,-10);p3.pet.position=Vector3(2,0,0)
	game.reset()
	await frames()
	check(game.tarot_for(1)==[1] and game.tarot_for(2)==[1] and game.tarot_for(3).is_empty(),"same-frame physical overlaps independently acquire for P1 and P2")
	check(game.tarot_progression.required_pot_entitlements(1).is_empty() and game.honey==0,"simultaneous pickup still no pot or currency")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tarot-pickup-qa.json"))
	print("Mansion Tarot physical pickup / authority / SaveGame scope: ",passed," PASS; ",failed," FAIL")
	quit(1 if failed else 0)
