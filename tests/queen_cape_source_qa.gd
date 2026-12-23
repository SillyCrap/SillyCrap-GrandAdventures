extends SceneTree
func _initialize():run.call_deferred()
var checks:=0
var fails:=0
func need(v:bool,why:String):
 checks+=1
 if v:print("PASS ",why)
 else:fails+=1;printerr("FAIL ",why)
func load_raw(path:String)->Node3D:
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(path,st)!=OK:return null
 return d.generate_scene(st)
func run():
 var a=load_raw(OS.get_environment("SOURCE"));var b=load_raw(OS.get_environment("CANDIDATE"))
 need(a!=null and b!=null,"fresh original and sculpted raw GLB")
 if a==null or b==null:quit(1);return
 root.add_child(a);root.add_child(b)
 var sk0:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0];var sk1:Skeleton3D=b.find_children("*","Skeleton3D",true,false)[0]
 var m0:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0];var m1:MeshInstance3D=b.find_children("*","MeshInstance3D",true,false)[0]
 need(sk0.get_bone_count()==43 and sk1.get_bone_count()==43 and m1.skin.get_bind_count()==43,"all 43 original joints/binds")
 var binds=true
 for i in 43:binds=binds and sk0.get_bone_name(i)==sk1.get_bone_name(i) and sk0.get_bone_rest(i)==sk1.get_bone_rest(i) and m0.skin.get_bind_pose(i)==m1.skin.get_bind_pose(i)
 need(binds,"all original joint names, rest matrices and bind transforms exact")
 need(m0.mesh.get_surface_count()==4 and m1.mesh.get_surface_count()==4 and m0.mesh.get_blend_shape_count()==5 and m1.mesh.get_blend_shape_count()==5,"4 original surfaces and 5 morphs")
 var q=0
 for i in 5:need(m0.mesh.get_blend_shape_name(i)==m1.mesh.get_blend_shape_name(i),"morph name exact "+str(m1.mesh.get_blend_shape_name(i)))
 for i in 4:
  var old=m0.mesh.surface_get_arrays(i);var new=m1.mesh.surface_get_arrays(i);var same=true
  for j in [Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_BONES]:same=same and old[j]==new[j]
  need(same,"surface %d original topology, UV and skin exact"%i)
  var p:PackedVector3Array=old[Mesh.ARRAY_VERTEX];var z:PackedVector3Array=new[Mesh.ARRAY_VERTEX]
  if i!=2:need(p==z and old[Mesh.ARRAY_NORMAL]==new[Mesh.ARRAY_NORMAL],"surface %d original body/wing/honey geometry exact"%i)
  else:
   var max_delta=0.;var max_xy=0.;var count=0
   for j in p.size():
    var delta=z[j]-p[j];max_delta=maxf(max_delta,delta.length());max_xy=maxf(max_xy,Vector2(delta.x,delta.y).length());if delta.length()>.0000001:count+=1
   need(max_delta>.05 and max_delta<=.0561 and max_xy<.000001,"real cape localized outward depth only")
   print("changed native cape source rows ",count," peak ",max_delta)
  var old_shapes=m0.mesh.surface_get_blend_shape_arrays(i);var new_shapes=m1.mesh.surface_get_blend_shape_arrays(i)
  # Native GLTF blend shape mode may be absolute/normalized even when glTF
  # source stores zero cape delta. On cape compare deltas from own rest.
  var shapes_exact=true
  for j in 5:
   if i==2:
    var v0:PackedVector3Array=old_shapes[j][Mesh.ARRAY_VERTEX];var v1:PackedVector3Array=new_shapes[j][Mesh.ARRAY_VERTEX]
    if m0.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
     for z0 in p.size():
      if ((v0[z0]-p[z0])-(v1[z0]-z[z0])).length()>.000002:shapes_exact=false
    else:shapes_exact=shapes_exact and v0==v1
   else:shapes_exact=shapes_exact and old_shapes[j][Mesh.ARRAY_VERTEX]==new_shapes[j][Mesh.ARRAY_VERTEX]
  need(shapes_exact,"surface %d original morph positional deltas exact"%i)
 var ap0:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0];var ap1:AnimationPlayer=b.find_children("*","AnimationPlayer",true,false)[0]
 var same=ap0.get_animation_list()==ap1.get_animation_list()
 for j in ap0.get_animation_list():
  var aa=ap0.get_animation(j);var bb=ap1.get_animation(j);same=same and aa.get_track_count()==bb.get_track_count() and aa.length==bb.length
  for k in aa.get_track_count():
   same=same and aa.track_get_path(k)==bb.track_get_path(k) and aa.track_get_key_count(k)==bb.track_get_key_count(k)
   for z0 in aa.track_get_key_count(k):same=same and aa.track_get_key_value(k,z0)==bb.track_get_key_value(k,z0)
 need(same,"original native wing animation track values exact")
 print("QUEEN CAPE RAW ",checks-fails,"/",checks);quit(int(fails>0))
