extends RefCounted
## Read-only UI offers emitted by real interaction providers at the same
## location/eligibility branch as their existing action. This owns no input,
## quest facts, purchases, rewards, or targets. Offers expire automatically.
const META:=&"context_interaction_offers"
const LIFETIME_FRAMES:=12 # supports the 0.16s local conversation poll

static func publish(p, source:Node, verb:String, action:="interact", reach:=0.0, point:=Vector3.INF,exclusive:=false)->void:
	if not is_instance_valid(p) or not p.is_inside_tree() or not p.controlled or p.puppet or not p.visible or not is_instance_valid(source) or verb.is_empty():return
	if not point.is_finite() and source is Node3D:point=source.global_position
	var offers:Dictionary=p.get_meta(META,{})
	var frame:=Engine.get_physics_frames()
	var prefix:=str(source.get_instance_id())+":"
	var key:=prefix+action+":"+verb
	for old_key in offers.keys():
		if frame-int(offers[old_key].frame)>LIFETIME_FRAMES or (exclusive and str(old_key).begins_with(prefix) and old_key!=key):offers.erase(old_key)
	offers[key]={"source":weakref(source),"verb":verb,"action":action,"reach":reach,"point":point,"frame":frame}
	p.set_meta(META,offers)

## A provider with one current local action can withdraw it immediately
## when its existing eligibility changes, rather than waiting 12 frames.
static func revoke(p,source:Node)->void:
	if not is_instance_valid(p) or not is_instance_valid(source):return
	var offers:Dictionary=p.get_meta(META,{})
	if offers.is_empty():return
	var prefix:=str(source.get_instance_id())+":"
	for key in offers.keys():
		if str(key).begins_with(prefix):offers.erase(key)

static func choose(p)->Dictionary:
	if not is_instance_valid(p):return {}
	var offers:Dictionary=p.get_meta(META,{})
	var frame:=Engine.get_physics_frames()
	var available:Array=[]
	for key in offers.keys():
		var row:Dictionary=offers[key]
		var owner=row.source.get_ref()
		if frame-int(row.frame)>LIFETIME_FRAMES or not is_instance_valid(owner) or not owner.is_inside_tree() or owner.is_queued_for_deletion():
			offers.erase(key);continue
		if owner is Node3D and not owner.is_visible_in_tree():continue
		var at:Vector3=row.point
		if row.reach>0. and at.is_finite() and p.global_position.distance_to(at)>=float(row.reach):continue
		available.append(row)
	if available.is_empty():return {}
	# A physical action takes precedence over informational transport cues.
	var explicit:=available.filter(func(row):return not str(row.action).is_empty())
	if not explicit.is_empty():available=explicit
	elif available.size()>1:
		# Never describe an unrelated second automatic action as Interact.
		return {}
	# More than one provider can legitimately consume the game's same B edge.
	# Don't promise a particular transaction when the game has no single
	# universal priority selector. Keep the physical control honest.
	var distinct:Dictionary={}
	for row in available:
		distinct[str(row.action)+":"+str(row.verb)]=row
	if distinct.size()==1:return distinct.values()[0]
	var actions:Dictionary={}
	for row in available:actions[str(row.action)]=true
	if actions.size()==1:return {"verb":"Interact nearby","action":actions.keys()[0]}
	# Differing actions are exposed by the real providers; display one only
	# if there is no ambiguity about its target. Current publishers use B.
	return {}
