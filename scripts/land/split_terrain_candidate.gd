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
	for seat in seats:
		if not seat is Dictionary or not seat.get("slot") is int or seat.slot<1 or seat.slot>5 or seen.has(seat.slot) or not seat.get("at") is Vector3 or not seat.at.is_finite() or not seat.get("requires_here") is bool:return false
		seen[seat.slot]=true
		var ids_:=interested(seat.at,lead)
		if seat.requires_here and interested(seat.at,0.0).is_empty():return false
		for key in ids_:selected[key]=true
		if seat.requires_here:_pinned["seat:%d"%seat.slot]={"at":seat.at,"keys":interested(seat.at,0.0)}
	for pin in pins:
		if not pin is Dictionary or not pin.get("owner") is String or pin.owner.is_empty() or _pinned.has(pin.owner) or not pin.get("at") is Vector3 or not pin.at.is_finite():return false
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
	if not allowed() or owner.is_empty() or not at.is_finite():return false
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
	return {"split":_reader.stats(),"plain_files":_plain.read_files,"plain_bytes":_plain.read_bytes,"plain_proxies":_far.size()}
