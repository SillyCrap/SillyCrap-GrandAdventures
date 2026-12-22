extends SceneTree
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->bool:
 if not ok:printerr("WATCH KEEPER FAIL ",what);quit(2)
 return ok
func run()->void:
 var main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main
 while not main.is_processing() or main.pause==null:await process_frame
 main.start(1,0)
 for i in 20:await physics_frame
 var scope=main.level.find_child("HoneyHorizonScope",true,false)
 var crew=main.folk.get_node_or_null("WatchTerraceKeeper")
 if not check(is_instance_valid(scope) and is_instance_valid(crew),"actual integrated scope and keeper"):return
 var npc=crew.worker
 if not check(npc.anim!=null and not main.folk.by_name.has("Inspector Waddles") and npc.collision_layer==0 and not crew.awake,"local native rig, roster isolation and distant sleep"):return
 var space:=root.world_3d.direct_space_state
 for s in scope.worker_stops:
  var at:Vector3=s[0]
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*.6,1,[npc.get_rid()]))
  if not check(not hit.is_empty() and absf(hit.position.y-at.y)<.08,"actual worker deck support "+str(at)):return
 var p=main.player(1).pet
 p.frozen=true;p.global_position=Vector3(-27.,193.0,-936.7);p.velocity=Vector3.ZERO
 var old_yaw:float=scope.pivot.rotation.y
 var skeleton:Skeleton3D=npc.find_children("*","Skeleton3D",true,false)[0]
 var previous:PackedVector3Array=[]
 var rotations:Array[Quaternion]=[]
 for i in skeleton.get_bone_count():
  previous.append(skeleton.get_bone_pose_position(i));rotations.append(skeleton.get_bone_pose_rotation(i))
 var motion:=0;var translations:=0;var last:Vector3=npc.global_position
 var rotation_motion:=0.;var prior_yaw:float=scope.pivot.rotation.y
 for i in 650:
  await physics_frame
  if i%10==0:
   for j in skeleton.get_bone_count():
    if previous[j].distance_to(skeleton.get_bone_pose_position(j))>.00005 or rotations[j].angle_to(skeleton.get_bone_pose_rotation(j))>.001:motion+=1
    rotations[j]=skeleton.get_bone_pose_rotation(j)
    previous[j]=skeleton.get_bone_pose_position(j)
   if last.distance_to(npc.global_position)>.025:translations+=1
   last=npc.global_position
   rotation_motion+=absf(prior_yaw-scope.pivot.rotation.y);prior_yaw=scope.pivot.rotation.y
 if not check(crew.awake and npc.visible and motion>10 and translations>5 and rotation_motion>.04 and npc.is_on_floor(),"native rig animation, routine walking, scanning optics"):return
 print("WATCH KEEPER PASS ",motion," bone-pose samples, ",translations," movement samples, ",rotation_motion," radians scanning")
 p.global_position=Vector3(0,3,0)
 for i in 70:await physics_frame
 if not check(not crew.awake and not npc.visible and not scope.is_processing(),"keeper and optics sleep away from players"):return
 print("WATCH distant sleep passed")
 main.queue_free();await process_frame;quit()
