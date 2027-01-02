extends RefCounted
## One normal Boxing Bear, loaned from the summit ring for genuine checkpoint encounters.
const ROUTES := preload("res://scripts/upper_route_checkpoints.gd")
const ESCAPE := preload("res://scripts/visual/checkpoint_bear_escape.gd")
const HOME_PRIVACY := preload("res://scripts/world/stump_privacy.gd")
const SAFE_HOME := "stump_home"
# The authored opening escort walks directly through these three trigger
# footprints. A normal checkpoint challenge must wait until the Queen's
# opening chapter ends; legacy/unenrolled adventures use the original rule.
const OPENING_ESCORT_KETTLES := ["jade_valley", "honey_bog", "bee_cave"]
const HITS := 5
const RANGE := 24.0
var story
var receipts: Dictionary = {}
var pending: Dictionary = {} # one campaign-wide unresolved kettle
var proposed_slots: Dictionary = {}
var retry_slot := 0
var retrying := false
var active_retry_slot := 0
var killed: Dictionary = {} # actual Bear-caused lethal seat receipts, not rewards
var last: Dictionary = {}
var _wagon_foot_rearm: Dictionary = {}
var site := ""
var anchor := Vector3.ZERO
var hp := 0
var cooldown := 0.0
var tell := -1.0
var strike_pending := false
var boxing_attack_index:=0
var chase_started:=-1.0
var fight_move_speed:=2.6
var fight_cadence:=1.0
var landed := false
var hit_at: Dictionary = {}
var damage: Dictionary = {}
var action_seen: Dictionary = {}
var original: Dictionary = {}
var departure:Dictionary={}
var departure_serial:=0
var clock := 0.0
var queued: Array = []
var landing_rise := 1.6
var landing_started := -1.0
static var _ids: Array[String] = []
static var _registered_ids: Array[String] = []

func setup(owner) -> void:
	story = owner

## Physical registration includes the peaceful home, but only public
## checkpoint encounters require a Bear reward. Keep owner/stream counts exact.
static func registered_ids() -> Array[String]:
	if not _registered_ids.is_empty():return _registered_ids
	var ids: Array[String] = []
	for row in ROUTES.LEGACY:
		ids.append(str(row[0]))
	for row in ROUTES.SITES:
		if not Game.SHARED_CHECKPOINT_CENTERS.has(str(row[3])):
			ids.append(str(row[3]))
	_registered_ids=ids
	return _registered_ids

static func required_ids() -> Array[String]:
	if _ids.is_empty():
		for id in registered_ids():
			if id!=SAFE_HOME:_ids.append(id)
	return _ids

## This progression counts only unique, authored kettle victories,
## never attempted encounters, ordinary breakable pots or wallet honey.
func combat_profile()->Vector2:
	var wins:=0
	var ids:=required_ids()
	for id in receipts:
		if ids.has(id):wins+=1
	var progress:=clampf(float(wins)/maxf(1.,float(ids.size()-1)),0.,1.)
	return Vector2(lerpf(2.6,4.1,progress),lerpf(1.0,1.32,progress))

func all_rewarded() -> bool:
	for id in required_ids():
		if not receipts.has(id):
			return false
	return not required_ids().is_empty()

func has_pending() -> bool:
	return not pending.is_empty()

func save_state() -> Dictionary:
	return {"rewarded":receipts.keys(),"pending":pending.keys(),"proposed_slots":proposed_slots.keys(),"retry_slot":retry_slot if retry_slot>0 else active_retry_slot}

