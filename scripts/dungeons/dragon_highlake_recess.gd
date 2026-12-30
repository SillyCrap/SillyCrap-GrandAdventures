extends Node3D
## Remote HighLake east rock recess using original packed stone sculptures
## with matching actual native physical triangles. No checkpoint, quest
## state or surface gate authority in the authored geometry.
const FACES:=preload("res://scripts/land/collision_faces.gd")
const GATE_STONE:=preload("res://scripts/dungeons/gate_stone.gd")
const GATE_MODEL:="res://assets/models/dungeons/hidden_paifang/compact_paifang.gltf"
var threshold:Marker3D
var return_pad:Marker3D
var shell:Array[Node3D]=[]
var gate_art:Node3D
var earth_contact:Array[Vector3]=[]
var blocks:Array[StaticBody3D]=[]
func stone(top:Vector3,size_:Vector3,label:String,yaw:=0.)->void:
 var body:=StaticBody3D.new();body.name=label;body.collision_layer=1;add_child(body);body.position=top-Vector3.UP*size_.y*.5;body.rotation.y=yaw;blocks.append(body)
 GATE_STONE.steps(body,size_)
 var sh:=BoxShape3D.new();sh.size=size_;var col:=CollisionShape3D.new();col.shape=sh;body.add_child(col)
static func strata()->Array:
 # Local -X is the real eastern ordinary HighLake route (yaw PI).
 # Retain a naturally curved southern access around the rooted side
 # outcrop. Distinct original stone masses, not a flat masking screen.
 return [
  ["snow_crag_b","NorthRootedMountainMass",AABB(Vector3(-2.55,-2.0,-3.65),Vector3(5.85,6.55,2.7)),.18],
  ["snow_crag_a","InsetNorthernCaveStone",AABB(Vector3(-1.4,-1.75,-1.7),Vector3(4.3,5.9,1.3)),.05],
  ["snow_curved_cliff","EasternRootedCaveFlank",AABB(Vector3(-4.0,-2.0,-3.6),Vector3(1.9,6.9,8.3)),-.22],
  ["snow_crag_d","EasternForeTurnRootedRock",AABB(Vector3(-3.25,-1.65,1.60),Vector3(1.82,6.25,3.05)),.12],
  ["snow_crag_d","WestStoneButtress",AABB(Vector3(2.35,-1.85,-2.0),Vector3(1.55,6.1,3.45)),.29],
  ["snow_curved_cliff","NorthernNaturalOverhang",AABB(Vector3(-3.6,4.12,-4.6),Vector3(6.9,2.1,5.25)),-.21],
  ["snow_crag_c","CrownRockSeam",AABB(Vector3(-3.25,4.90,-4.4),Vector3(6.1,2.10,4.90)),.32],
  ["snow_curved_cliff","EasternFoldedRoofStratum",AABB(Vector3(-3.9,3.90,-2.5),Vector3(2.0,2.15,7.15)),.31]
 ]
func genuine_course(mesh:Mesh,mt:Transform3D)->ArrayMesh:
 var arr:=mesh.surface_get_arrays(0);var vs:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var ind:PackedInt32Array=arr[Mesh.ARRAY_INDEX];var selected:=PackedInt32Array()
 for j in range(0,ind.size(),3):
  var a:Vector3=mt*vs[ind[j]];var b:Vector3=mt*vs[ind[j+1]];var c:Vector3=mt*vs[ind[j+2]]
  if maxf(a.y,maxf(b.y,c.y))<=.205:selected.append_array(PackedInt32Array([ind[j],ind[j+1],ind[j+2]]))
 if selected.is_empty():return null
 # Verify all original lowest support sample locations are really in the
 # selected triangle geometry, not unreferenced vertex array bounds.
 var bottom_all={};var bottom_selected={}
 var lo:float=(mt*mesh.get_aabb()).position.y
 for v in vs:
  var q:Vector3=mt*v
  if q.y<=lo+.065:bottom_all[Vector2i(roundi(q.x*20.),roundi(q.z*20.))]=true
 for i in selected:
  var q:Vector3=mt*vs[i]
  if q.y<=lo+.065:bottom_selected[Vector2i(roundi(q.x*20.),roundi(q.z*20.))]=true
 print("DRAGON HIGHLAKE AUTHENTIC FOOTING referenced original lower support set ",bottom_selected.size(),"/",bottom_all.size())
 if bottom_selected.size()!=220 or bottom_selected!=bottom_all:return null
 arr[Mesh.ARRAY_INDEX]=selected
 var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);out.surface_set_material(0,mesh.surface_get_material(0))
 print("Authentic source lowest stone course actual triangles ",selected.size()/3," original material/UV/position streams retained")
 return out
func add_genuine_footing(model:Node3D,mi:MeshInstance3D,mt:Transform3D,faces:PackedVector3Array,scale_:float)->PackedVector3Array:
 var base:=genuine_course(mi.mesh,mt)
 if base==null:return PackedVector3Array()
 for amount:float in [.18,.36,.56,.82,1.02]:
  var inst:=MeshInstance3D.new();inst.mesh=base;model.add_child(inst);inst.transform=mt;inst.position.y-=amount
  var fs:=FACES.extract(base)
  for i in fs.size():fs[i]=((mt*fs[i])-Vector3.UP*amount)*scale_
  faces.append_array(fs)
 return faces
func build(origin:Vector3,pad:Vector3,yaw:float,pad_size:Vector2,pad_depth:float,step:Vector3,step_depth:float)->bool:
 name="DragonHighLakeRockRecessReview";position=origin;rotation.y=yaw
 # One sculpted outcrop as big as strata() says it has to be (tools/land/sculpt_gate_rock.py).
 var outcrop:=GATE_STONE.outcrop(self,"dragon",load("res://scripts/world/mountain_rock.gd").ORDER.place);outcrop.set_meta("dragon_highlake_rock_shell",true);shell.append(outcrop)
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(GATE_MODEL,state)!=OK:return false
 gate_art=doc.generate_scene(state) as Node3D;add_child(gate_art)
 var mi:MeshInstance3D=gate_art.find_children("*","MeshInstance3D",true,false)[0]
 var mt:=gate_art.global_transform.affine_inverse()*mi.global_transform
 var fs:=FACES.extract(mi.mesh)
 for i in fs.size():fs[i]=(mt*fs[i])*.75
 fs=add_genuine_footing(gate_art,mi,mt,fs,.75)
 if fs.is_empty():return false
 gate_art.scale=Vector3.ONE*.75
 var ground_body:=StaticBody3D.new();ground_body.name="ExactAuthenticGateAndLowerCourses";ground_body.collision_layer=1;add_child(ground_body)
 var native:=ConcavePolygonShape3D.new();native.set_faces(fs);native.backface_collision=true
 var col:=CollisionShape3D.new();col.shape=native;ground_body.add_child(col)
 threshold=Marker3D.new();threshold.name="Threshold";add_child(threshold);threshold.position=Vector3(0,.382505,0)
 return_pad=Marker3D.new();return_pad.name="ReturnPad";add_child(return_pad);return_pad.position=pad
 stone(pad,Vector3(pad_size.x,pad_depth,pad_size.y),"NativeWeatheredStoneReturnPad")
 # Exact actual 11cm original bank / raised native return stone seam.
 # This real solid visible original-texture stone tread slightly rises
 # toward the existing natural slope and remains behind the return pad.
 stone(Vector3(-.30,.5413,3.4),Vector3(1.60,.55,.75),"NativeHighLakePathTread")
 if step_depth>0.:stone(step,Vector3(1.06,step_depth,1.35),"NativeHighLakeApproachStoneStep")
 return true
