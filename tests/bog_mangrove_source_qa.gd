extends SceneTree
var fail:=0
func ck(v:bool,msg:String)->void:
 print(("PASS " if v else "FAIL ")+msg)
 if not v:fail+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args();var id:=args[0] if args.size()>0 else "mangrove-tree"
 var root_only:=id=="mangrove-stilt-roots"
 var a:=load("res://assets/shared/world_detail/bog_plants/mangrove_tree/"+id+".gltf") as PackedScene
 ck(a!=null,"actual native source PackedScene")
 if a==null:quit(1);return
 var ob:=a.instantiate();root.add_child(ob)
 var meshes:=ob.find_children("*","MeshInstance3D",true,false);var count:=0;var bounds:=AABB();var first:=true
 ck(meshes.size()==(1 if root_only else 4),"original four tree components or exact roots-only selection")
 for mesh in meshes:
  var m:=mesh as MeshInstance3D;var bb:=m.global_transform*m.get_aabb();bounds=bb if first else bounds.merge(bb);first=false
  var tri:=0
  for s in range(m.mesh.get_surface_count()):
   var arr:=m.mesh.surface_get_arrays(s);tri+=arr[Mesh.ARRAY_INDEX].size()/3
   ck(arr[Mesh.ARRAY_TEX_UV].size()==arr[Mesh.ARRAY_VERTEX].size() and arr[Mesh.ARRAY_COLOR].size()==arr[Mesh.ARRAY_VERTEX].size(),"native source UV and color "+str(m.name))
   var mat:=m.mesh.surface_get_material(s) as StandardMaterial3D
   ck(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null,"original bark/leaf source color and normal "+str(m.name))
   var leaf:=str(m.name).contains("leaves")
   if leaf:
    ck(mat.albedo_texture.get_width()==2048 and mat.normal_texture.get_width()==512,"full original leaf mip-level zero")
    ck(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and mat.cull_mode==BaseMaterial3D.CULL_DISABLED,"native source transparent leaf mask")
   else:
    ck(mat.albedo_texture.get_width()==1024 and mat.normal_texture.get_width()==1024,"full original bark mip-level zero")
    ck(absf(mat.roughness-.85)<.02 and absf(mat.metallic)<.01,"original bark roughness and metal factor")
  count+=tri
  print("NODE ",m.name," triangles ",tri," transform ",m.transform," bounds ",bb)
  if str(m.name).contains("stilt_roots"):ck(tri==10284,"exact separate source stilt-root triangle count")
 ck(count==(10284 if root_only else 45786),"all expected source triangles: "+str(count))
 ck(bounds.position.y<0 and bounds.position.y>-.5 and bounds.size.y>(4.8 if root_only else 8.9),"preserved source metric bounds and substrate root sink "+str(bounds))
 ck(ob.find_children("*","CollisionObject3D",true,false).is_empty(),"manual scenery only; no assigned collision")
 if args.has("render"):
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#273447");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.52;root.add_child(env)
  var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-47,-30,0);sun.light_energy=1.8;root.add_child(sun)
  var cam=Camera3D.new();root.add_child(cam);var center=bounds.get_center();var r=bounds.size.length()
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.current=true
  for shot in [["overall",Vector3(1.2,.6,1.7),center,r*.84],["low",Vector3(1.2,.18,1.7),Vector3(center.x,2.2,center.z),7.9],["side",Vector3(-1,.12,.1),Vector3(center.x,2.0,center.z),8.0]]:
   cam.position=shot[2]+shot[1].normalized()*r*1.5;cam.look_at(shot[2]);cam.size=shot[3]
   await process_frame;await process_frame;await RenderingServer.frame_post_draw
   ck(root.get_texture().get_image().save_png("user://"+id+"-"+shot[0]+".png")==OK,"actual native "+shot[0]+" render")
 print("MANGROVE_SOURCE_QA fails=",fail);quit(fail)
