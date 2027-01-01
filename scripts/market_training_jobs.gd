extends RefCounted
## Ordinary Lantern Town visitors. Host-only durable phases and local leases.
const OFFERS:=preload("res://scripts/ui/context_interaction_offers.gd")
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const LAND:=preload("res://scripts/world/lantern_land.gd")
const RALPH:="ralph_missing_creel"
const BELTON:="belton_footwork"
const IDS:=[RALPH,BELTON]
const CREEL:="res://assets/shared/world_detail/bog_props/bamboo_fishing_trap.glb"
# Native public Canal Street pavement on the town side of its railing.
# Do not place in the stream, in a stall, or at an arbitrary streamed shell.
const SPOTS:=[Vector2(-3.1,24.3),Vector2(-2.7,25.7),Vector2(-2.8,29.0)]
const TRAIN:=Vector2(-4.6,26.4)
const CUE_TIME:=1.65
const CUE_GAP:=2.8
var q
var main
var creel_spot:=-1
var creel:Node3D
var _surveyed:=-1
var _survey_left:=0.
var _survey_yards:Node3D
var _survey_results:Dictionary={}
var _pickup_retry:=0.
var _cue_left:=0.
var _gap:=.8
var _cue_pet:Pet
var _cue_actor:Node3D
var _baseline:=-1.
var _move_origin:=Vector3.INF
var _started:=false

func setup(owner):
	q=owner;main=q.main;return self
func actor(id:String):
	var a=main.folk.by_name.get(q.JOBS[id].giver)
	var role:="ralph" if id==RALPH else "belton"
	return a if is_instance_valid(a) and a.role==role and not a.hidden_for_player and a.has_visual() and a.is_visible_in_tree() and a.state not in ["flung","down","rescue"] else null
func _yards()->Node3D:
	var level=main.get("level")
	var town=level.get("town") if is_instance_valid(level) else null
	if not is_instance_valid(town):return null
	var yards=town.made.get("Yards")
	return yards if is_instance_valid(yards) and is_instance_valid(town.made.get("Stall_insult")) and yards.is_inside_tree() else null
func _support(n:Node3D,at:Vector3,offsets:Array,exclude:Array[RID]=[])->Vector3:
	var space=n.get_world_3d().direct_space_state
	var center:=Vector3.INF
	for a in offsets:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+a+Vector3.UP*.8,at+a-Vector3.UP*.55,1,exclude))
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.84 or absf(hit.position.y-at.y)>.27:return Vector3.INF
		if a==Vector3.ZERO:center=hit.position
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.09,hit.position+Vector3.UP*1.5,1,exclude)).is_empty():return Vector3.INF
	return center
func ground(yards:Node3D,i:int)->Vector3:
	if not is_instance_valid(yards) or i<0 or i>=SPOTS.size():return Vector3.INF
	var x:Vector2=SPOTS[i]
	var at:=Vector3(x.x,LAND.ground_y(x.x,x.y),x.y)
	if at.y<LAND.water_y(x)+.25:return Vector3.INF
	var floor:=_support(yards,at,[Vector3.ZERO,Vector3(.42,0,0),Vector3(-.42,0,0),Vector3(0,0,.42),Vector3(0,0,-.42)])
	return floor+Vector3.UP*.02 if floor.is_finite() else Vector3.INF
func _survey(p:Pet=null,giver:Node3D=null)->int:
	var yards:=_yards()
	if _survey_yards!=yards or _survey_left<=0.:
		_survey_left=1.;_survey_results.clear();_survey_yards=yards
	_surveyed=-1
	if not is_instance_valid(yards):return -1
	for i in SPOTS.size():
		var x:Vector2=SPOTS[i]
		var expected:=Vector3(x.x,LAND.ground_y(x.x,x.y),x.y)
		if is_instance_valid(p) and p.global_position.distance_to(expected)>24.:continue
		if is_instance_valid(giver) and giver.global_position.distance_to(expected)>=30.:continue
		if not _survey_results.has(i):_survey_results[i]=ground(yards,i).is_finite()
		if _survey_results[i]:_surveyed=i;break
	return _surveyed
