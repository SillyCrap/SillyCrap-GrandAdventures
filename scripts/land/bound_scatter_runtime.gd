extends "res://scripts/land/scatter_batch_stream.gd"
## Source-only use of actual native published scatter roles, visual and
## physical footprint certificates, and exact per-batch row restoration.
## No production permit and no scatter data retained across publications.
var _footprints
static func allowed()->bool:
	return OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-slope-runtime" in OS.get_cmdline_user_args()
func configure_bound(data,terrain,path:String,expected_sha:String)->bool:
	if not allowed() or not is_instance_valid(terrain) or is_inside_tree():return false
	var index=load("res://scripts/land/slope_scatter_index.gd").new()
	if not index.open(data._split,data._record.split_index_sha,path,expected_sha):return false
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
func _source_row(key:String)->Array:
	return _footprints.row_payload(key) if allowed() and _footprints!=null else []
