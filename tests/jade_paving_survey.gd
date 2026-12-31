extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var town=load("res://scripts/world/jade_town.gd")
 var yard=load("res://scripts/world/jade_yard.gd")
 var land=load("res://scripts/world/jade_land.gd")
 var pave=load("res://scripts/buildings/paving.gd")
 var fine=load("res://scripts/visual/how_fine.gd")
 fine.lite=true;fine.handheld=1
 var obj=Node3D.new();root.add_child(obj)
 var ground=land.ground_y
 var streets=town.pave(obj,ground)
 yard.garden_paths(streets,ground)
 obj=streets
 var far_pavers="--far-pavers" in OS.get_cmdline_user_args()
 var far_ground="--far-ground" in OS.get_cmdline_user_args()
 var preview="--preview" in OS.get_cmdline_user_args()
 var body=StaticBody3D.new();body.name="GroundCollision";root.add_child(body)
 var terrain=Node3D.new();root.add_child(terrain)
 var checks=0
 var f=FileAccess.open("user://jade-survey.jsonl",FileAccess.WRITE)
 for route in obj.get_children():
  if not route.find_children("*","CollisionShape3D",true,false).is_empty():
   printerr("FAIL paving acquired physical collider ",route.name);quit(1);return
  checks+=1
  var tri=0
  for m in route.find_children("Far" if far_pavers else "Near","MeshInstance3D",true,false):
   var mesh:Mesh=m.mesh
   for k in mesh.get_surface_count():
    var arr=mesh.surface_get_arrays(k);var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
    for t in range(0,idx.size(),3):
     var a:Vector3=m.global_transform*verts[idx[t]]
     var b:Vector3=m.global_transform*verts[idx[t+1]]
     var c:Vector3=m.global_transform*verts[idx[t+2]]
     var n=(c-a).cross(b-a).normalized()
     if n.y<.6:continue
     f.store_line(JSON.stringify([String(route.name),[a.x,a.y,a.z],[b.x,b.y,b.z],[c.x,c.y,c.z]]));tri+=1
  print("JADE TRI ",route.name," ",tri)
 # Actual underlying near land triangles in town and garden.
 var skin=load("res://scripts/land/skin.gd")
 var l=land.land()
 var q=skin.points(l)
 for cz in range(0,l.g.d-1,skin.CELL):
  for cx in range(0,l.g.w-1,skin.CELL):
   var at:Vector2=l.g.from+Vector2(cx,cz)*l.g.step
   var box=Rect2(at,Vector2.ONE*skin.CELL*l.g.step)
   if not box.intersects(Rect2(-143,-134,45,98)):continue
   var made=skin.cell(l,q,cx,cz)
   if made.is_empty():continue
   if preview:skin.show(terrain,body,made,l.skin(),skin.CELL*l.g.step)
   var mesh:Mesh=made[1 if far_ground else 0];var arr=mesh.surface_get_arrays(0);var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
   for t in range(0,idx.size(),3):
    var a=verts[idx[t]];var b=verts[idx[t+1]];var c=verts[idx[t+2]]
    if (c-a).cross(b-a).normalized().y<.6:continue
    f.store_line(JSON.stringify(["Ground",[a.x,a.y,a.z],[b.x,b.y,b.z],[c.x,c.y,c.z]]))
 f.close()
 print("SURVEY DONE pavers_far=",far_pavers," ground_far=",far_ground,"; NO NEW COLLISION ",checks,"/",checks)
 if preview:await render_views(obj,body,land)
 obj.get_parent().free()
 terrain.free();body.free()
 quit()

func render_views(streets:Node3D,body:Node3D,land)->void:
 root.size=Vector2i(1280,720)
 var env=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.62,.72,.82)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.85,.89,1);env.environment.ambient_light_energy=.76
 root.add_child(env)
 var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-32,0);sun.light_energy=1.25;root.add_child(sun)
 # Authentic market houses adjacent to junction; no other city content.
 var town=load("res://scripts/world/jade_town.gd")
 var maker=load("res://scripts/buildings/building_maker.gd")
 for h in town.HOUSES:
  if h[0] not in ["NoodleShop","Bakery"]:continue
  var o:Dictionary=h[3].duplicate(true);o.place=town.PLACE;o.pieces={"path":"none"}.merged(o.get("pieces",{}),true)
  var at:Vector2=h[1];var turn:=deg_to_rad(float(h[2]));var plan=maker.roll(o)
  var span:Vector2=town._span(maker.plot(plan),at,turn,land.ground_y)
  var y:=lerpf(span.x,span.y,.7)
  if y-span.x>.1:o.legs=maxf(plan.legs,plan.base+y-span.x+.3)
  var building:Node3D=maker.make(o);building.position=Vector3(at.x,y,at.y);building.rotation.y=turn;root.add_child(building)
 var cam=Camera3D.new();root.add_child(cam);cam.current=true;cam.fov=58
 await physics_frame
 var space=body.get_world_3d().direct_space_state
 for q in [Vector2(-119.3,-61.4),Vector2(-110.5,-54.6),Vector2(-119.5,-89.3),Vector2(-116.4,-123.7)]:
  var y:float=land.ground_y(q.x,q.y)
  var ray=PhysicsRayQueryParameters3D.create(Vector3(q.x,y+2,q.y),Vector3(q.x,y-2,q.y))
  var hit=space.intersect_ray(ray)
  if not hit.is_empty():print("FOOTING ",q," ground Delta ",hit.position.y-y," same terrain ",hit.collider==body)
 for shot in [
  ["near",Vector3(-118.6,-28.8,-56.7),Vector3(-119.2,-31.49,-63.5)],
  ["far",Vector3(-118.6,-22.4,-40.0),Vector3(-119.2,-31.49,-63.5)],
  ["square",Vector3(-119.8,-28.7,-86.0),Vector3(-119.6,-31.49,-94.2)]
 ]:
  cam.position=shot[1];cam.look_at(shot[2]);await process_frame;await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://jade-"+shot[0]+".png")

