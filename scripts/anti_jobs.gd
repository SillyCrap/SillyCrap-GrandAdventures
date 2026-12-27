extends Node
## Host-only optional negative-payoff errands. Seat ledger and real collision.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ALF:="alf_honey_weed"
const CAT1:="purrcy_berry_errand"
const CAT2:="purrcy_gold_trick"
const IDS:=[ALF,CAT1,CAT2]
var q
var main
var region:Dictionary={}
var losses:Dictionary={}
func setup(owner)->Node:
	q=owner;main=q.main;name="OptionalAntiJobs";return self
func _grove():
	return main.level.get("jui") if is_instance_valid(main.level) else null
func _actor(id:String):
	return main.folk.by_name.get(q.JOBS[id].giver)
func _cat_region(cat)->String:
	if not is_instance_valid(cat) or cat.role!="cat" or cat.char_name!="Chef Purrcy":return ""
	var grove=_grove()
	if not is_instance_valid(grove):return ""
	var visit:Dictionary=cat.extra.get("rare_grove_visit",{})
	var id:String=visit.get("id","")
	if not grove.guard_ready(id) or float(grove.nearest(cat.global_position,id)[1])>5.8:return ""
	if cat.extra.get("carrying",false) or cat.extra.has("berry_run") or cat.extra.has("mark") or cat.extra.has("chase") or cat.extra.has("anti_escape") or cat.state in ["flung","down"]:return ""
	return id
func _smoke_stop(actor)->bool:
	if actor!=q._alf_actor() or not actor.extra.get("at_stop",false) or actor.routine.is_empty():return false
	var stop:Array=actor.routine[actor.routine_i%actor.routine.size()]
	return stop.size()>=3 and stop[1]=="smoke" and actor.global_position.distance_to(stop[0])<2.2
func offer_ready(id:String,p:Pet,giver)->bool:
	if giver!=_actor(id) or not is_instance_valid(giver) or giver.hidden_for_player:return false
	if id==ALF:return q._alf_busk_ready(giver) and Game.gold_for(Game.wallet_owner(p))>=3
	var site:=_cat_region(giver)
	if site.is_empty():return false
	var berry=_grove().regions[site].berry
	return is_instance_valid(berry) and berry.visible and berry.falling<0. and not berry.bad()
func phase(id:String)->int:return int(q.schedule.accepted(id).get("phase",-1))
func title(id:String)->String:
	return "Alf’s honey weed" if id==ALF else ("Purrcy’s unpaid favour" if id==CAT1 else "Purrcy’s little errand")
func objective(id:String)->String:
	return "Meet Alf at his smoking stop for one gold change." if id==ALF else ("Bring the collected plain Jui Jui to Purrcy." if phase(id)==1 else "Collect one real plain Jui Jui from the grove where Purrcy asked.")
func result(id:String)->String:
	if id==ALF:return "Paid 3 gold; received 1 gold change."
	if id==CAT1:return "Purrcy took the berry. No reward."
	return "Purrcy took the berry and %d gold, then fled."%int(losses.get(id,0))
func has_cargo(id:String)->bool:return q.state.get(id)=="on" and (id==ALF or phase(id)==1)
func cargo_name(id:String)->String:return "Alf’s honey parcel" if id==ALF else "Plain Jui Jui for Purrcy"
func to_save()->Dictionary:return {"regions":region.duplicate(),"losses":losses.duplicate()}
func restore(data)->void:
	region.clear();losses.clear()
	if data is Dictionary:
		for id in [CAT1,CAT2]:
			var r=data.get("regions",{}).get(id,"")
			if r is String and r.length()<=48:region[id]=r
			var n=data.get("losses",{}).get(id,0)
			if (n is int or n is float) and n>=0 and n<=2:losses[id]=int(n)
	for id in IDS:
		CARRIER.free_prop(q.props.get(id));q.props.erase(id)
func reset_job(id:String)->void:
	CARRIER.free_prop(q.props.get(id));q.props.erase(id);region.erase(id);losses.erase(id)
