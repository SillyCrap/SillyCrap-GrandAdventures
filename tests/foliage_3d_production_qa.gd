extends SceneTree
func _initialize():
 call_deferred("run")
func run():
 var T=load("res://scripts/terrain.gd")
 var H=load("res://scripts/high_mountain.gd")
 if not T.can_instantiate() or not H.can_instantiate():quit(1);return
 var t=T.new();root.add_child(t)
 var m=BoxMesh.new()
 var xfs=[Transform3D(Basis.IDENTITY,Vector3(0,0,0)),Transform3D(Basis.IDENTITY,Vector3(0,60,0))]
 var a=t._ground_cover(m,xfs,"ActualGroundCover")
 var b=t._pine_grove(m,xfs,"ActualPine")
 var c=t._instances(m,xfs,true)
 var S=load("res://scripts/pine_render_chunks.gd")
 assert(T._foliage_cells_supported())
 assert(S.instance_count(a)==2 and S.instance_count(b)==2 and S.instance_count(c)==2)
 assert(a.get_child_count()==2 and b.get_child_count()==2 and c.get_child_count()==2)
 for leaf in c.get_children():
  assert(leaf.material_override.vertex_color_use_as_albedo and leaf.material_override.diffuse_mode==BaseMaterial3D.DIFFUSE_TOON)
 var km=T.kit_mesh("pines")
 assert(not km.is_empty())
 var real_mesh:Mesh=km[0]
 var real=t._ground_cover(real_mesh,xfs,"ActualPineShader")
 assert(real.get_child_count()==2)
 for i in 2:
  var leaf=real.get_child(i)
  assert(leaf.multimesh.mesh==real_mesh)
  var box=xfs[i]*real_mesh.get_aabb()
  assert(leaf.custom_aabb.encloses(box.grow(S.plant_motion_padding(box,xfs[i].origin))))
 print("Production Terrain foliage entry point: all three routes, fallback material and actual plant shader bounds passed")
 t.queue_free();await process_frame;quit()
