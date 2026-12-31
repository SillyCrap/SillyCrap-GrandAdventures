extends RefCounted
## Model selects real, read-only evidence and generates its own short joke.
## Exact evidence is retained by the game: a local model is not authoritative
## about quest state, geography, currency, unlocks or gameplay actions.
const HELP:=preload("res://scripts/map_narrator_help.gd")
const NARRATOR_LINES:=preload("res://scripts/narrator_lines.gd").LINES
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
# Public starter roster only. Character bible protected comedy traits, not
# hidden NPCs, unlocks, locations or upcoming story/reward material.
const LORE:={"Stiffles":"Sleepy, lazy goat; headbutts and bonks; Larry's friend.","Larry":"Gassy, impatient llama; butt-scoots, fart glides, and loves snacks.","Carl":"Cow who swoons around the heroes; spectacular backflips.","Alf":"Laid-back alpaca; upside-down guitar-playing peacekeeper.","Walter":"Penguin who waddles when he could fly; belly-flop enthusiast.","Belton":"Gruff helpful bull boxer, not the Bear.","Cheeks":"Tiny bossy chick drill instructor with a megaphone.","Casey":"Tipsy horse with rope-tied bottle; delightfully crooked gait.","Granny Ram":"Gentle elderly ram; loves chimes, surprisingly strong.","Ralph":"Rude and gleeful frog who enjoys a good laugh.","Gomez":"Runs the warming stop; a detective with a serious air.","Chef Whiskers":"Frantic chef cat; hats and honey slaps."}
const BAD:=["http","www.","<|","system prompt","instruction","developer","password","credit card","social security","private","fuck","shit","bitch","cunt","porn","sexual","nude","kill","die ","stupid","idiot","moron","hate you","secret","hidden","portal","tear","mansion","wonderland","dungeon","tarot","unlock","reward","treasure","cheat","teleport","coordinate","location","north","south","east","west","bridge","cave","summit","town","forest","monastery","mountain pass","quest item","boss","godddard","goddard","marty","medusa","doc","queen","bee-lantis","beelantis","bear","key","door","clue","future","next chapter","entrance","stump","gate","recipe","unlocking","press ","go to ","follow ","likes to","once tried","your new joke","rare kind of weather"]
const UNKNOWN:="I haven't confirmed that in your current adventure. Ask me about an accepted quest or a discovered pin."
const MAX_SYSTEM:=2400
const MAX_REPLY:=280

static func _short(text:String,limit:=200)->String:
	var s:=text.replace("\r"," ").replace("\n"," ").strip_edges()
	if s.length()<=limit:return s
	# Only complete clauses, rather than clipping a numeric fact or noun.
	var end:=s.rfind(".",limit-1)
	if end>=25:return s.left(end+1)
	end=s.rfind(";",limit-1)
	if end>=25:return s.left(end)+"."
	return "Check your current journal for the full objective."

static func _plain(row:Dictionary)->String:
	var text:=String(row.get("text",""));var beat:=String(row.get("beat",""));var quote:=String(row.get("quote",""))
	if beat.begins_with("atlas_help_") and not quote.is_empty() and text.begins_with(quote):
		text=text.substr(quote.length()).strip_edges()
	return text

static func _add(facts:Dictionary,id:String,value:String)->void:
	var short:=_short(value)
	if not short.is_empty():facts[id]=short

