extends SceneTree
## Two real ENet peers with production NetCoop, director, enemy models and
## Pet damage entry; isolated surveyed flat floor instead of two full mountains.
const EAST="opening_lowland_approach"
var story_director
var child_actor
var queen
var game
var role: String
var sync_dir: String
var board
var net
var director
var checks:=0
var failed:=0
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return -31.5
class Level:
	var high:Node3D
	var campfires:Array=[]
	var mine
class Seat:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
	var vp:SubViewport
class Cam extends Node3D:
	var cam:Camera3D
	var menu_input_blocked:=false
	var pending_drag:=Vector2.ZERO
	var yaw:=0.
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class SlugModel:
	extends Node3D
	var swig:=0.
	func pose(_a,_b,_c,_d):pass
class MinimalFolk extends Node:
	var main
	var all:Array=[]
	var by_name:Dictionary={}
	func set_played(_name,_on):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:=Level.new()
	var story
	var quests
	var exploration_map
	var hud
	var touch
	var weather
	var folk
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	func _refresh_menu_pause():pass
	func _flash(_s):pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,at:Vector3):
		var p=load("res://scripts/pet.gd").new()
		p.char_name=n;p.who="stiffles";p.kit="goat";p.controlled=true;p.species_bank=p.SPECIES_VOICE.bank_for("stiffles")
		p.anim=AnimationPlayer.new();p.add_child(p.anim)
		p.model_root=Node3D.new();p.add_child(p.model_root)
		p.model=SlugModel.new();p.model_root.add_child(p.model)
		p.col=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.55,1.,.65)
		p.col.shape=box;p.col.position.y=.5;p.add_child(p.col)
		add_child(p);p.global_position=at;p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Larry",Vector3(-125.,-31.4,-56.8))
		s.pet.prefix="p%d_"%slot;s.cam=Cam.new()
		add_child(s.view);s.view.size=Vector2(800,480);s.vp=SubViewport.new();s.vp.size=Vector2i(800,480);s.vp.world_3d=get_world_3d();s.view.add_child(s.vp);s.vp.add_child(s.cam);s.cam.cam=Camera3D.new();s.cam.add_child(s.cam.cam);s.cam.cam.make_current();add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(-125.,-31.4,-56.8));extra_pets.append(p);return p
	func become_guest(n):
		guest=true;player(1).pet.char_name=n
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func make_board():
	board=Board.new();board.name="Board";root.add_child(board)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
	for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
		if not path.ends_with(".res"):continue
		var shape:=CollisionShape3D.new();shape.shape=load("res://tests/fixtures/opening_jade_ground/"+path);ground.add_child(shape)
	board.join(1)
	var folk:=MinimalFolk.new();folk.main=board;board.add_child(folk);board.folk=folk
	queen=load("res://scripts/npc.gd").new().setup({"name":"Queen Bee","role":"queenbee","model":"queenbee","height":.38,"at":Vector3(-129.,-31.4,-57.5),"voice":"queenbee","pitch":1.4,"gait":"hover","roam":0.,"speed":.8},folk)
	folk.add_child(queen);queen.set_physics_process(false);folk.all.append(queen);folk.by_name["Queen Bee"]=queen
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	var normal=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,317,true);board.add_child(normal);normal.set_physics_process(false)
	director=load("res://scripts/opening_story_ambush.gd").new().configure(board);board.add_child(director);director.current_ground=ground;director.set_physics_process(false)
	child_actor=load("res://scripts/narrator_daughter.gd").install(board);child_actor.set_physics_process(false)
	story_director=load("res://scripts/story/opening_cinematics.gd").new().setup(board,game);board.add_child(story_director);story_director.set_physics_process(false);story_director.set_process(false)

func grounded(p,at:Vector3):
	p.global_position=at+Vector3.UP*.15
	for i in 10:
		p.velocity=Vector3.DOWN*4.
		p.move_and_slide()
		await physics_frame
