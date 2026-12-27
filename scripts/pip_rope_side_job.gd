extends RefCounted
## Ordinary Pip's own existing spinning rope. Shadow-skip beside the
## little rats, never demand that a full-sized player stand between them.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="pip_rope_practice"
const GOAL:=3
const LANE_OFFSET:=2.25
const LANE_REACH:=.80
var q
var main
var _owner:Pet
var _rope:JumpRope
var _lane:=Vector3.INF
var _home:=Vector3.INF
var _cue_end:=-1.
var _last_turn:=-1
var _was_floor:=false
var _jumping:=false
var _jump_from:=0.
var _peak:=0.
var _air_time:=0.
var _jump_stock:=0
var _last_pos:=Vector3.INF
# Each eligible seat has a different body/clearance. Alternating private
# offer snapshots must not invalidate everyone's survey every frame.
var _scan_clock:=0.
var _scan_cache:Dictionary={}
func setup(owner):
	q=owner;main=q.main;return self
func actor(label:="Pip"):
	var n=main.folk.by_name.get(label) if is_instance_valid(main.folk) else null
	return n if is_instance_valid(n) and n.role=="ratkid" and n.char_name==label and n.has_visual() and n.is_visible_in_tree() and not n.hidden_for_player and n.state not in ["flung","down"] else null
func rope(pip)->JumpRope:
	if not is_instance_valid(pip) or pip.extra.get("job","")!="jump":return null
	var r=pip.extra.get("rope")
	if not is_instance_valid(r) or not r is JumpRope or r.get_parent()!=main.folk or not r.is_inside_tree():return null
	var a=actor("Squeak");var b=actor("Nib")
	if not is_instance_valid(a) or not is_instance_valid(b) or r.end_a!=a or r.end_b!=b or a.extra.get("job","")!="turn" or b.extra.get("job","")!="turn" or not r.turning():return null
	var span:Vector3=b.global_position-a.global_position
	if absf(span.y)>.26 or span.slide(Vector3.UP).length()<1.8 or span.slide(Vector3.UP).length()>3.2:return null
	if pip.global_position.slide(Vector3.UP).distance_to(midpoint(r).slide(Vector3.UP))>.75:return null
	return r
func midpoint(r:JumpRope)->Vector3:
	return (r.end_a.global_position+r.end_b.global_position)*.5
