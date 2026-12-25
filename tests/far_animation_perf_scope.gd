extends SceneTree
const REST:=preload("res://scripts/far_rest.gd")
const VISUAL:=preload("res://scripts/far_animation_rest.gd")
class Npc extends CharacterBody3D:
	var height:=1.0
	var model_root:Node3D
	var riding=null
	var power:=""
	var listening_to=null
	var state:="idle"
	var extra:Dictionary={}
	var routine:Array=[]
	var clock:=0.
	var speed:=1.5
	var routine_i:=0
	var puppet:=false
	var hidden_for_player:=false
	func _physics_process(dt:float)->void:clock+=dt
	func _finish(_which)->void:pass
class Folk extends Node:
	var all:Array=[]
class Main extends Node3D:
	var players:Array=[]
	var eyes:Array=[]
	var folk:=Folk.new()
	func _ready():add_child(folk)
	func all_pets()->Array:return eyes
func _initialize()->void:call_deferred("run")
func spin(n:int)->void:
	for i in n:await process_frame
func make_clip()->AnimationLibrary:
	var lib:=AnimationLibrary.new()
	var clip:=Animation.new();clip.length=2.;clip.loop_mode=Animation.LOOP_LINEAR
	for i in 24:
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Skeleton3D:bone_"+str(i)))
		for f in 5:
			clip.rotation_track_insert_key(track,float(f)*.5,Quaternion(Vector3(1,0,0),.15*sin(float(f)*PI*.5+float(i)*.03)))
	lib.add_animation("idle",clip);return lib
func make_actor(main:Main,lib:AnimationLibrary,i:int)->AnimationPlayer:
	var n:=Npc.new();n.position=Vector3(300.0+float(i%4)*.7,0.,float(i%13)*.7);main.add_child(n);main.folk.all.append(n)
	var visual:=Node3D.new();n.add_child(visual);n.model_root=visual
	var sk:=Skeleton3D.new();sk.name="Skeleton3D";visual.add_child(sk)
	for j in 24:
		sk.add_bone("bone_"+str(j));sk.set_bone_rest(j,Transform3D(Basis.IDENTITY,Vector3(0,.025 if j else 0.,0)))
		if j>0:sk.set_bone_parent(j,j-1)
	var player:=AnimationPlayer.new();visual.add_child(player);player.root_node=NodePath("..");player.add_animation_library(&"",lib);player.play("idle")
	return player
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var asset_index:=args.find("--actual-glb")
	if asset_index>=0:
		if asset_index+1>=args.size():quit(2);return
		var doc:=GLTFDocument.new()
		var st:=GLTFState.new()
		if doc.append_from_file(args[asset_index+1],st)!=OK:quit(1);return
		var actual:=doc.generate_scene(st);root.add_child(actual)
		var ap:AnimationPlayer=actual.find_children("*","AnimationPlayer",true,false)[0]
		var visual:=VISUAL.new()
		ap.play("walk");await spin(8)
		assert(visual._safe_player(ap,actual))
		var at:=ap.current_animation_position
		visual.suspend(actual,actual);assert(not ap.active and visual.sleeping_nodes()==1)
		await spin(15);assert(absf(at-ap.current_animation_position)<.0001)
		visual.resume(actual);await spin(8);assert(ap.active and absf(at-ap.current_animation_position)>.001)
		var rigs:=actual.find_children("*","Skeleton3D",true,false)
		print("REAL IMPORTED GLTF ",rigs[0].get_bone_count()," joints classification/native playback suspend-resume PASS")
		actual.queue_free();await spin(2)
	else:
		print("No optional actual GLB supplied; synthetic native skeleton benchmark only.")
	var main:=Main.new();root.add_child(main)
	var eye:=Node3D.new();main.add_child(eye);eye.position=Vector3(150,0,0);main.eyes=[eye]
	var lib:=make_clip()
	var players:Array=[]
	for i in 160:players.append(make_actor(main,lib,i))
	var rest:=REST.new()
	rest.tick(main,0.,true)
	await spin(15)
	var timings:Array=[]
	for round in 3:
		for active in [true,false]:
			eye.position=Vector3(150,0,0) if active else Vector3.ZERO
			var mark:=Time.get_ticks_usec();rest.tick(main,0.,true);var switch_ms:=(Time.get_ticks_usec()-mark)/1000.
			await spin(10)
			assert(rest.resting().x==160)
			assert(rest.resting_visual_nodes()==(0 if active else 160))
			assert(players.all(func(p):return p.active==active))
			var first:float=players[0].current_animation_position
			var start:=Time.get_ticks_usec()
			for frame in 90:
				rest.tick(main,1./60.)
				await process_frame
			var ms:=(Time.get_ticks_usec()-start)/1000.
			var moved:bool=absf(players[0].current_animation_position-first)>.001
			assert(moved==active)
			timings.append([active,ms,switch_ms])
			print("NATIVE_SCOPE active=",active," frames=90 ms=",ms," transition_ms=",switch_ms)
	var active_ms:Array=[];var rest_ms:Array=[]
	for t:Array in timings:
		if t[0]:active_ms.append(t[1])
		else:rest_ms.append(t[1])
	active_ms.sort();rest_ms.sort()
	print("NATIVE_SCOPE MEDIAN active=",active_ms[1],"ms resting=",rest_ms[1],"ms native 160x24 visual tracks, no rendered world, physical AI off in both cases")
	quit()
