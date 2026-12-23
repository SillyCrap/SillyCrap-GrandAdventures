extends SceneTree
func _initialize():run.call_deferred()
func take(src:String,dst:String)->PackedScene:
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(src,st)!=OK:return null
 var n=d.generate_scene(st);var p=PackedScene.new();p.pack(n);n.free();p.take_over_path(dst);return p
func run():
 var stage=Node3D.new();root.add_child(stage)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.62;stage.add_child(env)
 for i in 3:
  var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];l.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];l.light_energy=[1.0,.45,.85][i];stage.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=.35;stage.add_child(cam);cam.make_current()
 var p0=take(OS.get_environment("SOURCE"),"res://assets/models/folk/walter_mini_rigged.glb")
 seed(125);var old=load("res://tests/fixtures/mini_flock_baseline.gd").new().build(Vector3.ZERO,[]);stage.add_child(old);old.set_process(false)
 var p1=take(OS.get_environment("CANDIDATE"),"res://assets/models/folk/walter_mini_rigged.glb")
 seed(125);var new=load("res://scripts/props/flock.gd").new().build(Vector3.ZERO,[]);stage.add_child(new);new.set_process(false)
 var pair=[old,new]
 for f in pair:
  for i in range(1,18):f.birds[i].node.visible=false
 for t in 45:
  old._process(1.0/60.0);new._process(1.0/60.0)
  if t not in [8,13,19,26]:continue
  for i in 2:
   old.visible=i==0;new.visible=i==1
   var n:Node3D=pair[i].birds[0].node
   var body:Node3D=n.get_meta("penguin")
   # Actual source Flock model at actual .3 scale, camera close for review.
   var center=body.global_transform*Vector3(0,.50,0)
   var basis=n.global_transform.basis
   cam.look_at_from_position(center+basis.x*.65-Vector3.UP*.48-basis.z*.30,center)
   for k in 2:await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/walter-mini/flight-under-%s-%s.png"%[i,t])
 quit()
