extends Node3D
class_name DolphinFerry
## An enormous sky dolphin with a walk-on saddle. Legacy shuttles keep
## their original outbound trip and empty return. A passenger circuit
## visits every berth on a timetable, even when nobody is on board.

const SIZE := 20.0                   # the model is made 1 m tall (~1.4 m long): ~28 m long. Blue whale size.
const FLIGHT := 11.0                 # seconds, end to end
const DOCK_EASE := 0.18              # fractions of the unchanged 11s ride
const DOCK_TURN := 2.45              # seconds of cosmetic turn during the existing dock wait
const SEATS_TWO := [Vector3(-1.15,.35,0),Vector3(1.15,.35,0)]
const SEATS_COOP := [
	Vector3(-1.10,.35,-.93),Vector3(1.10,.35,-.93),
	Vector3(-1.10,.35,.93),Vector3(1.10,.35,.93),Vector3(0,.35,0),
]
const SKY_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const SKY_REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
const FLIGHT_POSE=preload("res://scripts/props/dolphin_flight_pose.gd")
const BODY_PIVOT:=Vector3(0.0,.729,.035) # saddle cradle y = -3.42m, model origin y = -18m, 20x
const OFFER_TIMEOUT:=8.0            # bounded wait for explicit seat decision
const DISMOUNT_GRACE:=2.4            # a declined/timed-out passenger can leave voluntarily
const FARE := 6                     # gold per actual controlled passenger, each leg
const BOARD := 3.0                   # how close to the deck's middle counts as aboard

var stops: Array = []                # where it waits at each end (the saddle)
var lands: Array = []                # where riders are set down at each end
var at_stop := 0
var flying := -1.0                   # >= 0: in the air, this far through
var riders: Array = []               # pets aboard: [pet, offset from the saddle]
var body: Node3D
var anim: AnimationPlayer
var face: SkeletonModifier3D
var cradle: Node3D
var rides := 0                       # (tests)
var cooldown := 0.0
var boarding_reach := BOARD          # wharves with a gangway may board from its overlap
var beat_name := "dolphin_ride"      # what the narrator says as it takes off
var cutscene := 0.0                  # > 0: letterbox bars and a big moment, this long (Mount Gloom's)
var main
var _freight_only := false          # one fixed scenic berth, never a passenger service
var _departure_bob := 0.0
var _dock_age := DOCK_TURN
var _circuit := false
# QA candidate only: no production caller installs this optional authority.
var _travel_guard := Callable()
var _arc_heights := PackedFloat32Array()
var _mid_offsets := PackedVector3Array()
var _berth_yaws := PackedFloat32Array()
var _air_leads := PackedFloat32Array()
var _cruise_speed := 31.0
var _dwell := 6.0
var _ride_duration := FLIGHT
var _can_board := Callable()
var _open := Callable()               # is that stop open yet, never mind who's asking (nothing: they all are)
var _berth_offset := Callable()
var _visual_phase_seed:=1.1
var _visual_poll:=0.0
var _body_yaw:=0.0
var _body_trim:=0.0
var _visual_clock:=0.0
var _saddle_visuals:Array[Node3D]=[]
var _fare_sign:Label3D
var _fare_notice:Dictionary={} # seat -> next notice time; no repeated denial spam
var _fare_offers:Dictionary={} # seat -> actor, nonce, pending/accepted/declined/insufficient
var _offer_clock:=0.0
var _offer_serial:=0
var _fare_gag:Node3D
var _fare_gag_seats:Dictionary={} # at most one choreographed denial per seat per leg


func build(main_, dock: Vector3, summit: Vector3, dock_land: Vector3, summit_land: Vector3) -> DolphinFerry:
	main = main_
	_freight_only = dock.is_equal_approx(summit) and dock_land.is_equal_approx(summit_land)
	name = "DolphinFerry"
	stops = [dock, summit]
	lands = [dock_land, summit_land]
	_build_dolphin(dock.x)
	position = stops[0]
	return self


## Author one saddle and one nearby solid player landing per port, ordered
## clockwise. Each leg uses a smooth arc; clearance is the caller's job.
## `mid_offsets` slides the middle of a leg laterally around a ridge;
## `berth_yaws` anchors the physical deck to each actual gangway.
## `can_board(pet, source, destination)` can keep story-gated legs closed
## to a given passenger without breaking the empty ferry timetable.
func build_circuit(main_, saddles: PackedVector3Array, landings: PackedVector3Array,
		options := {}) -> DolphinFerry:
	if saddles.size() < 4 or saddles.size() != landings.size():
		push_error("Passenger circuit needs four or more saddle/landing pairs.")
		return null
	for i in saddles.size():
		var gap := landings[i] - saddles[i]
		if not saddles[i].is_finite() or not landings[i].is_finite() \
				or Vector2(gap.x, gap.z).length() > 14.0 or absf(gap.y) > 4.0:
			push_error("Passenger circuit landing %d must be within its physical dock." % i)
			return null
		for j in i:
			if saddles[i].distance_squared_to(saddles[j]) < 4.0 \
					or landings[i].distance_squared_to(landings[j]) < 4.0:
				push_error("Passenger circuit dock %d duplicates dock %d." % [i, j])
				return null
	var speed := float(options.get("cruise_speed", 31.0))
	var dwell := float(options.get("dwell", 6.0))
	var arc_heights: Array = Array(options.get("arc_heights", []))
	var mid_offsets: Array = Array(options.get("mid_offsets", []))
	var berth_yaws: Array = Array(options.get("berth_yaws", []))
	var air_leads: Array = Array(options.get("air_leads", []))
	var gate: Variant = options.get("can_board", Callable())
	var motion: Variant=options.get("berth_offset",Callable())
	if not is_finite(speed) or speed < 1.0 or not is_finite(dwell) or dwell < DOCK_TURN \
			or typeof(gate) != TYPE_CALLABLE or typeof(motion)!=TYPE_CALLABLE \
			or not arc_heights.size() in [0, saddles.size()] \
			or not mid_offsets.size() in [0, saddles.size()] \
			or not berth_yaws.size() in [0, saddles.size()] \
			or not air_leads.size() in [0, saddles.size()]:
		push_error("Invalid passenger circuit speed, dwell, or per-stop options.")
		return null
	for i in saddles.size():
		var arc := float(arc_heights[i]) if not arc_heights.is_empty() else 60.0
		var offset: Vector3 = mid_offsets[i] if not mid_offsets.is_empty() else Vector3.ZERO
		var yaw := float(berth_yaws[i]) if not berth_yaws.is_empty() else 0.0
		var lead := float(air_leads[i]) if not air_leads.is_empty() else 0.0
		if not is_finite(arc) or arc < 0.0 or not offset.is_finite() or not is_finite(yaw) or not is_finite(lead) or lead<0.:
			push_error("Invalid passenger circuit clearance or orientation at dock %d." % i)
			return null
		_arc_heights.append(arc)
		_mid_offsets.append(offset)
		_air_leads.append(lead)
		if not berth_yaws.is_empty():
			_berth_yaws.append(yaw)
	main = main_
	stops = Array(saddles)
	lands = Array(landings)
	_circuit = true
	_cruise_speed = speed
	_dwell = dwell
	_can_board = gate
	_open = options.get("open", Callable())
	_berth_offset=motion
	at_stop = posmod(int(options.get("start_stop", 0)), stops.size())
	name = "DolphinCircuitFerry"
	position = dock_saddle(at_stop)
	rotation.y = _dock_face(at_stop)
	cooldown = _dwell
	_build_dolphin(position.x)
	return self


