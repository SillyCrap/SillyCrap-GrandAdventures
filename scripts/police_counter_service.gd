extends Node3D
## Both local Honey Patrol services use one paid joke per counter.
## Ridge orders are only available during the existing parked milk stop.
const OFFERS := preload("res://scripts/ui/context_interaction_offers.gd")
const PRICE := 1
const Toss := preload("res://scripts/visual/police_toss.gd")
const Step := preload("res://scripts/visual/patrol_step.gd")
const HOLD := Toss.HOLD
var _toss: Toss
var _step: Node3D
const REACH := 1.65
const COUNTER := Vector2(-159.03,-41.03) # end of the verified pedestrian spur
const META := &"two_spoons_custody"
var station: Node3D
var wagon: Node3D
var draft: Node3D
var prompt: Label3D
var dialogue: Label3D
var milk: Node3D
var ridge_lane: Node3D
var _ridge_point := Vector3.ZERO
var _origin := Vector3.ZERO
var _rider: Node3D
var _left := 0.
var _talk_left := 0.
var _cooldown := 0.
var _seen := {}
var paid_count := 0
var release_count := 0
var milk_refills := 0
var _replica_left := 0.0
var _pail_home := Vector3.ZERO

static func install(site: Node3D) -> Node3D:
	var service := new()
	service.name = "LocalHoneyCounterService"
	service.station = site
	service.wagon = site.get_node("PatrolWagon")
	service.draft = site.get_node_or_null("PatrolWagon/WagonDraft")
	service._step = service.wagon.get_node_or_null("AuthoredHoneyPatrolWagon/CustodyStep")
	site.add_child(service)
	return service

static func install_ridge(post:Node3D,lane:Node3D)->Node3D:
	var service:=new()
	service.name="RidgeHoneyCounterService"
	service.station=post
	service.ridge_lane=lane
	# Existing tested pedestrian approach, outside the wagon's active loop.
	service._ridge_point=lane.approach[-1]
	post.add_child(service)
	return service

func _ready()->void:
	# World construction may happen detached; global labels only after tree entry.
	_build()
	add_to_group(&"lan_police_state")

func counter_point() -> Vector3:
	if is_instance_valid(ridge_lane):return _ridge_point
	return Vector3(COUNTER.x,station.terrain.ground_y(COUNTER.x,COUNTER.y),COUNTER.y)

func _build() -> void:
	var caption="RIDGE PATROL • 1 GOLD\nORDER WHEN PARKED" if is_instance_valid(ridge_lane) else "HONEY MILK • 1 GOLD\nORDER AT COUNTER"
	prompt = _label(caption,counter_point()+Vector3.UP*1.8,.0044)
	dialogue = _label("",counter_point()+Vector3.UP*2.36,.0046)
	dialogue.hide()
	if is_instance_valid(ridge_lane):return # Use the actual existing ridge pail.
	# One visibly labeled pail beside the existing draft animal, not another wagon.
	milk = Node3D.new(); milk.name = "HoneyMilkPail"; add_child(milk)
	var pail := CylinderMesh.new(); pail.top_radius=.23; pail.bottom_radius=.19; pail.height=.30
	pail.material=Mats.wood()
	var body := MeshInstance3D.new(); body.mesh=pail; body.position.y=.15; milk.add_child(body)
	var fill := CylinderMesh.new(); fill.top_radius=.216; fill.bottom_radius=.216; fill.height=.027
	var mat := StandardMaterial3D.new(); mat.albedo_color=Color("fff0bc");mat.roughness=.32;fill.material=mat
	var surface := MeshInstance3D.new();surface.mesh=fill;surface.position.y=.285;milk.add_child(surface)
	var label := Label3D.new();label.text="MILK";label.font_size=26;label.pixel_size=.004;label.position=Vector3(0,.15,.233);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;milk.add_child(label)
	_rest_milk()

func _label(text: String, world: Vector3, size: float) -> Label3D:
	var label := Label3D.new(); label.text=text; label.font_size=36; label.pixel_size=size
	label.modulate=Color("ffe4b6"); label.outline_size=7;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=12.;label.visibility_range_end_margin=2.
	add_child(label);label.global_position=world
	return label

func _rest_milk() -> void:
	if not is_instance_valid(milk) or not is_instance_valid(draft):return
	var at:=draft.global_position + wagon.global_basis.x*.65
	at.y=station.terrain.ground_y(at.x,at.z)+.025
	_pail_home = at
	milk.global_position=at

func _main():
	return get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)

func _eligible(p) -> bool:
	return is_instance_valid(p) and p.controlled and not p.puppet and not p.fainted and not p.menu_input_blocked \
		and not p.frozen and p.is_on_floor() and p.can_return_to_checkpoint()

