extends SceneTree
## Actual camera/hero and existing weather logic, CPU fallback vs native GPU.
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 print("WEATHER INTEGRATION ","PASS " if ok else "FAIL ",label)
 if not ok:failed+=1
func emitters(c):return [c.flakes,c.haze,c.glints,c.wind_fx.spindrift,c.wind_fx.billows,c.wind_fx.air_lines]
func setup_view(world,p,prefix:String,gpu:bool):
 var vp:=SubViewport.new();vp.size=Vector2i(480,270)
 vp.world_3d=world.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 world.add_child(vp)
 var c=load("res://scripts/pet_camera.gd").new().setup(p,prefix,gpu)
 vp.add_child(c);c.cam.current=true;c.snap()
 c.set_process(false);c.set_physics_process(false);c.wind_fx.set_process(false)
 return c
func compare(cpu,gpu,helper):
 var a:Array=emitters(cpu);var b:Array=emitters(gpu)
 for i in a.size():
  var old:CPUParticles3D=a[i];var now:GPUParticles3D=b[i];var pm:=now.process_material as ParticleProcessMaterial
  check(old.amount==now.amount and old.emitting==now.emitting and is_equal_approx(old.speed_scale,now.speed_scale),"same emission/scheduling "+str(i))
  check((old.direction-pm.direction).length()<.0001 and (old.gravity-pm.gravity).length()<.0001 and is_equal_approx(old.initial_velocity_min,pm.initial_velocity_min) and is_equal_approx(old.initial_velocity_max,pm.initial_velocity_max),"same live wind/gravity "+str(i))
  check(helper.mesh(old)!=null and helper.mesh(now)!=null and old.layers!=now.layers,"separate original seat masks and real mesh "+str(i))
  var m1:=helper.mesh(old).surface_get_material(0) as StandardMaterial3D
  var m2:=helper.mesh(now).surface_get_material(0) as StandardMaterial3D
  check(m1.albedo_color.is_equal_approx(m2.albedo_color),"same live opacity/tints "+str(i))
func run():
 var helper=load("res://scripts/visual/weather_particles.gd")
 var world:=Node3D.new();root.add_child(world);current_scene=world
 var p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");world.add_child(p);p.set_physics_process(false)
 p.position=Vector3(52,32,-98)
 var cpu=setup_view(world,p,"p1_",false);var gpu=setup_view(world,p,"p2_",true)
 check(emitters(cpu).all(func(q):return q is CPUParticles3D),"explicit fallback retains six CPU emitters")
 check(emitters(gpu).all(func(q):return q is GPUParticles3D),"actual standard camera creates six native GPU emitters")
 check(emitters(gpu).reduce(func(total,q):return total+q.amount,0)==1376,"original per-seat particle budget")
 var group=load("res://scripts/game_graphics.gd").SNOW_CASTERS
 check([gpu.flakes,gpu.haze,gpu.glints].all(func(q):return q.is_in_group(group)),"original snow shadow controls preserved")
 var wind=root.get_node("Wind");wind.set_process(false);wind.t=5.5;wind.current=Vector3(4,0,0);wind.gust=.3
 cpu._gusts(.016);gpu._gusts(.016);cpu.wind_fx._process(.016);gpu.wind_fx._process(.016)
 compare(cpu,gpu,helper)
 wind.current=Vector3(20,0,0);wind.gust=1.0
 cpu._gusts(.016);gpu._gusts(.016);cpu.wind_fx._process(.016);gpu.wind_fx._process(.016)
 compare(cpu,gpu,helper)
 p.position=Vector3(0,1,3)
 cpu.snap();gpu.snap()
 cpu._gusts(.016);gpu._gusts(.016);cpu.wind_fx._process(.016);gpu.wind_fx._process(.016)
 compare(cpu,gpu,helper)
 load("res://scripts/mobile_play_budget.gd").trim_camera(cpu)
 check(cpu.haze is CPUParticles3D and cpu.haze.amount==365 and cpu.haze.preprocess==3.5,"existing mobile budget preserved exactly")
 world.queue_free();await process_frame
 print("NATIVE WEATHER INTEGRATION ",checks-failed,"/",checks)
 quit(int(failed>0))
