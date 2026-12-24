extends SceneTree
const ROUTE := preload("res://scripts/opening_chapter_route.gd")
const ACTOR := preload("res://scripts/snow_enemy.gd")
const SAVE := preload("res://scripts/save_game.gd")
class Seat:
	var slot:int
	var pet:Pet
	var remote:=false
	var leaving:=false
class LevelFixture extends Node3D:
	var home:=Node3D.new()
	var campfires:Array=[]
	var ice
	func _ready():add_child(home)
class FolkFixture extends Node:
	var by_name:Dictionary={}
class NetFixture:
	var mode:=0
class MainFixture extends Node3D:
	var level:=LevelFixture.new()
	var folk:=FolkFixture.new()
	var net:=NetFixture.new()
	var guest:=false
	var playing:=true
	var in_cutscene:=false
	var players:Array=[]
	var quests
	var weather
	var quest_compass
	var story
	var narrator
	var exploration_map
	func _ready():add_child(level);add_child(folk)
	func is_playing()->bool:return playing
	func player(slot:int):
		for pl in players:
			if pl.slot==slot:return pl
		return null
class Controller extends Node3D:
	var surveyed:=false
	func preflight_actual_world()->bool:return surveyed
	func _playing()->bool:return true
	func _ground(at:Vector3,_rise:float,_walk:bool)->Dictionary:return {"position":at}
	func closest_target(_zone:String,_at:Vector3):return null
	func safe_movement(_actor:Node3D,_aim:Vector3)->bool:return false
	func accept_enemy_strike(_actor:Node3D,_target:Node3D,_dir:Vector3,_force:float)->bool:return false
var game
var state
var main:MainFixture
var director:Controller
var p1:Pet
var p2:Pet
var pass_n:=0
var fail_n:=0
var floors:Array=[]
var center:Vector3
func check(b:bool,title:String):
	if b:pass_n+=1
	else:fail_n+=1;push_error(title)
func _initialize():run.call_deferred()
func floor_at(at:Vector3,size_:Vector2):
	var f:=StaticBody3D.new();var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(size_.x,1.,size_.y);c.shape=b;f.add_child(c);f.position=at-Vector3.UP*.5;main.add_child(f);floors.append(f)
func player(slot:int,at:Vector3)->Pet:
	var p:=Pet.new();p.name="StorySeat"+str(slot);p.prefix="p%d_"%slot;var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.9,1.55,.9);c.shape=b;c.position.y=.775;p.add_child(c);p.position=at+Vector3.UP*.04;main.add_child(p)
	var pl:=Seat.new();pl.slot=slot;pl.pet=p;main.players.append(pl);return p
func plant(p:Pet,at:Vector3):
	p.global_position=at+Vector3.UP*.03;p.velocity=Vector3.ZERO
	for i in 6:
		await physics_frame
		p.velocity=Vector3(0,-2.,0);p.move_and_slide()
func sample_move(p:Pet,target:Vector3):
	for i in 240:
		if Vector2(target.x-p.global_position.x,target.z-p.global_position.z).length()<.16:break
		await physics_frame
		var d:Vector3=(target-p.global_position).slide(Vector3.UP).normalized()
		p.velocity=d*9.0+Vector3.DOWN*2.;p.move_and_slide()
		state.observe(main,game,1./60.)
	p.velocity=Vector3.ZERO
func enter():
	var outside:=Vector3(ROUTE.AMBUSH_BOUNDS.position.x-2.,center.y,center.z)
	await plant(p1,outside);state.observe(main,game,1./60.)
	await sample_move(p1,center)
func pack()->Array:
	var out:=[]
	for i in 3:
		var a=ACTOR.new().build(director,ROUTE.AMBUSH_ID,center+Vector3(0,0,1.5+float(i)*1.7),i==2,1)
		director.add_child(a);a.set_physics_process(false);out.append(a)
	return out
func free_pack(a:Array):
	for x in a:
		if is_instance_valid(x):x.queue_free()
	await process_frame
func presenter(name_:String,role:String,at:Vector3)->Npc:
	var n:=Npc.new();n.char_name=name_;n.role=role;n.model=Node3D.new();n.add_child(n.model);n.position=at;main.folk.add_child(n);main.folk.by_name[name_]=n;return n
