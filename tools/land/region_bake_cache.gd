extends RefCounted
## Offline lossless cache of only the expensive procedural land mesh/scatter
## slice. A live Works plan is always required. No water/road/bridge/_after
## reconstruction and no runtime activation in this authoring proof.
const SKIN := preload("res://scripts/land/skin.gd")
const DRESS := preload("res://scripts/land/dress.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const PACKER := preload("res://tools/land/baked_cell_pack.gd")
const SOURCE := preload("res://tools/land/region_cache_source.gd")
const SCHEMA := 1
const REGIONS := {"lantern":"res://scripts/world/lantern_land.gd","jade":"res://scripts/world/jade_land.gd","bog":"res://scripts/world/bog_land.gd","farm":"res://scripts/world/farm_land.gd","dock":"res://scripts/world/dock_land.gd","stump":"res://scripts/world/stump_wood.gd"}
var _bad := false
## Authoring-only audit of the home seam callback. Never a replacement for
## live Terrain and never serialized as geometry.
var stump_boundary_report := {}
var stump_boundary_samples := PackedFloat64Array()

func _sha(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()

func _tree_files(path: String,out: Array[String]) -> bool:
	var dir := DirAccess.open(path)
	if dir == null:
		return false
	for file in dir.get_files():
		if file.get_extension()=="gd":
			out.append(path.path_join(file))
	for folder in dir.get_directories():
		if not folder.begins_with(".") and not _tree_files(path.path_join(folder),out):
			return false
	return true

## Conservative exact source fingerprint. A future release may embed a
## validated build-time digest of these sources to avoid repeated file I/O,
## but this proof deliberately refuses unavailable source files.
func source_context(expected_lower: String) -> Dictionary:
	if expected_lower.length()!=64 or not LOWER.there() or not FileAccess.file_exists(LOWER.FILE) or FileAccess.get_sha256(LOWER.FILE)!=expected_lower:
		return {}
	var paths: Array[String] = []
	if not _tree_files("res://scripts",paths) or paths.is_empty():
		return {}
	paths.sort()
	var pairs: Array = []
	for path in paths:
		var h := FileAccess.get_sha256(path)
		if h.length()!=64:return {}
		pairs.append([path,h])
	var ver := Engine.get_version_info()
	return {"schema":SCHEMA,"engine":String(ver.get("string","")),"engine_hash":String(ver.get("hash","")),"scripts_sha":_sha(var_to_bytes(pairs)),"script_count":paths.size(),"lower_sha":expected_lower}

## Exact old-piece callback used by terrain.gd when the shipped lower bake
## exists. Refuse CLI generation if a static region has already been planned
## with a potentially different callback.
func fresh_live_plan(region: String,expected_lower: String,perturb := 0.0):
	if not REGIONS.has(region) or expected_lower.length()!=64 or not LOWER.there() or FileAccess.get_sha256(LOWER.FILE)!=expected_lower:
		return null
	var piece = load(REGIONS[region])
	if piece._land != null:
		return null
	if region=="stump":
		return _stump_live_plan(piece,perturb)
	# Farm meets the already planned Lantern edge, and Dock meets the
	# already planned Farm edge. Match Terrain.SET_IN dependency direction
	# and do not author against a default/unknown neighbour.
	var prior:Array[String]=[]
	if region in ["farm","dock"]:prior.append("lantern")
	if region=="dock":prior.append("farm")
	for name in prior:
		if load(REGIONS[name])._land!=null:return null
	for name in prior:
		var neighbour=load(REGIONS[name])
		neighbour.old=func(x:float,z:float)->float:return LOWER.ground_y(x,z)
		neighbour.land()
	# perturb is for isolated negative QA only; capture CLI does not expose it.
	piece.old=func(x: float,z: float)->float:return LOWER.ground_y(x,z)+perturb
	return piece.land()

## StumpHome.install resolves its old heights via level.terrain.set_in
## before falling back to level.terrain.height_at. With this exact shipped
## Lower present all Stump seam queries are covered by Bog or Lower. Prove
## that for every actual query; do not invent a value for any fallback.
func _stump_live_plan(piece,perturb:float):
	var bog=load(REGIONS["bog"])
	if bog._land!=null:return null
	bog.old=func(x:float,z:float)->float:return LOWER.ground_y(x,z)
	bog.land()
	var terrain=load("res://scripts/terrain.gd")
	stump_boundary_report={"calls":0,"bog":0,"lower":0,"fallback":0,"other":0}
	stump_boundary_samples.clear()
	piece._old=func(x:float,z:float)->float:
		stump_boundary_report.calls+=1
		var next=terrain.set_in(x,z)
		if next==null:
			stump_boundary_report.fallback+=1
			return NAN
		var owner:=2
		if next==bog:stump_boundary_report.bog+=1;owner=0
		elif next==LOWER:stump_boundary_report.lower+=1;owner=1
		else:stump_boundary_report.other+=1
		var y:float=next.ground_y(x,z)+perturb
		# Preserve actual double values and exact owner per call (not Vec3
		# float32 quantization or aggregate counts alone).
		stump_boundary_samples.append_array(PackedFloat64Array([x,y,z,owner]))
		return y
	var plan=piece.land()
	if stump_boundary_report.calls==0 or stump_boundary_report.fallback!=0 or stump_boundary_report.other!=0 or not stump_boundary_samples.size()==stump_boundary_report.calls*4:
		piece._land=null
		return null
	return plan

func _canonical(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = v.keys()
		for key in keys:
			if not key is String and not key is StringName:
				_bad=true;return null
		keys.sort_custom(func(a,b):return String(a)<String(b))
		var entries: Array = []
		for k in keys:
			entries.append([String(k),_canonical(v[k])])
		return ["dictionary",entries]
	if v is Array:
		var entries: Array = []
		for item in v:entries.append(_canonical(item))
		return ["array",entries]
	if typeof(v) in [TYPE_OBJECT,TYPE_CALLABLE,TYPE_SIGNAL,TYPE_RID]:
		_bad=true
		return null
	return v

func _nonzero_layers(land) -> Dictionary:
	var out := {}
	for name in land.g.lies:
		var a = land.g.lies[name]
		if not a is PackedFloat32Array or a.size()!=land.g.w*land.g.d:
			_bad=true;return {}
		# GROUND.layer lazily creates zero-filled default layers. A missing
		# layer and its explicit all-zero counterpart are semantically identical.
		for value in a:
			if value != 0.0:
				out[name]=a
				break
	return out

func _kind_state() -> Dictionary:
	var out := {}
	DRESS.names()
	for name in DRESS.kinds:
		var k: Dictionary = DRESS.kinds[name].duplicate()
		# These generator/material callbacks are live; code is pinned by the
		# source hash and material still comes from ordinary DRESS publication.
		for field in ["make","plain","speck","material"]:
			k.erase(field)
		out[name]=k
	return out

func _noise_state(land) -> Dictionary:
	var out := {}
	for p in land.noise.get_property_list():
		var name_: String = p.name
		if p.usage & PROPERTY_USAGE_STORAGE and not name_ in ["resource_path","resource_name","resource_local_to_scene","resource_scene_unique_id","script"]:
			out[name_] = land.noise.get(name_)
	return out

## Fingerprint the actual planned inputs to Skin.points/cell and Dress.sow.
## Source pinned, height/layers exact, planned old seam baked into the grid;
## no serialized callables, hydrology or dynamic feature topology.
func context(land,region: String,source_info: Dictionary) -> Dictionary:
	_bad=false
	if land==null or not REGIONS.has(region) or source_info.is_empty() or not land.g.h is PackedFloat32Array or land.g.h.size()!=land.g.w*land.g.d:
		return {}
	var state := {"schema":SCHEMA,"region":region,"source":source_info,"w":land.g.w,"d":land.g.d,"step":land.g.step,"from":land.g.from,"h":land.g.h,"layers":_nonzero_layers(land),"holes":land.g.holes,"open":land.get_meta("open",PackedByteArray()),"mouths":land.mouths,"seed":land.seed_,"place":land.place,"floors":land.floors,"scatter":land.order.get("scatter",{}),"put":land.order.get("put",{}),"dress":land.order.get("dress",true),"noise":_noise_state(land),"registry":_kind_state(),"lite":FINE.lite,"handheld":FINE.handheld,"plain_materials":FINE.plain_materials()}
	var ordered = _canonical(state)
	if _bad:return {}
	return {"schema":SCHEMA,"region":region,"source":source_info,"planned_sha":_sha(var_to_bytes(ordered)),"quality_lite":FINE.lite,"quality_handheld":FINE.handheld,"live_plan_required":true,"water_features_preserved":true,"rivers":land.rivers.size(),"roads":land.roads.size(),"bridges":land.bridges.size(),"caves":land.caves.size()}

func _variant_modes(k: Dictionary) -> Array:
	var heap: bool = FINE.lite and k.has("white") and k.has("plain")
	var swap: float = FINE.swap(k.get("swap",0.0)) if k.has("plain") and not heap else 0.0
	var out := [[heap,""]]
	if swap>0.0:
		out.append([true,""])
		if k.has("speck") and DRESS.SPECK<float(k.get("far",120.0)):
			out.append([true,"speck"])
	out.append([k.get("rock",false) and k.has("plain"),""])
	return out

func _variant_key(name: String,mode: Array) -> String:
	return "%s %s" % [name,mode[1] if mode[1]!="" else str(mode[0])]

func _row_and_variant_valid(land,rows: Dictionary,variants: Dictionary) -> bool:
	# Reproduce exactly the modes DRESS.put_batch asks its own mesh cache for.
	# No far/speck/collision replacement is invented.
	var expected := {}
	var own: Dictionary = land.order.get("scatter",{})
	for name in rows:
		if not DRESS.kinds.has(name) or not rows[name] is Array:
			return false
		if own.has(name) and own[name] is bool and not own[name]:
			return false
		var k: Dictionary = DRESS.kinds[name].duplicate()
		if own.get(name) is Dictionary:k.merge(own[name],true)
		if k.get("near",false):return false
		var count: int = k.get("kinds",3)
		if rows[name].is_empty():continue
		for row in rows[name]:
			if not row is Array or row.size()!=3 or not row[0] is int or row[0]<0 or row[0]>=count or not row[1] is PackedFloat32Array or not row[2] is Array or row[2].is_empty() or row[1].size()!=row[2].size()*20:
				return false
			for at in row[2]:
				if not at is Array or at.size()!=2 or not at[0] is Transform3D or not at[1] is float:
					return false
		for mode in _variant_modes(k):
			expected[_variant_key(name,mode)]=count
	if expected.size()!=variants.size():return false
	for name in expected:
		if not variants.has(name) or not variants[name] is Array or variants[name].size()!=expected[name]:
			return false
		for mesh in variants[name]:
			if not mesh is ArrayMesh or mesh.get_surface_count()==0:
				return false
	return true

## Exact current pipeline, never BakedLand.of(): no quantization or compressed
## vertex conversion that ordinary procedural Skin.cover does not perform.
func generate_payload(land) -> Dictionary:
	if land==null or not land.order.get("dress",true) or land.has_meta("meshes") and not land.get_meta("meshes").is_empty():
		return {}
	var all := SKIN.points(land)
	var cells: Array[Array] = []
	for cz in range(0,land.g.d-1,SKIN.CELL):
		for cx in range(0,land.g.w-1,SKIN.CELL):
			var q := SKIN.cell(land,all,cx,cz)
			if not q.is_empty():cells.append(q)
	if cells.is_empty():return {}
	var rows := DRESS.sow(land)
	for k in DRESS.chosen(land):
		if k.get("near",false) or not rows.has(k.name) or rows[k.name].is_empty():continue
		for mode in _variant_modes(k):
			DRESS.meshes(land,k,mode[0],mode[1])
	var variants: Dictionary = land.get_meta("meshes",{})
	if not _row_and_variant_valid(land,rows,variants):return {}
	return {"cells":cells,"rows":rows,"maps":land.get_meta("maps",{}),"variants":variants,"lies":land.g.lies.duplicate(true)}

## Data-only source master, compatible with independent packer. Intentionally
## not a BakedLand instance: cannot be mistaken for a live Works builder.
func write_source(land,region: String,expected_lower: String,path: String) -> Dictionary:
	if not path.begins_with("user://region_bakes/") or ".." in path or path.get_extension()!="res" or FileAccess.file_exists(path):
		return {}
	if land==null or land.has_meta("maps") or land.has_meta("meshes"):return {}
	var source_info := source_context(expected_lower)
	var cert := context(land,region,source_info)
	if cert.is_empty():return {}
	var data := generate_payload(land)
	if data.is_empty():return {}
	if not _canonical_equal(cert,context(land,region,source_info)):return {}
	var artifact := SOURCE.new()
	artifact.w=land.g.w;artifact.d=land.g.d;artifact.step=land.g.step;artifact.from=land.g.from
	artifact.h=land.g.h;artifact.lies=data.lies;artifact.maps=data.maps
	artifact.order={"seed":land.seed_,"region_cache_proof":true}
	artifact.cells=data.cells;artifact.strewn=data.rows
	artifact.notes={"context":cert,"mesh_variants":data.variants,"live_works_plan_required":true}
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))!=OK:return {}
	if ResourceSaver.save(artifact,path,ResourceSaver.FLAG_COMPRESS)!=OK:return {}
	return {"source_path":path,"source_sha":FileAccess.get_sha256(path),"context":cert,"cells":data.cells.size()}

func _canonical_equal(a: Variant,b: Variant) -> bool:
	_bad=false
	var ca = _canonical(a)
	var cb = _canonical(b)
	return not _bad and ca==cb

## Candidate read. Validates source pack and actual *live* plan context before
## exposing any generated payload; no live node or land-state mutation.
func read_exact(land,region: String,expected_lower: String,source_path: String,pack_dir: String) -> Dictionary:
	if land==null or land.has_meta("meshes") and not land.get_meta("meshes").is_empty():return {}
	var source_info := source_context(expected_lower)
	var cert := context(land,region,source_info)
	if cert.is_empty():return {}
	var reader := PACKER.new()
	if not reader.open_index(source_path,pack_dir):return {}
	var header := reader.load_header()
	if header.is_empty() or not header.notes.get("live_works_plan_required",false) or not _canonical_equal(cert,header.notes.get("context",{})):return {}
	if header.w!=land.g.w or header.d!=land.g.d or header.from!=land.g.from or header.step!=land.g.step or header.h!=land.g.h:return {}
	# Exact cached maps may add a lazily derived key, but may not replace a
	# different preexisting result supplied by another system.
	if land.has_meta("maps"):
		var current: Dictionary=land.get_meta("maps")
		for name in current:
			if not header.maps.has(name) or not _canonical_equal(current[name],header.maps[name]):return {}
	var variants = header.notes.get("mesh_variants",{})
	if not variants is Dictionary or not _row_and_variant_valid(land,header.strewn,variants):return {}
	# Cached geometry is certified against the same full grid/layers. The
	# legacy path merely materializes additional all-zero default layers.
	for name in header.lies:
		if land.g.lies.has(name):
			if land.g.lies[name]!=header.lies[name]:return {}
		else:
			for value in header.lies[name]:
				if value!=0.0:return {}
	var cells: Array[Array] = []
	for i in reader.manifest.rows.size():
		var pair:=reader.load_cell(i)
		if pair.size()!=2:return {}
		cells.append(pair)
	return {"context":cert,"cells":cells,"maps":header.maps,"rows":header.strewn,"variants":variants,"lies":header.lies}

## Demonstration only. Caller must retain original Works and use its normal
## water/bridge/wayside/mist/_after stages. Separate runtime admission needed.
func publish_skin(land,root:Node3D,data:Dictionary,material:Material) -> Node3D:
	if data.is_empty():return null
	# Preserve Skin.cover -> Skin.points seed side effect for later rock detail.
	SKIN._dice(land.seed_)
	var body:=StaticBody3D.new();body.name="Ground";body.add_to_group("land");root.add_child(body)
	for q in data.cells:SKIN.show(root,body,q,material,SKIN.CELL*land.g.step)
	return body

func seed_scatter_cache(land,data:Dictionary) -> bool:
	if data.is_empty() or land.has_meta("meshes") and not land.get_meta("meshes").is_empty():return false
	for name in data.lies:
		if not land.g.lies.has(name):
			land.g.layer(name)
	land.set_meta("maps",data.maps)
	land.set_meta("meshes",data.variants)
	return true
