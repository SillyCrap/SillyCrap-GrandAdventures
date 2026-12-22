extends SceneTree
## Render the actual native workshop construction on cropped live terrain.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest)
 root.size=Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/bog-workshop-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run live workshop survey first");quit(3);return
 var data:Dictionary=file.get_var()
 var terrain_script=load("res://scripts/terrain.gd");var terrain=terrain_script.new()
 terrain.heights=data.heights;terrain.w=data.w;terrain.d=data.d;terrain.floors=data.floors
 var source:PackedVector3Array=data.vertices
 var rw:int=(terrain.w-1)*terrain.SUB+1;var step:float=terrain.STEP/terrain.SUB
 terrain_script._cache[str(terrain.floors.hash())]=[null,terrain.heights,terrain.w,terrain.d,source]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-220.-terrain.X0)/step);var i1:=ceili((-140.-terrain.X0)/step)
 var j0:=floori((-139.-terrain.Z0)/step);var j1:=ceili((-46.-terrain.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 var paths=load("res://scripts/paths.gd")
 var glacier=load("res://scripts/glacier_tarn.gd")
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=source[j*rw+i]
   st.set_color(Color(maxf(paths.weight(p.x,p.z),glacier.trail_ink(p.x,p.z)),0.,maxf(paths.lush(p.x,p.z),glacier.bank_cover(p.x,p.z)),paths.thermal(p)));st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var ground:=MeshInstance3D.new();ground.mesh=st.commit();ground.material_override=terrain_script.land_material();terrain.add_child(ground);root.add_child(terrain)
 var bog=load("res://scripts/honey_bog.gd").new()
 bog.y=-32.;root.add_child(bog);bog._bank_hamlet(terrain)
 var house:Node3D=bog.get_node("WillowBankHamlet/WaxWeighHouse")
 if "--legacy" in args:
  var added:Node=house.get_node_or_null("WaxWorkshopGoods")
  if added!=null:house.remove_child(added);added.queue_free()
 if "--context" in args:
  var pool_finish=load("res://scripts/bog_atmosphere.gd").pool_material()
  for i in bog.POOLS.size():
   var pool:Vector3=bog.POOLS[i]
   var shore:PackedFloat32Array=bog._shore_profile(pool,terrain)
   bog._amber_basin(pool,i,pool_finish,shore)
   bog._marsh_shore(pool,i,terrain,shore)
  for i in [4,5,6,7,8,9,10,11]:
   var segment:Array=bog.WALKS[i];bog._boardwalk(segment[0],segment[1])
  bog._bank_groves()
  bog._wetland_groves(terrain)

 if "--populated" in args:
  var folk:=PreviewFolk.new();root.add_child(folk)
  var crew=load("res://scripts/bog_wax_workers.gd").new().build(folk,house);folk.add_child(crew)
  crew.preview=true;crew._set_awake(true)
  for i in crew.workers.size():
   var n=crew.workers[i]
   n.global_position=n.home;n.set_physics_process(false)
   n.rotation.y=0.
   n.model_root.rotation.y=n.facing
   if n.anim.has_animation("act") and i==0:
    n.anim.play("act");n.anim.seek(n.anim.get_animation("act").length*.35,true)

 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#aab3c1")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.42;env.environment.ambient_light_color=Color("#d7d1ba");root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.light_color=Color("#fff0d2");sun.light_energy=.8;sun.rotation_degrees=Vector3(-45,-40,0);sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=54.;cam.far=110.;root.add_child(cam);cam.current=true
 for shot in [["wax-house",Vector3(3.,3.6,7.0),Vector3(0.,1.3,.4)],["wax-counter",Vector3(.65,1.5,2.35),Vector3(-.99,1.35,.15)],["porch-approach",Vector3(0.,1.8,6.2),Vector3(0.,.9,1.8)],["bank-context",Vector3(10.,8.,15.),Vector3(0.,1.2,.3)]]:
  cam.position=house.to_global(shot[1]);cam.look_at(house.to_global(shot[2]))
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(shot[0]+".png"))
  print("BOG WORKSHOP VIEW ",shot[0])
 quit()

class PreviewFolk extends Node3D:
 var main=null
