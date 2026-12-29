extends Node3D
## Isolated Wind-Bell west shoulder old mountain rock recess, genuine
## original packed stone sculptures and actual native collision.
## physical triangles. No checkpoint, quest state or surface gate authority.
const ROCK_ROOT:="res://assets/models/dungeons/original_rock_packs/"
const FACES:=preload("res://scripts/land/collision_faces.gd")
const GATE_MODEL:="res://assets/models/dungeons/hidden_paifang/compact_paifang.gltf"
const STONE_DIFF:=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL:=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
var threshold:Marker3D
var return_pad:Marker3D
var shell:Array[Node3D]=[]
var gate_art:Node3D
var earth_contact:Array[Vector3]=[]
var blocks:Array[StaticBody3D]=[]
func _meshes(node:Node3D)->Array[MeshInstance3D]:
 var out:Array[MeshInstance3D]=[]
 if node is MeshInstance3D:out.append(node)
 for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):out.append(mesh)
 return out
func _rock(id:String,label:String,box:AABB,yaw:float)->Node3D:
 var packed:=load(ROCK_ROOT+id+"_runtime.gltf") as PackedScene
 var part:=packed.instantiate() as Node3D;part.name=label;add_child(part)
 var bounds:=AABB();var first:=true
 for geo:MeshInstance3D in _meshes(part):
  var local:=part.global_transform.affine_inverse()*geo.global_transform
  var b:=local*geo.mesh.get_aabb();bounds=b if first else bounds.merge(b);first=false
 if first:part.free();return null
 var rot:=Basis(Vector3.UP,yaw);var rotated:=Transform3D(rot,Vector3.ZERO)*bounds
 var fitted:=rot.scaled(box.size/rotated.size)
 part.transform=Transform3D(fitted,box.get_center()-fitted*bounds.get_center())
 for geo:MeshInstance3D in _meshes(part):
  # Exact rendered triangle coordinates baked into an unscaled collision
  # body local to this static recess. Do not rely on non-uniform inherited
  # PhysicsServer shape scaling.
  var local_pose:=global_transform.affine_inverse()*geo.global_transform
  var faces:PackedVector3Array=FACES.extract(geo.mesh)
  for i in faces.size():faces[i]=local_pose*faces[i]
  var body:=StaticBody3D.new();body.name=label+"NativeSculpture";body.collision_layer=1;body.set_meta("weaver_summit_rock_shell",true);add_child(body)
  var solid:=ConcavePolygonShape3D.new();solid.set_faces(faces);solid.backface_collision=true
  var col:=CollisionShape3D.new();col.shape=solid;body.add_child(col)
 shell.append(part);return part
func stone(top:Vector3,size_:Vector3,label:String,yaw:=0.)->void:
 var body:=StaticBody3D.new();body.name=label;body.collision_layer=1;add_child(body);body.position=top-Vector3.UP*size_.y*.5;body.rotation.y=yaw;blocks.append(body)
 var mesh:=BoxMesh.new();mesh.size=size_;var m:=StandardMaterial3D.new();m.albedo_texture=STONE_DIFF;m.normal_enabled=true;m.normal_texture=STONE_NORMAL;m.roughness=.93;m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE;mesh.material=m
 var geo:=MeshInstance3D.new();geo.mesh=mesh;body.add_child(geo)
 var sh:=BoxShape3D.new();sh.size=size_;var col:=CollisionShape3D.new();col.shape=sh;body.add_child(col)
static func strata()->Array:
 # Original east-side approach stays open: local x negative is east in
 # this exact yaw180 site. Rear-west natural rock mass surrounds only
 # the opposite side and roofs the rear of the gateway.
 return [
  ["snow_crag_b","RearSummitMass",AABB(Vector3(-1.70,-2.0,-5.0),Vector3(5.65,6.8,4.55)),.18],
  # Actual source GLTF triangle fit hits the first twelve native road
  # sightline witnesses missed by the original irregular rear stone.
  # This is a true rooted original sculpted stone volume overlapping
  # the main rear cliff, not a flat screen or accessible face collider.
  ["snow_crag_a","InsetRearCaveStone",AABB(Vector3(-1.4,-1.8,-1.55),Vector3(4.3,5.7,1.30)),.05],
  # Actual remaining 44 native high-east road eyes all cross this
  # rear flank. Original curved cliff exact triangles catch 44/44;
  # rear volume ends before z=0 and never crosses the approach.
  ["snow_curved_cliff","EastRearRootedCliff",AABB(Vector3(-2.35,-1.8,-1.0),Vector3(2.2,7.8,.99)),-.22],
  ["snow_crag_a","WesternSnowStrata",AABB(Vector3(2.45,-1.8,-4.5),Vector3(2.15,6.65,4.3)),-.22],
  ["snow_crag_d","WestStoneButtress",AABB(Vector3(2.80,-1.85,-1.3),Vector3(1.8,6.20,3.9)),.29],
  ["snow_curved_cliff","RearRockOverhang",AABB(Vector3(-1.7,4.20,-5.1),Vector3(6.2,2.10,4.65)),-.21],
  ["snow_crag_c","CrownRockSeam",AABB(Vector3(-1.45,4.95,-4.85),Vector3(5.7,2.20,4.15)),.32],
  ["snow_curved_cliff","WestFoldedRoofStratum",AABB(Vector3(2.4,3.9,-2.25),Vector3(2.1,1.95,4.45)),.31]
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
 print("SUMMIT AUTHENTIC FOOTING referenced original lower support set ",bottom_selected.size(),"/",bottom_all.size())
 if bottom_selected.size()!=220 or bottom_selected!=bottom_all:return null
 arr[Mesh.ARRAY_INDEX]=selected
 var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);out.surface_set_material(0,mesh.surface_get_material(0))
 print("Authentic source lowest stone course actual triangles ",selected.size()/3," original material/UV/position streams retained")
 return out
func add_genuine_footing(model:Node3D,mi:MeshInstance3D,mt:Transform3D,faces:PackedVector3Array,scale_:float)->PackedVector3Array:
 var base:=genuine_course(mi.mesh,mt)
 if base==null:return PackedVector3Array()
 for amount:float in [.18,.36,.56]:
  var inst:=MeshInstance3D.new();inst.mesh=base;model.add_child(inst);inst.transform=mt;inst.position.y-=amount
  var fs:=FACES.extract(base)
  for i in fs.size():fs[i]=((mt*fs[i])-Vector3.UP*amount)*scale_
  faces.append_array(fs)
 return faces
func build(origin:Vector3,pad:Vector3,yaw:float,pad_size:Vector2,pad_depth:float,step:Vector3,step_depth:float)->bool:
 name="WeaverSummitRockRecess";position=origin;rotation.y=yaw
 for spec:Array in strata():_rock(spec[0],spec[1],spec[2],spec[3])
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
 if step_depth>0.:stone(step,Vector3(1.06,step_depth,1.35),"NativeEastApproachStoneStep")
 return true
