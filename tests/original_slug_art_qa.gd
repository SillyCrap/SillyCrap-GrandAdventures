extends SceneTree
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);quit(1)
 else: print("PASS ",why)
func run()->void:
 var G=load("res://scripts/honey_slug.gd")
 for grown in [false,true]:
  var s=G.new().build(grown)
  root.add_child(s)
  var mesh_nodes=s.actual.find_children("*","MeshInstance3D",true,false)
  check(mesh_nodes.size()==1,"owner imported mesh only "+str(grown))
  var m=mesh_nodes[0]
  var texture=m.get_active_material(0).get_shader_parameter("original_color")
  check(m.mesh.get_faces().size()>=240000,"preserved high detail triangles "+str(grown))
  check(texture!=null and texture.get_width()==4096 and texture.get_height()==4096,"original 4K color/UV "+str(grown))
  check(absf(m.get_aabb().size.y-1.)<.01 and absf(m.get_aabb().position.y)<.015,"normalized ground and height "+str(grown))
  var original=m.get_aabb()
  s.swig=2.35 if grown else 0.
  s.pose(.5,1.,.8,grown)
  check(s.finishes.size()==1 and absf(s.finishes[0].get_shader_parameter("phase")-.5)<.01,"authentic mesh motion params "+str(grown))
  if grown:
   check(s.elbows.size()==2 and s.swig>0.,"author's baked honey-milk prop motion and gear anchors")
   s.pose(2.4,0.)
   check(s.swig==0.,"milk animation completes")
  else:
   check(s.elbows.size()==0,"normal snail cannot use playable-only arm pose")
  check(original==m.get_aabb(),"stable collision source bounds")
  s.queue_free()
 await process_frame
 print("AUTHENTIC SLUG QA PASS")
 quit()