func contact(p:Pet,n,reach:=3.)->bool:
	if not is_instance_valid(n) or p.global_position.distance_to(n.global_position)>reach:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.6,n.global_position+Vector3.UP*.6,1,[p.get_rid(),n.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _support(p:Pet,r:JumpRope,nominal:Vector3)->Vector3:
	# Survey native collision under the allowed foot pocket and clear the
	# full actual first-jump column for this player's body. Ignore only
	# the trainee: the real children and surrounding street stay solid.
	if not p.col.shape is BoxShape3D:return Vector3.INF
	var radius:=maxf(.4,Vector2(p.col.shape.size.x,p.col.shape.size.z).length()*.5)+LANE_REACH
	var space:=p.get_world_3d().direct_space_state
	var floor:=Vector3.INF
	for o in [Vector3.ZERO,Vector3(radius,0.,0.),Vector3(-radius,0.,0.),Vector3(0.,0.,radius),Vector3(0.,0.,-radius),Vector3(radius/1.414,0.,radius/1.414),Vector3(-radius/1.414,0.,radius/1.414),Vector3(radius/1.414,0.,-radius/1.414),Vector3(-radius/1.414,0.,-radius/1.414)]:
		var ray:=PhysicsRayQueryParameters3D.create(nominal+o+Vector3.UP*.65,nominal+o-Vector3.UP*.45,p.collision_mask,[p.get_rid()])
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.85 or absf(hit.position.y-nominal.y)>.35:return Vector3.INF
		if floor==Vector3.INF:floor=hit.position
		elif absf(hit.position.y-floor.y)>.17:return Vector3.INF
	var height:=maxf(p.body_h,p.col.shape.size.y)+maxf(.45,p.jump_v*p.jump_v/(2.*Pet.GRAVITY))+.20
	var box:=BoxShape3D.new();box.size=Vector3(2.*radius,height,2.*radius)
	var scan:=PhysicsShapeQueryParameters3D.new();scan.shape=box;scan.collision_mask=p.collision_mask;scan.exclude=[p.get_rid()]
	scan.transform=Transform3D(Basis.IDENTITY,floor+Vector3.UP*(height*.5+.20))
	if not space.intersect_shape(scan,1).is_empty():return Vector3.INF
	return floor
func lanes(p:Pet,r:JumpRope)->Array[Vector3]:
	if not is_instance_valid(r) or not is_instance_valid(p):return []
	var mid:=midpoint(r)
	var shape_size:Vector3=p.col.shape.size if p.col.shape is BoxShape3D else Vector3.ZERO
	var shape_key:Variant=[shape_size,p.body_h,p.jump_v,p.collision_mask]
	var key:=p.get_instance_id()
	for old in _scan_cache.keys():
		var item:Dictionary=_scan_cache[old]
		if item.until<=_scan_clock or not is_instance_valid(item.pet) or not is_instance_valid(item.rope):_scan_cache.erase(old)
	var cached:Dictionary=_scan_cache.get(key,{})
	if not cached.is_empty() and cached.rope==r and mid.distance_to(cached.mid)<=.20 and cached.shape==shape_key:return cached.lanes
	var result:Array[Vector3]=[]
	var axis:Vector3=(r.end_b.global_position-r.end_a.global_position).slide(Vector3.UP).normalized()
	var side:=axis.cross(Vector3.UP).normalized()
	for sign_ in [-1.,1.]:
		var at:=_support(p,r,mid+side*LANE_OFFSET*sign_)
		if at.is_finite():result.append(at)
	_scan_cache[key]={"pet":p,"rope":r,"mid":mid,"shape":shape_key,"until":_scan_clock+.8,"lanes":result}
	return result
func offer_ready(p:Pet,pip)->bool:
	return pip==actor() and not lanes(p,rope(pip)).is_empty()
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Pip’s shadow skipping"
func objective()->String:
	return "Stand beside the kids’ rope on the open square side, not between them. Jump on Pip’s sparkle and land in the same spot (%d/%d)." % [maxi(0,phase()),GOAL] if phase()<GOAL else "Report back to Pip for one gold."
func _clear_attempt()->void:
	_cue_end=-1.;_jumping=false;_peak=0.;_air_time=0.;_lane=Vector3.INF;_home=Vector3.INF;_last_pos=Vector3.INF
func suspend()->void:
	_clear_attempt();_owner=null;_rope=null;_was_floor=false;_last_turn=-1;_scan_cache.clear()
func _bad_motion(p:Pet)->bool:
	# No knockback, second boost, free flight, stairs or proxy poses
	# can become a completed jump. Actual single grounded jump must land.
	return p.glide>0. or p.walter_flight>0. or p.shoved_t>0. or p.frozen
func step(dt:float)->void:
	_scan_clock+=dt
	if q.state.get(ID)!="on" or phase()>=GOAL:
		if is_instance_valid(_owner):suspend()
		return
	var p:Pet=q._job_pet(ID)
	if not is_instance_valid(p) or not CARRIER.eligible(main,p,true) or _bad_motion(p):suspend();return
	var pip=actor();var r:=rope(pip)
	if not is_instance_valid(r) or not contact(p,pip,6.):
		suspend();return
	if _owner!=p or _rope!=r:
		suspend();_owner=p;_rope=r;_was_floor=p.is_on_floor()
	var floor:=p.is_on_floor()
	var here:=p.global_position
	if _cue_end>=0.:
		# Stay in the exact surveyed landing pocket; reject a moved rope,
		# sudden displacement, depth changes or elapsed airborne timeout.
		var gone:bool=here.slide(Vector3.UP).distance_to(_lane.slide(Vector3.UP))>LANE_REACH or midpoint(r).distance_to(_home)>.32 or here.distance_to(_last_pos)>.9
		_last_pos=here
		if gone:
			_clear_attempt();_was_floor=floor;return
		if _jumping:
			_air_time+=dt
			_peak=maxf(_peak,here.y-_jump_from)
			if p.jumps<_jump_stock or _air_time>2.35:
				_clear_attempt();_was_floor=floor;return
			if floor:
				if _peak>=.18 and absf(here.y-_lane.y)<.28 and _air_time>.10:
					var old:=phase()
					if q.schedule.set_phase(ID,Game.wallet_owner(p),old,old+1,true):
						Anime.emote(p,"sparkle",.75);q._note(objective(),p)
				_clear_attempt()
		elif not floor and _was_floor:
			if p._checkpoint_jump and p.velocity.y>1. and r.angle<=_cue_end:
				_jumping=true;_jump_from=_lane.y;_jump_stock=p.jumps;_peak=maxf(0.,here.y-_jump_from)
			else:_clear_attempt()
		elif r.angle>_cue_end:
			_clear_attempt()
		_was_floor=floor;return
	# The rope is a genuine existing moving prop; its turning phase,
	# not an independent clock, starts each cue. Only a grounded player
	# occupying an actual safe surveyed lane receives the timing prompt.
	var a:=fposmod(r.angle,TAU)
	if floor and r.turns!=_last_turn and a>PI*.40 and a<PI*.70:
		for pos in lanes(p,r):
			if here.slide(Vector3.UP).distance_to(pos.slide(Vector3.UP))>LANE_REACH or absf(here.y-pos.y)>.28:continue
			_lane=pos;_home=midpoint(r);_cue_end=r.angle+2.85;_last_turn=r.turns;_last_pos=here
			Anime.emote(pip,"sparkle",.65)
			q._wire_cue(Game.wallet_owner(p),"pip",pip.global_position,phase())
			break
	_was_floor=floor
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var pip=actor();var seat:=CARRIER.owner(main,p)
	if seat<=0 or not contact(p,pip):return false
	if q._can_offer(ID):
		if not offer_ready(p,pip) or q.schedule.offer("Pip",true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
		if q.state[ID]=="done":q._reset_job(ID,false)
		suspend();q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		pip.say(q.JOBS[ID].ask);q._note(objective(),p);return true
	if q.state[ID]!="on" or q._job_pet(ID)!=p or phase()!=GOAL:return false
	if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
	suspend();q._seen[p]=p.last_interact_t;q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
	pip.say(q.JOBS[ID].done);Anime.emote(pip,"hearts",1.);Anime.emote(p,"sparkle",1.);Game.add_gold(q.JOBS[ID].pay,seat)
	q._note("Pip’s shadow skipping complete: +1 gold.",p);Sfx.play("bell",p.global_position,-4.,1.6,0.);return true