func restore(data: Variant) -> void:
	_retire()
	receipts.clear()
	pending.clear()
	proposed_slots.clear()
	killed.clear()
	retry_slot=0
	active_retry_slot=0
	last.clear()
	_wagon_foot_rearm.clear()
	queued.clear()
	if not data is Dictionary:return
	for kind in ["rewarded","pending"]:
		var items = data.get(kind,[])
		if not items is Array:continue
		for id in items:
			if id is String and required_ids().has(id):
				if kind=="rewarded":receipts[id]=true
				elif not receipts.has(id) and pending.is_empty():pending[id]=true
	if has_pending():
		var slots=data.get("proposed_slots",[])
		if slots is Array:
			for slot in slots:
				if (slot is int or slot is float) and int(slot)>=1 and int(slot)<=5:proposed_slots[int(slot)]=true
		var saved_retry=data.get("retry_slot",0)
		if (saved_retry is int or saved_retry is float) and int(saved_retry)>=1 and int(saved_retry)<=5:retry_slot=int(saved_retry)

func _eligible(p: Pet) -> bool:
	if not is_instance_valid(p) or not p.controlled or not p.can_return_to_checkpoint():return false
	var main=story.main
	var slot:=Game.input_slot(p.prefix)
	var pl=main.player(slot)
	if pl==null or pl.leaving or pl.pet!=p:return false
	return not pl.remote or (main.net and main.net.quest_remote_owner(slot,p) and main.net.snow_remote_ready(slot))

## A native wagon's own physical deck is travel, not an on-foot
## checkpoint approach. Do not infer transport from movement speed, a
## nearby rail, or the name of an unrelated floor.
static func native_wagon_passenger(p: Pet) -> bool:
	if not is_instance_valid(p):return false
	if p.has_meta("jade_cart_ride") or p.has_meta("jade_incline_ride"):return true
	for i in p.get_slide_collision_count():
		var contact:=p.get_slide_collision(i)
		var body=contact.get_collider()
		if contact.get_normal().y<=.4 or not body is AnimatableBody3D:continue
		var owner=body.get_parent()
		if is_instance_valid(owner) and owner.get_script()!=null and owner.get_script().resource_path=="res://scripts/jade_shuttle_cart.gd" and owner.get("_cart")==body:return true
	return false

func _wagon_contact_blocked(p: Pet) -> bool:
	if native_wagon_passenger(p):
		last.erase(p)
		_wagon_foot_rearm[p]=true
		return true
	return _wagon_foot_rearm.has(p) and not p.is_on_floor()

func _genuine_contact(p: Pet) -> bool:
	if _wagon_contact_blocked(p):return false
	var sample: Dictionary=last.get(p,{})
	if sample.is_empty() or clock-float(sample.get("since",0.0))<.35:return false
	var prev: Vector3=sample.pos
	var step: Vector3=p.global_position-prev
	var genuine:=step.length()<=1.5 and (step.slide(Vector3.UP).length()>=.002 or float(sample.get("moved",0.0))>=clock-.12)
	if genuine:_wagon_foot_rearm.erase(p)
	return genuine

func _opening_reserved(id:String) -> bool:
	return id in OPENING_ESCORT_KETTLES and Game.opening_chapter.enrolled() and not Game.opening_chapter.complete()

## Return true only for an already-cleared kettle and genuine crossing.
## A new kettle is an unresolved proposal: no save, pad switch or ignition.
func contact(fire: Campfire,p: Pet) -> bool:
	if not story._authority() or not story.main.is_playing() or not _eligible(p):return false
	var id:=str(fire.get_meta("checkpoint_site",""))
	if not registered_ids().has(id) or fire.seat_pads.size()!=5:return false
	if not story.main.level.campfires.has(fire):return false
	if not _genuine_contact(p):return false
	# Home remains a real five-seat save/lighting checkpoint even with
	# a pending public battle. The existing breakable home pot is separate.
	if id==SAFE_HOME:return true
	if receipts.has(id):return true
	if _opening_reserved(id):
		story.main._flash("Finish the Queen's opening quest, then return to challenge this kettle.")
		return false
	if has_pending() and not pending.has(id):
		story.main._flash("Defeat the Bear before the next kettle can be unlocked.")
		return false
	if not has_pending():
		pending[id]=true
		proposed_slots.clear()
	var slot:=Game.input_slot(p.prefix)
	proposed_slots[slot]=true
	if retry_slot>0 and story.main.player(retry_slot)==null:retry_slot=0
	if retry_slot>0 or site==id or not queued.is_empty():return false
	queued.append({"id":id,"arena":id,"at":fire.global_position,"pet":p,"expires":clock+90.0,"next":clock,"retry":false})
	if id=="chasm_bell_tower":story.main._flash("The Bear challenges you at a crossing bank.")
	return false

