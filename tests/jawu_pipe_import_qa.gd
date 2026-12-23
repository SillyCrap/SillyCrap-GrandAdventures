extends SceneTree
func _initialize():run.call_deferred()
func run():
 var p="res://assets/models/folk/jui_herder.glb";assert(ResourceUID.id_to_text(ResourceLoader.get_resource_uid(p))=="uid://ddkkm4bit3pgm")
 var packed=load(p) as PackedScene;assert(packed!=null);var n=packed.instantiate();root.add_child(n)
 var s=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var pipe=n.find_child("JaWu_Pipe",true,false) as MeshInstance3D
 assert(s.get_bone_count()==27 and pipe!=null and pipe.skin!=null and s.find_bone("pipe.prop")>=0)
 var body=n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 assert(body.mesh.get_surface_count()>=2)
 var mat=body.mesh.surface_get_material(1) as BaseMaterial3D
 assert(mat.albedo_texture!=null and mat.albedo_texture.get_size()==Vector2(512,512))
 var ap=n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 for clip in ["idle","walk","fidget","act","air","crouch","run","special"]:
  var found=false
  for t in ap.get_animation(clip).get_track_count():
   if str(ap.get_animation(clip).track_get_path(t)).ends_with(":pipe.prop"):found=true
  assert(found)
 var driver=preload("res://scripts/visual/jawu_pipe_contact.gd").attach(n,ap)
 assert(driver!=null)
 print("Actual compiled UID and 27 controls, body surfaces ",body.mesh.get_surface_count(),", pipe separate skin and 8 child motion tracks and actual contact modifier preserved.")
 n.free();quit()