func _build_dolphin(dock_x: float) -> void:
	add_to_group("dolphin"); set_meta("wingspan", SIZE * 1.6)               # (docks feel it go by: buildings/downdraft.gd)
	_visual_phase_seed=1.1 if dock_x>=0.0 else 3.6
	_saddle()
	for child:Node in get_children():
		if child is MeshInstance3D or child==cradle:_saddle_visuals.append(child)

func _set_saddle_visible(on:bool)->void:
	for node in _saddle_visuals:
		if is_instance_valid(node):node.visible=on

func _mount_body()->void:
	if is_instance_valid(body):return
	var path := "res://assets/models/sky/dolphin_seraphic.glb"
	if ResourceLoader.exists(path):
		body = (load(path) as PackedScene).instantiate()
		_apply_body_pose()
		Anime.toonify(body, 0.008 / SIZE)
		add_child(body)
		face = preload("res://scripts/props/dolphin_expression.gd").attach(body,_visual_phase_seed)
		anim = _anim_in(body)
		if anim and anim.has_animation("fly"):
			anim.get_animation("fly").loop_mode = Animation.LOOP_LINEAR
			anim.play("fly")
			anim.speed_scale = 0.4
			anim.seek(fposmod(_visual_phase_seed+_visual_clock*.4,maxf(.01,anim.get_animation("fly").length)),true)
		_set_saddle_visible(true)


func _apply_body_pose()->void:
	if is_instance_valid(body):
		body.transform=FLIGHT_POSE.model_pose(Vector3(0,-SIZE*.9,0),SIZE,_body_yaw,_body_trim,BODY_PIVOT)


## A saddle of crates and a rope harness on its back.
func _saddle() -> void:
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	var seat := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(6.0, 0.3, 5.0); sm.material = dark
	seat.mesh = sm; seat.position = Vector3(0, -0.15, 0); add_child(seat)
	var deck := AnimatableBody3D.new(); deck.name = "Saddle"                # (stand on it to climb aboard)
	# The circuit profile drives the parent transform directly during physics,
	# rather than animating this body. With sync_to_physics enabled Jolt kept
	# its collision at the spawn port even though the child rendered correctly.
	deck.sync_to_physics = not _circuit
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6.0, 0.3, 5.0)
	cs.shape = bs; cs.position = Vector3(0, -0.15, 0); deck.add_child(cs)
	for side in [-1.0, 1.0]:
		# New ports use the front/back gangway openings at local Z ±2.5.
		# The old shuttles keep their original rail placements and exits.
		var rail_at := Vector3(side * 2.95, 0, 0) if _circuit else Vector3(0, 0, side * 2.45)
		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.12, 0.12, 5.0) if _circuit else Vector3(6.0, 0.12, 0.12)
		rail_mesh.material = dark
		rail.mesh = rail_mesh
		rail.position = rail_at + Vector3.UP * 0.9
		add_child(rail)
		var barrier := CollisionShape3D.new()
		var barrier_box := BoxShape3D.new()
		barrier_box.size = Vector3(0.15, 0.9, 5.0) if _circuit else Vector3(6.0, 0.9, 0.15)
		barrier.shape = barrier_box
		barrier.position = rail_at + Vector3.UP * 0.45
		deck.add_child(barrier)
		for end: float in [-1.0, 0.0, 1.0]:
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.14, 0.95, 0.14)
			post_mesh.material = dark
			post.mesh = post_mesh
			post.position = rail_at + Vector3.UP * 0.45 \
				+ (Vector3.BACK * 2.3 if _circuit else Vector3.RIGHT * 2.8) * end
			add_child(post)
	add_child(deck)
	for c in [[Vector3(-2.2, 0.45, -1.6), 0.9], [Vector3(2.1, 0.4, -1.7), 0.8], [Vector3(-2.3, 0.4, 1.7), 0.8], [Vector3(2.4, 0.35, 1.5), 0.7]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3.ONE * c[1]; bm.material = wood
		m.mesh = bm; m.position = c[0]; add_child(m)
	_fitted_cradle()


# The imported dolphin already has a painted waist harness. Bridge the real
# 3m gap between its back and the walkable deck with a padded wooden cradle
# and four webbing ties; don't draw unattached torus rings out by the flippers.
func _fitted_cradle() -> void:
	cradle = Node3D.new()
	cradle.name = "FittedSaddleCradle"
	add_child(cradle)
	var padding := StandardMaterial3D.new()
	padding.albedo_color = Color(0.23,0.115,0.065)
	padding.roughness = 0.82
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.53,0.29,0.093)
	bronze.metallic = 0.49
	bronze.roughness = 0.50
	var webbing := StandardMaterial3D.new()
	webbing.albedo_color = Color(0.48,0.27,0.11)
	webbing.roughness = 0.94
	webbing.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tops := SurfaceTool.new()
	tops.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ties := SurfaceTool.new()
	ties.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-1.64,1.64]:
		# Support is narrow at the back, wide at the deck. Deck and brass
		# sockets are above it; the feet stay tucked under the saddle.
		for side: float in [-1.0,1.0]:
			var top := Vector3(side * 2.33,-0.19,z)
			var foot := Vector3(side * 1.16,-3.42,z)
			_beam(tops,top,foot,0.27,0.43)
			_beam(tops,Vector3(side * 0.60,-0.25,z), foot+Vector3(side*.18,.12,0),0.19,.30)
			Architecture._box(cradle,Vector3(.64,.19,1.10), foot+Vector3(0,-.01,0),padding)
			Architecture._box(cradle,Vector3(.31,.21,.62),top+Vector3(0,-.22,0),bronze)
			var order := [top+Vector3(side * .04,-.30,0),
				Vector3(side*2.72,-2.22,z+.08),
				Vector3(side*3.30,-4.32,z+.14),
				Vector3(side*4.12,-6.02,z+.26),
				Vector3(side*4.67,-7.21,z+.38)]
			for i in order.size()-1:
				var a:Vector3=order[i]
				var b:Vector3=order[i+1]
				var e:=Vector3(0,0,.20-.022*i)
				_quad(ties,a-e,a+e,b+e,b-e)
		_beam(tops,Vector3(-1.25,-3.34,z),Vector3(1.25,-3.34,z),.22,.52)
	_cradle_mesh(tops,"AnchoredTimberFrame",Mats.dark_wood())
	_cradle_mesh(ties,"LeatherTieDowns",webbing)


