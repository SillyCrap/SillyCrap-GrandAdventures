extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var helper=load("res://scripts/petrified_guest.gd")
 var material:=StandardMaterial3D.new()
 for row in [["cat_frantic","act",.4],["ram","fidget",.65],["rat","crouch",.55]]:
  var body:=Node3D.new();root.add_child(body)
  var start:=Time.get_ticks_msec()
  if not helper.build(body,row[0],row[1],row[2],1.38,.78,material):
   printerr("Petrified native bake failed ",row[0]);quit(1);return
  await process_frame
  var shell:=body.get_node("StaticPetrifiedGuest")
  if not body.find_children("*","Skeleton3D",true,false).is_empty():
   printerr("Petrified guest still has active skeleton");quit(1);return
  var levels:=0
  for mi:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
   for surface in mi.mesh.get("_surfaces"):
    levels+=surface.get("lods",[]).size()/2
  print("PETRIFIED NATIVE ",row[0]," verts=",shell.get_meta("baked_vertices")," pose=",shell.get_meta("pose_delta")," LODs=",levels," ms=",Time.get_ticks_msec()-start)
  if levels<1:printerr("Petrified asset lacks native static LOD");quit(1);return
  body.queue_free()
 await process_frame;quit(0)
