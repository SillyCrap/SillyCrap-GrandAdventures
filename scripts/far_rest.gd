extends RefCounted
## The mountain's a kilometre long and nobody's ever near all of it. Whoever and whatever is far from every player
## rests: townsfolk stop thinking and moving (their day carries on out of sight: see _carry_on), and
## things that only sway or flicker (lanterns, fires, trees, rope bridges) hold still where nobody can see them do it.
## Everything stays loaded and solid. Works for any number of players, here or joined over the network.

const CONTACT_DORMANT := &"far_rest_land_contact_dormant"
const FOLK_REST := 92.0              # further than this from everyone: rest
const FOLK_WAKE := 78.0
const VISUAL_REST_MARGIN := 50.0 # beyond furthest draw range (plus node offset/fade)
const VISUAL_WAKE_MARGIN := 35.0 # enough headroom for fast local traversal
const OFFSCREEN_VIEW_PAD := 26.0 # conservative camera turn / off-screen shadow allowance
const EYE_RESCAN_DISTANCE := 16.0 # force a scan on teleport/camera cut, not each frame
const FOLK_SEEN := 135.0             # (their models aren't drawn past this; a giant's are, further)
const PROPS := {
	"res://scripts/props/lantern.gd": 58.0,
	"res://scripts/props/campfire.gd": 62.0,
	"res://scripts/props/tree.gd": 70.0,
	"res://scripts/props/rope_bridge.gd": 95.0,
	"res://scripts/water_fx.gd": 95.0,
}
const SLICE := 90                    # how many props to look at each frame

var on := true:
	set(value):
		if on==value:return
		on=value
		if not value:wake_all()
var _folk := {}                      # who's resting
var _props: Array = []               # [node, middle, distance, resting]
var _next := 0
var _folk_in := 0.0
# Only optional new animation suspensions may wait. A pending actor
# remains fully animated, and all wake / physical work runs as usual.
const SLEEP_US := 850
const SLEEP_BATCH := 6
var _sleep_queue: Array = []
var _ranged := {}                    # actual furthest visual draw range incl. mesh offsets
var _visual=preload("res://scripts/far_animation_rest.gd").new()
var _last_eyes:=PackedVector3Array()
var _offscreen_visual:Dictionary={} # resting NPC -> expanded AABB relative to actor feet
var decorative_particles = preload("res://scripts/visual/decorative_particle_rest.gd").new()
var panel_runtime: Node
const PANEL_RUNTIME := preload("res://scripts/visual/opaque_panel_runtime.gd")


func gather(level: Node) -> void:
	if level is Node3D and level.is_inside_tree():
		panel_runtime = level.get_node_or_null("OpaquePanelRuntime")
		if not is_instance_valid(panel_runtime):
			panel_runtime = PANEL_RUNTIME.new().setup(level)
			level.add_child(panel_runtime)
	decorative_particles.gather(level)
	_props.clear()
	_next = 0
	# Built off-tree, indexed by SceneTree on entry. Other levels and
	# title scenes can coexist during handover. Only admit this level.
	if level.is_inside_tree():
		for prop in level.get_tree().get_nodes_in_group(&"far_rest_props"):
			if prop == level or level.is_ancestor_of(prop):
				_register_prop(prop)
	else:
		_find(level)


func _find(n: Node) -> void:
	_register_prop(n)
	for c in n.get_children():
		_find(c)


func _register_prop(n: Node) -> void:
	var s: Script = n.get_script()
	if s and n is Node3D and PROPS.has(s.resource_path):
		var at: Vector3 = n.global_position
		if s.resource_path.ends_with("rope_bridge.gd"):                   # (built in place: its own position means nothing)
			at = n.global_transform * ((n.a + n.b) * 0.5)
		_props.append([n, at, PROPS[s.resource_path], false])


