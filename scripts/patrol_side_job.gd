extends RefCounted
## One ordinary named Moo Shu and his existing HoneyPatrol. No route mutation.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="moo_shu_patrol"
const SEGMENT:=4.
const PHASES:=2
var q
var main
var _pet:Pet
var _wagon:HoneyPatrol
var _last_s:float
var _last_pos:=Vector3.INF
var _metres:=0.
func setup(owner):
	q=owner;main=q.main;return self
func actor():
	var a=main.folk.by_name.get("Moo Shu") if is_instance_valid(main.folk) else null
	return a if is_instance_valid(a) and a.role=="yak" and a.has_visual() and not a.hidden_for_player and a.is_visible_in_tree() and a.state not in ["flung","down"] else null
func patrol(a)->HoneyPatrol:
	if not is_instance_valid(a):return null
	var h=a.extra.get("patrol")
	return h if is_instance_valid(h) and h is HoneyPatrol and h==main.folk.patrol and h.yak==a and is_instance_valid(h.wagon) and is_instance_valid(h.cop) and h.is_inside_tree() else null
func contact(p:Pet,a,reach:=3.)->bool:
	if not is_instance_valid(a) or p.global_position.distance_to(a.global_position)>reach:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.6,a.global_position+Vector3.UP*.6,1,[p.get_rid(),a.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _running(h:HoneyPatrol)->bool:
	return is_instance_valid(h) and h.phase=="patrol" and h.cop.riding==h.seat
func offer_ready(p:Pet,giver)->bool:
	if giver!=actor():return false
	var h:=patrol(giver)
	return _running(h) and giver.global_position.distance_to(h.at(h.s+h.SHAFT))<1.4
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Moo Shu’s patrol partner"
func objective()->String:
	return "Walk beside Moo Shu while he pulls the real Honey Patrol wagon. Keep to the side and stay on foot (%d/%d legs)." % [maxi(0,phase()),PHASES] if phase()<PHASES else "Report back to Moo Shu for one gold."
func suspend()->void:
	_pet=null;_wagon=null;_last_pos=Vector3.INF;_metres=0.
func step(_dt:float)->void:
	if q.state.get(ID)!="on" or phase()>=PHASES:
		if _pet!=null:suspend()
		return
	var p:Pet=q._job_pet(ID)
	# No offscreen scans or schedules here: only the accepted owner and
	# nearby resident native wagon/yak. Losing pace clears the current leg.
	if not is_instance_valid(p) or not CARRIER.eligible(main,p,true) or not p.is_on_floor():
		suspend();return
	var a=actor();var h:=patrol(a)
	if not _running(h) or not contact(p,a,5.0):
		suspend();return
	var forward:Vector3=h.at(h.s+h.SHAFT+1.)-h.at(h.s+h.SHAFT);forward.y=0.
	if forward.length_squared()<.1 or a.global_position.distance_to(h.at(h.s+h.SHAFT))>1.4:
		suspend();return
	forward=forward.normalized()
	var side:=Vector3(-forward.z,0.,forward.x)
	var offset:Vector3=p.global_position-a.global_position
	var lateral:=absf(offset.dot(side))
	# Do not reward riding the wagon, walking through the shafts, circling
	# the yak, sprinting away, teleporting or drifting on a distant floor.
	if lateral<1.6 or lateral>4.2 or absf(offset.dot(forward))>2.6 or absf(offset.y)>.8:
		suspend();return
	if _pet!=p or _wagon!=h:
		suspend();_pet=p;_wagon=h;_last_pos=p.global_position;_last_s=h.s
		return
	var travel:=wrapf(h.s-_last_s,-h.total()*.5,h.total()*.5)
	if absf(travel)<.0001:return # process may run more often than physics
	var motion:=p.global_position-_last_pos
	_last_pos=p.global_position;_last_s=h.s
	if travel<0. or travel>.75 or motion.length()>.75 or motion.dot(forward)<-.06:
		_metres=0.;return
	# Actual forward body movement and the real periodic wagon movement
	# must BOTH contribute, so standing still beside it cannot pay.
	var pace:=motion.dot(forward)
	if pace>.001:_metres+=minf(travel,pace)
	if _metres>=SEGMENT:
		var old:=phase()
		if q.schedule.set_phase(ID,Game.wallet_owner(p),old,old+1,true):
			Anime.emote(p,"sparkle",.8);q._note(objective(),p)
		_metres=0.
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor();var seat:=CARRIER.owner(main,p)
	if seat<=0 or not contact(p,a):return false
	if q._can_offer(ID):
		if not offer_ready(p,a) or q.schedule.offer("Moo Shu",true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
		if q.state[ID]=="done":q._reset_job(ID,false)
		suspend();q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		a.say(q.JOBS[ID].ask);q._note(objective(),p);return true
	if q.state[ID]!="on" or q._job_pet(ID)!=p or phase()!=PHASES:return false
	if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
	suspend();q._seen[p]=p.last_interact_t;q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
	a.say(q.JOBS[ID].done);Anime.emote(a,"hearts",.85);Anime.emote(p,"sparkle",1.1);Game.add_gold(q.JOBS[ID].pay,seat)
	q._note("Moo Shu’s patrol partner complete: +1 gold.",p);Sfx.play("bell",p.global_position,-4.,1.6,0.);return true