func _contact(p:Pet,actor)->bool:return q._alf_contact(p,actor)
func press(id:String,p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var giver=_actor(id)
	if not is_instance_valid(giver) or giver.hidden_for_player or not _contact(p,giver):return false
	var seat:=CARRIER.owner(main,p)
	if seat==0:return false
	if q._can_offer(id):
		if not offer_ready(id,p,giver) or q.schedule.offer(q.JOBS[id].giver,true,true)!=id:return false
		if not q.schedule.accept(id,seat,true,true):return false
		if q.state.get(id)=="done":q._reset_job(id,false)
		# No awaits between claim and spend; authority already verifies wallet.
		if id==ALF:
			if not Game.spend_gold(3,seat):return false
		else:region[id]=_cat_region(giver)
		q.state[id]="on";q.carrier_seat[id]=seat;q.remote_claims[id]=main.player(seat).remote
		q._seen[p]=p.last_interact_t
		giver.ensure_visual();giver.say(q.JOBS[id].ask);giver.play_act()
		q._note(title(id)+": "+objective(id),p)
		return true
	if q.state.get(id)!="on" or q._job_pet(id)!=p:return false
	if id==ALF:
		if not _smoke_stop(giver):return false
	elif phase(id)!=1 or _cat_region(giver).is_empty():return false
	q._seen[p]=p.last_interact_t
	# Zero reward is valid. Check the ledger cleared the accepted claim;
	# invalid completions also return zero, and must never advance state.
	if q.schedule.accepted(id).get("seat",0)!=seat or q.schedule.remaining(id)<=0.:return false
	q.schedule.complete(id,seat,true,true)
	if not q.schedule.accepted(id).is_empty():return false
	q.state[id]="done";q.completed_seats[id]=seat;q.done_count+=1
	q.carrier_seat.erase(id);q.carrier.erase(id)
	CARRIER.free_prop(q.props.get(id));q.props.erase(id)
	giver.ensure_visual();giver.say(q.JOBS[id].done);giver.play_act()
	if id==ALF:
		Game.add_gold(1,seat);Anime.emote(giver,"hearts",1.0)
	elif id==CAT2:
		var stole:=mini(2,Game.gold_for(seat))
		if stole>0:Game.spend_gold(stole,seat)
		losses[id]=stole
		_escape(giver,p)
		Anime.emote(giver,"sparkle",1.0)
	# no standard reward popup/sound or gold for either cat errand.
	if id==ALF:q._note("Alf returns 1 gold in change.",p)
	return true
func collect_berry(p:Pet,berry)->bool:
	if main.guest or not main.is_playing() or not CARRIER.eligible(main,p,true) or not is_instance_valid(berry) or berry.bad() or not berry.visible or berry.falling>=0. or p.global_position.distance_to(berry.global_position)>1.6:return false
	var grove=_grove()
	if not is_instance_valid(grove) or not grove.guard_ready(berry.grove_id) or grove.regions[berry.grove_id].berry!=berry:return false
	for id in [CAT1,CAT2]:
		if q.state.get(id)!="on" or q._job_pet(id)!=p or phase(id)!=0 or berry.grove_id!=region.get(id,""):continue
		if not q.schedule.set_phase(id,Game.wallet_owner(p),0,1,true):return false
		p.play_sound("tap");Anime.emote(p,"sparkle",.65)
		q._note("Plain Jui Jui collected for Purrcy.",p)
		return true
	return false
func _escape(cat,p:Pet)->void:
	var grove=_grove()
	if not is_instance_valid(grove):return
	var away:Vector3=(cat.global_position-p.global_position).slide(Vector3.UP)
	if away.length_squared()<.01:away=Vector3.FORWARD
	for turn in [0.,PI*.5,-PI*.5,PI]:
		var d:=away.normalized().rotated(Vector3.UP,turn)
		for length_ in [3.2,2.,1.]:
			var at:Vector3=grove._clear_at(cat.global_position+d*length_,.9)
			if not at.is_finite() or not grove._route_clear(cat.global_position,at,.88):continue
			cat.extra["anti_escape"]={"grove":grove,"target":at,"until":cat.clock+3.0}
			cat.act_until=cat.clock;return
func build_cargo(kind:String)->Node3D:
	if kind=="anti_berry":return JuiGrove.berry_model(.30)
	var bundle:=load("res://assets/models/props/honey_blunt.glb") as PackedScene
	if bundle==null:return null
	var art:=bundle.instantiate() as Node3D;art.scale=Vector3.ONE*.22;return art
func step(_dt:float)->void:
	for id in IDS:
		var p:Pet=q._job_pet(id) if has_cargo(id) else null
		var prop:Node3D=q.props.get(id)
		if is_instance_valid(prop) and is_instance_valid(p) and prop.get_parent()==p.model_root:continue
		CARRIER.free_prop(prop);q.props.erase(id)
		if not is_instance_valid(p):continue
		prop=build_cargo("anti_parcel" if id==ALF else "anti_berry")
		if not is_instance_valid(prop):continue
		p.model_root.add_child(prop);prop.position=Vector3(.24,p.body_h*.85,-.15);q.props[id]=prop
func wire(rows:Array,viewer:Pet,slot:int)->void:
	for id in IDS:
		if q.carrier_seat.get(id,0)!=slot or not has_cargo(id):continue
		var p:Pet=q._job_pet(id)
		if is_instance_valid(p):q._wire_prop(rows,"cargo:"+id,"anti_parcel" if id==ALF else "anti_berry",q.props.get(id),viewer,p)


func target(id:String,slot:int):
	if id not in IDS or q.state.get(id)!="on" or q.carrier_seat.get(id,0)!=slot:return null
	var giver=_actor(id)
	if id==ALF:return giver if is_instance_valid(giver) and not giver.hidden_for_player and giver.has_visual() and _smoke_stop(giver) else null
	if phase(id)==1:return giver if is_instance_valid(giver) and not giver.hidden_for_player and giver.has_visual() and not _cat_region(giver).is_empty() else null
	var grove=_grove();var site:String=region.get(id,"")
	if not is_instance_valid(grove) or not grove.guard_ready(site):return null
	var berry=grove.regions[site].berry
	return berry if is_instance_valid(berry) and berry.visible and not berry.bad() and berry.falling<0. else null
