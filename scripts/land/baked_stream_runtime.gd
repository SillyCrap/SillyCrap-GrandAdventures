extends "res://scripts/land/cell_stream.gd"
## Opt-in baked-land runtime caller. No current authored certification
## sidecars exist. Keep default/fallback build intact until they do.
## The admission owner must also gate player travel using can_arrive().

var _initial := PackedStringArray()
var _requested: Array[String] = []
# Exact swept-body requests persist until publication. Camera/player-halo
# predictions are renewable leases, not a permanent work backlog.
var _exact_requested:Dictionary={}
var _prefetch_requested:Dictionary={}
var _last_points:Array=[]
var _last_visual_points:Array=[]
var _last_effective_points:Array=[]
var _interest_initialized:=false
var _probes := {}
var _far := {}
var _tick := 0.0
var _lead := 96.0
var _vertical_lead := 80.0
var _active_mode := false
var _admission := []
var _manifest_ok := false
var _clock := 0.0
var _probe_retries := {}
var _probe_retry_at := {}
var _destination_pins := {}
var scatter_stream:Node3D
var initial_focus:Array=[]
var _auto_interest := false
var _last_publication_frame := -1
var _optional_denied_frame:=-1
var publication_budget:RefCounted


# Plan is a native dictionary from an audited sidecar. Required groups pin
# the entire initial safe corridor: spawn, all continue/checkpoint pads,
# transport origins/destinations, story routes, cameras. Never guess these
# from atlas coordinates. All positions must have physical mesh coverage.
func configure_plan(plan: Dictionary, cells: Array, material: Material, side: float, active_interest: Dictionary = {}, permit:RefCounted=null) -> bool:
	var schema := int(plan.get("schema",0))
	if not stream_allowed(permit) or schema not in [1,2]:
		return false
	if not plan.get("native_route_certificate",false) or not plan.get("admission_owner_verified",false):
		return false
	var keys: Variant = plan.get("grid_keys")
	var generation := String(plan.get("generation",""))
	if not keys is PackedStringArray or keys.size()!=cells.size() or generation.is_empty():
		return false
	var required: Variant = plan.get("required")
	var probes: Variant = plan.get("probes")
	var lead := float(plan.get("lead_radius",96.0))
	if not required is Dictionary or not probes is Dictionary or not is_finite(lead) or lead<48.0:
		return false
	if not configure(generation,cells,material,side,keys,permit):
		return false
	var selected: Array[String] = []
	var allpoints := []
	_active_mode = schema==2
	_lead = lead
	_vertical_lead = float(plan.get("vertical_lead",maxf(64.,lead*.75)))
	if not is_finite(_vertical_lead) or _vertical_lead<32.:return false
	if _active_mode:
		# Broad surveyed catalogue is proof metadata, not startup residency.
		if not _select_active(active_interest,selected,allpoints):return false
	else:
		for bucket in ["spawn","continue","transport","route","camera"]:
			var points: Variant = required.get(bucket)
			if not points is Array or points.is_empty():return false
			for p: Variant in points:
				if not p is Vector3 or not p.is_finite() or interested(p,0.).is_empty():return false
				allpoints.append(p)
				for key in interested(p,lead):
					if not selected.has(key):selected.append(key)
	# Require real ray segments for every cell before partial instantiation.
	# Native actual collision confirmation happens only after tree attach.
	for suffix in keys:
		var ray_segments: Variant = probes.get(suffix)
		if not ray_segments is Array or ray_segments.is_empty():return false
		for segment: Variant in ray_segments:
			if not segment is Array or segment.size()!=2 or not segment[0] is Vector3 or not segment[1] is Vector3:
				return false
			if not segment[0].is_finite() or not segment[1].is_finite() or segment[0].is_equal_approx(segment[1]):return false
		_probes[generation+":"+suffix]=ray_segments
	if (selected.is_empty() and not _active_mode) or selected.size()==cells.size():
		return false # ordinary full build is simpler if everything is pinned.
	_initial = PackedStringArray(selected)
	_initial.sort()
	_admission = allpoints
	if not _active_mode:initial_focus=allpoints.duplicate()
	_lead = lead
	_auto_interest = bool(plan.get("auto_interest",true))
	_manifest_ok = true
	return true


