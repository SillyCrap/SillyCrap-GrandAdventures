extends Node
## Two ordinary named town actors. Host-only objective/claim transitions.
const OFFERS:=preload("res://scripts/ui/context_interaction_offers.gd")
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const WALTER:="walter_ground_school"
const CASEY:="casey_spare_jug"
const MARKET:=preload("res://scripts/market_training_jobs.gd")
const PATROL:=preload("res://scripts/patrol_side_job.gd")
const ROPE:=preload("res://scripts/pip_rope_side_job.gd")
const RUSTY:=preload("res://scripts/rusty_loading_side_job.gd")
const DOCK:=preload("res://scripts/dock_tally_side_job.gd")
const STILLNESS:=preload("res://scripts/tenzo_stillness_job.gd")
const PERIMETER:=preload("res://scripts/ja_wu_perimeter_job.gd")
const CROAKER:=preload("res://scripts/croaker_laugh_job.gd")
const IDS:=[WALTER,CASEY,MARKET.RALPH,MARKET.BELTON,PATROL.ID,ROPE.ID,RUSTY.ID,DOCK.ID,STILLNESS.ID,CROAKER.ID,PERIMETER.ID]
var rusty_job
var dock_job
var stillness
var croaker
var perimeter
var rope_job
var patrol_job
var market
const JUG:="res://assets/shared/world_detail/bog_props/stoneware_storage_jug/stoneware_storage_jug.gltf"
# These are actual board coordinates inside the existing tavern Deck
# local plan (left -1.7, right 7.4, deck 3.05..7.6, top .30).
const DECK_SPOTS:=[Vector3(2.8,.30,5.3),Vector3(3.55,.30,5.0),Vector3(1.15,.30,5.1)]
var q
var main
var jug_spot:=-1
var jug:Node3D
var _survey_left:=0.
var _surveyed:=-1
var _survey_deck:Node3D
var _survey_results:Dictionary={}
var _pickup_retry:=0.
func setup(owner)->Node:
	q=owner;main=q.main;market=MARKET.new().setup(owner);patrol_job=PATROL.new().setup(owner);rope_job=ROPE.new().setup(owner);rusty_job=RUSTY.new().setup(owner);dock_job=DOCK.new().setup(owner);stillness=STILLNESS.new().setup(owner);croaker=CROAKER.new().setup(owner);perimeter=PERIMETER.new().setup(owner);name="TerraceSideJobs";return self
func _actor(id:String):
	var a=main.folk.by_name.get(q.JOBS[id].giver)
	var role:="walter" if id==WALTER else "casey"
	return a if is_instance_valid(a) and a.role==role and not a.hidden_for_player and a.has_visual() and a.is_visible_in_tree() and a.state not in ["flung","down"] else null
func _deck()->Node3D:
	var level=main.get("level")
	if not is_instance_valid(level):return null
	var town=level.get("town")
	if not is_instance_valid(town):return null
	var tavern=town.made.get("Tavern")
	return tavern.get_node_or_null("Deck") if is_instance_valid(tavern) else null
func _ground(deck:Node3D,index:int)->Vector3:
	if not is_instance_valid(deck) or index<0 or index>=DECK_SPOTS.size():return Vector3.INF
	var at:=deck.to_global(DECK_SPOTS[index])
	var space:=deck.get_world_3d().direct_space_state
	var result:=Vector3.INF
	for offset in [Vector3.ZERO,Vector3(.32,0,0),Vector3(-.32,0,0),Vector3(0,0,.32),Vector3(0,0,-.32)]:
		var ray:=PhysicsRayQueryParameters3D.create(at+offset+Vector3.UP*.45,at+offset-Vector3.UP*.28,1)
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.dot(Vector3.UP)<.8 or absf(hit.position.y-at.y)>.19:return Vector3.INF
		if offset==Vector3.ZERO:result=hit.position+Vector3.UP*.035
		var above:=PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.13,hit.position+Vector3.UP*1.5,1)
		if not space.intersect_ray(above).is_empty():return Vector3.INF
	return result
func _survey(p:Pet=null,giver:Node3D=null)->int:
	var deck:=_deck()
	if deck!=_survey_deck or _survey_left<=0.:
		_survey_deck=deck;_survey_left=1.;_survey_results.clear()
	_surveyed=-1
	if not is_instance_valid(deck):return -1
	if is_instance_valid(giver) and giver.global_position.distance_to(deck.global_position)>=22.:return -1
	for i in DECK_SPOTS.size():
		if is_instance_valid(p) and p.global_position.distance_to(deck.to_global(DECK_SPOTS[i]))>24.:continue
		if not _survey_results.has(i):_survey_results[i]=_ground(deck,i).is_finite()
		if _survey_results[i]:_surveyed=i;break
	return _surveyed