func _fire_for(id: String) -> Campfire:
	for f in story.main.level.campfires:
		if is_instance_valid(f) and str(f.get_meta("checkpoint_site",""))==id:return f
	return null

func _last_kettle(slot: int) -> Campfire:
	var saved:=Game.checkpoint_for(slot)
	for f in story.main.level.campfires:
		if is_instance_valid(f) and f.seat_pads.size()==5 and required_ids().has(str(f.get_meta("checkpoint_site",""))) and f.checkpoint_position().distance_to(saved)<.12:return f
	return null

## Wait for actual Pet death/streaming respawn at the still-owned old kettle.
## The same pending challenge moves its arena, not the proposed reward ID.
func _queue_retry() -> void:
	if not has_pending() or retry_slot<=0 or not site.is_empty() or not queued.is_empty():return
	var pl=story.main.player(retry_slot)
	if pl==null or pl.leaving:retry_slot=0;return
	var p: Pet=pl.pet
	if not _eligible(p):return
	var spawn:=Game.checkpoint_spawn_for(retry_slot)
	if not spawn.is_finite() or p.global_position.distance_to(spawn)>5.0:return
	# The Bear never follows a defeated hero into the private home.
	# Keep the original reward pending, and allow genuine re-entry there.
	if not HOME_PRIVACY.foot_allowed("bear",spawn,1.05):
		retry_slot=0
		return
	var old:=_last_kettle(retry_slot)
	if old==null:return # do not invent a new saved position
	var arena_id:=str(old.get_meta("checkpoint_site",""))
	var reward_id:=str(pending.keys()[0])
	if _opening_reserved(reward_id) or _opening_reserved(arena_id):return
	queued.append({"id":reward_id,"arena":arena_id,"at":old.global_position,"pet":p,"expires":clock+90.0,"next":clock,"retry":true})
	if arena_id=="chasm_bell_tower":story.main._flash("The Bear follows! Meet him at a crossing bank.")
	else:story.main._flash("The Bear followed you back to your last kettle!")
func _floor(p: Vector3,low:=1.4) -> Dictionary:
	var b: Npc=story.bear
	var exclude:Array[RID]=[b.get_rid()]
	for pet in story.main.all_pets():
		if is_instance_valid(pet) and pet is CollisionObject3D:exclude.append(pet.get_rid())
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.1,p+Vector3.DOWN*low,1,exclude)
	var hit:=b.get_world_3d().direct_space_state.intersect_ray(q)
	# Bear must land on real stable terrain/deck, not an actor or movable prop.
	return hit if not hit.is_empty() and hit.collider is StaticBody3D else {}

