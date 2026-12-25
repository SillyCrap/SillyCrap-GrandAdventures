extends RefCounted
## Developer-only full Works.build experiment. Ordinary build is the default.
## No alternate runtime scene, no export/release activation.
const CACHE_PATH := "res://tools/land/region_bake_cache.gd"
const LOWER := preload("res://scripts/world/lower_slopes.gd")

func lookup(land) -> Dictionary:
	if not OS.is_debug_build() or OS.get_environment("GAD_REGION_CACHE_PROOF")!="1" or not ResourceLoader.exists(CACHE_PATH):
		return {}
	var cache = load(CACHE_PATH).new()
	if not LOWER.there() or not FileAccess.file_exists(LOWER.FILE):return {}
	for region in cache.REGIONS:
		var piece=load(cache.REGIONS[region])
		# Identity, not box/name/seed-based guesses. Existing other Works
		# and base land do not qualify, including BakedLand reconstructions.
		if not is_same(piece._land,land):continue
		var source="user://region_bakes/%s_proof.res"%region
		var pack="user://land_cell_packs/%s_proof"%region
		if not FileAccess.file_exists(source):return {}
		return cache.read_exact(land,region,FileAccess.get_sha256(LOWER.FILE),source,pack)
	return {}

func cover(land,root:Node3D,data:Dictionary)->bool:
	if data.is_empty():return false
	return load(CACHE_PATH).new().publish_skin(land,root,data,land.skin())!=null

func scatter(land,data:Dictionary)->Dictionary:
	if data.is_empty():return {}
	var cache=load(CACHE_PATH).new()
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

