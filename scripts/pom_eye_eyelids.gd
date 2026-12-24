extends Node
## Independent curved actual eyelid shells. Original source eye and pupil
## remain untouched; at fully open, both shells are hidden pixel-exactly.
## Lens samples deform with the same actual native skin as the source,
## including mixed body/head weights, instead of rigidly sticking to a bone.
const FIT=preload("res://scripts/pom_eye_eyelid_fit.gd")
const COLS:int=43
const ROWS:int=35
const LID_ROWS:int=15
var actor:Node3D
var source_mesh:MeshInstance3D
var source_rig:Skeleton3D
var upper_lid:MeshInstance3D
var lower_lid:MeshInstance3D
var closure:=0.
var enabled:=false
var blink_enabled:=true
var blink_elapsed:=-1.
var blink_wait:=4.0

var material:StandardMaterial3D
var bone_ids:=PackedInt32Array()
var bind_poses:Array[Transform3D]=[]
var rest_points:=PackedVector3Array()
var rest_normals:=PackedVector3Array()
var skin_ids:=PackedInt32Array()
var skin_weights:=PackedFloat32Array()
var deformed:=PackedVector3Array()
var deformed_normals:=PackedVector3Array()
var grid:=PackedVector3Array()
var grid_normals:=PackedVector3Array()
var random:=RandomNumberGenerator.new()

func setup(owner_:Node3D, model_root:Node3D)->void:
 actor=owner_
 var rigs:=model_root.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 source_rig=rigs[0] as Skeleton3D
 for node in model_root.find_children("*","MeshInstance3D",true,false):
  if node.skin!=null:
   source_mesh=node as MeshInstance3D
   break
 if not is_instance_valid(source_mesh):return
 var mapping:Dictionary={}
 for b in source_mesh.skin.get_bind_count():
  var bone:=source_mesh.skin.get_bind_bone(b)
  if bone<0:bone=source_rig.find_bone(source_mesh.skin.get_bind_name(b))
  if bone>=0:mapping[source_rig.get_bone_name(bone)]=[bone,source_mesh.skin.get_bind_pose(b)]
 for name_ in FIT.DATA.bone_names:
  if not mapping.has(name_):return
  bone_ids.append(int(mapping[name_][0]));bind_poses.append(mapping[name_][1])
 for source in FIT.DATA.source_vertices:
  rest_points.append(_point(source[0]))
  rest_normals.append(_point(source[1]))
  for k in 4:
   skin_ids.append(int(source[2][k]));skin_weights.append(float(source[3][k]))
 deformed.resize(rest_points.size());deformed_normals.resize(rest_points.size())
 grid.resize(COLS*ROWS);grid_normals.resize(COLS*ROWS)
 material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.roughness=.80
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 upper_lid=MeshInstance3D.new();upper_lid.name="IndependentUpperEyelid";upper_lid.material_override=material
 lower_lid=MeshInstance3D.new();lower_lid.name="IndependentLowerEyelid";lower_lid.material_override=material
 source_mesh.add_child(upper_lid);source_mesh.add_child(lower_lid)
 upper_lid.hide();lower_lid.hide()
 random.randomize()
 blink_wait=random.randf_range(3.,6.)
 enabled=true

func _point(p:Array)->Vector3:
 return Vector3(p[0],p[1],p[2])

func _refresh_surface()->void:
 source_rig.force_update_all_bone_transforms()
 var mats:Array[Transform3D]=[]
 for i in bone_ids.size():mats.append(source_rig.get_bone_global_pose(bone_ids[i])*bind_poses[i])
 for i in rest_points.size():
  var p:=Vector3.ZERO;var n:=Vector3.ZERO;var total:=0.
  for k in 4:
   var w:=skin_weights[i*4+k]
   if w<=.000001:continue
   var m:=mats[skin_ids[i*4+k]]
   p+=(m*rest_points[i])*w
   n+=(m.basis*rest_normals[i])*w
   total+=w
  deformed[i]=p/maxf(total,.0001)
  deformed_normals[i]=n.normalized()
 for i in FIT.DATA.samples.size():
  var s:Array=FIT.DATA.samples[i]
  var a:=int(s[0]);var b:=int(s[1]);var c:=int(s[2])
  var wa:=float(s[3]);var wb:=float(s[4]);var wc:=float(s[5])
  grid[i]=deformed[a]*wa+deformed[b]*wb+deformed[c]*wc
  grid_normals[i]=(deformed_normals[a]*wa+deformed_normals[b]*wb+deformed_normals[c]*wc).normalized()

