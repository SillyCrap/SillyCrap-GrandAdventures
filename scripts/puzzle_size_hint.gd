extends RefCounted
## Reusable authored-puzzle diagnostic, not a generic wall-bump quip.
## The puzzle supplies a nearby, still-active size-sensitive objective.
## Require deliberate stalled grounded movement and a real native collision
## comparison proving one starter's actual body fits.
const PROBE_DISTANCE:=.38
const PROBE_INTERVAL:=.22
const EVIDENCE_SECONDS:=1.10
const COOLDOWN:=75.0
var _states:Dictionary={}

static func _horizontal(intent:Vector3)->Vector3:
	return Vector3(intent.x,0.,intent.z)

static func _blocked(p:CharacterBody3D,dir:Vector3)->bool:
	# A collision may finish its slide list with only floor contacts (step
	# recovery and the native solver can consume the preceding wall hit).
	# Require real stalled movement here; the following static shape probe
	# supplies the actual forward obstruction proof, not just a timer.
	return p.is_on_floor() and dir.length_squared()>.1 and _horizontal(p.get_real_velocity()).dot(dir)<=.32

static func _query(p:CharacterBody3D,size:Vector3,dir:Vector3,excluded:Array[RID],origin:=Vector3.INF)->PhysicsShapeQueryParameters3D:
	var shape:=BoxShape3D.new();shape.size=size
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape
	q.collision_mask=p.collision_mask;q.margin=.005
	q.exclude=excluded
	# Preserve the real body footprint and foot position. Lift only .06m
	# over the contact floor so the comparison is not a ground collision.
	var base:Vector3=origin if origin.is_finite() else p.global_position
	q.transform=Transform3D(p.global_basis.orthonormalized(),base+Vector3.UP*(size.y*.5+.06))
	q.motion=dir*PROBE_DISTANCE
	return q

static func _fits(p:CharacterBody3D,size:Vector3,dir:Vector3,excluded:Array[RID],origin:=Vector3.INF)->bool:
	var space:=p.get_world_3d().direct_space_state
	var q:=_query(p,size,dir,excluded,origin)
	if not space.intersect_shape(q,1).is_empty():return false
	var sweep:=space.cast_motion(q)
	if sweep.size()<2 or sweep[0]<.92:return false
	q.transform.origin+=q.motion
	q.motion=Vector3.ZERO
	return space.intersect_shape(q,1).is_empty()

static func _compare(p:CharacterBody3D,actual:Vector3,dir:Vector3,starters:Array,skip:Array[RID],origin:=Vector3.INF)->bool:
	# The present body must actually fail the very same forward clearance
	# test. Neither a closed door nor an impassable wall is a size clue.
	if _fits(p,actual,dir,skip,origin):return false
	for size:Vector3 in starters:
		if actual.x-size.x<.055 and actual.y-size.y<.055 and actual.z-size.z<.055:continue
		if _fits(p,size,dir,skip,origin):return true
	return false

static func smaller_fits(p:CharacterBody3D,actual:Vector3,dir:Vector3,starters:Array,excluded:Array[RID],gates:Array=[])->bool:
	var skip:Array[RID]=excluded.duplicate();skip.append(p.get_rid())
	if _compare(p,actual,dir,starters,skip):return true
	# At a deliberately authored puzzle approach, a wider player may have
	# been deflected sideways. Check a nearby, aligned, real route sample
	# instead of inferring size from the blocked character's name.
	for gate:Dictionary in gates:
		var at:Vector3=gate.at;var forward:Vector3=gate.dir
		if _horizontal(at-p.global_position).length()>.82 or absf(at.y-p.global_position.y)>.45 or forward.dot(dir)<.72:continue
		if _compare(p,actual,forward,starters,skip,at):return true
	return false

func observe(p,slot:int,puzzle:String,eligible:bool,delta:float,geometry:Callable,emit:Callable)->bool:
	var key:="%d:%s"%[slot,puzzle]
	var s:Dictionary=_states.get(key,{"time":0.,"probe":0.,"evidence":0.,"next":0.,"body":0})
	_states[key]=s
	var dt:=clampf(delta,0.,.12)
	s.time+=dt
	if not eligible or not is_instance_valid(p) or not p.controlled or p.puppet or p.fainted or p.menu_input_blocked or p.frozen or not is_instance_valid(p.col) or not p.col.shape is BoxShape3D:
		s.evidence=0.;s.probe=0.;return false
	if s.body!=p.get_instance_id():
		s.body=p.get_instance_id();s.evidence=0.;s.probe=0.
	var input:=_horizontal(p.puzzle_move_intent)
	if input.length()<.40:
		s.evidence=0.;s.probe=0.;return false
	var dir:=input.normalized()
	if not _blocked(p,dir):
		s.evidence=0.;s.probe=0.;return false
	if s.time<s.next:return false
	s.probe+=dt
	if s.probe<PROBE_INTERVAL:return false
	var measured:float=s.probe;s.probe=0.
	var context:Dictionary=geometry.call()
	var starters:Array=context.get("starters",[])
	var excluded:Array[RID]=[]
	excluded.assign(context.get("exclude",[]))
	if not smaller_fits(p,p.col.shape.size,dir,starters,excluded,context.get("gates",[])):
		s.evidence=0.;return false
	s.evidence+=minf(measured,.30)
	if s.evidence<EVIDENCE_SECONDS:return false
	if bool(emit.call(p)):
		s.next=s.time+COOLDOWN;s.evidence=0.;return true
	# Narrator busy: never queue a stale hint. Re-check live contact.
	s.evidence=EVIDENCE_SECONDS
	return false
