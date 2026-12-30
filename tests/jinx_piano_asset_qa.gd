extends SceneTree
const Asset=preload("res://scripts/world/jinx_piano_asset.gd")
const Drop=preload("res://scripts/world/jinx_weighted_drop.gd")
var checks:=0
var fails:=0
var hit:=false
var cleanup:=false
var gentle_hit:=false
var gentle_broke:=true
func check(c: bool, message: String):
 checks+=1
 if not c:
  fails+=1
  print("FAIL ",message)
 else: print("PASS ",message)
func _initialize():
 call_deferred("run")
func run():
 var world:=Node3D.new()
 root.add_child(world)
 var data:=Asset.build()
 check(not data.is_empty(),"provider returns authentic assembly")
 if data.is_empty():
  quit(1);return
 print("BOX ",data.shape.size, " bound ",data.bounds)
 check(data.fragments.size()==22,"22 authored fragments")
 var mesh_count:=0
 var textured_count:=0
 for n in data.art.get_children():
  if n is MeshInstance3D:
   for f in data.fragments:
    if f.mesh == n.mesh and f.pose.is_equal_approx(n.transform):mesh_count+=1
   for k in n.mesh.get_surface_count():
    var m=n.mesh.surface_get_material(k)
    if m is StandardMaterial3D and m.albedo_texture!=null and m.normal_texture!=null and m.roughness_texture!=null:textured_count+=1
 check(mesh_count==22,"exact mesh identity and transform reassemble intact art")
 check(textured_count>0,"embedded base+rough+normal PBR surfaces imported")
 var mass_sum:=0.0
 for f in data.fragments:
  mass_sum+=f.fraction*120.0
  check(f.shape is ConvexPolygonShape3D and f.mesh is Mesh and f.pose.is_finite(),"native fragment fitted convex")
 check(absf(mass_sum-120.0)<0.001,"120kg total")
 var floor_body:=StaticBody3D.new()
 floor_body.collision_layer=1
 world.add_child(floor_body)
 floor_body.position=Vector3(0,-.90,0)
 var floor_shape:=BoxShape3D.new()
 floor_shape.size=Vector3(25,.2,25)
 var floor_col:=CollisionShape3D.new();floor_col.shape=floor_shape;floor_body.add_child(floor_col)
 var fm:=MeshInstance3D.new();var bm:=BoxMesh.new();bm.size=floor_shape.size;fm.mesh=bm
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.48,.47,.43);fm.material_override=mat;floor_body.add_child(fm)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color(.115,.16,.20)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color(.72,.8,1.0)
 env.environment.ambient_light_energy=.55
 world.add_child(env)
 var cam:=Camera3D.new();world.add_child(cam);cam.position=Vector3(2.0,1.1,3.15);cam.look_at(Vector3(0,-.02,0));cam.fov=43
 cam.current=true
 var sun:=DirectionalLight3D.new();world.add_child(sun);sun.rotation_degrees=Vector3(-48,-30,0);sun.light_energy=2.25;sun.shadow_enabled=true
 var fill:=OmniLight3D.new();world.add_child(fill);fill.position=Vector3(-1.5,.8,2.0);fill.light_energy=1.3;fill.omni_range=5
 var drop:=Drop.new();world.add_child(drop)
 check(drop.configure("piano",data.art,data.shape,null,data.fragments),"production physics configure")
 drop.freeze=true
 drop.position=Vector3.ZERO
 await process_frame
 await process_frame
 drop.material_impact.connect(func(kind,speed,mass,energy,at,broke): print("REAL IMPACT ",kind," speed ",speed," mass ",mass," energy ",energy," fracture ",broke);hit=broke)
 drop.cleanup_ready.connect(func(at,pieces):cleanup=true)
 drop.position=Vector3(0,4.5,0)
 drop.freeze=false
 for i in 480:
  await physics_frame
  if hit and i>100:break
 check(hit,"real solver ground impact above break threshold")
 check(drop.pieces.size()==22,"22 actual physical debris bodies")
 var debris_mass:=0.0
 for p in drop.pieces:
  debris_mass+=p.mass
 check(absf(debris_mass-120.0)<0.001,"physics fragments conserve 120kg")
 for i in 300:
  if cleanup:break
  await physics_frame
 check(cleanup,"native cleanup signal")
 var gentle_data:=Asset.build()
 var gentle:=Drop.new()
 world.add_child(gentle)
 check(gentle.configure("piano",gentle_data.art,gentle_data.shape,null,gentle_data.fragments),"second untouched piano configured")
 gentle.position=Vector3(8,.20,0)
 gentle.material_impact.connect(func(kind,speed,mass,energy,at,broke): print("GENTLE IMPACT ",speed," ",energy," ",broke);gentle_hit=true;gentle_broke=broke)
 for i in 120:
  if gentle_hit:break
  await physics_frame
 check(gentle_hit and not gentle_broke and gentle.pieces.is_empty(),"low-energy native impact preserves intact piano")
 print("TOTAL ",checks-fails,"/",checks)
 quit(0 if fails==0 else 1)
