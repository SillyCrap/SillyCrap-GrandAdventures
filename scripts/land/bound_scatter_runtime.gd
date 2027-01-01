extends "res://scripts/land/scatter_batch_stream.gd"
## Source-only use of actual native published scatter roles, visual and
## physical footprint certificates, and exact per-batch row restoration.
## No production permit and no scatter data retained across publications.
var _footprints
var _certified_permit:RefCounted
var _certified_owner:=""
var _certified_record:Dictionary={}
static func allowed()->bool:
	return OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-slope-runtime" in OS.get_cmdline_user_args()
func configure_bound(data,terrain,path:String,expected_sha:String)->bool:
	if not allowed() or not is_instance_valid(terrain) or is_inside_tree():return false
	var index=load("res://scripts/land/slope_scatter_index.gd").new()
	if not index.open(data._split,data._record.split_index_sha,path,expected_sha):return false
	return _configure_index(data,terrain,index)

func configure_certified(data,terrain,permit:RefCounted,owner:String)->bool:
	if not OS.has_feature("template") or not is_instance_valid(terrain) or is_inside_tree() or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd" or not permit.is_verified_for_stream():return false
	if terrain.get_script()==null or terrain.get_script().resource_path!="res://scripts/land/bound_baked_runtime.gd" or terrain._certified_permit!=permit or terrain._certified_owner!=owner:return false
	var binding:Dictionary=permit.bound_split_owner_binding(owner)
	if binding.is_empty() or data==null or data._record!=binding.record:return false
	var index=load("res://scripts/land/slope_scatter_index.gd").new()
	if not index.open_certified(data._split,permit,owner):return false
	_certified_permit=permit;_certified_owner=owner;_certified_record=binding.record.duplicate(true)
	return _configure_index(data,terrain,index)

func _configure_index(data,terrain,index)->bool:
	if index.generation()!=terrain._generation:return false
	_terrain=terrain;_land=data.land();_all=DRESS.chosen(_land)
	var kinds:Dictionary={}
	for k in _all:
		if not k.get("near",false):kinds[k.name]=k
	var staged:Dictionary={}
	for id in index.row_ids():
		var row:Dictionary=index.descriptor(id)
		if not kinds.has(row.kind):return false
		var k:Dictionary=kinds[row.kind]
		if not is_equal_approx(row.far,float(k.get("far",120.))+DRESS.CELL*.7):return false
		staged[id]={"kind":k,"source":[],"bounds":row.bounds,"physical_bounds":row.physical_bounds,"deps":row.deps,"state":BatchState.MISSING,"proxy":null,"frame":-1,"shape_count":0,"retries":0,"retry_at":0.}
	_footprints=index
	return _index_rows(staged)
func _runtime_data_allowed()->bool:
	return allowed() if _certified_permit==null else (OS.has_feature("template") and _certified_permit.valid_split_runtime(_certified_owner,_certified_record))

func _source_row(key:String)->Array:
	if _footprints==null:return []
	if _certified_permit==null:return _footprints.row_payload(key) if allowed() else []
	if not OS.has_feature("template") or not _certified_permit.valid_split_runtime(_certified_owner,_certified_record):return []
	return _footprints.row_payload(key)
