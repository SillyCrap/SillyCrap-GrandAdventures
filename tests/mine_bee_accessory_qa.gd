extends SceneTree
## Compare actual MineBee model before and after lossless brim extraction.
const PATH="res://assets/models/props/mine_bee_rigged.glb"
var checks:=0
var failures:=0
var cache:Array[PackedScene]=[]
var before_path:=""
var after_path:=""
var shots:=""
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func load_raw(path:String)->PackedScene:
 var d:=GLTFDocument.new()
 var s:=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 var n:=d.generate_scene(s)
 if n==null:return null
 var p:=PackedScene.new()
 var ok:=p.pack(n)==OK
 n.free()
 if not ok:return null
 cache.append(p)
 p.take_over_path(PATH)
 return p
func actor(script:Script,scene:PackedScene,label:String):
 scene.take_over_path(PATH)
 var b=script.new().build(Vector3.ZERO,label,0)
 b.process_mode=Node.PROCESS_MODE_DISABLED
 root.add_child(b)
 return b
func raw_meshes(b)->Array:
 return b.model.find_children("*","MeshInstance3D",true,false)
func records(b)->Dictionary:
 var out:Dictionary={}
 b.rig.force_update_all_bone_transforms()
 for m:MeshInstance3D in raw_meshes(b):
  if m.skin==null:continue
  var sk:=m.get_node_or_null(m.skeleton) as Skeleton3D
  assert(sk==b.rig)
  var transforms:Array[Transform3D]=[]
  for i in m.skin.get_bind_count():
   var bone:=sk.find_bone(m.skin.get_bind_name(i))
   if bone<0:bone=m.skin.get_bind_bone(i)
   transforms.append(sk.get_bone_global_pose(bone)*m.skin.get_bind_pose(i))
  for s in m.mesh.get_surface_count():
   var a:Array=m.mesh.surface_get_arrays(s)
   var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var js:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   var stride:int=js.size()/p.size()
   for i in p.size():
    var v:=Vector3.ZERO
    for j in stride:
     var h:=i*stride+j
     v+=(transforms[js[h]]*p[i])*ws[h]
    # Imported models may deduplicate seams; exact rest attributes identify
    # original weighted positions, independent of changed vertex order.
    var key:=[p[i],normals[i],uv[i]]
    if out.has(key):assert(out[key].distance_to(v)<.0001)
    out[key]=v
 return out
func face_count(b)->int:
 var n:=0
 for m:MeshInstance3D in raw_meshes(b):
  for s in m.mesh.get_surface_count():n+=m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
 return n
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--baseline="):before_path=arg.trim_prefix("--baseline=")
  if arg.begins_with("--candidate="):after_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--shots="):shots=arg.trim_prefix("--shots=")
 var scr:=load("res://scripts/props/mine_bee.gd") as Script
 var old:=load_raw(before_path)
 var a=actor(scr,old,"Prior")
 var fresh:=load_raw(after_path)
 var b=actor(scr,fresh,"Separated")
 check(a.rig.get_bone_count()==30 and b.rig.get_bone_count()==30 and a.rig!=b.rig,"30 original joints in independent production actors")
 var hat:MeshInstance3D=b.model.find_child("MineBee_WovenHatBrim",true,false)
 check(raw_meshes(a).size()==1 and raw_meshes(b).size()==2 and hat!=null,"named independent actual woven brim")
 if hat==null:quit(1);return
 check(hat.skin!=null and hat.get_node_or_null(hat.skeleton)==b.rig,"same GPU-driven skin and skeleton for detached hat")
 check(face_count(a)==8148 and face_count(b)==8148 and hat.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==666,"exact 8,148 triangles including 222 removable brim faces")
 var hdata:Array=hat.mesh.surface_get_arrays(0)
 var joints:PackedInt32Array=hdata[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=hdata[Mesh.ARRAY_WEIGHTS]
 var rigid:=true
 for i in joints.size():
  if weights[i]>.00001:
   var bone:int=b.rig.find_bone(hat.skin.get_bind_name(joints[i]))
   if bone<0:bone=hat.skin.get_bind_bone(joints[i])
   rigid=rigid and b.rig.get_bone_name(bone)=="Head"
 check(rigid,"all brim rows retain rigid original head weights")
 var equivalent:=true
 var max_delta:=0.
 for k in 20:
  a.clock=k*.013;b.clock=a.clock;a.chip_t=.35*float(k%9)/8.;b.chip_t=a.chip_t
  a._animate_rig();b._animate_rig()
  var d0:=records(a)
  var d1:=records(b)
  if d0.size()!=d1.size():equivalent=false
  for key in d0:
   if not d1.has(key):equivalent=false;continue
   max_delta=maxf(max_delta,d0[key].distance_to(d1[key]))
 print("20 actual worker frames, maximum positional delta ",max_delta)
 check(equivalent and max_delta<.00005,"identical real wing/strike poses and source rest attributes")
 var material0:Material=raw_meshes(a)[0].get_active_material(0)
 var material1:=hat.get_active_material(0)
 check(material0!=null and material1!=null and material0.get_class()==material1.get_class(),"original native rendered material retained")
 hat.hide()
 check(not hat.visible and b.model.find_child("MineBeeOriginalSkin",true,false).visible,"brim independently toggleable without hiding body")
 hat.show()
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1400,840)
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.7;root.add_child(env)
  for spec in [[Vector3(-27,-32,0),1.15],[Vector3(-20,45,0),.55],[Vector3(-25,160,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.85;root.add_child(cam)
  cam.look_at_from_position(Vector3(0,1.72,5),Vector3(0,1.72,0));cam.make_current()
  a.position=Vector3(-.63,1.65,0);b.position=Vector3(.63,1.65,0)
  for bee in [a,b]:bee.clock=.028;bee.chip_t=.175;bee._animate_rig()
  for i in 2:
   var label:=Label3D.new();label.position=Vector3(-.63+1.26*i,.93,.2);label.font_size=32;label.pixel_size=.003;label.outline_size=6;label.text="ORIGINAL" if i==0 else "SEPARATE BRIM";root.add_child(label)
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(shots.path_join("Mine bee - separated brim.png"))==OK,"real native assembled render")
  hat.hide()
  await process_frame
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(shots.path_join("Mine bee - brim hidden.png"))==OK,"real native detachable accessory proof")
  hat.show()
 a.free()
 b.position=Vector3(0,1.6,0);b.goal=b.position;b._flight_y=1.6;b.clock=0.;b.next_line=10000;b.next_fart=10000
 b.set_work_route(PackedVector3Array([Vector3(0,1.6,0),Vector3(2,1.6,0),Vector3(2,1.6,2)]),PackedVector3Array([Vector3(0,1.6,1.8),Vector3.INF,Vector3(2,1.6,3.7)]))
 for i in 1600:b._process(1./60.)
 check(b.work_stops>2 and b.loops_completed>1,"real work route and chip stops unchanged")
 var f:int=b.farts;b.fart();check(b.farts==f+1,"original silly fart retained")
 b.queue_free();await process_frame
 print("MINE BEE ACCESSORY ",checks-failures,"/",checks)
 quit(failures)
