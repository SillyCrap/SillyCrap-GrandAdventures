extends SceneTree
func _initialize():run.call_deferred()
func run():
 var p="res://assets/models/folk/jui_herder.glb"
 var uid=ResourceLoader.get_resource_uid(p);print("UID ",ResourceUID.id_to_text(uid))
 assert(ResourceUID.id_to_text(uid)=="uid://ddkkm4bit3pgm")
 var packed=load(p) as PackedScene
 assert(packed!=null);var n=packed.instantiate();root.add_child(n)
 var s=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var m=n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 assert(s.get_bone_count()==26 and m.mesh.get_surface_count()==2)
 var mat=m.mesh.surface_get_material(1) as BaseMaterial3D
 assert(mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null)
 print("IMPORTED actual editor resource ",s.get_bone_count()," bones, ",m.mesh.get_surface_count()," surfaces, pupil maps ",mat.albedo_texture.get_size()," ",mat.normal_texture.get_size()," ",mat.roughness_texture.get_size())
 assert(mat.albedo_texture.get_width()==512 and mat.albedo_texture.get_height()==512)
 n.free();quit()