static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
	for row: Array in [[a,Vector2(0,0)],[b,Vector2(1,0)],[c,Vector2(1,1)],
			[a,Vector2(0,0)],[c,Vector2(1,1)],[d,Vector2(0,1)]]:
		st.set_uv(row[1])
		st.add_vertex(row[0])


static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, w:float, d:float) -> void:
	var h := (b-a).normalized().cross(Vector3.FORWARD)*w*.5
	var k := Vector3.FORWARD*d*.5
	var top := [a-h-k,a+h-k,a+h+k,a-h+k]
	var bottom := [b-h-k,b+h-k,b+h+k,b-h+k]
	for i in 4:
		var next:=(i+1)%4
		_quad(st,top[i],top[next],bottom[next],bottom[i])


func _cradle_mesh(st: SurfaceTool, label: String, material: Material) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = st.commit()
	mi.material_override = material
	cradle.add_child(mi)


func _anim_in(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _anim_in(c)
		if a:
			return a
	return null


func _ready() -> void:
	# Standalone rig QA retains its eager visual; actual mountain fetches
	# the body only near a viewer, while route/collider remains authoritative.
	if get_tree().root.get_node_or_null("Main")==null:_mount_body()
	else:_set_saddle_visible(false)
	# Godot enables script callbacks on entering the tree. Scenic cargo
	# callers may have disabled physics while still assembling detached docks.
	if _freight_only:
		set_physics_process(false)
	else:
		_fare_sign=Label3D.new()
		_fare_sign.name="PassengerFare";_fare_sign.visible=false
		_fare_sign.text="PASSENGER FERRY\n%d GOLD / PLAYER • CONFIRM"%FARE
		_fare_sign.position=Vector3(0,2.8,-1.8)
		_fare_sign.font_size=42;_fare_sign.pixel_size=.010
		_fare_sign.modulate=Color("#f2d291");_fare_sign.outline_size=8
		_fare_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		_fare_sign.visibility_range_end=34.
		add_child(_fare_sign)


func _process(dt:float)->void:
	_visual_clock+=dt
	if is_instance_valid(_fare_sign):
		_fare_sign.visible=flying<0. and is_instance_valid(main) and (not _circuit and at_stop==0 or _circuit) and (not _open.is_valid() or _open.call(at_stop))
	_visual_poll-=dt
	if _visual_poll>0.0:return
	_visual_poll=.20
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host):return
	var pinned:=not riders.is_empty() or SKY_INTEREST.any_near(host,global_position,30.)
	var views:=SKY_INTEREST.cameras(host)
	var resident:=is_instance_valid(body)
	var radius:=32.0+(12.0 if resident else 5.0)
	var wanted:=pinned or SKY_INTEREST.any_view(views,global_position-Vector3.UP*8.,radius,590.0 if resident else 510.0)
	if wanted:
		_mount_body()
		if not resident and is_instance_valid(body) and not pinned:SKY_REVEAL.put(self,views,global_position-Vector3.UP*7.,26.)
	elif resident:
		_set_saddle_visible(false)
		anim=null;face=null
		body.free();body=null


