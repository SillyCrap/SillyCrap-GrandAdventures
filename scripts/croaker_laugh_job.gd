extends RefCounted
## Watch the authentic Old Croaker's native haze laugh and paired hops,
## then perform two actual dry, single player hops on supported ground.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="croaker_laughing_fit"
const GIVER:="Old Croaker"
const HOP_REACH:=.42
var q
var main
var _owner_id:=0
var _actor_id:=0
var _laugh_epoch:=-1.
var _was_floor:=false
var _pad:=Vector3.INF
var _survey_age:=0.
var _survey_at:=Vector3.INF
var _jump:Dictionary={}
func setup(owner)->RefCounted:
	q=owner;main=q.main;return self
func actor():
	var folk=main.get("folk") if is_instance_valid(main) else null
	if not is_instance_valid(folk):return null
	var a=folk.by_name.get(GIVER)
	if not is_instance_valid(a) or a.char_name!=GIVER or a.role!="frog" or a.hidden_for_player or not a.has_visual() or not a.is_visible_in_tree() or a.state in ["flung","down"] or a.path.size()<2:return null
	return a
func _dry(at:Vector3)->bool:
	return at.is_finite() and not HoneyBog.sticky(at)
func offer_ready(p:Pet,giver)->bool:
	if not is_instance_valid(giver) or giver!=actor() or not p.is_on_floor() or not _dry(p.global_position):return false
	# This is the actual current resident's route, not a generated frog
	# or a synthetic haze zone. Hide the offer if a future route loses it.
	for at in giver.path:
		if HoneyBog.vapor_zone(at)>.24:return true
	return false
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Old Croaker’s laughing fit"
func objective()->String:
	match phase():
		0:return "Stay on the dry walk near Old Croaker until you see both of his laughing hops."
		1,2:return "Find a clear dry patch nearby. Jump once in place and land there, twice (%d/2). No honey or flight."%[phase()-1]
	return "Get back to Old Croaker for one gold."
func target(slot:int):
	return actor() if q.state.get(ID)=="on" and q.carrier_seat.get(ID,0)==slot else null
