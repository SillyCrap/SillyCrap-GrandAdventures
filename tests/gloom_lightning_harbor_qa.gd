extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.w=131;high.d=191;high.heights.resize(high.w*high.d)
 for j in high.d:
  for i in high.w:
   high.heights[j*high.w+i]=high.height_at(-260.+i*4.,-1000.+j*4.)
 var scr=load("res://scripts/gloom_lightning_harbor.gd")
 if scr==null or not scr.can_instantiate():quit(2);return
 var harbor:Node3D=scr.new().build(high)
 root.add_child(harbor)
 await physics_frame
 await physics_frame
 var fail:=0
 var rays:=0
 for x in range(-11,12,2):
  for z in range(-10,11,2):
   var p:=harbor.position+Vector3(x,0,z)
   if high.land_face_y(p.x,p.z)>p.y+.04:fail+=1
   var hit=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p+Vector3.DOWN*.5))
   if hit.is_empty():fail+=1
   rays+=1
 for p:Vector3 in harbor.foundations:
  if p.y>high.land_face_y(p.x,p.z):fail+=1
 var initial:Vector3=harbor._cargo.position
 harbor._age=3.
 harbor._process(.1)
 if harbor._cargo.position.distance_to(initial)<.1:fail+=1
 harbor._age=19.5
 harbor._process(.05)
 if not harbor._bolt.visible:fail+=1
 for i in 20:await physics_frame
 if harbor._bolt.visible:fail+=1
 print("GLOOM LIGHTNING QA deck rays=",rays," supports=",harbor.foundations.size()," failures=",fail)
 harbor.queue_free();high.free()
 var audio:=root.get_node_or_null("Sfx")
 if audio:
  for n in audio.get_children():
   if n is AudioStreamPlayer:n.stop();n.stream=null
 await process_frame
 quit(int(fail>0))
