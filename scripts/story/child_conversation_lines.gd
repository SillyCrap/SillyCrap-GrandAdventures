extends RefCounted
## Same child, different approved/provisional performer by actual current form.
## No generated lore, gameplay actions, names for the player, or private text echo.
const LINES := {
	"dad_more": "He tells the stories. I keep him honest. Somebody has to.",
	"favorite_more": "Stiffles has a very expressive face. Especially when he doesn't want to do something.",
	"joke_more": "Here's another one. What do you call a goat that tells stories? A tall tale with hooves.",
	"meta_more": "I can hear you when you're near me. I'm not listening when we aren't together.",
	"help_more": "No spoilers from me. Look around, talk to the characters, and the map might help.",
	"comfort": "That's okay. Sometimes the best thing to do is take a little break.",
	"happy": "Good! That's the spirit. Try not to get too carried away.",
	"same_child": "I'm still me. Sometimes I look a little different. Dad makes it sound much more mysterious.",
	"unknown_followup": "What part? Give me a little more to go on.",
	"humor": "Don't encourage me. Dad will get jealous.",

	"hello": "Hey! You can talk to me? That's pretty cool.",
	"hello_again": "Hi again! Dad never told me you could do that.",
	"well": "I'm doing all right. This mountain never runs out of surprises.",
	"identity": "I'm the narrator's kid. Dad says too much sometimes. I get to interrupt.",
	"dad": "Dad's the voice you hear. He does love making everything sound dramatic.",
	"joke": "Why did the goat climb the mountain? Apparently the stairs weren't ridiculous enough.",
	"meta": "You can hear me, and I can hear you. Weird, right?",
	"favorite": "Stiffles is still my favorite. Don't tell Larry I said that.",
	"larry": "Larry has a talent for making the unexpected even more unexpected.",
	"help": "Take a breath. If you're looking for a way around, try the map in your inventory.",
	"thanks": "You're welcome! I like talking to you.",
	"goodbye": "See you around. Try not to fall off the mountain.",
	"stop": "Okay. I'll stop listening.",
	"unknown": "I didn't quite catch that. Try saying it a little differently.",
}
static func intent(text:String)->String:
	var cleaned=text.to_lower().strip_edges().left(240)
	var re:=RegEx.new()
	re.compile("[^a-z0-9 ]")
	cleaned=" "+re.sub(cleaned," ",true).strip_edges()+" "
	while "  " in cleaned:cleaned=cleaned.replace("  "," ")
	if cleaned.strip_edges().is_empty():return ""
	if " stop listening " in cleaned or " stop talking " in cleaned:return "stop"
	if _any(cleaned,[" sad "," tired "," upset "," worried "]):return "comfort"
	if _any(cleaned,[" happy "," excited "," good today "]):return "happy"
	if _any(cleaned,[" brother "," sister "," same person "," different form "]):return "same_child"
	if _any(cleaned,[" you are funny "," that was funny "]):return "humor"
	if _any(cleaned,[" joke "," funny "]):return "joke"
	if _any(cleaned,[" how are you "," how is it going "," are you okay "]):return "well"
	if _any(cleaned,[" your dad "," your father "," who is dad "," about your dad "]):return "dad"
	if _any(cleaned,[" who are you "," your name "," call you "]):return "identity"
	if _any(cleaned,[" hear me "," listening "," see me "," are you real "," in a game "," what do you think "]):return "meta"
	if _any(cleaned,[" favorite "," like stiffles "," love stiffles "]):return "favorite"
	if _any(cleaned,[" larry "]):return "larry"
	if _any(cleaned,[" lost "," help "," where "," what now "," what do i do "," map "]):return "help"
	if _any(cleaned,[" thank "," thank you "," thanks "]):return "thanks"
	if _any(cleaned,[" goodbye "," bye "," see you later "]):return "goodbye"
	if _any(cleaned,[" hi "," hello "," hey "," good morning "," good evening "]):return "hello"
	return "unknown"

## Only bounded local topic context, never a generated story or persistent log.
static func route(text:String,topic:String)->Dictionary:
	var plain:=" "+text.to_lower().strip_edges()+" "
	var re:=RegEx.new();re.compile("[^a-z0-9 ]")
	plain=re.sub(plain," ",true)
	var followup:=_any(plain,[" why "," tell me more "," what do you mean "," and then "," what else "," can you explain "])
	if followup and not _any(plain,[" dad "," father "," brother "," sister "," stiffles "," larry "," map "," joke "]):
		var next:String={"dad":"dad_more","favorite":"favorite_more","joke":"joke_more","meta":"meta_more","identity":"meta_more","help":"help_more","well":"comfort","comfort":"comfort"}.get(topic,"unknown_followup")
		return {"intent":next,"topic":topic}
	var found:=intent(text)
	var new_topic:=topic
	if found in ["dad","favorite","joke","meta","identity","help","well","comfort","happy","same_child","larry"]:new_topic=found
	if found in ["stop","goodbye"]:new_topic=""
	return {"intent":found,"topic":new_topic}

static func _any(text:String,patterns:Array)->bool:
	for p in patterns:
		if p in text:return true
	return false
