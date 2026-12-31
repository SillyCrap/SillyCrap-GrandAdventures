extends "res://scripts/land/cell_stream.gd"
## Explicit source-only native proof: existing CellStream publication and
## native own-body certification backed by metadata-only split entries.
## Never referenced by Main, never accepts an unsigned live gameplay permit.
## Only terrain readiness is reported; combined scatter/transport/route
## authority remains in the existing signed host adapter.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PLAIN=preload("res://scripts/land/slope_plain_reader.gd")
const FLAG:="--qa-slope-split-adapter"
var _reader
var _plain
var _far:Dictionary={}
var _pinned:Dictionary={}
var _header_land
var _header_bake:Resource
var _residency_slots:Dictionary={}
var _residency_lead:=0.0
var _retired_ids:Dictionary={}
var _evictions:=0
var _rehydrations:=0

static func allowed()->bool:
	return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args()

## No original master ResourceLoader call. The caller still authenticates
## master raw bytes via the reader. Returns null before any live attachment.
static func open_candidate(source:String,folder:String,split_sha:String,plain_folder:String,plain_sha:String):
	if not allowed():return null
	var reader:=SPLIT.new()
	if not reader.open_index(source,folder,split_sha,0):return null
	var plains:=PLAIN.new()
	if not plains.open(reader,split_sha,plain_folder,plain_sha):return null
	var header:=reader.load_header()
	if header.is_empty():return null
	var bake:Resource=load("res://scripts/land/baked_land.gd").new()
	for key in SPLIT.HEADER_FIELDS:
		if key!="source_meta":bake.set(key,header[key])
	for key in header.source_meta:bake.set_meta(key,header.source_meta[key])
	var land=bake.land()
	var node=load("res://scripts/land/split_terrain_candidate.gd").new()
	if not node._configure_index(reader,plains,land.skin(),bake.step*SKIN.CELL):
		node.free();return null
	node._header_bake=bake;node._header_land=land
	node.set_meta("candidate_only",true)
	node.set_meta("authoritative_combined_arrival",false)
	return node

## Source-only test owner chooses its original complete-world provider.
## No partial candidate is returned or attached on any validation failure.
## The production MountainRock/LowerSlopes fallback is not edited here.
static func detached_or_original(source:String,folder:String,split_sha:String,plain_folder:String,plain_sha:String,seats:Array,pins:Array,lead:float,original:Callable):
	if not original.is_valid():return null
	var candidate=open_candidate(source,folder,split_sha,plain_folder,plain_sha)
	if is_instance_valid(candidate):
		if candidate.prepare_seats(seats,pins,lead):return candidate
		candidate.free()
	return original.call()

func _configure_index(reader,plains,material:Material,side:float)->bool:
	if not allowed() or not _entries.is_empty() or material==null or not is_finite(side) or side<=0.0:return false
	var manifest:Dictionary=reader.manifest()
	if manifest.is_empty() or plains.manifest().is_empty():return false
	_reader=reader;_plain=plains
	_generation=manifest.generation;_material=material;_side=side
	for i in manifest.mesh_rows.size():
		var row:Dictionary=manifest.mesh_rows[i];var key:=_generation+":"+String(row.key)
		if _entries.has(key):return false
		_entries[key]={"ordinal":i,"pair":[],"box":row.bounds,"state":CellState.MISSING,"node":null,"body":null,"attached_frame":-1}
	_sorted_ids=PackedStringArray(_entries.keys());_sorted_ids.sort()
	# Exact spatial indexing used by base CellStream; no eager pair required.
	for key in _sorted_ids:
		var box:AABB=_entries[key].box
		var x0:=floori(box.position.x/BIN);var x1:=floori(box.end.x/BIN)
		var z0:=floori(box.position.z/BIN);var z1:=floori(box.end.z/BIN)
		if (x1-x0+1)*(z1-z0+1)>4096:_wide_ids.append(key);continue
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var bin:=Vector2i(x,z)
				if not _bins.has(bin):_bins[bin]=[]
				_bins[bin].append(key)
	for bin in _bins:_bins[bin]=PackedStringArray(_bins[bin])
	return true

func _make_cell(key:String)->bool:
	if not allowed() or not _entries.has(key) or state(key)!=CellState.MISSING:return false
	var row:Dictionary=_entries[key]
	var pair:Array=_reader.load_mesh(row.ordinal)
	if pair.size()!=2:return false
	row.pair=pair
	var ok:=super._make_cell(key)
	# Actual scene MeshInstance/CollisionShape owns the published resources;
	# metadata for every unopened cell remains resource-free.
	row.pair=[]
	if ok and _retired_ids.has(key):_rehydrations+=1
	if ok and _far.has(key):
		var proxy:Node3D=_far[key]
		if is_instance_valid(proxy):remove_child(proxy);proxy.queue_free()
		_far.erase(key)
	return ok

