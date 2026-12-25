extends RefCounted
## Default-unwired destination admission building block. Call ONLY for
## authoritative exact owner records, never infer provider from XZ/height.
## Records hold frame-local root points and exact authored floor body(s);
## callers must revalidate just before committing the transition.
const BOX_SIZE := Vector3(1.10,1.70,1.10)
const OFFSETS := [Vector2.ZERO,Vector2(-.44,-.44),Vector2(.44,-.44),Vector2(-.44,.44),Vector2(.44,.44)]
const MASK := 1 | 8

static func check_all(rows:Array,space:PhysicsDirectSpaceState3D)->Dictionary:
 if rows.is_empty() or space==null:return {"allowed":false,"reason":"missing_records","rows":[]}
 var result:Array[Dictionary]=[]
 var seats:={}
 var allowed=true
 for item in rows:
  if not item is Dictionary or not item.get("seat") is int or item.seat<1 or item.seat>5 or seats.has(item.seat):
   return {"allowed":false,"reason":"invalid_seat","rows":[]}
  seats[item.seat]=true
  var row:=check_one(item,space)
  result.append(row)
  allowed=allowed and row.allowed
 return {"allowed":allowed,"reason":"ready" if allowed else "one_or_more_not_ready","rows":result}

static func check_one(record:Dictionary,space:PhysicsDirectSpaceState3D)->Dictionary:
 var result:={"allowed":false,"seat":record.get("seat",0),"reason":"invalid_owner_record","root":Vector3.INF}
 var frame=record.get("frame")
 var bodies=record.get("bodies",[])
 var local=record.get("local_root")
 var stratum=record.get("stratum","")
 if space==null or typeof(frame)!=TYPE_OBJECT or not is_instance_valid(frame) or not frame is Node3D or not frame.is_inside_tree() or frame.is_queued_for_deletion():return result
 if not local is Vector3 or not local.is_finite() or not stratum is String or stratum.is_empty() or not bodies is Array or bodies.is_empty():return result
 # Provider owner, not generic land group, must have selected each body.
 for b in bodies:
  if typeof(b)!=TYPE_OBJECT or not is_instance_valid(b) or not b is PhysicsBody3D or not b.is_inside_tree() or b.is_queued_for_deletion() or (b!=frame and not frame.is_ancestor_of(b)):return result
 var point:Vector3=frame.to_global(local)
 result.root=point
 var readiness:Variant=record.get("resident")
 if not readiness is Callable or not readiness.is_valid():return result
 var state:Variant=readiness.call(stratum,point)
 if state!="ready" and state!="full":
  result.reason="provider_not_ready";return result
 var floor_y:=INF
 for offset:Vector2 in OFFSETS:
  var p:=point+Vector3(offset.x,0,offset.y)
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.05,p-Vector3.UP*1.45,MASK)
  var hit:=space.intersect_ray(ray)
  if hit.is_empty() or not bodies.has(hit.get("collider")) or hit.normal.y<.81:
   result.reason="wrong_or_missing_floor";return result
  var drop:float=point.y-hit.position.y
  if drop<.12 or drop>1.30 or (is_finite(floor_y) and absf(floor_y-hit.position.y)>.23):
   result.reason="unsafe_drop_or_ledge";return result
  if offset==Vector2.ZERO:floor_y=hit.position.y
 var shape:=BoxShape3D.new()
 shape.size=BOX_SIZE
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape;q.collision_mask=MASK
 q.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*BOX_SIZE.y*.5)
 if not space.intersect_shape(q,1).is_empty():
  result.reason="blocked_root";return result
 q.motion=Vector3.DOWN*1.35
 var motion:=space.cast_motion(q)
 if motion.size()!=2 or absf(motion[0]*1.35-(point.y-floor_y))>.23:
  result.reason="blocked_or_missing_body_drop";return result
 # Test standing clearance after landing in the actual provider, not just
 # above the floor. The margin avoids exact contact with original geometry.
 q.motion=Vector3.ZERO
 q.transform.origin=Vector3(point.x,floor_y+BOX_SIZE.y*.5+.10,point.z)
 if not space.intersect_shape(q,1).is_empty():
  result.reason="blocked_standing";return result
 result.allowed=true;result.reason="ready";result.floor_y=floor_y;result.stratum=stratum
 return result