func _landing(at: Vector3,p: Pet,id:="") -> Vector3:
	var b: Npc=story.bear
	if not is_instance_valid(b) or id==SAFE_HOME or not HOME_PRIVACY.foot_allowed("bear",at,maxf(.35,b.height*.35)):return Vector3.INF
	var space:=b.get_world_3d().direct_space_state
	# The needle's square is a compact landing: he comes
	# down on solid ground nearby instead, once somebody's there.
	var constrained:=id=="chasm_bell_tower"
	landing_rise=.8 if constrained else 1.6
	# These shoulders connect to existing authored player routes: both
	# Chasm crossing bank feet (native public-chasm walk test). Do not select a
	# random lower surface merely because it lies under the fire.
	var entrances: Array[Vector3]=[at]
	if id=="chasm_bell_tower":
		entrances=[Vector3(-1.6,8.42,-105.4),Vector3(0.6,8.42,-139.6)]
	var rings: Array = [1.5,2.5,3.8,5.5,7.0,9.0] if constrained else [4.8,7.0,10.0,14.0,18.0]
	for entrance in entrances:
		for ring in rings:
			for angle in range(16):
				var phi:=float(angle)*TAU/16.0
				var point:=entrance+Vector3(cos(phi),0,sin(phi))*float(ring)
				var floor:=_floor(point)
				if floor.is_empty() or floor.normal.y<.85:continue
				var pos: Vector3=floor.position+Vector3.UP*.04
				if not HOME_PRIVACY.foot_allowed("bear",pos,maxf(.35,b.height*.35)):continue
				if pos.distance_to(p.global_position)>RANGE or pos.distance_to(p.global_position)<3.5:continue
				var clear:=true
				for around in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
					var edge:=_floor(pos+around*.9)
					if edge.is_empty() or edge.normal.y<.8 or absf(edge.position.y-pos.y)>.32:clear=false;break
				if not clear:continue
				var shape:=CapsuleShape3D.new()
				shape.radius=.9;shape.height=3.0
				var query:=PhysicsShapeQueryParameters3D.new()
				query.shape=shape;query.collision_mask=1;query.exclude=[b.get_rid()]
				for height in [0.0,landing_rise*.5,landing_rise]:
					query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*(1.53+height))
					if not space.intersect_shape(query,1).is_empty():clear=false;break
				if not clear:continue
				for other in story.main.all_pets():
					if is_instance_valid(other) and other.global_position.distance_to(pos)<3.5:clear=false;break
				if clear and (not constrained or _connected_shoulder(entrance,pos)):return pos
	return Vector3.INF


func _connected_shoulder(from: Vector3,to: Vector3) -> bool:
	var b: Npc=story.bear
	var floor:=_floor(from)
	if floor.is_empty():return false
	var prior: Vector3=floor.position
	var extent:=ceili(from.distance_to(to)/.45)
	var shape:=CapsuleShape3D.new()
	shape.radius=.42;shape.height=1.5
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape;q.collision_mask=1;q.exclude=[b.get_rid()]
	for i in range(1,extent+1):
		var sample:=from.lerp(to,float(i)/extent)
		floor=_floor(sample)
		if floor.is_empty() or floor.normal.y<.73 or absf(floor.position.y-prior.y)>.42:return false
		prior=floor.position
		q.transform=Transform3D(Basis.IDENTITY,prior+Vector3.UP*.81)
		if not b.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return false
	return true

func _start(id: String,at: Vector3,p: Pet,arena_id:="",is_retry:=false) -> bool:
	var b: Npc=story.bear
	if not departure.is_empty() or not is_instance_valid(b) or not _eligible(p) or _wagon_contact_blocked(p):return false
	var arena:=id if arena_id.is_empty() else arena_id
	if not required_ids().has(id) or not required_ids().has(arena):return false
	if _opening_reserved(id) or _opening_reserved(arena):return false
	var pos:=_landing(at,p,arena)
	if not pos.is_finite():return false
	if arena=="chasm_bell_tower" and (p.global_position.distance_to(pos)>11.0 or absf(p.global_position.y-pos.y)>2.0):return false
	b.ensure_visual()
	if not b.has_visual():return false
	original={"home":b.home,"position":b.global_position,"facing":b.facing,"state":b.state}
	var profile:=combat_profile()
	fight_move_speed=profile.x;fight_cadence=profile.y
	site=id;anchor=at;hp=HITS;landed=false;cooldown=2.0/fight_cadence;tell=-1.0;strike_pending=false;boxing_attack_index=0;chase_started=-1.0
	retrying=is_retry;active_retry_slot=Game.input_slot(p.prefix) if is_retry else 0;retry_slot=0;killed.clear()
	hit_at.clear();damage.clear();action_seen.clear()
	b.home=pos
	b.extra["checkpoint_bear_controller"]=self
	b.extra["fight"]=true;b.extra["pose"]="idle";b.state="idle"
	b.global_position=pos+Vector3.UP*landing_rise;b.velocity=Vector3.ZERO
	b.reset_physics_interpolation()
	landing_started=clock
	b.hold("special",1.0)
	Anime.emote(b,"anger",1.5)
	story.main._flash("The Bear challenges this kettle! Win the Queen's honey pot.")
	return true