func _physics_process(dt: float) -> void:
	if _freight_only:
		set_physics_process(false)
		return
	# Real ferries are assembled detached, then Main registers them. Do not
	# advance service or advertise boarding until the authority exists.
	if not is_instance_valid(main):
		return
	if face:
		face.attentive = flying < 0.0 or flying > 0.84
	if flying < 0.0:
		_wait_at_dock(dt)
		return
	flying += dt / _ride_duration
	var k := minf(flying, 1.0)
	var phase := _travel_phase(k)
	var arc := sin(phase * PI)
	var from: Vector3 = stops[at_stop]
	var to: Vector3 = stops[_next_stop(at_stop)]
	var delta := to - from
	var bump := _arc_heights[at_stop] if _circuit else 60.0
	var offset := _mid_offsets[at_stop] if _circuit else Vector3.ZERO
	position = _path_point(at_stop, phase) + Vector3.UP * (_departure_bob * (1.0 - smoothstep(0.0, 0.19, phase)))
	var tangent := _path_tangent(at_stop,phase)
	var underway := smoothstep(0.0, 0.18, phase) * (1.0 - smoothstep(0.82, 1.0, phase))
	if _circuit:
		var heading := atan2(tangent.x, tangent.z) if tangent.x * tangent.x + tangent.z * tangent.z > .000001 else _face(at_stop)
		# Do all yaw correction away from the pier. Takeoff and landing
		# remain aligned to real dock gangways without sweeping a saddle on it.
		rotation.y = lerp_angle(_dock_face(at_stop), heading, smoothstep(0.0, 0.27, phase)) if phase < 0.5 \
			else lerp_angle(_dock_face(_next_stop(at_stop)), heading, 1.0 - smoothstep(0.73, 1.0, phase))
	else:
		rotation.y = _face(at_stop)
	rotation.x = -atan2(tangent.y, Vector2(tangent.x, tangent.z).length()) * 0.53 * underway
	rotation.z = sin(phase * TAU) * 0.115 * underway
	_body_trim=FLIGHT_POSE.trim_for_phase(phase)
	_apply_body_pose()
	if anim:
		var stroke := 0.33 + 0.23 * (1.0 - arc * arc)
		anim.speed_scale = lerpf(anim.speed_scale, stroke, 1.0 - exp(-dt * 3.5))
	for i in range(riders.size() - 1, -1, -1):
		var r: Array = riders[i]
		var pet = r[0]
		if not is_instance_valid(pet) or pet.is_queued_for_deletion() or not pet.is_inside_tree():
			_release_passenger(pet)
			riders.remove_at(i)
			continue
		if _circuit and (pet.fainted or pet.puppet or pet.roster_dormant or not pet.frozen \
				or not pet.has_meta("dolphin_ride") or pet.get_meta("dolphin_ride") != self):
			# A leaving/respawned pet must never get pulled back into the
			# air after Main recovers it, or stay frozen on an obsolete seat.
			_release_passenger(pet)
			riders.remove_at(i)
			continue
		pet.global_position = global_transform * (r[1] as Vector3)
		pet.velocity = Vector3.ZERO
		var forward := global_basis.z
		pet.facing = Vector3(forward.x, 0.0, forward.z).normalized()
	if flying >= 1.0:
		_land()


## Would she take somebody from the saddle at [at], just now? (The berth's lights ask: buildings/berth_signal.gd)
func boards(at: Vector3) -> bool:
	return not _freight_only and is_instance_valid(main) and is_inside_tree() and flying < 0.0 and not is_instance_valid(_fare_gag) and is_physics_processing() and (_circuit or at_stop == 0) and global_position.distance_to(at) < 3.0 and (not _open.is_valid() or _open.call(at_stop))


## How long till she's off, if she keeps to a timetable.
func goes_in() -> float:
	return maxf(cooldown,_fare_gag.remaining() if is_instance_valid(_fare_gag) else 0.) if _circuit else INF


func _wait_at_dock(dt: float) -> void:
	_offer_clock+=maxf(0.,dt)
	cooldown -= dt
	_dock_age = minf(DOCK_TURN, _dock_age + dt)
	var now := Time.get_ticks_msec() / 1000.0
	# Circuit gangways need a flush floor, even during a fare gag.
	var bob := 0.0 if _circuit else sin(now * 1.1) * 0.15 * smoothstep(0.0, 0.9, _dock_age)
	position = dock_saddle(at_stop) + Vector3(0, bob, 0)
	rotation.y = _dock_face(at_stop)
	_body_yaw=0.0 if _circuit else PI*(1.0-smoothstep(0.12,DOCK_TURN,_dock_age))
	cradle.rotation.y=_body_yaw
	_body_trim=0.0
	_apply_body_pose()
	if anim:anim.speed_scale = lerpf(anim.speed_scale, 0.4, 1.0 - exp(-dt * 3.5))
	if is_instance_valid(_fare_gag):
		if not _fare_gag.advance(dt):return
		_fare_gag.queue_free();_fare_gag=null
		# A legacy one-way shuttle stays if no one boards. Give its next
		# actual visit a fresh gag opportunity after a short idle.
		if not _circuit:cooldown=maxf(cooldown,.35)
	# Legacy empty return is not a boarding opportunity.
	if not _circuit and at_stop==1:
		_close_all_fare_offers()
		if cooldown<=0.:_begin_flight()
		return
	if "guest" in main and main.guest:
		if cooldown<=0. and _circuit:_begin_flight()
		return
	var aboard:Array=[]
	for pet in main.all_pets():
		if not _on_saddle(pet):continue
		if _circuit and _can_board.is_valid() and not _can_board.call(pet,at_stop,_next_stop(at_stop)):
			_close_fare_for(pet)
			if cooldown<=0.:_set_on_dock(pet,Vector3.ZERO)
			continue
		aboard.append(pet)
	# Open the dedicated confirmation when the player actually walks
	# aboard, not when the service eventually reaches its timer.
	_update_fare_offers(aboard)
	var refused:=_expired_denials(aboard)
	if not refused.is_empty():
		# Reject on explicit insufficient acceptance, or ONLY after a
		# declined/expired offer has had time to dismount voluntarily.
		if _start_fare_gag(refused):return
		for row:Array in refused:_reject_fare(row[0],row[1],row[2])
		aboard=aboard.filter(func(p):return _on_saddle(p))
	if cooldown>0.:return
	for row:Dictionary in _fare_offers.values():
		if row.state in ["pending","declined"]:return # bounded by timeout/grace
	if not aboard.is_empty():_take_off(aboard)
	elif _circuit:
		_close_all_fare_offers()
		if _travel_guard.is_valid():_travel_guard.call("cancel",self,at_stop,_next_stop(at_stop),[])
		_begin_flight()
	elif not _circuit:
		_fare_gag_seats.clear()