func tick(main, dt: float, now := false) -> void:
	if not on:
		return
	var eyes := PackedVector3Array()
	for p in main.all_pets():
		if is_instance_valid(p):
			eyes.append(p.global_position)
	for p in main.players:
		if is_instance_valid(p.pet):
			eyes.append(p.pet.global_position)
			if is_instance_valid(p.cam) and p.cam.is_inside_tree():
				eyes.append(p.cam.global_position)
		# A seat's camera controller is not always the actual Camera3D.
		# Opening cinematics can lease a separate camera in the SubViewport.
		if "vp" in p and is_instance_valid(p.vp) and p.vp is Viewport:
			var actual:Camera3D=p.vp.get_camera_3d()
			if is_instance_valid(actual) and actual.is_inside_tree() and actual.get_world_3d()==main.get_world_3d():
				eyes.append(actual.global_position)
	var viewport_camera:Camera3D=main.get_viewport().get_camera_3d()
	if is_instance_valid(viewport_camera) and viewport_camera.is_inside_tree() and viewport_camera.get_world_3d()==main.get_world_3d():
		eyes.append(viewport_camera.global_position)
	# Explicitly opted-in continuous waterfall particles only; wake on each
	# local camera update, no NPC/physics ownership changes.
	var particle_eyes := eyes.duplicate()
	var snapshot := {"complete": false, "cameras": []}
	if is_instance_valid(panel_runtime):
		snapshot = panel_runtime.camera_snapshot()
	var views := _frusta(snapshot)
	# Direction changes, not just player position changes, must wake rigs
	# immediately. Never hide the mesh or change its shadow/collision state.
	_wake_offscreen(views)
	if decorative_particles.enabled and is_instance_valid(panel_runtime):
		if snapshot.complete:
			for camera: Camera3D in snapshot.cameras:
				particle_eyes.append(camera.get_camera_transform().origin)
		else:
			particle_eyes.clear() # no complete actual camera inventory: fail open
	decorative_particles.tick(particle_eyes)
	if eyes.is_empty():
		return
	for k in (_props.size() if now else mini(SLICE, _props.size())):
		_next = (_next + 1) % _props.size()
		var it: Array = _props[_next]
		if not is_instance_valid(it[0]):
			continue
		var far: bool = _away(it[1], eyes) > it[2]
		if far and not it[3] and it[0].is_processing():
			it[3] = true; it[0].set_process(false)
		elif not far and it[3]:
			it[3] = false; it[0].set_process(true)
	_folk_in -= dt
	if _folk_in > 0.0 and not now and not _eyes_changed(eyes):
		if not _sleep_queue.is_empty():_drain_sleep(eyes,views)
		return
	_sleep_queue.clear()
	var deadline := 0
	var inspected := 0
	_last_eyes=eyes.duplicate()
	_folk_in = 0.4
	_visual.prune()
	for stale in _ranged.keys():
		if not is_instance_valid(stale):_ranged.erase(stale);_folk.erase(stale);_offscreen_visual.erase(stale)
	if not is_instance_valid(main.folk):
		return
	for n in main.folk.all:
		if not is_instance_valid(n):
			continue
		var empty_lease:bool = n.stream_visual and not n.has_visual()
		var refresh:bool = n.stream_visual and not empty_lease and n.get_meta("npc_visual_range_refresh",true)
		var measured:bool = not _ranged.has(n) or refresh
		if measured:
			_ranged[n] = _limit_view(n)
		if refresh or (empty_lease and _visual.sleeping(n)):
			# A replacement can arrive between two surveys. Release old
			# rig handles even if we never observed the unmounted frame.
			_visual.resume(n)
			_offscreen_visual.erase(n)
		if refresh:
			n.set_meta("npc_visual_range_refresh",false)
		elif empty_lease and not n.get_meta("npc_visual_range_refresh",true):
			n.set_meta("npc_visual_range_refresh",true)
		var away := _away(n.global_position, eyes)
		var draw_end:float=_ranged[n]
		if _folk.has(n):
			if away < FOLK_WAKE or n.extra.has("opening_story_target") or n.puppet:
				_wake(n)
			else:
				_carry_on(n, away, eyes, 0.4, draw_end)
		elif away > FOLK_REST and n.is_physics_processing() and _can_rest(n):
			var there: bool = n.extra.get("at_stop", false)
			if n.routine.is_empty() or there or away > draw_end:          # (on the way somewhere, in sight: let them walk)
				_folk[n] = [maxf(0.0, n.extra.get("stop_until", 0.0) - n.clock) if there else 0.0, there]
				n.set_physics_process(false)
			# The actor takes no steps while physically resting. LandLife
			# must not perform expensive terrain/water/tread work for it.
			n.set_meta(CONTACT_DORMANT,true)
		# Continue physical routines above. A vacant model_root has no
		# imported rig to inspect, suspend or wake on the next survey.
		if empty_lease:continue
		# Root body/physics/visibility stay exactly as before; only imported
		# visual rig work is suspended beyond max draw range and wake buffer.
		if not _folk.has(n) or not _can_visual_rest(n):
			_offscreen_visual.erase(n)
			_visual.resume(n)
		elif _visual.sleeping(n):
			if not _offscreen_visual.has(n) and away<=draw_end+VISUAL_WAKE_MARGIN:_visual.resume(n)
		elif away>draw_end+VISUAL_REST_MARGIN or (away>FOLK_REST and not views.is_empty()):
			if not now:
				if inspected==0:deadline=Time.get_ticks_usec()+SLEEP_US
				elif inspected>=SLEEP_BATCH or Time.get_ticks_usec()>=deadline:
					_sleep_queue.append(n)
					continue
				inspected+=1
			_try_sleep(n,away,views,measured)


