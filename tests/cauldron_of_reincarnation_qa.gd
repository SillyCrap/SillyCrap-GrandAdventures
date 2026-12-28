extends SceneTree
const DUNGEON=preload("res://dungeons/cauldron_of_reincarnation.tscn")
var d:Node3D
var actor:CharacterBody3D
var checks:int=0
var failures:int=0
var receipts:Array=[]
class Walker extends CharacterBody3D:
	var last_interact_t:float=0.0
	var move:=Vector3.ZERO
	func _physics_process(delta:float)->void:
		velocity.x=move.x*5.0;velocity.z=move.z*5.0
		velocity.y=-0.1 if is_on_floor() else velocity.y-15*delta
		move_and_slide()
func check(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;printerr("FAIL ",label)
	else:print("PASS ",label)
func settle(frames:int=8)->void:
	for i:int in range(frames):await physics_frame
func walk(p:Vector3)->bool:
	for i:int in range(300):
		var diff:=p-actor.position;diff.y=0
		if diff.length()<0.2:
			actor.move=Vector3.ZERO;await settle();return actor.is_on_floor() and not d.needs_recovery(actor)
		actor.move=diff.normalized()
		await physics_frame
		if d.needs_recovery(actor):break
	actor.move=Vector3.ZERO;return false
func interact(seat:int=1,fresh:bool=true)->String:
	if fresh:actor.last_interact_t+=1.0
	return d.interact(seat,actor)
func _initialize()->void:call_deferred("run")
func run()->void:
	d=DUNGEON.instantiate();root.add_child(d)
	d.dungeon_finished.connect(func(seat:int,receipt:String):receipts.append([seat,receipt]))
	actor=Walker.new();actor.collision_layer=2;actor.collision_mask=1
	var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=0.32;shape.height=1.2;c.shape=shape;c.position.y=0.6;actor.add_child(c);root.add_child(actor);actor.position=d.entry_position()
	await settle(20)
	var dressing_clear:=true
	var gameplay_bounds:=AABB(Vector3(-14.0,-0.2,-1.0),Vector3(28.0,8.0,31.0))
	for decor:Node3D in d._rock_dressing:
		for mesh:MeshInstance3D in decor.find_children("*","MeshInstance3D",true,false):
			if gameplay_bounds.intersects(mesh.global_transform*mesh.get_aabb()):dressing_clear=false
	check(dressing_clear,"real textured rock mesh bounds clear all playable annulus, entry camera runway and bell routes")
	var cave_clear:=true
	for decor:MeshInstance3D in d._borrowed_rocks:
		if gameplay_bounds.intersects(decor.global_transform*decor.get_aabb()):cave_clear=false
	check(cave_clear and d._borrowed_rocks.size()==21,"native authored cave and overhang donor bounds do not invade physical player/camera route")
	var min_radius:float=INF
	var shell:=d.get_node("ContinuousRockBank") as MeshInstance3D
	var verts:PackedVector3Array=shell.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v:Vector3 in verts:min_radius=minf(min_radius,Vector2(v.x,v.z-14.).length())
	check(min_radius>17.2,"continuous actual cave skirt outside basin/playable floor radius")
	var bridge_floor:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.9,3,13),Vector3(6.9,-3,13),1))
	var gap_floor:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.9,3,16),Vector3(6.9,-3,16),1))
	check(not bridge_floor.is_empty() and absf(bridge_floor.position.y)<0.08,"authentic stone bridge has physical dry crossing support")
	check(not gap_floor.is_empty() and gap_floor.position.y< -1.8,"actual surrounding lava-basin gap remains open outside bridge")
	check(actor.is_on_floor(),"entry supported by native collision");check(d.begin(1),"seat 1 owns visit");check(not d.begin(2),"no second seat takeover")
	var locked:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1,21),Vector3(0,1,25),1))
	check(locked.get("collider")==d._gate,"locked physical gate intercepts native ray")
	check(d.fall_recovery_position(1,actor)==null,"grounded player not recovered")
	check(interact()=="","cannot ring from entry")
	check(d._tones[1].pitch_scale<d._tones[2].pitch_scale and d._tones[2].pitch_scale<d._tones[0].pitch_scale and d._tones[0].stream!=null,"authentic bell audio configured at three differentiated pitches")
	check(await walk(Vector3(0,0,6)),"walk to medium bell")
	check(interact(2)=="","other seat cannot ring")
	check(interact()=="bell_rung" and d._step==0,"wrong first note stays locked")
	check(interact(1,false)=="","duplicate input refused")
	# Walk around cauldron's solid body via the east annulus/bridge.
	check(await walk(Vector3(4.8,0,11.2)),"entry to eastern cauldron annulus")
	check(await walk(Vector3(4.9,0,13.0)),"annulus to eastern bridge")
	check(await walk(Vector3(9.8,0,13.0)),"east bridge physical traverse")
	check(interact()=="bell_rung" and d._step==1 and d._channels[0].visible,"large low bell starts gold sluice")
	check(await walk(Vector3(4.9,0,13.0)),"return across bridge")
	check(await walk(Vector3(4.8,0,11.2)),"clear cauldron")
	check(await walk(Vector3(0,0,6.5)),"return medium")
	check(interact()=="bell_rung" and d._step==2,"middle note opens second channel")
	check(interact()=="bell_rung" and d._step==0 and not d._channels[0].visible and not d._channels[1].visible,"wrong repeated middle note resets channels")
	check(await walk(Vector3(4.8,0,11.2)) and await walk(Vector3(4.9,0,13.0)) and await walk(Vector3(9.8,0,13.0)),"revisit low bell after mistake")
	check(interact()=="bell_rung" and d._step==1,"retry low note")
	check(await walk(Vector3(4.9,0,13.0)) and await walk(Vector3(4.8,0,11.2)) and await walk(Vector3(0,0,6.5)),"retry middle physical route")
	check(interact()=="bell_rung" and d._step==2,"retry middle note")
	check(await walk(Vector3(-4.8,0,11.2)),"west annulus path")
	check(await walk(Vector3(-4.9,0,13.0)),"west bridge approach")
	check(await walk(Vector3(-9.8,0,13.0)),"west bridge physical traverse")
	check(interact()=="bell_rung" and d._opened and d._step==3,"small high bell completes sequence")
	await settle(100)
	check(d._gate.position.y>4.0,"physical gate raised")
	check(await walk(Vector3(-4.9,0,13.0)),"return west bridge")
	check(await walk(Vector3(-4.9,0,16.6)),"walk west behind cauldron")
	check(await walk(Vector3(-1.7,0,19.8)),"turn toward rear gate")
	check(await walk(Vector3(0,0,25.4)),"physically walk under opened gate")
	check(interact()==d.RECEIPT,"collect physical preview bell")
	check(receipts.size()==1 and receipts[0]==[1,d.RECEIPT],"owner-only preview receipt")
	check(interact()=="","receipt not duplicated")
	check(await walk(Vector3(0,0,20.0)),"return from rear platform")
	check(await walk(Vector3(-4.9,0,16.6)),"return around solid cauldron")
	check(await walk(Vector3(-4.9,0,11.2)),"clear vessel")
	check(await walk(Vector3(0,0,6.5)) and await walk(d.exit_position()),"physical retreat to entry/exit")
	check(not d.end(2),"wrong seat cannot end visit")
	check(d.end(1) and is_equal_approx(d._gate.position.y,1.8) and d._tool.visible and d._step==0,"owner departure resets physical puzzle")
	check(d.begin(2),"next seat may begin independent visit")
	actor.position=Vector3(13,-1.5,12);await settle(3)
	check(d.fall_recovery_position(1,actor)==null,"wrong seat cannot recover")
	var recovered=d.fall_recovery_position(2,actor)
	check(recovered is Vector3 and recovered.distance_to(d.entry_position())<0.08,"owner basin fall returns to safe entry")
	actor.position=recovered;actor.velocity=Vector3.ZERO;await settle(20)
	check(actor.is_on_floor() and not d.needs_recovery(actor),"actual native floor under recovered actor")
	check(receipts.size()==1,"fall and second visit grant no receipt")
	print("CAULDRON QA ",checks-failures,"/",checks)
	d.queue_free();actor.queue_free();await settle(4)
	quit(1 if failures else 0)