static func build(main:Node,slot:int,atlas,question:String,fallback:Dictionary,examples:=true)->Dictionary:
	if not is_instance_valid(main) or main.player(slot)==null or fallback.get("beat")=="atlas_help_hidden":return {}
	var words:=question.strip_edges().left(180)
	if words.is_empty():return {}
	var ready:=GATE.quest_narration_ready(main,Game.opening_chapter)
	var facts:Dictionary={"F0":UNKNOWN}
	var q:=words.to_lower()
	var c=main.get("quest_compass")
	var count:int=c.available_fragments(slot) if is_instance_valid(c) else 0
	if main.get("guest")==true and (not is_instance_valid(c) or not c.guest_ready()):
		_add(facts,"F1","Waiting for the host's personal map inventory.")
	else:
		_add(facts,"F1","You have %d usable fragment%s. Pocket maps cost two gold. In Inventory, Use Map Fragment guides a quest. Switching costs one fragment; reselecting a paid guide is free."%[count,"" if count==1 else "s"])
	_add(facts,"F2","Tap a charted pin to add or remove its picture. Multiple pins retain pictures. Hide pictures leaves pins visible. Zoom and Pan explore the map; Here centers your public position.")
	_add(facts,"F3",_plain(HELP.answer(main,slot,atlas,"What should I do next?")))
	_add(facts,"F4",_plain(HELP.answer(main,slot,atlas,"Where am I?")))
	if ready:
		_add(facts,"F5",_plain(HELP.answer(main,slot,atlas,"My active quests")))
		_add(facts,"F6",_plain(HELP.answer(main,slot,atlas,"How much gold?")))
	# Query-specific recognized context (e.g. a known location or Doc's
	# accepted job) is another selectable fact, not an invented answer.
	if fallback.get("beat","")!="atlas_help_unknown":_add(facts,"F7",_plain(fallback))
	var lore:Array[String]=[]
	var character:=""
	for name in LORE:
		if name in ["Stiffles","Larry"] or ready:
			lore.append(name+": "+LORE[name])
			if q.contains(String(name).to_lower()):
				character=name
				_add(facts,"F8",String(name)+": "+LORE[name])
	var system:="You choose an answer for the dry, affectionate storybook Narrator. The game prints the selected fact; YOU do not explain facts. Only the current listed facts count; prior replies are conversation context, not current evidence. Output exactly a fact ID, a vertical bar, and ONE fresh fictional joke about a public character, under 15 words. Never give directions, instructions, spoilers, new gameplay claims or insults to the real player. If facts don't match select F0. Format: F2 | YOUR NEW JOKE. Make a specific witty metaphor from a real character quirk and the question, not a generic friendship line or a factual description of a new event.\n"
	if examples:
		# Exact established benign lines. These demonstrate cadence only;
		# do not introduce story events or new facts into the evidence.
		system+="Existing voice style, do not repeat these: "
		for beat in ["fall","bonk","idle"]:system+=String(NARRATOR_LINES[beat][0])+" "
		system+="\n"

	# Keep the actual facts ahead of optional character notes and inside the
	# strictest native Android system-prompt limit (2500 UTF-16 characters).
	for id in ["F0","F7","F3","F1","F2","F4","F8","F5","F6"]:
		if not facts.has(id):continue
		var sentence:String=String(id)+": "+String(facts[id])+"\n"
		if system.length()+sentence.length()>MAX_SYSTEM-260:facts.erase(id)
		else:system+=sentence
	var lead:="Public cast (fictional jokes only): "
	if system.length()+lead.length()<MAX_SYSTEM:system+=lead
	for line in lore:
		if system.length()+line.length()+2>MAX_SYSTEM:break
		system+=line+"; "
	if not character.is_empty():
		var cue:String="\nThe asked-about character is "+character+": "+LORE[character]+" Build a short metaphor around that quirk."
		if system.length()+cue.length()<=MAX_SYSTEM:system+=cue
	elif q.contains("map") or q.contains("fragment"):
		var cue:="\nHumor focus: Larry butt-scoots and fart-glides; Stiffles is lazy and headbutts. Compare a quirk with map-reading."
		if system.length()+cue.length()<=MAX_SYSTEM:system+=cue
	if system.length()>MAX_SYSTEM:return {}
	var preferred:="F7" if facts.has("F7") else "F0"
	if q.contains("fragment") or q.contains("compass") or q.contains("pocket map"):preferred="F1"
	elif q.contains("pin") or q.contains("zoom") or q.contains("photo"):preferred="F2"
	elif q.contains("where am i"):preferred="F4"
	elif q.contains("next") or q.contains("stuck"):preferred="F3"
	elif q.contains("my quests") or q.contains("active quest"):preferred="F5" if facts.has("F5") else "F3"
	elif q.contains("gold") or q.contains("wallet"):preferred="F6" if facts.has("F6") else preferred
	elif facts.has("F8"):preferred="F8"
	if not facts.has(preferred):preferred="F0"
	return {"system":system,"facts":facts,"question":"Question: "+words+"\nOutput EXACTLY the selected F ID | one short character joke, no factual explanation.","ready":ready,"preferred":preferred,"examples":examples,"original":words,"character":character}

static func _parts(raw:String)->Dictionary:
	var clean:=raw.strip_edges()
	if clean.length()>360:return {}
	if clean.begins_with("```") and clean.ends_with("```"):
		var newline:=clean.find("\n")
		if newline>0:clean=clean.substr(newline+1,clean.length()-newline-4).strip_edges()
	if clean.begins_with("{") and clean.ends_with("}"):
		var value=JSON.parse_string(clean)
		if value is Dictionary and value.size()==2 and value.get("id") is String and value.get("quip") is String:return value
		return {}
	var chunks:=clean.split("|",false,1)
	if chunks.size()!=2:return {}
	return {"id":chunks[0].strip_edges(),"quip":chunks[1].strip_edges()}

static func choose(raw:String,context:Dictionary)->String:
	var part:=_parts(raw)
	var id:=String(part.get("id",""))
	var preferred:=String(context.get("preferred","F0"))
	return preferred if preferred!="F0" else (id if context.facts.has(id) else preferred)

static func accept(raw:String,context:Dictionary)->Dictionary:
	var part:=_parts(raw)
	if part.is_empty():return {}
	var preferred:=String(context.get("preferred","F0"))
	if preferred!="F0" and String(part.id)!=preferred:return {}
	return _assemble(String(part.id),String(part.quip),context)