func _contact(p:Pet,a,reach:=3.)->bool:
	if not is_instance_valid(a) or p.global_position.distance_to(a.global_position)>reach:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,a.global_position+Vector3.UP*.65,1,[p.get_rid(),a.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _clear_jump()->void:
	_jump.clear();_pad=Vector3.INF;_survey_age=0.;_survey_at=Vector3.INF
func suspend()->void:
	_clear_jump();_laugh_epoch=-1.;_owner_id=0;_actor_id=0;_was_floor=false
func _bad_motion(p:Pet)->bool:
	return p.frozen or p.glide>0. or p.walter_flight>0. or p.shoved_t>0.
func _horizontal(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()
func _dry_pad(p:Pet)->Vector3:
	# Sample the real support under the player's complete footprint and
	# a little landing margin; never assume a boardwalk or honey surface
	# at an invented coordinate. Clear the actual first-jump column too.
	if not p.is_on_floor() or not is_instance_valid(p.col) or not p.col.shape is BoxShape3D or not _dry(p.global_position):return Vector3.INF
	var sz:Vector3=p.col.shape.size
	var radius:=maxf(.32,Vector2(sz.x,sz.z).length()*.5)+.10
	var at:Vector3=p.global_position
	var space:=p.get_world_3d().direct_space_state
	var floor:=Vector3.INF
	for off in [Vector3.ZERO,Vector3(radius,0,0),Vector3(-radius,0,0),Vector3(0,0,radius),Vector3(0,0,-radius)]:
		var ray:=PhysicsRayQueryParameters3D.create(at+off+Vector3.UP*.45,at+off-Vector3.UP*.35,p.collision_mask,[p.get_rid()])
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.82 or absf(hit.position.y-at.y)>.25 or not _dry(hit.position+Vector3.UP*.02):return Vector3.INF
		if floor==Vector3.INF:floor=hit.position
		elif absf(hit.position.y-floor.y)>.15:return Vector3.INF
	var height:=maxf(p.body_h,sz.y)+maxf(.45,p.jump_v*p.jump_v/(2.*Pet.GRAVITY))+.15
	var box:=BoxShape3D.new();box.size=Vector3(radius*2.,height,radius*2.)
	var scan:=PhysicsShapeQueryParameters3D.new();scan.shape=box;scan.collision_mask=p.collision_mask;scan.exclude=[p.get_rid()]
	scan.transform=Transform3D(Basis.IDENTITY,floor+Vector3.UP*(height*.5+.12))
	return floor if space.intersect_shape(scan,1).is_empty() else Vector3.INF
func _advance(p:Pet,old:int)->void:
	if q.schedule.set_phase(ID,CARRIER.owner(main,p),old,old+1,true):
		Anime.emote(p,"sparkle",.7);q._note(objective(),p)
func _watch(p:Pet,a)->void:
	# The native NPC _bog_frog sets laugh_until and bog_second_hop
	# before its first actual positive-Y hop; the second native take-off
	# consumes the same flag at bog_hop_at. A different laugh is not credit.
	if not p.is_on_floor() or not _dry(p.global_position):
		_laugh_epoch=-1.;return
	var epoch:float=float(a.extra.get("laugh_until",-1.))
	var hop_at:float=float(a.extra.get("bog_hop_at",INF))
	if not is_finite(epoch) or not is_finite(hop_at) or a.clock>=epoch or epoch<0. or a.state!="idle" or hop_at>=epoch or hop_at<epoch-3.:
		_laugh_epoch=-1.;return
	if _laugh_epoch>=0. and epoch!=_laugh_epoch:_laugh_epoch=-1.
	var second_pending:bool=a.extra.get("bog_second_hop",false)
	if second_pending and a.velocity.y>1. and a.clock<=hop_at:
		_laugh_epoch=epoch
	elif _laugh_epoch==epoch and not second_pending and a.clock>=hop_at and a.velocity.y>1.:
		_laugh_epoch=-1.;_advance(p,0)
func _hop_step(p:Pet,dt:float,current:int)->void:
	var floor:=p.is_on_floor();var here:=p.global_position
	if not _jump.is_empty():
		_jump.air+=dt;_jump.peak=maxf(float(_jump.peak),here.y-_jump.origin.y)
		if _horizontal(here,_jump.origin)>HOP_REACH or p.jumps<_jump.stock or _jump.air>2.35 or not _dry(here):
			_clear_jump();_was_floor=floor;return
		if floor:
			var supported:=_dry_pad(p)
			if _jump.peak>=.18 and _jump.air>.10 and supported.is_finite() and absf(supported.y-_jump.origin.y)<.25:
				_advance(p,current)
			_clear_jump()
		_was_floor=floor;return
	if floor:
		_survey_age+=dt
		# Cache a real supported launch only while standing on that same
		# patch. Movement or a new ground height triggers a fresh survey.
		if not _survey_at.is_finite() or here.distance_to(_survey_at)>.14 or _survey_age>=.35:
			_pad=_dry_pad(p);_survey_age=0.;_survey_at=here
	elif _was_floor:
		if _pad.is_finite() and p._checkpoint_jump and p.velocity.y>1. and _horizontal(here,_pad)<=HOP_REACH:
			_jump={"origin":_pad,"peak":maxf(0.,here.y-_pad.y),"air":0.,"stock":p.jumps}
		else:_clear_jump()
	_was_floor=floor
func step(dt:float)->void:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or q.state.get(ID)!="on" or phase()>=3 or not is_finite(dt) or dt<=0.:
		suspend();return
	var p:Pet=q._job_pet(ID);var a=actor()
	if not is_instance_valid(p) or not is_instance_valid(a) or not CARRIER.eligible(main,p,true) or _bad_motion(p) or not _contact(p,a,6.):
		suspend();return
	if p.get_instance_id()!=_owner_id or a.get_instance_id()!=_actor_id:
		suspend();_owner_id=p.get_instance_id();_actor_id=a.get_instance_id();_was_floor=p.is_on_floor()
	var current:=phase()
	if current==0:
		_watch(p,a)
		if phase()!=current:_was_floor=p.is_on_floor()
	elif current in [1,2]:_hop_step(p,dt,current)
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor();var seat:=CARRIER.owner(main,p)
	if seat<=0 or not _contact(p,a):return false
	if q._can_offer(ID):
		if not offer_ready(p,a) or q.schedule.offer(GIVER,true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
		if q.state.get(ID)=="done":q._reset_job(ID,false)
		suspend();q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		a.say(q.JOBS[ID].ask);q._note(title()+": "+objective(),p)
		return true
	if q.state.get(ID)!="on" or q._job_pet(ID)!=p:return false
	q._seen[p]=p.last_interact_t
	if phase()!=3:
		q._note(objective(),p);return true
	if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
	suspend();q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
	a.say(q.JOBS[ID].done);Anime.emote(p,"sparkle",1.1);Game.add_gold(q.JOBS[ID].pay,seat)
	q._note(title()+" complete: +1 gold.",p);Sfx.play("bell",p.global_position,-4.,1.6,0.)
	return true
