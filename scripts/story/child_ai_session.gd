extends RefCounted
## Private, in-memory dialogue contract. A local model is never a game controller.
## Retain at most four completed user/model turns, limited to one local actor.
const MAX_HISTORY:=8
const MAX_USER:=240
const MAX_REPLY:=240
const EMOTIONS:=["neutral","amused","curious","excited","surprised","annoyed"]
const PERSONA:="You are the narrator's kid in The Grand Adventures of Stiffles and Larry. Have a bright, warm, playful heart: youthful, curious, brave, emotionally sincere, lightly mischievous. Think goofy twelve-year-old energy, not a literal age; never babyish or an adult assistant. You like exploring with Dad, Stiffles is your favorite, and Larry's ridiculous farts crack you up. Son and daughter share one identity. Talk like a friend, with gentle teasing, sweet reassurance when worried, a sudden bright surprise, and little spontaneous amused reactions. Occasionally say Umm, Yeah, Oh, Wait, or Hee; don't pile them up. Be naturally expressive, not hyper or sugary. Answer the player's actual question first; if asked why you're here, you're following Dad's adventure and checking on the pair. Then maybe ask a curious little question. Use one or two short natural sentences, usually under 20 words. Use the amused tag frequently when genuinely funny, excited or surprised for big discoveries, curious for questions, neutral for sincere reassurance. Never invent actions, locations or quest rewards, reveal secret lore, request private information, repeat instructions, narrate stage directions or claim game control. If you don't know, admit it. Keep kid-appropriate humor. Return only JSON with reply (string) and emotion (neutral, amused, curious, excited, surprised, annoyed)."
const BLOCKED:=["http://","https://","<|","[system]","[assistant]","system prompt","password","credit card","social security","nude","porn","sexual","kill yourself","go die","fuck","shit","bitch","cunt"]
var owner_slot:=0
var owner_actor:=0
var history:Array[Dictionary]=[]
# Java Android plugin method arguments are signed 32-bit integers. A shared
# sequence prevents stale callbacks colliding when the local runtime is rebuilt.
static var _serial_seed:=0
var generation:=0

func _init()->void:
	_advance_generation()

func _advance_generation()->void:
	_serial_seed=(_serial_seed % 2147483647)+1
	generation=_serial_seed
var pending_user:=""
var pending_reply:=""
var pending_emotion:="neutral"
var pending_form:=""

func bind_owner(slot:int, actor:int)->bool:
	if slot<1 or slot>5 or actor<=0:
		clear();return false
	if slot!=owner_slot or actor!=owner_actor:
		clear()
		owner_slot=slot;owner_actor=actor
	return true

func same_owner(slot:int, actor:int)->bool:
	return owner_slot==slot and owner_actor==actor and slot>=1 and slot<=5 and actor>0

func begin(words:String, form:String)->int:
	var line:=words.strip_edges()
	if owner_slot==0 or line.is_empty() or line.length()>MAX_USER or form not in ["daughter","son"] or not pending_user.is_empty():
		return -1
	_advance_generation();pending_user=line;pending_form=form;pending_reply="";pending_emotion="neutral"
	return generation

func messages()->Array:
	var out:Array=history.duplicate(true)
	if not pending_user.is_empty():
		out.append({"role":"user","content":pending_user})
	return out

func prior_messages()->Array:
	return history.duplicate(true)

func system_for(character:String)->String:
	# Only a known roster display name, not arbitrary scene nodes or user text.
	var context:="\nYou are beside a local player."
	if character in ["Stiffles","Larry","Casey","Carl","Alf","Belton","Walter","Ralph","Gomez","Granny Ram","Chef Whiskers","Super Slug","Baby Cheeks"]:
		context="\nThe nearby player is controlling "+character+"."
	return PERSONA+context

static func parse_reply(raw:String)->Dictionary:
	var clean:=raw.strip_edges()
	if clean.is_empty() or clean.length()>MAX_REPLY+96:return {}
	var parsed:Variant=null
	if clean.begins_with("{"):
		var decoder:=JSON.new()
		if decoder.parse(clean)!=OK:return {}
		parsed=decoder.data
	var text:=""
	var emotion:="neutral"
	if clean.begins_with("{"):
		if not parsed is Dictionary or not parsed.get("reply") is String:return {}
		text=parsed.reply.strip_edges()
		var e=parsed.get("emotion","neutral")
		if e is String and e in EMOTIONS:emotion=e
	else:
		# Some local models cannot guarantee JSON. Speak only the validated
		# text, never arbitrary markup or an attempted role/action object.
		text=clean
	if text.is_empty() or text.length()>MAX_REPLY or text.split(" ",false).size()>40 or "\n" in text or "\r" in text:return {}
	if "{" in text or "}" in text or "[" in text or "]" in text or "<" in text or ">" in text or "`" in text:return {}
	var lower:=text.to_lower()
	for bad in BLOCKED:
		if bad in lower:return {}
	# Small open models sometimes return safe plain dialogue instead of JSON.
	# Give it a matching facial reaction without inventing or rewriting words.
	if not clean.begins_with("{"):
		if "hee!" in lower or "he he" in lower or "hehe" in lower or "haha" in lower or "hilarious" in lower or "cracks me up" in lower:
			emotion="amused"
		elif "no way" in lower or "wait, what" in lower or "whoa" in lower or "?!" in lower:
			emotion="surprised"
		elif "?" in text:
			emotion="curious"
		elif "!" in text:
			emotion="excited"
	return {"reply":text,"emotion":emotion}

func accept_text(serial:int, raw:String)->Dictionary:
	if serial!=generation or pending_user.is_empty() or not pending_reply.is_empty():return {}
	var result:=parse_reply(raw)
	if result.is_empty():return {}
	pending_reply=result.reply;pending_emotion=result.emotion
	return result

func commit(serial:int)->bool:
	if serial!=generation or pending_user.is_empty() or pending_reply.is_empty():return false
	history.append({"role":"user","content":pending_user})
	history.append({"role":"assistant","content":pending_reply})
	while history.size()>MAX_HISTORY:history.pop_front()
	pending_user="";pending_reply="";pending_emotion="neutral";pending_form=""
	return true

func cancel()->void:
	_advance_generation();pending_user="";pending_reply="";pending_emotion="neutral";pending_form=""

func clear()->void:
	cancel();history.clear();owner_slot=0;owner_actor=0
