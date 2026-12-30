extends RefCounted
## The real Ja-Wu already chooses and chases a local target. This personal
## drill observes him; it never assigns his foe, moves him or touches a berry.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="ja_wu_perimeter_test"
const GIVER:="Ja-Wu"
const TOKEN:="perimeter_drill_token"
const VIOLATION:="perimeter_drill_violation"
const OUTSIDE:=4.95
const CHASE_TIME:=.85
const CHASE_METRES:=1.25
var q
var main
var _body:WeakRef
var _actor_id:=0
var _region:=""
var _mode:=0 # outside -> enter -> real pursuit -> escape
var _time:=0.
var _distance:=0.
var _previous:=Vector3.INF
var _survey_key:=""
var _survey_ms:=-9999
var _survey_ok:=false
var _retry_left:=0.
func setup(owner)->RefCounted:
	q=owner;main=q.main;return self
func actor():
	var folk=main.get("folk") if is_instance_valid(main) else null
	var level=main.get("level") if is_instance_valid(main) else null
	if not is_instance_valid(folk) or not is_instance_valid(level):return null
	var a=folk.by_name.get(GIVER)
	if not is_instance_valid(a) or a.char_name!=GIVER or a.role!="herder" or a.hidden_for_player or not a.has_visual() or not a.is_visible_in_tree() or a.state in ["flung","down"] or a.puppet:return null
	var grove=a.extra.get("grove")
	if not is_instance_valid(grove) or grove!=level.get("jui") or not grove.guard_ready(grove.guard_region(a)):return null
	return a
func _grounded(p:Pet)->bool:
	return p.is_on_floor() and not p.frozen and not p.pancake and p.shoved_t<=0. and p.glide<=0. and p.walter_flight<=0. and p.power=="" and not p.has_node("SpicyJui") and p.can_return_to_checkpoint() and not (p.rig and p.rig.ragdolling)