func _retire() -> void:
	if not site.is_empty() and is_instance_valid(story) and is_instance_valid(story.main):
		for p in story.main.all_pets():
			if is_instance_valid(p) and p.has_method("clear_injury_health"):p.clear_injury_health(&"checkpoint_bear")
	if (not site.is_empty() or not departure.is_empty()) and is_instance_valid(story) and is_instance_valid(story.bear):
		var b: Npc=story.bear
		if not departure.is_empty():
			b.visible=false
			b.collision_layer=int(departure.layer);b.collision_mask=int(departure.mask)
			b.set_physics_process(bool(departure.physics))
			b.extra.erase(ESCAPE.KEY)
			if is_instance_valid(b.model_root):b.model_root.rotation=departure.model_rotation
		b.extra.erase("checkpoint_bear_controller")
		b.extra.erase("checkpoint_bear_locomotion")
		b.extra["fight"]=false;b.extra["pose"]="sleep"
		b.home=original.get("home",b.home)
		b.global_position=original.get("position",b.home)
		b.facing=float(original.get("facing",b.facing))
		b.state="sleep";b.velocity=Vector3.ZERO;b.act_until=0.0
		if not departure.is_empty():b.visible=bool(departure.visible)
	departure.clear()
	site="";hp=0;original.clear();retrying=false;active_retry_slot=0;landing_started=-1.0

func camera_threat_for(p:Pet)->Node3D:
	if not site.is_empty() and hp>0 and landed and departure.is_empty() and _eligible(p) and HOME_PRIVACY.foot_allowed("bear",p.global_position) and p.global_position.distance_to(anchor)<RANGE and story._authority() and is_instance_valid(story.bear) and story.bear.visible:
		return story.bear
	return null

func _participants() -> Array[Pet]:
	var out: Array[Pet]=[]
	for p in story.main.all_pets():
		if p is Pet and _eligible(p) and HOME_PRIVACY.foot_allowed("bear",p.global_position) and p.global_position.distance_to(anchor)<RANGE:
			out.append(p)
	return out

## Genuine foot movement remains observable during the Bear's cosmetic
## victory departure. A previously earned public kettle can then accept
## a real revisit; stationary teleports still reset the original samples.
func _sample_contact_motion() -> void:
	for p in story.main.all_pets():
		if not p is Pet:
			last.erase(p);continue
		if _wagon_contact_blocked(p) or not _eligible(p):
			last.erase(p);continue
		var old: Dictionary=last.get(p,{})
		var since: float=old.get("since",clock)
		var moved: float=old.get("moved",-100.0)
		if not old.is_empty():
			var delta: Vector3=p.global_position-old.pos
			if delta.length()>1.5:since=clock;moved=-100.0
			elif delta.slide(Vector3.UP).length()>.002:moved=clock
		last[p]={"pos":p.global_position,"since":since,"moved":moved}

