extends SceneTree
## Real opening stone actor/terrain owner, actual physics landing and residue.
## Isolated sloped support fixture, not a full chapter progression test.
class Level:
	var high:Node3D
	var campfires:Array=[]
class MainFixture extends Node3D:
	var level:=Level.new()
	var state:=1
	var guest:=false
	var net=null
	var players:Array=[]
	func is_playing()->bool:return true
	func menu_for(_slot):return null
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String)->void:
	if ok:passed+=1
	else:failed+=1
	print("PASS " if ok else "FAIL ",msg)
func wait_for(c:Callable,n:int)->bool:
	for i in n:
		await physics_frame
		if c.call():return true
	return false
func run()->void:
	var main:=MainFixture.new();root.add_child(main)
	var high:=Node3D.new();main.add_child(high);main.level.high=high
	var ground:=StaticBody3D.new();ground.name="Ground";high.add_child(ground)
	ground.rotation.z=.22
	var floor_shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(24.,1.,24.)
	floor_shape.shape=box;floor_shape.position.y=-.5;ground.add_child(floor_shape)
	var director=load("res://scripts/opening_story_ambush.gd").new().configure(main)
	main.add_child(director);director.current_ground=ground;director.set_physics_process(false)
	var opening_id:="opening_lowland_approach"
	var enemy_script=load("res://scripts/snow_enemy.gd")
	var eye=enemy_script.new().build(director,opening_id,Vector3(-1.,1.45,0.),false,1,true)
	var commander=enemy_script.new().build(director,opening_id,Vector3(1.8,.40,0.),true,1,true)
	for actor in [eye,commander]:
		director.add_child(actor,true)
		actor.set_physics_process(false)
		actor.emerge_left=0.;actor.mesh_root.position=Vector3.ZERO;actor.collision_layer=1
		actor._play("idle")
	director.zones[opening_id].pack=[eye,commander]
	await physics_frame
	var source:=Node3D.new();main.add_child(source)
	var starts:Array=[]
	for actor in [eye,commander]:
		check(actor.opening_stone_emergence,"actual opening stone variant")
		for epoch in range(1,actor.maximum_life+1):check(actor.take_ram(source,Vector3.RIGHT,epoch),"actual unique enemy damage accepted")
		check(actor.life==0 and actor.defeat_splat_at==Vector3.INF,"authored defeat fall before its floor splat")
		starts.append(actor.global_position)
		actor.retire_after_defeat=true
		actor.set_physics_process(true)
	check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").size()==2,180),"both stone-emerging ordinary enemies splat after touching actual sloped floor")
	var effects:=get_nodes_in_group("snow_defeat_splat")
	for effect in effects:
		var hit:Dictionary=director._ground(effect.global_position,1.,false)
		check(not hit.is_empty() and effect.global_position.distance_to(hit.position)<.04 and effect.ground_normal.dot(hit.normal)>.99,"defeat snow sits on exact approved ground normal, not midair")
		check(effect.find_children("*","CollisionShape3D",true,false).is_empty() and effect.cake.mesh.get_aabb().size.x>1.,"wide irregular physical snow residue has no colliders")
	var eye_ref:WeakRef=weakref(eye);var commander_ref:WeakRef=weakref(commander)
	check(await wait_for(func():return eye_ref.get_ref()==null and commander_ref.get_ref()==null,100),"defeated rig unloads normally")
	check(get_nodes_in_group("snow_defeat_splat").size()==2,"independent visible residue survives both rigs retiring")
	check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").is_empty(),420),"bounded residue and particles clean up on time")
	# A real kill before the rest of the pack retreats must not be
	# silently erased. Only the surviving member buries.
	var ordinary=load("res://scripts/snow_enemy_encounters.gd").new().setup(main,31,true)
	main.add_child(ordinary);ordinary.set_physics_process(false)
	var id:="snow_east_approach"
	var dead=enemy_script.new().build(ordinary,id,Vector3(-1.,-.20,-2.),false,1)
	var fleeing=enemy_script.new().build(ordinary,id,Vector3(1.,.23,-2.),true,1)
	for actor in [dead,fleeing]:
		ordinary.add_child(actor,true);actor.set_physics_process(false)
		actor.emerge_left=0.;actor.mesh_root.position=Vector3.ZERO;actor.collision_layer=1
		actor._play("idle")
	ordinary.zones[id].pack=[dead,fleeing];ordinary.zones[id].active=true
	await physics_frame
	for epoch in range(1,dead.maximum_life+1):dead.take_ram(source,Vector3.RIGHT,epoch)
	ordinary._retreat_attempt(id)
	check(ordinary.zones[id].pack.is_empty() and not ordinary.zones[id].active and dead.retire_after_defeat and fleeing.burrow_left>0.,"mixed retreat resets ledger and keeps genuine defeat distinct from living burrow")
	dead.set_physics_process(true);fleeing.set_physics_process(true)
	check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").size()==1,180),"only already defeated member completes splat during safe-zone retreat")
	check(get_nodes_in_group("snow_defeat_splat")[0].global_position.x<0.,"retreated live enemy leaves no splat")
	check(await wait_for(func():return get_nodes_in_group("snow_defeat_splat").is_empty(),420),"mixed retreat residue cleans up")
	print("SNOW SPLAT GROUND QA ",passed,"/",passed+failed)
	main.free();quit(1 if failed else 0)
