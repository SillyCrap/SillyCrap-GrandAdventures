extends SceneTree
const REST:=preload("res://scripts/far_rest.gd")
class ModelRoot extends Node3D:
	var cues:=0
	func ping()->void:cues+=1
class Npc extends CharacterBody3D:
	var height:=1.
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
	var actor_ticks:=0
	func _physics_process(dt:float)->void:actor_ticks+=1;clock+=dt
	func _finish(_which)->void:pass
class Folk extends Node:
	var all:Array=[]
class Seat extends RefCounted:
	var pet:Node3D
	var cam:Camera3D
	var vp:SubViewport
class Main extends Node3D:
	var players:Array=[]
	var pets:Array=[]
	var folk:=Folk.new()
	func _ready():add_child(folk)
	func all_pets()->Array:return pets
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAIL "+label)
		quit(1);assert(ok,label)
	checks+=1
func spin(n:int)->void:
	for i in n:await process_frame
func animation_player(parent:Node3D,kind:String)->AnimationPlayer:
	var ap:=AnimationPlayer.new();ap.name=kind;parent.add_child(ap);ap.root_node=NodePath("..")
	var clip:=Animation.new();clip.length=4.;clip.loop_mode=Animation.LOOP_LINEAR
	var t:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(t,NodePath("VisualBone"))
	clip.position_track_insert_key(t,0.,Vector3.ZERO);clip.position_track_insert_key(t,3.,Vector3(0,1,0))
	if kind=="gameplay":
		var event:=clip.add_track(Animation.TYPE_METHOD);clip.track_set_path(event,NodePath("."))
		clip.track_insert_key(event,.5,{"method":&"ping","args":[]})
	var lib:=AnimationLibrary.new();lib.add_animation("motion",clip);ap.add_animation_library(&"",lib)
	if kind=="signal":
		ap.animation_finished.connect(func(_x):pass)
	ap.play("motion")
	return ap
func npc_at(main:Main,at:Vector3,tall:float,max_range:=0.)->Dictionary:
	var n:=Npc.new();n.height=tall;n.position=at;main.add_child(n);main.folk.all.append(n)
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3.ONE;shape.shape=box;n.add_child(shape)
	var model:=ModelRoot.new();model.name="Model";n.add_child(model);n.model_root=model
	var moving:=Node3D.new();moving.name="VisualBone";model.add_child(moving)
	var mi:=MeshInstance3D.new();mi.mesh=BoxMesh.new();mi.visibility_range_end=max_range;mi.visibility_range_end_margin=5. if max_range>0. else 0.;mi.position.x=12. if max_range>0. else 0.;moving.add_child(mi)
	var skeleton:=Skeleton3D.new();skeleton.add_bone("root");model.add_child(skeleton)
	var mod:=SkeletonModifier3D.new();skeleton.add_child(mod)
	var disabled:=SkeletonModifier3D.new();disabled.active=false;skeleton.add_child(disabled)
	var good:=animation_player(model,"visual");var event:=animation_player(model,"gameplay");var signal_player:=animation_player(model,"signal")
	var inactive:=animation_player(model,"inactive");inactive.active=false
	return {"npc":n,"model":model,"visual":good,"event":event,"signal":signal_player,"inactive":inactive,"modifier":mod,"disabled":disabled,"shape":shape}
func seat(main:Main,at:Vector3)->Seat:
	var pet:=Node3D.new();pet.position=at;main.add_child(pet);main.pets.append(pet)
	var c:=Camera3D.new();c.position=at;main.add_child(c)
	var s:=Seat.new();s.pet=pet;s.cam=c;main.players.append(s)
	return s
