extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
 var s:=load("res://assets/models/folk/carl.glb") as PackedScene
 if s==null:quit(1);return
 var a:=s.instantiate();root.add_child(a)
 var count:=0
 for m:MeshInstance3D in a.find_children("*","MeshInstance3D",true,false):
  for i in m.mesh.get_surface_count():
   var mat:=m.get_active_material(i) as BaseMaterial3D
   if mat==null or not mat.resource_name.contains("Carl_RightEye_AuthenticSourceRepair"):continue
   var paths=[mat.albedo_texture.resource_path,mat.normal_texture.resource_path,mat.roughness_texture.resource_path]
   print(paths," sizes ",mat.albedo_texture.get_size()," ",mat.normal_texture.get_size()," ",mat.roughness_texture.get_size())
   if not paths[0].ends_with("carl_Carl_RightEye_AuthenticPupilProjection.png") or not paths[1].ends_with("carl_Carl_RightEye_OriginalNormalProjection.png") or not paths[2].ends_with("carl_Carl_RightEye_OriginalRoughnessProjection.png"):quit(2);return
   if mat.albedo_texture.get_size()!=Vector2(256,256) or mat.normal_texture.get_size()!=Vector2(256,256) or mat.roughness_texture.get_size()!=Vector2(256,256):quit(3);return
   count+=1
 print("CARL EDITOR-IMPORTED RIGHT EYE ",count," material with all new texture paths")
 quit(int(count!=1))
