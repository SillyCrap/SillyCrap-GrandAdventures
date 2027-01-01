extends SceneTree
## Scoped GPU render of actual MonkPlace old trees and material. Freeze only
## shader TIME with a test-only duplicate, preserving the exact vertex code.
var passed:=0
var failed:=0
var view:SubViewport
var camera:Camera3D
var world:Node3D
var fixed:Dictionary={}
var files:=0
var images:Dictionary={}
var out:String
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 if ok:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func hold_time(m:ShaderMaterial,time:float)->ShaderMaterial:
 if not fixed.has(m):
  var n:=m.duplicate() as ShaderMaterial
  var shader:=Shader.new()
  var code:=m.shader.code.replace("TIME","qa_time")
  code=code.replace("void vertex()","uniform float qa_time = 0.0;\nvoid vertex()")
  shader.code=code;n.shader=shader;fixed[m]=n
 var mat:ShaderMaterial=fixed[m]
 mat.set_shader_parameter("qa_time",time)
 return mat
func capture(label:String)->void:
 await process_frame
 await RenderingServer.frame_post_draw
 var im:=view.get_texture().get_image()
 if im and im.save_png(out.path_join(label+".png"))==OK:files+=1;images[label]=im
func silhouette_delta(base:Image,shot:Image)->Vector2i:
 var count:=0;var changed:=0;var bg:=base.get_pixel(0,0)
 for y in base.get_height():
  for x in base.get_width():
   var a:=base.get_pixel(x,y);var b:=shot.get_pixel(x,y)
   if a==bg and b!=bg:count+=1
   if a!=b:changed+=1
 return Vector2i(count,changed)
func run():
 if DisplayServer.get_name()=="headless":quit(2);return
 out=OS.get_environment("MONK_QA_OUT")
 view=SubViewport.new();view.size=Vector2i(900,600);view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(view)
 world=Node3D.new();view.add_child(world)
 var place=load("res://scripts/world/monk_place.gd").new();place.process_mode=Node.PROCESS_MODE_DISABLED;world.add_child(place);place._old_ones()
 check(place.made.trees.size()==12,"actual original authored Monk Place 12 ancient tree placements")
 var tree:Node3D=place.made.trees[0]
 var selected:Array=[place.made.trees[0],place.made.trees[1]]
 # Keep both original gold and green trees (the user reported these colors).
 for t in place.made.trees:t.visible=t in selected
 var seen:=0
 var cfg:=0
 for t in place.made.trees:
  for part in t.get_children():
   if part is MultiMeshInstance3D:
    var m:=part.material_override as ShaderMaterial
    seen+=1
    if m.get_shader_parameter("branch_motion_radius")==2.4:cfg+=1
    part.material_override=hold_time(m,0.0)
    if t in selected:print("ACTUAL GPU instance ",t.name," ",part.multimesh.get_instance_custom_data(0)," mesh ",part.multimesh.mesh.get_aabb())
 print("ANCIENT_CONFIG ",cfg,"/",seen)
 check(seen==48,"all original near and far crowns and twig meshes")
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.56,.68,.79);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.92,.95,1.);env.environment.ambient_light_energy=.7;world.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-36,-48,0);sun.light_energy=1.5;world.add_child(sun)
 camera=Camera3D.new();camera.fov=62;camera.current=true;world.add_child(camera)
 var at:Vector3=(selected[0].global_position+selected[1].global_position)*.5+Vector3.UP*5
 camera.global_position=at+Vector3(4,7,30);camera.look_at(at)
 # Exact rest, then actual shader with real game global wind profile.
 var wind_node=root.get_node("Wind")
 wind_node.process_mode=Node.PROCESS_MODE_DISABLED
 RenderingServer.global_shader_parameter_set("asset_physics_enabled",false)
 await capture("rest")
 var max_time:=0.
 var best:=0.
 var best_wind:=Vector3.ZERO
 for i in 400:
  var time:=float(i)*.25
  wind_node.power=2.2;wind_node.t=time
  wind_node._step(0.)
  var local:float=wind_node.current.length()*wind_node.local_exposure(tree.global_position,time)
  if local>best:best=local;max_time=time;best_wind=wind_node.current*.28
 print("ACTUAL authored root strongest sampled legal blizzard wind ",best," at time ",max_time," global ",best_wind)
 RenderingServer.global_shader_parameter_set("asset_physics_enabled",true)
 RenderingServer.global_shader_parameter_set("wind",best_wind)
 for mat in fixed.values():mat.set_shader_parameter("qa_time",max_time)
 await capture("gust")
 # A second phase with same genuine wind; this is a deterministic animation test.
 for mat in fixed.values():mat.set_shader_parameter("qa_time",max_time+.35)
 await capture("gust2")
 RenderingServer.global_shader_parameter_set("asset_physics_enabled",false)
 await capture("rest-after")
 check(files==4,"actual software renderer captured rest/gust/phase/rest")
 if files==4:
  var a:=silhouette_delta(images.rest,images.gust);var b:=silhouette_delta(images.rest,images.gust2)
  var c:=silhouette_delta(images.gust,images.gust2)
  var d:=silhouette_delta(images.rest,images["rest-after"])
  print("SILHOUETTE newly occupied pixels and changed pixels ",a," ",b," phase ",c," reset ",d)
  check(a.x<6000 and b.x<6000,"legal gust does not stretch ancient canopy far beyond its authored silhouette")
  check(c.y>1000,"wind still moves original leaves")
  check(d.y==0,"physics off restores exact rest shape")
 print("MONK WIND RENDER ",passed,"/",passed+failed," renderer ",RenderingServer.get_current_rendering_method())
 world.free();view.queue_free();quit(1 if failed else 0)
