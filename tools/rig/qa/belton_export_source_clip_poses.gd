extends SceneTree
func _initialize():run.call_deferred()
func run():
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(OS.get_environment("SOURCE"),st)!=OK:quit(1);return
 var a=d.generate_scene(st);root.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
 var ap:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0]
 var output={}
 for clip in ap.get_animation_list():
  var anim=ap.get_animation(clip)
  for f in range(16):
   sk.reset_bone_poses();ap.play(clip);ap.seek(anim.length*f/16.,true);ap.pause();ap.advance(0.);sk.force_update_all_bone_transforms()
   var transforms={}
   for i in mi.skin.get_bind_count():
    var n=mi.skin.get_bind_name(i);var k=sk.find_bone(n) if n!=&"" else mi.skin.get_bind_bone(i)
    var t=sk.get_bone_global_pose(k)*mi.skin.get_bind_pose(i)
    transforms[str(sk.get_bone_name(k))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
   output[clip+":"+str(f)]=transforms
 var dest=OS.get_environment("POSE_OUTPUT");if dest.is_empty():dest="/tmp/belton-next/clip_poses.json"
 var f=FileAccess.open(dest,FileAccess.WRITE);f.store_string(JSON.stringify(output));f.close();quit()
