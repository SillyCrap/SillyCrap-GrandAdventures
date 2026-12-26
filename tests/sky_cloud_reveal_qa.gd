extends SceneTree
const REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var owner:=Node3D.new();root.add_child(owner)
 var cam:=Camera3D.new();root.add_child(cam);cam.current=true
 await process_frame
 var near:=REVEAL.put(owner,[cam],Vector3(0,0,-30),12.)
 if is_instance_valid(near):printerr("close reveal should be absent");quit(1);return
 var m=REVEAL.put(owner,[cam],Vector3(0,10,-150),20.)
 if not is_instance_valid(m) or not m.mesh is ArrayMesh or not m.material_override is ShaderMaterial:
  printerr("actual cloud asset / shader missing");quit(1);return
 var old=weakref(m)
 var actual=m.mesh.surface_get_array_index_len(0)/3
 print("CLOUD REVEAL exact source mesh triangles=",actual," opacity=",m.material_override.get_shader_parameter("opacity")," box=",m.mesh.get_aabb())
 await create_timer(.95).timeout
 if old.get_ref()!=null:printerr("reveal not released");quit(1);return
 print("CLOUD REVEAL PASS near invisible, real existing sculpted mesh, existing cloud shader, timed release")
 owner.free();cam.free();await process_frame;quit()
