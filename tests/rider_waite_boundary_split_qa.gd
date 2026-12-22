extends SceneTree
## Native GL shader A/B in two simultaneous views of one world. This
## isolates the production membrane's camera-local gating from animated
## scenery. Both viewports use the same actual effect mesh and shader.
func _initialize()->void:call_deferred("run")
func run()->void:
 if DisplayServer.get_name()=="headless":quit(2);return
 var world:=Node3D.new();root.add_child(world)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#91aaca");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.7;root.add_child(env)
 var mesh:=SphereMesh.new();mesh.radius=1.;mesh.height=2.;mesh.radial_segments=80;mesh.rings=44
 var membrane:=MeshInstance3D.new();membrane.mesh=mesh
 var mat:=ShaderMaterial.new();mat.shader=preload("res://shaders/rider_waite_boundary.gdshader");membrane.material_override=mat
 membrane.position=Vector3(0.,13.5,4.);membrane.scale=Vector3(41.,32.5,42.);world.add_child(membrane)
 var panel:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(25,24,16);panel.mesh=box;panel.position=Vector3(0.,12.,-7.);world.add_child(panel)
 var views:Array[SubViewport]=[]
 for i in 2:
  var v:=SubViewport.new();v.size=Vector2i(384,216);v.world_3d=root.world_3d;v.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(v);views.append(v)
  var c:=Camera3D.new();v.add_child(c)
  c.look_at_from_position(Vector3(62.,36.,78.) if i==0 else Vector3(0.,20.,2.),Vector3(0.,18.,2.) if i==0 else Vector3(45.,22.,-8.));c.current=true
 for j in 6:await process_frame
 await RenderingServer.frame_post_draw
 var before:Array[Image]=[]
 for v in views:before.append(v.get_texture().get_image())
 membrane.visible=false
 for j in 3:await process_frame
 await RenderingServer.frame_post_draw
 var changes:Array[int]=[]
 for i in 2:
  var after:=views[i].get_texture().get_image();var n:=0
  for y in after.get_height():
   for x in after.get_width():
    var a:Color=before[i].get_pixel(x,y);var b:Color=after.get_pixel(x,y)
    if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.035:n+=1
  changes.append(n)
 print("RIDER SPLIT BOUNDARY outside changed ",changes[0]," pixels; inside changed ",changes[1])
 quit(0 if changes[0]>1000 and changes[1]==0 else 3)
