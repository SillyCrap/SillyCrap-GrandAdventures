extends RefCounted
## Cross a moving subject's immediate travel path, not its camera or P1.
## World adapter supplies an authoritative snowy floor and sanctuary predicate.
## A route is a fixed set of supported waypoints; no homing or teleport.
const STEP:=.40
const MIN_NORMAL:=.86
const MAX_RISE:=.32
const SPEED:=5.4
const MIN_TRAVEL:=1.6

static func choose(space:PhysicsDirectSpaceState3D,at:Vector3,travel:Vector3,bounds:Rect2,ground:Callable,allowed:Callable,exclude:Array[RID],radius:float,height:float,side_first:float)->Dictionary:
 if space==null or not at.is_finite() or not travel.is_finite() or not is_finite(radius) or not is_finite(height):return {}
 if radius<.12 or radius>.55 or height<radius*2. or height>1.35:return {}
 var flat:=travel.slide(Vector3.UP)
 if flat.length()<MIN_TRAVEL or flat.length()>18.:return {}
 var forward:=flat.normalized()
 var side:=Vector3(-forward.z,0.,forward.x)*(-1. if side_first<0. else 1.)
 var dist:=clampf(flat.length()*.55+4.,5.,10.5)
 for ahead:float in [dist,dist*.85,dist*.70]:
  if ahead<3.6:continue
  for cross:float in [3.6,3.0,2.55]:
   for sign_:float in [1.,-1.]:
    var begin:=at+forward*ahead+side*cross*sign_
    var end:=at+forward*ahead-side*cross*sign_
    # Plan each endpoint on the actual grade. A projected flat plane at the
    # mover's original height rejected a physically valid sloping road even
    # though every native footprint was continuous. Reject large height jumps
    # and retain all original per-point/sweep tests.
    var hit_a:Variant=ground.call(begin)
    var hit_b:Variant=ground.call(end)
    if not hit_a is Dictionary or not hit_b is Dictionary or hit_a.is_empty() or hit_b.is_empty():continue
    if not hit_a.get("position") is Vector3 or not hit_b.get("position") is Vector3:continue
    if not hit_a.position.is_finite() or not hit_b.position.is_finite():continue
    var rise_limit:=.65*sqrt(ahead*ahead+cross*cross)
    if absf(hit_a.position.y-at.y)>rise_limit or absf(hit_b.position.y-at.y)>rise_limit:continue
    begin=hit_a.position;end=hit_b.position
    var path:=certify(space,begin,end,bounds,ground,allowed,exclude,radius,height)
    if not path.is_empty():return {"points":path,"forward":forward,"speed":SPEED,"bounds":bounds}
 return {}

static func certify(space:PhysicsDirectSpaceState3D,begin:Vector3,end:Vector3,bounds:Rect2,ground:Callable,allowed:Callable,exclude:Array[RID],radius:float,height:float)->PackedVector3Array:
 var path:=PackedVector3Array()
 var flat:=(end-begin).slide(Vector3.UP)
 if flat.length()<4.8 or flat.length()>8.0 or not begin.is_finite() or not end.is_finite():return path
 var lateral:=flat.normalized().cross(Vector3.UP)
 var shape:=CapsuleShape3D.new();shape.radius=radius;shape.height=height
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8;q.exclude=exclude
 var last:=Vector3.INF
 var n:=ceili(flat.length()/STEP)
 for i in range(n+1):
  var pos:=begin.lerp(end,float(i)/n)
  var grounded:=sample(pos,bounds,ground,allowed,lateral,radius)
  if not grounded.is_finite():return PackedVector3Array()
  if last.is_finite() and absf(grounded.y-last.y)>MAX_RISE:return PackedVector3Array()
  var ctr:=grounded+Vector3.UP*(height*.5+.08)
  q.transform=Transform3D(Basis.IDENTITY,ctr);q.motion=Vector3.ZERO
  if not space.intersect_shape(q,1).is_empty():return PackedVector3Array()
  if last.is_finite():
   var prior:=last+Vector3.UP*(height*.5+.08)
   q.transform=Transform3D(Basis.IDENTITY,prior);q.motion=ctr-prior
   var sweep:=space.cast_motion(q)
   if sweep.size()<2 or sweep[0]<.995:return PackedVector3Array()
  path.append(grounded);last=grounded
 return path

static func sample(pos:Vector3,bounds:Rect2,ground:Callable,allowed:Callable,lateral:Vector3,radius:float)->Vector3:
 if not pos.is_finite() or not ground.is_valid() or not allowed.is_valid():return Vector3.INF
 var center:=Vector3.INF
 for off:Vector3 in [Vector3.ZERO,lateral*radius,-lateral*radius]:
  var at:=pos+off
  if not bounds.grow(-.08).has_point(Vector2(at.x,at.z)) or not bool(allowed.call(at)):return Vector3.INF
  var hit:Variant=ground.call(at)
  if not hit is Dictionary or hit.is_empty() or not hit.get("position") is Vector3 or not hit.get("normal") is Vector3:return Vector3.INF
  var point:Vector3=hit.position
  if not point.is_finite() or hit.normal.y<MIN_NORMAL or absf(point.y-pos.y)>1.0:return Vector3.INF
  if not bool(allowed.call(point)):return Vector3.INF
  if off==Vector3.ZERO:center=point
  elif absf(point.y-center.y)>.32:return Vector3.INF
 return center
