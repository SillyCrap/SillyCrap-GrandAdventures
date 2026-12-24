extends SceneTree
const P="res://assets/models/folk/snow_enemies/general_pom_kai/"
var total:=0;var failures:=0
func check(ok:bool, label:String)->void:
 total+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize():call_deferred("run")
func run():
 var node=load(P+"general_pom_kai.gltf").instantiate();root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var meshes=node.find_children("*","MeshInstance3D",true,false)
 check(meshes.size()==2 and sk.get_bone_count()==67,"exact original 67 joint skeleton plus separate independent lids")
 var body=meshes[0] as MeshInstance3D;var lid=meshes[1] as MeshInstance3D
 check(body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3==179809 and body.mesh.get_blend_shape_count()==0,"source body triangles and eye unaffected by lid morph")
 check(lid.mesh.get_blend_shape_count()==4 and lid.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3==3360,"four independent source-fit eyelid sweep states")
 check((body.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture.get_width()==2048,"original 2K art preserved")
 var arm=[sk.find_bone("upper_arm.L"),sk.find_bone("forearm.L"),sk.find_bone("hand.L"),sk.find_bone("claw_point.L"),sk.find_bone("claw_middle.L")]
 var times={"idle":-1.,"walk":-1.,"run":-1.,"attack":.82,"hit":.12,"defeated":.70,"emerge":1.24}
 for clip in times:
  var an=ap.get_animation(clip)
  check(an!=null,"native "+clip+" exists")
  ap.play(clip);ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms()
  var initial:Array[Quaternion]=[]
  for b in arm:initial.append(sk.get_bone_pose_rotation(b))
  var movement:=0.
  for i in range(1,21):
   ap.seek(an.length*float(i)/20,true);sk.force_update_all_bone_transforms()
   for k in arm.size():movement=maxf(movement,initial[k].angle_to(sk.get_bone_pose_rotation(arm[k])))
  check(movement>.06,clip+" actual articulated free shoulder/elbow/wrist/claw motion "+str(movement))
  if times[clip]>=0:
   ap.seek(times[clip],true)
   check(lid.get_blend_shape_value(3)>.6,clip+" actual fully closing eyelid "+str(lid.get_blend_shape_value(3)))
   if clip!="defeated":
    ap.seek(an.length,true)
    check(lid.get_blend_shape_value(3)<.05,clip+" lid reopens")
  else:
   var forced:=false
   for ti in an.get_track_count():
    if an.track_get_type(ti)==Animation.TYPE_BLEND_SHAPE:forced=true
   check(not forced,clip+" no forced per-loop blink")
 ap.play("blink");ap.seek(.12,true);ap.pause();check(lid.get_blend_shape_value(3)>.95,"standalone native blink closes")
 ap.seek(.24,true);check(lid.get_blend_shape_value(3)<.05,"standalone native blink reopens")
 print("General expressive native ",total-failures,"/",total)
 quit(1 if failures else 0)