func _train(a)->bool:
	if not is_instance_valid(a) or a.routine.is_empty() or not a.extra.get("at_stop",false):return false
	var r:Array=a.routine[a.routine_i%a.routine.size()]
	return r.size()>=3 and r[1]=="train" and Vector2(r[0].x,r[0].z).distance_to(TRAIN)<.08 and Vector2(a.global_position.x,a.global_position.z).distance_to(TRAIN)<1.25 and a.anim!=null and a.anim.has_animation("act")
func _contact(p:Pet,a:Node3D,reach:=3.)->bool:
	if not is_instance_valid(a) or p.global_position.distance_to(a.global_position)>reach:return false
	var exc:Array[RID]=[p.get_rid()]
	if a is CollisionObject3D:exc.append(a.get_rid())
	return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,a.global_position+Vector3.UP*.65,1,exc)).is_empty()
func offer_ready(id:String,p:Pet,a)->bool:
	if not is_instance_valid(a) or a!=actor(id):return false
	if id==BELTON:return _train(a)
	return ResourceLoader.exists(CREEL) and _survey(p,a)>=0
func phase(id:String)->int:return int(q.schedule.accepted(id).get("phase",-1))
func title(id:String)->String:return "Ralph’s missing fishing trap" if id==RALPH else "Belton’s footwork drill"
func objective(id:String)->String:
	if id==RALPH:return "Return the bamboo fish trap to Ralph." if phase(id)==1 else "Find Ralph’s bamboo fish trap beside Canal Street, north of the glove stall."
	if phase(id)>=3:return "Report back to Belton."
	return "At Belton’s usual training stop by the glove stall, stay a few steps back and dodge on his spark (RB / C / Dodge button; move for context moves). %d/3."%maxi(0,phase(id))
func has_cargo(id:String)->bool:return id==RALPH and q.state[id]=="on" and phase(id)==1
func _clear_creel()->void:
	_pickup_retry=0.
	CARRIER.free_prop(creel);creel=null
	CARRIER.free_prop(q.props.get(RALPH));q.props.erase(RALPH)
func _clear_cue()->void:
	_cue_left=0.;_started=false;_cue_pet=null;_cue_actor=null;_move_origin=Vector3.INF;_baseline=-1.
func suspend()->void:
	if _cue_left>0. or _started:_clear_cue();_gap=.8
func reset_job(id:String)->void:
	if id==RALPH:_clear_creel();creel_spot=-1
	else:_clear_cue();_gap=.8
func to_save()->Dictionary:return {"creel_spot":creel_spot}
func restore(value)->void:
	reset_job(RALPH);reset_job(BELTON)
	if value is Dictionary:
		var i=value.get("creel_spot",-1)
		if (i is int or i is float) and i==int(i) and int(i)>=0 and int(i)<SPOTS.size():creel_spot=int(i)
	if q.state[RALPH]=="on" and creel_spot<0:
		q.state[RALPH]="";q.carrier_seat.erase(RALPH)
static func creel_art()->Node3D:
	var scene:=load(CREEL) as PackedScene
	if scene==null:return null
	var root:=scene.instantiate() as Node3D;root.scale=Vector3.ONE*.65
	return root
func _step_creel()->void:
	if q.state[RALPH]!="on":
		if is_instance_valid(creel) or q.props.has(RALPH):_clear_creel()
		return
	var p:Pet=q._job_pet(RALPH)
	if not is_instance_valid(p):_clear_creel();return
	if phase(RALPH)==0:
		var yards:=_yards()
		if not is_instance_valid(yards) or creel_spot<0 or Vector2(p.global_position.x,p.global_position.z).distance_to(SPOTS[creel_spot])>24.:
			_clear_creel();return
		if is_instance_valid(creel):
			if p.global_position.distance_squared_to(creel.global_position)>24.*24.:_clear_creel()
			elif CARRIER.eligible(main,p,true) and _contact(p,creel,1.4):
				OFFERS.publish(p,creel,"Pick up Ralph’s fishing trap","interact",1.41)
			return
		var x:Vector2=SPOTS[creel_spot]
		if p.global_position.distance_squared_to(Vector3(x.x,LAND.ground_y(x.x,x.y),x.y))>24.*24.:
			_clear_creel();return
		if not is_instance_valid(creel):
			if _pickup_retry>0.:return
			_pickup_retry=.5
			var at:=ground(yards,creel_spot)
			if not at.is_finite():return
			creel=creel_art()
			if is_instance_valid(creel):creel.name="RalphQuestFishTrap";yards.add_child(creel);creel.global_position=at
		return
	if is_instance_valid(creel):CARRIER.free_prop(creel);creel=null
	var cargo:Node3D=q.props.get(RALPH)
	if is_instance_valid(cargo) and cargo.get_parent()==p.model_root:return
	CARRIER.free_prop(cargo);q.props.erase(RALPH)
	cargo=creel_art()
	if is_instance_valid(cargo):
		p.model_root.add_child(cargo);cargo.position=Vector3(.35,p.body_h*.74,-.17);q.props[RALPH]=cargo
