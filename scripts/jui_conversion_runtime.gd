extends RefCounted
## Only host-owned live player actors can convert/equip/use. Doc's existing
## authentic mansion actor is the interaction anchor; his visual/AI is untouched.
const STATE := preload("res://scripts/jui_conversion_state.gd")
const PLAN := preload("res://scripts/rider_waite_guide_plan.gd")
const MARTY_STATE := preload("res://scripts/story/marty_disturbance_state.gd")
const DOC_ID := "professor_chan_temporal_molter"
const ACTIONS := ["convert","equip","use","deliver","accept_doc","use_talisman"]
const RESULTS := ["","ok","unavailable","locked","too_far","need_berries","no_charge","busy","no_talisman","not_near_tear","talisman_dormant"]

static func valid_request(kind:String,action:String)->bool:
	if action not in ACTIONS:return false
	if action in ["use","accept_doc","use_talisman"]:return kind==""
	if action=="deliver":return STATE.TOOLS.TOOLS.has(kind)
	return kind in STATE.KINDS

static func actor_for(main, g, slot:int):
	if not is_instance_valid(main) or main.guest or not main.is_playing() or main.get("in_cutscene")==true:return null
	if not STATE.valid_slot(slot):return null
	var pl=main.player(slot)
	if pl==null or pl.leaving or not is_instance_valid(pl.pet):return null
	var p=pl.pet
	if g.wallet_owner(p)!=slot or not p.can_return_to_checkpoint() or p.has_meta("opening_lan_hold") or p.has_meta("two_spoons_custody"):return null
	if p.rig and p.rig.ragdolling:return null
	return p

static func at_doc(main,p)->bool:
	if not is_instance_valid(p) or not is_instance_valid(main.get("folk")) or not is_instance_valid(main.get("level")):return false
	var manor=main.level.get_node_or_null("ScaryMansion")
	if not is_instance_valid(manor):return false
	var spec:=PLAN.spec_by_id(DOC_ID)
	var doc=main.folk.by_name.get(spec.name)
	if not is_instance_valid(doc) or not doc.is_inside_tree() or doc.get_meta("stable_character_id","")!=DOC_ID or doc.has_meta("guide_visual_invalid") or not doc.visible:return false
	var d:Vector3=doc.global_position-p.global_position
	if not d.is_finite() or absf(d.y)>1.5 or d.length()>PLAN.TALK_RANGE:return false
	# No wall/floor shortcut into the workshop. Main world uses collision
	# layer 1 for solid ground and 8 for supported structure collisions.
	var eye:Vector3=p.global_position+Vector3.UP*.9
	var target:Vector3=doc.global_position+Vector3.UP*.9
	var world=p.get_world_3d()
	if world==null:return false
	var q:=PhysicsRayQueryParameters3D.create(eye,target,1|8)
	q.exclude=[p.get_rid(),doc.get_rid()]
	return world.direct_space_state.intersect_ray(q).is_empty()

static func projection(main,g,slot:int)->Array:
	return [g.jui_conversions.row(slot),at_doc(main,actor_for(main,g,slot)),g.marty_disturbance.row(slot)]

static func valid_view(view:Variant)->bool:
	return view is Array and view.size()==3 and view[1] is bool and STATE.valid_wire(view[0]) and MARTY_STATE.valid_wire(view[2])

## Not an arbitrary power-grant route: kind on activation comes only from
## the equipped, already-crafted inventory entry. A live wild power is not
## overwritten, and an invalid/busy attempt never spends a charge.
static func request(main,g,slot:int,kind:String,action:String)->String:
	var p=actor_for(main,g,slot)
	if not is_instance_valid(p) or action not in ACTIONS:return "unavailable"
	if action=="use_talisman":
		if kind!="":return "unavailable"
		var runtime=main.get_node_or_null("MartyDisturbanceRuntime")
		return runtime.request_talisman_use(p,slot) if is_instance_valid(runtime) else "unavailable"
	var r:Dictionary=g.jui_conversions.row(slot)
	if action=="accept_doc":
		if kind!="":return "unavailable"
		if not at_doc(main,p):return "too_far"
		if not g.jui_conversions.accept_doc_quest(slot):return "unavailable"
		if g is Node and g.has_signal("wallet_changed"):g.wallet_changed.emit(slot)
		return "ok"
	if action=="deliver":
		if not at_doc(main,p):return "too_far"
		if r.tools.get(kind)!="carried":return "unavailable"
		if not g.jui_conversions.deliver_tool(slot,kind):return "unavailable"
		if g is Node and g.has_signal("wallet_changed"):g.wallet_changed.emit(slot)
		return "ok"
	if action=="convert":
		if kind not in STATE.KINDS:return "unavailable"
		if not at_doc(main,p):return "too_far"
		if not r.parts.has(kind):return "locked"
		if r.berries<STATE.COST:return "need_berries"
		return "ok" if g.jui_conversions.convert(slot,kind) else "unavailable"
	if action=="equip":
		if kind not in STATE.KINDS:return "unavailable"
		return "ok" if g.jui_conversions.equip(slot,kind) else "no_charge"
	if kind!="" or p.menu_input_blocked or p.power!="" or (main.has_method("ferry_input_blocked") and main.ferry_input_blocked(slot)):return "busy"
	var consumed:String=g.jui_conversions.spend_equipped(slot)
	if consumed.is_empty():return "no_charge"
	Powers.grant(p,consumed,main)
	return "ok"
