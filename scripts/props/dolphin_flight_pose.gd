extends RefCounted
## Imported Seraphic and Angelwing use +Z nose, +Y up. Across 81 original fly poses their jaw-to-fluke axis averages 15.3 degrees nose-up. Apply a visual-only forward trim about an authored attachment pivot; don't rotate passenger authority.
const TRIM := 0.2670353756
const MAX_GRADE := 0.30

static func trim_for_phase(phase:float)->float:
 return smoothstep(.10,.26,phase)*(1.0-smoothstep(.74,.90,phase))

static func model_pose(origin:Vector3,scale_:float,yaw:float,weight:float,pivot:Vector3)->Transform3D:
 var rest:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_)
 var leaned:=rest*Basis(Vector3.RIGHT,TRIM*clampf(weight,0.0,1.0))
 return Transform3D(leaned,origin+rest*pivot-leaned*pivot)

## Wrapper's -Z faces travel; imported model gets model yaw PI. Use actual grade, bounded to a gentle climb/dive, never the offset between nominal altitude and the moving animal.
static func course(tangent:Vector3,fallback:Vector3,bank:float)->Basis:
 var flat:=tangent.slide(Vector3.UP)
 var grade:=atan2(tangent.y,flat.length())
 if flat.length_squared()<.000001:
  flat=fallback.slide(Vector3.UP)
  grade=0.0
 if flat.length_squared()<.000001:flat=Vector3.FORWARD
 grade=clampf(grade,-MAX_GRADE,MAX_GRADE)
 var forward:=flat.normalized()*cos(grade)+Vector3.UP*sin(grade)
 return Basis.looking_at(forward,Vector3.UP).rotated(forward,-clampf(bank,-.30,.30))

static func travel_delta(now:Vector3,previous:Vector3,fallback:Vector3,dt:float)->Vector3:
 var move:=now-previous
 return move if dt>0.0 and move.length_squared()>0.000001 and move.length_squared()<2500.0 else fallback
