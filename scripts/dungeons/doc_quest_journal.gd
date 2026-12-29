extends RefCounted
## Read-only per-player journal. Preserve secrecy of the actual gate
## coordinates, and never announce unreleased rooms as playable.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const TOOLS:=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")

static func summarize(row:Dictionary,network_mode:bool=false,streamed:bool=false)->Dictionary:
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
				var hint:="Find hidden gateway" if CATALOG.scene_ready(spec.dungeon) and not network_mode and not streamed else "Access still closed"
				lines.append(CATALOG.display_name_for(spec.dungeon)+" • "+hint)
	var intro:="Search off the later mountain roads. Bring each recovered tool to Doc at Rider–Waite."
	if network_mode:intro+=" Dungeon entry is currently local only."
	elif streamed:intro+=" Dungeon entry is not available in this streamed world yet."
	if delivered==TOOLS.TOOLS.size():intro="All five tools recovered! Visit Doc’s workshop."
	return {"detail":intro+"\n"+"\n".join(lines),"status":"%d / %d"%[delivered,TOOLS.TOOLS.size()]}
