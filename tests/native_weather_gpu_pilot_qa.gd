extends SceneTree
## Uses the original six authored camera effects and Godot's built-in converter.
## A/B in the same viewport layout. No game changes, no save writes.
var checks:=0
var failed:=0
var views:Array[SubViewport]=[]
var cpu_nodes:Array[CPUParticles3D]=[]
var gpu_nodes:Array[GPUParticles3D]=[]
var captions:Array[String]=[]
func _initialize():
 if DisplayServer.get_name()!="headless":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
 run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failed+=1;printerr("NATIVE WEATHER FAIL ",label)
func quantile(sorted:Array[float],p:float)->float:return sorted[mini(sorted.size()-1,int(sorted.size()*p))]
func convert_native(original:CPUParticles3D)->GPUParticles3D:
 var node:=GPUParticles3D.new()
 node.convert_from_particles(original)
 node.transform=original.transform
 node.layers=original.layers
 node.cast_shadow=original.cast_shadow
 node.visibility_aabb=AABB(Vector3(-180,-130,-180),Vector3(360,260,360))
 var pm:=node.process_material as ParticleProcessMaterial
 check(node.amount==original.amount and is_equal_approx(node.lifetime,original.lifetime) and is_equal_approx(node.preprocess,original.preprocess) and node.local_coords==original.local_coords,"native scheduling")
 check(node.get_draw_pass_mesh(0)==original.mesh and node.layers==original.layers and node.transform==original.transform,"original mesh and seat layer")
 check(pm!=null and pm.direction==original.direction and pm.gravity==original.gravity and pm.emission_box_extents==original.emission_box_extents,"native emission, velocity and gravity")
 check(is_equal_approx(pm.initial_velocity_min,original.initial_velocity_min) and is_equal_approx(pm.initial_velocity_max,original.initial_velocity_max) and is_equal_approx(pm.scale_min,original.scale_amount_min) and is_equal_approx(pm.scale_max,original.scale_amount_max),"native original velocity and scale ranges")
 check(pm.particle_flag_align_y==original.particle_flag_align_y,"native velocity alignment")
 check((pm.color_ramp==null and original.color_ramp==null) or (pm.color_ramp is GradientTexture1D and pm.color_ramp.gradient==original.color_ramp),"native lifetime tint gradient")
 return node
func run():
 Engine.max_fps=0
 if DisplayServer.get_name()!="headless":DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var gpu:bool="--gpu" in OS.get_cmdline_user_args()
 var parity_only:bool="--parity-only" in OS.get_cmdline_user_args()
 var n:=1 if parity_only else 5
 var count:=0
 for i in n:
  var viewport:=SubViewport.new()
  viewport.size=Vector2i(480,270);viewport.own_world_3d=true
  viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(viewport);views.append(viewport)
  var rig=load("res://scripts/pet_camera.gd").new();rig.prefix="p%d_"%(i+1)
  rig.cam=Camera3D.new();rig.add_child(rig.cam)
  rig._snowfall()
  rig.cam.position=Vector3(0,2,13);rig.cam.look_at_from_position(rig.cam.position,Vector3(0,4,0),Vector3.UP)
  rig.cam.current=true
  # Identical actual representative gust inputs in both cases.
  rig.wind_fx.spindrift.direction=Vector3(1,.03,0);rig.wind_fx.spindrift.initial_velocity_min=4.5;rig.wind_fx.spindrift.initial_velocity_max=8.5
  rig.wind_fx.billows.direction=Vector3(1,.08,0);rig.wind_fx.billows.initial_velocity_min=3.0;rig.wind_fx.billows.initial_velocity_max=5.0
  rig.wind_fx.air_lines.direction=Vector3(1,.02,0);rig.wind_fx.air_lines.initial_velocity_min=17.;rig.wind_fx.air_lines.initial_velocity_max=24.
  for original:CPUParticles3D in [rig.flakes,rig.haze,rig.glints,rig.wind_fx.spindrift,rig.wind_fx.billows,rig.wind_fx.air_lines]:
   count+=original.amount
   var converted:=convert_native(original)
   if gpu:
    original.get_parent().add_child(converted);original.get_parent().remove_child(original);original.free()
    gpu_nodes.append(converted)
   else:
    converted.free();cpu_nodes.append(original)
  if gpu:
   rig.flakes=null;rig.haze=null;rig.glints=null
   rig.wind_fx.spindrift=null;rig.wind_fx.billows=null;rig.wind_fx.air_lines=null
  rig.set_process(false);rig.set_physics_process(false);rig.wind_fx.set_process(false)
  viewport.add_child(rig)
  rig.cam.current=true
  # A real environment on each view; no actual gameplay assets or saves touched.
  var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color(.12,.18,.25)
  rig.cam.environment=env
 print("NATIVE WEATHER PARITY ",checks-failed,"/",checks," particles=",count," gpu=",gpu," renderer=",RenderingServer.get_current_rendering_method())
 if failed or parity_only:
  for viewport in views:viewport.free()
  quit(int(failed>0));return
 var start:=Time.get_ticks_msec()
 while Time.get_ticks_msec()-start<4000:await process_frame
 var frame:Array[float]=[];var cpu:Array[float]=[]
 var last:=Time.get_ticks_usec()
 start=Time.get_ticks_msec()
 while Time.get_ticks_msec()-start<12000:
  await process_frame
  var now:=Time.get_ticks_usec();frame.append((now-last)/1000.0);last=now
  cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
 frame.sort();cpu.sort()
 print("NATIVE WEATHER BENCH gpu=",gpu," seats=",n," n=",frame.size()," p50_ms=",quantile(frame,.5)," p95_ms=",quantile(frame,.95)," p99_ms=",quantile(frame,.99)," cpu_process_p50_ms=",quantile(cpu,.5)," cpu_process_p95_ms=",quantile(cpu,.95))
 for viewport in views:
  var image:=viewport.get_texture().get_image()
  if image!=null and not image.is_empty():
   var path:="user://native-weather-gpu-%s-%d.png"%["gpu" if gpu else "cpu",views.find(viewport)]
   image.save_png(path)
 for viewport in views:viewport.free()
 quit(0)
