extends SceneTree
const REST:=preload("res://scripts/far_rest.gd")
class ModelRoot extends Node3D:
	var cues:=0
	func ping()->void:cues+=1
class FixtureNpc extends CharacterBody3D:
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
class FixtureFolk extends Node:
	var all:Array=[]
class FixtureSeat extends RefCounted:
	var pet:Node3D
	var cam:Camera3D
	var vp:SubViewport
class FixtureMain extends Node3D:
	var players:Array=[]
	var pets:Array=[]
	var folk:=FixtureFolk.new()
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
func npc_at(main:FixtureMain,at:Vector3,tall:float,max_range:=0.)->Dictionary:
	var n:=FixtureNpc.new();n.height=tall;n.position=at;main.add_child(n);main.folk.all.append(n)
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
func seat(main:FixtureMain,at:Vector3)->FixtureSeat:
	var pet:=Node3D.new();pet.position=at;main.add_child(pet);main.pets.append(pet)
	var c:=Camera3D.new();c.position=at;main.add_child(c)
	var s:=FixtureSeat.new();s.pet=pet;s.cam=c;main.players.append(s)
	return s
func run()->void:
	var main:=FixtureMain.new();root.add_child(main)
	var primary:=seat(main,Vector3.ZERO);primary.cam.make_current()
	var behind:=npc_at(main,Vector3(0,0,112),1.)
	var front:=npc_at(main,Vector3(0,0,-112),1.)
	var nearby:=npc_at(main,Vector3(0,0,45),1.)
	var story:=npc_at(main,Vector3(5,0,115),1.)
	story.npc.extra["opening_story_target"]=true
	var rest:=REST.new();rest.gather(main)
	await spin(4)
	rest.tick(main,.016,true)
	check(rest.offscreen_resting_actors()==1,"one distant offscreen idle actor sleeping")
	check(not behind.visual.active and not behind.modifier.active,"native imported-style animation and cosmetic modifier stop")
	check(behind.event.active and behind.signal.active,"gameplay method and connected signal never suspended")
	check(behind.npc.visible and not behind.shape.disabled,"visibility and collision preserved")
	check(not behind.npc.is_physics_processing(),"only already-resting NPC is eligible")
	check(front.visual.active and nearby.visual.active and story.visual.active,"visible, nearby, story actors retain presentation")
	var before:float=behind.visual.current_animation_position
	await spin(6)
	check(absf(behind.visual.current_animation_position-before)<.0001,"actual offscreen animation time stopped")
	primary.cam.rotation.y=PI
	rest.tick(main,.016)
	check(behind.visual.active and behind.modifier.active,"camera rotation alone wakes instantly even before next slow distance scan")
	rest.tick(main,.016,true)
	check(not front.visual.active,"opposite now-offscreen actor can sleep")
	var vp:=SubViewport.new();vp.size=Vector2i(800,600);vp.world_3d=main.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;main.add_child(vp)
	var second:=Camera3D.new();vp.add_child(second);second.make_current()
	rest.tick(main,.016)
	check(front.visual.active and behind.visual.active,"second view wakes actor independently")
	rest.tick(main,.016,true)
	check(rest.offscreen_resting_actors()==0,"both visible in union of active viewports")
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	rest.tick(main,.016,true)
	check(not front.visual.active,"disabled viewport does not prevent local offscreen rest")
	rest.on=false
	check(front.visual.active and behind.visual.active and rest.offscreen_resting_actors()==0,"disabling budget restores original visual processing")
	main.queue_free();await process_frame
	print("OFFSCREEN ACTOR NATIVE QA ",checks,"/",checks)
	quit()
