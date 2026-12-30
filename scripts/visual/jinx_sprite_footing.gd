extends RefCounted
## Small presentation-only contact leash. It never changes the capsule,
## movement speed, ground normal or which actor owns a hit.
const MAX_TRAIL:=.16
const MAX_LEAD:=.045
const FRONT:=.17
const REAR:=-.16
var planted:=Vector3.INF
var foot_offset:=FRONT
var offset:=Vector3.ZERO
var normal:=Vector3.UP
var anchor:=Vector3.ZERO
var supported:=false

func release()->void:
 planted=Vector3.INF

func plant(at:Vector3,front:bool)->void:
 if not at.is_finite():release();return
 planted=at;foot_offset=FRONT if front else REAR

func tick(body_at:Vector3,heading:Vector3,surface:Dictionary,dt:float,permit:bool,pose:int)->void:
 dt=clampf(dt,0.,.1)
 supported=permit and not surface.is_empty() and surface.get("position") is Vector3 and surface.position.is_finite() and surface.get("normal") is Vector3 and surface.normal.is_finite() and surface.normal.y>=.86 and absf(surface.position.y-body_at.y)<=.22
 if not supported:
  release();offset=Vector3.ZERO;normal=Vector3.UP;anchor=body_at;return
 normal=surface.normal.normalized()
 anchor=surface.position
 var forward:=heading.slide(Vector3.UP).normalized()
 if pose==3:release()
 var wanted:=Vector3.ZERO
 if planted.is_finite() and forward.length_squared()>.5:
  var along:=forward.slide(normal).normalized()
  var d:float=planted.distance_to(anchor+forward*foot_offset)
  if d>.95:release() # no stale contact on teleport or turn
  else:
   var drag:=clampf((planted-(anchor+forward*foot_offset)).dot(along),-MAX_TRAIL,MAX_LEAD)
   wanted=along*drag*(.65 if pose==1 else 1.)
 offset=offset.move_toward(wanted,dt*(1.9 if planted.is_finite() else 3.5))
 offset=offset.limit_length(MAX_TRAIL)
 # Small vertical alignment is driven by the real terrain below the actor.
 anchor.y=clampf(anchor.y,body_at.y-.22,body_at.y+.22)

static func projected_right(right:Vector3,n:Vector3)->Vector3:
 if n.y<.86:return right.normalized()
 var rise:=clampf(-n.dot(right)/n.y,-.58,.58)
 return (right+Vector3.UP*rise).normalized()