func tick(dt: float) -> void:
	if not story._authority() or not story.main.is_playing():
		last.clear()
		_wagon_foot_rearm.clear()
		return
	clock+=dt
	if not departure.is_empty():
		_sample_contact_motion()
		_tick_departure(dt)
		return
	_queue_retry()
	for item in queued.duplicate():
		if _opening_reserved(item.id) or _opening_reserved(item.arena) or clock>item.expires or not _eligible(item.pet) or item.pet.global_position.distance_to(item.at)>RANGE or receipts.has(item.id):
			queued.erase(item)
		elif site.is_empty() and not story.fight and clock>=item.next:
			item.next=clock+.5
			if _start(item.id,item.at,item.pet,item.arena,item.retry):
				queued.erase(item)
				break
	_sample_contact_motion()
	if site.is_empty():return
	var b: Npc=story.bear
	var party:=_participants()
	if party.is_empty() or not is_instance_valid(b) or b.global_position.distance_to(anchor)>RANGE+4.0:
		# A surviving nearby teammate keeps the actual fight. Only once no
		# live participant remains do Bear-caused deaths reset the same
		# challenge at a real previous kettle.
		if party.is_empty() and not killed.is_empty():
			var slots:=killed.keys()
			slots.sort()
			retry_slot=int(slots[0])
			for slot in slots:
				if proposed_slots.has(slot):
					retry_slot=int(slot);break
		_retire()
		killed.clear()
		return
	if not landed:
		# CharacterBody3D can retain its previous summit floor flag for a
		# physics frame after relocation. Confirm the new actual floor.
		var support:=_floor(b.global_position,.24)
		landed=b.is_on_floor() and not support.is_empty() and support.normal.y>=.80 and absf(b.global_position.y-support.position.y)<=.18
		if landed:_boxing_hold(b,"bear_landing",.42)
		elif landing_started>=0.0 and clock-landing_started>3.0:
			# Unsupported arrival must not leave an invulnerable floating Bear.
			# The unresolved receipt remains available via an actual re-entry.
			_retire()
			story.main._flash("The Bear needs solid ground. Step away and return to the kettle.")
		return
	for p in party:
		var stamp: float=p.last_action_t
		if stamp!=float(action_seen.get(p,-10.0)) and p.power_t-stamp<.15:
			action_seen[p]=stamp
			receive_hit(b,Vector3.ZERO,1.0,p)
			if site.is_empty():return
	cooldown-=dt
	if tell>=0.0:
		tell-=dt
		if tell<0.0:
			if not strike_pending:
				# The authored jab and hook both pass their actual contact
				# pose at .21 seconds. No change to the combat strike clock.
				var jab:=boxing_attack_index%2==0
				boxing_attack_index+=1
				if not _boxing_hold(b,"bear_boxing_jab" if jab else "bear_boxing_hook",.60 if jab else .80,fight_cadence):
					b.play_act()
					if is_instance_valid(b.anim) and b.anim.has_animation("act"):
						b.anim.speed_scale=fight_cadence
						b.act_until=b.clock+b.anim.get_animation("act").length/fight_cadence
				tell=.21/fight_cadence
				strike_pending=true
				return
			strike_pending=false
			for p in party:
				var off: Vector3=p.global_position-b.global_position
				if absf(off.y)>1.6 or off.slide(Vector3.UP).length()>2.8 or not _clear_line(p,b):continue
				var slot:=Game.input_slot(p.prefix)
				# Actual seat survives roster swaps. A real recovery cleared
				# that source; returning to a surviving party starts healthy.
				if p.get_injury_health(&"checkpoint_bear")==3:damage.erase(slot)
				var n:=int(damage.get(slot,0))+1
				damage[slot]=n
				p.set_injury_health(maxi(0,3-n),&"checkpoint_bear")
				if n>=3:
					if p.die(off.normalized()*5.0,false,"checkpoint_bear"):killed[slot]=true
				else:p.knocked(off.normalized()*1.6)
			story.main.feel(b.global_position,.75,8.0)
			cooldown=2.4/fight_cadence
	elif cooldown<=0.0:
		for p in party:
			if p.global_position.distance_to(b.global_position)<3.3:
				tell=.65/fight_cadence
				if not _boxing_hold(b,"bear_boxing_guard",.65,fight_cadence):b.hold("crouch",tell)
				Anime.emote(b,"anger",.7/fight_cadence);break

## Authored motions are visual dispatch only. A missing clip never
## changes gameplay and no reaction cuts across a telegraph/contact.
func _boxing_hold(b:Npc,clip:String,duration:float,rate:=1.0)->bool:
	if not is_instance_valid(b.anim) or not b.anim.has_animation(clip):return false
	b.hold(clip,duration/rate)
	b.anim.speed_scale=rate
	return true

