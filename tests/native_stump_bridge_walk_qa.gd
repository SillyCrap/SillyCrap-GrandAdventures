extends SceneTree
const WOOD=preload("res://scripts/world/stump_wood.gd")
var world:Node3D
func _initialize():run.call_deferred()
func walk(kind:String,reverse:bool)->bool:
 var bridge=WOOD.land().bridges[0]
 var line=bridge.road.line
 var way:Array=[]
 for i in range(bridge.from-3,bridge.to+4):way.append(line.at[i])
 if reverse:way.reverse()
 var pet=load("res://scripts/pet.gd").new();pet.setup(kind,"p1_");world.add_child(pet);pet.controlled=true
 var start:Vector2=way[0]
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(start.x,0,start.y),Vector3(start.x,-80,start.y))
 var hit:=world.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():pet.queue_free();return false
 pet.global_position=hit.position+Vector3.UP*.50;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
 for i in 20:await physics_frame
 var next:=1;var best:=INF;var stuck:=0
 for i in 60*30:
  var q:=Vector2(pet.global_position.x,pet.global_position.z);var goal:Vector2=way[next];var dist:=q.distance_to(goal)
  if dist<.55:
   next+=1;best=INF;stuck=0
   if next>=way.size():break
   continue
  if dist<best-.05:best=dist;stuck=0
  else:stuck+=1
  var dir:Vector2=(goal-q).normalized();pet.forced={"move":Vector3(dir.x,0,dir.y),"jump":false}
  if stuck>=80 or pet.death_active or pet.global_position.y<-34.0:
   print("LANDING BLOCK ",kind," reverse=",reverse," at=",pet.global_position," stuck=",stuck)
   for j in pet.get_slide_collision_count():
    var c=pet.get_slide_collision(j);print("CONTACT ",c.get_position()," ",c.get_normal()," ",c.get_collider().get_path()," shape=",c.get_collider_shape_index())
   break
  await physics_frame
 var ok:=next>=way.size()
 print("LANDING ",kind," reverse=",reverse," no_jump=",ok," stops=",next," at=",pet.global_position)
 pet.queue_free();await process_frame
 return ok
func run():
 var mobile:="--mobile-profile" in OS.get_cmdline_user_args()
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile;fine.handheld=1 if mobile else 0
 load("res://scripts/mats.gd").set_handheld_materials(mobile)
 world=WOOD.land().build();root.add_child(world);load("res://scripts/after_build.gd").run()
 for i in 8:await physics_frame
 var passed:=0
 for kind in ["stiffles","larry"]:
  for reverse in [false,true]:
   if await walk(kind,reverse):passed+=1
 print("BRIDGE LANDING RESULT ",passed,"/4")
 world.queue_free();await process_frame;quit(0 if passed==4 else 1)