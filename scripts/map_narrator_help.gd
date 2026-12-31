extends RefCounted
## A read-only question desk. It does not advance the story, reveal a location,
## spend a map, request the network, or invent a reply from a future chapter.
const ADVENTURE:=preload("res://scripts/pause_adventure.gd")
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const JUI:=preload("res://scripts/jui_conversion_runtime.gd")
const TOOLS:=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
const LINES:=preload("res://scripts/narrator_lines.gd").LINES
const HINTS:=["hint_map0","hint_map1","hint_map2","hint_summit"]
const PLACE_LINES:={"cloud_dock":"cloud_dock","lantern_pass":"lantern_pass","west_pass":"at_west_pass","frost_spires":"at_frost_spires","three_lantern_city":"at_three_lantern_city","two_spoons":"at_two_spoons","boots_club":"at_boots_club","honey_bog":"honey_bog"}

static func _reply(text:String,beat:="",quote:="")->Dictionary:
	return {"text":text,"beat":beat,"quote":quote}

static func _recorded(beat:String,extra:="")->Dictionary:
	if not LINES.has(beat):return _reply(extra)
	var quote:String=LINES[beat][0]
	return _reply(quote+("\n\n"+extra if not extra.is_empty() else ""),beat,quote)

static func _with_voice(ready:bool,beat:String,text:String)->Dictionary:
	return _recorded(beat,text) if ready else _reply(text)

static func _words(text:String)->String:
	return text.strip_edges().to_lower().replace("’","'").replace("?"," ").replace("!"," ").replace("."," ").replace(","," ")

static func _any(text:String,phrases:Array)->bool:
	for phrase in phrases:
		if text.contains(phrase):return true
	return false