# Active input: separately verified host-owned per-bake projection of the
# selected save. Every exact destination states whether this bake owns it.
# An external seat can prefetch nearby cells, but isn't a fake arrival.
# A distant inactive bake can start with no physical cells at all.
func _select_active(active: Dictionary, selected: Array[String], admit: Array) -> bool:
	if int(active.get("schema",0))!=1 or not active.get("host_verified",false):return false
	var seats: Variant=active.get("seats")
	var pins: Variant=active.get("pins")
	var cameras:Variant=active.get("cameras")
	if not seats is Array or seats.is_empty() or not pins is Array or not cameras is Array:return false
	var slots:={}
	for row:Variant in seats:
		if not row is Dictionary:return false
		var slot:=int(row.get("slot",0))
		if slot<1 or slot>5 or slots.has(slot) or row.get("registration_only",false):return false
		slots[slot]=true
		if not _active_entry(row,selected,admit):return false
	for row:Variant in pins:
		if not row is Dictionary or String(row.get("reason","")).is_empty() or not _active_entry(row,selected,admit):return false
	for p:Variant in cameras:
		if not p is Vector3 or not p.is_finite():return false
		initial_focus.append(p)
		# Visual camera interest must not manufacture a physical destination.
	return true


func _active_entry(row: Dictionary, selected: Array[String], admit: Array) -> bool:
	var p:Variant=row.get("at")
	var owns:Variant=row.get("requires_here")
	var registration:Variant=row.get("registration_only",false)
	if not p is Vector3 or not p.is_finite() or not owns is bool or not registration is bool or (registration and not owns):return false
	# Exact native checkpoint registration pins only. These must not
	# manufacture a physical prefetch halo or a visual camera interest. The one-metre
	# registration footprint covers the real 1.10m body/edge probes.
	if not registration:initial_focus.append(p)
	if owns:
		if interested(p,0.).is_empty():return false
		admit.append(p)
		for key in interested(p,1.0 if registration else _lead):
			if not selected.has(key):selected.append(key)
	else:
		for key in _anisotropic_interest(p):
			if not selected.has(key):selected.append(key)
	return true


func _anisotropic_interest(at:Vector3)->PackedStringArray:
	# Opportunistic prefetch is XYZ-ranked; exact physical destination and
	# sloping terrain owner still use the complete original cell(s).
	var out:=PackedStringArray()
	for key in interested(at,_lead):
		var box:=bounds(key)
		var dy:=maxf(0.,maxf(box.position.y-at.y,at.y-box.end.y))
		if dy<=_vertical_lead:out.append(key)
	return out


# Detached worker builds only pinned near/physical cells. Unpublished far
# cells keep their ORIGINAL plain skyline meshes, not invisible mountains.
func prepare_manifest() -> bool:
	if not _manifest_ok or is_inside_tree():return false
	for key in _initial:
		if state(key)!=CellState.MISSING:return false
	for key in _initial:
		if not prepare_initial(key):return false
	for key in ids():
		if _initial.has(key):continue
		var row: Dictionary = _entries[key]
		var proxy := MeshInstance3D.new()
		proxy.name = "StreamPlainProxy_%d" % _far.size()
		proxy.mesh = row.pair[1]
		proxy.material_override = _material
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(proxy)
		_far[key]=proxy
	return true


func initial_keys() -> PackedStringArray:
	return _initial.duplicate()


func initial_ready() -> bool:
	if not _manifest_ok:return false
	for key in _initial:
		if state(key)!=CellState.READY:return false
	for p in _admission:
		if not can_arrive(p):return false
	return true