## Detached setup: original plain-only distant skyline and selected exact
## initial terrain cells. The actual caller discards this whole candidate
## if any source or proxy is missing. Existing ordinary rebuild path stays.
func prepare_seats(seats:Array,pins:Array=[],lead:=0.0)->bool:
	if not allowed() or is_inside_tree() or not is_finite(lead) or lead<0.0 or seats.is_empty() or seats.size()>5 or not _far.is_empty():return false
	var selected:Dictionary={};var seen:Dictionary={}
	_residency_lead=lead
	for seat in seats:
		if not seat is Dictionary or not seat.get("slot") is int or seat.slot<1 or seat.slot>5 or seen.has(seat.slot) or not seat.get("at") is Vector3 or not seat.at.is_finite() or not seat.get("requires_here") is bool:return false
		seen[seat.slot]=true
		_residency_slots[seat.slot]={"at":seat.at,"requires_here":seat.requires_here}
		var ids_:=interested(seat.at,lead)
		if seat.requires_here and interested(seat.at,0.0).is_empty():return false
		for key in ids_:selected[key]=true
		if seat.requires_here:_pinned["seat:%d"%seat.slot]={"at":seat.at,"keys":interested(seat.at,0.0)}
	for pin in pins:
		if not pin is Dictionary or not pin.get("owner") is String or pin.owner.is_empty() or pin.owner.begins_with("seat:") or _pinned.has(pin.owner) or not pin.get("at") is Vector3 or not pin.at.is_finite():return false
		var keys_:=interested(pin.at,0.0)
		if keys_.is_empty():return false
		_pinned[pin.owner]={"at":pin.at,"keys":keys_}
		for key in keys_:selected[key]=true
	for key in ids():
		if selected.has(key):
			if not prepare_initial(key):return false
			continue
		var row:Dictionary=_entries[key]
		var mesh:ArrayMesh=_plain.mesh(row.ordinal)
		if mesh==null:return false
		var proxy:=MeshInstance3D.new();proxy.name="OriginalPlain_%05d"%row.ordinal;proxy.mesh=mesh;proxy.material_override=_material;proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(proxy);_far[key]=proxy
	return true

## Exact terrain-only reservation. Does not mint transport/relocation or
## checkpoint authority. Caller must also certify original scatter support.
func reserve_terrain(owner:String,at:Vector3)->bool:
	if not allowed() or owner.is_empty() or owner.begins_with("seat:") or not at.is_finite():return false
	var keys_:=interested(at,0.0)
	if keys_.is_empty():return false
	_pinned[owner]={"at":at,"keys":keys_}
	return true
func publish_terrain(owner:String,budget:=2)->bool:
	if not allowed() or not _pinned.has(owner) or budget<1 or budget>8:return false
	var count:=0
	for key in _pinned[owner].keys:
		if state(key)==CellState.MISSING:
			if count>=budget:continue
			if not publish(key):return false
			count+=1
	return true
func terrain_ready(owner:String)->bool:
	if not allowed() or not _pinned.has(owner):return false
	return can_arrive(_pinned[owner].at,_pinned[owner].keys)
func header_land():return _header_land
func decode_stats()->Dictionary:
	return {"split":_reader.stats(),"plain_files":_plain.read_files,"plain_bytes":_plain.read_bytes,"plain_proxies":_far.size(),"evictions":_evictions,"rehydrations":_rehydrations}

## Explicit owner releases only its extra terrain reservation. Seat pins
## remain exclusively controlled by the complete authoritative-seat snapshot.
func release_terrain(owner:String)->bool:
	if not allowed() or owner.begins_with("seat:") or not _pinned.has(owner):return false
	_pinned.erase(owner)
	return true

