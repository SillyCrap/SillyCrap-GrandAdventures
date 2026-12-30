extends RefCounted
## Conservative native sky-column and supported-ground checks. Actual drop
## shape/size comes from the authorized prop provider. No hidden roof spawns,
## unsupported cliffs, private realms or retargeting once the warning appears.
const MASK := 1
const LEAD_SECONDS := .18
const LEAD_LIMIT := 1.35
const MIN_GROUND_NORMAL := .82

static func _floor(space: PhysicsDirectSpaceState3D, at: Vector3, excludes: Array[RID]) -> Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*2.3,MASK,excludes)
 var h:=space.intersect_ray(q)
 if h.is_empty() or h.normal.y<MIN_GROUND_NORMAL or not h.collider is StaticBody3D or h.collider is AnimatableBody3D:
  return {}
 return h

## The size is a conservative world-space footprint including every rotation
## allowed during the short fall. The caller must check ordinary-world,
## authority, cinematic and local-seat eligibility separately.
static func choose(space: PhysicsDirectSpaceState3D, feet: Vector3, velocity: Vector3, size: Vector3, excludes: Array[RID] = [], drop_height := 7.0) -> Dictionary:
 if space==null or not feet.is_finite() or not velocity.is_finite() or not size.is_finite() or not is_finite(drop_height):
  return {}
 if size.x<=0.0 or size.y<=0.0 or size.z<=0.0 or size.x>4.0 or size.y>4.0 or size.z>4.0 or drop_height<4.0 or drop_height>12.0:return {}
 var lead:=velocity.slide(Vector3.UP)*LEAD_SECONDS
 if lead.length()>LEAD_LIMIT:lead=lead.normalized()*LEAD_LIMIT
 var probe:=feet+lead
 var center:=_floor(space,probe,excludes)
 if center.is_empty() or absf(center.position.y-feet.y)>.6:return {}
 var low:float=center.position.y
 var high:float=center.position.y
 var half:=Vector2(size.x,size.z)*.5
 for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
  var h:=_floor(space,probe+Vector3(corner.x*half.x,0,corner.y*half.y),excludes)
  if h.is_empty():return {}
  low=minf(low,h.position.y);high=maxf(high,h.position.y)
 if high-low>.35:return {}
 var at:=Vector3(probe.x,high,probe.z)
 var spawn:=at+Vector3.UP*(drop_height+size.y*.5)
 # Check full falling volume above head height, conservative box over actual
 # prop envelope; ceilings, bridges and boulders block the event.
 var bottom:float=at.y+1.55
 var top:float=spawn.y+size.y*.5+.12
 var shape:=BoxShape3D.new()
 shape.size=Vector3(size.x+.12,top-bottom,size.z+.12)
 if shape.size.y<=.0:return {}
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=shape;query.collision_mask=MASK;query.exclude=excludes
 query.transform=Transform3D(Basis.IDENTITY,Vector3(at.x,(bottom+top)*.5,at.z))
 if not space.intersect_shape(query,1).is_empty():return {}
 return {"ground":at,"spawn":spawn,"footprint":Vector2(size.x,size.z),"lead":lead}

## A captured plan is never retargeted after a shadow/warning is visible.
## Recheck the exact planned column if a moving object or streamed terrain
## has changed. Refuse instead of moving the drop to follow the player.
static func still_clear(space: PhysicsDirectSpaceState3D, plan: Dictionary, size: Vector3, excludes: Array[RID]=[]) -> bool:
 if not plan.has("ground") or not plan.has("spawn") or not plan.ground is Vector3 or not plan.spawn is Vector3:return false
 var height:float=plan.spawn.y-plan.ground.y-size.y*.5
 var checked:=choose(space,plan.ground,Vector3.ZERO,size,excludes,height)
 return not checked.is_empty() and checked.ground.distance_to(plan.ground)<.08 and checked.spawn.distance_to(plan.spawn)<.08
