extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var scene=Node3D.new();root.add_child(scene)
 var site=load("res://scripts/story/niu_mirror_lantern_site.gd").new();site.position=Vector3(1800.,50.,1800.);scene.add_child(site);site.build()
 var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(1),"p1_");scene.add_child(p);p.set_physics_process(false);p.global_position=Vector3(0.,100.,0.)
 await physics_frame;await physics_frame
 var sp=scene.get_world_3d().direct_space_state
 print("ACTUAL PET SHAPE ",p.col.shape," offset ",p.col.global_position-p.global_position," shape ",p.col.shape.size)
 var actual=Vector2(-25.61438,-11.89908)
 var valid=[]
 for i in range(-8,9):
  for j in range(-8,9):
   var at:Vector2=actual+Vector2(i,j)*.45
   if actual.distance_to(at)>3.:continue
   var pos=site.to_global(Vector3(at.x,site.ground_y(at.x,at.y),at.y))
   var hit=sp.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP,pos-Vector3.UP*1.25,1,[p.get_rid()]))
   if hit.is_empty() or hit.collider!=site.native_ground or hit.normal.y<.76:
    if i==0 and j==0:print("EXACT MIRROR FLOOR FAIL ",hit)
    continue
   var half=p.col.shape.size*.5
   var hi:float=hit.position.y;var lo:float=hi;var all_feet=true
   for x:float in [-half.x,0.,half.x]:
    for z:float in [-half.z,0.,half.z]:
     var offset=p.col.global_basis*Vector3(x,0.,z)
     var foot=hit.position+offset.slide(Vector3.UP)
     var f=sp.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.5,foot-Vector3.UP*.55,1,[p.get_rid()]))
     if f.is_empty() or f.collider!=site.native_ground or f.normal.y<.76:all_feet=false;continue
     hi=maxf(hi,f.position.y);lo=minf(lo,f.position.y)
   if not all_feet or hi-lo>.34:continue
   var target=Vector3(hit.position.x,hi+.065,hit.position.z)
   var q=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=1|8|(1<<22);q.exclude=[p.get_rid()];q.transform=p.col.global_transform;q.transform.origin+=target-p.global_position
   var hits=sp.intersect_shape(q,5)
   if i==0 and j==0:print("EXACT MIRROR BODY ",target," support ",hit.normal," overlaps ",hits)
   if hits.is_empty():valid.append([actual.distance_to(at),at,target])
 valid.sort_custom(func(a,b):return a[0]<b[0])
 print("NIU COUNTERPART VALID ",valid.size()," FIRST ",valid.slice(0,10))
 scene.queue_free();await process_frame
 quit(0 if valid.size()>0 else 1)
