extends SceneTree
## Exact native isolated production Super Slug build/pose, original raw source
## against candidate with identical runtime joints. Dormant small preload only.
var src_path:=""
var cand_path:=""
var good:=0
var bad:=0
var resources:Array[Resource]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,n:String)->void:
 if ok:good+=1;print("PASS ",n)
 else:bad+=1;printerr("FAIL ",n)
func raw(path:String)->Node3D:
 var doc:=GLTFDocument.new();var st:=GLTFState.new()
 if doc.append_from_file(path,st)!=OK:return null
 return doc.generate_scene(st)
func key(v:Vector3,uv:Vector2)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(uv.snapped(Vector2.ONE*.000001))
func surface(actor:Node3D)->Dictionary:
 var m:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0];var a:=m.mesh.surface_get_arrays(0)
 return {"m":m,"v":a[Mesh.ARRAY_VERTEX],"uv":a[Mesh.ARRAY_TEX_UV],"n":a[Mesh.ARRAY_NORMAL],"j":a[Mesh.ARRAY_BONES],"w":a[Mesh.ARRAY_WEIGHTS],"ix":a[Mesh.ARRAY_INDEX],"stride":int(a[Mesh.ARRAY_WEIGHTS].size()/a[Mesh.ARRAY_VERTEX].size())}
func bone_name(r:Skeleton3D,d:Dictionary,ref:int)->String:
 var s:Skin=d.m.skin;var b:=r.find_bone(s.get_bind_name(ref));if b<0:b=s.get_bind_bone(ref)
 return str(r.get_bone_name(b))
