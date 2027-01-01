extends "res://tests/club_arcade_pair_scope_qa.gd"
## Actual owner-supplied image in the built club, with the existing arcade
## cabinet collision and hero walking regression inherited below.
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var ground:=LocalMountain.new();world.add_child(ground);ground.build()
 var club=load("res://scripts/boots_pants_club.gd").install(world,ground)
 var poster:MeshInstance3D=club.get_node_or_null("CanItRunStifflesPoster")
 var okay:=is_instance_valid(poster)
 if okay:
  var tex:Texture2D=poster.material_override.albedo_texture
  var q:QuadMesh=poster.mesh
  okay=tex!=null and tex.resource_path=="res://assets/scenery/boots_pants/can_it_run_stiffles.jpg" and tex.get_height()>0 and is_equal_approx(float(tex.get_width())/tex.get_height(),q.size.x/q.size.y)
  okay=okay and poster.position.z>-2.6 and poster.position.z<-2.4 and poster.position.x-q.size.x*.5>31.9 and poster.position.x+q.size.x*.5<35.8
  okay=okay and poster.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and poster.get_child_count()==0
  print("POSTER AUTHENTIC ",tex.resource_path," dimensions=",tex.get_width(),"x",tex.get_height()," display=",q.size," pos=",poster.position)
  for i in 3:await physics_frame
  var ray:=PhysicsRayQueryParameters3D.create(club.to_global(Vector3(33.65,2.03,1.6)),club.to_global(Vector3(33.65,2.03,-2.9)),1)
  var hit=root.world_3d.direct_space_state.intersect_ray(ray)
  okay=okay and not hit.is_empty() and String(hit.collider.name).begins_with("CoatCheckMaze")
  print("POSTER WALL AND SIGHTLINE ",hit.position if not hit.is_empty() else "missing"," collider=",hit.collider.name if not hit.is_empty() else "none")
 print("ARCADE POSTER ","PASS" if okay else "FAIL")
 world.queue_free();await process_frame
 if not okay:quit(1);return
 await super.run()
