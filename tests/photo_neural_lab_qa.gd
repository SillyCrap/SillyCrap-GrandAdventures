extends SceneTree
const LAB=preload("res://scripts/visual/photo_neural_lab.gd")
const DATA=preload("res://scripts/visual/photo_neural_data.gd")
var count:=0
var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
 count+=1
 if not ok:bad+=1;printerr("FAIL ",msg)
func frames(n:int):
 for i in n:await process_frame
func vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func run():
 var scene:=Control.new();root.add_child(scene);scene.size=Vector2(720,540)
 var lab:Control=LAB.new();scene.add_child(lab);await frames(2)
 check(lab.viewport!=null and lab.viewport.own_world_3d,"isolated native viewport")
 check(lab.ready_for_neural,"genuine source fixture and neural shader "+lab.error_text)
 if not lab.ready_for_neural:scene.free();quit(1);return
 check(lab.mode==0 and lab.sun.visible,"normal renderer default")
 check(lab.active_weight==null and lab.active_atlases.is_empty() and lab.active_proxy==null,"no neural tensor until opt in")
 check(lab.sky_exact and lab.sky_texture!=null and lab.sky_texture.get_size()==Vector2(1024,512),"genuine shared derived HDR sky")
 var sky:=LAB.load_sky()
 check(sky!=null and LAB.digest(sky.get_data())==DATA.SKY_SHA,"derived HDR panorama chunks exact hash")
 var sky_resource=lab.environment.sky
 var census:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/photo_fixture_census.json"))
 var ids:Dictionary={}
 var max_bounds_error:=0.0;var max_vertex_error:=0.0
 for spec:Dictionary in census.classes:
  var first:=true;var b:=AABB();var points:=PackedVector3Array()
  for entry:Dictionary in lab.entries:
   ids[entry.id]=true
   if entry.id!=int(spec.id):continue
   var mesh:MeshInstance3D=entry.mesh
   var box:=mesh.global_transform*mesh.get_aabb();b=box if first else b.merge(box);first=false
   for surf in mesh.mesh.get_surface_count():
    var verts:PackedVector3Array=mesh.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]
    for v in verts:points.append(LAB.blender_axis(mesh.global_transform*v))
  check(not first and not points.is_empty(),"real asset class "+str(spec.id))
  var teacher_min:=vec(spec.bbox_min);var teacher_max:=vec(spec.bbox_max)
  var mins:=Vector3(b.position.x,-b.end.z,b.position.y);var maxs:=Vector3(b.end.x,-b.position.z,b.end.y)
  max_bounds_error=maxf(max_bounds_error,maxf(mins.distance_to(teacher_min),maxs.distance_to(teacher_max)))
  for sample:Array in spec.samples:
   var v:=vec(sample);var nearest:=INF
   for pv in points:nearest=minf(nearest,v.distance_to(pv))
   max_vertex_error=maxf(max_vertex_error,nearest)
 check(ids.size()==4,"all four real learned classes")
 check(max_bounds_error<.002,"teacher/runtime normalized bounds")
 check(max_vertex_error<.002,"teacher/runtime world-coordinate samples")
 print("Fixture bounds error ",max_bounds_error," vertex correspondence ",max_vertex_error)
 var snow:MeshInstance3D
 for entry:Dictionary in lab.entries:
  if entry.id==4:snow=entry.mesh
 check(snow!=null and snow.mesh is PlaneMesh and snow.mesh.size==Vector2(24,24),"actual 24m teacher plane")
 var a:Array=snow.mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var max_uv_error:=0.0
 for i in vertices.size():
  var p:=LAB.blender_axis(vertices[i])
  var teacher:=Vector2((p.x+12)/24,(p.y+12)/24)
  var actual:=Vector2(uvs[i].x,1-uvs[i].y)
  max_uv_error=maxf(max_uv_error,teacher.distance_to(actual))
 check(max_uv_error<.00001,"exact teacher floor UV convention")
 check(snow.material_override is StandardMaterial3D and snow.material_override.albedo_texture!=null and snow.material_override.normal_texture!=null,"normal mode actual game snow maps")
 print("Floor UV error ",max_uv_error)
 for key in ["full_weights","no_atlas_weights","geometry_weights"]:
  var im:=LAB.load_single(key,Vector2i(97,395));check(im!=null and LAB.digest(im.get_data())==DATA.TENSOR_SHA[key],"actual trained weights "+key)
 for key in ["e_a","e_b","f_a","f_b"]:
  var im:=LAB.load_latent(key);check(im!=null and LAB.digest(im.get_data())==DATA.TENSOR_SHA[key],"lossless learned atlas "+key)
 for state:Dictionary in DATA.PRESETS:
  var im:=LAB.load_single(state.proxy,Vector2i(96,96));check(im!=null and LAB.digest(im.get_data())==DATA.TENSOR_SHA[state.proxy],"paired proxy "+state.proxy)
 check(lab.camera.position.distance_to(LAB.godot_axis(DATA.PRESETS[0].camera))<.00002 and absf(lab.camera.fov-LAB.CAMERA_FOV)<.00002,"exact heldout camera and FOV")
 check(lab.sun.global_basis.z.normalized().distance_to(LAB.godot_axis(DATA.PRESETS[0].light).normalized())<.00002,"exact heldout sunlight direction")
 lab.mode_button.pressed.emit();await frames(2)
 check(lab.mode==1 and not lab.sun.visible and lab.active_atlases.size()==4 and lab.active_proxy!=null and lab.active_weight!=null,"Full true tensor/proxy bindings")
 for entry:Dictionary in lab.entries:
  check(entry.mesh.material_override==entry.shader and entry.shader.get_shader_parameter("weights")==lab.active_weight and entry.shader.get_shader_parameter("proxy_depth")==lab.active_proxy,"actual full shader binding")
 var old_proxy:ImageTexture=lab.active_proxy;lab.next_light()
 check(lab.active_proxy!=null and lab.active_proxy!=old_proxy and lab.preset==1,"paired proxy changes with captured light")
 check(lab.camera.position.distance_to(LAB.godot_axis(DATA.PRESETS[1].camera))<.00002,"exact second camera pair")
 check(lab.sun.global_basis.z.normalized().distance_to(LAB.godot_axis(DATA.PRESETS[1].light).normalized())<.00002,"exact second light")
 old_proxy=lab.active_proxy
 var cam_before:Vector3=lab.camera.position;lab.rotate_view(.35)
 check(lab.camera.position.distance_to(cam_before)>.5 and lab.active_proxy==old_proxy,"true camera rotation, same light proxy")
 lab.albedo_button.pressed.emit();check(lab.show_albedo,"actual learned albedo diagnostic")
 for entry:Dictionary in lab.entries:check(entry.shader.get_shader_parameter("show_albedo")==true,"albedo shader toggled")
 lab.mode_button.pressed.emit();await frames(2)
 check(lab.mode==2 and lab.active_weight!=null and lab.active_atlases.is_empty() and lab.active_proxy==null and not lab.show_albedo,"UV-only distinct network removes atlases/proxy")
 for entry:Dictionary in lab.entries:check(entry.shader.get_shader_parameter("model_mode")==2 and entry.shader.get_shader_parameter("e_a")==null and entry.shader.get_shader_parameter("proxy_depth")==null,"UV-only shader inputs truly released")
 lab.mode_button.pressed.emit()
 check(lab.mode==3 and lab.active_weight!=null and lab.active_atlases.is_empty() and lab.active_proxy==null,"Geometry distinct network removes UV/atlases/proxy")
 for entry:Dictionary in lab.entries:check(entry.shader.get_shader_parameter("model_mode")==3 and entry.shader.get_shader_parameter("e_a")==null,"Geometry shader binding")
 lab.mode_button.pressed.emit()
 check(lab.mode==0 and lab.sun.visible and lab.active_weight==null and lab.active_atlases.is_empty() and lab.active_proxy==null,"exact original fallback releases learned textures")
 for entry:Dictionary in lab.entries:check(entry.mesh.material_override==entry.original and entry.mesh.cast_shadow==entry.cast,"original material and shadow retained")
 check(lab.environment.sky==sky_resource,"same conventional HDR sky in every mode")
 lab.close_requested.connect(func():lab.queue_free())
 var ref:WeakRef=weakref(lab);lab.close_requested.emit();lab=null;await frames(4)
 check(ref.get_ref()==null,"close releases isolated scene")
 print("PHOTO_NEURAL_LAB_RESULT ",count-bad,"/",count)
 scene.queue_free();quit(1 if bad else 0)