func _port_offset(stop:int)->Vector3:
	if _circuit and _berth_offset.is_valid():
		var offset:Variant=_berth_offset.call(stop)
		if offset is Vector3 and offset.is_finite():return offset
	return Vector3.ZERO

func dock_saddle(stop:int)->Vector3:return stops[stop]+_port_offset(stop)
func dock_landing(stop:int)->Vector3:return lands[stop]+_port_offset(stop)


func _next_stop(from_stop: int) -> int:
	return (from_stop + 1) % stops.size() if _circuit else 1 - from_stop


## The source-local flight center, excluding the tiny fading departure bob.
## Sample normalized time 0..1 to clearance-check this exact authored leg.
func circuit_point(from_stop: int, time: float) -> Vector3:
	return _path_point(from_stop, _travel_phase(clampf(time, 0.0, 1.0)))


## Same bank and berth alignment as live flight. Used for rendered-hull QA
## rather than treating its whole bounding box as solid.
func circuit_pose(from_stop:int,time:float)->Transform3D:
	var phase:=_travel_phase(clampf(time,0.0,1.0))
	var delta:Vector3=dock_saddle(_next_stop(from_stop))-dock_saddle(from_stop)
	var arc:float=_arc_heights[from_stop]
	var offset:Vector3=_mid_offsets[from_stop]
	var tangent:=_path_tangent(from_stop,phase)
	var underway:=smoothstep(0.0,0.18,phase)*(1.0-smoothstep(0.82,1.0,phase))
	var heading:=atan2(tangent.x,tangent.z) if Vector2(tangent.x,tangent.z).length_squared()>.000001 else _face(from_stop)
	var yaw:=lerp_angle(_dock_face(from_stop),heading,smoothstep(0.0,0.27,phase)) if phase<.5 else lerp_angle(_dock_face(_next_stop(from_stop)),heading,1.0-smoothstep(.73,1.0,phase))
	var pitch:=-atan2(tangent.y,Vector2(tangent.x,tangent.z).length())*.53*underway
	var roll:=sin(phase*TAU)*.115*underway
	return Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),_path_point(from_stop,phase))


## CSV hull points already include original model translation and scale. Only
## transform the new visual trim around the same cradle attachment pivot.
func circuit_hull_pose(from_stop:int,time:float)->Transform3D:
	var phase:=_travel_phase(clampf(time,0.0,1.0))
	var lean:=Basis(Vector3.RIGHT,FLIGHT_POSE.TRIM*FLIGHT_POSE.trim_for_phase(phase))
	var pivot:=Vector3(0,-3.42,.70)
	return circuit_pose(from_stop,time)*Transform3D(lean,pivot-lean*pivot)


func _path_point(from_stop: int, phase: float) -> Vector3:
	var a: Vector3 = dock_saddle(from_stop)
	var b: Vector3 = dock_saddle(_next_stop(from_stop))
	var eased := phase * phase * (3.0 - 2.0 * phase)
	var arc := sin(phase * PI)
	var bump := _arc_heights[from_stop] if _circuit else 60.0
	var offset := _mid_offsets[from_stop] if _circuit else Vector3.ZERO
	return a.lerp(b, eased) + Vector3.UP * (arc * bump) + offset * (arc * arc) + _dock_clearance_lead(from_stop,phase,false)


## At each berth first fly OUT into open sky, then climb. Mirrored on arrival.
## Smooth cutoff preserves the original mid-route curve and its tangent.
func _dock_clearance_lead(from_stop:int,phase:float,derivative:bool)->Vector3:
	if not _circuit or _air_leads.is_empty():return Vector3.ZERO
	var out:=Vector3.ZERO
	for i in 2:
		var stop:=from_stop if i==0 else _next_stop(from_stop)
		var u:=phase if i==0 else 1.-phase
		if u>=.27:continue
		var axis:=Basis(Vector3.UP,_dock_face(stop)).z
		var strength:=_air_leads[stop]
		var v:=clampf((u-.045)/(.27-.045),0.,1.)
		var gate:=1.-smoothstep(.045,.27,u)
		var amount:=sin(PI*u)*gate
		if derivative:
			var slope:=6.*v*(1.-v)/(.27-.045)
			amount=(PI*cos(PI*u)*gate-sin(PI*u)*slope)*(1. if i==0 else -1.)
		out+=axis*strength*amount
	return out

func _path_tangent(from_stop:int,phase:float)->Vector3:
	var delta:Vector3=dock_saddle(_next_stop(from_stop))-dock_saddle(from_stop)
	var bump:=_arc_heights[from_stop] if _circuit else 60.
	var off:=_mid_offsets[from_stop] if _circuit else Vector3.ZERO
	return delta*6.*phase*(1.-phase)+Vector3.UP*cos(PI*phase)*PI*bump+off*sin(phase*TAU)*PI+_dock_clearance_lead(from_stop,phase,true)


## Smooth velocity at both ends with a mostly steady clock in between.
## The integral is normalised: original midpoint and arrival time stay fixed.
static func _travel_phase(t: float) -> float:
	if t < DOCK_EASE:
		var u := t / DOCK_EASE
		return DOCK_EASE * u * u * u * (1.0 - 0.5 * u) / (1.0 - DOCK_EASE)
	if t > 1.0 - DOCK_EASE:
		var u := (1.0 - t) / DOCK_EASE
		return 1.0 - DOCK_EASE * u * u * u * (1.0 - 0.5 * u) / (1.0 - DOCK_EASE)
	return (t - DOCK_EASE * 0.5) / (1.0 - DOCK_EASE)


