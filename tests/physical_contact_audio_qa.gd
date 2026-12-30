extends SceneTree
const DOOR=preload("res://scripts/buildings/swing_door.gd")
const ROCK=preload("res://scripts/props/boulder.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok: print("PASS ",label)
	else: failures+=1;push_error(label)
func count(sfx:Node,name_:String)->int:return sfx.played.count(name_)
func _run()->void:
	var parent:=Node3D.new()
	root.add_child(parent)
	var sfx:=root.get_node("Sfx")
	var door:=DOOR.hang(parent,BoxMesh.new(),Transform3D.IDENTITY,Vector2(.9,2.1))
	door.set_physics_process(false)
	var person:=CharacterBody3D.new()
	parent.add_child(person)
	person.position=Vector3(.5,0,2.)
	person.velocity=Vector3(0,0,-1.2)
	door._came(person)
	door.set_physics_process(false)
	var about:Dictionary=door._by[person]
	check(not door._meet(person,about,.016),"door proximity but no physical leaf contact")
	check(count(sfx,"contact_wood_metal")==0,"near door stays silent")
	person.position=Vector3(.5,0,.17)
	var old:int=sfx.next
	check(door._meet(person,about,.016),"genuine door body/leaf closing contact")
	check(count(sfx,"contact_wood_metal")==1,"quiet real wood/metal cue played exactly once")
	var player:AudioStreamPlayer3D=sfx.pool[old]
	check(player.playing and player.global_position.distance_to(Vector3(.5,.5,0))<.01 and player.volume_db==-12.0 and player.max_distance==16.0,"cue placed on physical leaf contact")
	door.angle=0.;door.speed=0.
	door._touch_audio_wait=0.
	door._meet(person,about,.016)
	check(count(sfx,"contact_wood_metal")==1,"continuous press cannot retrigger even after cooldown")
	person.position=Vector3(.5,0,2.)
	door._physics_process(.6)
	check(not about.touch_sound,"real separation rearms gentle contact")
	door.angle=0.;door.speed=0.;person.position=Vector3(.5,0,.17)
	door._meet(person,about,.016)
	check(count(sfx,"contact_wood_metal")==2,"new contact produces a second quiet cue")
	person.position=Vector3(.5,0,2.)
	door._physics_process(.6)
	door.angle=0.;door.speed=0.;person.position=Vector3(.5,0,.17)
	person.velocity=Vector3(0,0,-7.)
	door._meet(person,about,.016)
	check(count(sfx,"contact_wood_metal")==2 and count(sfx,"punch")>=1,"hard shove retains original punch only")
	person.queue_free()
	door.queue_free()
	await process_frame
	var floor:=StaticBody3D.new()
	parent.add_child(floor)
	floor.position.y=-.5
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(100,1,100);c.shape=shape;floor.add_child(c)
	var rock:=ROCK.new()
	parent.add_child(rock)
	seed(716)
	check(not rock.smash(false),"ordinary hit still does not shatter charge-only rock")
	check(count(sfx,"contact_rocks")==0,"no rubble cue before fracture or actual contact")
	check(rock.smash(true),"native charged fracture succeeds")
	var bodies:Array=[]
	var monitored:=0
	for node in parent.get_children():
		if node is RigidBody3D:
			bodies.append(node)
			if node.contact_monitor:monitored+=1
	check(bodies.size()==16 and monitored==3,"original sixteen physical fragments, only three one-shot monitors")
	check(count(sfx,"boom")==1,"existing boulder fracture boom retained")
	check(count(sfx,"contact_rocks")==0,"fracture itself does not fake a landing")
	await create_timer(2.6).timeout
	var hits:=count(sfx,"contact_rocks")
	check(hits>0 and hits<=3,"real rigid rubble landed: one recorded rock cue each, strict cap")
	var live_monitors:=0
	for node in bodies:
		if is_instance_valid(node) and node.contact_monitor: live_monitors+=1
	check(live_monitors<=3-hits,"played fragment monitors retired after actual contact")
	await create_timer(.65).timeout
	var remaining:=0
	for node in parent.get_children():
		if node is RigidBody3D: remaining+=1
	check(remaining==0 and count(sfx,"contact_rocks")==hits,"original short rubble cleanup and no late repeated cue")
	for voice in sfx.pool:voice.stop();voice.stream=null
	sfx.contact_streams.clear()
	parent.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("PHYSICAL_CONTACT_AUDIO_NATIVE ",checks-failures,"/",checks)
	quit(failures)
