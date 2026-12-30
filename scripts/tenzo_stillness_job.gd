extends RefCounted
## Two deliberate, short stillness trials at real Brother Tenzo's existing
## sit stops. This observes his routine, never steers the monk or a Pet.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="tenzo_stillness"
const GIVER:="Brother Tenzo"
const HOLD_SECONDS:=2.2
const WINDOW_MARGIN:=.25
const SIT_STOPS:=[0,2]
var q
var main
var _attempt:={}
func setup(owner)->RefCounted:
	q=owner;main=q.main;return self
func actor():
	var folk=main.get("folk") if is_instance_valid(main) else null
	if not is_instance_valid(folk):return null
	var a=folk.by_name.get(GIVER)
	if not is_instance_valid(a) or a.char_name!=GIVER or a.role!="monk" or a.hidden_for_player or not a.has_visual() or not a.is_visible_in_tree() or a.state in ["flung","down"]:return null
	if a.routine.size()!=3:return null
	for i in SIT_STOPS:
		var row=a.routine[i]
		if not row is Array or row.size()<3 or not row[0] is Vector3 or not row[0].is_finite() or row[1]!="sit" or float(row[2])<HOLD_SECONDS+WINDOW_MARGIN:return null
	return a
func offer_ready(_p:Pet,giver)->bool:
	return is_instance_valid(giver) and giver==actor()
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Brother Tenzo’s stillness"
func objective()->String:
	match phase():
		0:return "When Tenzo first meditates, press Interact beside him and stay grounded and still for a moment."
		1:return "Let Tenzo finish his smoke break. Interact beside his next sit and stay still again."
	return "Report your two quiet moments to Brother Tenzo."
func target(slot:int):
	return actor() if q.state.get(ID)=="on" and q.carrier_seat.get(ID,0)==slot else null
func suspend()->void:
	_attempt.clear()
func _contact(p:Pet,a,reach:=3.0)->bool:
	if not is_instance_valid(a) or p.global_position.distance_to(a.global_position)>reach:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,a.global_position+Vector3.UP*.65,1,[p.get_rid(),a.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _window(a,current:int,starting:=false)->bool:
	if not is_instance_valid(a) or current<0 or current>=SIT_STOPS.size():return false
	var index:int=SIT_STOPS[current]
	# The NPC may have an authentic native idle fallback if sit animation
	# is unavailable, but both the authored sit stop and native stop clock
	# must be real. A stale at_stop after a collision is not sufficient.
	if a.routine_i!=index or not a.extra.get("at_stop",false) or a.state not in ["sit","idle"]:return false
	var at:Vector3=a.routine[index][0]
	if a.global_position.distance_to(at)>1.15:return false
	var left:float=float(a.extra.get("stop_until",0.))-a.clock
	return is_finite(left) and left>=(HOLD_SECONDS+WINDOW_MARGIN if starting else 0.)
func _quiet(p:Pet)->bool:
	return CARRIER.eligible(main,p,true) and not p.frozen and p.is_on_floor() and absf(p.velocity.y)<.35 and Vector2(p.velocity.x,p.velocity.z).length()<.2 and p.puzzle_move_intent.length_squared()<.012 and p.moves.clip.is_empty() and not p.winding and p.charging<=0. and p.glide<=0. and p.butt<=0. and not p.scooting and p.sliding<=0.
func _failed(p:Pet)->void:
	suspend()
	if is_instance_valid(p):q._note("Tenzo: STILLNESS. Try that sit again. No jumping, smacking or farting.",p)
func step(dt:float)->void:
	if _attempt.is_empty():return
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or q.state.get(ID)!="on":
		suspend();return
	var p:Pet=q._job_pet(ID)
	var a=actor()
	var current:=phase()
	if not is_instance_valid(p) or not is_instance_valid(a) or p.get_instance_id()!=_attempt.pet or a.get_instance_id()!=_attempt.actor or current!=_attempt.phase or not CARRIER.eligible(main,p,true) or p.frozen:
		suspend();return
	if not _window(a,current) or not _quiet(p) or not _contact(p,a) or p.global_position.distance_to(_attempt.origin)>.28 or p.last_action_t!=_attempt.action or p.idle_farts!=_attempt.farts:
		_failed(p);return
	if not is_finite(dt) or dt<=0.:return
	_attempt.elapsed+=minf(dt,.10)
	if float(_attempt.elapsed)+.00001<HOLD_SECONDS:return
	suspend()
	if q.schedule.set_phase(ID,CARRIER.owner(main,p),current,current+1,true):
		Anime.emote(p,"sparkle",.7)
		q._note("One quiet moment. "+objective() if current==0 else "Two quiet moments! "+objective(),p)
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor()
	var seat:=CARRIER.owner(main,p)
	if seat<=0 or not _contact(p,a):return false
	if q._can_offer(ID):
		if not offer_ready(p,a) or q.schedule.offer(GIVER,true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
		if q.state.get(ID)=="done":q._reset_job(ID,false)
		q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote
		q._seen[p]=p.last_interact_t
		a.say(q.JOBS[ID].ask);q._note(title()+": "+objective(),p)
		return true
	if q.state.get(ID)!="on" or q._job_pet(ID)!=p:return false
	q._seen[p]=p.last_interact_t
	var current:=phase()
	if current==2:
		if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
		suspend()
		q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
		a.say(q.JOBS[ID].done);Anime.emote(p,"sparkle",1.1)
		Game.add_gold(q.JOBS[ID].pay,seat);q._note(title()+" complete: +2 gold.",p)
		Sfx.play("bell",p.global_position,-4.0,1.6,0.0)
		return true
	if not _attempt.is_empty():return true # no timer extension from held or repeated B
	if not _quiet(p) or not _window(a,current,true):
		q._note("Wait for Tenzo’s first sit, before his smoke break, then press Interact." if current==0 else "Wait for Tenzo’s next sit, after his smoke break, then press Interact.",p)
		return true
	_attempt={"pet":p.get_instance_id(),"actor":a.get_instance_id(),"phase":current,"origin":p.global_position,"action":p.last_action_t,"farts":p.idle_farts,"elapsed":0.}
	q._note("Tenzo: Ommm... Stay absolutely still.",p)
	return true
