extends SceneTree
## Actual current MineBee production model + local animation and route scope.
const PATH="res://assets/models/props/mine_bee_rigged.glb"
var checks:=0;var failures:=0
var before_path:="";var after_path:=PATH;var shots:=""
var cache:Array[PackedScene]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("BEE PASS ",label)
 else:failures+=1;push_error(label)
func load_raw(path:String)->PackedScene:
 var d:=GLTFDocument.new();var s:=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 var n:=d.generate_scene(s);if n==null:return null
 var p:=PackedScene.new();var ok:=p.pack(n)==OK;n.free()
 if not ok:return null
 cache.append(p);p.take_over_path(PATH);return p
func actor(script:Script,scene:PackedScene,at:Vector3,label:String):
 scene.take_over_path(PATH)
 var b=script.new().build(at,label,0)
 b.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(b)
 return b
func skin_data(b)->Dictionary:
 var meshes:Array=b.model.find_children("*","MeshInstance3D",true,false)
 var m:MeshInstance3D=meshes[0]
 var points:=PackedVector3Array()
 var keys:Array=[]
 var js:=PackedInt32Array()
 var ws:=PackedFloat32Array()
 var edge:Dictionary={}
 var width:=0
 for part:MeshInstance3D in meshes:
  if part.skin==null:continue
  assert(part.skin.get_bind_count()==m.skin.get_bind_count())
  for idx in part.skin.get_bind_count():
   assert(part.skin.get_bind_name(idx)==m.skin.get_bind_name(idx) and part.skin.get_bind_bone(idx)==m.skin.get_bind_bone(idx))
  for si in part.mesh.get_surface_count():
   var a:Array=part.mesh.surface_get_arrays(si)
   var local:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var indices:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   var offset:=points.size()
   for idx in local.size():keys.append([local[idx],normal[idx],uv[idx]])
   points.append_array(local);js.append_array(indices);ws.append_array(weights)
   if width==0:width=int(indices.size()/local.size())
   else:assert(width==int(indices.size()/local.size()))
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for i in range(0,ids.size(),3):
    for k in 3:
     var p:=ids[i+k];var q:=ids[i+(k+1)%3]
     var key:=Vector2i(mini(p,q)+offset,maxi(p,q)+offset);var l:=local[p].distance_to(local[q])
     if l>.008:edge[key]=l
 return {"m":m,"p":points,"keys":keys,"j":js,"w":ws,"width":width,"edges":edge,"sk":b.rig}
func skin_positions(d:Dictionary)->PackedVector3Array:
 var sk:Skeleton3D=d.sk;var m:MeshInstance3D=d.m
 sk.force_update_all_bone_transforms()
 var trans:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=sk.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  trans.append(sk.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var p:PackedVector3Array=d.p;var js:PackedInt32Array=d.j;var ws:PackedFloat32Array=d.w
 var result:=PackedVector3Array();result.resize(p.size())
 for i in p.size():
  var at:=Vector3.ZERO
  for k in d.width:
   var t:int=i*d.width+k;at+=(trans[js[t]]*p[i])*ws[t]
  result[i]=at
 return result
func metric(d:Dictionary,p:PackedVector3Array)->Vector2:
 var peak:=0.;var high:=0
 for k:Vector2i in d.edges:
  var ratio:float=p[k.x].distance_to(p[k.y])/d.edges[k]
  peak=maxf(peak,ratio);high+=int(ratio>1.6)
 return Vector2(peak,high)
func bone_weight(d:Dictionary,i:int,name_:String)->float:
 var v:=0.;var m:MeshInstance3D=d.m;var sk:Skeleton3D=d.sk
 for k in d.width:
  var at:int=i*d.width+k;var b:int=d.j[at]
  var bn:=m.skin.get_bind_name(b)
  if bn=="" and m.skin.get_bind_bone(b)>=0:bn=sk.get_bone_name(m.skin.get_bind_bone(b))
  if bn==name_:v+=d.w[at]
 return v
func run()->void:
 var path=OS.get_environment("SOURCE")
 var old:=load_raw(path)
 if old==null:quit(1);return
 var scr:=load("res://scripts/props/mine_bee.gd") as Script
 var a=actor(scr,old,Vector3.ZERO,"Inspect")
 var d:=skin_data(a);var mi:MeshInstance3D=d.m
 var keys={}
 for k in 96:
  a.clock=k*.013;a.chip_t=.35*float(k%9)/8.
  a._animate_rig();a.rig.force_update_all_bone_transforms()
  var tr={}
  for i in mi.skin.get_bind_count():
   var n=mi.skin.get_bind_name(i);var b=a.rig.find_bone(n) if n!=&"" else mi.skin.get_bind_bone(i)
   var t=a.rig.get_bone_global_pose(b)*mi.skin.get_bind_pose(i)
   tr[str(a.rig.get_bone_name(b))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
  keys[str(k)]=tr
 var f=FileAccess.open(OS.get_environment("POSE_OUTPUT"),FileAccess.WRITE)
 f.store_string(JSON.stringify(keys));f.close()
 if DisplayServer.get_name()!="headless":
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.7;root.add_child(env)
  for spec in [[Vector3(-27,-32,0),1.15],[Vector3(-20,45,0),.55],[Vector3(-25,160,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.55;root.add_child(cam);cam.make_current()
  a.position=Vector3(0,1.65,0)
  for k in [0,2,4,6,8,18]:
   a.clock=k*.013;a.chip_t=.35*float(k%9)/8.;a._animate_rig()
   for v in [0.,.8,-.8,2.35,3.14159]:
    a.rotation.y=v;cam.look_at_from_position(Vector3(0,1.65,5),Vector3(0,1.65,0))
    for i in 2:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/mine-bee-next/%s-%s-%s.png"%[OS.get_environment("PREFIX"),k,v])
 quit()
