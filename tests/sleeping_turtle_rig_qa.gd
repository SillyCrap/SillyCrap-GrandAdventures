extends SceneTree
func _initialize()->void:run.call_deferred()
var checks:=0
func need(ok:bool,label:String)->bool:
 if ok:checks+=1;print("TURTLE_RIG_PASS ",label);return true
 printerr("TURTLE_RIG_FAIL ",label);quit(1);return false
func run()->void:
 # Scoped production chamber fixture avoids loading unrelated mountain regions.
 var valley=load("res://scripts/valley.gd").new()
 root.add_child(valley);current_scene=valley
 valley._cavern()
 var turtle:Node3D=valley.turtle
 var s:Skeleton3D=turtle.find_children("*","Skeleton3D",true,false)[0]
 if not need(s.get_bone_count()==17 and s.find_bone("Shell")>=0,"actual cave turtle loads 17-joint skin"):return
 var motion:=s.get_node_or_null("SleepingTurtleMotion")
 if not need(motion!=null,"actual visual helper attached breathing modifier"):return
 var mi:MeshInstance3D=turtle.find_children("*","MeshInstance3D",true,false).filter(func(n):return n.skin!=null)[0]
 var arrays:=mi.mesh.surface_get_arrays(0);var vert:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var central:=0;var safe:=true;var stride:=joints.size()/vert.size()
 for i in vert.size():
  var v:=vert[i]
  if absf(v.x)<.30 and v.z<.45 and v.z>-.65:
   central+=1
   for k in stride:
    if weights[i*stride+k]>.001 and mi.skin.get_bind_name(joints[i*stride+k])!="Shell":
     safe=false
 if not need(central>1000 and safe,"all measured central shell vertices remain 100% rigid shell weighted"):return
 var platform:=valley.find_child("TurtleStandingSurface",true,false) as StaticBody3D
 if not need(platform!=null and platform.get_child(0).shape is CylinderShape3D,"existing independent standing collider remains"):return
 var before:=platform.global_transform
 var shape:CollisionShape3D=platform.get_child(0)
 var floor_y:float=shape.global_position.y+shape.shape.height*.5
 var heroes := []
 for kind in ["stiffles","larry"]:
  var pet=load("res://scripts/pet.gd").new()
  pet.setup(kind,"p1_");root.add_child(pet)
  pet.set_process(false);pet.set_physics_process(false)
  pet.global_position=Vector3(platform.global_position.x+(-1.2 if kind=="stiffles" else 1.2),floor_y+.2,platform.global_position.z)
  heroes.append(pet)
 for i in 15:
  await physics_frame
  for pet in heroes:
   pet.velocity=Vector3.DOWN*2.5
   pet.move_and_slide()
 if not need(heroes[0].is_on_floor() and heroes[1].is_on_floor(),"both actual Pet heroes stand on production turtle court"):return
 var head:=s.find_bone("Head");var leg:=s.find_bone("Fore_LLower")
 motion._process_modification_with_delta(1.3)
 s.force_update_all_bone_transforms()
 if not need(s.get_bone_pose_rotation(head).angle_to(Quaternion.IDENTITY)>.005 and s.get_bone_pose_rotation(leg).angle_to(Quaternion.IDENTITY)>.005,"live head and limb bones move independently"):return
 if not need(s.get_bone_pose_rotation(s.find_bone("Shell")).angle_to(Quaternion.IDENTITY)<.0001 and platform.global_transform.is_equal_approx(before),"shell and standing collider untouched by added joints"):return
 print("TURTLE_ARTICULATION_QA_PASS ",checks);quit(0)