func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	game=root.get_node("Game");game.reset();make_board();await physics_frame
	var cave=load("res://scripts/world/queen_cave.gd").build();board.add_child(cave)
	await physics_frame;await physics_frame
	var lead=board.player(1).pet
	var location:=Vector3(-181.,-49.45,-180.3)
	if role=="host":
		game.opening_chapter.restore({"version":1,"stage":"initial_ambush","route_leg":0})
		check(net.host(),"actual ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null and net.snow_remote_ready(2)),"authenticated guest seat")
		var remote=board.player(2).pet
		await grounded(lead,location)
		await grounded(remote,location+Vector3(-1.,0.,1.))
		check(lead.is_on_floor() and remote.is_on_floor(),"actual both cave bodies grounded")
		var art=load("res://scripts/story/early_cave_theft.gd").new();board.add_child(art)
		check(art.survey(cave,lead,cave.hall.get_node("WaxThrone")) and art.mount(),"host real source path and rig")
		story_director.hero=lead;story_director.token=114;story_director.beat="early_cave_theft";story_director.shot=0;story_director.shot_duration=art.finish;story_director.caption_speaker="Queen Bee";story_director.caption_line="[alarm buzz]";story_director.early_cave=art
		story_director.camera=Camera3D.new();board.add_child(story_director.camera);story_director.camera.global_transform=art.pose_at(0.);story_director.camera.fov=art.fov_at(0.);story_director.camera_committed=true
		mark("scene")
		check(await wait_for(func():return remote.has_meta("opening_lan_hold") and exists("seen")),"near guest receives actual private clip and authenticated hold")
		story_director.shot=1;story_director.shot_time=4.2;story_director.caption_speaker="";story_director.caption_line="";art.sample(4.2);story_director.camera.global_transform=art.pose_at(4.2);mark("run")
		check(await wait_for(func():return exists("running")),"guest follows host escape path")
		story_director.shot_time=art.finish-.1;art.sample(story_director.shot_time);story_director.camera.global_transform=art.pose_at(story_director.shot_time);mark("fog")
		check(await wait_for(func():return exists("hidden")),"guest mirrors fog conceal")
		story_director.token=0;story_director.camera_committed=false;story_director.early_cave=null;art.queue_free();mark("end")
		check(await wait_for(func():return not remote.frozen and not remote.has_meta("opening_lan_hold") and exists("restored")),"remote restored without gameplay mutation")
		check(game.opening_chapter.stage()=="initial_ambush" and not game.opening_chapter.save_state().get("early_cave_seen",false),"wire fixture cannot fabricate chapter receipt")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1") and await wait_for(func():return net.is_guest()),"actual ENet guest")
		check(await wait_for(func():return exists("scene") and is_instance_valid(net._opening_view) and is_instance_valid(net._opening_view.early_cave)),"guest receives bounded private source path")
		var v=net._opening_view;var local=board.player(1);var art=v.early_cave
		check(v.token==114 and local.vp.get_camera_3d()==v.camera and local.pet.menu_input_blocked,"host token uses guest private camera")
		check(art.points.size()>90 and art.bear.scene_file_path==art.BEAR and art.queen.scene_file_path==art.QUEEN and art.pot.scene_file_path==art.POT,"authentic private Bear/Queen/pot on guest")
		check(not art.pot.is_in_group("honeypot") and not art.bear.is_in_group("folk") and (v.camera.cull_mask & art.MASK)!=0,"no gameplay collector/duplicate actor")
		check(await wait_for(func():return v.voice.last_key=="queen_native_buzz"),"actual reserved insect call received")
		mark("seen")
		check(await wait_for(func():return exists("run") and v.shot==1 and art.last_sample>=4.2),"host run time replicated")
		check(art.bear.global_position.distance_to(art.points[0])>7.,"guest visual follows continuous host path")
		mark("running")
		check(await wait_for(func():return exists("fog") and art.concealed and not art.bear.visible and not art.pot.visible),"guest Bear and pot disappear in fog")
		mark("hidden")
		check(await wait_for(func():return exists("end") and v.token==0 and not is_instance_valid(v.early_cave)),"guest private stage removed")
		check(local.vp.get_camera_3d()==local.cam.cam and not local.pet.menu_input_blocked and not game.opening_chapter.enrolled(),"guest original camera restored, no story save authority")
		mark("restored")
	print("EARLY CAVE LAN ",role," ",checks-failed,"/",checks)
	quit(1 if failed else 0)