func _drain_sleep(eyes:PackedVector3Array,views:Array)->void:
	var deadline:=Time.get_ticks_usec()+SLEEP_US
	for i in mini(SLEEP_BATCH,_sleep_queue.size()):
		if i>0 and Time.get_ticks_usec()>=deadline:break
		var n=_sleep_queue.pop_back()
		if not is_instance_valid(n) or not n.is_inside_tree() or not _folk.has(n):continue
		if _visual.sleeping(n) or not _can_visual_rest(n):continue
		if n.stream_visual and (not n.has_visual() or n.get_meta("npc_visual_range_refresh",true)):continue
		# Re-evaluate using this frame's views and rig, even within the
		# normal movement threshold. Never apply a stale offscreen result.
		_try_sleep(n,_away(n.global_position,eyes),views,false)


func _try_sleep(n,away:float,views:Array,measured:bool)->void:
	var draw_end:float=_ranged[n]
	var visual_root=n.get("model_root") as Node3D
	if not is_instance_valid(visual_root):return
	if away>draw_end+VISUAL_REST_MARGIN:
		# A new outfit can have a longer draw range.
		if not measured:
			draw_end=_limit_view(n)
			_ranged[n]=draw_end
		if away>draw_end+VISUAL_REST_MARGIN:_visual.suspend(n,visual_root)
	elif away>FOLK_REST and not views.is_empty():
		var bounds:=_actor_bounds(n,visual_root)
		if not _possibly_seen(bounds,views):
			_visual.suspend(n,visual_root)
			_offscreen_visual[n]=AABB(bounds.position-n.global_position,bounds.size)


## All actual world viewports must be known. No camera inventory means
## fail-open, including cutscenes and newly added split-screen views.
static func _frusta(snapshot:Dictionary)->Array:
	var views:Array=[]
	if not snapshot.get("complete",false):return views
	for camera:Camera3D in snapshot.get("cameras",[]):
		if not is_instance_valid(camera):return []
		var planes:=camera.get_frustum()
		if planes.size()!=6:return []
		views.append(planes)
	return views

## True if *any* camera could see any portion of these conservative bounds.
## Plane check uses the closest AABB corner, never just the actor's pivot.
static func _possibly_seen(box:AABB,views:Array)->bool:
	if views.is_empty():return true
	for planes:Array in views:
		var separated:=false
		for plane:Plane in planes:
			var corner:=box.position
			for axis in 3:
				if plane.normal[axis]<0.0:corner[axis]+=box.size[axis]
			if plane.distance_to(corner)>0.0:
				separated=true;break
		if not separated:return true
	return false

static func _actor_bounds(n:Node3D,visual_root:Node3D)->AABB:
	var half:=maxf(3.0,float(n.get("height"))*2.0)
	var box:=AABB(n.global_position-Vector3.ONE*half,Vector3.ONE*half*2.0)
	for g:GeometryInstance3D in visual_root.find_children("*","GeometryInstance3D",true,false):
		var part:=g.custom_aabb if g.custom_aabb.has_volume() else g.get_aabb()
		if part.has_volume():box=box.merge(g.global_transform*part)
	return box.grow(OFFSCREEN_VIEW_PAD)

func _wake_offscreen(views:Array)->void:
	for n in _offscreen_visual.keys():
		if not is_instance_valid(n) or not _visual.sleeping(n):
			_offscreen_visual.erase(n);continue
		var box:AABB=_offscreen_visual[n]
		box.position+=n.global_position
		if not _folk.has(n) or not _can_visual_rest(n) or _possibly_seen(box,views):
			_offscreen_visual.erase(n)
			_visual.resume(n)


