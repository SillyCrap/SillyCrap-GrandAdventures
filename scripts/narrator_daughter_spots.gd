extends RefCounted
## Physical floor, headroom, lateral contact and short continuous walk checks.
const RADIUS:=.54
const HEIGHT:=1.94
const MAX_SLOPE_Y:=.84
const SAMPLE:=.55
const MIN_PLAYER_SEP:=3.2
const MIN_SEAT1_SEP:=4.1
var capsule:=CapsuleShape3D.new()
func _init()->void:
	capsule.radius=RADIUS;capsule.height=HEIGHT
func floor_at(space:PhysicsDirectSpaceState3D,at:Vector3,exclude:Array[RID],max_delta:=1.1)->Vector3:
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_delta,at-Vector3.UP*max_delta,1,exclude))
	if hit.is_empty() or hit.normal.y<MAX_SLOPE_Y or not hit.collider is StaticBody3D:return Vector3.INF
	var p:Vector3=hit.position
	for off:Vector3 in [Vector3.RIGHT*RADIUS,Vector3.LEFT*RADIUS,Vector3.FORWARD*RADIUS,Vector3.BACK*RADIUS]:
		var edge:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+off+Vector3.UP*.50,p+off-Vector3.UP*.50,1,exclude))
		if edge.is_empty() or edge.normal.y<MAX_SLOPE_Y or absf(edge.position.y-p.y)>.30 or not edge.collider is StaticBody3D:return Vector3.INF
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=capsule;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(HEIGHT*.5+.10));q.collision_mask=1;q.exclude=exclude;q.margin=.01
	if not space.intersect_shape(q,3).is_empty():return Vector3.INF
	return p+Vector3.UP*.035
func dry(id:String,point:Vector3)->bool:
	# Actual honey surface, not an arbitrary new height: no spawning on the lake bed.
	return id!="honey_bog" or point.y>=preload("res://scripts/world/bog_land.gd").HONEY+.15

func walkable(space:PhysicsDirectSpaceState3D,start:Vector3,end:Vector3,exclude:Array[RID],allowed:Callable)->bool:
	var distance:=Vector2(start.x-end.x,start.z-end.z).length()
	var count:=maxi(1,ceili(distance/SAMPLE))
	var prev:=start
	for i in range(1,count+1):
		var t:=float(i)/count
		var v:=start.lerp(end,t)
		var search:=Vector3(v.x,prev.y,v.z)
		var p:=floor_at(space,search,exclude,.55)
		if not p.is_finite() or absf(p.y-prev.y)>.32 or not allowed.call(p):return false
		prev=p
	return absf(prev.y-end.y)<.22

## The route is a hypothetical approach from the observed player, not
## an actual daughter movement. That player occupies its first sample.
## Exclude exactly this source RID for the route only; the destination's
## own floor/clearance/separation is still validated independently.
func arrival_walkable(space:PhysicsDirectSpaceState3D,source:CharacterBody3D,end:Vector3,exclude:Array[RID],allowed:Callable)->bool:
	if not is_instance_valid(source):return false
	var route_exclude:Array[RID]=exclude.duplicate()
	if not route_exclude.has(source.get_rid()):route_exclude.append(source.get_rid())
	return walkable(space,source.global_position,end,route_exclude,allowed)

func separated(point:Vector3,seat1:Node3D,players:Array)->bool:
	if is_instance_valid(seat1) and point.distance_to(seat1.global_position)<MIN_SEAT1_SEP:return false
	for p in players:
		if is_instance_valid(p) and p.visible and point.distance_to(p.global_position)<MIN_PLAYER_SEP:return false
	return true

## Arrival is a shadow materialization, not an actual walk from P1. If P1 is
## standing on a checkpoint bowl or small step, the hypothetical route can
## reject its first sample despite a valid nearby floor. Require same-level
## unobstructed eye contact in that case, while retaining destination floor,
## capsule, occupancy and town checks in the caller.
func visible_arrival(space:PhysicsDirectSpaceState3D,source:CharacterBody3D,end:Vector3,exclude:Array[RID])->bool:
	if not is_instance_valid(source) or absf(source.global_position.y-end.y)>.95:return false
	if Vector2(source.global_position.x-end.x,source.global_position.z-end.z).length()>8.:return false
	var ray_exclude:Array[RID]=exclude.duplicate()
	ray_exclude.append(source.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(source.global_position+Vector3.UP*.9,end+Vector3.UP*1.25,1,ray_exclude)
	return space.intersect_ray(ray).is_empty()