func _begin_flight() -> void:
	_departure_bob = 0.0 if _circuit else position.y - float(stops[at_stop].y)
	_ride_duration = FLIGHT
	if _circuit:
		# Measure the same actual 3D curve ridden by the dolphin; longer
		# legs aren't squeezed into the first shuttle's 11 seconds.
		var length := 0.0
		var point: Vector3 = stops[at_stop]
		for i in range(1, 25):
			var next := _path_point(at_stop, i / 24.0)
			length += point.distance_to(next)
			point = next
		_ride_duration = maxf(5.5, length / _cruise_speed)
	flying = 0.0


func _face(stop: int) -> float:
	var d: Vector3 = stops[_next_stop(stop)] - stops[stop]
	return atan2(d.x, d.z)


func _dock_face(stop: int) -> float:
	return _berth_yaws[stop] if not _berth_yaws.is_empty() else _face(stop)


func departure_beat(stop:int)->String:
	return "gloom_ride" if _circuit and stop==2 else beat_name

func departure_cutscene(stop:int)->float:
	return 9.0 if _circuit and stop==2 else cutscene

func set_travel_guard(guard:Callable)->bool:
	if not _circuit or flying>=0. or not riders.is_empty():return false
	if _travel_guard.is_valid():_travel_guard.call("cancel",self,at_stop,_next_stop(at_stop),[])
	_travel_guard=guard
	return true


func fare_cost()->int:return FARE

func _on_saddle(p)->bool:
	if not is_instance_valid(p) or not p is Pet or not p.is_inside_tree() or not p.can_return_to_checkpoint():return false
	var d:Vector3=p.global_position-global_position
	return Vector2(d.x,d.z).length()<boarding_reach and d.y>-.6 and d.y<2.5

func _offer_for(p:Pet)->Dictionary:
	var seat:=_fare_seat(p)
	var row:Dictionary=_fare_offers.get(seat,{})
	return row if not row.is_empty() and row.pet==p and row.port==at_stop else {}

## Opaque unique pending token, also checked by the Main/network modal
## before sending a reply to the authoritative ferry.
func fare_offer_id(p:Pet)->String:
	var row:=_offer_for(p)
	return str(row.id) if not row.is_empty() and row.state=="pending" else ""

func _close_modal(p)->void:
	if is_instance_valid(main) and is_instance_valid(p) and main.has_method("ferry_close_offer"):
		main.ferry_close_offer(self,p)

func _close_fare_for(p)->void:
	for seat:int in _fare_offers.keys():
		var row:Dictionary=_fare_offers[seat]
		if row.pet==p:
			_fare_offers.erase(seat)
			_close_modal(p)

func _close_all_fare_offers()->void:
	var rows:=_fare_offers.values()
	_fare_offers.clear()
	for row:Dictionary in rows:_close_modal(row.pet)

func _offer_player(p:Pet)->void:
	var seat:=_fare_seat(p)
	if seat<=0 or _fare_offers.has(seat):return
	_offer_serial+=1
	var row:Dictionary={"pet":p,"port":at_stop,"id":"%s:%d:%d:%d"%[str(get_path()),at_stop,seat,_offer_serial],"state":"pending","until":_offer_clock+OFFER_TIMEOUT}
	_fare_offers[seat]=row
	# Closed/missing UI is fail-closed. No fallback automatic consent.
	if not main.has_method("ferry_offer") or main.ferry_offer(self,p)!=true:
		if row.state=="pending":_fare_offers.erase(seat)

func _update_fare_offers(aboard:Array)->void:
	for seat:int in _fare_offers.keys():
		var row:Dictionary=_fare_offers[seat]
		var p=row.pet
		if not is_instance_valid(p) or not aboard.has(p) or _fare_seat(p)!=seat or row.port!=at_stop:
			_fare_offers.erase(seat);_close_modal(p);continue
		if row.state=="pending" and _offer_clock>=float(row.until):
			row.state="declined";row.until=_offer_clock+DISMOUNT_GRACE
			_close_modal(p)
	for p:Pet in aboard:
		if _fare_seat(p)>0:_offer_player(p)
		var offer:=_offer_for(p)
		# Walking onto the saddle opens its real A/B fare modal. Once
		# accepted, departure is automatic; never advertise a second B.
		if not offer.is_empty() and offer.state=="accepted":
			preload("res://scripts/ui/context_interaction_offers.gd").publish(p,self,"Wait aboard for departure","",sqrt(boarding_reach*boarding_reach+6.25))

## No debit on the UI gesture. Funded explicit consent is remembered only
## for this exact physical seat/berth visit, then charged at real departure.
func accept_fare(p:Pet)->bool:
	var row:=_offer_for(p)
	if row.is_empty() or row.state!="pending" or flying>=0. or not _on_saddle(p):return false
	if _circuit and _can_board.is_valid() and not _can_board.call(p,at_stop,_next_stop(at_stop)):return false
	var game:=get_node_or_null("/root/Game")
	if not is_instance_valid(game):return false
	row.state="accepted" if game.gold_for(_fare_seat(p))>=FARE else "insufficient"
	row.until=_offer_clock
	_close_modal(p)
	return true

func decline_fare(p:Pet)->bool:
	var row:=_offer_for(p)
	if row.is_empty() or row.state!="pending" or flying>=0. or not _on_saddle(p):return false
	row.state="declined";row.until=_offer_clock+DISMOUNT_GRACE
	_close_modal(p)
	return true

func _expired_denials(aboard:Array)->Array:
	var result:Array=[]
	for seat:int in _fare_offers.keys():
		var row:Dictionary=_fare_offers[seat]
		if aboard.has(row.pet) and (row.state=="insufficient" or row.state=="declined" and _offer_clock>=float(row.until)):
			result.append([row.pet,seat,row.state])
			_fare_offers.erase(seat)
			_close_modal(row.pet)
	return result

