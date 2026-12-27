extends RefCounted
## Real Rusty's woodpile: four collision-checked shoves of an original crate.
## No carry inventory, no transport/quest teleport and no automatic route.
const ID:="rusty_loading"
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const LAND:=preload("res://scripts/world/lantern_land.gd")
const CRATE:="res://assets/shared/world_detail/wooden_crate_02.glb"
const GOAL:=4
const PUSH:=.65
const END_GAP:=1.12
const DIRECTIONS:=[Vector3(0,0,1),Vector3(-1,0,0),Vector3(0,0,-1),Vector3(1,0,0),Vector3(.707,0,.707),Vector3(-.707,0,.707),Vector3(.707,0,-.707),Vector3(-.707,0,-.707)]
var q
var main
var lane:=-1
var crate:CharacterBody3D
var anchor:Node3D
var _art:Node3D
var _clock:=0.
var _retry:=0.
var _cache:Dictionary={}
func setup(owner):
	q=owner;main=q.main;return self
func actor():
	var a=main.folk.by_name.get("Rusty") if is_instance_valid(main.folk) else null
	return a if is_instance_valid(a) and a.role=="rat" and a.has_visual() and a.is_visible_in_tree() and not a.hidden_for_player and a.state not in ["flung","down"] else null
func stack()->StaticBody3D:
	var a=main.folk.by_name.get("Rusty") if is_instance_valid(main.folk) else null
	var s=a.extra.get("loading_stack") if is_instance_valid(a) else null
	return s if is_instance_valid(s) and s is StaticBody3D and s.get_parent()==main.folk and s.is_inside_tree() else null
func nominal(s:StaticBody3D,i:int,phase_:int)->Vector3:
	var direction:Vector3=DIRECTIONS[i]
	# Work beside the stack, never across Rusty's own pickup pocket.
	var beside:=Vector3(-direction.z,0.,direction.x)
	var v:Vector3=s.global_position+direction*(END_GAP+(GOAL-phase_)*PUSH)+beside*.85
	v.y=LAND.ground_y(v.x,v.z)
	return v
func _floor(s:StaticBody3D,at:Vector3,radius:float,except:Array[RID])->Vector3:
	var centre:=Vector3.INF
	var space:=s.get_world_3d().direct_space_state
	for off in [Vector3.ZERO,Vector3(radius,0,0),Vector3(-radius,0,0),Vector3(0,0,radius),Vector3(0,0,-radius)]:
		var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+off+Vector3.UP*.42,at+off-Vector3.UP*.32,1,except))
		if h.is_empty() or not h.collider is StaticBody3D or h.normal.y<.88 or absf(h.position.y-at.y)>.22:return Vector3.INF
		if off==Vector3.ZERO:centre=h.position
		elif absf(h.position.y-centre.y)>.10:return Vector3.INF
	return centre
func _clear(s:StaticBody3D,at:Vector3,size:Vector3,except:Array[RID])->bool:
	var shape:=BoxShape3D.new();shape.size=size
	var scan:=PhysicsShapeQueryParameters3D.new();scan.shape=shape;scan.collision_mask=1|8;scan.exclude=except
	scan.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(size.y*.5+.035))
	return s.get_world_3d().direct_space_state.intersect_shape(scan,1).is_empty()
func _slot(p:Pet,s:StaticBody3D,i:int,phase_:int,with_player:bool)->Vector3:
	var excludes:Array[RID]=[p.get_rid()]
	if is_instance_valid(crate):excludes.append(crate.get_rid())
	var at_nominal:=nominal(s,i,phase_)
	var a=main.folk.by_name.get("Rusty")
	var work:Vector3=a.extra.get("spots",[s.global_position])[0] if is_instance_valid(a) else s.global_position
	if at_nominal.slide(Vector3.UP).distance_to(work.slide(Vector3.UP))<.92:return Vector3.INF
	var floor:=_floor(s,at_nominal,.32,excludes)
	if not floor.is_finite() or not _clear(s,floor,Vector3(.64,.70,.64),excludes):return Vector3.INF
	if with_player:
		var at:Vector3=floor+DIRECTIONS[i]*1.25
		at.y=LAND.ground_y(at.x,at.z)
		var size:=Vector3(maxf(.76,p.col.shape.size.x),maxf(.8,p.body_h),maxf(.76,p.col.shape.size.z)) if p.col.shape is BoxShape3D else Vector3(.9,1.1,.9)
		var pad:=_floor(s,at,maxf(size.x,size.z)*.45,excludes)
		if not pad.is_finite() or not _clear(s,pad,size,excludes):return Vector3.INF
	return floor
