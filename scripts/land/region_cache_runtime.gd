extends RefCounted
## Immutable package read or explicit developer proof; if unavailable the
## actual original live Works pipeline runs unchanged.
const CACHE_PATH := "res://tools/land/region_bake_cache.gd"
const CONTEXT := preload("res://scripts/land/cache/region_cache_context.gd")
const PACKAGE := preload("res://scripts/land/cache/package_cache.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")

func lookup(land) -> Dictionary:
	var shared=CONTEXT.new()
	var packaged=PACKAGE.requested()
	var gate=null
	if packaged:
		gate=PACKAGE.shared(FINE.lite,FINE.plain_materials(),FINE.handheld)
		if gate==null:return {}
	elif not OS.is_debug_build() or OS.get_environment("GAD_REGION_CACHE_PROOF")!="1" or not ResourceLoader.exists(CACHE_PATH):
		return {}
	if not LOWER.there() or not FileAccess.file_exists(LOWER.FILE):return {}
	for region in shared.REGIONS:
		var piece=load(shared.REGIONS[region])
		# Only the actual live authored Works instance can be admitted.
		if not is_same(piece._land,land):continue
		if packaged:return shared.read_packaged(land,region,gate)
		var source="user://region_bakes/%s_proof.res"%region
		var pack="user://land_cell_packs/%s_proof"%region
		if not FileAccess.file_exists(source):return {}
		return load(CACHE_PATH).new().read_exact(land,region,FileAccess.get_sha256(LOWER.FILE),source,pack)
	return {}

func cover(land,root:Node3D,data:Dictionary)->bool:
	if data.is_empty() or data.context.quality_lite!=FINE.lite or data.context.quality_handheld!=FINE.handheld:return false
	return CONTEXT.new().publish_skin(land,root,data,land.skin())!=null

func scatter(land,data:Dictionary)->Dictionary:
	if data.is_empty():return {}
	var cache=CONTEXT.new()
	# The live water/bridges run in their ordinary order. If they or another
	# feature mutate scatter dependencies, fall back instead of seeding.
	var current=cache.context(land,data.context.region,data.context.source)
	if not cache._canonical_equal(current,data.context):return {}
	# A water/bridge callback can populate a previously absent map. Never
	# overwrite a different result produced by a live stage.
	if land.has_meta("maps"):
		var live:Dictionary=land.get_meta("maps")
		for name in live:
			if not data.maps.has(name) or not cache._canonical_equal(live[name],data.maps[name]):return {}
	if not cache.seed_scatter_cache(land,data):return {}
	return data.rows

