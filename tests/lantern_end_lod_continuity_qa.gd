extends SceneTree
## Authored end path + rail: same original near geometry through desktop
## LOD switch, all other siblings, collisions, distance and shadow unchanged.
## Run --headless for mesh/property proof; real renderer for terrain depth.
var failed:=0
var checked:=0
var cam:Camera3D
var extra_triangles:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checked+=1
 if not ok:failed+=1
 print("LANTERN END ","PASS " if ok else "FAIL ",label)
func count_triangles(mesh:Mesh)->int:
 var n:=0
 for i in mesh.get_surface_count():
  var count:int=mesh.surface_get_array_index_len(i)
  n+=count/3 if count>0 else mesh.surface_get_array_len(i)/3
 return n
func collision_sig(owner:Node3D)->Array:
 var out:Array=[]
 for n:CollisionShape3D in owner.find_children("*","CollisionShape3D",true,false):
  var row:Array=[owner.global_transform.affine_inverse()*n.global_transform,n.shape.get_class(),n.disabled]
  if n.shape is BoxShape3D:row.append(n.shape.size)
  elif n.shape is ConvexPolygonShape3D:row.append(n.shape.points)
  elif n.shape is ConcavePolygonShape3D:row.append(n.shape.get_faces())
  out.append(row)
 return out
func pair(actual:Node3D,ref:Node3D,retain:bool,label:String)->void:
 var n:=actual.get_node("Near") as MeshInstance3D;var f:=actual.get_node("Far") as MeshInstance3D
 var rn:=ref.get_node("Near") as MeshInstance3D;var rf:=ref.get_node("Far") as MeshInstance3D
 var original:=n.mesh==rn.mesh and n.material_override==rn.material_override and f.material_override==rf.material_override
 check(original and actual.transform.is_equal_approx(ref.transform),label+" exact original near mesh/material/placement")
 check(n.visibility_range_end==rn.visibility_range_end and f.visibility_range_begin==rf.visibility_range_begin and f.visibility_range_end==rf.visibility_range_end and n.custom_aabb.is_equal_approx(rn.custom_aabb) and f.custom_aabb.is_equal_approx(rf.custom_aabb) and n.cast_shadow==rn.cast_shadow and f.cast_shadow==rf.cast_shadow,label+" original ranges/bounds/shadows")
 check(collision_sig(actual)==collision_sig(ref),label+" original physical shape descriptors")
 check(f.mesh==(n.mesh if retain else rf.mesh),label+" exact targeted far silhouette, otherwise original far")
 var delta:=count_triangles(f.mesh)-count_triangles(rf.mesh);extra_triangles+=delta
 print("LANTERN END TRI ",label," baseline_far=",count_triangles(rf.mesh)," candidate_far=",count_triangles(f.mesh)," added=",delta)
func paint(color:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=color;return m
func image()->Image:
 await process_frame;await RenderingServer.frame_post_draw;await process_frame;await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);return im
func colors(im:Image)->Vector2i:
 var r:=0;var g:=0;var d:=im.get_data()
 for i in range(0,d.size(),3):
  if d[i]>100 and d[i]>d[i+1]*1.6 and d[i]>d[i+2]*1.6:r+=1
  elif d[i+1]>100 and d[i+1]>d[i]*1.6 and d[i+1]>d[i+2]*1.6:g+=1
 return Vector2i(r,g)
func render_pair(owner:Node3D,label:String)->void:
 var n:=owner.get_node("Near") as MeshInstance3D;var f:=owner.get_node("Far") as MeshInstance3D
 var old_n:=n.material_override;var old_f:=f.material_override;n.material_override=paint(Color.RED);f.material_override=paint(Color.GREEN)
 var center:=n.global_transform*n.custom_aabb.get_center();var cutoff:=n.visibility_range_end
 for way in [Vector3(0,.038,-1).normalized(),Vector3(.4,.06,-1).normalized(),Vector3(-.4,.06,-1).normalized()]:
  cam.global_position=center+way*(cutoff-.005);cam.look_at(center);var before:=colors(await image())
  cam.global_position=center+way*(cutoff+.005);cam.look_at(center);var after:=colors(await image())
  var difference:=absf(before.x-after.y)/maxf(before.x,1.)
  print("LANTERN END TERRAIN PIXELS ",label," ",way," ",before," -> ",after," delta=",difference)
  check(before.x>100 and after.y>100 and before.y==0 and after.x==0 and difference<.035,label+" continuous rendered silhouette at original LOD cutover")
 n.material_override=old_n;f.material_override=old_f