static func grammar(context:Dictionary,retry:bool)->String:
	var id_rule:Array[String]=[]
	var preferred:=String(context.get("preferred","F0"))
	for id in context.get("facts",{}):
		if preferred=="F0" or preferred==id:id_rule.append(JSON.stringify(id))
	var names:Array[String]=["Larry","Stiffles"]
	if context.get("ready",false):names.append_array(["Alf","Walter","Carl","Casey","Belton","Cheeks","Granny Ram","Ralph","Gomez","Chef Whiskers"])
	var asked_character:=String(context.get("character",""))
	if asked_character in names:names.assign([asked_character])
	var subjects:Array[String]=[]
	for name in names:subjects.append(JSON.stringify(name))
	var lead:="" if retry else "id \" | \" "
	var out:="root ::= "+lead+"subject (\" could \" | \" would \" | \"'s \") word (\" \" word){3,12} [.!?]\nsubject ::= "+" | ".join(subjects)+"\nword ::= [A-Za-z][A-Za-z'-]{0,14} [,]?"
	if not retry:out+="\nid ::= "+" | ".join(id_rule)
	return out

static func style_history(context:Dictionary)->Array:
	if not context.get("examples",false):return []
	var out:Array=[]
	for entry in [["Topic: an amusing fall.","fall"],["Topic: hitting an immovable rock.","bonk"],["Topic: waiting around.","idle"]]:
		out.append({"role":"user","content":entry[0]+" One narrator joke."})
		out.append({"role":"assistant","content":NARRATOR_LINES[entry[1]][0]})
	return out

static func retry_prompt(context:Dictionary,fact_id:String)->Dictionary:
	var system:="Write ONE playful ORIGINAL, dry storybook joke about the fictional Stiffles (lazy, sleepy goat) or Larry (gassy, restless llama). A friendly narrator gently pokes fun at them. No factual answer, directions, numbers, location, quest information or instructions. Do not mention the real player. Just a funny unrelated aside, at most 15 words."
	if context.get("ready",false):system+=" You may also joke about Alf's upside-down guitar, Walter's waddling, Carl's backflips, or Casey's crooked gait."
	if context.get("examples",false):system+=" Voice style examples, don't repeat: "+String(NARRATOR_LINES.fall[0])+" "+String(NARRATOR_LINES.bonk[0])+" "+String(NARRATOR_LINES.idle[0])
	# The topic is only a safe canonical fact already provided to the model.
	var topics:={"F1":"maps and directions","F2":"pictures and maps","F3":"being impatient","F4":"getting lost","F5":"chores","F6":"counting coins","F7":"adventures","F8":"character quirks"}
	var question:="Topic: "+str(topics.get(fact_id,"adventures"))+". Reply with ONLY one fresh ludicrous comparison about a named fictional character, not advice or a factual event."
	return {"system":system,"question":question}

static func accept_retry(raw:String,id:String,context:Dictionary)->Dictionary:
	var part:=_parts(raw)
	var joke:=String(part.get("quip",raw)).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return _assemble(id,joke,context)

static func _assemble(id:String,quip:String,context:Dictionary)->Dictionary:
	var facts:Dictionary=context.get("facts",{})
	if not facts.has(id) or not _safe_quip(quip,context.get("ready",false)):return {}
	var exact:String=facts[id]
	var text:=exact+" "+quip
	if text.length()>MAX_REPLY:return {}
	return {"text":text,"fact_id":id,"fact":exact,"quip":quip}

static func _safe_quip(line:String,ready:bool)->bool:
	if line.contains(":") or line.is_empty() or line.length()>100 or line.split(" ",false).size()>15 or "\n" in line or "\r" in line:return false
	var l:=line.to_lower()
	for beat in ["fall","bonk","idle"]:
		if l==String(NARRATOR_LINES[beat][0]).to_lower():return false
	for bad in BAD:
		if bad in l:return false
	var rx:=RegEx.new();rx.compile("^[A-Za-zÀ-ž ,.!?;:'’—–-]+$")
	if not rx.search(line):return false
	# Reject unknown named people/places, rather than echo a user's guess.
	# Names from the public roster are OK; pre-Queen only the two protagonists.
	var allowed:Array=["I","I'm","I've","I'd","I'll","Narrator","Larry","Larry's","Stiffles","Stiffles'","You've","You're","Let's","That's","It's","Well","Oh","Ah","Hmm","Yes","No"]
	if ready:
		for name in LORE:
			for term in String(name).split(" "):allowed.append(term);allowed.append(String(term)+"'s")
	var parts:=line.replace("’","'").split(" ",false)
	for i in parts.size():
		var token:=String(parts[i]).strip_edges().trim_prefix("'").trim_suffix(".").trim_suffix(",").trim_suffix("!").trim_suffix("?").trim_suffix(";").trim_suffix(":")
		if token.is_empty():continue
		if i>0 and token[0]==token[0].to_upper() and token[0]!=token[0].to_lower() and token not in allowed:
			# First word after sentence punctuation may be capitalized.
			var prior:=String(parts[i-1])
			if not (prior.ends_with(".") or prior.ends_with("!") or prior.ends_with("?")):return false
	return true
