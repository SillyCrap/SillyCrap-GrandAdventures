extends SceneTree
## All twelve original dedicated rig attacks: actual mapped keyboard Z
## and native swept contact in a scoped existing admitted enemy fixture.
## Live walked encounter activation is covered separately.
const EAST="snow_east_approach"
class Level:
	var high:Node3D
	var campfires:Array=[]
class High extends Node3D:
	func land_face_y(_x:float,_z:float)->float:return 0.
class Board extends Node3D:
	var players:Array=[]
	var guest:=false
	var net
	var folk
	var level:=Level.new()
	var exploration_map
	var in_cutscene:=false
	var state:=1
	func is_playing():return state==1
	func local_split_menu_mode():return false
	func all_pets():return players.map(func(s):return s.pet)
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func menu_for(_slot):return null
var board:Board
var director:Node3D
var total:=0
var failed:=0
var at:=Vector3(94,.02,-276.)
func _initialize():run.call_deferred()
func ck(ok:bool,label:String)->void:
	total+=1;failed+=int(not ok);print("DIRECT ROSTER ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func make_pet(who:String,slot:=1):
	var p=load("res://scripts/pet.gd").new();var spec:Dictionary=load("res://scripts/characters.gd").STARTERS.filter(func(x):return x.model==who)[0];p.setup(spec,"p%d_"%slot);p.position=at
	p.controlled=true;p.dozing=false;board.add_child(p)
	board.players.append({"slot":slot,"pet":p,"remote":false,"leaving":false})
	p.facing=Vector3.BACK;p.model_root.rotation.y=0.
	return p
func make_enemy(p,dir:Vector3,dist:float)->Node3D:
	var a=load("res://scripts/snow_enemy.gd").new().build(director,EAST,p.global_position+dir*dist,false,1)
	director.add_child(a);a.set_physics_process(false);a.emerge_left=0.;a.mesh_root.position.y=0.
	a.collision_layer=1;a._play("idle");a.ready_at=9999.
	var g:Dictionary=director.zones[EAST]
	g.active=true;g.pack=[a];g.occupants={1:p};g.health={1:3};g.max_players=1
	g.stretch={"bounds":Rect2(83.,-287.,35.,24.),"center":Vector2(94.,-276.),"axis":Vector2.RIGHT}
	return a
func key(on:bool):
	var e:=InputEventKey.new();e.physical_keycode=KEY_Z;e.keycode=KEY_Z;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func run()->void:
	root.get_node("Game").bind_pad(1,-1)
	board=Board.new();board.name="Main";root.add_child(board)
	var high:=High.new();board.add_child(high);board.level.high=high
	var floor:=StaticBody3D.new();floor.position=Vector3(100,-.5,-275);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(75,1,110);c.shape=sh;floor.add_child(c);board.add_child(floor)
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,907,true);board.add_child(director);director.set_physics_process(false)
	for who in ["stiffles","larry","carl","alf","belton","cheeks","walter","ram","ralph","gomez","cat_frantic","casey"]:
		var p=make_pet(who);await frames(25)
		ck(p.is_on_floor(),who+" original physical pet grounded")
		var clip: String="combat/"+str(p.moves.HERO_ATTACK[who][0])
		ck(p.anim.has_animation(clip),who+" authentic Godot AnimationLibrary installed")
		var lib:Animation=p.anim.get_animation(clip)
		var all_tracks:=true;var moved:=0
		for i in lib.get_track_count():
			var path:=lib.track_get_path(i)
			all_tracks=all_tracks and p.rig.sk.find_bone(path.get_subname(0))>=0
			if lib.track_get_type(i)==Animation.TYPE_ROTATION_3D:
				var q:Quaternion=lib.track_get_key_value(i,0);var end:Quaternion=lib.track_get_key_value(i,lib.track_get_key_count(i)-1)
				all_tracks=all_tracks and q.angle_to(end)<.005
				for j in lib.track_get_key_count(i):
					if q.angle_to(lib.track_get_key_value(i,j))>.1:moved+=1;break
		ck(all_tracks and moved>=4,who+" authored tracks target real joints and settle to native neutral")
		# A newly mapped single key never creates exploration damage.
		key(true);await frames(2);key(false)
		ck(not is_instance_valid(p._strike_flash),who+" no impact outside combat")
		ck(p.moves.clip.is_empty() and not p.winding and p.butt<=0.,who+" direct input does nothing outside real admission")
		p.queue_free();board.players.clear();await frames(6)
		p=make_pet(who);await frames(25)
		ck(p.is_on_floor() and p.moves.allowed(p),who+" clean neutral combat test admission")
		var dir:Vector3=Vector3.FORWARD if who in ["alf","larry"] else Vector3.BACK
		var enemy:=make_enemy(p,dir,1.15 if who in ["stiffles","larry"] else 1.05)
		await frames(3)
		var before:int=enemy.life;var initial_pos:Vector3=p.global_position
		key(true);await frames(2);key(false)
		ck(p.moves.clip==clip and p.cur_anim==clip,who+" actual physical input enters unique combat strike")
		ck(not p.scooting and not p.winding and p.butt<=0. and p.glide<=0.,who+" original exploration action did not leak into strike")
		await frames(18)
		print("DIRECT ROSTER TRACE ",who," phase ",p.moves.phase()," hp ",enemy.life," pos ",p.global_position-initial_pos)
		ck(p.global_position.distance_to(initial_pos)<1.5,who+" strike movement remains bounded physical locomotion")
		# The player can signal a new direction while a strike is locked.
		# Keep the real hit pose until the sweep ends, then lead with the head.
		var protected := true
		var turns := false
		p.forced = {"move":Vector3.RIGHT}
		for frame in 42:
			await physics_frame
			if p.moves.clip != clip:
				p.forced.clear()
				continue
			if p.moves.phase() <= .6:
				protected = protected and not p._trajectory.active
			elif absf(p._trajectory._angle.y) > .03:
				turns = true
		ck(is_instance_valid(p._strike_flash) and not p._strike_flash.visible,who+" contact accent triggered and retired")
		ck(protected and turns,who+" visual direction change only after strike contact")
		ck(enemy.life==before-1,who+" real hoof contact removes exactly one authoritative native enemy hit")
		ck(p.moves.clip.is_empty(),who+" strike recovers naturally")
		enemy.queue_free();director.zones[EAST].active=false;director.zones[EAST].pack=[];director.zones[EAST].occupants={};director.zones[EAST].health={}
		p.queue_free();board.players.clear();await frames(6)
	print("DIRECT ROSTER TOTAL ",total-failed,"/",total)
	quit(0 if failed==0 else 1)