func survey(p:Pet)->int:
	var s:=stack()
	var a=actor()
	if not is_instance_valid(s) or not is_instance_valid(a) or p.global_position.distance_to(s.global_position)>14. or a.global_position.distance_to(s.global_position)>8.:return -1
	var key:=p.get_instance_id()
	for old in _cache.keys():
		if _cache[old].until<=_clock or not is_instance_valid(_cache[old].pet):_cache.erase(old)
	var old:Dictionary=_cache.get(key,{})
	var body:Variant=[p.body_h,p.col.shape.size if p.col.shape is BoxShape3D else Vector3.ZERO]
	if not old.is_empty() and old.stack==s and old.body==body:return old.index
	var chosen:=-1
	for i in DIRECTIONS.size():
		var okay:=true
		var previous:=Vector3.INF
		for step_ in range(GOAL+1):
			var floor:=_slot(p,s,i,step_,step_<GOAL)
			if not floor.is_finite() or (previous.is_finite() and absf(previous.y-floor.y)>.10):okay=false;break
			previous=floor
		if okay:
			# Native midway clearance avoids advertising a lane with a
			# thin obstruction between two otherwise valid endpoints.
			for stage in range(GOAL):
				var mid:=nominal(s,i,stage).lerp(nominal(s,i,stage+1),.5)
				var exc:Array[RID]=[p.get_rid()]
				var floor:=_floor(s,mid,.32,exc)
				if not floor.is_finite() or not _clear(s,floor,Vector3(.64,.70,.64),exc):okay=false;break
		if okay:chosen=i;break
	_cache[key]={"pet":p,"stack":s,"body":body,"until":_clock+1.,"index":chosen}
	return chosen
func offer_ready(p:Pet,a)->bool:
	return is_instance_valid(a) and a==actor() and ResourceLoader.exists(CRATE) and survey(p)>=0
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Rusty’s loading bay"
func objective()->String:
	return "Push the loose crate toward Rusty’s woodpile from behind with Interact (%d/%d). No lifting."%[maxi(0,phase()),GOAL] if phase()<GOAL else "The crate is at the pile. Report to Rusty."
static func crate_art()->Node3D:
	var scene:=load(CRATE) as PackedScene
	if scene==null:return null
	var art:=scene.instantiate() as Node3D
	var bounds:=Kit._bounds(art)
	if bounds.size.length_squared()<=.001:art.free();return null
	var scale_:float=.60/maxf(bounds.size.x,bounds.size.z)
	var root:=Node3D.new();art.scale=Vector3.ONE*scale_;art.position=-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_
	root.add_child(art);return root
func clear()->void:
	CARRIER.free_prop(crate);crate=null;_art=null;_retry=0.
func reset()->void:
	clear();CARRIER.free_prop(anchor);anchor=null;lane=-1;_cache.clear()
func suspend()->void:
	if is_instance_valid(_art):_art.position=Vector3.ZERO
func to_save()->Dictionary:return {"lane":lane}
func restore(value)->void:
	reset()
	if value is Dictionary:
		var n=value.get("lane",-1)
		if (n is int or n is float) and int(n)==n and n>=0 and n<DIRECTIONS.size():lane=int(n)
	if q.state.get(ID)=="on" and (lane<0 or phase()<0 or phase()>GOAL):
		q.state[ID]="";q.carrier_seat.erase(ID)
func _target(s:StaticBody3D)->void:
	if not is_instance_valid(anchor):
		anchor=Node3D.new();anchor.name="RustyLoadingTarget";q.add_child(anchor)
	anchor.global_position=nominal(s,lane,phase())
func step(dt:float)->void:
	_clock+=dt;_retry=maxf(0.,_retry-dt)
	if q.state.get(ID)!="on" or lane<0:
		if is_instance_valid(crate) or is_instance_valid(anchor):reset()
		return
	var s:=stack();var p:Pet=q._job_pet(ID)
	if not is_instance_valid(s) or not is_instance_valid(p):clear();return
	if phase()>=GOAL:
		if is_instance_valid(anchor):CARRIER.free_prop(anchor);anchor=null
	else:_target(s)
	if p.global_position.distance_to(nominal(s,lane,phase()))>22.:clear();return
	if is_instance_valid(crate):
		if is_instance_valid(_art):_art.position=_art.position.move_toward(Vector3.ZERO,dt*3.)
		return
	if _retry>0.:return
	_retry=.5
	var at:=_slot(p,s,lane,phase(),false)
	if not at.is_finite():return
	_art=crate_art()
	if not is_instance_valid(_art):return
	crate=CharacterBody3D.new();crate.name="RustyLooseCrate";crate.collision_layer=1;crate.collision_mask=1|8
	var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.62,.66,.62);col.shape=shape;col.position.y=.35
	crate.add_child(col);crate.add_child(_art);s.get_parent().add_child(crate);crate.global_position=at
