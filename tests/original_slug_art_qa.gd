extends SceneTree
func _initialize()->void: run.call_deferred()
var failures:=0
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);failures+=1
 else: print("PASS ",why)
func run()->void:
 var G=load("res://scripts/honey_slug.gd")
 for grown in [false,true]:
  var s=G.new().build(grown)
  root.add_child(s)
  await process_frame
  var mesh_nodes=s.actual.find_children("*","MeshInstance3D",true,false)
  check(mesh_nodes.size()==1,"original mesh only "+str(grown))
  var m=mesh_nodes[0] as MeshInstance3D
  var texture=(m.get_active_material(0) as BaseMaterial3D).albedo_texture
  check(m.mesh.get_faces().size()>=240000,"preserved high-detail triangles "+str(grown))
  check(texture!=null and texture.get_width()==4096 and texture.get_height()==4096,"original 4K color/UV "+str(grown))
  check(absf(m.get_aabb().size.y-1.)<.01 and absf(m.get_aabb().position.y)<.015,"normalized ground and height "+str(grown))
  check(s.rig!=null and s.rig.get_bone_count()==(42 if grown else 24),"real anatomical skeleton "+str(grown))
  check(m.skin!=null and m.skin.get_bind_count()==s.rig.get_bone_count(),"all skin binds "+str(grown))
  var arr=m.mesh.surface_get_arrays(0)
  var weights=arr[Mesh.ARRAY_WEIGHTS]
  var good:=true
  var stride: int=weights.size()/arr[Mesh.ARRAY_VERTEX].size()
  check(stride==(8 if grown else 4),"supported complete weight stride "+str(grown))
  for i in range(0,weights.size(),stride):
   var total:=0.
   for k in stride:total+=weights[i+k]
   if absf(total-1.)>.001:good=false;break
  check(good and weights.size()>0,"normalized skin weights "+str(grown))
  var original=m.get_aabb()
  var motion="forearm.L" if grown else "footRear"
  var b=s.rig.find_bone(motion)
  s.swig=2.35 if grown else 0.
  s.pose(.6,1.,.8,grown)
  check(s.rig.get_bone_pose_rotation(b).angle_to(Quaternion.IDENTITY)>.01,"actual deforming joint motion "+str(grown))
  if grown:
   check(s.elbows.size()==2 and s.swig>0.,"owner's held honey-milk prop and fitted bone mounts")
   s.pose(2.4,0.)
   check(s.swig==0.,"milk animation completes")
  else:
   check(s.elbows.size()==0,"cave snail has no playable-only equipment mounts")
  check(original==m.get_aabb(),"stable collision source bounds")
  s.queue_free()
 await process_frame
 print("AUTHENTIC SLUG RIG QA ", "PASS" if failures==0 else "FAIL")
 quit(failures)