# Only the actual host seat can purchase. Remote intent is consumed by the
# ordinary NetCoop/Pet input path; no client price, location or wallet field.
func _remote_ready(main, pl) -> bool:
	if not pl.remote:return true
	var peer = main.get("net")
	return is_instance_valid(peer) and peer.has_method("snow_remote_ready") and peer.snow_remote_ready(pl.slot)

func _clear_queued(p: Node3D) -> void:
	var forced = p.get("forced")
	if forced is Dictionary:
		for edge in ["jump","action","interact","signature"]:forced.erase(edge)

func _clear_hints(main) -> void:
	if not is_instance_valid(main):return
	for pl in main.players:
		if pl!=null:OFFERS.revoke(pl.pet,self)

func _ridge_ready()->bool:
	return not is_instance_valid(ridge_lane) or (ridge_lane.active and not ridge_lane.running and ridge_lane.wait>=HOLD+.2 and is_instance_valid(ridge_lane.wagon_root))

func _physics_process(dt: float) -> void:
	var main = _main()
	if main!=null and main.guest:
		_clear_hints(main)
		# Host snapshots drive only these local labels/props. The actual
		# rider position and animations already arrive via Pet snapshots.
		if is_instance_valid(_rider):_release(false)
		_talk_left=maxf(0.,_talk_left-dt)
		if _talk_left<=0.:dialogue.hide()
		_replica_left=maxf(0.,_replica_left-dt)
		Step.settle(_step,_replica_left)
		_milk_pose(_replica_left)
		return
	if main==null or not main.is_playing():
		_clear_hints(main)
		_release(false)
		return
	_cooldown=maxf(0.,_cooldown-dt)
	_talk_left=maxf(0.,_talk_left-dt)
	if _talk_left<=0.:dialogue.hide()
	if _toss and (not is_instance_valid(_rider) or not is_instance_valid(wagon)):
		_clear_hints(main)
		_release(false)
		return
	if is_instance_valid(_rider):
		_clear_hints(main)
		if is_instance_valid(ridge_lane) and (not ridge_lane.active or ridge_lane.running or not is_instance_valid(ridge_lane.wagon_root)):
			_release(false)
			return
		# Leaving, swapping, or fainting cancels the gag without stranding a pet.
		if not _rider.controlled or _rider.puppet or _rider.fainted or not _rider.frozen or not _rider.has_meta(META) \
				or not main.players.any(func(pl):return pl.pet==_rider and not pl.leaving):
			_release(false)
			return
		if _toss:
			var before := _toss.time
			_toss.time += dt
			if before < Toss.LEAVE and _toss.time >= Toss.LEAVE-1.e-8:
				_toss.time = maxf(_toss.time,Toss.LEAVE)
				_say("Time's up!")
			if _toss.time >= Toss.TOTAL-1.e-8:
				_release(true)
				return
			_left = clampf(Toss.LEAVE-_toss.time,0.,HOLD)
			Step.settle(_step,_left)
			_toss.apply(_rider,_step)
			_rider.velocity = Vector3.ZERO
			_clear_queued(_rider)
			_milk_pose(_left)
			return
		_left-=dt
		if _left<=0.:
			_release(true)
		else:
			_rider.global_position=_seat()
			_rider.velocity=Vector3.ZERO
			_clear_queued(_rider)
			_milk_pose(_left)
		return
	if _cooldown>0.:
		_clear_hints(main);return
	var counter:=counter_point()
	var ready:=_ridge_ready()
	var pressed:Array=[]
	for pl in main.players:
		var p=pl.pet
		if pl.leaving or not _eligible(p) or not _remote_ready(main,pl) or p.global_position.distance_to(counter)>REACH:
			OFFERS.revoke(p,self);continue
		# Real station location, exact existing service admission and park
		# gate; button comes solely from the owning seat's InputMap.
		if ready and (is_instance_valid(ridge_lane) or is_instance_valid(wagon)):
			OFFERS.publish(p,self,"Order honey milk (%dg)"%PRICE,"interact",REACH+.001,counter,true)
		elif is_instance_valid(ridge_lane):
			OFFERS.publish(p,self,"Wait for patrol to park","",REACH+.001,counter,true)
		else:OFFERS.revoke(p,self)
		if p.power_t-p.last_interact_t > .20 or p.power_t-p.last_interact_t < 0. or _seen.get(p.get_instance_id(),-10.)==p.last_interact_t:continue
		pressed.append(pl)
	for pl in pressed:
		var p=pl.pet
		_seen[p.get_instance_id()]=p.last_interact_t
		_clear_hints(main)
		if not ready:
			_say("Wait for the patrol to park for its milk break.")
			_cooldown=.4
			return
		var trajectory: Toss
		if not is_instance_valid(ridge_lane):
			if not is_instance_valid(wagon):return
			trajectory = Toss.new()
			if not trajectory.plan(p,_seat()):
				_say("A little room for the patrol, please! Step clear and try again.")
				_cooldown=.4
				return
		if not Game.spend_gold(PRICE,pl.slot):
			_say("One gold, please. No IOUs today.")
			_cooldown=.4
			return
		paid_count+=1;milk_refills+=1
		_rider=p;_origin=p.global_position
		p.set_meta(META,true);p.frozen=true;p.velocity=Vector3.ZERO
		_toss = trajectory
		if _toss:
			_toss.apply(p,_step)
		else:
			p.global_position=_seat()
		_clear_queued(p)
		_left=HOLD
		_say("Bribing an officer? That's a two-second snow sentence!" if is_instance_valid(ridge_lane) else Toss.BRIBE)
		if p.speech:p.speech.say("...I just ordered honey milk!")
		return

