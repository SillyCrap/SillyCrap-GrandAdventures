extends SceneTree
## Real engine SkeletonModifier3D scheduling, not a direct callback fixture.
var samples := 0
var max_grip := 0.0
var max_rigid := 0.0
var driver: SkeletonModifier3D
var sk: Skeleton3D
var bone := -1
var rest_inv: Transform3D
var pipe: MeshInstance3D
var points := PackedVector3Array()
func _initialize():run.call_deferred()
func measure():
 sk.force_update_all_bone_transforms()
 var tf:=sk.get_bone_global_pose(bone)
 var current_grip:Vector3=driver._point(sk,driver._grip)
 var local:=tf.affine_inverse()*current_grip
 var near:=Geometry3D.get_closest_point_to_segment(local,rest_inv*Vector3(.1395,.6171,.1686),rest_inv*Vector3(.342,.526,.175))
 max_grip=maxf(max_grip,near.distance_to(local))
 var arrays:Array=pipe.mesh.surface_get_arrays(0)
 var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var skin_to_local:=tf.affine_inverse()*sk.get_bone_global_pose(bone)*pipe.skin.get_bind_pose(joints[0])
 for i in verts.size():max_rigid=maxf(max_rigid,(skin_to_local*verts[i]).distance_to(points[i]))
 samples+=1
func run():
 var arg=OS.get_cmdline_user_args();var d=GLTFDocument.new();var state=GLTFState.new();assert(d.append_from_file(arg[0],state)==OK)
 var model=d.generate_scene(state);root.add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0];var anim=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 pipe=model.find_child("JaWu_Pipe",true,false)
 driver=preload("res://scripts/visual/jawu_pipe_contact.gd").attach(model,anim);assert(driver!=null and driver.active)
 bone=sk.find_bone("pipe.prop");rest_inv=sk.get_bone_global_rest(bone).affine_inverse()
 var a:Array=pipe.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 for p in v:points.append(rest_inv*p)
 driver.modification_processed.connect(measure)
 for clip in ["idle","walk","act","fidget","idle","run","idle"]:
  anim.play(clip,.25)
  await create_timer(.35).timeout
 print("Automatic engine callback samples ",samples," max actual grip ",max_grip," local rigid drift ",max_rigid)
 assert(samples>40 and driver.fit_count>=samples and max_grip<.013 and max_rigid<.000001)
 model.free();quit()