# Host passes authoritative local AND remote player positions, cameras and
# destination pins via this common union. Positions outside this bake are
# fine: the other runtime owns them. No eviction/reset on seat disconnect.
func request_points(points: Array, visual_points: Array = []) -> void:
	_last_points=points.duplicate()
	var previous_visual:=_last_visual_points
	_last_visual_points=visual_points.duplicate()
	# A transport pin remains a real physical interest even when the next
	# host poll reports the players at their origin. No stale release.
	var effective:Dictionary={}
	for p in points:
		if p is Vector3 and p.is_finite():effective[p]=true
	for pin in _destination_pins.values():effective[pin.at]=true
	var live_points:Array=effective.keys()
	# Exact identical stationary union needs no spatial scan. Publication
	# removes queued rows monotonically; exact sweeps can append anytime.
	if _interest_initialized and _last_effective_points==live_points and previous_visual==visual_points:return
	_interest_initialized=true
	_last_effective_points=live_points.duplicate()
	_prefetch_requested.clear()
	if is_instance_valid(scatter_stream):scatter_stream.request_points(live_points,_lead,visual_points)
	var rank:=_prefetch_requested.duplicate()
	for p:Vector3 in live_points:
		for key in (_anisotropic_interest(p) if _active_mode else interested(p,_lead)):
			if state(key)!=CellState.MISSING:continue
			var box:=bounds(key)
			var dx:=maxf(0.,maxf(box.position.x-p.x,p.x-box.end.x))
			var dz:=maxf(0.,maxf(box.position.z-p.z,p.z-box.end.z))
			var dy:=maxf(0.,maxf(box.position.y-p.y,p.y-box.end.y)) if _active_mode else 0.
			rank[key]=minf(rank.get(key,INF),dx*dx+dz*dz+dy*dy)
	for key in _exact_requested.keys():
		if state(key)==CellState.MISSING:rank[key]=-1.
		else:_exact_requested.erase(key)
	for pin in _destination_pins.values():
		for key in pin.keys_:
			if state(key)==CellState.MISSING:rank[key]=-INF
	_requested.assign(rank.keys())
	_requested.sort_custom(func(a,b):
		var da:float=rank[a]
		var db:float=rank[b]
		return a<b if da==db else da<db)


# A scatter batch's ordinary lead dependencies have the same renewable
# scope as the ranked player union. Exact sweep dependencies take the
# existing request_cell_keys path instead.
func request_prefetch_keys(keys_:PackedStringArray,distance_sq:float)->void:
	for key in keys_:
		if state(key)==CellState.MISSING:_prefetch_requested[key]=minf(_prefetch_requested.get(key,INF),distance_sq)


func pin_initial(keys_:PackedStringArray)->bool:
	if is_inside_tree() or not _manifest_ok:return false
	for key in keys_:
		if not _entries.has(key):return false
	for key in keys_:
		if not _initial.has(key):_initial.append(key)
	_initial.sort()
	return _initial.size()<ids().size()


func request_cell_keys(keys_:PackedStringArray)->void:
	for key in keys_:
		if state(key)!=CellState.MISSING:continue
		if _exact_requested.has(key):continue
		_exact_requested[key]=true
		# Actual blocked movement outranks optional scenery immediately.
		_requested.erase(key)
		_requested.push_front(key)


func can_arrive(at:Vector3,required:PackedStringArray=PackedStringArray())->bool:
	return super.can_arrive(at,required) and (not is_instance_valid(scatter_stream) or scatter_stream.decor_ready(at))


# Actual transport/respawn owner reserves exact destination cells, not a
# heuristic camera/velocity guess. Pins first in queue; no eviction on release.
func reserve_destination(owner:String,at:Vector3)->bool:
	if owner.is_empty() or not at.is_finite():return false
	var keys_:=interested(at,0.)
	if keys_.is_empty():return false
	if _destination_pins.has(owner) and _destination_pins[owner].at==at and _destination_pins[owner].keys_==keys_:return true
	_destination_pins[owner]={"at":at,"keys_":keys_}
	_interest_initialized=false
	request_points(_last_points,_last_visual_points)
	return true


func destination_ready(owner:String)->bool:
	if not _destination_pins.has(owner):return false
	var pin:Dictionary=_destination_pins[owner]
	return can_arrive(pin.at,pin.keys_)


func release_destination(owner:String)->void:
	if not _destination_pins.erase(owner):return
	_interest_initialized=false
	request_points(_last_points,_last_visual_points)


func _ready() -> void:
	super._ready()
	set_physics_process(_manifest_ok)