func posed(d:Dictionary,r:Skeleton3D,ids:Array[int])->PackedVector3Array:
 r.force_update_all_bone_transforms();var bind:=d.m.skin as Skin;var mats:Array[Transform3D]=[]
 for i in bind.get_bind_count():
  var b:=r.find_bone(bind.get_bind_name(i));if b<0:b=bind.get_bind_bone(i)
  mats.append(r.get_bone_global_pose(b)*bind.get_bind_pose(i))
 var result:=PackedVector3Array()
 for i in ids:
  var q:=Vector3.ZERO
  for k in d.stride:
   var w:float=d.w[i*d.stride+k]
   if w>.000001:q+=(mats[d.j[i*d.stride+k]]*d.v[i])*w
  result.append(q)
 return result
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):cand_path=arg.trim_prefix("--candidate=")
 var a:=raw(src_path);var candidate:=raw(cand_path)
 check(a!=null and candidate!=null,"both exact original raw GLTF models load")
 if bad:quit(1);return
 root.add_child(a);var sa:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var pack:=PackedScene.new();pack.pack(candidate);candidate.free();pack.take_over_path("res://assets/models/folk/super_slug.glb");resources.append(pack)
 var node:=Node3D.new();var unused:=PackedScene.new();unused.pack(node);node.free();unused.take_over_path("res://assets/models/folk/mountain_snail.glb");resources.append(unused)
 var s=load("res://scripts/honey_slug.gd").new().build(true);root.add_child(s);var sb:Skeleton3D=s.rig
 var aa:=surface(a);var bb:=surface(s.actual)
 check(sa.get_bone_count()==42 and sb.get_bone_count()==42 and aa.stride==8 and bb.stride==8,"original 42 anatomical controls and eight-weight import retained")
 check(aa.v.size()==118196 and bb.v.size()==118196 and aa.ix.size()==99994*3 and bb.ix.size()==aa.ix.size(),"all original 118,196 rows and 99,994 triangles remain")
 var mat:BaseMaterial3D=bb.m.get_active_material(0);check(mat.albedo_texture.get_size()==Vector2(4096,4096),"authentic 4K original texture native imported")
 check(s.elbows.size()==2,"actual existing two fitted glove mounts retained")
 var lut:Dictionary={}
 for i in aa.v.size():lut[key(aa.v[i],aa.uv[i])]=i
 var links:=PackedInt32Array();links.resize(bb.v.size());var bad_rows:=0
 for i in bb.v.size():
  var p:=key(bb.v[i],bb.uv[i]);links[i]=lut.get(p,-1)
  if links[i]<0:bad_rows+=1
 check(bad_rows==0,"all original native geometry and UV rows correspond")
 if bad:quit(1);return
 # Scope genuine affected shoulder edges and original bottle/hand core. Source
 # audit separately verifies exact welded topology and all eight skin weights.
 var mask:=PackedByteArray();mask.resize(bb.v.size());var bottle:Array[int]=[];var old_bottle:Array[int]=[]
 for i in bb.v.size():
  var p:Vector3=bb.v[i]
  if p.x>-.36 and p.x<-.18 and p.y>.515 and p.y<.705:mask[i]=1
  var id:=links[i];var w:=0.
  for k in aa.stride:
   var val:float=aa.w[id*aa.stride+k]
   if val>.0001 and bone_name(sa,aa,aa.j[id*aa.stride+k])=="bottle":w+=val
  if w>.80 and (p.x<-.36 or p.y>.705):bottle.append(i);old_bottle.append(id)
 var edges:Dictionary={}
 for i in range(0,bb.ix.size(),3):
  for k in 3:
   var ia:int=bb.ix[i+k];var ib:int=bb.ix[i+(k+1)%3]
   if not(mask[ia] or mask[ib]):continue
   var length:float=bb.v[ia].distance_to(bb.v[ib])
   if length>.008:edges[Vector2i(mini(ia,ib),maxi(ia,ib))]=length
 var ids:Dictionary={}
 for e:Vector2i in edges:ids[e.x]=true;ids[e.y]=true
 var all:Array[int]=[];all.assign(ids.keys());var oldids:Array[int]=[];var map:Dictionary={}
 for i in all.size():map[all[i]]=i;oldids.append(links[all[i]])
 check(edges.size()>300 and bottle.size()>1000,"actual native shoulder edge and original milk bottle core regions measured")
 var source_sip:=0.;var cand_sip:=0.;var source_flex:=0.;var cand_flex:=0.;var milk_err:=0.
 for mode in ["idle","flight","flex","sip"]:
  var count_a:=0.;var count_b:=0.;var max_a:=1.;var max_b:=1.
  for i in 5:
   s.age=.24+.1*i;s.swig=1.175*float(i)/4. if mode=="sip" else 0.
   s.pose(0.,1. if mode=="flight" else 0.,float(i)/4. if mode=="flex" else 0.,mode=="flight")
   for j in sa.get_bone_count():
    var k:=sb.find_bone(sa.get_bone_name(j))
    sa.set_bone_pose_position(j,sb.get_bone_pose_position(k));sa.set_bone_pose_rotation(j,sb.get_bone_pose_rotation(k));sa.set_bone_pose_scale(j,sb.get_bone_pose_scale(k))
   var ap:=posed(aa,sa,oldids);var bp:=posed(bb,sb,all)
   var am:=posed(aa,sa,old_bottle);var bm:=posed(bb,sb,bottle)
   for k in am.size():milk_err=maxf(milk_err,am[k].distance_to(bm[k]))
   for e:Vector2i in edges:
    var ia:int=map[e.x];var ib:int=map[e.y];var ra:=ap[ia].distance_to(ap[ib])/float(edges[e]);var rb:=bp[ia].distance_to(bp[ib])/float(edges[e])
    max_a=maxf(max_a,ra);max_b=maxf(max_b,rb);count_a+=float(ra>1.6);count_b+=float(rb>1.6)
  print("Actual native production ",mode," shoulder peak ",max_a," -> ",max_b," high ",count_a," -> ",count_b)
  if mode=="sip":source_sip=count_a;cand_sip=count_b;check(count_b==count_a and absf(max_b-max_a)<.0001,"existing actual sip shoulder source remains exactly unchanged")
  elif mode=="flex":source_flex=count_a;cand_flex=count_b;check(count_b==count_a and absf(max_b-max_a)<.0001,"existing actual flex shoulder remains unchanged")
  elif mode=="idle":check(count_b==count_a and absf(max_b-max_a)<.0001,"existing actual idle shoulder remains unchanged")
  else:check(count_b<=count_a and max_b<=max_a+.0001,"actual "+mode+" shoulder deformation not worsened")
 print("Milk bottle native original core max pose difference ",milk_err)
 check(milk_err<.0001,"actual original milk bottle core and hand-relative motion unchanged")
 check(s.elbows.size()==2,"power-up glove anchors still present after actual role poses")
 s.swig=2.35;s.pose(2.4,0.,0.,false);check(s.swig==0.,"original milk drinking action completes")
 print("SUPER_SLUG_BOTTLE_ROLE_NATIVE ",good," passed ",bad," failed")
 quit(bad)
