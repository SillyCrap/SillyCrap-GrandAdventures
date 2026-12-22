extends SceneTree
## Actual native Godot terrain triangles and production coliseum geometry,
## not concept artwork. Scoped regional viewport for visual regression.
const P:=preload("res://scripts/pit_coliseum_plan.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(1280,800)
 var h=load("res://scripts/high_mountain.gd").new()
 h.name="HighMountain";root.add_child(h)
 h.w=int((h.X1-h.X0)/4.)+1;h.d=int((h.Z1-h.Z0)/4.)+1
 h.heights.resize(h.w*h.d)
 const X0:=-248.;const X1:=-80.;const Z0:=-772.;const Z1:=-516.
 var cols:=int((X1-X0)/4.)+1;var rows:=int((Z1-Z0)/4.)+1
 var heights:=PackedFloat32Array();heights.resize(cols*rows)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var paths=load("res://scripts/paths.gd")
 var terrain_materials=load("res://scripts/terrain.gd")
 for j in rows:
  for i in cols:
   var x:=X0+i*4.;var z:=Z0+j*4.;var y:float=h.height_at(x,z)
   h.heights[int((z-h.Z0)/4.)*h.w+int((x-h.X0)/4.)]=y
   heights[j*cols+i]=y
   var at:=Vector2(x,z)
   st.set_color(Color(maxf(P.ink(at),paths.weight(x,z)),0.,0.,0.))
   st.add_vertex(Vector3(x,y,z))
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for v in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(v)
 st.generate_normals()
 var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=terrain_materials.land_material();h.add_child(mi)
 var ground:=StaticBody3D.new();ground.name="Ground";h.add_child(ground)
 var hm:=HeightMapShape3D.new();hm.map_width=cols;hm.map_depth=rows;hm.map_data=heights
 var cs:=CollisionShape3D.new();cs.shape=hm;cs.scale=Vector3(4.,1.,4.);ground.add_child(cs)
 ground.position=Vector3((X0+X1)*.5,0.,(Z0+Z1)*.5)
 var pit=load("res://scripts/pit_coliseum.gd").new().build(h);h.add_child(pit)
 for i in 4:await physics_frame
 pit.get_node("HoneyPitSpectators").preview=true
 for i in 28:await process_frame
 # Real seated regional powerups from the actual placement and icon
 # routines. Their exact shelves are the same as the live game.
 var regional=load("res://scripts/regional_power_ups.gd")
 var berries=load("res://scripts/props/power_up.gd")
 var space:PhysicsDirectSpaceState3D=h.get_world_3d().direct_space_state
 for row in regional.SITES:
  if not String(row[0]).begins_with("Pit"):continue
  var at:Vector3=regional._shelf(space,row[2],row[3])
  if not at.is_finite():continue
  var berry=berries.new().build(at,null,row[1]);h.add_child(berry)
  berry.icon.texture=berries.icon_texture(row[1]);berry.icon.pixel_size=.007;berry.icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  berry.icon.position=Vector3.UP*.92;berry.icon.visible=true
 # Actual imported avatars at the fight floor for scale, posed via the
 # same practice-opponent rig builder. No fabricated background/image.
 var sparrer=load("res://scripts/pit_coliseum_sparrer.gd")
 for row in [[Vector3(-164.,109,-646),"ram","Red Sash",Color("#a24329")],[Vector3(-157.,109,-645),"cat_frantic","Blue Whisker",Color("#427c85")],[Vector3(-160.,109,-650),"badger","Golden Bristle",Color("#d1ac55")]]:
  var n=sparrer.new().build(pit,row[0],row[1],row[2],row[3],2.);pit.add_child(n);n.active=false
 var env:=WorldEnvironment.new();var e:=Environment.new();env.environment=e
 var sky:=Sky.new();var sm:=ProceduralSkyMaterial.new();sm.sky_top_color=Color("#88b6d7");sm.sky_horizon_color=Color("#d7e6f1");sm.ground_bottom_color=Color("#9fa9bb");sm.ground_horizon_color=Color("#d7e6f1");sky.sky_material=sm
 e.background_mode=Environment.BG_SKY;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d9e6f5");e.ambient_light_energy=.18
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.tonemap_exposure=.76;e.fog_enabled=true;e.fog_light_color=Color("#c4d4e4");e.fog_density=.002
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-36,0);sun.light_color=Color("#fff2d4");sun.light_energy=.44;sun.shadow_enabled=true;root.add_child(sun)
 var camera:=Camera3D.new();camera.fov=62.;camera.far=240.;camera.near=.65;root.add_child(camera);camera.current=true
 var views:=[["Pit-Coliseum-Native-Overview",Vector3(-197,184,-567),Vector3(-160,142,-646)],
  ["Pit-Coliseum-Native-Entrance",Vector3(-185,139.,-596),Vector3(-152,137,-646)],
  ["Pit-Coliseum-Native-Floor",Vector3(-147,112.5,-634),Vector3(-161,114.5,-650)],
  ["Pit-Coliseum-Native-Grandstand",Vector3(-148.5,117.3,-641.5),Vector3(-176.3,120.5,-650.)],
  ["Pit-Coliseum-Native-Honeycomb-Crest",Vector3(-148.7,117.6,-632.7),Vector3(-160,109.1,-644.)]]
 for view in views:
  camera.position=view[1];camera.look_at(view[2])
  for i in 10:await process_frame
  await RenderingServer.frame_post_draw
  var image:=root.get_texture().get_image()
  var output:=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
  DirAccess.make_dir_recursive_absolute(output)
  var filename:=output.path_join(String(view[0])+".jpg")
  image.save_jpg(filename,.91)
  print("PIT VIEW ",filename," ",image.get_size())
 quit()
