extends RefCounted
## Read-only per-player journal. Preserve secrecy of the actual gate
## coordinates, and never announce unreleased rooms as playable.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const TOOLS:=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")

## Read the same approved native deployment policy as the actual owner.
## This only reports candidate gateway availability; it never mounts or
## certifies a surface, changes a receipt, or exposes gate coordinates.
static func streamed_world(main:Node)->bool:
	return is_instance_valid(main) and (("world_stream_decision" in main and bool(main.world_stream_decision.get("stream",false))) or ("world_stream_host" in main and is_instance_valid(main.world_stream_host)))

static func available_rooms(main:Node)->Array[String]:
	var out:Array[String]=[]
	if not is_instance_valid(main) or not "world_stream_decision" in main or not "world_stream_host" in main:return out
	var surface=load("res://scripts/dungeons/dungeon_surface_owner.gd")
	var wire=load("res://scripts/dungeons/dungeon_lan_replication.gd")
	var net=main.get("net")
	var network:bool=is_instance_valid(net) and net.mode!=0
	if main.guest:
		# Guest may show the same fixed resident LAN catalog; host still
		# verifies every actual admission. No client-supplied room IDs.
		if not network or not net.has_method("is_guest") or not net.is_guest() or not wire.resident(main):return out
		for id in CATALOG.IDS:
			if wire.enabled(id) and CATALOG.scene_ready(id):out.append(id)
		return out
	if not surface.deployment_allowed(main):return out
	if network and (not net.has_method("dungeon_room_replication_ready") or not net.dungeon_room_replication_ready()):return out
	var streamed:=streamed_world(main)
	var source_review:bool=streamed and surface._bound_home_host_review(main)
	for id in CATALOG.IDS:
		if streamed and id!="hall_of_mirrors" and not source_review:continue
		if network and (not net.has_method("dungeon_lan_room_enabled") or not net.dungeon_lan_room_enabled(id)):continue
		if CATALOG.scene_ready(id):out.append(id)
	return out

static func summarize(row:Dictionary,network_mode:bool=false,streamed:bool=false,available:Array=[])->Dictionary:
	var delivered:=0
	var lines:Array[String]=[]
	for tool:String in TOOLS.TOOLS:
		var spec:Dictionary=TOOLS.TOOLS[tool]
		var status:String=row.get("tools",{}).get(tool,"")
		match status:
			"delivered":
				delivered+=1
				lines.append(spec.name+" • Delivered to Doc")
			"carried":lines.append(spec.name+" • Return to Doc")
			_:
				var hint:="Find hidden gateway" if spec.dungeon in available and CATALOG.scene_ready(spec.dungeon) else "Access still closed"
				lines.append(CATALOG.display_name_for(spec.dungeon)+" • "+hint)
	var intro:="Search off the later mountain roads. Bring each recovered tool to Doc at Rider–Waite."
	if network_mode:
		intro+=(" Dungeon entry is unavailable in this network session." if available.is_empty() else " Resident LAN gateways supported; the host verifies every entry and personal completion.")
	elif streamed:
		intro+=(" Dungeon entry is not available in this streamed world yet." if available.is_empty() else " Only approved native gateways are available in this streamed world.")
	if delivered==TOOLS.TOOLS.size():intro="All five tools recovered! Visit Doc’s workshop."
	return {"detail":intro+"\n"+"\n".join(lines),"status":"%d / %d"%[delivered,TOOLS.TOOLS.size()]}
