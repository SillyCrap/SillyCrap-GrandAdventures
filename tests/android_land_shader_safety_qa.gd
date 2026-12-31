extends SceneTree
var checks:=0
var failed:=0

func check(what:String,good:bool)->void:
 checks+=1
 print("PASS " if good else "FAIL ",what)
 if not good:failed+=1

func _initialize()->void:
 call_deferred("_go")

func _go()->void:
 var ROUTER=load("res://scripts/visual/android_land_shader_safety.gd")
 check("only Android + GLES eligible",ROUTER.eligible(true,&"gl_compatibility") and not ROUTER.eligible(false,&"gl_compatibility") and not ROUTER.eligible(true,&"mobile") and not ROUTER.eligible(true,&"forward_plus"))
 var router=ROUTER.new()
 check("ordinary Linux source doesn't connect",not router.connect_tree(self,false,&"gl_compatibility"))
 check("Android GLES fixture connects",router.connect_tree(self,true,&"gl_compatibility"))
 var maker=load("res://scripts/land/land_maker.gd")
 var land=maker.plan({"seed":4,"form":"hills","size":Vector2(30,30),"high":12.0,"place":"snowfield","climate":true})
 var SKIN=load("res://scripts/land/skin.gd")
 var mat=SKIN.material({"snow":0.5,"green":0.5},"",false,{"climate":true,"paved":0.38})
 var old_shader:Shader=mat.shader
 var old_code:String=old_shader.code
 var before:Dictionary={}
 for p in ROUTER.COMMON+ROUTER.ROCK+ROUTER.LAND:
  before[p]=mat.get_shader_parameter(p)
 var owner:=Node3D.new()
 root.add_child(owner)
 var body:=StaticBody3D.new()
 owner.add_child(body)
 var mesh_pair:Array=SKIN.cell(land,SKIN.points(land),0,0)
 var faces:PackedVector3Array=load("res://scripts/land/collision_faces.gd").extract(mesh_pair[0])
 SKIN.show(owner,body,mesh_pair,mat,24.0)
 check("actual original land Skin material routed",mat.shader.resource_path=="res://shaders/land_android_safe.gdshader")
 check("original cached Shader object/code untouched",old_shader.code==old_code and load("res://shaders/land.gdshader")==old_shader)
 var params_ok:=true
 for p in before:
  if before[p]!=mat.get_shader_parameter(p):
   params_ok=false
   print("parameter mismatch ",p," ",before[p]," ",mat.get_shader_parameter(p))
 check("all original land material parameters retained exactly",params_ok)
 check("actual near+far shared same ShaderMaterial - no copies",owner.get_child(1).material_override==mat and owner.get_child(2).material_override==mat)
 check("original near/far meshes and collision unchanged",owner.get_child(1).mesh==mesh_pair[0] and owner.get_child(2).mesh==mesh_pair[1] and body.get_child(0).shape.get_faces()==faces)
 check("already routed material idempotent",not router.route_material(mat))
 # Exercise the exact production cache publication path with the authored
 # cell data already proved above (not a new package admission or trust key).
 var cached_owner:=Node3D.new()
 var cached_mat=SKIN.material({"snow":0.5},"",false,{})
 var cached_body=load("res://scripts/land/cache/region_cache_context.gd").new().publish_skin(land,cached_owner,{"cells":[mesh_pair]},cached_mat)
 check("cached material stays original while detached",cached_mat.shader==old_shader)
 root.add_child(cached_owner)
 check("real cache publication routed on tree attachment",cached_mat.shader.resource_path=="res://shaders/land_android_safe.gdshader" and cached_owner.get_child(1).mesh==mesh_pair[0] and cached_body.get_child(0).shape.get_faces()==faces)
 check("Boot compiles with runtime-only router",load("res://scripts/boot.gd") is GDScript)
 cached_owner.queue_free()
 var ROCKS=load("res://scripts/land/rocks.gd")
 var rock:ShaderMaterial=ROCKS.paint({"snow":0.6,"wet":0.1,"green":0.2},Color(0.8,0.9,1.0),true)
 var original:Shader=rock.shader
 var rock_data:Dictionary={}
 for p in ROUTER.COMMON+ROUTER.ROCK:rock_data[p]=rock.get_shader_parameter(p)
 var instance:=MultiMeshInstance3D.new()
 instance.material_override=rock
 owner.add_child(instance)
 check("late MultiMesh rock material routed",rock.shader.resource_path=="res://shaders/land_rock_android_safe.gdshader" and original==load("res://shaders/land_rock.gdshader"))
 var rock_ok:=true
 for p in rock_data:rock_ok=rock_ok and rock_data[p]==rock.get_shader_parameter(p)
 check("rock exact original texture/climate/tint parameters retained",rock_ok)
 var white:ShaderMaterial=ROCKS.white()
 var ground=white.get_shader_parameter("ground")
 var snow:=MultiMeshInstance3D.new()
 snow.material_override=white
 owner.add_child(snow)
 check("late snow heap material routed",white.shader.resource_path=="res://shaders/land_snow_android_safe.gdshader" and white.get_shader_parameter("ground")==ground)
 # Actual material registration before tread atlas existed; late binding must still work.
 var tread=load("res://scripts/land/tread.gd").one()
 tread.press(Vector3.ZERO,0.4,0.7)
 check("late native footprints still bind valid pages and bit",mat.get_shader_parameter("trodden")==true and mat.get_shader_parameter("tread_pages")!=null and mat.get_shader_parameter("tread_where")!=null)
 var ordinary:=MeshInstance3D.new()
 var untouched:=StandardMaterial3D.new()
 ordinary.material_override=untouched
 owner.add_child(ordinary)
 check("unrelated materials unaffected",ordinary.material_override==untouched)
 check("startup MSAA handheld override only",ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")==2 and ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d.android")==0)
 # A camera orbit never changes scene or ownership. Headless does NOT prove pixels.
 var camera:=Camera3D.new()
 owner.add_child(camera)
 for i in 36:
  camera.position=Vector3(cos(i*TAU/36.0)*15.0,8.0,sin(i*TAU/36.0)*15.0)
  camera.look_at(Vector3.ZERO)
  await process_frame
 check("36-position camera orbit retains geometry and material identity",owner.get_child(1).mesh==mesh_pair[0] and owner.get_child(1).material_override==mat)
 owner.queue_free()
 await process_frame
 node_added.disconnect(router._node_added)
 router._variants.clear()
 ROCKS._paints.clear()
 ROCKS._white=null
 load("res://scripts/land/tread.gd")._me=null
 print("ANDROID LAND SAFETY QA ",checks-failed,"/",checks," (headless structural; see separate actual renderer fixture)")
 quit(int(failed>0))