func _contact(p:Pet,a:Node3D,reach:=3.)->bool:
	if not is_instance_valid(a) or p.global_position.distance_to(a.global_position)>reach:return false
	var exclude:Array[RID]=[p.get_rid()]
	if a is CollisionObject3D:exclude.append(a.get_rid())
	return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.65,a.global_position+Vector3.UP*.55,1|8,exclude)).is_empty()
func near_action(p:Pet)->bool:
	return q.state.get(ID)=="on" and q._job_pet(ID)==p and phase()<GOAL and is_instance_valid(crate) and p.global_position.distance_to(crate.global_position)<2.2
func press(p:Pet)->bool:
	if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p):return false
	var a=actor();var seat:=CARRIER.owner(main,p)
	if seat<=0:return false
	if q._can_offer(ID):
		if not _contact(p,a) or not offer_ready(p,a) or q.schedule.offer("Rusty",true,true)!=ID:return false
		var chosen:=survey(p)
		if chosen<0 or not q.schedule.accept(ID,seat,true,true):return false
		if q.state[ID]=="done":q._reset_job(ID,false)
		lane=chosen;q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote;q._seen[p]=p.last_interact_t
		a.say(q.JOBS[ID].ask);a.play_act();q._note(objective(),p);step(0.);return true
	if q.state.get(ID)!="on" or q._job_pet(ID)!=p:return false
	if phase()<GOAL:
		if not near_action(p):return false
		# An actual near-crate owner's B edge is spent even when blocked
		# or on the wrong side. It must not survive into another frame
		# and unexpectedly move after an obstruction disappears.
		q._seen[p]=p.last_interact_t
		if not _contact(p,crate,2.1) or not is_instance_valid(_art) or _art.position.length()>.03:return false
		var back:Vector3=(p.global_position-crate.global_position).slide(Vector3.UP)
		if back.length()<.55 or back.normalized().dot(DIRECTIONS[lane])<.78:return false
		var s:=stack()
		if not is_instance_valid(s):return false
		var old:=phase()
		var dest:=_slot(p,s,lane,old+1,false)
		if not dest.is_finite():return false
		var movement:=dest-crate.global_position
		# Sweep the actual collision body through the whole move; no
		# credit for blocked paths, wrong sides or synthetic contact.
		if crate.test_move(crate.global_transform,movement):return false
		var from:=crate.global_position
		var collision:=crate.move_and_collide(movement)
		if collision or crate.global_position.distance_to(dest)>.03:
			crate.global_position=from;return false
		if not q.schedule.set_phase(ID,seat,old,old+1,true):
			crate.global_position=from;return false
		q._seen[p]=p.last_interact_t;_art.position=from-dest
		p.play_sound("tap");Anime.emote(p,"sparkle",.5);q._note(objective(),p)
		if phase()==GOAL:
			# Keep the nearby loaded crate until return/expiry/owner departure.
			a=actor()
			if is_instance_valid(a) and p.global_position.distance_to(a.global_position)<8.:a.play_act()
		return true
	if not _contact(p,a) or q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
	q._seen[p]=p.last_interact_t;q.state[ID]="done";q.completed_seats[ID]=seat;q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
	reset();a.say(q.JOBS[ID].done);a.play_act();Anime.emote(a,"hearts",.85);Anime.emote(p,"sparkle",.85)
	Game.add_gold(q.JOBS[ID].pay,seat);q._note("Rusty’s loading bay complete: +1 gold.",p);Sfx.play("bell",p.global_position,-4.,1.6,0.);return true
func target(slot:int):
	if q.state.get(ID)!="on" or q.carrier_seat.get(ID,0)!=slot:return null
	if phase()<GOAL:return anchor
	# The named worker remains a logical world actor even when his
	# streamed rig is absent; a paid compass can still point home.
	var a=main.folk.by_name.get("Rusty") if is_instance_valid(main.folk) else null
	return a if is_instance_valid(a) and a.role=="rat" else null
func wire(rows:Array,viewer:Pet)->void:
	if is_instance_valid(crate):q._wire_prop(rows,"rusty:crate","rusty_crate",crate,viewer)
