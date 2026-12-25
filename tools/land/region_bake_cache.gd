extends "res://scripts/land/cache/region_cache_context.gd"
## Offline lossless cache of only the expensive procedural land mesh/scatter
## slice. A live Works plan is always required. No water/road/bridge/_after
## reconstruction and no runtime activation in this authoring proof.
const PACKER := preload("res://tools/land/baked_cell_pack.gd")
const SOURCE := preload("res://tools/land/region_cache_source.gd")
## Authoring-only audit of the home seam callback. Never a replacement for
## live Terrain and never serialized as geometry.
var stump_boundary_report := {}
var stump_boundary_samples := PackedFloat64Array()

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
	if not _header_matches(land,cert,header):return {}
	var cells: Array[Array] = []
	for i in reader.manifest.rows.size():
		var pair:=reader.load_cell(i)
		if pair.size()!=2:return {}
		cells.append(pair)
	return _assemble(cert,header,cells)

