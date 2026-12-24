extends SceneTree
const SRC="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
func _initialize():run.call_deferred()
func run():
 var node=load(SRC).instantiate();root.add_child(node)
 var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var body:MeshInstance3D;var lids:MeshInstance3D
 for item:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  if item.mesh.get_aabb().size.y>1.5:body=item
  elif item.mesh.get_blend_shape_count()==2:lids=item
 var original=(body.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
 original.albedo_texture=load(SRC.get_base_dir()+"/narrator_daughter_original_albedo.png") as Texture2D
 var variant=load(SRC.get_base_dir()+"/narrator_daughter_face_polished_albedo.png") as Texture2D
 assert(original!=null and variant!=null)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#243442");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.46;root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-26,-15,0);sun.light_energy=.48;root.add_child(sun)
 var camera:=Camera3D.new();root.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.current=true;camera.size=.44
 ap.play("idle");ap.seek(0,true);ap.advance(0)
 for i in body.mesh.get_blend_shape_count():body.set_blend_shape_value(i,0.)
 lids.visible=false
 for shading in ["lit","unlit"]:
  for view in ["front","oblique"]:
   camera.position=Vector3(0,1.60,3) if view=="front" else Vector3(1.3,1.60,3)
   camera.look_at(Vector3(0,1.595,.10))
   for ver in ["original","trial"]:
    var mat=original.duplicate() as StandardMaterial3D
    if ver=="trial":mat.albedo_texture=variant
    if shading=="unlit":mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    body.set_surface_override_material(0,mat)
    await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://frames/albedo_%s_%s_%s.png"%[shading,view,ver])
 print("native source texture compare 8 frames");quit()
