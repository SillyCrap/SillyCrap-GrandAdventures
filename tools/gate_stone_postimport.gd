@tool
extends EditorScenePostImport
## The two original paifang sources retain all authored PBR maps. Every
## production consumer immediately replaces this exact material via GateStone.
func _post_import(scene: Node) -> Object:
 for mi in scene.find_children("*", "MeshInstance3D", true, false):
  var mesh: Mesh = mi.mesh
  if mesh == null: continue
  for i in mesh.get_surface_count():
   var mat := mesh.surface_get_material(i) as StandardMaterial3D
   if mat == null or mat.resource_name != "HiddenPaifang_BakedStoneSnow": continue
   var stripped := mat.duplicate() as StandardMaterial3D
   stripped.resource_name = mat.resource_name
   stripped.albedo_texture = null
   stripped.normal_texture = null
   stripped.normal_enabled = false
   stripped.roughness_texture = null
   stripped.metallic_texture = null
   mesh.surface_set_material(i, stripped)
 return scene