func _surface_at(col:int,row:float)->Array:
 var value:=clampf(row,0.,1.)*float(ROWS-1)
 var a:=mini(ROWS-2,floori(value));var b:=a+1
 var f:=value-float(a)
 var j:=col*ROWS+a;var k:=col*ROWS+b
 return [grid[j].lerp(grid[k],f),grid_normals[j].lerp(grid_normals[k],f).normalized()]

func _lid_mesh(is_upper:bool)->ArrayMesh:
 var vertices:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var colors:=PackedColorArray()
 var indices:=PackedInt32Array()
 for col in COLS:
  var u:=float(col)/float(COLS-1)
  # Naturally broad upper lid, smaller lower lid; crease gently follows
  # actual irregular lens contour and rises toward both outside corners.
  var seam:=.69+.065*sin(u*PI)
  var overlap:=.012*pow(closure,10.)
  var edge:=closure*(seam+overlap) if is_upper else 1.-closure*(1.-seam+overlap)
  var rgb:=_point(FIT.DATA.rim_colors[col][0 if is_upper else 1])
  for j in LID_ROWS:
   var q:=float(j)/float(LID_ROWS-1)
   var row:=lerpf(0.,edge,q) if is_upper else lerpf(1.,edge,q)
   var actual:=_surface_at(col,row)
   var p:Vector3=actual[0];var n:Vector3=actual[1]
   # A gently raised flexible lid margin and dark crease meet physically
   # at closure, rather than shrinking or painting the real green eye.
   var fold:=smoothstep(.82,1.,q)
   var lift:=.0045+.0045*fold
   vertices.append(p+n*lift)
   normals.append(n)
   var shade:=.92+.10*sin(q*PI)+.045*sin(u*PI*8.+q*6.0)
   shade*=lerpf(1.,.69,fold)
   colors.append(Color(rgb.x*shade,rgb.y*shade,rgb.z*shade,1.))
 for col in COLS-1:
  for j in LID_ROWS-1:
   var a:=col*LID_ROWS+j
   var b:=(col+1)*LID_ROWS+j
   var c:=b+1;var d:=a+1
   if is_upper:indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
   else:indices.append_array(PackedInt32Array([a,c,b,a,d,c]))
 var arr:=[];arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=vertices;arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colors;arr[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 return mesh

func set_closure(value:float)->void:
 closure=clampf(value,0.,1.)
 if not enabled:return
 if closure<.002:
  upper_lid.hide();lower_lid.hide()
  return
 _refresh_surface()
 upper_lid.mesh=_lid_mesh(true);lower_lid.mesh=_lid_mesh(false)
 upper_lid.show();lower_lid.show()

func force_blink()->void:
 if blink_elapsed<0.:blink_elapsed=0.

func before_source_clip(clip:String)->void:
 # Locomotion changes preserve the cadence. Never blink each stride or
 # interrupt character-specific nonloop strike/emerge/defeat poses.
 if clip in ["idle","walk","run"]:return
 if closure>0.:set_closure(0.)
 if blink_elapsed>=0.:blink_wait=random.randf_range(3.,6.)
 blink_elapsed=-1.

func _process(dt:float)->void:
 if not enabled or not blink_enabled or not is_instance_valid(actor):return
 if actor.life<=0 or actor.emerge_left>0. or not str(actor.anim.assigned_animation) in ["idle","walk","run"]:
  before_source_clip("nonloop")
  return
 if blink_elapsed<0.:
  blink_wait-=dt
  if blink_wait<=0.:force_blink()
 if blink_elapsed<0.:return
 blink_elapsed+=dt
 if blink_elapsed<.075:set_closure(smoothstep(0.,.075,blink_elapsed))
 elif blink_elapsed<.105:set_closure(1.)
 elif blink_elapsed<.235:set_closure(1.-smoothstep(.105,.235,blink_elapsed))
 else:
  set_closure(0.);blink_elapsed=-1.
  blink_wait=random.randf_range(3.,6.)