static func answer(main:Node,slot:int,atlas,question:String)->Dictionary:
	if not is_instance_valid(main) or not main.has_method("player") or main.player(slot)==null:
		return _reply("Open your atlas while your player is in the adventure first.")
	var q:=_words(question.left(180))
	if q.is_empty():return _reply("Ask me what to do next, about your active quests, the places you've charted, or how to use this map.")
	# Don't provide a hidden answer merely because the user guessed its name.
	if _any(q,["secret home","hidden home","stiffles' home","stiffles and larry's home","stump house","stump wood","wonderland entrance","hidden portal","dungeon portal","dimension tear","future reward","unlock all","cheat code"]):
		return _with_voice(GATE.quest_narration_ready(main,Game.opening_chapter),"atlas_help_hidden","I can help with places you've actually charted and the quests already in your journal.")
	var snap:=ADVENTURE.snapshot(main,slot)
	var map:Dictionary=main.exploration_map.snapshot(slot) if main.get("exploration_map") else {}
	var quest_ready:=GATE.quest_narration_ready(main,Game.opening_chapter)
	var c=main.get("quest_compass")
	var guide:String=c.saved_quest(slot) if is_instance_valid(c) else ""
	if _any(q,["map fragment","pocket trail map","buy a map","buy maps","purchase map","compass","guide me","guide work"]):
		var count:int=c.available_fragments(slot) if is_instance_valid(c) else 0
		if main.get("guest")==true and (not is_instance_valid(c) or not c.guest_ready()):return _reply("I'm waiting for the host to send your personal pouch. Physical quest guides use purchased map fragments, not the permanent paper clues.")
		var stock:="You have %d usable map fragment%s."%[count,"" if count==1 else "s"]
		if quest_ready:return _recorded("atlas_help_fragments",stock+" Reselecting a paid guide is free. The permanent story clues are separate.")
		return _reply(stock+" A pocket trail map costs two gold at a map seller. Inventory → Use Map Fragment selects an active objective. Changing objectives spends one.")
	if _any(q,["how do i use the map","atlas","photo","picture","map controls","map pin","zoom","pan map","polaroid"]):
		return _with_voice(quest_ready,"atlas_help_controls","Tap a discovered pin to attach or remove its picture. You can select several. Hide pictures clears the prints, not the pins. Zoom and Pan let you explore the actual mountain; Here centers your position when it's safe to show. Controller: Pan, move the reticle, then press A at a pin.")
	if _any(q,["where","how to get","get to","find "]):
		for e:Dictionary in map.get("entries",[]):
			if _words(e.title).length()>3 and q.contains(_words(e.title)) and is_instance_valid(atlas) and not atlas._feature(e.id).is_empty():return _place(e,atlas,quest_ready,true)
	if _any(q,["gold","money","wallet","pouch","how much honey"]):
		if not snap.wallet_ready:return _reply("I'm waiting for your wallet to arrive from the host.")
		if not quest_ready and q.contains("honey"):return _reply("Let's get through the opening chapter first. Your personal pouch is in Inventory.")
		return _with_voice(quest_ready,"atlas_help_wallet","Player %d has %d gold%s. Shops take your own gold, not another player's. The Inventory shows what you’re carrying."%[slot,snap.gold,", and %d honey"%snap.honey if quest_ready else ""])
	if _any(q,["where am i","where are we","current location","tell me about this place","what place is this"]):
		var marker:=String(map.get("marker_id",""))
		for e:Dictionary in map.get("entries",[]):
			if e.id==marker and is_instance_valid(atlas) and not atlas._feature(e.id).is_empty() and atlas.has_position:
				return _place(e,atlas,quest_ready,false)
		return _with_voice(quest_ready,"atlas_help_place","Your exact position isn't on the public atlas right now. Explore until a charted region is available, or inspect a discovered pin.")
	for job:Dictionary in snap.jobs:
		if quest_ready and job.status=="Active" and (_words(job.title) in q or _words(String(job.id).replace("_"," ")) in q):return _job(job,guide)
	for e:Dictionary in map.get("entries",[]):
		var title:=_words(e.title)
		if title.length()>3 and q.contains(title) and is_instance_valid(atlas) and not atlas._feature(e.id).is_empty():
			return _place(e,atlas,quest_ready,_any(q,["where","how to get","get to","find "]))
	if quest_ready and _any(q,["my active quests","my quests","all my quests","my journal"]):
		var rows:Array[String]=[]
		for job:Dictionary in snap.jobs:
			if job.status=="Active":rows.append("%s: %s%s"%[job.title,job.detail," (Your paid compass)" if guide==job.id else ""])
		var doc:=_workshop(main,slot,"doc")
		if not doc.is_empty():rows.append(doc)
		var marty:=_workshop(main,slot,"marty")
		if not marty.is_empty():rows.append(marty)
		if not rows.is_empty():return _recorded("atlas_help_quests","Your accepted jobs:\n"+"\n\n".join(rows))
	if quest_ready and _any(q,["doc","workshop","dungeon quest","jui jui"]):
		var result:=_workshop(main,slot,"doc")
		return _recorded("atlas_help_doc",result) if not result.is_empty() else _reply("There's no accepted workshop quest in your journal right now.")
	if quest_ready and _any(q,["marty","talisman","disturbance"]):
		var result:=_workshop(main,slot,"marty")
		return _recorded("atlas_help_marty",result) if not result.is_empty() else _reply("There's no accepted disturbance quest in your journal right now.")
	if _any(q,["where next","what next","what do i do","what should i do","stuck","my quest","side quest","objective","hint","help me","current quest","what's next","what is next","quests","journal"]):
		return _next(main,slot,snap,guide,quest_ready)
	if _any(q,["controller","controls","jump","attack","dodge","block"]):
		return _reply("Check the current character's moves and the button prompts. Different heroes have different tricks. Try the Basic attack and Dodge controls rather than repeating the same attack. For a quest-specific hint, ask what to do next.")
	if not quest_ready:return _next(main,slot,snap,guide,false)
	return _recorded("atlas_help_unknown","Ask about your current quest, your map fragments, the atlas controls, or a place you've discovered.")

