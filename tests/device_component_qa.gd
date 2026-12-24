extends SceneTree
const ROOT="res://assets/models/dimension_capture/device/"
var passes:=0
var fails:=0
func check(ok:bool,label:String)->void:
 if ok:passes+=1
 else:fails+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:call_deferred("run")
func load_item(path:String,triangles:int)->Dictionary:
 var packed=load(ROOT+path) as PackedScene
 check(packed!=null,path+" native scene")
 var n=packed.instantiate() as Node3D
 root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 check(meshes.size()==1,path+" identical single surface")
 var mi=meshes[0] as MeshInstance3D
 var arr=mi.mesh.surface_get_arrays(0)
 check(arr[Mesh.ARRAY_INDEX].size()/3==triangles,path+" exact partition triangles "+str(triangles))
 var material=mi.mesh.surface_get_material(0) as StandardMaterial3D
 check(material.albedo_texture!=null and material.albedo_texture.get_width()==2048 and material.albedo_texture.get_height()==2048,path+" original 2K source texture")
 return {"node":n,"bounds":mi.global_transform*mi.get_aabb(),"triangles":triangles,"texture":material.albedo_texture}
func run()->void:
 var original=load_item("jade_chrono_talisman.gltf",180000)
 var watch=load_item("equipped/jade_chrono_talisman_equipped.gltf",175958)
 var plaque=load_item("equipped/jade_chrono_talisman_plaque.gltf",4042)
 check(watch.triangles+plaque.triangles==original.triangles,"complete original topology partition")
 var a:AABB=watch.bounds;var b:AABB=plaque.bounds;var o:AABB=original.bounds
 var merged=a.merge(b)
 check((merged.position-o.position).length()<.0001 and (merged.size-o.size).length()<.0001,"native complete rest bounding parity")
 var gap=a.position.y-b.end.y
 check(gap>.06 and gap<.065,"exact disconnected plaque gap "+str(gap))
 check(watch.texture.resource_path==plaque.texture.resource_path and watch.texture.resource_path==original.texture.resource_path,"all assets reference same original texture, no duplicates")
 original.node.visible=false
 if "render" in OS.get_cmdline_user_args():
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.5;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-35,-35,0);light.light_energy=1.4;root.add_child(light)
  var cam:=Camera3D.new();root.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.current=true
  for mode in ["equipped","plaque","combined"]:
   watch.node.visible=mode!="plaque";plaque.node.visible=mode!="equipped"
   var bounds=a if mode=="equipped" else b if mode=="plaque" else merged
   var center=bounds.get_center();var radius=bounds.size.length();cam.position=center+Vector3(1.3,.65,1.8).normalized()*radius*1.65;cam.look_at(center);cam.size=radius*1.12
   await process_frame;await process_frame;await RenderingServer.frame_post_draw
   var image=root.get_texture().get_image();check(image.save_png("res://jade_chrono_"+mode+".png")==OK,mode+" actual Godot render saved")
 print("DEVICE_COMPONENT_QA PASS=",passes," FAIL=",fails)
 quit(1 if fails else 0)
