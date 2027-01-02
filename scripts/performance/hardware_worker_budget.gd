extends RefCounted
## One native hardware policy. These are admission limits, not CPU affinity:
## Godot's worker pool and OS schedule the actual threads, including Jolt.
## Keep measured safety caps until a larger workload has a verified benefit.
const GIB:=1073741824
const ASSET_MIN_CORES:=8
const ASSET_MIN_FREE:=4*GIB
const NPC_MIN_ACTORS:=128
const NPC_MAX_PARTS:=4

static func available_memory()->int:
	var memory:=OS.get_memory_info()
	return int(memory.get("available",memory.get("free",0)))

static func logical_processors()->int:
	return maxi(1,OS.get_processor_count())

static var _deck_board_checked := false
static var _deck_board := false

static func is_deck_board(vendor:String,product:String)->bool:
	return vendor.strip_edges().to_lower()=="valve" and product.strip_edges().to_lower() in ["jupiter","galileo"]

static func steam_deck()->bool:
	if OS.get_name()!="Linux":return false
	if OS.get_environment("SteamDeck")=="1" or OS.has_feature("deck_native_stream"):return true
	# A directly launched Linux executable may not inherit Steam's flag.
	# Use only the two known Valve hardware identities, not generic SteamOS.
	if not _deck_board_checked:
		_deck_board_checked=true
		var vendor="/sys/class/dmi/id/sys_vendor"
		var product="/sys/class/dmi/id/product_name"
		if FileAccess.file_exists(vendor) and FileAccess.file_exists(product):
			_deck_board=is_deck_board(FileAccess.get_file_as_string(vendor),FileAccess.get_file_as_string(product))
	return _deck_board

static func handheld()->bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web") or steam_deck()

static func reserve(logical:int)->int:
	return mini(maxi(1,logical),maxi(2,ceili(maxi(1,logical)*0.125)))

static func build_workers(work:int,logical:int)->int:
	if work<=0:return 0
	return mini(work,maxi(1,maxi(1,logical)-reserve(logical)))

static func terrain_workers(work:int,logical:int,constrained:bool)->int:
	# Bounded scratch buffers; 24 is the measured large desktop optimum.
	return mini(build_workers(work,logical),2 if constrained else (24 if logical>=32 else 12))

static func asset_requests(logical:int,available:int,constrained:bool)->int:
	# Concurrent native resource paths, NOT dedicated threads. Do not
	# increase the number of simultaneous GPU model mounts with CPU count.
	return 2 if not constrained and logical>=ASSET_MIN_CORES and available>=ASSET_MIN_FREE else 1

static func npc_parts(actors:int,logical:int)->int:
	if logical<4 or actors<NPC_MIN_ACTORS:return 0
	return mini(mini(logical-2,NPC_MAX_PARTS),ceili(float(actors)/96.))

static func report()->Dictionary:
	var logical:=logical_processors()
	var available:=available_memory()
	var constrained:=handheld()
	return {"logical_processors":logical,"cpu":OS.get_processor_name(),"available_ram_bytes":available,"platform":OS.get_name(),"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"constrained_platform":constrained,"engine_pool_max":ProjectSettings.get_setting("threading/worker_pool/max_threads",-1),"engine_low_priority_ratio":ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio",0.3),"jolt":ProjectSettings.get_setting("physics/3d/physics_engine"),"separate_physics_thread":ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false),"reserve_headroom":reserve(logical),"construction_workers":build_workers(logical,logical),"terrain_workers":terrain_workers(logical,logical,constrained),"asset_requests":asset_requests(logical,available,constrained),"npc_max_parts":0 if constrained else npc_parts(10000,logical)}
