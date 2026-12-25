extends RefCounted
## Shared exact context/payload admission for native author and compiled
## package runtime. This module never writes files or changes the live
## plan until normal source-identical publication has been admitted.
const SKIN := preload("res://scripts/land/skin.gd")
const DRESS := preload("res://scripts/land/dress.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const SCHEMA := 1
const REGIONS := {"lantern":"res://scripts/world/lantern_land.gd","jade":"res://scripts/world/jade_land.gd","bog":"res://scripts/world/bog_land.gd","farm":"res://scripts/world/farm_land.gd","dock":"res://scripts/world/dock_land.gd","stump":"res://scripts/world/stump_wood.gd"}
var _bad := false

func _sha(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()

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

func _canonical_equal(a: Variant,b: Variant) -> bool:
	_bad=false
	var ca = _canonical(a)
	var cb = _canonical(b)
	return not _bad and ca==cb

func _header_matches(land,cert:Dictionary,header:Dictionary)->bool:
	if header.is_empty() or not header.get("notes") is Dictionary or not header.notes.get("live_works_plan_required",false) or not _canonical_equal(cert,header.notes.get("context",{})):return false
	if header.w!=land.g.w or header.d!=land.g.d or header.from!=land.g.from or header.step!=land.g.step or header.h!=land.g.h:return false
	# Exact cached maps may add a lazily derived key, but may not replace a
	# different preexisting result supplied by another system.
	if land.has_meta("maps"):
		var current: Dictionary=land.get_meta("maps")
		for name in current:
			if not header.maps.has(name) or not _canonical_equal(current[name],header.maps[name]):return false
	var variants = header.notes.get("mesh_variants",{})
	if not variants is Dictionary or not _row_and_variant_valid(land,header.strewn,variants):return false
	# Cached geometry is certified against the same full grid/layers. The
	# legacy path merely materializes additional all-zero default layers.
	for name in header.lies:
		if land.g.lies.has(name):
			if land.g.lies[name]!=header.lies[name]:return false
		else:
			for value in header.lies[name]:
				if value!=0.0:return false
	return true

func _assemble(cert:Dictionary,header:Dictionary,cells:Array[Array])->Dictionary:
	return {"context":cert,"cells":cells,"maps":header.maps,"rows":header.strewn,"variants":header.notes.mesh_variants,"lies":header.lies}

## The package gate supplies a verified source identity, not reconstructed
## hydrology or a mutable user:// resource. Recompute the native live plan.
func read_packaged(land,region:String,gate)->Dictionary:
	if land==null or gate==null or land.has_meta("meshes") and not land.get_meta("meshes").is_empty():return {}
	var cert=context(land,region,gate.source_info(region))
	if cert.is_empty():return {}
	var opened=gate.header_index(region,cert)
	if opened.is_empty() or not _header_matches(land,cert,opened.header):return {}
	var cells:Array[Array]=[]
	for i in opened.index.rows.size():
		var q:Array=gate.region_cell(opened,i)
		if q.size()!=2:return {}
		cells.append(q)
	return _assemble(cert,opened.header,cells)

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