func _boxing_reaction(b:Npc,clip:String,duration:float)->void:
	if tell>=0. or strike_pending or not departure.is_empty() or b.clock<b.act_until:return
	_boxing_hold(b,clip,duration,fight_cadence)

func _clear_line(p: Pet,b: Npc) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(b.global_position+Vector3.UP*1.1,p.global_position+Vector3.UP*.7,1,[b.get_rid(),p.get_rid()])
	return b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func bear_want(b: Npc) -> Vector3:
	b.state="idle"
	if not landed or tell>=0.0:return _stop_chase(b)
	var closest: Pet=null
	var dist:=INF
	for p in _participants():
		var d:=p.global_position.distance_to(b.global_position)
		if d<dist:closest=p;dist=d
	if closest==null:return _stop_chase(b)
	var to:=closest.global_position-b.global_position
	b.facing=lerp_angle(b.facing,atan2(to.x,to.z),.10)
	if dist<2.4 or absf(to.y)>1.6:return _stop_chase(b)
	var direction:=to.slide(Vector3.UP).normalized()
	var ahead:=b.global_position+direction*1.3
	var floor:=_floor(ahead)
	if floor.is_empty() or floor.normal.y<.8 or absf(floor.position.y-b.global_position.y)>.5:return _stop_chase(b)
	if ahead.distance_to(anchor)>RANGE-2.0:return _stop_chase(b)
	b.state="walk"
	if chase_started<0.:chase_started=clock
	# Upright boxer for close approach and first half of a chase; brief
	# knuckle-running bursts only on genuinely moving distant pursuit.
	# Readable upright and short armored-knuckle bursts accelerate
	# only as real kettle victories advance, bounded at late-game pace.
	var was_burst:bool=b.extra.get("checkpoint_bear_locomotion","")=="bear_gorilla_run"
	var burst:=fposmod((clock-chase_started)*fight_cadence,3.4)>1.7 and dist>(5.1 if was_burst else 6.) and b.velocity.slide(Vector3.UP).length()>(1.1 if was_burst else 1.4)
	b.extra["checkpoint_bear_locomotion"]="bear_gorilla_run" if burst else "bear_boxing_shuffle"
	return direction*minf(4.5,fight_move_speed*(1.12 if burst else 1.0))

func _stop_chase(b:Npc)->Vector3:
	chase_started=-1.
	b.extra.erase("checkpoint_bear_locomotion")
	return Vector3.ZERO

func receive_hit(b: Npc,_direction: Vector3,force: float,by: Node3D) -> void:
	if not departure.is_empty() or hp<=0 or site.is_empty() or not landed or not by is Pet or force<.7 or not _eligible(by):return
	if not HOME_PRIVACY.foot_allowed("bear",by.global_position) or by.global_position.distance_to(anchor)>RANGE or absf(by.global_position.y-b.global_position.y)>1.6:return
	var reach:=by.global_position.distance_to(b.global_position)
	if reach>3.2:
		# A genuine close attack that misses the existing reach can get a
		# dodge pose. The original distance rejection is unmodified.
		if reach<=4.1 and _clear_line(by,b):_boxing_reaction(b,"bear_boxing_dodge",.58)
		return
	if not _clear_line(by,b):return
	if clock-float(hit_at.get(by,-100.0))<.65:
		# Existing repeat-hit immunity is now readable as a block rather
		# than a silent rejection; it does not grant new immunity.
		_boxing_reaction(b,"bear_boxing_block",.48)
		return
	hit_at[by]=clock;hp-=1
	b.squash=.13
	if hp>0:
		_boxing_reaction(b,"bear_boxing_stagger",.42)
		story.main._flash("Bear: %d hits remaining" % hp)
		return
	var won_site:=site
	var winner_fire:=_fire_for(won_site)
	var commit_here:=not retrying and is_instance_valid(winner_fire)
	var party:=_participants()
	_reward_visual(b.global_position)
	receipts[won_site]=true
	pending.erase(won_site)
	# Never move a player forward after a retry at their old kettle.
	# Only physical proposers who are still local to the original battle
	# can establish it immediately. Everyone else may actually revisit.
	if commit_here:
		for p in party:
			if proposed_slots.has(Game.input_slot(p.prefix)) and p.global_position.distance_to(winner_fire.global_position)<RANGE:
				winner_fire.commit_bear_checkpoint(p)
	proposed_slots.clear();killed.clear();retry_slot=0;queued.clear()
	for p in story.main.all_pets():
		if is_instance_valid(p) and p.has_method("clear_injury_health"):p.clear_injury_health(&"checkpoint_bear")
	_begin_departure(b,party)
	story.main._flash("Honey pot won for the Queen! (%d/%d kettle pots)" % [receipts.size(),required_ids().size()])