## Production provider: exact ordinary canonical story identity and
## authorized imported rig only. Never use Mayor Ping or Tarot #16.
func _denial_spec()->Dictionary:
	if not is_instance_valid(main) or not "folk" in main or not is_instance_valid(main.folk):return {}
	var mayor=main.folk.by_name.get("Mayor Chuanshan")
	if not is_instance_valid(mayor) or mayor.role!="mayor_chuanshan" or mayor.char_name!="Mayor Chuanshan" or mayor.get_meta("owner_source_id","")!="mayor_chuanshan" or not mayor.authentic_visual_available():return {}
	var path:String=mayor.visual_path()
	if "tarot" in path.to_lower():return {}
	return {"path":path,"height":mayor.height,"turn":float(mayor._visual_def.get("turn",0.)),"identity":"Mayor Chuanshan"}

func _start_fare_gag(rows:Array)->bool:
	if rows.is_empty() or is_instance_valid(_fare_gag):return false
	var fresh:Array=rows.filter(func(row):return not _fare_gag_seats.has(int(row[1])))
	if fresh.is_empty():return false
	var spec:=_denial_spec()
	if spec.is_empty():return false
	_mount_body()
	var gag=load("res://scripts/props/ferry_fare_denial.gd").new()
	gag.name="FareDenial";add_child(gag)
	if not gag.begin(self,spec,fresh):
		gag.queue_free();return false
	_fare_gag=gag
	for row:Array in fresh:
		_fare_gag_seats[int(row[1])]=true
		_fare_notice_only(row[0],row[1],row[2])
	for row:Array in rows:
		if not fresh.has(row):_reject_fare(row[0],row[1],row[2])
	return true

## The host's real controlled seat pays, regardless of selected hero or
## whether its input came from local controller or network. No guest-local
## debit, dormant duplicate, or AI can spend another player's wallet.
func _fare_seat(p:Pet)->int:
	if not is_instance_valid(main) or not is_instance_valid(p) or not p.controlled or p.puppet or p.roster_dormant:return 0
	if "guest" in main and main.guest:return 0
	if main.has_method("is_playing") and not main.is_playing():return 0
	var game:=get_node_or_null("/root/Game")
	if not is_instance_valid(game):return 0
	var seat:int=game.wallet_owner(p)
	if seat<1:return 0
	# Full gameplay has actual Player records. Standalone native fixtures
	# use real Pet prefixes and Game wallets without a title/seat manager.
	if "players" in main:
		for pl in main.players:
			if pl.pet==p and not pl.leaving and pl.slot==seat:return seat
		return 0
	return seat

func _fare_notice_only(p:Pet,seat:int,reason:String)->void:
	if seat>0:
		var now:=Time.get_ticks_msec()
		if now>=int(_fare_notice.get(seat,0)):
			_fare_notice[seat]=now+2500
			var game:=get_node_or_null("/root/Game")
			var message:="Ferry fare: %d gold. You have %d."%[FARE,game.gold_for(seat) if is_instance_valid(game) else 0] if reason!="declined" else "No fare paid. Next ferry!"
			# Player speech is already replicated from host to LAN guests.
			if p.speech:p.speech.say(message)
			if main.has_method("folk_note"):main.folk_note(message,p.global_position)

func _reject_fare(p:Pet,seat:int,reason:String="insufficient")->void:
	_fare_notice_only(p,seat,reason)
	_set_on_dock(p,SEATS_COOP[clampi(seat-1,0,4)] if seat>0 else Vector3.ZERO)