func offer_ready(id:String,p:Pet,giver)->bool:
	if id==PERIMETER.ID:return perimeter.offer_ready(p,giver)
	if id==CROAKER.ID:return croaker.offer_ready(p,giver)
	if id==STILLNESS.ID:return stillness.offer_ready(p,giver)
	if id==DOCK.ID:return dock_job.offer_ready(p,giver)
	if id==RUSTY.ID:return rusty_job.offer_ready(p,giver)
	if id==ROPE.ID:return rope_job.offer_ready(p,giver)
	if id==PATROL.ID:return patrol_job.offer_ready(p,giver)
	if id in MARKET.IDS:return market.offer_ready(id,p,giver)
	if giver!=_actor(id) or not is_instance_valid(giver):return false
	if id==WALTER:return giver.extra.get("fly","")=="" and not giver.path.is_empty() and giver.path.size()>=3
	return ResourceLoader.exists(JUG) and _survey(p,giver)>=0
func phase(id:String)->int:return int(q.schedule.accepted(id).get("phase",-1))
func title(id:String)->String:
	if id==PERIMETER.ID:return perimeter.title()
	if id==CROAKER.ID:return croaker.title()
	if id==STILLNESS.ID:return stillness.title()
	if id==DOCK.ID:return dock_job.title()
	if id==RUSTY.ID:return rusty_job.title()
	if id==ROPE.ID:return rope_job.title()
	if id==PATROL.ID:return patrol_job.title()
	if id in MARKET.IDS:return market.title(id)
	return "Walter’s ground school" if id==WALTER else "Casey’s spare jug"
func objective(id:String)->String:
	if id==PERIMETER.ID:return perimeter.objective()
	if id==CROAKER.ID:return croaker.objective()
	if id==STILLNESS.ID:return stillness.objective()
	if id==DOCK.ID:return dock_job.objective()
	if id==RUSTY.ID:return rusty_job.objective()
	if id==ROPE.ID:return rope_job.objective()
	if id==PATROL.ID:return patrol_job.objective()
	if id in MARKET.IDS:return market.objective(id)
	if id==WALTER:
		match phase(id):
			0:return "Stay with Walter and watch his genuine flight practice."
			1:return "Stay close and watch Walter’s belly-flop landing."
		return "After Walter brushes off the snow, report back to him."
	return "Return the spare jug to Casey." if phase(id)==1 else "Collect Casey’s spare jug on the public Tumbledown Tavern deck."
func cargo_name(id:String)->String:
	if id==MARKET.RALPH:return "Ralph’s bamboo fish trap"
	return "Casey’s spare stoneware jug" if id==CASEY else ""
func has_cargo(id:String)->bool:
	if id in MARKET.IDS:return market.has_cargo(id)
	return id==CASEY and q.state.get(id)=="on" and phase(id)==1
func to_save()->Dictionary:return {"jug_spot":jug_spot,"market":market.to_save(),"rusty":rusty_job.to_save()}
func restore(value)->void:
	market.restore(value.get("market",{}) if value is Dictionary else {})
	rusty_job.restore(value.get("rusty",{}) if value is Dictionary else {})
	patrol_job.suspend();rope_job.suspend();stillness.suspend();croaker.suspend();perimeter.suspend()
	_clear_jug()
	jug_spot=-1
	if value is Dictionary:
		var v=value.get("jug_spot",-1)
		if (v is int or v is float) and v==int(v) and int(v)>=0 and int(v)<DECK_SPOTS.size():jug_spot=int(v)
	if q.state.get(CASEY)=="on" and jug_spot<0:
		# A malformed quest cannot generate an item, even after restore.
		q.state[CASEY]="";q.carrier_seat.erase(CASEY)
func _contact(p:Pet,n:Node3D,reach:=3.0)->bool:
	if not is_instance_valid(n) or p.global_position.distance_to(n.global_position)>reach:return false
	var exclude:Array[RID]=[p.get_rid()]
	if n is CollisionObject3D:exclude.append(n.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,n.global_position+Vector3.UP*.65,1,exclude)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