## Reward/checkpoint commits above are immediate and exactly once.
## Only the authentic actor's presentation remains during the leap; no
## combat collision, strike, or next encounter can race this exit.
func _begin_departure(b:Npc,party:Array)->void:
	departure_serial+=1
	var from:=b.global_position
	var end:=ESCAPE.destination(b,party)
	departure={"from":from,"to":end,"age":0.0,"layer":b.collision_layer,"mask":b.collision_mask,"physics":b.is_physics_processing(),"visible":b.visible,"model_rotation":b.model_root.rotation if is_instance_valid(b.model_root) else Vector3.ZERO,"relocated":false}
	hp=0;landed=false;strike_pending=false;tell=-1.0
	b.extra.erase("checkpoint_bear_locomotion")
	b.extra["fight"]=false;b.extra["pose"]="idle"
	b.state="flung";b.velocity=Vector3.ZERO
	b.set_physics_process(false);b.collision_layer=0;b.collision_mask=0
	var direction:Vector3=(end-from).slide(Vector3.UP)
	if direction.length()>.1:b.facing=atan2(direction.x,direction.z)
	if is_instance_valid(b.model_root):b.model_root.rotation.y=b.facing
	b.ensure_visual()
	b.hold("bear_escape_jump" if b.anim and b.anim.has_animation("bear_escape_jump") else "special",ESCAPE.HIDE_AT)
	_publish_departure(b)

func _publish_departure(b:Npc)->void:
	var packet:Array=[departure_serial,departure.from,departure.to,float(departure.age)]
	b.extra[ESCAPE.KEY]=packet
	ESCAPE.observe(b,packet)

func _tick_departure(dt:float)->void:
	var b:Npc=story.bear
	if not is_instance_valid(b):_retire();return
	departure.age+=dt
	var t:float=departure.age
	if t<ESCAPE.HIDE_AT:
		b.global_position=ESCAPE.trajectory(departure.from,departure.to,t)
	elif t<ESCAPE.RELOCATE_AT:
		# Conceal inside the sculpted cloud before any world-position return.
		b.global_position=departure.to
		b.visible=false
	elif not departure.relocated:
		b.visible=false
		b.global_position=original.get("position",b.home)
		b.reset_physics_interpolation()
		departure.relocated=true
	if t>=ESCAPE.FINISH_AT:
		_retire()
		return
	_publish_departure(b)

## Visible, non-collectible presentation of the actual existing honey jar.
## Its award is the single campaign receipt, not a second wallet pickup.
func _reward_visual(at: Vector3) -> void:
	var path:="res://assets/models/props/honey_jar.glb"
	if not ResourceLoader.exists(path):return
	var packed:=load(path) as PackedScene
	if packed==null:return
	var jar:=packed.instantiate() as Node3D
	if jar==null:return
	story.main.add_child(jar)
	jar.global_position=at+Vector3.UP*1.7
	jar.scale=Vector3.ONE*.75
	var tween:=jar.create_tween().set_parallel(true)
	tween.tween_property(jar,"position",jar.position+Vector3.UP*1.5,1.3)
	tween.tween_property(jar,"rotation:y",jar.rotation.y+TAU,1.3)
	tween.chain().tween_property(jar,"scale",Vector3.ONE*.001,.35)
	tween.chain().tween_callback(jar.queue_free)
