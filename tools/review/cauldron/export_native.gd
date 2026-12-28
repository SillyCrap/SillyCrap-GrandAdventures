extends SceneTree
func _initialize():call_deferred("run")
func run():
 var d=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate()
 root.add_child(d)
 await process_frame
 # The snapshot deliberately shows the solved chamber for art review, never
 # awards a receipt. Hide-free export avoids Blender 4.3 unsupported visibility extension.
 for channel in d._channels:channel.show()
 d._gate.position.y=4.5
 var replacement=StandardMaterial3D.new();replacement.resource_name="GoldenFlow_snapshot";replacement.albedo_color=Color("#bc721d");replacement.emission_enabled=true;replacement.emission=Color("#ff9c22");replacement.emission_energy_multiplier=1.0
 var mist_mat=StandardMaterial3D.new();mist_mat.resource_name="Mist_snapshot";mist_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mist_mat.albedo_color=Color(1.0,0.66,0.28,0.09);mist_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 for n in d.find_children("*","MeshInstance3D",true,false):
  if n.material_override is ShaderMaterial:
   n.material_override=mist_mat if n.material_override==d._mist else replacement
 var gltf=GLTFDocument.new();var state=GLTFState.new()
 print("append ",gltf.append_from_scene(d,state))
 print("write ",gltf.write_to_filesystem(state,OS.get_cmdline_user_args()[0]))
 quit()
