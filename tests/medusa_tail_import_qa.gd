extends SceneTree
func _initialize():run.call_deferred()
func run():
 var path="res://assets/models/folk/medusa.glb";assert(ResourceUID.id_to_text(ResourceLoader.get_resource_uid(path))=="uid://k1lrkdlls5xt")
 var scene=load(path) as PackedScene;assert(scene!=null);var n=scene.instantiate();root.add_child(n)
 var sk=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;assert(sk.get_bone_count()==70)
 for name in ["tail.mid","tail.tip","SerpentJaw.crown.R","SerpentJaw.high.L","SerpentJaw.middle.L","SerpentJaw.outer.R","SerpentJaw.lower.L","SerpentJaw.lower.R"]:
  assert(sk.find_bone(name)>=0)
 var mesh=n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D;assert(mesh.skin!=null and mesh.mesh.get_surface_count()==1)
 var mat=mesh.mesh.surface_get_material(0) as BaseMaterial3D
 assert(mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null)
 var ap=n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 for clip in ["act","fidget","idle","run","walk"]:assert(ap.has_animation(clip))
 print("Native compiled Medusa original UID, 70 controls, six independent snake jaws, all original five clips and three texture maps intact.")
 n.free();quit()