func _dodge_stamp(p:Pet)->float:
	return p._dodge_ready if p.who=="larry" else p.moves.next_dodge
func _dodging(p:Pet)->bool:
	return p._larry_pose.begins_with("larry_dodge") if p.who=="larry" else p.moves.evading and not p.moves.clip.is_empty()
func _safe_dodge(p:Pet,a)->bool:
	# Actual player-facing lateral strip, not an invented training arena.
	# The player needs room on *both* sides before receiving the cue.
	if not p.is_on_floor() or absf(p.global_position.y-a.global_position.y)>.36:return false
	var side:=Vector3(p.facing.z,0,-p.facing.x).normalized()
	if side.length_squared()<.5:return false
	var forward:=p.facing.slide(Vector3.UP).normalized()
	var wide:=maxf(.35,p.col.shape.size.x*.5) if p.col.shape is BoxShape3D else .45
	var deep:=maxf(.35,p.col.shape.size.z*.5) if p.col.shape is BoxShape3D else .45
	var samples:Array=[Vector3.ZERO]
	for s in [-1.,1.]:
		for d in [.6,1.2,1.8]:
			samples.append(side*s*d+forward*deep);samples.append(side*s*d-forward*deep)
	# Ray shape clearance across both full dodge strips, including the edge
	# of the player's footprint. Ignore only authenticated actor bodies.
	var at:=p.global_position
	var exclude:Array[RID]=[p.get_rid(),a.get_rid()]
	var floor:=_support(p,at,samples,exclude)
	if not floor.is_finite():return false
	var shape:=BoxShape3D.new();shape.size=Vector3(2.*wide+.12,maxf(.7,p.body_h),2.*deep+.12)
	var scan:=PhysicsShapeQueryParameters3D.new();scan.shape=shape;scan.collision_mask=1;scan.exclude=exclude
	for s in [-1.,1.]:
		for d in [.6,1.2,1.8]:
			scan.transform=Transform3D(Basis(Vector3.UP,atan2(forward.x,forward.z)),floor+side*s*d+Vector3.UP*(shape.size.y*.5+.18))
			if not p.get_world_3d().direct_space_state.intersect_shape(scan,1).is_empty():return false
	return true
func _step_training(dt:float)->void:
	if q.state[BELTON]!="on" or phase(BELTON)>=3:
		if _cue_left>0. or _started:_clear_cue()
		return
	var p:Pet=q._job_pet(BELTON)
	var a=actor(BELTON)
	if not is_instance_valid(p) or not CARRIER.eligible(main,p,true) or not _train(a) or not _contact(p,a,5.5):
		_clear_cue();_gap=.8;return
	var d:=p.global_position.distance_to(a.global_position)
	if d<1.65:_clear_cue();_gap=.8;return
	if _cue_left>0.:
		if p!=_cue_pet or a!=_cue_actor:_clear_cue();_gap=.8;return
		_cue_left-=dt
		if not _started and _dodging(p) and _dodge_stamp(p)>_baseline:
			_started=true;_move_origin=p.global_position
		if _started and p.global_position.slide(Vector3.UP).distance_to(_move_origin.slide(Vector3.UP))>.22 and _dodging(p):
			var old:=phase(BELTON)
			if q.schedule.set_phase(BELTON,Game.wallet_owner(p),old,old+1,true):
				Anime.emote(p,"sparkle",.9);q._note(objective(BELTON),p)
			_clear_cue();_gap=CUE_GAP;return
		if _cue_left<=0.:_clear_cue();_gap=CUE_GAP
		return
	_gap=maxf(0.,_gap-dt)
	if _gap>0. or _dodging(p):return
	if not _safe_dodge(p,a):_gap=.7;return
	_cue_left=CUE_TIME;_cue_pet=p;_cue_actor=a;_baseline=_dodge_stamp(p);_started=false
	# Existing native punch animation. This is a feint lesson; no hitbox,
	# glove power, player displacement, NPC relocation or damage granted.
	var to:Vector3=p.global_position-a.global_position
	a.facing=atan2(to.x,to.z)
	a.extra["next_act"]=maxf(float(a.extra.get("next_act",0.)),a.clock+CUE_TIME)
	a.play_act();Anime.emote(a,"sparkle",1.4)
	Sfx.play("punch",a.global_position+Vector3.UP,-12.,.92,0.)
	q._wire_cue(Game.wallet_owner(p),"belton",a.global_position,phase(BELTON))
	q._note("Belton: Dodge on the spark!",p)
