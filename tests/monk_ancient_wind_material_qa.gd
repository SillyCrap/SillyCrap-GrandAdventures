extends SceneTree
func _initialize():run.call_deferred()
func run():
 var fine=load("res://scripts/visual/how_fine.gd")
 var plant=load("res://scripts/land/plants.gd")
 var ordinary:ShaderMaterial=plant.paint()
 var one:ShaderMaterial=plant.paint_one()
 print("ORDINARY defaults paint=",ordinary.get_shader_parameter("branch_motion_radius")," one=",one.get_shader_parameter("branch_motion_radius")," server=",RenderingServer.shader_get_parameter_default(ordinary.shader.get_rid(),"branch_motion_radius"))
 var place=load("res://scripts/world/monk_place.gd").new();root.add_child(place);place.process_mode=Node.PROCESS_MODE_DISABLED
 fine.lite=false;place._old_ones()
 var near:=0;var far:=0
 for tree in place.made.trees:
  for part in tree.get_children():
   if part is MultiMeshInstance3D:
    var m:ShaderMaterial=part.material_override
    if m.get_shader_parameter("branch_motion_radius")!=2.4:printerr("ANCIENT missing");quit(1);return
    if part.visibility_range_begin>0.:far+=1
    else:near+=1
 print("DESKTOP live near=",near," far=",far)
 for tree in place.made.trees:tree.free()
 fine.lite=true;fine.handheld=1;place._old_ones()
 var mobile:=0
 for tree in place.made.trees:
  for part in tree.get_children():
   if part is MultiMeshInstance3D and part.material_override.get_shader_parameter("branch_motion_radius")==2.4:mobile+=1
 print("MOBILE live only plain=",mobile)
 var vista=place._load_vista()
 if not is_instance_valid(vista):printerr("SIGNED VISTA not accepted");quit(1);return
 var plants:=0;var old:=0
 for part in vista.get_children():
  var m=part.material_override
  if not m is ShaderMaterial and part is MeshInstance3D and part.mesh.get_surface_count()>0:m=part.get_active_material(0)
  if m is ShaderMaterial and m.shader.resource_path.ends_with("land_plant.gdshader"):
   plants+=1
   if m.get_shader_parameter("leaf_rows")==2.:old+=1
 print("SIGNED VISTA nodes=",vista.get_child_count()," plant materials=",plants," old crown materials=",old)
 print("ORDINARY numeric identity ",ordinary.shader.code.contains("branch_motion_radius > 0.0 ? far / sqrt")," default 0.0")
 vista.free();place.free()
 quit(0 if near==24 and far==24 and mobile==24 and old==0 and ordinary.shader.code.contains("uniform float branch_motion_radius = 0.0;") else 1)
