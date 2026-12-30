extends "res://tests/weaver_native_guard_scope.gd"
## Actual native Weaver shared chamber and two bodies, exact authored
## interior transform, ordinary native supported movement/actions. Compact
## gameplay skill scope only; no actual LAN connection or campaign wallet.
const SHARED_DRIVER:=preload("res://tests/weaver_lan_guard_driver.gd")
const BRIDGE_ROUTE:=preload("res://tests/weaver_native_bridge_route.gd")
var larry:CharacterBody3D
func guard(key:String,index:int)->bool:
 return await SHARED_DRIVER.run(room,p,enc,index,func():return enc.active and room.shared_member_valid(key,1,p,1))
func walk_body(hero:CharacterBody3D,points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false
  for f:int in 320:
   await physics_frame
   var delta:Vector3=(dst-hero.global_position).slide(Vector3.UP)
   if delta.length()<tol and hero.is_on_floor() and absf(room.to_local(hero.global_position).y-local.y)<.48:reached=true;break
   hero.forced={"move":delta.normalized()*(clampf(delta.length()*.62,.16,.48) if hero==larry else clampf(delta.length()*.65,.22,.78))}
   if room.to_local(hero.global_position).y<-.45 or hero.death_active:break
  if not reached:
   print("WEAVER exact BLOCK ",room.to_local(hero.global_position)," target=",local," collider_box=",hero.col.shape.size," velocity=",hero.velocity)
   for k:int in hero.get_slide_collision_count():
    var c:=hero.get_slide_collision(k); var collider=c.get_collider(); var owner=collider.shape_find_owner(c.get_collider_shape_index()); var sh=collider.shape_owner_get_shape(owner,0)
    print("WEAVER exact CONTACT ",collider.get_path()," global=",room.to_local(collider.global_position)," point=",room.to_local(c.get_position())," normal=",c.get_normal()," shape=",sh.size if sh is BoxShape3D else sh)
   var wanted:Vector3=(dst-hero.global_position).slide(Vector3.UP).normalized()
   for dist:float in [.02,.08,.16,.35,.65]:
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=hero.col.shape;q.transform=hero.col.global_transform;q.transform.origin+=wanted*dist+Vector3.UP*.045;q.collision_mask=1;q.exclude=[hero.get_rid()]
    for overlap:Dictionary in hero.get_world_3d().direct_space_state.intersect_shape(q,16):
     var ob=overlap.collider;var own=ob.shape_find_owner(int(overlap.shape));var bs=ob.shape_owner_get_shape(own,0)
     print("WEAVER exact NATIVE OVERLAP dist=",dist," collider=",ob.get_path()," at=",room.to_local(ob.global_position)," shape=",bs.size if bs is BoxShape3D else bs)
   hero.forced={"move":Vector3.ZERO};return false
 hero.forced={"move":Vector3.ZERO};await frames(4);return true
func finish(code:int)->void:
 print("WEAVER ACTUAL TWO-BODY SCOPE RESULT ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();larry.queue_free();await frames(12);quit(code)
func run()->void:
 room=load("res://dungeons/weaver_maidens_loom.tscn").instantiate();room.transform=preload("res://scripts/dungeons/dungeon_catalog.gd").approved_site("weaver_maidens_loom").interior_world_transform;root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.1
 larry=load("res://scripts/pet.gd").new();larry.setup("larry","p2_");larry.controlled=true;root.add_child(larry);larry.global_position=room.entry_position()+Vector3(1.35,.1,0)
 p.forced={"move":Vector3.ZERO};larry.forced={"move":Vector3.ZERO};await frames(24)
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 var key:="weaver_actual_shared_skill_scope"
 check(p.is_on_floor() and larry.is_on_floor(),"actual two native Pet bodies grounded")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true) and room.add_shared_member(key,2,larry,2,true),"actual two native member identities")
 check(enc.begin_visit(key,"weaver_maidens_loom",true,room,{1:p,2:larry},cls.reviewed_arenas("weaver_maidens_loom")),"actual existing shared scaled three guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound native combat authority")
 if not check(await walk_body(larry,[Vector3(-2,0,16.3)]),"Larry actual physical first native selector reach"):await finish(1);return
 larry.forced={};Input.action_press("p2_interact");await frames(2);Input.action_release("p2_interact");await frames(3)
 if not check(room.interact(2,larry)=="strand_redirected_1","actual Larry B interacts with native first strand"):await finish(2);return
 await frames(150)
 if not check(room._amount[0]>.99 and await walk_body(larry,[Vector3(0,0,17.6)]),"actual first raised bridge and Larry clears native route"):await finish(2);return
 if not check(await walk_body(larry,[Vector3(-2,0,16.3)]+BRIDGE_ROUTE.crossing(room,0),.13),"native broad Larry first bridge"):await finish(13);return
 await finish(0)