func _eyes_changed(eyes:PackedVector3Array)->bool:
	if eyes.size()!=_last_eyes.size():return true
	for i in eyes.size():
		if eyes[i].distance_squared_to(_last_eyes[i])>EYE_RESCAN_DISTANCE*EYE_RESCAN_DISTANCE:return true
	return false

## Their day goes on while nobody's looking. Done at one place, they're at the next after as long as the walk would
## have taken; but only if neither place is anywhere a player could see. Otherwise they get up and walk it.
func _carry_on(n, away: float, eyes: PackedVector3Array, dt: float, draw_end:=FOLK_SEEN) -> void:
	if n.routine.is_empty():
		return
	var left: Array = _folk[n]                                            # [seconds till they move on, are they at a stop]
	left[0] -= dt
	if left[0] > 0.0:
		return
	var i: int = (n.routine_i + int(left[1])) % n.routine.size()
	var stop: Array = n.routine[i]
	var spot: Vector3 = stop[0]
	var floor_: Variant = null
	if away > draw_end and _away(spot, eyes) > draw_end:
		var down := PhysicsRayQueryParameters3D.create(spot + Vector3(0, 2.5, 0), spot - Vector3(0, 8.0, 0), n.collision_mask, [n.get_rid()])
		var hit: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(down)
		if not hit.is_empty() and not hit.collider is CharacterBody3D:
			floor_ = hit.position
	if floor_ == null:
		n.extra["stop_until"] = n.clock - 1.0
		_wake(n)
		return
	if n.extra.get("at_stop", false):
		n._finish(n.routine[n.routine_i % n.routine.size()][1])
	var walk: float = n.global_position.distance_to(spot) / maxf(0.5, n.speed * 0.8)
	n.global_position = floor_ + Vector3(0, 0.05, 0)
	n.routine_i = i
	n.extra["at_stop"] = false                                            # (awake again, they start on what they came for)
	n.extra.erase("last_pos"); n.extra["stuck_since"] = n.clock
	left[0] = walk + float(stop[2]); left[1] = true


func _wake(n) -> void:
	_folk.erase(n)
	_offscreen_visual.erase(n)
	_visual.resume(n)
	n.remove_meta(CONTACT_DORMANT)
	n.set_physics_process(true)


## Not in the middle of something: flying through the air, riding, using a power, or making off with your honey.
func _can_rest(n) -> bool:
	return not n.puppet and n.riding == null and n.power == "" and n.listening_to == null and not n.state in ["flung", "down"] \
		and not n.extra.get("carrying", false) and not n.extra.has("seek") and not n.extra.has("opening_story_target")


## Never suppress presentation for an assigned live encounter, even when
## physical FarRest would normally leave the actor resting off-screen.
func _can_visual_rest(n)->bool:
	if not _can_rest(n) or n.hidden_for_player or n.state in ["play","harass","follow","listen"] or n.extra.has("talking_to") or n.extra.has("grudge"):return false
	if "speech" in n and is_instance_valid(n.speech) and n.speech.speaking():return false
	return true

func _limit_view(n: Node3D) -> float:
	var tall: float = n.height if "height" in n else 1.0
	var draw_end:=maxf(FOLK_SEEN,tall*75.0)+5.0
	for g:GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end <= 0.0:
			g.visibility_range_end = maxf(FOLK_SEEN, tall * 75.0)
			g.visibility_range_end_margin = 5.0
		# Culling is relative to each mesh's origin, not to the NPC feet.
		draw_end=maxf(draw_end,g.visibility_range_end+g.visibility_range_end_margin+g.global_position.distance_to(n.global_position))
	return draw_end


static func _away(at: Vector3, eyes: PackedVector3Array) -> float:
	var best := INF
	for e in eyes:
		best = minf(best, at.distance_squared_to(e))
	return sqrt(best)


func wake_all() -> void:
	_sleep_queue.clear()
	_offscreen_visual.clear()
	decorative_particles.wake_all()
	_visual.resume_all()
	for n in _folk.keys():
		if is_instance_valid(n):
			n.remove_meta(CONTACT_DORMANT)
			n.set_physics_process(true)
	_folk.clear()
	for it in _props:
		if it[3] and is_instance_valid(it[0]):
			it[0].set_process(true)
		it[3] = false


func resting_visual_nodes()->int:return _visual.sleeping_nodes()
func offscreen_resting_actors()->int:return _offscreen_visual.size()

func resting() -> Vector2i:
	return Vector2i(_folk.size(), _props.reduce(func(n, it): return n + int(it[3]), 0))

