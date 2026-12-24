extends SceneTree
const CAST:=preload("res://scripts/opening_story_cast.gd")
const ROUTE:=preload("res://scripts/opening_chapter_route.gd")
const REST:=preload("res://scripts/far_rest.gd")
class Seat:
	var slot:=1
	var pet:Pet
	var remote:=false
	var leaving:=false
	var cam
class ValleyFixture extends Node3D:
	var nest:=Vector3(-184.1,-49.,-212.)
class LevelFixture extends Node3D:
	var valley:=ValleyFixture.new()
	var home:=Node3D.new()
	var campfires: Array=[]
	func _ready():add_child(valley);add_child(home)
class FolkFixture extends Node:
	var by_name={}
	var all:Array=[]
class NetFixture:
	var mode:=0
class Controller extends Node3D:
	func preflight_actual_world()->bool:return true
class MainFixture extends Node3D:
	var level:=LevelFixture.new()
	var folk:=FolkFixture.new()
	var net:=NetFixture.new()
	var guest:=false
	var playing:=false
	var in_cutscene:=false
	var players:Array=[]
	var far_rest:=REST.new()
	func _ready():add_child(level);add_child(folk)
	func is_playing()->bool:return playing
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func all_pets()->Array:return players.map(func(p):return p.pet)
var game
var director:Controller
var main:MainFixture
var cast
var q:Npc
var m:Npc
var p:Pet
var ok:=0
var bad:=0
func check(b:bool,t:String):
	if b:ok+=1
	else:bad+=1;push_error(t)
func _initialize():run.call_deferred()
func floor_at(at:Vector3,size_:Vector2):
	var f:=StaticBody3D.new();var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(size_.x,1.,size_.y);c.shape=b;f.add_child(c);f.position=at-Vector3.UP*.5;main.add_child(f)
func route_floor(a:Vector3,b:Vector3,width:=6.):
	var d:=b-a
	if d.length()<.1:return
	var z:=d.normalized();var x:=Vector3.UP.cross(z).normalized();var y:=z.cross(x).normalized()
	var f:=StaticBody3D.new();var cs:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(width,.5,d.length()+.22);cs.shape=box;f.add_child(cs)
	f.transform=Transform3D(Basis(x,y,z),(a+b)*.5-y*.25);main.add_child(f)
func actor(name_:String,role_:String,at:Vector3,queen:=false)->Npc:
	var a:=Npc.new();a.char_name=name_;a.role=role_;a.home=at;a.target=at;a.position=at+Vector3.UP*.05
	a.init_motion(queen);main.folk.add_child(a);main.folk.by_name[name_]=a;main.folk.all.append(a);return a
func make_player(at:Vector3)->Pet:
	var a:=Pet.new();a.prefix="p1_";var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.9,1.55,.9);c.shape=b;c.position.y=.775;a.add_child(c);a.position=at+Vector3.UP*.04;main.add_child(a)
	a.add_to_group("pet");var seat:=Seat.new();seat.pet=a;main.players.append(seat);return a
func plant(at:Vector3):
	p.global_position=at+Vector3.UP*.04;p.velocity=Vector3.ZERO
	for j in 5:
		await physics_frame
		p.velocity=Vector3(0,-2,0);p.move_and_slide()
func await_near(stage:String,frames:int,run_rest:=false)->bool:
	for i in frames:
		await physics_frame
		if run_rest and i%24==0:main.far_rest.tick(main,.4,true)
		if cast.ready_for_scene(stage):return true
	return false
