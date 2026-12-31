extends Node
func _ready()->void:
 const PATH:="res://assets/models/dungeons/hidden_paifang/compact_paifang_geometry.json"
 var doc:=GLTFDocument.new();var state:=GLTFState.new();var json:=FileAccess.get_file_as_bytes(PATH)
 var bin:=FileAccess.get_file_as_bytes(PATH.get_base_dir()+"/compact_paifang.bin")
 var err:=doc.append_from_buffer(json,PATH.get_base_dir()+"/",state)
 print("PACK QA export raw json=",json.size()," bin=",bin.size()," direct error=",err)
 var scene:Node3D=doc.generate_scene(state) if err==OK else null
 if scene==null:get_tree().quit(3);return
 var mi:MeshInstance3D=scene.find_children("*","MeshInstance3D",true,false)[0]
 var arrays:=mi.mesh.surface_get_arrays(0)
 print("PACK QA vertices=",arrays[Mesh.ARRAY_VERTEX].size()," triangles=",arrays[Mesh.ARRAY_INDEX].size()/3," material=",mi.mesh.surface_get_material(0).resource_name," texture=",mi.mesh.surface_get_material(0).albedo_texture)
 var good:bool=arrays[Mesh.ARRAY_VERTEX].size()==121913 and arrays[Mesh.ARRAY_INDEX].size()==292908 and mi.mesh.surface_get_material(0).albedo_texture==null
 scene.free();get_tree().quit(0 if good else 4)