func _next_publication()->String:
	if _requested.is_empty():return ""
	var key:String=_requested[0]
	for pin in _destination_pins.values():
		for destination_key in pin.keys_:
			if _requested.has(destination_key):return destination_key
	return key

func _mandatory_key(key:String)->bool:
	if _exact_requested.has(key):return true
	for pin in _destination_pins.values():
		if key in pin.keys_:return true
	return false

func pending_optional(kind:String)->bool:
	if kind!="terrain":
		return is_instance_valid(scatter_stream) and scatter_stream.pending_optional(kind)
	if _last_publication_frame==Engine.get_process_frames():return false
	var key:=_next_publication()
	return not key.is_empty() and not _mandatory_key(key)

func allow_publication(kind:String,mandatory:bool)->bool:
	return not is_instance_valid(publication_budget) or publication_budget.allow(self,kind,mandatory)


func _physics_process(dt: float) -> void:
	if not _manifest_ok:return
	_clock+=dt
	_tick+=dt
	if _auto_interest and _tick>=.15:
		_tick=0.
		_collect_interest()
	# Physics can catch up with several ticks per rendered frame. Upload
	# at most one cell per process frame, not once per physics tick.
	var frame := Engine.get_process_frames()
	if not _requested.is_empty() and _last_publication_frame != frame:
		var key:=_next_publication()
		var mandatory:=_mandatory_key(key)
		if mandatory or _optional_denied_frame!=frame:
			if allow_publication("terrain",mandatory):
				_last_publication_frame=frame
				_requested.erase(key)
				_exact_requested.erase(key)
				if publish(key) and _far.has(key):
					_far[key].hide()
					_far[key].queue_free()
					_far.erase(key)
			else:_optional_denied_frame=frame

	for key in attached_ids():
		if state(key)!=CellState.ATTACHED or Engine.get_physics_frames()<_entries[key].attached_frame+2 or _clock<float(_probe_retry_at.get(key,0.)):continue
		if not certify(key,_probes[key]) and state(key)!=CellState.FAILED:
			var tries:=int(_probe_retries.get(key,0))+1
			_probe_retries[key]=tries
			_probe_retry_at[key]=_clock+.25
			if tries>=3:
				mark_failed(key)
				push_warning("Terrain streaming cell failed physical probes: "+key)


func _collect_interest() -> void:
	var points := []
	var cameras := []
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D:
			if ("roster_dormant" in p and p.roster_dormant) or ("puppet" in p and p.puppet):continue
			points.append(p.global_position)
			if p is CharacterBody3D:
				for sec in range(1,5):points.append(p.global_position+p.velocity*float(sec))
	var top := get_parent()
	while top!=null:
		if top.get_script()!=null and top.get_script().resource_path=="res://scripts/main.gd":
			for seat in top.players:
				if is_instance_valid(seat.pet):
					points.append(seat.pet.global_position)
					for sec in range(1,5):points.append(seat.pet.global_position+seat.pet.velocity*float(sec))
				if is_instance_valid(seat.cam):cameras.append(seat.cam.global_position)
			break
		top=top.get_parent()
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):cameras.append(camera.global_position)
	if not _active_mode:points.append_array(cameras) # schema1 compatibility
	request_points(points,cameras)


## Exact streamed equivalent of the original monolithic Land/Ground owner.
## Require current generation-owned native body and READY source cell.
## No generic group, no unrelated roof/structure or XYZ-height guess.
func owns_ready_floor(body:Variant,at:Vector3)->bool:
	if typeof(body)!=TYPE_OBJECT or not is_instance_valid(body):return false
	for key in interested(at,.05):
		if state(key)==CellState.READY and _entries[key].body==body:return true
	return false

## Future verified retirement must also forget old per-cell scheduling
## and certification retry state. Legacy one-way admission is unchanged.
func _retire_native_cell(key:String)->bool:
	if not super._retire_native_cell(key):return false
	_probe_retries.erase(key)
	_probe_retry_at.erase(key)
	_requested.erase(key)
	_exact_requested.erase(key)
	_prefetch_requested.erase(key)
	_interest_initialized=false
	return true