func run():
	main=MainFixture.new();root.add_child(main);game=root.get_node("Game");game.reset()
	director=Controller.new();director.name="OpeningStoryAmbush";director.add_to_group("opening_story_ambush_director");main.add_child(director)
	# Native collision fixture follows exact source waypoints, not actual
	# full world geometry; real world tests cover those routes independently.
	floor_at(main.level.valley.nest,Vector2(12,12))
	floor_at(ROUTE.QUEEN_ANCHOR,Vector2(25,34))
	var way:Array=ROUTE.ESCORT_TO_CAVE
	for i in range(1,way.size()):route_floor(way[i-1],way[i])
	floor_at(ROUTE.CAVE_OVERLOOK,Vector2(11,9))
	var return_path:Array=[ROUTE.CAVE_OVERLOOK,Vector3(-180.4,-49.4,-183.4),Vector3(-179.8,-49.5,-187.),Vector3(-179.8,-50.9,-195.3),Vector3(-179.8,-50.6,-205.9),Vector3(-181.,main.level.valley.nest.y-.9,-208.6),main.level.valley.nest]
	for i in range(1,return_path.size()):route_floor(return_path[i-1],return_path[i],6.)
	q=actor("Queen Bee","queenbee",main.level.valley.nest,true)
	var sk:Skeleton3D=q.model.find_children("*","Skeleton3D",true,false)[0]
	check(sk.get_bone_count()==43 and q.wing_driver!=null and q.honey_fx!=null,"actual owner Queen 43 controls and native wing/honey drivers")
	p=make_player(ROUTE.QUEEN_ANCHOR)
	await plant(ROUTE.QUEEN_ANCHOR)
	cast=CAST.install(main)
	var original:=q.global_position
	var floor_mask:=q.platform_floor_layers;var wall_mask:=q.platform_wall_layers
	check(cast.prepare_before_play() and q.global_position.distance_to(original)<.001,"dormant adventure leaves canonical Queen at actual original home")
	game.opening_chapter.restore(null)
	check(cast.prepare_before_play() and q.global_position.distance_to(original)<.001,"legacy save never displaces Queen")
	game.opening_chapter.restore({"version":1,"stage":"meet_queen","route_leg":0})
	game.opening_chapter.certify_ambush(main,director)
	check(not cast.can_prepare_fresh() and not cast.prepare_before_play() and q.global_position.distance_to(original)<.001,"missing authentic Mayor refuses enrollment and Queen relocation")
	# Synthetic test-only contract model exercises the physical gate;
	# canonical source ID is never assigned to a fixture in production.
	m=actor("Mayor Chuanshan","mayor_chuanshan",ROUTE.MAYOR_ANCHOR)
	m.set_meta("owner_source_id","mayor_chuanshan")
	check(cast.can_prepare_fresh(),"both contract models and safe cast anchors permit fixture staging")
	check(cast.prepare_before_play(),"valid saved pending scene stages actor in title before play")
	check(main.folk.by_name["Queen Bee"]==q and main.folk.all.size()==2 and ROUTE.near(q.global_position,ROUTE.QUEEN_ANCHOR,2.0,2.0),"same one authentic Queen staged physically on plaza fixture")
	check(q.collision_layer==0 and q.collision_mask==1 and p in q.get_collision_exceptions(),"story actors don't block player, keep world collision")
	main.playing=true
	check(await await_near("meet_queen",45),"Queen physically ready for separate local short scene")
	check(not cast.prepare_before_play(),"running gameplay cannot teleport story actors")
	game.opening_chapter.restore({"version":1,"stage":"meet_mayor","route_leg":0})
	game.opening_chapter.certify_ambush(main,director)
	var ping:=actor("Mayor Ping","local",ROUTE.MAYOR_ANCHOR)
	main.folk.by_name.erase("Mayor Chuanshan")
	await plant(ROUTE.MAYOR_ANCHOR)
	for i in 300:await physics_frame
	check(not cast.ready_for_scene("meet_mayor"),"missing real Mayor cannot unlock beat with old Ping")
	# Synthetic test-only contract model; not the missing source and never
	# placed in production. This exercises native CharacterBody escort.
	main.folk.by_name["Mayor Chuanshan"]=m
	check(await await_near("meet_mayor",1500),"actual Queen physically walks/flys to separate Mayor anchor")
	var before:=q.global_position
	check(q.anim.has_animation("idle") and q.wings!=null and is_instance_valid(q.honey_fx._cape_cloth.rig),"native Queen animation/cloth preserved during escort")
	var tok:int=game.opening_chapter.begin_scene(main,game,m,"meet_mayor")
	check(tok>0 and game.opening_chapter.complete_scene(main,game,m,"meet_mayor",tok),"canonical verified-interface only test Mayor scene starts journey")
	# P1 moves ahead in a fixture; stage still tracks actual source route
	# separately and never marks the teleported seat's chapter complete.
	await plant(ROUTE.CAVE_OVERLOOK)
	# Normal NPC should rest while story targets remain awake at range.
	main.far_rest.tick(main,0.,true)
	check(not main.far_rest._can_rest(q) and main.far_rest._can_rest(ping),"only story-target actor excluded from ordinary far-rest")
	check(ROUTE.near(m.global_position,ROUTE.MAYOR_ANCHOR,3.,3.),"player teleport cannot carry cast on player collider")
	var max_step:=0.;var qlast:=q.global_position;var mlast:=m.global_position
	var both:=false
	for f in 9000:
		await physics_frame
		if f%24==0:main.far_rest.tick(main,.4,true)
		max_step=maxf(max_step,maxf(qlast.distance_to(q.global_position),mlast.distance_to(m.global_position)))
		qlast=q.global_position;mlast=m.global_position
		if ROUTE.near(q.global_position,ROUTE.CAVE_OVERLOOK,3.,2.5) and ROUTE.near(m.global_position,ROUTE.CAVE_OVERLOOK,3.,2.5):
			both=true;break
		if f%600==0:print("CAST_ROUTE frame=",f," Q=",q.global_position," M=",m.global_position," blocker=",cast.blocker)
	check(both,"both actual native bodies follow source route without teleport")
	check(max_step<.22,"bounded per-physics physical actor displacement")
	check(q.is_physics_processing() and m.is_physics_processing(),"far-rest cannot strand story actors behind a fast player")
	check(game.opening_chapter.stage()=="walk_to_cave","P1 teleport still never earns story cave reveal")
	print("CAST_ROUTE max_step=",max_step," queen_distance=",before.distance_to(q.global_position)," blocker=",cast.blocker)
	# Test the missing-job branch without altering real source identity.
	var queen_job:Dictionary=cast._jobs[q.get_instance_id()]
	var queen_cursor:int=queen_job.next
	cast._jobs.erase(m.get_instance_id())
	game.opening_chapter.restore({"version":1,"stage":"cave_reveal","route_leg":0})
	game.opening_chapter.certify_ambush(main,director)
	check(await await_near("cave_reveal",600),"actual physical cast ready at source cave overlook")
	check(cast._jobs.has(m.get_instance_id()) and is_same(cast._jobs[q.get_instance_id()],queen_job) and cast._jobs[q.get_instance_id()].next>=queen_cursor,"missing Mayor job reconstructed without resetting valid Queen cursor")
	tok=game.opening_chapter.begin_scene(main,game,q,"cave_reveal")
	check(tok>0 and game.opening_chapter.complete_scene(main,game,q,"cave_reveal",tok),"actual Queen and Mayor presence earns final separate beat")
	for i in 3300:
		await physics_frame
		if not q.extra.has("opening_story_target"):break
		if i%600==0:print("CAST_RETURN frame=",i," Q=",q.global_position," blocker=",cast.blocker)
	check(not q.extra.has("opening_story_target") and q.collision_layer==1 and p not in q.get_collision_exceptions() and q.platform_floor_layers==floor_mask and q.platform_wall_layers==wall_mask,"completed Queen physically returns or safely releases finite lease")
	check(not m.extra.has("opening_story_target") and m.collision_layer==1 and ROUTE.near(m.global_position,ROUTE.CAVE_OVERLOOK,9.,5.),"Mayor released at current cave chapter end, no perpetual wake")
	# Independently replay a pending title fixture and then switch to
	# a host session. The chapter survives; all physical leases disappear.
	main.playing=false;game.opening_chapter.restore({"version":1,"stage":"meet_queen","route_leg":0})
	game.opening_chapter.certify_ambush(main,director)
	check(cast.prepare_before_play(),"fresh valid title reload may restage cast")
	main.playing=true;await physics_frame;await physics_frame
	var network_before:=q.global_position
	main.net.mode=1
	await physics_frame;await physics_frame
	check(not cast.ready_for_scene("meet_queen") and game.opening_chapter.stage()=="meet_queen" and not cast._prepared,"network interruption preserves pending story, invalidates preparation")
	check(not q.extra.has("opening_story_target") and not m.extra.has("opening_story_target") and q.collision_layer==1 and m.collision_layer==1 and p not in q.get_collision_exceptions() and p not in m.get_collision_exceptions() and q.platform_floor_layers==floor_mask and q.platform_wall_layers==wall_mask,"network interruption releases all owned collisions and far-rest wake constraints")
	check(q.global_position.distance_to(network_before)<.3,"network interruption does not visibly teleport the Queen")
	main.net.mode=0;await physics_frame
	check(not cast.ready_for_scene("meet_queen") and not q.extra.has("opening_story_target"),"network-to-offline switch cannot silently reacquire gameplay cast")
	cast.queue_free();await process_frame;await process_frame
	check(not q.extra.has("opening_story_target") and not m.extra.has("opening_story_target") and p not in q.get_collision_exceptions() and p not in m.get_collision_exceptions(),"controller teardown clears all story leases and collision exclusions")
	print("OPENING_CAST QA ",ok," PASS / ",bad," FAIL")
	quit(0 if bad==0 else 1)

