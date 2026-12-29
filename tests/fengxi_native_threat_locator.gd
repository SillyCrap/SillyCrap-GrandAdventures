extends RefCounted
## Test-only read of exact currently assigned paused native source clip/time.
## Samples original weighted authored source surface, restores exact pose in
## same frame, and checks genuine current hero shape against native geometry.
static func read(actor:Node,p:Pet,space:PhysicsDirectSpaceState3D,ground:StaticBody3D)->Dictionary:
 if not is_instance_valid(actor) or not is_instance_valid(p) or not is_instance_valid(ground) or actor.motion not in ["","attack"]:return {}
 var heading=(actor.global_basis*Vector3.BACK).slide(Vector3.UP).normalized()
 var old_clip:String=actor.anim.assigned_animation;var old_age:float=actor.anim.current_animation_position
 if old_clip.is_empty() or not actor.anim.has_animation(old_clip):return {}
 actor._pose(actor.roles.attack.clip,1.02)
 var surface=actor.native_tusk_surfaces();var cand:Array=[]
 var half:Vector3=p.col.shape.size*.5
 var reach:float=absf(p.col.global_basis.x.dot(heading))*half.x+absf(p.col.global_basis.z.dot(heading))*half.z
 for name in surface:
  for point:Vector3 in surface[name]:
   if (point-actor.global_position).dot(heading)<.4:continue
   var f=actor._floor_xz(point+heading*reach)
   if f.is_empty():continue
   var pos=point+heading*(reach-.12);var at=Vector3(pos.x,f.position.y,pos.z)
   var q=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=p.collision_mask;q.exclude=[p.get_rid(),ground.get_rid()]
   q.transform=Transform3D(p.col.global_transform.basis,at+p.col.position+Vector3.UP*.035)
   if not space.intersect_shape(q,1).is_empty():continue
   if absf(point.y-(at.y+p.col.position.y))>half.y-.06:continue
   cand.append({"at":at,"surface":point,"name":name,"distance":at.distance_to(p.global_position)})
 actor._pose(old_clip,old_age)
 cand.sort_custom(func(m,n):return m.distance<n.distance)
 return {"threat":cand[0] if not cand.is_empty() else {},"candidate_count":cand.size(),"assigned":old_clip,"time":old_age,"restored":actor.anim.assigned_animation==old_clip and absf(actor.anim.current_animation_position-old_age)<.0001,"heading":heading,"current":actor.anim.current_animation}
static func actual_projected_overlap(p:Pet,point:Vector3,space:PhysicsDirectSpaceState3D)->bool:
 var q=PhysicsShapeQueryParameters3D.new();var s=SphereShape3D.new();s.radius=.045;q.shape=s;q.collision_mask=p.collision_layer;q.transform=Transform3D(Basis.IDENTITY,point)
 for row in space.intersect_shape(q,32):
  if row.collider==p:return true
 return false