func run()->void:
 var mobile:=OS.get_cmdline_user_args().has("--mobile-scope")
 var render:=OS.get_cmdline_user_args().has("--render-scope")
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile;fine.handheld=int(mobile)
 var land=load("res://scripts/world/lantern_land.gd");var town=load("res://scripts/world/lantern_town.gd");var yard=load("res://scripts/world/lantern_yard.gd");var pave=load("res://scripts/buildings/paving.gd");var maker=load("res://scripts/buildings/building_maker.gd")
 var scene:=Node3D.new();root.add_child(scene)
 var before:=Node3D.new();scene.add_child(before)
 var scope:=Node3D.new();scene.add_child(scope)
 var on:=func(p:Vector2,up:=0.):return Vector3(p.x,land.ground_y(p.x,p.y)+up,p.y)
 var ref_street:Node3D=pave.street(before,town.CANAL_STREET,6.6,land.ground_y,{"name":"CanalStreet","seed":2,"size":.72,"place":town.CLEARED,"missing":.03})
 var ref_rails:=Node3D.new();before.add_child(ref_rails)
 for q in yard.RAILS:maker.fence(ref_rails,PackedVector3Array([on.call(q[0],-.06),on.call(q[1],-.06)]),"rails","",.95,{"style":"workshop","place":yard.PLACE,"seed":6})
 var street:Node3D
 var rails:=Node3D.new();scope.add_child(rails)
 if town.has_method("_canal_street"):street=town._canal_street(scope,land.ground_y)
 else:street=pave.street(scope,town.CANAL_STREET,6.6,land.ground_y,{"name":"CanalStreet","seed":2,"size":.72,"place":town.CLEARED,"missing":.03})
 if yard.has_method("_canal_rails"):yard._canal_rails(rails,on)
 else:
  for q in yard.RAILS:maker.fence(rails,PackedVector3Array([on.call(q[0],-.06),on.call(q[1],-.06)]),"rails","",.95,{"style":"workshop","place":yard.PLACE,"seed":6})
 check(street.get_child_count()==3 and ref_street.get_child_count()==3 and rails.get_child_count()==ref_rails.get_child_count(),"actual authored chunks and rails retained")
 for i in street.get_child_count():pair(street.get_child(i),ref_street.get_child(i),not mobile and i==street.get_child_count()-1,"CanalStreet chunk "+str(i))
 for i in rails.get_child_count():pair(rails.get_child(i),ref_rails.get_child(i),not mobile and i==rails.get_child_count()-1,"Canal rail "+str(i))
 check(extra_triangles==0 if mobile else extra_triangles>0 and extra_triangles<10000,"only bounded scoped desktop far detail cost")
 print("LANTERN END ADDED FAR TRIANGLES ",extra_triangles," mobile=",mobile)
 before.free()
 if render and not mobile:
  root.size=Vector2i(960,540)
  var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.005,.005,.005);env.environment=e;scene.add_child(env)
  var terrain:=Node3D.new();scene.add_child(terrain);var body:=StaticBody3D.new();terrain.add_child(body)
  var skin=load("res://scripts/land/skin.gd");var l=land.land();var points=skin.points(l)
  for cz in range(0,l.g.d-1,skin.CELL):
   for cx in range(0,l.g.w-1,skin.CELL):
    var pt:Vector2=l.g.from+Vector2(cx,cz)*l.g.step
    if not Rect2(pt,Vector2.ONE*skin.CELL*l.g.step).intersects(Rect2(-25,-5,50,80)):continue
    var made:Array=skin.cell(l,points,cx,cz)
    if not made.is_empty():skin.show(terrain,body,made,paint(Color(.025,.025,.025)),skin.CELL*l.g.step)
  load("res://scripts/world_budget.gd").tidy(scope,false)
  cam=Camera3D.new();cam.fov=35.;cam.far=500.;scene.add_child(cam);cam.current=true
  rails.visible=false
  for n in street.get_children():n.visible=false
  street.get_child(-1).visible=true;await render_pair(street.get_child(-1),"CanalStreet end")
  street.visible=false;rails.visible=true
  for n in rails.get_children():n.visible=false
  rails.get_child(-1).visible=true;await render_pair(rails.get_child(-1),"terminal canal rail")
 print("LANTERN END SUMMARY ",checked-failed,"/",checked)
 scene.free();await process_frame;quit(1 if failed else 0)
