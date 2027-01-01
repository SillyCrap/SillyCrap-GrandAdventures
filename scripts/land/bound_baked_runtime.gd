extends "res://scripts/land/baked_stream_runtime.gd"
## Source-only actual BakedStreamRuntime scheduling and native owner proof.
## Data adapter cannot become actual production authority. No default caller.
const BOUND=preload("res://scripts/land/bound_slope_data.gd")
const SCATTER=preload("res://scripts/land/bound_scatter_runtime.gd")
var _bound
var _certified_permit:RefCounted
var _certified_owner:=""
static func allowed()->bool:
	return OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-slope-runtime" in OS.get_cmdline_user_args() and OPT_IN in OS.get_cmdline_user_args()

## Source QA only: actual raw original ground survey, never modifies or
## writes certified plan. Both original flags must be false.
static func create(data,raw_plan:Dictionary,active:Dictionary,footprints:String,footprint_sha:String)->Node3D:
	if not allowed() or data==null or data.get_script()!=BOUND or raw_plan.get("native_route_certificate")!=false or raw_plan.get("admission_owner_verified")!=false or raw_plan.get("source_sha")!=data._record.source_sha:return null
	var rt=load("res://scripts/land/bound_baked_runtime.gd").new()
	rt._bound=data
	var plan:=raw_plan.duplicate(true)
	plan.generation=data._split.manifest().generation
	# Only the explicit in-process QA candidate gets the local active path.
	# This is not a native host certificate, not a signed or saved record.
	plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true
	plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
	var active_qa:=active.duplicate(true);active_qa.schema=1;active_qa.host_verified=true
	var placeholders:Array=[];placeholders.resize(data.cell_count())
	if not rt.configure_plan(plan,placeholders,data.land().skin(),SKIN.CELL*data.header_bake().step,active_qa):
		rt.free();return null
	var scatter:=SCATTER.new()
	if not scatter.configure_bound(data,rt,footprints,footprint_sha) or not rt.pin_initial(scatter.admission_dependencies(rt._admission)) or not rt.prepare_manifest():
		scatter.free();rt.free();return null
	var root:=Node3D.new();root.name="BoundLandSourceQA"
	rt.name="BakedCellStream";scatter.name="BakedScatterStream"
	root.add_child(rt);root.add_child(scatter);rt.scatter_stream=scatter
	scatter.prepare(root,rt.initial_focus)
	if scatter.status().failed>0:root.free();return null
	root.set_meta("land",data.land());root.set_meta("cell_stream",rt)
	root.set_meta("source_qa_only",true)
	return root

## Future production base terrain constructor. The existing verified package
## and its actual title selection are the only inputs; do not grant native
## authority from a raw source draft or a caller's active-interest dictionary.
## This constructor is not yet wired to complete physical owner/host
## construction, so the package gate deliberately remains fail-closed.
static func create_certified(permit:RefCounted,owner:String)->Node3D:
	if not OS.has_feature("template") or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd" or not permit.is_verified_for_stream():return null
	var selected:Dictionary=permit.bound_split_construction(owner)
	if selected.is_empty():return null
	var data=permit.split_data(owner)
	if data==null:return null
	var plan:Dictionary=selected.plan
	if plan.source_sha!=data._record.source_sha or plan.native_route_certificate!=true or plan.admission_owner_verified!=true:return null
	plan.generation=data._split.manifest().generation
	var rt=load("res://scripts/land/bound_baked_runtime.gd").new()
	rt._bound=data;rt._certified_permit=permit;rt._certified_owner=owner
	var assembled:Dictionary=load("res://scripts/world/certified_bound_native_details.gd").initial(data,owner,plan,selected.active,permit)
	if assembled.is_empty():rt.free();return null
	var placeholders:Array=[];placeholders.resize(data.cell_count())
	if not rt.configure_plan(plan,placeholders,data.land().skin(),SKIN.CELL*data.header_bake().step,assembled.active,permit):
		rt.free();return null
	var scatter=load("res://scripts/world/bound_high_scatter_qa.gd").new() if owner=="high" else SCATTER.new()
	if not scatter.configure_certified(data,rt,permit,owner) or (owner=="high" and not scatter.setup_treads(data)) or not rt.pin_initial(scatter.admission_dependencies(rt._admission)) or not rt.prepare_manifest():
		scatter.free();rt.free();return null
	var root:=Node3D.new();root.name="BoundLandCertifiedBase"
	rt.name="BakedCellStream";scatter.name="BakedScatterStream"
	root.add_child(rt);root.add_child(scatter);rt.scatter_stream=scatter
	scatter.prepare(root,rt.initial_focus)
	if scatter.status().failed>0:root.free();return null
	if not load("res://scripts/world/certified_bound_native_details.gd").attach(data,owner,root,rt,scatter,assembled,permit):root.free();return null
	root.set_meta("land",data.land());root.set_meta("cell_stream",rt)
	root.set_meta("certified_header",data.header_bake())
	return root

func _runtime_allowed()->bool:
	if _certified_permit==null:return allowed()
	if not OS.has_feature("template") or not stream_allowed(_certified_permit) or _bound==null:return false
	return _certified_permit.valid_split_runtime(_certified_owner,_bound._record)

func configure(generation:String,cells:Array,material:Material,side:float,grid_keys:PackedStringArray=PackedStringArray(),permit:RefCounted=null)->bool:
	if not _runtime_allowed() or permit!=_certified_permit or _bound==null or not _entries.is_empty() or material==null or not is_finite(side) or side<=0.0:return false
	var desc:Array=_bound.mesh_descriptors()
	if cells.size()!=desc.size() or grid_keys.size()!=desc.size() or generation!=_bound._split.manifest().generation:return false
	for i in desc.size():
		var row:Dictionary=desc[i]
		if cells[i]!=null or grid_keys[i]!=row.key:return false
		var key:=generation+":"+grid_keys[i]
		if _entries.has(key):return false
		_entries[key]={"ordinal":i,"pair":[],"box":row.bounds,"state":CellState.MISSING,"node":null,"body":null,"attached_frame":-1}
	_generation=generation;_material=material;_side=side
	_sorted_ids=PackedStringArray(_entries.keys());_sorted_ids.sort()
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

func prepare_manifest()->bool:
	if not _runtime_allowed() or not _manifest_ok or is_inside_tree():return false
	for key in _initial:
		if state(key)!=CellState.MISSING or not prepare_initial(key):return false
	for key in ids():
		if _initial.has(key):continue
		var mesh:ArrayMesh=_bound.plain_mesh(_entries[key].ordinal)
		if mesh==null:return false
		var proxy:=MeshInstance3D.new();proxy.name="StreamPlainProxy_%d"%_far.size();proxy.mesh=mesh;proxy.material_override=_material;proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(proxy);_far[key]=proxy
	return true

func _make_cell(key:String)->bool:
	if not _runtime_allowed() or not _entries.has(key) or state(key)!=CellState.MISSING:return false
	var row:Dictionary=_entries[key]
	var pair:Array=_bound.near_pair(row.ordinal)
	if pair.size()!=2:row.state=CellState.FAILED;return false
	row.pair=pair
	var ok:=super._make_cell(key)
	row.pair=[]
	return ok