func run()->void:
	var main:=Main.new();root.add_child(main)
	var primary:=seat(main,Vector3.ZERO)
	var regular:=npc_at(main,Vector3(300,0,0),1.)
	var giant:=npc_at(main,Vector3(300,0,25),3.,400.)
	var rest:=REST.new()
	await spin(8)
	check(regular.visual.active and regular.modifier.active,"baseline visible rig active")
	var before:float=regular.visual.current_animation_position
	rest.tick(main,.016,true)
	check(not regular.npc.is_physics_processing(),"existing far AI rest")
	check(not regular.visual.active and not regular.modifier.active,"actual visual playback + modifier suspended")
	check(regular.event.active and regular.signal.active,"method events and connected animation signal never suspended")
	check(not regular.inactive.active and not regular.disabled.active,"already-inactive states retained")
	check(regular.shape.disabled==false and regular.npc.collision_layer==1 and regular.npc.visible,"actual body collision and visibility untouched")
	check(giant.visual.active,"custom long range keeps visible giant animation")
	await spin(40)
	check(absf(regular.visual.current_animation_position-before)<.0001,"native AnimationPlayer time really stopped")
	check(regular.model.cues>0,"native gameplay method track kept executing")
	# Move within visual wake margin but still beyond physical NPC wake.
	primary.pet.position=Vector3(128,0,0);primary.cam.position=primary.pet.position
	rest.tick(main,.016)
	check(regular.visual.active and regular.modifier.active,"teleport wake off-screen before actual drawing")
	check(not regular.npc.is_physics_processing(),"visual wake doesn't alter existing AI rest")
	await spin(4)
	check(regular.visual.current_animation_position>before+.001,"native playback resumes")
	# Hysteresis avoids toggling near the draw boundary.
	primary.pet.position=Vector3(116,0,0);primary.cam.position=primary.pet.position
	rest.tick(main,.016,true);check(regular.visual.active,"between rest/wake thresholds retains state")
	primary.pet.position=Vector3.ZERO;primary.cam.position=Vector3.ZERO
	rest.tick(main,.016,true);check(not regular.visual.active,"return far rest")
	var secondary:=seat(main,Vector3(293,0,0))
	rest.tick(main,.016)
	check(regular.visual.active and regular.npc.is_physics_processing(),"second seat immediately wakes nearby body and rig")
	secondary.pet.position=Vector3.ZERO
	rest.tick(main,.016,true);check(regular.visual.active,"second camera independently protects visual work")
	secondary.cam.position=Vector3.ZERO
	rest.tick(main,.016,true);check(not regular.visual.active,"every pet/camera far before suspension")
	# An opening cinematic uses a newly active camera in a seat's viewport,
	# without moving its usual controller or pet.
	var vp:=SubViewport.new();vp.world_3d=main.get_world_3d();main.add_child(vp)
	var cinema:=Camera3D.new();vp.add_child(cinema);cinema.global_position=Vector3(296,0,0);cinema.make_current()
	secondary.vp=vp
	rest.tick(main,.016)
	check(regular.visual.active and regular.npc.is_physics_processing(),"actual independently leased cinematic camera protects actor")
	cinema.global_position=Vector3.ZERO
	rest.tick(main,.016,true)
	check(not regular.visual.active,"actual viewport camera also far before suspending")
	regular.npc.extra["talking_to"]=true
	rest.tick(main,.016,true)
	check(regular.visual.active,"assigned conversation presentation remains awake despite distance")
	regular.npc.extra.erase("talking_to")
	rest.tick(main,.016,true)
	check(not regular.visual.active,"idle no-conversation rig can resume visual rest")
	giant.npc.position=Vector3(490,0,25)
	rest.tick(main,.016,true)
	check(not giant.visual.active,"giant suspends only beyond actual range+fade+offset+buffer")
	# A very tall visible routine actor must never fast-forward/teleport
	# while still inside its own actual draw radius (not generic 135m).
	var floor:=StaticBody3D.new();floor.position=Vector3(205,-.25,10);main.add_child(floor)
	var fp:=CollisionShape3D.new();var fb:=BoxShape3D.new();fb.size=Vector3(60,.5,40);fp.shape=fb;floor.add_child(fp)
	var tall:=npc_at(main,Vector3(205,0,10),4.)
	tall.npc.routine=[[Vector3(211,0,10),"sit",2.]]
	tall.npc.extra["at_stop"]=true;tall.npc.extra["stop_until"]=0.
	rest.tick(main,.016,true)
	var original:Vector3=tall.npc.global_position
	await spin(2)
	rest.tick(main,.4,true)
	check(tall.npc.global_position.is_equal_approx(original) and tall.npc.is_physics_processing(),"visible tall routine walks instead of teleporting")
	# Source mutation can introduce a new event; cache invalidation resumes
	# all existing visual reservations, then reclassification skips that player.
	var clip:Animation=regular.visual.get_animation("motion")
	var event_id:=clip.add_track(Animation.TYPE_METHOD);clip.track_set_path(event_id,NodePath("."))
	clip.track_insert_key(event_id,.7,{"method":&"ping","args":[]})
	check(regular.visual.active and giant.visual.active,"source animation mutation immediately releases stale visual cache")
	rest.tick(main,.016,true);check(regular.visual.active and not giant.visual.active,"mutated event track cannot be suspended")
	giant.npc.puppet=true
	rest.tick(main,.016,true);check(giant.visual.active and giant.npc.is_physics_processing(),"network puppet never visually/physically paused by new logic")
	giant.npc.puppet=false;rest.tick(main,.016,true)
	check(not giant.visual.active,"local rig may rest again")
	rest.on=false
	check(regular.visual.active and giant.visual.active and giant.npc.is_physics_processing(),"explicit disable restores previous enabled states and physics")
	check(not regular.inactive.active and not regular.disabled.active,"explicit disable does not activate pre-disabled nodes")
	print("FAR VISUAL NATIVE QA ",checks,"/",checks," actual player animation clock, method event, modifiers, collision, split seats/cameras, long range, source changes")
	quit()
