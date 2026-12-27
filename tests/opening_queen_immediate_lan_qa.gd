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
	var lead=board.player(1).pet
	var hit:Dictionary=director._surface_near(Vector3(-125.,0.,-56.8))
	check(not hit.is_empty() and child_actor.available,"real baked Jade terrain and exact narrator rig")
	if hit.is_empty() or not child_actor.available:quit(2);return
	if role=="host":
		game.opening_chapter.restore({"version":1,"stage":"initial_ambush","route_leg":0})
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null and net.snow_remote_ready(2)),"remote seat authenticated")
		var p=board.player(2).pet
		await grounded(lead,hit.position+Vector3(-2.,0.,0.))
		await grounded(p,hit.position)
		check(p.is_on_floor(),"remote actual body grounds on baked street")
		var group:Dictionary=director.zones[EAST]
		group.active=true;group.max_players=2;group.occupants={1:lead,2:p};group.health={1:3,2:3}
		var actor=load("res://scripts/snow_enemy.gd").new().build(director,EAST,p.global_position+Vector3(1.,0.,0.),false,2,true);director.add_child(actor,true);actor.set_physics_process(false);group.pack=[actor]
		mark("spawned")
		check(await wait_for(func():return net.snow_actor_ready(2,actor) and exists("seen")),"actual opening stone actor remote admission ACK")
		story_director.hero=lead;story_director.token=100;story_director.beat="precombat";story_director.shot=1;story_director.shot_duration=8.;story_director.caption_speaker="Narrator";story_director.caption_line=story_director.VOICE_LINES["father_snow_discovery"][1]
		story_director.camera=Camera3D.new();board.add_child(story_director.camera);story_director.camera.global_position=hit.position+Vector3(0.,3.,5.);story_director.camera_committed=true
		mark("prelude")
		check(await wait_for(func():return p.has_meta("opening_lan_hold") and exists("prelude_seen")),"near guest sees real precombat wire while pack buried")
		check(actor.emerge_left>0. and actor.collision_layer==0 and actor.life==actor.maximum_life and story_director.token==100,"guest cannot activate/skip/hit prelude actor")
		story_director.token=0;story_director.camera_committed=false
		check(await wait_for(func():return not p.frozen and exists("prelude_restored")),"prelude hold releases before actual combat")
		actor.emerge_left=0.;actor.mesh_root.position=Vector3.ZERO;actor._play("idle")
		mark("attack")
		check(await wait_for(func():return p.forced.get("action",false)),"remote real action reaches authoritative seat")
		var before:int=actor.life
		p.facing=Vector3.RIGHT;p._snow_ram_begin("charge");p.charging=1.;p._hit_folk(actor,12.)
		check(actor.life==before-1,"remote actual Pet contact consumes one opening enemy hit")
		actor.queue_free();group.pack=[];group.active=false
		check(game.opening_chapter.stage()=="initial_ambush","uncertified partial fixture cannot advance chapter")
		# A fixture presentation of actual director wire fields, not a fabricated
		# authority claim: existing native director QA verifies real local scene.
		game.opening_chapter.restore({"version":1,"stage":"meet_queen","route_leg":0})
		child_actor.body.global_position=hit.position+Vector3(0.,0.,2.)
		child_actor.body.show();child_actor._play("salute");child_actor._set_shadow(.3)
		story_director.hero=lead;story_director.token=101;story_director.beat="meet_queen";story_director.shot=0;story_director.shot_duration=4.;story_director.caption_speaker="Narrator";story_director.caption_line=story_director.VOICE_LINES["father_gate"][1]
		story_director.presenter=queen
		story_director.camera_committed=false
		story_director.queen_cover=ColorRect.new();board.add_child(story_director.queen_cover)
		mark("staging")
		check(await wait_for(func():return p.has_meta("opening_lan_hold") and exists("staging_seen")),"near guest gets authenticated pre-camera cover")
		check(p.frozen and story_director.token==101,"remote held during covered staging")
		story_director.queen_cover.queue_free();story_director.queen_cover=null
		story_director.camera=Camera3D.new();board.add_child(story_director.camera);story_director.camera.global_position=hit.position+Vector3(0.,3.,5.);story_director.camera_committed=true
		mark("scene")
		check(await wait_for(func():return p.has_meta("opening_lan_hold") and exists("scene_seen")),"near actual remote seat held and watches lens")
		check(p.frozen and p.global_position.distance_to(hit.position)<.5,"hold does not teleport")
		check(await wait_for(func():return exists("skip_attempt")),"guest presses mapped interact during scene")
		check(story_director.token==101 and not p.forced.get("interact",false),"remote button cannot skip or interact")
		story_director.shot=1;story_director.caption_speaker="Queen Bee";story_director.caption_line="[worried buzzing]";child_actor._set_shadow(.8)
		check(await wait_for(func():return exists("next_seen")),"next shot and real ink fade mirrored")
		# Real montage component and actual host projection fields over
		# live ENet; the fixture advances cuts, not chapter authority.
		var archive_script=load("res://scripts/story/opening_bear_montage.gd")
		archive_script.warm()
		check(await wait_for(func():return archive_script.ready()),"actual archive assets warmed on host")
		story_director.seat=board.player(1)
		story_director._build_overlay()
		for phase in ["champion","boxing","change"]:
			for i in story_director.BEATS["meet_queen"].size():
				var row:Array=story_director.BEATS["meet_queen"][i]
				if row[0]!="bear_montage" or row[4]!=phase:continue
				story_director.shot=i;story_director.caption_speaker=row[2];story_director.caption_line=row[3]
				story_director.shot_duration=row[1];story_director.shot_time=.65
				story_director._show_bear_montage(phase)
				check(story_director.montage_phase()==phase,"actual host archive phase "+phase)
				check(await wait_for(func():return exists("archive_"+phase)),"authentic remote archive projected "+phase)
				break
		story_director._hide_bear_montage()
		for i in story_director.BEATS["meet_queen"].size():
			var row:Array=story_director.BEATS["meet_queen"][i]
			if row[3]!=story_director.VOICE_LINES["daughter_find_mayor"][1]:continue
			story_director.shot=i;story_director.caption_speaker=row[2];story_director.caption_line=row[3]
			story_director.shot_duration=row[1];story_director.shot_time=.1
			break
		check(await wait_for(func():return exists("daughter_conversation_seen")),"actual daughter conversation and guest world target restored")
		# Simulate a late snapshot of a finished line: do not restart it.
		for i in story_director.BEATS["meet_queen"].size():
			var row:Array=story_director.BEATS["meet_queen"][i]
			if row[3]!=story_director.VOICE_LINES["daughter_short_version"][1]:continue
			story_director.shot=i;story_director.caption_speaker=row[2];story_director.caption_line=row[3]
			story_director.shot_duration=row[1];story_director.shot_time=9.
			break
		check(await wait_for(func():return exists("expired_seen")),"expired host line not restarted on guest")
		if is_instance_valid(story_director.overlay):story_director.overlay.queue_free();story_director.overlay=null
		var reaction:=-1
		for i in story_director.BEATS[story_director.beat].size():
			if story_director.BEATS[story_director.beat][i][4]=="reaction":reaction=i;break
		story_director.shot=reaction;story_director.caption_speaker="";story_director.caption_line="";story_director.shot_time=.4
		check(await wait_for(func():return exists("animal_seen")),"guest receives native species cue once")
		story_director.token=0;story_director.camera_committed=false;child_actor.body.hide()
		check(await wait_for(func():return not p.frozen and not p.has_meta("opening_lan_hold") and exists("restored")),"host and guest restore original pose/input/lens")
		var form:Dictionary=child_actor._load_form(child_actor.SON_RIG)
		check(not form.is_empty(),"real approved son alternate form loads")
		if not form.is_empty():
			child_actor._install_form(form,"son");child_actor.body.show();child_actor._set_shadow(0.);child_actor._play("idle")
			child_actor.speech.say("Stiffles! There you are.",true)
			check(await wait_for(func():return exists("son_seen")),"same nearby child swaps actual form and mirrors ambient speech")
			child_actor.body.hide()
		p.global_position=hit.position+Vector3(160.,0.,0.)
		story_director.token=102;story_director.camera_committed=true;mark("far")
		await create_timer(.8).timeout
		check(not p.frozen and not p.has_meta("opening_lan_hold"),"distant remote seat stays live")
		mark("done")
		await wait_for(func():return exists("far_seen"))
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1") and await wait_for(func():return net.is_guest()),"guest joins real transport")
		check(await wait_for(func():return net._snow_replicas.size()==1),"opening remote replica arrives")
		var actor=net._snow_replicas.values()[0]
		check(actor.network_replica and actor.opening_stone_emergence and actor.collision_layer==0 and actor.get_node_or_null("OpeningStoneFissure")!=null,"authentic stone visual only")
		mark("seen")
		check(await wait_for(func():return exists("prelude") and is_instance_valid(net._opening_view) and net._opening_view.token==100),"precombat native host lens received")
		check(net._opening_view.voice.last_key=="father_snow_discovery" and actor.emerge_left>0. and actor.collision_layer==0,"exact narrator cue and buried visual, no guest combat authority")
		Input.action_press("p1_interact");await process_frame;await process_frame;Input.action_release("p1_interact")
		mark("prelude_seen")
		check(await wait_for(func():return net._opening_view.token==0 and not board.player(1).pet.menu_input_blocked),"precombat projection restores controls")
		mark("prelude_restored")
		check(await wait_for(func():return exists("attack")),"host asks real action")
		Input.action_press("p1_action");await process_frame;await process_frame;Input.action_release("p1_action")
		check(await wait_for(func():return exists("staging") and is_instance_valid(net._opening_stage_cover)),"guest sees immediate dark cut before actor relocation")
		check(net.guest_opening.get("queen_staging_token",0)==101 and net._opening_view.token==0,"same host token staging without fabricated camera")
		check(load("res://scripts/story/voice_scene_gate.gd").cinematic(board),"guest staging suppresses ambient voice/mic gate")
		mark("staging_seen")
		check(await wait_for(func():return exists("scene") and is_instance_valid(net._opening_view) and net._opening_view.token==101),"near remote sees actual projected camera")
		var s=board.player(1)
		check(not is_instance_valid(net._opening_stage_cover),"cover clears once host camera is projected")
		check(s.vp.get_camera_3d()==net._opening_view.camera and s.pet.menu_input_blocked and s.cam.menu_input_blocked,"private camera and input lease")
		check(child_actor.body.visible and child_actor.current_form=="daughter" and absf(child_actor.network_shadow-.3)<.001,"exact authentic daughter shadow mirrored")
		check(net._opening_view.voice.cues>0 and net._opening_view.caption.text.contains("Narrator"),"recorded cue and actual caption")
		check(net.guest_opening.get("status","")=="Paused" and not game.opening_chapter.enrolled(),"read-only host chapter projection without guest save mutation")
		mark("scene_seen")
		Input.action_press("p1_interact");await process_frame;await process_frame;Input.action_release("p1_interact");mark("skip_attempt")
		check(await wait_for(func():return net._opening_view.shot==1 and absf(child_actor.network_shadow-.8)<.001),"next host caption and shadow")
		check(await wait_for(func():return net._opening_view.voice.last_key=="queen_native_buzz" and net._opening_view.voice.nonverbal_cues==1),"actual Queen native buzz uses guest reserved nonspatial cinematic lane")
		mark("next_seen")
		var prior_target:int=s.vp.render_target_update_mode
		for phase in ["champion","boxing","change"]:
			check(await wait_for(func():return is_instance_valid(net._opening_view.montage) and net._opening_view.montage.current_phase==phase),"host actual montage phase projected "+phase)
			if is_instance_valid(net._opening_view.montage):
				var m=net._opening_view.montage
				var expected:String="father_bear_"+("ring" if phase=="boxing" else phase)
				check(m.bear.scene_file_path=="res://assets/models/folk/bear.glb" and m.size.x>=799. and s.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED and net._opening_view.voice.last_key==expected,"real guest private full-seat archive and exact father cue "+phase)
			mark("archive_"+phase)
		check(await wait_for(func():return net._opening_view.voice.last_key=="daughter_find_mayor" and not is_instance_valid(net._opening_view.montage)),"guest returns to natural Bella dialogue after archive")
		check(s.vp.render_target_update_mode==prior_target and s.vp.get_camera_3d()==net._opening_view.camera and net._opening_view.caption.text.contains("Mayor"),"guest restores own cinematic world viewport and correct conversation caption")
		mark("daughter_conversation_seen")
		check(await wait_for(func():return net._opening_view.voice.last_key=="daughter_short_version"),"expired recorded conversational snapshot reaches guest")
		check(not net._opening_view.voice.player.playing,"late snapshot does not replay expired voice")
		mark("expired_seen")
		check(await wait_for(func():return net._opening_view.animal_seen.has("Stiffles")),"actual Pet original species cue on remote reaction")
		var actor_pet=board.puppet_pet("Stiffles")
		var emitted:int=actor_pet._last_species_cue_ms
		await create_timer(.5).timeout
		check(emitted>0 and actor_pet._last_species_cue_ms==emitted,"same reaction packets never replay animal sound")
		mark("animal_seen")
		check(await wait_for(func():return net._opening_view.token==0 and s.vp.get_camera_3d()==s.cam.cam and not child_actor.body.visible),"release lens and nearby model visibility")
		check(not s.pet.menu_input_blocked and not s.cam.menu_input_blocked,"restore guest control")
		mark("restored")
		check(await wait_for(func():return child_actor.body.visible and child_actor.current_form=="son" and child_actor.model.scene_file_path==child_actor.SON_RIG and child_actor.speech.text=="Stiffles! There you are."),"actual son rig and existing ambient line share one child")
		mark("son_seen")
		check(await wait_for(func():return exists("done")),"distant stage reached")
		check(net._opening_view.token==0 and not s.pet.menu_input_blocked,"far unrelated guest sees no cinema")
		mark("far_seen")
	print("OPENING LAN ",role," ",checks-failed,"/",checks)
	story_director.token=0;net.stop();await process_frame
	quit(1 if failed else 0)