# Existing paid flying lessons should never silently consume the same B
# edge intended for a legitimate ground-school quest. No other buyer
# or existing shop is blocked.
func reserves_walter_press(p:Pet)->bool:
	if main.guest or not q._fresh(p):return false
	var a=_actor(WALTER)
	if not _contact(p,a,2.6):return false
	var seat:=CARRIER.owner(main,p)
	if seat<=0:return false
	return (q._can_offer(WALTER) and q.schedule.offer("Walter",true,true)==WALTER and offer_ready(WALTER,p,a)) or (q.state.get(WALTER)=="on" and q._job_pet(WALTER)==p)
func _clear_jug()->void:
	_pickup_retry=0.
	CARRIER.free_prop(jug);jug=null
	CARRIER.free_prop(q.props.get(CASEY));q.props.erase(CASEY)
func reset_job(id:String)->void:
	if id==PERIMETER.ID:perimeter.suspend();return
	if id==CROAKER.ID:croaker.suspend();return
	if id==STILLNESS.ID:stillness.suspend();return
	if id==DOCK.ID:return # only the ordinary durable phase/claim; no owned prop
	if id==RUSTY.ID:rusty_job.reset();return
	if id==ROPE.ID:rope_job.suspend();return
	if id==PATROL.ID:patrol_job.suspend();return
	if id in MARKET.IDS:market.reset_job(id);return
	if id==CASEY:_clear_jug();jug_spot=-1
static func jug_art()->Node3D:
	var scene:=load(JUG) as PackedScene
	return scene.instantiate() as Node3D if scene!=null else null
func step(dt:float)->void:
	market.step(dt);patrol_job.step(dt);rope_job.step(dt);rusty_job.step(dt);dock_job.step(dt);stillness.step(dt);croaker.step(dt);perimeter.step(dt)
	_pickup_retry=maxf(0.,_pickup_retry-dt)
	_survey_left=maxf(0.,_survey_left-dt)
	# Native actor already animates flap, hop, flop and brush. Nothing
	# here invents a flight, launches a player or duplicates Walter.
	if q.state.get(WALTER)=="on" and phase(WALTER)<2:
		var p:Pet=q._job_pet(WALTER)
		var a=_actor(WALTER)
		if is_instance_valid(p) and CARRIER.eligible(main,p,true) and _contact(p,a,5.):
			var flight:String=a.extra.get("fly","")
			var old:=phase(WALTER)
			if (old==0 and flight=="flap") or (old==1 and flight=="flop"):
				if q.schedule.set_phase(WALTER,Game.wallet_owner(p),old,old+1,true):
					Anime.emote(p,"shock" if old==1 else "sparkle",.8)
					q._note(objective(WALTER),p)
	if q.state.get(CASEY)!="on":
		if is_instance_valid(jug) or q.props.has(CASEY):_clear_jug()
		return
	var p:Pet=q._job_pet(CASEY)
	if not is_instance_valid(p):
		_clear_jug();return
	if phase(CASEY)==0:
		var deck:=_deck()
		var expected:=deck.to_global(DECK_SPOTS[jug_spot]) if is_instance_valid(deck) and jug_spot>=0 else Vector3.INF
		if not expected.is_finite() or p.global_position.distance_to(expected)>24.:
			_clear_jug();return
		if not is_instance_valid(jug):
			if _pickup_retry>0.:return
			_pickup_retry=.5
			var at:=_ground(deck,jug_spot)
			if not at.is_finite():return
			jug=jug_art()
			if not is_instance_valid(jug):return
			jug.name="CaseyQuestSpareJug";deck.add_child(jug);jug.global_position=at
		if CARRIER.eligible(main,p,true) and _contact(p,jug,1.3):
			OFFERS.publish(p,jug,"Pick up Casey’s spare jug","interact",1.31)
		return
	if is_instance_valid(jug):CARRIER.free_prop(jug);jug=null
	var art:Node3D=q.props.get(CASEY)
	if is_instance_valid(art) and art.get_parent()==p.model_root:return
	CARRIER.free_prop(art);q.props.erase(CASEY)
	art=jug_art()
	if is_instance_valid(art):
		p.model_root.add_child(art);art.position=Vector3(.28,p.body_h*.75,-.15);q.props[CASEY]=art