func step(dt:float)->void:
	_pickup_retry=maxf(0.,_pickup_retry-dt)
	_survey_left=maxf(0.,_survey_left-dt)
	_step_creel();_step_training(dt)
func reserves_press(p:Pet,what:String)->bool:
	var id:=RALPH if what=="insult" else BELTON if what=="gloves" else ""
	if id.is_empty() or main.guest or not q._fresh(p):return false
	var a=actor(id)
	if not _contact(p,a):return false
	return (q._can_offer(id) and q.schedule.offer(q.JOBS[id].giver,true,true)==id and offer_ready(id,p,a)) or (q.state[id]=="on" and q._job_pet(id)==p)
func press(id:String,p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor(id)
	var seat:=CARRIER.owner(main,p)
	if seat<=0:return false
	if q._can_offer(id):
		if not _contact(p,a) or not offer_ready(id,p,a) or q.schedule.offer(q.JOBS[id].giver,true,true)!=id:return false
		var spot:=_surveyed
		if not q.schedule.accept(id,seat,true,true):return false
		if q.state[id]=="done":q._reset_job(id,false)
		q.state[id]="on";q.carrier_seat[id]=seat;q.remote_claims[id]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		if id==RALPH:creel_spot=spot
		else:_clear_cue();_gap=.8
		a.say(q.JOBS[id].ask);a.play_act();q._note(objective(id),p);step(0.)
		return true
	if q.state[id]!="on" or q._job_pet(id)!=p:return false
	if id==RALPH and phase(id)==0:
		if not _contact(p,creel,1.4) or not q.schedule.set_phase(id,seat,0,1,true):return false
		q._seen[p]=p.last_interact_t;_step_creel();p.play_sound("tap");Anime.emote(p,"sparkle",.7);q._note(objective(id),p)
		return true
	if not _contact(p,a) or phase(id)!=(1 if id==RALPH else 3) or (id==RALPH and not is_instance_valid(q.props.get(id))):return false
	if q.schedule.complete(id,seat,true,true)!=q.JOBS[id].pay:return false
	q._seen[p]=p.last_interact_t;q.state[id]="done";q.completed_seats[id]=seat;q.done_count+=1;q.carrier_seat.erase(id);q.carrier.erase(id)
	if id==RALPH:
		_clear_creel();a.flip(p) # genuine authored naughty-frog animation/chuckle
	else:
		_clear_cue();a.say(q.JOBS[id].done);a.play_act()
	Anime.emote(p,"sparkle",1.1)
	Game.add_gold(q.JOBS[id].pay,seat);q._note("%s complete: +%d gold."%[title(id),q.JOBS[id].pay],p);Sfx.play("bell",p.global_position,-4.,1.6,0.)
	return true
func target(id:String,slot:int):
	if q.state[id]!="on" or q.carrier_seat.get(id,0)!=slot:return null
	if id==RALPH and phase(id)==0:return creel if is_instance_valid(creel) else null
	return actor(id)
func wire(rows:Array,viewer:Pet,slot:int)->void:
	if q.carrier_seat.get(RALPH,0)!=slot or q.state[RALPH]!="on":return
	if phase(RALPH)==0:q._wire_prop(rows,"ralph:creel","ralph_creel",creel,viewer)
	elif phase(RALPH)==1:
		var p:Pet=q._job_pet(RALPH)
		if is_instance_valid(p):q._wire_prop(rows,"cargo:"+RALPH,"ralph_creel",q.props.get(RALPH),viewer,p)