func path_samples(points:Array):
	for i in range(1,points.size()):
		var a:Vector3=points[i-1];var b:Vector3=points[i]
		var n:=maxi(1,ceili(a.distance_to(b)/.35))
		for j in range(n+1):
			state._record_motion(main.get_instance_id(),p1.get_instance_id(),a.lerp(b,float(j)/n),true,.033)
			if state.stage()!="walk_to_cave":return
func run():
	main=MainFixture.new();root.add_child(main);game=root.get_node("Game");game.reset();state=game.opening_chapter
	var mid:=ROUTE.AMBUSH_BOUNDS.get_center();center=Vector3(mid.x,(ROUTE.AMBUSH_ELEVATION.x+ROUTE.AMBUSH_ELEVATION.y)*.5,mid.y)
	floor_at(center,Vector2(50,50));floor_at(ROUTE.QUEEN_ANCHOR,Vector2(38,35));floor_at(ROUTE.CAVE_OVERLOOK,Vector2(16,16))
	director=Controller.new();director.name="OpeningStoryAmbush";director.add_to_group("opening_story_ambush_director");main.add_child(director)
	p1=player(1,center);p2=player(2,center+Vector3(0,0,-3));await plant(p1,center)
	check(state.stage()=="not_started" and not state.enrolled(),"Game reset is dormant before actual selected fresh game")
	state.restore(null)
	check(state.stage()=="legacy_unenrolled" and not state.complete() and not state.begin_new_adventure(),"legacy slot not fictionally complete or forced to restart")
	state.restore({"version":true,"stage":"opening_complete","route_leg":0})
	check(state.stage()=="legacy_unenrolled","bad save version rejected")
	state.restore({"version":1,"stage":"meet_mayor","route_leg":2})
	check(state.stage()=="legacy_unenrolled","invalid stage/route mismatch rejected")
	game.reset();check(not state.begin_new_adventure() and not state.certify_ambush(main,director),"unverified actual world refuses enrollment")
	director.surveyed=true
	check(state.certify_ambush(main,director) and state.world_certified(main),"explicit runtime fixture certificate")
	check(state.begin_new_adventure() and state.stage()=="initial_ambush" and not state.begin_new_adventure(),"explicit fresh enrollment exactly once")
	state.observe(main,game,1./60.)
	check(not state.can_start_ambush(main,game),"initial load/spawn inside cannot earn story encounter")
	var out:=Vector3(ROUTE.AMBUSH_BOUNDS.position.x-3.,center.y,center.z)
	await plant(p1,out);state.observe(main,game,1./60.);await plant(p1,center);state.observe(main,game,1./60.)
	check(not state.can_start_ambush(main,game),"instant teleport across boundary cannot earn story encounter")
	p1.menu_input_blocked=true
	await enter()
	p1.menu_input_blocked=false;state.observe(main,game,.016)
	check(not state.can_start_ambush(main,game),"entry while seat menu blocks input cannot produce opening encounter")
	await enter()
	check(state.can_start_ambush(main,game),"native actual grounded P1 walks across configured approach boundary")
	main.guest=true;state.observe(main,game,.016)
	check(not state.can_start_ambush(main,game),"guest invalidates entry")
	main.guest=false;await enter()
	main.net.mode=1;state.observe(main,game,.016)
	check(not state.can_start_ambush(main,game),"network host cannot activate unsynced story")
	main.net.mode=0;await enter()
	main.player(1).remote=true
	check(not state.can_start_ambush(main,game),"remote P1 denied")
	main.player(1).remote=false
	var actors:=pack()
	actors[0].zone_id="snow_east_approach"
	check(state.begin_ambush(main,game,director,actors)==0,"regional encounter cannot award opening")
	actors[0].zone_id=ROUTE.AMBUSH_ID
	check(state.begin_ambush(main,game,director,[actors[0],actors[0],actors[2]])==0,"duplicate enemy membership rejected")
	var token:int=state.begin_ambush(main,game,director,actors)
	check(token>0 and not state.can_start_ambush(main,game),"actual unique source pack consumes entry once")
	check(not state.complete_ambush(main,game,director,token),"living pack cannot claim completion")
	actors[0].take_ram(p2,Vector3.FORWARD,1);actors[0].take_ram(p2,Vector3.FORWARD,2)
	check(not state.complete_ambush(main,game,director,token) and state.stage()=="initial_ambush","one defeated enemy is partial only")
	check(state.abort(main,token) and not state.can_start_ambush(main,game),"partial abort invalidates token and consumes prior entry")
	await free_pack(actors)
	await enter()
	actors=pack();var next:int=state.begin_ambush(main,game,director,actors)
	check(next>token and not state.complete_ambush(main,game,director,token),"fresh attempt new token and stale token denied")
	game.add_gold(7,2);game.award_tarot(2,1)
	var save_path:="user://opening-chapter-scope.json"
	check(SAVE.save(main,save_path),"native Game SaveGame while encounter pending")
	game.reset();check(SAVE.load_into(main,save_path) and state.stage()=="initial_ambush","save/reload remains pending not completed")
	check(not state.world_certified(main),"restored chapter clears transient certificate")
	check(state.certify_ambush(main,director),"restore recertifies independently before continuing")
	check(not state.complete_ambush(main,game,director,next),"stale pre-load attempt token denied")
	check(game.gold_for(2)==7 and game.tarot_for(2)==[1],"actual existing independent inventory retained")
	await free_pack(actors);await enter();actors=pack()
	next=state.begin_ambush(main,game,director,actors)
	for a in actors:
		for j in a.maximum_life:a.take_ram(p1,Vector3.FORWARD,j+1)
	check(state.complete_ambush(main,game,director,next) and state.stage()=="meet_queen","full actual native actor pack life exhausted awards only Queen stage")
	check(not state.complete_ambush(main,game,director,next),"duplicate clear cannot advance")
	await free_pack(actors)
	var queen:=presenter("Queen Bee","queenbee",ROUTE.QUEEN_ANCHOR)
	await plant(p1,ROUTE.MAYOR_ANCHOR)
	check(state.begin_scene(main,game,queen,"meet_queen")==0,"wrong grounded plaza position denied")
	await plant(p1,ROUTE.QUEEN_ANCHOR)
	check(state.begin_scene(main,game,queen,"meet_mayor")==0,"Mayor can't bypass Queen beat")
	p1.menu_input_blocked=true
	check(state.begin_scene(main,game,queen,"meet_queen")==0,"paused seat cannot begin cinematic")
	p1.menu_input_blocked=false
	token=state.begin_scene(main,game,queen,"meet_queen")
	check(token>0 and state.stage()=="meet_queen","Queen actual identity claims short pending beat")
	p1.respawned.emit()
	check(not state.complete_scene(main,game,queen,"meet_queen",token),"respawn invalidates in-flight scene")
	token=state.begin_scene(main,game,queen,"meet_queen")
	var original:Pet=main.player(1).pet
	var alternate:=Pet.new();alternate.prefix="p1_";alternate.position=ROUTE.QUEEN_ANCHOR;main.add_child(alternate);main.player(1).pet=alternate
	state.observe(main,game,.016)
	check(not state.complete_scene(main,game,queen,"meet_queen",token),"replacement P1 body invalidates in-flight camera token")
	main.player(1).pet=original;alternate.queue_free()
	token=state.begin_scene(main,game,queen,"meet_queen")
	check(token>0 and state.abort(main,token) and state.stage()=="meet_queen","canceled Queen scene remains pending")
	token=state.begin_scene(main,game,queen,"meet_queen")
	check(SAVE.save(main,save_path) and SAVE.load_into(main,save_path) and not state.complete_scene(main,game,queen,"meet_queen",token),"save reload replays unfinished scene and invalidates callback")
	check(not state.world_certified(main),"restored chapter clears transient certificate")
	check(state.certify_ambush(main,director),"restore recertifies independently before continuing")
	token=state.begin_scene(main,game,queen,"meet_queen")
	main.in_cutscene=true;p1.menu_input_blocked=true
	check(state.complete_scene(main,game,queen,"meet_queen",token) and state.stage()=="meet_mayor","valid completion while source beat controls input advances just Queen")
	main.in_cutscene=false;p1.menu_input_blocked=false
	await plant(p1,ROUTE.MAYOR_ANCHOR)
	var ping:=presenter("Mayor Ping","mayor",ROUTE.MAYOR_ANCHOR)
	check(state.begin_scene(main,game,ping,"meet_mayor")==0,"generic old Mayor Ping cannot occupy authentic scene")
	var mayor:=presenter("Mayor Chuanshan","mayor_chuanshan",ROUTE.MAYOR_ANCHOR)
	check(state.begin_scene(main,game,mayor,"meet_mayor")==0,"named placeholder without verified source metadata denied")
	# Scoped interface only; real Mayor source is separately undergoing native import.
	mayor.set_meta("owner_source_id","mayor_chuanshan")
	token=state.begin_scene(main,game,mayor,"meet_mayor")
	check(token>0 and state.stage()=="meet_mayor","approved verified-source presenter contract claims separately")
	check(state.complete_scene(main,game,mayor,"meet_mayor",token) and state.stage()=="walk_to_cave","Mayor completion yields playable journey, not cave reveal")
	# P2 position, discovery or teleport cannot advance P1 route.
	await plant(p1,ROUTE.MAYOR_ANCHOR)
	state.observe(main,game,.016)
	p2.global_position=ROUTE.CAVE_OVERLOOK;state.observe(main,game,.016)
	check(state.route_leg()==0,"other split seat at cave does not advance P1")
	await plant(p1,ROUTE.CAVE_OVERLOOK);state.observe(main,game,.016)
	check(state.route_leg()==0 and state.stage()=="walk_to_cave","instant cave teleport from town cannot advance")
	# Actual source-coordinate continuity samples through traversable existing
	# routes, separate from actual native collision threshold fixture.
	state._reset_motion()
	path_samples([ROUTE.MAYOR_ANCHOR,Vector3(-119.6,-31.55,-89.4),Vector3(-119.6,-31.55,-58.3),Vector3(-139.5,-31.55,-57.5),Vector3(-146,-31.9,-60.3)])
	check(state.route_leg()==1,"continuous source-coordinate West Gate town exit persisted")
	check(SAVE.save(main,save_path) and SAVE.load_into(main,save_path) and state.route_leg()==1,"save/reload mid-journey preserves real first leg only")
	check(not state.world_certified(main),"restored chapter clears transient certificate")
	check(state.certify_ambush(main,director),"restore recertifies independently before continuing")
	state._reset_motion()
	path_samples([Vector3(-152.,-31.9,-60),Vector3(-149.5,-31.9,-88),Vector3(-150.5,-31.9,-101),Vector3(-152.5,-31.9,-113),Vector3(-159.5,-31.8,-124),Vector3(-168,-31.4,-128.4),ROUTE.CAVE_APPROACH,ROUTE.CAVE_MOUTH])
	check(state.route_leg()==2 and state.stage()=="walk_to_cave","dry route reaches actual mouth, no premature completion")
	state._reset_motion()
	path_samples([ROUTE.CAVE_OVERLOOK,ROUTE.CAVE_OVERLOOK+Vector3(.5,0,0)])
	check(state.stage()=="walk_to_cave","inside cave checkpoint/teleport without tunnel trace cannot complete")
	state._reset_motion()
	var points:Array=ROUTE.CAVE_TRACE.duplicate()
	path_samples(points.slice(0,3))
	state._respawned(p1.get_instance_id())
	path_samples(points.slice(2))
	check(state.stage()=="walk_to_cave","respawn mid-tunnel invalidates unfinished trace")
	state._reset_motion();path_samples(points)
	check(state.stage()=="cave_reveal","actual ordered source route down to overlook earns final short reveal")
	await plant(p1,ROUTE.CAVE_OVERLOOK)
	check(state.begin_scene(main,game,queen,"cave_reveal")==0,"Queen still in town cannot claim cave reveal")
	queen.global_position=ROUTE.CAVE_OVERLOOK+Vector3(-1.4,0,-.2)
	check(state.begin_scene(main,game,queen,"cave_reveal")==0,"Mayor still in town cannot claim final reveal")
	mayor.global_position=ROUTE.CAVE_OVERLOOK+Vector3(1.5,0,.3)
	token=state.begin_scene(main,game,queen,"cave_reveal")
	check(token>0 and state.complete_scene(main,game,queen,"cave_reveal",token) and state.complete(),"same Queen in actual cave and actual P1 reveal completes opening only")
	check(SAVE.save(main,save_path) and SAVE.load_into(main,save_path) and state.complete() and not state.begin_new_adventure(),"completed chapter survives save and never replays")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(save_path));data.erase("opening_chapter");var file:=FileAccess.open(save_path,FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close()
	check(SAVE.load_into(main,save_path) and state.stage()=="legacy_unenrolled" and not state.complete(),"old saves without field bypass without fake progression")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("OPENING_CHAPTER QA ",pass_n," PASS / ",fail_n," FAIL")
	quit(0 if fail_n==0 else 1)