func press(id:String,p:Pet)->bool:
	if id==PERIMETER.ID:return perimeter.press(p)
	if id==CROAKER.ID:return croaker.press(p)
	if id==STILLNESS.ID:return stillness.press(p)
	if id==DOCK.ID:return dock_job.press(p)
	if id==RUSTY.ID:return rusty_job.press(p)
	if id==ROPE.ID:return rope_job.press(p)
	if id==PATROL.ID:return patrol_job.press(p)
	if id in MARKET.IDS:return market.press(id,p)
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var giver=_actor(id)
	var seat:=CARRIER.owner(main,p)
	if seat<=0:return false
	if q._can_offer(id):
		if not _contact(p,giver) or not offer_ready(id,p,giver) or q.schedule.offer(q.JOBS[id].giver,true,true)!=id:return false
		var site:=_surveyed if id==CASEY else -1
		if not q.schedule.accept(id,seat,true,true):return false
		if q.state.get(id)=="done":q._reset_job(id,false)
		q.state[id]="on";q.carrier_seat[id]=seat;q.remote_claims[id]=main.player(seat).remote
		q._seen[p]=p.last_interact_t
		if id==WALTER:
			# Schedule the existing routine's normal attempt rather than
			# spawning a new flight/teleport. The actual flop must occur.
			giver.extra["next_fly"]=minf(float(giver.extra.get("next_fly",giver.clock+2.4)),giver.clock+2.4)
		else:jug_spot=site
		giver.say(q.JOBS[id].ask);giver.play_act()
		q._note(title(id)+": "+objective(id),p)
		step(0.)
		return true
	if q.state.get(id)!="on" or q._job_pet(id)!=p:return false
	if id==CASEY and phase(id)==0:
		if not _contact(p,jug,1.3):return false
		if not q.schedule.set_phase(id,seat,0,1,true):return false
		q._seen[p]=p.last_interact_t;step(0.)
		p.play_sound("tap");Anime.emote(p,"sparkle",.65);q._note(objective(id),p)
		return true
	if not _contact(p,giver) or (id==WALTER and (phase(id)!=2 or giver.extra.get("fly","")!="")) or (id==CASEY and (phase(id)!=1 or not is_instance_valid(q.props.get(CASEY)))):return false
	q._seen[p]=p.last_interact_t
	if q.schedule.complete(id,seat,true,true)!=q.JOBS[id].pay:return false
	q.state[id]="done";q.completed_seats[id]=seat;q.done_count+=1;q.carrier_seat.erase(id);q.carrier.erase(id)
	if id==CASEY:_clear_jug()
	giver.say(q.JOBS[id].done)
	if id==WALTER:giver.hold("brush",1.1)
	else:giver.play_act()
	Anime.emote(giver,"hearts",1.0);Anime.emote(p,"sparkle",1.1)
	Game.add_gold(q.JOBS[id].pay,seat);q._note("%s complete: +%d gold."%[title(id),q.JOBS[id].pay],p)
	Sfx.play("bell",p.global_position,-4.0,1.6,0.0)
	return true
func target(id:String,slot:int):
	if id==PERIMETER.ID:return perimeter.target(slot)
	if id==CROAKER.ID:return croaker.target(slot)
	if id==STILLNESS.ID:return stillness.target(slot)
	if id==DOCK.ID:return dock_job.target(slot)
	if id==RUSTY.ID:return rusty_job.target(slot)
	if id==ROPE.ID:return rope_job.actor() if q.state.get(id)=="on" and q.carrier_seat.get(id,0)==slot else null
	if id==PATROL.ID:return patrol_job.actor() if q.state.get(id)=="on" and q.carrier_seat.get(id,0)==slot else null
	if id in MARKET.IDS:return market.target(id,slot)
	if id not in IDS or q.state.get(id)!="on" or q.carrier_seat.get(id,0)!=slot:return null
	if id==CASEY and phase(id)==0:return jug if is_instance_valid(jug) else null
	return _actor(id)
func wire(rows:Array,viewer:Pet,slot:int)->void:
	market.wire(rows,viewer,slot);rusty_job.wire(rows,viewer)
	if q.carrier_seat.get(CASEY,0)!=slot or q.state.get(CASEY)!="on":return
	if phase(CASEY)==0:q._wire_prop(rows,"casey:jug","casey_jug",jug,viewer)
	elif phase(CASEY)==1:
		var p:Pet=q._job_pet(CASEY)
		if is_instance_valid(p):q._wire_prop(rows,"cargo:"+CASEY,"casey_jug",q.props.get(CASEY),viewer,p)
