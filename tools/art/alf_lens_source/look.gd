extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(1050,820)
 var d=GLTFDocument.new();var g=GLTFState.new()
 assert(d.append_from_file(args[0],g)==OK)
 var model=d.generate_scene(g)
 root.add_child(model)
 var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 var mat=mi.get_active_material(0)
 var stock=mi.mesh
 var bare=load(args[1]) as ArrayMesh
 var report:=[]
 for mesh in [stock,bare]:
  var ar=mesh.surface_get_arrays(0)
  report.append([ar[Mesh.ARRAY_VERTEX].size(),ar[Mesh.ARRAY_INDEX].size()/3])
 print("ALF_NATIVE ",sk.get_bone_count()," ",mi.skin.get_bind_count()," ",report," textures=",mat.albedo_texture.get_size(),"/",mat.normal_texture.get_size(),"/",mat.roughness_texture.get_size())
 var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#4d586a");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e3efff");e.ambient_light_energy=.55
 var we=WorldEnvironment.new();we.environment=e;root.add_child(we)
 for spec in [[Vector3(-32,-24,0),.95],[Vector3(-23,135,0),.6]]:
  var l=DirectionalLight3D.new();l.rotation_degrees=spec[0];l.light_energy=spec[1];root.add_child(l)
 var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;root.add_child(camera);camera.make_current()
 var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 var poses=[["front",Vector3(.015,.810,.265),Vector3(.12,.11,1.),.48],["side",Vector3(.027,.815,.26),Vector3(1.,.10,.74),.53],["rear",Vector3(0,.515,0),Vector3(-1.,.37,-.65),1.21],["jaw",Vector3(.018,.799,.267),Vector3(.31,.024,1),.48],["ears",Vector3(.018,.824,.26),Vector3(.25,.14,1),.48]]
 for kind in [0,1]:
  mi.mesh=bare if kind==1 else stock
  mi.set_surface_override_material(0,mat)
  ap.stop()
  for pose in poses:
   sk.reset_bone_poses()
   if pose[0]=="jaw":bend(sk,"alf_jaw",Vector3.RIGHT,-25.)
   if pose[0]=="ears":
    bend(sk,"alf_ear.L",Vector3.FORWARD,22.0);bend(sk,"alf_ear.R",Vector3.FORWARD,-22.0)
   camera.size=pose[3]
   camera.look_at_from_position(pose[1]+pose[2],pose[1])
   await process_frame
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(args[2]+"/alf-%d-%s.jpg"%[kind,pose[0]],.94)==OK)
   print("FRAME ",kind," ",pose[0])
 quit()
func bend(sk:Skeleton3D, key:String,axis:Vector3,degrees:float):
 var i=sk.find_bone(key)
 var basis=sk.get_bone_global_rest(i).basis.orthonormalized()
 sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(basis.inverse()*axis,deg_to_rad(degrees)))
 sk.force_update_all_bone_transforms()

