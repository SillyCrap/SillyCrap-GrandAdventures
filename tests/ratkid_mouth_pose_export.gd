extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(args[0],s)!=OK:quit(1);return
 var n=d.generate_scene(s);root.add_child(n)
 var sk=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var m=n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var ap=n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var records={}
 for clip in ap.get_animation_list():
  for k in 17:
   ap.play(clip);ap.seek(ap.get_animation(clip).length*k/16.,true);ap.advance(0);sk.force_update_all_bone_transforms()
   records["%s-%s"%[clip,k]]=capture(sk,m)
 ap.stop();sk.reset_bone_poses();sk.force_update_all_bone_transforms()
 for k in 9:
  sk.reset_bone_poses()
  var bi=sk.find_bone("jaw")
  sk.set_bone_pose_rotation(bi,sk.get_bone_rest(bi).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,.3*k/8.))
  sk.force_update_all_bone_transforms()
  records["jaw-speech-range-%s"%k]=capture(sk,m)
 var f=FileAccess.open(args[1],FileAccess.WRITE);f.store_string(JSON.stringify(records));f.close()
 print("native exact ",records.size()," pose matrices")
 quit()
func capture(sk:Skeleton3D,m:MeshInstance3D)->Dictionary:
 var result={}
 for j in m.skin.get_bind_count():
  var nm=m.skin.get_bind_name(j);var k=sk.find_bone(nm) if nm!=&"" else m.skin.get_bind_bone(j)
  var t=sk.get_bone_global_pose(k)*m.skin.get_bind_pose(j)
  result[str(sk.get_bone_name(k))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
 return result