func _talk(p:Pet,a)->bool:
	if not is_instance_valid(a) or not _grounded(p) or a.power!="" or a.state in ["flung","down","fight","play"]:return false
	var d:=p.global_position.distance_to(a.global_position)
	# Talk at arm's length, never inside a committed stick impact.
	if d<1.7 or d>3. or a.clock<float(a.extra.get("next_whack",0.))-1.1:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,a.global_position+Vector3.UP*.65,1,[p.get_rid(),a.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _has_escape(grove,id:String)->bool:
	# Offer only near a surveyed real route with enough room to cross the
	# original guard perimeter and leave. Do not place/move a marker or bush.
	var key:="%d:%s"%[grove.get_instance_id(),id];var now:=Time.get_ticks_msec()
	if key==_survey_key and now-_survey_ms<5000:return _survey_ok
	_survey_key=key;_survey_ms=now;_survey_ok=false
	var station:Vector3=grove.guard_station(id)
	var row:Dictionary=grove.regions[id]
	for bush:Vector3 in row.points:
		for i in 8:
			var dir:=Vector3(cos(i*TAU/8.),0,sin(i*TAU/8.))
			var inner:Vector3=grove._clear_at(bush+dir*3.45)
			if not inner.is_finite() or not grove.guarded(inner,id):continue
			var outer:Vector3=grove._clear_at(bush+dir*7.85)
			if not outer.is_finite() or float(grove.nearest(outer,id)[1])<7.6:continue
			if grove._route_clear(station,inner) and grove._route_clear(inner,outer):
				_survey_ok=true;return true
	return false
func offer_ready(p:Pet,giver)->bool:
	if not is_instance_valid(giver) or giver!=actor() or not _grounded(p):return false
	var grove=giver.extra.grove
	return _has_escape(grove,grove.guard_region(giver))
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Ja-Wu’s perimeter test"
func objective()->String:
	if phase()==1:return "Return to Ja-Wu at arm’s length for two gold."
	match _mode:
		1:return "Walk back inside Ja-Wu’s bush perimeter. No jumping, attacking or berry picking."
		2:return "Keep moving on foot while Ja-Wu actually chases you. Then run outside the perimeter."
		3:return "Stay on foot and escape until Ja-Wu stops pursuing you."
	return "Walk outside the guarded bushes to begin. No jumping, attacking or berry picking during the test."
func target(slot:int):
	return actor() if q.state.get(ID)=="on" and q.carrier_seat.get(ID,0)==slot else null
func _current():
	return _body.get_ref() if _body!=null else null
func _violate()->void:
	var p=_current()
	if is_instance_valid(p) and p.get_meta(TOKEN,0)==get_instance_id():p.set_meta(VIOLATION,true)
func _event(kind:String)->void:
	if kind in ["knocked","knocked_hard","doored","fall","splat","squished","smash","charge","bonked_someone","glide","dived"]: _violate()
func suspend()->void:
	var p=_current()
	if is_instance_valid(p):
		if p.get_meta(TOKEN,0)==get_instance_id():
			p.remove_meta(TOKEN);p.remove_meta(VIOLATION)
		if p.event.is_connected(_event):p.event.disconnect(_event)
		if p.squished.is_connected(_violate):p.squished.disconnect(_violate)
		if p.respawned.is_connected(_violate):p.respawned.disconnect(_violate)
	_body=null;_actor_id=0;_region="";_mode=0;_time=0.;_distance=0.;_previous=Vector3.INF
func _arm(p:Pet,a,id:String)->void:
	suspend()
	_body=weakref(p);_actor_id=a.get_instance_id();_region=id;_mode=1;_previous=p.global_position
	p.set_meta(TOKEN,get_instance_id());p.set_meta(VIOLATION,false)
	p.event.connect(_event);p.squished.connect(_violate);p.respawned.connect(_violate)
	q._note(objective(),p)
func _abort(p:Pet)->void:
	var active:=_mode>0
	suspend()
	if active and is_instance_valid(p):
		_retry_left=.8
		q._note("Try the perimeter again: step outside first, then run on foot without being hit.",p)
func step(dt:float)->void:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or q.state.get(ID)!="on" or phase()!=0 or not is_finite(dt) or dt<=0.:
		suspend();return
	_retry_left=maxf(0.,_retry_left-dt)
	var p:Pet=q._job_pet(ID);var a=actor()
	if not is_instance_valid(p) or not is_instance_valid(a) or not CARRIER.eligible(main,p,true) or not _grounded(p):
		_abort(p);return
	var grove=a.extra.grove;var id:String=grove.guard_region(a);var at:Vector3=p.global_position
	var near:Array=grove.nearest(at,id);var d:float=near[1]
	if near[0]==null or not is_finite(d) or at.distance_to(a.global_position)>12.:
		_abort(p);return
	if _mode==0:
		if _retry_left<=0. and d>=OUTSIDE and d<=7.8 and a.extra.get("foe")!=p and _has_escape(grove,id):_arm(p,a,id)
		return
	var delta:=at-_previous;var step_distance:=delta.slide(Vector3.UP).length()
	if _current()!=p or _actor_id!=a.get_instance_id() or id!=_region or p.get_meta(TOKEN,0)!=get_instance_id() or p.get_meta(VIOLATION,false) or delta.length()>clampf(dt*18.+.28,.6,2.0) or absf(delta.y)>.5:
		_abort(p);return
	_previous=at
	var pursuit:bool=a.extra.get("foe")==p and grove.local_chase(a,p,id)
	var moving:bool=p.puzzle_move_intent.length()>.25
	if _mode==1:
		if grove.guarded(at,id) and moving and step_distance>.008:
			_mode=2;q._note(objective(),p)
		return
	if _mode==2:
		if d>=OUTSIDE:
			_abort(p);return
		if pursuit and moving:
			_time+=dt;_distance+=step_distance
			if _time>=CHASE_TIME and _distance>=CHASE_METRES:
				_mode=3;q._note(objective(),p)
		elif not pursuit:
			_time=0.;_distance=0.
		return
	# Actual same-region pursuit must have ended. Merely stepping across
	# the boundary while the stick is still in reach is not completion.
	if d>=OUTSIDE and a.extra.get("foe")!=p and not grove.local_chase(a,p,id,true):
		if q.schedule.set_phase(ID,CARRIER.owner(main,p),0,1,true):
			suspend();Anime.emote(p,"sparkle",.7);q._note(objective(),p)
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor();var seat:=CARRIER.owner(main,p)
	if seat<=0 or not _talk(p,a):return false
	if q._can_offer(ID):
		if not offer_ready(p,a) or q.schedule.offer(GIVER,true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
		if q.state.get(ID)=="done":q._reset_job(ID,false)
		suspend();_retry_left=0.;q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		a.say(q.JOBS[ID].ask);q._note(title()+": "+objective(),p)
		return true
	if q.state.get(ID)!="on" or q._job_pet(ID)!=p:return false
	q._seen[p]=p.last_interact_t
	if phase()!=1:
		q._note(objective(),p);return true
	if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
	suspend();q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
	a.say(q.JOBS[ID].done);Anime.emote(p,"sparkle",1.1);Game.add_gold(q.JOBS[ID].pay,seat)
	q._note(title()+" complete: +2 gold.",p);Sfx.play("bell",p.global_position,-4.,1.6,0.)
	return true
