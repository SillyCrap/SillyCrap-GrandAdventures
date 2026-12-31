extends SceneTree
## Casey original horse rig, genuine physical Pet input and swept hoof contact
## through the original snow director. Tests late one-edge buffering using
## the existing roster evade and actual combat enrollment.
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
	total+=1;failed+=int(not ok);print("CASEY ALT ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func make_pet(who:String,slot:=1):
	var p=load("res://scripts/pet.gd").new();var spec:Dictionary=Characters.STARTERS.filter(func(x):return x.model==who)[0];p.setup(spec,"p%d_"%slot);p.position=at
	p.forced={"move":Vector3.ZERO};board.add_child(p)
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
func run()->void:
	board=Board.new();board.name="Main";root.add_child(board)
	var high:=High.new();board.add_child(high);board.level.high=high
	var floor:=StaticBody3D.new();floor.position=Vector3(100,-.5,-275);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(75,1,110);c.shape=sh;floor.add_child(c);board.add_child(floor)
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,907,true);board.add_child(director);director.set_physics_process(false)
	for who in ["casey"]:
		var p=make_pet(who);await frames(25)
		ck(p.is_on_floor(),who+" original physical pet grounded")
		var clip: String="combat/"+str({"casey":"tipsy_heel_stomp"}[who])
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
		# Without an encounter, dual button does not replace the normal X move.
		p.forced={"move":Vector3.ZERO,"signature":true,"action":true,"action_held":true}
		await frames(2)
		ck(p.moves.clip!=clip,who+" exploration chord cannot activate combat-only strike")
		p.queue_free();board.players.clear();await frames(6)
		p=make_pet(who);await frames(25)
		ck(p.is_on_floor() and p.moves.allowed(p),who+" clean neutral combat test admission")
		var dir:Vector3=Vector3.BACK
		var enemy:=make_enemy(p,dir,1.05)
		await frames(3)
		var before:int=enemy.life;var initial_pos:Vector3=p.global_position
		p.forced={"move":Vector3.ZERO,"signature":true,"action":true,"action_held":true}
		await frames(2);p.forced={"move":Vector3.ZERO}
		ck(p.moves.clip==clip and p.cur_anim==clip,who+" actual physical input enters unique combat strike")
		ck(not p.scooting and not p.winding and p.butt<=0. and p.glide<=0.,who+" original exploration action did not leak into strike")
		await frames(18)
		print("CASEY ALT TRACE ",who," phase ",p.moves.phase()," hp ",enemy.life," pos ",p.global_position-initial_pos)
		ck(p.global_position.distance_to(initial_pos)<1.5,who+" strike movement remains bounded physical locomotion")
		await frames(30)
		ck(enemy.life==before-1,who+" real hoof contact removes exactly one authoritative native enemy hit")
		ck(p.moves.clip.is_empty(),who+" strike recovers naturally")
		enemy.queue_free();director.zones[EAST].active=false;director.zones[EAST].pack=[];director.zones[EAST].occupants={};director.zones[EAST].health={}
		p.queue_free();board.players.clear();await frames(6)
	# This fixture now becomes an ordinary local host, with the real bottle
	# rather than the network fallback. Primary X and stationary RB own it.
	board.add_to_group("stiffles_graphics_host")
	var horse=make_pet("casey");await frames(25)
	ck(is_instance_valid(horse._casey_bottle),"local Casey retains authentic bottle")
	horse.forced={"move":Vector3.ZERO,"action":true,"action_held":true}
	await frames(2);horse.forced={"move":Vector3.ZERO}
	ck(horse._casey_arc>=0. and horse.moves.clip.is_empty(),"original local X retains native rope-bottle swing")
	var foe:=make_enemy(horse,Vector3.BACK,3.);await frames(2)
	horse.forced={"move":Vector3.ZERO,"action":true,"action_held":true,"signature":true}
	await frames(2);horse.forced={"move":Vector3.ZERO}
	ck(horse._casey_arc>=0. and horse.moves.clip.is_empty(),"active bottle swing cannot be interrupted by combat chord")
	await frames(65)
	horse.forced={"move":Vector3.ZERO,"signature":true}
	await frames(2);horse.forced={"move":Vector3.ZERO}
	ck(horse.has_meta("special_drink") and not horse._casey_bottle.trick.is_empty(),"stationary RB retains genuine swig")
	foe.queue_free();horse.queue_free();board.players.clear();await frames(6)
	print("CASEY ALT TOTAL ",total-failed,"/",total)
	quit(0 if failed==0 else 1)
