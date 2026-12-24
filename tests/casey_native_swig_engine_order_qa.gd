extends SceneTree
const CAP:=Vector3(-.128027,.751469,-.144545)
const TOOTH_VERTS: Array[Vector3]=[Vector3(-.03859852254,.62079602480,.57113778591),Vector3(-.05863713846,.61657583714,.56940788031),Vector3(-.04236678407,.60238683224,.56536948681)]
var p
var j
var sk:Skeleton3D
var body:MeshInstance3D
var native:int
var cap_local:Vector3
var ids:Array[int]=[]
var last_frame:=-1
var samples:=0
var max_contact:=0.
var max_tie:=0.
var modifier_samples:=0
var max_marker:=0.
func _initialize():run.call_deferred()
func weighted_vertex(i:int)->Vector3:
 var ar=body.mesh.surface_get_arrays(0);var pp=ar[Mesh.ARRAY_VERTEX] as PackedVector3Array;var js=ar[Mesh.ARRAY_BONES] as PackedInt32Array;var ww=ar[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
 var stride=int(js.size()/pp.size());var v:=Vector3.ZERO
 for k in stride:
  var weight=ww[i*stride+k];if weight<=0.:continue
  var bi=js[i*stride+k];var bone=sk.find_bone(body.skin.get_bind_name(bi))
  if bone<0:bone=body.skin.get_bind_bone(bi)
  v+=(sk.get_bone_global_pose(bone)*body.skin.get_bind_pose(bi)*pp[i])*weight
 return v
func read_actual_skin():
 if not is_instance_valid(j) or j.trick!="drink":return
 var frame=Engine.get_process_frames()
 if frame==last_frame:return
 last_frame=frame
 var a=weighted_vertex(ids[0]);var b=weighted_vertex(ids[1]);var c=weighted_vertex(ids[2]);var n=(b-a).cross(c-a).normalized()
 var target=sk.global_transform*((a+b+c)/3.0+n*.005)
 var cap=sk.global_transform*sk.get_bone_global_pose(native)*cap_local
 var tie=sk.global_transform*sk.get_bone_global_pose(native).origin
 var err=cap.distance_to(target);max_contact=maxf(max_contact,err);max_tie=maxf(max_tie,tie.distance_to(j.bottle.global_transform*Booze.TIE));max_marker=maxf(max_marker,target.distance_to(j.mouth()));samples+=1
func run():
 var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 p=load("res://scripts/pet.gd").new();p.setup(d,"p1_");root.add_child(p);p.set_process(false);p.set_physics_process(false)
 await process_frame
 var m=p._casey_overdrive;sk=m.get_skeleton();native=sk.find_bone("casey_saddle_bottle");cap_local=sk.get_bone_global_rest(native).affine_inverse()*CAP
 for x:MeshInstance3D in p.model.find_children("*","MeshInstance3D",true,false):
  if x.mesh.get_surface_count()==4 and x.skin!=null:body=x;break
 var vv=body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
 for x in TOOTH_VERTS:
  var nearest=INF;var i_best=-1
  for i in vv.size():
   var dist=vv[i].distance_squared_to(x)
   if dist<nearest:i_best=i;nearest=dist
  assert(nearest<.0000000001);ids.append(i_best)
 j=load("res://scripts/props/booze.gd").new().build(p);j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);m.attached_bottle=j;m.bottle_anchor=Booze.TIE;j.bottle.visible=true
 sk.skeleton_updated.connect(read_actual_skin)
 j.tug.modification_processed.connect(func():modifier_samples+=1)
 p.anim.play("idle");j.flip()
 for i in 228:
  await process_frame
 print("AUTOMATIC real engine frames, actual modifier signals ",modifier_samples," actual rendered skin drink samples ",samples," cap-target max ",max_contact," tie ",max_tie," marker ",max_marker)
 p.free()
 quit(0 if samples>80 and max_contact<.001 and max_tie<.00001 else 1)