func _seat() -> Vector3:
	if is_instance_valid(ridge_lane) and is_instance_valid(ridge_lane.wagon_root):
		# Driver sits at local -X; the rider uses the empty back, not the driver.
		return ridge_lane.wagon_root.to_global(Vector3(.55,.80,0))
	# The open step keeps even tall riders outside the solid roof.
	if is_instance_valid(_step):return _step.global_position
	var model := wagon.get_node_or_null("AuthoredHoneyPatrolWagon") as Node3D
	if model:return model.to_global(Vector3(1.06,1.04,0))
	return wagon.to_global(Vector3(0,1.04,-1.06))

func _say(line: String) -> void:
	dialogue.text=line;dialogue.show();_talk_left=2.4

func _release(completed: bool) -> void:
	var had_toss := _toss != null
	_toss = null
	_left = 0.
	Step.settle(_step,0.)
	_milk_pose(0.)
	if not is_instance_valid(_rider):
		_rider=null
		return
	var p:=_rider
	_rider=null
	if had_toss:p.remove_meta(Toss.POSE)
	if p.has_meta(META):
		var was_frozen:bool=p.frozen
		p.remove_meta(META)
		_clear_queued(p)
		p.frozen=false
		if was_frozen and not p.fainted:
			p.global_position=_origin + Vector3.UP*.08
			p.velocity=Vector3.ZERO
	if completed:
		release_count+=1
		if not had_toss:_say("Time's up!")
	_cooldown=.6

func _exit_tree() -> void:
	# Main can return to title mid-gag. Don't retain a frozen local character.
	if is_instance_valid(_rider):
		_release(false)

# Local animation follows the host clock. On a guest the existing caption
# timer mirrors the scoop without adding a new command or network field.
func throw_time() -> float:
	if _toss:return _toss.time
	if _replica_left>0. and dialogue.text==Toss.BRIBE and _talk_left>0.:
		return 2.4-_talk_left
	return -1.

func throw_origin() -> Vector3:
	return _origin if _toss else counter_point()

# Display one bounded host-authored visual row. It never calls _release,
# _say's purchase path, spend_gold, or changes any guest Pet/seat.
func police_network_key() -> String:
	return "ridge_counter" if is_instance_valid(ridge_lane) else "two_spoons"

func police_network_anchor() -> Vector3:
	return counter_point()

func police_network_state() -> Array:
	return [dialogue.text if _talk_left>0. else "",_talk_left,clampf(_left,0.,HOLD) if is_instance_valid(_rider) else 0.]

func apply_police_network_state(row:Array) -> void:
	var main=_main()
	if main==null or not main.guest or row.size()!=3 or not row[0] is String or row[0].length()>180:return
	for i in [1,2]:
		if not (row[i] is float or row[i] is int) or not is_finite(float(row[i])):return
	_talk_left=clampf(float(row[1]),0.,2.4)
	_replica_left=clampf(float(row[2]),0.,HOLD)
	dialogue.text=row[0]
	dialogue.visible=_talk_left>0. and not dialogue.text.is_empty()
	Step.settle(_step,_replica_left)
	_milk_pose(_replica_left)

func clear_police_network_state() -> void:
	if not is_instance_valid(dialogue):return
	_talk_left=0.;_replica_left=0.;dialogue.hide();_milk_pose(0.)
	Step.settle(_step,0.)

func _milk_pose(left: float) -> void:
	if not is_instance_valid(milk) or not is_instance_valid(draft) or not milk.is_inside_tree():return
	var sip := smoothstep(0.,.38,HOLD-left)*smoothstep(0.,.38,left)
	# The pail rim should meet the nose, clear of the draft's chest.
	var raised := draft.to_global(Vector3(.105,.245,.91))
	milk.global_position = _pail_home.lerp(raised,sip) + Vector3.UP*.16*sin(PI*sip)
	milk.rotation.z = sip*(.23+.074*sin(left*TAU*1.9))