# Only use the actual personal quest record, never the workshop/dungeon
# catalogue's hidden site list or future creature and reward names.
static func _workshop(main:Node,slot:int,kind:String)->String:
	var view:Array=[]
	if main.get("guest")==true:
		var net=main.get("net")
		if is_instance_valid(net) and net.get("guest_jui") is Array:view=net.guest_jui
	else:view=[Game.jui_conversions.row(slot),false,Game.marty_disturbance.row(slot)]
	if not JUI.valid_view(view):return ""
	if kind=="doc":
		var row:Dictionary=view[0]
		if not row.doc_quest and row.tools.is_empty():return ""
		var lines:Array[String]=[]
		for key in row.tools:
			if TOOLS.TOOLS.has(key) and row.tools[key] in ["carried","delivered"]:
				lines.append(String(TOOLS.TOOLS[key].name)+(" — return to Doc" if row.tools[key]=="carried" else " — delivered"))
		return "Doc’s accepted workshop quest: Recover the technology he asked for and return each carried tool. Ordinary berries: %d."%row.berries+("\n"+"\n".join(lines) if not lines.is_empty() else "")
	var row:Dictionary=view[2]
	if int(row.stage)==JUI.MARTY_STATE.STAGE_UNACCEPTED:return ""
	if not row.has_talisman:return "Marty’s disturbance quest is active. Speak with Marty for your device."
	if int(row.stage)==JUI.MARTY_STATE.STAGE_TRACED:return "You've confirmed a disturbance's residue. Return to Marty to report it. Keep the device."
	return "Marty’s accepted disturbance quest: Use your Jade Chrono Talisman from inventory near disturbances you discover. Stabilized: %d. I won't reveal an undiscovered tear."%row.stabilized_ids.size()

static func _job(job:Dictionary,guide:String)->Dictionary:
	return _recorded("atlas_help_quests","%s\n%s%s"%[job.title,job.detail,"\nYour paid compass is on that job." if guide==job.id else ""])

static func _next(main:Node,slot:int,snap:Dictionary,guide:String,quest_ready:bool)->Dictionary:
	var opening:Dictionary=snap.get("opening",{})
	if not opening.is_empty() and opening.get("status","")!="Completed":return _reply(String(opening.get("detail","Follow the current opening objective.")))
	if not quest_ready:return _reply("Keep following the opening chapter. I'll explain the rest after it finishes.")
	for job:Dictionary in snap.jobs:
		if job.status=="Active" and job.id==guide:return _job(job,guide)
	if guide!="story":
		for job:Dictionary in snap.jobs:
			if job.status=="Active":return _job(job,guide)
	var st=main.get("story")
	if not is_instance_valid(st):return _reply("Your active objectives will appear in the journal when the adventure is ready.")
	if main.get("guest")==true:return _reply("Follow your host's current story objective and your own active journal. I won't invent a route from missing host information.")
	if st.checkpoint_bear.has_pending():return _reply("Deal with the current Bear challenge before trying another kettle. Your last secured checkpoint is still yours.")
	if st.fight:return _reply("The Bear is already awake. Follow the encounter's on-screen prompts and use the honey you have collected.")
	if st.beaten:return _reply("The summit encounter is complete. Check your journal for the goals you have left.")
	if st.has_map():return _recorded("hint_summit","The story map is complete. Your journal tracks the current objective.")
	var p=main.player(slot).pet
	var closest:=INF
	var beat:=""
	if is_instance_valid(p):
		for scrap in st.pieces:
			if is_instance_valid(scrap) and scrap.is_inside_tree() and scrap.has_meta("hint"):
				var hint:=String(scrap.get_meta("hint"));var distance:float=p.global_position.distance_squared_to(scrap.global_position)
				if hint in HINTS and distance<closest:beat=hint;closest=distance
	var progress:="You have %d of %d permanent story clues."%[snap.found,snap.parts]
	return _recorded(beat,progress) if not beat.is_empty() else _reply(progress+" Follow the active story objective in your journal.")

static func _place(entry:Dictionary,atlas,ready:bool,direction:bool)->Dictionary:
	var text:="%s is already charted. Select its pin on the atlas to see the location."%entry.title
	if direction and atlas.has_position:
		var e:Dictionary=atlas._feature(entry.id)
		var d:Vector2=e.pos-atlas.at
		if d.length()>15.:
			var along:="north" if d.y<0. else "south"
			var across:="west" if d.x<0. else "east"
			var dir:=along if absf(d.x)<absf(d.y)*.46 else (across if absf(d.y)<absf(d.x)*.46 else along+"-"+across)
			text+=" On the map it's generally %s of you. Follow the visible terrain and paths; this isn't a route through obstacles."%dir
		else:text+=" You're already close to that pin."
	if not direction and ready and PLACE_LINES.has(entry.id):return _recorded(PLACE_LINES[entry.id],text)
	return _with_voice(ready,"atlas_help_place",text)