## Source-only physical residency experiment. The caller must pass every
## original numbered seat plus all actual support/route/transport interests
## and live camera points. Unknown/malformed or incomplete roster fails
## closed. No save, LAN, teleport, route or combined-site authorization.
## A seat may only move its terrain-owned pin onto an already certified
## destination. Reserve and publish a cold destination separately first.
func reconcile_residency(seats:Array,support_points:Array,cameras:Array,keep_radius:float,budget:=1)->Dictionary:
	var refused:={"ok":false,"evicted":0}
	if not allowed() or not is_inside_tree() or OS.get_thread_caller_id()!=OS.get_main_thread_id() or not global_transform.is_equal_approx(Transform3D.IDENTITY):return refused
	if support_points.size()>512 or cameras.size()>32:return refused
	if seats.size()!=_residency_slots.size() or seats.is_empty() or budget<1 or budget>2 or not is_finite(keep_radius) or keep_radius<maxf(maxf(_side*3.0,_residency_lead+_side),48.):return refused
	var proposed:Dictionary={}
	var points:Array[Vector3]=[]
	for seat in seats:
		if not seat is Dictionary or not seat.get("slot") is int or not _residency_slots.has(seat.slot) or proposed.has(seat.slot) or not seat.get("at") is Vector3 or not seat.at.is_finite() or not seat.get("requires_here") is bool:return refused
		# Losing this owner's seat lease needs a future verified
		# inter-owner handoff. Terrain-only QA cannot assert that
		# a different world provider now owns a physical destination.
		if _residency_slots[seat.slot].requires_here and not seat.requires_here:return refused
		if seat.requires_here and not can_arrive(seat.at):return refused
		proposed[seat.slot]={"at":seat.at,"requires_here":seat.requires_here}
		points.append(seat.at)
	for point in support_points+cameras:
		if not point is Vector3 or not point.is_finite():return refused
		points.append(point)
	# Commit all seat pin changes atomically only after full validation.
	for slot in proposed:
		var owner:="seat:%d"%slot
		var row:Dictionary=proposed[slot]
		if row.requires_here:_pinned[owner]={"at":row.at,"keys":interested(row.at,0.)}
		else:_pinned.erase(owner)
	_residency_slots=proposed
	var protected:Dictionary={}
	for pin in _pinned.values():
		points.append(pin.at)
		for key in pin.keys:protected[key]=true
	for point in points:
		for key in interested(point,keep_radius):protected[key]=true
	var count:=0
	for key in ids():
		if count>=budget:break
		if protected.has(key) or state(key)!=CellState.READY:continue
		if _retire_if_unoccupied(key):count+=1
	return {"ok":true,"evicted":count}

## A real broad collision query conservatively refuses retirement when a
## dynamic body, character, moving platform or uncertain collider overlaps
## the physical terrain envelope. A capped query likewise refuses. This is
## an extra fail-closed check, never a replacement for owner pin completeness.
func _retire_if_unoccupied(key:String)->bool:
	if not _entries.has(key) or state(key)!=CellState.READY or _far.has(key):return false
	var row:Dictionary=_entries[key]
	var chunk:Node3D=row.node
	var body:StaticBody3D=row.body
	if not is_instance_valid(chunk) or not chunk.is_inside_tree() or chunk.is_queued_for_deletion() or not is_instance_valid(body) or not body.is_inside_tree() or PhysicsServer3D.body_get_shape_count(body.get_rid())!=1:return false
	var plain:MeshInstance3D=chunk.get_node_or_null("Plain")
	if not is_instance_valid(plain) or not plain.mesh is ArrayMesh:return false
	var area:AABB=(row.box as AABB).grow(2.0)
	if not area.position.is_finite() or not area.size.is_finite():return false
	var shape:=BoxShape3D.new()
	shape.size=area.size.max(Vector3.ONE)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(Basis.IDENTITY,area.get_center())
	query.collision_mask=0xffffffff
	query.collide_with_bodies=true
	query.collide_with_areas=false
	query.exclude=[body.get_rid()]
	var hits:=get_world_3d().direct_space_state.intersect_shape(query,128)
	if hits.size()>=128:return false
	for hit in hits:
		var occupant=hit.get("collider")
		if not is_instance_valid(occupant) or not occupant is StaticBody3D or occupant is AnimatableBody3D:return false
	# Publish the exact original plain surface before removing the near
	# owner. Same immutable mesh/material, no second source decode, no
	# collision on the proxy. The near mesh and physical body are freed.
	var proxy:=MeshInstance3D.new()
	proxy.name="OriginalPlain_%05d"%row.ordinal
	proxy.mesh=plain.mesh
	proxy.material_override=_material
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(proxy)
	_far[key]=proxy
	row.state=CellState.MISSING
	row.node=null
	row.body=null
	row.attached_frame=-1
	row.pair=[]
	_attaching.erase(key)
	remove_child(chunk)
	chunk.queue_free()
	_retired_ids[key]=true
	_evictions+=1
	return true