## One departure transaction, after story/port admission and before actual
## takeoff. Only accepted, funded player seats are reserved with the
## travel guard. An unowned solo buddy may accompany its paid friend;
## it never initiates an otherwise free ferry.
func _take_off(aboard: Array) -> void:
	if _freight_only or flying>=0. or is_instance_valid(_fare_gag) or not is_instance_valid(main):return
	if "guest" in main and main.guest:return
	var game:=get_node_or_null("/root/Game")
	if not is_instance_valid(game):return
	var paid:Dictionary={}
	var admitted:Array=[]
	var companions:Array=[]
	var denied:Array=[]
	for candidate in aboard:
		if not is_instance_valid(candidate) or not candidate is Pet or not candidate.can_return_to_checkpoint():continue
		var p:Pet=candidate
		var seat:=_fare_seat(p)
		if seat==0:
			if not p.controlled and not p.puppet and not p.roster_dormant:companions.append(p)
			else:_set_on_dock(p,Vector3.ZERO)
			continue
		var offer:=_offer_for(p)
		if offer.is_empty() or offer.state!="accepted":
			# Direct/internal call cannot bypass explicit per-seat consent.
			# If no prompt can be shown, do not leave someone standing on
			# a moving empty vessel. An active modal is left untouched.
			if offer.is_empty():_set_on_dock(p,SEATS_COOP[clampi(seat-1,0,4)])
			continue
		if paid.get(seat)==p:continue
		if paid.has(seat) or admitted.size()>=SEATS_COOP.size():
			_set_on_dock(p,Vector3.ZERO);continue
		if game.gold_for(seat)<FARE:
			denied.append([p,seat,"insufficient"]);_close_fare_for(p);continue
		paid[seat]=p;admitted.append(p)
	if not denied.is_empty():
		if _start_fare_gag(denied):return
		for row:Array in denied:_reject_fare(row[0],row[1],row[2])
	for p:Pet in companions:
		if admitted.size()<SEATS_COOP.size() and is_instance_valid(p.friend) and paid.values().has(p.friend):
			# Only canonical solo followers in Main, not an arbitrary
			# uncontrolled actor that happens to name another player.
			if not "players" in main or main.players.size()==1 and p in [main.stiffles,main.larry]:
				admitted.append(p);continue
		_set_on_dock(p,Vector3.ZERO)
	if admitted.is_empty():
		# No one accepted; the regular dock tick handles the empty leg.
		if _circuit and not aboard.any(func(p):return _on_saddle(p) and _fare_seat(p)>0):
			_close_all_fare_offers()
			if _travel_guard.is_valid():_travel_guard.call("cancel",self,at_stop,_next_stop(at_stop),[])
			_begin_flight()
		return
	var planned:Array=[]
	for i in admitted.size():
		var p:Pet=admitted[i]
		var local: Vector3 = global_transform.affine_inverse() * p.global_position
		local = Vector3(clampf(local.x, -0.7, 0.7), 0.35, clampf(local.z, -0.8, 0.8))
		if admitted.size()==2:
			local=SEATS_TWO[i]
		elif admitted.size()>2 and i<SEATS_COOP.size():
			local=SEATS_COOP[i]
		planned.append([p,local])
	if _travel_guard.is_valid() and not _travel_guard.call("reserve",self,at_stop,_next_stop(at_stop),planned):
		return
	# If a wallet changed synchronously during admission, abort the entire
	# departure and restore every earlier debit. No fare survives a failed
	# reservation; no asynchronous prepayment or cancellation ledger.
	var charged:Array[int]=[]
	for seat:int in paid:
		if _fare_seat(paid[seat])!=seat or _offer_for(paid[seat]).get("state","")!="accepted" or not game.spend_gold(FARE,seat):
			for prior:int in charged:game.add_gold(FARE,prior)
			if _travel_guard.is_valid():_travel_guard.call("cancel",self,at_stop,_next_stop(at_stop),planned)
			return
		charged.append(seat)
	# Flight/custody now begin in this same synchronous call. Once the
	# ride departs, leaving/fainting is ordinary rider release, not a refund.
	aboard=admitted
	_close_all_fare_offers()

	_begin_flight()
	rides += 1
	riders.clear()
	for row in planned:
		var p:Pet=row[0]
		var local:Vector3=row[1]
		# End an existing topple before taking ownership of the rider.
		if p.rig:
			p.rig.stop_now()
		p.set_meta("dolphin_ride",self)
		riders.append([p, local])
		p.frozen = true
		if p.speech:
			p.speech.say("Paid %d gold. WHEEEE!"%FARE if paid.values().has(p) else "WHEEEE!")
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("whoosh", global_position, 0.0, 0.7)
	if is_instance_valid(main) and main.get("narrator"):
		main.narrator.beat(departure_beat(at_stop), aboard[0])
	var dramatic:=departure_cutscene(at_stop)
	if is_instance_valid(main) and dramatic > 0.0 and main.has_method("cutscene"):
		main.cutscene(dramatic,aboard)


func _land() -> void:
	if _travel_guard.is_valid() and not _travel_guard.call("release",self,at_stop,_next_stop(at_stop),riders):
		# Keep transport ownership and follow the actual bobbing saddle.
		# Never unfreeze any valid rider or advertise an open berth.
		flying=1.
		position=dock_saddle(_next_stop(at_stop))
		rotation=Vector3(0,_dock_face(_next_stop(at_stop)),0)
		_body_trim=0.0
		_apply_body_pose()
		for r in riders:
			var p=r[0]
			if is_instance_valid(p) and not p.is_queued_for_deletion() and p.has_meta("dolphin_ride") and p.get_meta("dolphin_ride")==self:
				p.global_position=global_transform*r[1]
				p.velocity=Vector3.ZERO
		return
	var departed:=at_stop
	_fare_gag_seats.clear()
	flying = -1.0
	at_stop = _next_stop(at_stop)
	position = dock_saddle(at_stop)
	rotation = Vector3(0, _dock_face(at_stop), 0)
	_dock_age = 0.0
	_body_yaw=0.0 if _circuit else PI
	cradle.rotation.y=_body_yaw
	_body_trim=0.0
	_apply_body_pose()
	for r: Array in riders:
		var pet = r[0]
		if not is_instance_valid(pet) or not pet.has_meta("dolphin_ride") or pet.get_meta("dolphin_ride") != self:
			continue
		_release_passenger(pet)
		if not pet.is_queued_for_deletion() and not (_circuit and (pet.fainted or pet.roster_dormant or pet.puppet)):
			_set_on_dock(pet, r[1] if riders.size() > 1 else Vector3.ZERO)
	if _travel_guard.is_valid():_travel_guard.call("finish",self,departed,at_stop,riders)
	riders.clear()
	cooldown = _dwell if _circuit else 4.0


func _set_on_dock(pet: Pet, seat: Vector3) -> void:
	# A delayed physics effect must not pull a traveller off the safe pad.
	if pet.rig:
		pet.rig.stop_now()
	# Distinct short dismounts onto physical platforms, preserving the
	# five-seat arrangement even if another rider has already left.
	var foot := global_basis.x * (seat.x * (1.33 if _circuit else .73)) \
		+ global_basis.z * (seat.z * (1.33 if _circuit else .76))
	var landing: Vector3 = dock_landing(at_stop)
	var parent_3d := get_parent_node_3d()
	pet.global_position = (parent_3d.to_global(landing) if parent_3d else landing) + foot + Vector3.UP * .6
	pet.velocity = Vector3.ZERO


func _release_passenger(pet) -> void:
	if is_instance_valid(pet) and pet.has_meta("dolphin_ride") and pet.get_meta("dolphin_ride") == self:
		pet.remove_meta("dolphin_ride")
		pet.frozen = false


func _exit_tree() -> void:
	_close_all_fare_offers()
	if is_instance_valid(_fare_gag):_fare_gag.cancel(is_instance_valid(main) and main.is_inside_tree())
	if _travel_guard.is_valid():_travel_guard.call("cancel",self,at_stop,_next_stop(at_stop),riders)
	for rider: Array in riders:
		_release_passenger(rider[0])
