extends SceneTree
## Bake the actual in-game models as static roster portrait cards. Run with the GL renderer and ROSTER_CARDS_OUT.
func _initialize() -> void: run.call_deferred()
func bounds(n:Node3D)->AABB:
 var a:=AABB()
 var has:=false
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var b: AABB=m.global_transform*m.get_aabb()
  a=a.merge(b) if has else b
  has=true
 return a
func light(stage:Node3D,rot:Vector3,color:Color,energy:float)->void:
 var l:=DirectionalLight3D.new()
 l.rotation_degrees=rot
 l.light_color=color
 l.light_energy=energy
 stage.add_child(l)
func run()->void:
 var view:=SubViewport.new()
 view.own_world_3d=true
 view.size=Vector2i(256,256)
 view.transparent_bg=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var stage:=Node3D.new()
 view.add_child(stage)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("#c9daf3")
 env.environment.ambient_light_energy=.72
 stage.add_child(env)
 light(stage,Vector3(-24,-32,0),Color("#fff1df"),1.3)
 light(stage,Vector3(-18,45,0),Color("#b9d8ff"),.55)
 light(stage,Vector3(-30,163,0),Color("#ffc965"),1.15)
 var c:=Camera3D.new()
 c.projection=Camera3D.PROJECTION_ORTHOGONAL
 stage.add_child(c)
 c.make_current()
 var roster=Characters.STARTERS.duplicate()
 roster.append(Characters.SLUG) # Original Golden Ring Slug Meshy asset, only shown once earned.
 for d:Dictionary in roster:
  var path:="res://assets/models/folk/%s.glb"%d.model if d.get("folk",false) else "res://assets/models/%s.glb"%d.model
  var node:Node3D=(load(path) as PackedScene).instantiate()
  stage.add_child(node)
  node.rotation.y=.28
  var b:=bounds(node)
  var mid:=b.get_center()
  var look:=Vector3(mid.x,b.position.y+b.size.y*.57,mid.z)
  c.size=maxf(b.size.y*.98,b.size.x*1.04)
  c.look_at_from_position(look+Vector3(0,.12,b.size.length()*2.0),look)
  for k in 3:
   await process_frame
   await RenderingServer.frame_post_draw
  var img:=view.get_texture().get_image()
  img.resize(192,192,Image.INTERPOLATE_LANCZOS)
  var out:=OS.get_environment("ROSTER_CARDS_OUT").path_join(str(d.model)+".png")
  print("PORTRAIT ",d.name," ",img.save_png(out))
  node.queue_free()
  await process_frame
 quit()
